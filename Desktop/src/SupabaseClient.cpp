#include "SupabaseClient.h"

#include "AppConfig.h"
#include "RealtimeClient.h"

#include <algorithm>

#include <QDateTime>
#include <QFile>
#include <QFileInfo>
#include <QJSEngine>
#include <QJsonArray>
#include <QJsonObject>
#include <QNetworkReply>
#include <QSettings>
#include <QTimeZone>

namespace {

constexpr auto kRefreshTokenKey = "auth/refresh_token";

QString envOr(const char *name, const char *fallback) {
    const QByteArray v = qgetenv(name);
    return v.isEmpty() ? QString::fromUtf8(fallback) : QString::fromUtf8(v);
}

QByteArray toJson(const QVariant &v) {
    return QJsonDocument::fromVariant(v).toJson(QJsonDocument::Compact);
}

} // namespace

SupabaseClient::SupabaseClient(QObject *parent) : QObject(parent) {
    m_baseUrl = QUrl(envOr("SUPABASE_URL", PAPAS_SUPABASE_URL));
    m_anonKey = envOr("SUPABASE_ANON_KEY", PAPAS_SUPABASE_ANON_KEY).toUtf8();

    m_realtime = new RealtimeClient(m_baseUrl, m_anonKey, this);
    connect(m_realtime, &RealtimeClient::tableChanged, this, &SupabaseClient::dataChanged);

    m_refreshTimer.setSingleShot(true);
    connect(&m_refreshTimer, &QTimer::timeout, this, [this] { refreshSession(); });

    QTimer::singleShot(0, this, &SupabaseClient::restoreSession);
}

// ============================================================== session ====

void SupabaseClient::restoreSession() {
    const QString stored = QSettings().value(kRefreshTokenKey).toString();
    if (stored.isEmpty()) {
        m_ready = true;
        emit readyChanged();
        return;
    }
    m_refreshToken = stored;
    refreshSession([this](bool) {
        m_ready = true;
        emit readyChanged();
    });
}

void SupabaseClient::refreshSession(std::function<void(bool)> done) {
    if (done)
        m_refreshWaiters.append(std::move(done));
    if (m_refreshing)
        return;
    if (m_refreshToken.isEmpty()) {
        const auto waiters = std::exchange(m_refreshWaiters, {});
        for (const auto &w : waiters) w(false);
        return;
    }
    m_refreshing = true;

    QNetworkRequest req = makeRequest("/auth/v1/token?grant_type=refresh_token", false);
    QNetworkReply *reply = m_nam.post(req, toJson(QVariantMap{{"refresh_token", m_refreshToken}}));
    connect(reply, &QNetworkReply::finished, this, [this, reply] {
        reply->deleteLater();
        m_refreshing = false;
        const int status = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        bool ok = false;
        if (reply->error() == QNetworkReply::NoError && status == 200) {
            applySession(QJsonDocument::fromJson(reply->readAll()).object());
            ok = true;
        } else if (status == 400 || status == 401 || status == 403) {
            // Refresh token revoked/expired: genuinely signed out.
            clearSession();
        } else {
            // Network trouble: keep the refresh token and try again shortly.
            if (m_online) { m_online = false; emit onlineChanged(); }
            m_refreshTimer.start(15'000);
        }
        const auto waiters = std::exchange(m_refreshWaiters, {});
        for (const auto &w : waiters) w(ok);
    });
}

void SupabaseClient::applySession(const QJsonObject &s) {
    const bool wasSignedIn = signedIn();
    m_accessToken = s.value("access_token").toString();
    m_refreshToken = s.value("refresh_token").toString();
    const auto user = s.value("user").toObject();
    m_userId = user.value("id").toString();
    m_email = user.value("email").toString();
    const auto meta = user.value("user_metadata").toObject();
    m_displayName = meta.value("display_name").toString();
    if (m_displayName.isEmpty())
        m_displayName = m_email.section('@', 0, 0);

    QSettings().setValue(kRefreshTokenKey, m_refreshToken);
    scheduleRefresh(s.value("expires_at").toInteger(
        QDateTime::currentSecsSinceEpoch() + s.value("expires_in").toInt(3600)));
    if (!m_online) { m_online = true; emit onlineChanged(); }

    if (wasSignedIn)
        m_realtime->setAccessToken(m_accessToken);
    else
        m_realtime->start(m_userId, m_accessToken);
    emit sessionChanged();
}

void SupabaseClient::clearSession() {
    m_realtime->stop();
    m_refreshTimer.stop();
    m_accessToken.clear();
    m_refreshToken.clear();
    m_userId.clear();
    m_email.clear();
    m_displayName.clear();
    QSettings().remove(kRefreshTokenKey);
    emit sessionChanged();
}

void SupabaseClient::scheduleRefresh(qint64 expiresAtSecs) {
    const qint64 inSecs = expiresAtSecs - QDateTime::currentSecsSinceEpoch() - 60;
    m_refreshTimer.start(int(std::clamp<qint64>(inSecs, 5, 24 * 3600) * 1000));
}

// ================================================================= auth ====

void SupabaseClient::signIn(const QString &email, const QString &password, const QJSValue &callback) {
    QNetworkRequest req = makeRequest("/auth/v1/token?grant_type=password", false);
    QNetworkReply *reply = m_nam.post(req, toJson(QVariantMap{{"email", email.trimmed()}, {"password", password}}));
    connect(reply, &QNetworkReply::finished, this, [this, reply, callback] {
        reply->deleteLater();
        const int status = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        const QByteArray body = reply->readAll();
        if (status == 200) {
            applySession(QJsonDocument::fromJson(body).object());
            deliver(callback, {}, {});
        } else {
            deliver(callback, errorMessage(status, body, reply->errorString()), {});
        }
    });
}

void SupabaseClient::signUp(const QString &email, const QString &password, const QVariantMap &metadata,
                            const QJSValue &callback) {
    QNetworkRequest req = makeRequest("/auth/v1/signup", false);
    const QVariantMap body{{"email", email.trimmed()}, {"password", password}, {"data", metadata}};
    QNetworkReply *reply = m_nam.post(req, toJson(body));
    connect(reply, &QNetworkReply::finished, this, [this, reply, callback] {
        reply->deleteLater();
        const int status = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        const QByteArray body = reply->readAll();
        if (status != 200) {
            deliver(callback, errorMessage(status, body, reply->errorString()), {});
            return;
        }
        const auto obj = QJsonDocument::fromJson(body).object();
        if (obj.contains("access_token")) {
            applySession(obj);
            // Record the computer's timezone for legacy-date conversion.
            update("profiles", "id=eq." + m_userId, {{"timezone", systemTimeZone()}}, {});
            deliver(callback, {}, {});
        } else {
            deliver(callback, {}, QJsonDocument(QJsonObject{{"confirmEmail", true}}));
        }
    });
}

void SupabaseClient::signOut() {
    if (!m_accessToken.isEmpty()) {
        QNetworkReply *reply = m_nam.post(makeRequest("/auth/v1/logout", true), QByteArray());
        connect(reply, &QNetworkReply::finished, reply, &QObject::deleteLater);
    }
    clearSession();
}

void SupabaseClient::updateUser(const QVariantMap &attributes, const QJSValue &callback) {
    QNetworkRequest req = makeRequest("/auth/v1/user", true);
    QNetworkReply *reply = m_nam.put(req, toJson(attributes));
    connect(reply, &QNetworkReply::finished, this, [this, reply, callback] {
        reply->deleteLater();
        const int status = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        const QByteArray body = reply->readAll();
        if (status == 200) {
            const auto meta = QJsonDocument::fromJson(body).object().value("user_metadata").toObject();
            if (meta.contains("display_name")) {
                m_displayName = meta.value("display_name").toString();
                emit sessionChanged();
            }
            deliver(callback, {}, QJsonDocument::fromJson(body));
        } else {
            deliver(callback, errorMessage(status, body, reply->errorString()), {});
        }
    });
}

// ============================================================ PostgREST ====

void SupabaseClient::select(const QString &relation, const QString &query, const QJSValue &callback) {
    send(Method::Get, "/rest/v1/" + relation + (query.isEmpty() ? "" : "?" + query), {}, callback);
}

void SupabaseClient::insert(const QString &table, const QVariant &rows, const QJSValue &callback) {
    send(Method::Post, "/rest/v1/" + table, toJson(rows), callback,
         {{"Prefer", "return=representation"}}, false, table);
}

void SupabaseClient::update(const QString &table, const QString &filter, const QVariantMap &patch,
                            const QJSValue &callback) {
    send(Method::Patch, "/rest/v1/" + table + "?" + filter, toJson(patch), callback,
         {{"Prefer", "return=representation"}}, false, table);
}

void SupabaseClient::remove(const QString &table, const QString &filter, const QJSValue &callback) {
    send(Method::Delete, "/rest/v1/" + table + "?" + filter, {}, callback, {}, false, table);
}

void SupabaseClient::rpc(const QString &function, const QVariantMap &args, const QJSValue &callback) {
    // Write RPCs change data; read RPCs (report_*, ledger_months, ...) don't.
    const bool writes = function == "import_legacy_backup" || function == "undo_legacy_import";
    const bool dryRun = args.value("p_dry_run", true).toBool();
    send(Method::Post, "/rest/v1/rpc/" + function, toJson(args), callback, {}, false,
         writes && !(function == "import_legacy_backup" && dryRun) ? QStringLiteral("*") : QString());
}

void SupabaseClient::send(Method method, const QString &path, const QByteArray &body, const QJSValue &callback,
                          const QList<QPair<QByteArray, QByteArray>> &extraHeaders, bool retried,
                          const QString &changedTable) {
    QNetworkRequest req = makeRequest(path, true);
    for (const auto &[k, v] : extraHeaders)
        req.setRawHeader(k, v);

    QNetworkReply *reply = nullptr;
    switch (method) {
    case Method::Get: reply = m_nam.get(req); break;
    case Method::Post: reply = m_nam.post(req, body); break;
    case Method::Patch: reply = m_nam.sendCustomRequest(req, "PATCH", body); break;
    case Method::Delete: reply = m_nam.deleteResource(req); break;
    }

    connect(reply, &QNetworkReply::finished, this,
            [this, reply, method, path, body, callback, extraHeaders, retried, changedTable] {
        reply->deleteLater();
        const int status = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        const QByteArray data = reply->readAll();

        if (status == 401 && !retried && !m_refreshToken.isEmpty()) {
            refreshSession([=, this](bool ok) {
                if (ok)
                    send(method, path, body, callback, extraHeaders, true, changedTable);
                else
                    deliver(callback, tr("Your session has expired. Please sign in again."), {});
            });
            return;
        }

        if (status == 0) {
            if (m_online) { m_online = false; emit onlineChanged(); }
            deliver(callback, tr("Can’t reach the server. Check your connection and try again."), {});
            return;
        }
        if (!m_online) { m_online = true; emit onlineChanged(); }

        if (status >= 200 && status < 300) {
            deliver(callback, {}, data.isEmpty() ? QJsonDocument() : QJsonDocument::fromJson(data));
            if (!changedTable.isEmpty())
                emit dataChanged(changedTable);
        } else {
            deliver(callback, errorMessage(status, data, reply->errorString()), {});
        }
    });
}

QNetworkRequest SupabaseClient::makeRequest(const QString &path, bool authed) const {
    QNetworkRequest req(QUrl(m_baseUrl.toString() + path));
    req.setRawHeader("apikey", m_anonKey);
    req.setRawHeader("Authorization",
                     "Bearer " + (authed && !m_accessToken.isEmpty() ? m_accessToken.toUtf8() : m_anonKey));
    req.setHeader(QNetworkRequest::ContentTypeHeader, "application/json");
    req.setRawHeader("Accept", "application/json");
    req.setTransferTimeout(30'000);
    return req;
}

void SupabaseClient::deliver(QJSValue callback, const QString &error, const QJsonDocument &data) {
    if (!callback.isCallable())
        return;
    QJSEngine *engine = qjsEngine(this);
    if (!engine)
        return;
    const QJSValue err = error.isEmpty() ? QJSValue(QJSValue::NullValue) : QJSValue(error);
    QJSValue payload = data.isNull() ? QJSValue(QJSValue::NullValue)
                                     : engine->toScriptValue(data.isArray() ? QVariant(data.array().toVariantList())
                                                                            : QVariant(data.object().toVariantMap()));
    if (!data.isNull() && !data.isArray() && !data.isObject())
        payload = engine->toScriptValue(data.toVariant());
    const QJSValue result = callback.call({err, payload});
    if (result.isError())
        qWarning().noquote() << "QML callback error:" << result.toString()
                             << result.property("stack").toString();
}

QString SupabaseClient::errorMessage(int status, const QByteArray &body, const QString &fallback) {
    const auto obj = QJsonDocument::fromJson(body).object();
    QString msg = obj.value("message").toString();
    if (msg.isEmpty()) msg = obj.value("msg").toString();
    if (msg.isEmpty()) msg = obj.value("error_description").toString();
    const QString code = obj.value("code").toString();

    if (msg.contains("Invalid login credentials", Qt::CaseInsensitive))
        return tr("That email and password don’t match.");
    if (code == "23505") {
        if (msg.contains("accounts_user_name_key")) return tr("You already have an account with that name.");
        if (msg.contains("categories_user_name_key")) return tr("You already have a category with that name.");
        if (msg.contains("budgets")) return tr("That category already has a budget here.");
        if (msg.startsWith("Already imported")) return msg;
    }
    if (!msg.isEmpty())
        return msg;
    return status ? QStringLiteral("%1 (HTTP %2)").arg(fallback).arg(status) : fallback;
}

// ============================================================== helpers ====

QString SupabaseClient::readTextFile(const QUrl &fileUrl) const {
    QFile f(fileUrl.isLocalFile() ? fileUrl.toLocalFile() : fileUrl.toString());
    if (!f.open(QIODevice::ReadOnly))
        return {};
    return QString::fromUtf8(f.readAll());
}

QVariant SupabaseClient::parseJson(const QString &text) const {
    QJsonParseError err{};
    const auto doc = QJsonDocument::fromJson(text.toUtf8(), &err);
    if (err.error != QJsonParseError::NoError)
        return {};
    return doc.toVariant();
}

QString SupabaseClient::systemTimeZone() const {
    return QString::fromUtf8(QTimeZone::systemTimeZoneId());
}

QString SupabaseClient::fileName(const QUrl &fileUrl) const {
    return QFileInfo(fileUrl.toLocalFile()).fileName();
}

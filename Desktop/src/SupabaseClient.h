#pragma once

#include <QJSValue>
#include <QJsonDocument>
#include <QNetworkAccessManager>
#include <QObject>
#include <QTimer>
#include <QUrl>
#include <QtQml/qqmlregistration.h>

class RealtimeClient;

// Thin client for the Supabase REST API (GoTrue auth + PostgREST + RPC).
//
// Every data call takes a JS callback `function(error, data)`: `error` is null
// on success or a human-readable string; `data` is the parsed JSON response.
// The same tables / views / RPCs as the web app are used, so both always agree.
//
// The session's refresh token is kept in QSettings so Papa stays signed in;
// access tokens are refreshed automatically before they expire and once more
// on a 401.
class SupabaseClient : public QObject {
    Q_OBJECT
    QML_NAMED_ELEMENT(Supabase)
    QML_SINGLETON

    Q_PROPERTY(bool ready READ ready NOTIFY readyChanged)
    Q_PROPERTY(bool signedIn READ signedIn NOTIFY sessionChanged)
    Q_PROPERTY(QString userId READ userId NOTIFY sessionChanged)
    Q_PROPERTY(QString email READ email NOTIFY sessionChanged)
    Q_PROPERTY(QString displayName READ displayName NOTIFY sessionChanged)
    Q_PROPERTY(bool online READ online NOTIFY onlineChanged)
    Q_PROPERTY(QString serverUrl READ serverUrl CONSTANT)

public:
    explicit SupabaseClient(QObject *parent = nullptr);

    bool ready() const { return m_ready; }
    bool signedIn() const { return !m_accessToken.isEmpty(); }
    QString userId() const { return m_userId; }
    QString email() const { return m_email; }
    QString displayName() const { return m_displayName; }
    bool online() const { return m_online; }
    QString serverUrl() const { return m_baseUrl.toString(); }

    // ---- auth
    Q_INVOKABLE void signIn(const QString &email, const QString &password, const QJSValue &callback);
    Q_INVOKABLE void signUp(const QString &email, const QString &password, const QVariantMap &metadata,
                            const QJSValue &callback);
    Q_INVOKABLE void signOut();
    Q_INVOKABLE void updateUser(const QVariantMap &attributes, const QJSValue &callback);

    // ---- PostgREST.  `query` is a raw PostgREST query string, e.g.
    //   "select=*&account_id=eq.<uuid>&order=position"
    Q_INVOKABLE void select(const QString &relation, const QString &query, const QJSValue &callback);
    Q_INVOKABLE void insert(const QString &table, const QVariant &rows, const QJSValue &callback);
    Q_INVOKABLE void update(const QString &table, const QString &filter, const QVariantMap &patch,
                            const QJSValue &callback);
    Q_INVOKABLE void remove(const QString &table, const QString &filter, const QJSValue &callback);
    Q_INVOKABLE void rpc(const QString &function, const QVariantMap &args, const QJSValue &callback);

    // ---- helpers for QML
    Q_INVOKABLE QString readTextFile(const QUrl &fileUrl) const;   // for the legacy import picker
    Q_INVOKABLE QVariant parseJson(const QString &text) const;     // null on invalid JSON
    Q_INVOKABLE QString systemTimeZone() const;
    Q_INVOKABLE QString fileName(const QUrl &fileUrl) const;

signals:
    void readyChanged();
    void sessionChanged();
    void onlineChanged();
    // Something changed server-side (from this app, the web app, or another
    // device). `table` is the table name. Views listen and refetch.
    void dataChanged(const QString &table);

private:
    enum class Method { Get, Post, Patch, Delete };

    void restoreSession();
    void refreshSession(std::function<void(bool)> done = {});
    void applySession(const QJsonObject &session);
    void clearSession();
    void scheduleRefresh(qint64 expiresAtSecs);

    void send(Method method, const QString &path, const QByteArray &body, const QJSValue &callback,
              const QList<QPair<QByteArray, QByteArray>> &extraHeaders = {}, bool retried = false,
              const QString &changedTable = {});
    void deliver(QJSValue callback, const QString &error, const QJsonDocument &data);
    QNetworkRequest makeRequest(const QString &path, bool authed) const;
    static QString errorMessage(int status, const QByteArray &body, const QString &fallback);

    QNetworkAccessManager m_nam;
    QUrl m_baseUrl;
    QByteArray m_anonKey;
    QString m_accessToken;
    QString m_refreshToken;
    QString m_userId;
    QString m_email;
    QString m_displayName;
    bool m_ready = false;
    bool m_online = true;
    bool m_refreshing = false;
    QList<std::function<void(bool)>> m_refreshWaiters;
    QTimer m_refreshTimer;
    RealtimeClient *m_realtime = nullptr;
};

#include "RealtimeClient.h"

#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QUrlQuery>

namespace {
const QStringList kTables = {"accounts", "transactions", "categories", "budgets", "reconciliation_notes"};
}

RealtimeClient::RealtimeClient(const QUrl &baseUrl, const QByteArray &apiKey, QObject *parent)
    : QObject(parent) {
    m_wsUrl = baseUrl;
    m_wsUrl.setScheme(baseUrl.scheme() == "https" ? "wss" : "ws");
    m_wsUrl.setPath("/realtime/v1/websocket");
    QUrlQuery q;
    q.addQueryItem("apikey", QString::fromUtf8(apiKey));
    q.addQueryItem("vsn", "1.0.0");
    m_wsUrl.setQuery(q);

    m_heartbeat.setInterval(25'000);
    connect(&m_heartbeat, &QTimer::timeout, this, [this] { sendMessage("phoenix", "heartbeat", {}); });

    m_reconnect.setSingleShot(true);
    connect(&m_reconnect, &QTimer::timeout, this, &RealtimeClient::connectSocket);

    connect(&m_socket, &QWebSocket::connected, this, [this] {
        m_backoffMs = 1000;
        m_heartbeat.start();
        join();
    });
    connect(&m_socket, &QWebSocket::disconnected, this, [this] {
        m_heartbeat.stop();
        if (m_wanted) {
            m_reconnect.start(m_backoffMs);
            m_backoffMs = qMin(m_backoffMs * 2, 30'000);
        }
    });
    connect(&m_socket, &QWebSocket::textMessageReceived, this, &RealtimeClient::onMessage);
}

void RealtimeClient::start(const QString &userId, const QString &accessToken) {
    m_userId = userId;
    m_token = accessToken;
    m_topic = QStringLiteral("realtime:pl-desktop-%1").arg(userId);
    m_wanted = true;
    if (m_socket.state() == QAbstractSocket::UnconnectedState)
        connectSocket();
}

void RealtimeClient::setAccessToken(const QString &accessToken) {
    m_token = accessToken;
    if (m_socket.state() == QAbstractSocket::ConnectedState)
        sendMessage(m_topic, "access_token", {{"access_token", accessToken}});
}

void RealtimeClient::stop() {
    m_wanted = false;
    m_reconnect.stop();
    m_heartbeat.stop();
    m_socket.close();
}

void RealtimeClient::connectSocket() {
    if (m_wanted)
        m_socket.open(m_wsUrl);
}

void RealtimeClient::join() {
    QJsonArray changes;
    for (const auto &t : kTables) {
        changes.append(QJsonObject{{"event", "*"}, {"schema", "public"}, {"table", t},
                                   {"filter", QStringLiteral("user_id=eq.%1").arg(m_userId)}});
    }
    const QJsonObject config{
        {"broadcast", QJsonObject{{"self", false}}},
        {"presence", QJsonObject{{"key", ""}}},
        {"postgres_changes", changes},
    };
    sendMessage(m_topic, "phx_join", {{"config", config}, {"access_token", m_token}});
}

void RealtimeClient::sendMessage(const QString &topic, const QString &event, const QJsonObject &payload) {
    if (m_socket.state() != QAbstractSocket::ConnectedState)
        return;
    const QJsonObject msg{{"topic", topic}, {"event", event}, {"payload", payload},
                          {"ref", QString::number(++m_ref)}};
    m_socket.sendTextMessage(QString::fromUtf8(QJsonDocument(msg).toJson(QJsonDocument::Compact)));
}

void RealtimeClient::onMessage(const QString &message) {
    const auto obj = QJsonDocument::fromJson(message.toUtf8()).object();
    if (obj.value("event").toString() != "postgres_changes")
        return;
    const auto table = obj.value("payload").toObject().value("data").toObject().value("table").toString();
    if (!table.isEmpty())
        emit tableChanged(table);
}

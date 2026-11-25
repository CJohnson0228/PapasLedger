#pragma once

#include <QObject>
#include <QTimer>
#include <QUrl>
#include <QWebSocket>

// Minimal Supabase Realtime (Phoenix channels) client: subscribes to
// postgres_changes on the user's tables and reports which table changed.
// Reconnects with backoff; heartbeats every 25 s.
class RealtimeClient : public QObject {
    Q_OBJECT
public:
    RealtimeClient(const QUrl &baseUrl, const QByteArray &apiKey, QObject *parent = nullptr);

    void start(const QString &userId, const QString &accessToken);
    void setAccessToken(const QString &accessToken);
    void stop();

signals:
    void tableChanged(const QString &table);

private:
    void connectSocket();
    void join();
    void sendMessage(const QString &topic, const QString &event, const QJsonObject &payload);
    void onMessage(const QString &message);

    QWebSocket m_socket;
    QUrl m_wsUrl;
    QString m_userId;
    QString m_token;
    QString m_topic;
    int m_ref = 0;
    int m_backoffMs = 1000;
    bool m_wanted = false;
    QTimer m_heartbeat;
    QTimer m_reconnect;
};

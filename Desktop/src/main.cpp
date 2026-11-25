#include <QDir>
#include <QJSValue>
#include <memory>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQuickStyle>
#include <QQuickWindow>
#include <QTimer>

namespace {

// Dev aid: PAPAS_SCREENSHOT_DIR=/some/dir ./PapasLedger
// Saves a PNG of the splash, then — when a saved session was restored —
// visits every page (and the first account's tabs); otherwise captures the
// sign-in and register cards. With PAPAS_SCREENSHOT_LOGIN="email password"
// (local dev accounts only) it signs in through the form first, then tours.
void runScreenshotTour(QQmlApplicationEngine &engine, const QString &dir) {
    auto *window = qobject_cast<QQuickWindow *>(engine.rootObjects().value(0));
    if (!window)
        return;
    QDir().mkpath(dir);
    QQmlApplicationEngine *eng = &engine;
    const auto grab = [window, dir](const QString &file) { window->grabWindow().save(dir + "/" + file + ".png"); };

    if (!window->property("entered").toBool())
        grab("00-splash");
    const bool signedIn = eng->singletonInstance<QObject *>("MainApp", "Supabase")->property("signedIn").toBool();
    const QStringList login = qEnvironmentVariable("PAPAS_SCREENSHOT_LOGIN").split(' ', Qt::SkipEmptyParts);
    if (!signedIn && login.size() == 2) {
        QMetaObject::invokeMethod(window, "welcomeBegin");
        QTimer::singleShot(4000, window, [=, &engine] {
            QMetaObject::invokeMethod(window, "welcomeSignIn", Q_ARG(QVariant, login[0]), Q_ARG(QVariant, login[1]));
            QTimer::singleShot(3000, window, [&engine, dir] {
                qputenv("PAPAS_SCREENSHOT_LOGIN", "");
                runScreenshotTour(engine, dir);
            });
        });
        return;
    }
    if (!signedIn) {
        QMetaObject::invokeMethod(window, "welcomeBegin");
        QTimer::singleShot(4000, window, [=] {
            grab("00-login");
            QMetaObject::invokeMethod(window, "welcomeToggle");
            QTimer::singleShot(2000, window, [=] { grab("00-register"); QCoreApplication::quit(); });
        });
        return;
    }
    if (!window->property("entered").toBool())
        window->setProperty("entered", true);

    struct Step { QString page; bool account; QString tab; QString file; };
    static const QList<Step> steps = {
        {"dashboard", false, {}, "01-dashboard"}, {"account", true, "ledger", "02-ledger"},
        {"account", true, "insights", "03-insights"}, {"account", true, "notes", "04-notes"},
        {"budgets", false, {}, "05-budgets"}, {"reports", false, {}, "06-reports"},
        {"categories", false, {}, "07-categories"}, {"import", false, {}, "08-import"},
        {"settings", false, {}, "09-settings"}, {"dashboard", false, "date-picker", "10-date-picker"},
    };
    auto *timer = new QTimer(window);
    auto index = std::make_shared<int>(-1);
    QObject::connect(timer, &QTimer::timeout, window, [=] {
        if (*index >= 0) {
            grab(steps[*index].file);
            if (*index == steps.size() - 1) { QCoreApplication::quit(); return; }
        }
        const Step &s = steps[++*index];
        QString accountId;
        if (s.account) {
            QVariant accounts = eng->singletonInstance<QObject *>("MainApp", "Store")->property("accounts");
            if (accounts.canConvert<QJSValue>())
                accounts = accounts.value<QJSValue>().toVariant();
            const auto list = accounts.toList();
            if (!list.isEmpty())
                accountId = list.first().toMap().value("id").toString();
        }
        QMetaObject::invokeMethod(window, "navigate", Q_ARG(QVariant, s.page), Q_ARG(QVariant, accountId));
        if (s.tab == "date-picker") {
            if (auto *dialog = window->findChild<QObject *>("accountDialog")) {
                QMetaObject::invokeMethod(dialog, "openFor", Q_ARG(QVariant, QVariant()));
                QMetaObject::invokeMethod(dialog, "openDatePicker");
            }
        } else if (!s.tab.isEmpty())
            if (auto *ledger = window->findChild<QObject *>("ledgerPage"))
                ledger->setProperty("tab", s.tab);
    });
    timer->start(2500);
}

} // namespace

int main(int argc, char *argv[]) {
    QGuiApplication app(argc, argv);
    QGuiApplication::setOrganizationName("PapasLedger");
    QGuiApplication::setOrganizationDomain("papasledger.app");
    QGuiApplication::setApplicationName("Papa's Ledger");
    QGuiApplication::setApplicationDisplayName("Papa's Ledger");

    // Fully custom-styled controls; Basic is the style meant for that.
    QQuickStyle::setStyle("Basic");

    QQmlApplicationEngine engine;
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app,
                     [] { QCoreApplication::exit(-1); }, Qt::QueuedConnection);
    engine.loadFromModule("MainApp", "Main");

    if (const QString dir = qEnvironmentVariable("PAPAS_SCREENSHOT_DIR"); !dir.isEmpty())
        QTimer::singleShot(6000, &app, [&engine, dir] { runScreenshotTour(engine, dir); });

    return app.exec();
}

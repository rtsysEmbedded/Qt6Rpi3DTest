#include <QGuiApplication>
#include <QQmlApplicationEngine>

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    QQmlApplicationEngine engine;
    engine.load(QUrl(QStringLiteral("qrc:/App/main.qml")));  // ← App, not Qt6Rpi3DTest
    if (engine.rootObjects().isEmpty())
        return -1;
    return app.exec();
}
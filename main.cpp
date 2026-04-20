#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QCoreApplication>
#include <QFile>
#include "mavlinkreceiver.h"
#include <QQmlContext>
int main(int argc, char *argv[])
{
    // Ensure Qt6 finds all plugins on RPi5 regardless of launch method
    QCoreApplication::addLibraryPath("/usr/lib/aarch64-linux-gnu/qt6/plugins");

    QGuiApplication app(argc, argv);

    QQmlApplicationEngine engine;

    MavlinkReceiver mav;
    engine.rootContext()->setContextProperty("mavlink", &mav);

    // Use the URI we defined in CMakeLists qt_add_qml_module: "Qt3DTest"
    engine.load(QUrl(QStringLiteral("qrc:/Qt3DTest/main.qml")));

    qDebug() << QFile(":/Qt3DTest/DroneFull.obj").exists();

    if (engine.rootObjects().isEmpty())
        return -1;

    return app.exec();
}

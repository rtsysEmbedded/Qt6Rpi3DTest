#include "mavlinkreceiver.h"

#include <QDebug>

using namespace mavsdk;

MavlinkReceiver::MavlinkReceiver(QObject *parent)
    : QObject(parent)
{
    connect(this, &MavlinkReceiver::internalAttitudeUpdate,
            this, &MavlinkReceiver::applyAttitudeUpdate,
            Qt::QueuedConnection);
}

MavlinkReceiver::~MavlinkReceiver()
{
    stopListening();
}

void MavlinkReceiver::startListening(const QString &connectionUrl)
{
    stopListening();

    setStatus(QStringLiteral("Connecting to %1…").arg(connectionUrl));
    qDebug() << "[MAVSDK] Connecting to" << connectionUrl;

    m_mavsdk = std::make_shared<Mavsdk>(Mavsdk::Configuration{
        ComponentType::GroundStation
    });

    auto result = m_mavsdk->add_any_connection(connectionUrl.toStdString());
    if (result != ConnectionResult::Success) {
        // MAVSDK 3.x: use std::string stream operator, no connection_result_str()
        std::ostringstream oss;
        oss << result;
        setStatus(QStringLiteral("Connection failed: %1")
                      .arg(QString::fromStdString(oss.str())));
        qWarning() << "[MAVSDK] add_any_connection failed";
        m_mavsdk.reset();
        return;
    }

    setStatus(QStringLiteral("Waiting for vehicle…"));

    m_mavsdk->subscribe_on_new_system([this]() {
        auto systems = m_mavsdk->systems();
        if (systems.empty())
            return;

        auto system = systems.front();
        if (!system->is_connected())
            return;

        qDebug() << "[MAVSDK] Vehicle detected";

        m_telemetry = std::make_shared<Telemetry>(system);

        // Set rate to 20 Hz
        m_telemetry->set_rate_attitude_euler(20.0);

        // MAVSDK 3.x: subscribe_attitude_euler with AttitudeEuler struct
        m_telemetry->subscribe_attitude_euler([this](Telemetry::EulerAngle angle) {
            emit internalAttitudeUpdate(angle.roll_deg, angle.pitch_deg, angle.yaw_deg);
        });

        system->subscribe_is_connected([this](bool isConn) {
            if (!isConn) {
                QMetaObject::invokeMethod(this, [this]() {
                    setConnected(false);
                    setStatus(QStringLiteral("Vehicle disconnected"));
                }, Qt::QueuedConnection);
            }
        });

        QMetaObject::invokeMethod(this, [this]() {
            setConnected(true);
            setStatus(QStringLiteral("Connected — receiving attitude"));
        }, Qt::QueuedConnection);
    });
}

void MavlinkReceiver::stopListening()
{
    if (m_telemetry) {
        m_telemetry->subscribe_attitude_euler(nullptr);
        m_telemetry.reset();
    }
    if (m_mavsdk) {
        m_mavsdk.reset();
    }
    setConnected(false);
    setStatus(QStringLiteral("Disconnected"));
}

void MavlinkReceiver::applyAttitudeUpdate(float roll, float pitch, float yaw)
{
    m_roll  = roll;
    m_pitch = pitch;
    m_yaw   = yaw;
    emit attitudeChanged();
}

void MavlinkReceiver::setStatus(const QString &text)
{
    if (m_statusText != text) {
        m_statusText = text;
        emit statusTextChanged();
    }
}

void MavlinkReceiver::setConnected(bool v)
{
    if (m_connected != v) {
        m_connected = v;
        emit connectedChanged();
    }
}
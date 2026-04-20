#pragma once

#include <QObject>
#include <QThread>
#include <QtQml/qqmlregistration.h>

#include <mavsdk/mavsdk.h>
#include <mavsdk/component_type.h>
#include <mavsdk/plugins/telemetry/telemetry.h>

#include <memory>
#include <sstream>

class MavlinkReceiver : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(float   roll       READ roll       NOTIFY attitudeChanged)
    Q_PROPERTY(float   pitch      READ pitch      NOTIFY attitudeChanged)
    Q_PROPERTY(float   yaw        READ yaw        NOTIFY attitudeChanged)
    Q_PROPERTY(bool    connected  READ connected  NOTIFY connectedChanged)
    Q_PROPERTY(QString statusText READ statusText NOTIFY statusTextChanged)

public:
    explicit MavlinkReceiver(QObject *parent = nullptr);
    ~MavlinkReceiver();

    float   roll()       const { return m_roll;       }
    float   pitch()      const { return m_pitch;      }
    float   yaw()        const { return m_yaw;        }
    bool    connected()  const { return m_connected;  }
    QString statusText() const { return m_statusText; }

    // Called from QML: mavlink.startListening("udp://:14550")
    Q_INVOKABLE void startListening(const QString &connectionUrl = QStringLiteral("udp://:14550"));
    Q_INVOKABLE void stopListening();

signals:
    void attitudeChanged();
    void connectedChanged();
    void statusTextChanged();

    // Internal signal used to marshal MAVSDK thread → Qt main thread
    void internalAttitudeUpdate(float roll, float pitch, float yaw);

private slots:
    void applyAttitudeUpdate(float roll, float pitch, float yaw);

private:
    void setStatus(const QString &text);
    void setConnected(bool v);

    std::shared_ptr<mavsdk::Mavsdk>    m_mavsdk;
    std::shared_ptr<mavsdk::Telemetry> m_telemetry;

    float   m_roll       = 0.0f;
    float   m_pitch      = 0.0f;
    float   m_yaw        = 0.0f;
    bool    m_connected  = false;
    QString m_statusText = QStringLiteral("Disconnected");
};

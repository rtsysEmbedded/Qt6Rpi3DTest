#pragma once

#include <Qt3DRender/QGeometryRenderer>
#include <Qt3DCore/QGeometry>
#include <Qt3DCore/QAttribute>
#include <Qt3DCore/QBuffer>
#include <QtQml/qqmlregistration.h>
#include <QVector3D>
#include <QString>

// ObjMesh: loads an OBJ file directly into a Qt3D GeometryRenderer
// No scene parser plugin required — reads the file in C++ and builds
// vertex/index buffers manually.
//
// Usage in QML:
//   ObjMesh { id: myMesh; source: "/path/to/model.obj" }
//   components: [myMesh, material, transform]

class ObjMesh : public Qt3DRender::QGeometryRenderer
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QString source READ source WRITE setSource NOTIFY sourceChanged)

public:
    explicit ObjMesh(Qt3DCore::QNode *parent = nullptr);

    QString source() const { return m_source; }
    void setSource(const QString &path);

signals:
    void sourceChanged();

private:
    void load(const QString &path);

    QString m_source;
};

#include "objmesh.h"

#include <QFile>
#include <QTextStream>
#include <QDebug>
#include <QVector>
#include <Qt3DCore/QAttribute>
#include <Qt3DCore/QBuffer>
#include <Qt3DCore/QGeometry>

ObjMesh::ObjMesh(Qt3DCore::QNode *parent)
    : Qt3DRender::QGeometryRenderer(parent)
{
    setPrimitiveType(Qt3DRender::QGeometryRenderer::Triangles);
}

void ObjMesh::setSource(const QString &path)
{
    if (m_source == path)
        return;
    m_source = path;
    emit sourceChanged();
    load(path);
}

void ObjMesh::load(const QString &path)
{
    // Support both file:// URLs and plain paths
    QString filePath = path;
    if (filePath.startsWith("file://"))
        filePath = filePath.mid(7);

    QFile file(filePath);
    if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) {
        qWarning() << "[ObjMesh] Cannot open:" << filePath;
        return;
    }

    QVector<QVector3D> positions;
    QVector<QVector3D> normals;

    // Raw OBJ data
    QVector<QVector3D> rawPos;
    QVector<QVector3D> rawNorm;

    // Face indices: position index and normal index per vertex
    struct FaceVert { int p; int n; };
    QVector<FaceVert> faceVerts;

    QTextStream in(&file);
    while (!in.atEnd()) {
        QString line = in.readLine().trimmed();
        if (line.isEmpty() || line.startsWith('#'))
            continue;

        QStringList parts = line.split(' ', Qt::SkipEmptyParts);
        if (parts.isEmpty())
            continue;

        if (parts[0] == "v" && parts.size() >= 4) {
            rawPos.append(QVector3D(parts[1].toFloat(),
                                   parts[2].toFloat(),
                                   parts[3].toFloat()));
        }
        else if (parts[0] == "vn" && parts.size() >= 4) {
            rawNorm.append(QVector3D(parts[1].toFloat(),
                                    parts[2].toFloat(),
                                    parts[3].toFloat()));
        }
        else if (parts[0] == "f" && parts.size() >= 4) {
            // Triangulate — handle v, v/vt, v//vn, v/vt/vn
            // We only care about v and vn indices
            auto parseVert = [](const QString &token, int &pi, int &ni) {
                QStringList t = token.split('/');
                pi = t[0].toInt() - 1;  // OBJ is 1-based
                ni = (t.size() >= 3 && !t[2].isEmpty()) ? t[2].toInt() - 1 : -1;
            };

            // Fan triangulation for quads/ngons
            int p0, n0;
            parseVert(parts[1], p0, n0);

            for (int i = 2; i < parts.size() - 1; ++i) {
                int p1, n1, p2, n2;
                parseVert(parts[i],   p1, n1);
                parseVert(parts[i+1], p2, n2);
                faceVerts.append({p0, n0});
                faceVerts.append({p1, n1});
                faceVerts.append({p2, n2});
            }
        }
    }
    file.close();

    qDebug() << "[ObjMesh] Parsed" << rawPos.size() << "verts,"
             << rawNorm.size() << "normals,"
             << faceVerts.size() / 3 << "triangles";

    if (faceVerts.isEmpty()) {
        qWarning() << "[ObjMesh] No faces found in" << filePath;
        return;
    }

    // Build interleaved vertex buffer: position (3 floats) + normal (3 floats)
    const int stride = 6 * sizeof(float);
    QByteArray vertexData;
    vertexData.resize(faceVerts.size() * stride);
    float *vd = reinterpret_cast<float *>(vertexData.data());

    // Compute flat normals if file has no normals
    bool hasNormals = !rawNorm.isEmpty();

    for (int i = 0; i < faceVerts.size(); i += 3) {
        QVector3D p0 = rawPos.value(faceVerts[i].p);
        QVector3D p1 = rawPos.value(faceVerts[i+1].p);
        QVector3D p2 = rawPos.value(faceVerts[i+2].p);

        // Compute flat normal as fallback
        QVector3D flatNorm = QVector3D::normal(p0, p1, p2);

        for (int j = 0; j < 3; ++j) {
            QVector3D pos  = rawPos.value(faceVerts[i+j].p);
            QVector3D norm = hasNormals && faceVerts[i+j].n >= 0
                                 ? rawNorm.value(faceVerts[i+j].n)
                                 : flatNorm;

            *vd++ = pos.x();
            *vd++ = pos.y();
            *vd++ = pos.z();
            *vd++ = norm.x();
            *vd++ = norm.y();
            *vd++ = norm.z();
        }
    }

    // Build sequential index buffer
    QByteArray indexData;
    indexData.resize(faceVerts.size() * sizeof(uint32_t));
    uint32_t *id = reinterpret_cast<uint32_t *>(indexData.data());
    for (int i = 0; i < faceVerts.size(); ++i)
        *id++ = static_cast<uint32_t>(i);

    // Create Qt3D geometry
    auto *geometry = new Qt3DCore::QGeometry(this);

    auto *vertexBuffer = new Qt3DCore::QBuffer(geometry);
    vertexBuffer->setData(vertexData);

    auto *indexBuffer = new Qt3DCore::QBuffer(geometry);
    indexBuffer->setData(indexData);

    // Position attribute
    auto *posAttr = new Qt3DCore::QAttribute(geometry);
    posAttr->setName(Qt3DCore::QAttribute::defaultPositionAttributeName());
    posAttr->setVertexBaseType(Qt3DCore::QAttribute::Float);
    posAttr->setVertexSize(3);
    posAttr->setByteOffset(0);
    posAttr->setByteStride(stride);
    posAttr->setCount(static_cast<uint>(faceVerts.size()));
    posAttr->setBuffer(vertexBuffer);
    geometry->addAttribute(posAttr);

    // Normal attribute
    auto *normAttr = new Qt3DCore::QAttribute(geometry);
    normAttr->setName(Qt3DCore::QAttribute::defaultNormalAttributeName());
    normAttr->setVertexBaseType(Qt3DCore::QAttribute::Float);
    normAttr->setVertexSize(3);
    normAttr->setByteOffset(3 * sizeof(float));
    normAttr->setByteStride(stride);
    normAttr->setCount(static_cast<uint>(faceVerts.size()));
    normAttr->setBuffer(vertexBuffer);
    geometry->addAttribute(normAttr);

    // Index attribute
    auto *indexAttr = new Qt3DCore::QAttribute(geometry);
    indexAttr->setAttributeType(Qt3DCore::QAttribute::IndexAttribute);
    indexAttr->setVertexBaseType(Qt3DCore::QAttribute::UnsignedInt);
    indexAttr->setCount(static_cast<uint>(faceVerts.size()));
    indexAttr->setBuffer(indexBuffer);
    geometry->addAttribute(indexAttr);

    setGeometry(geometry);
    setVertexCount(faceVerts.size());

    qDebug() << "[ObjMesh] Geometry built successfully —"
             << faceVerts.size() / 3 << "triangles";
}

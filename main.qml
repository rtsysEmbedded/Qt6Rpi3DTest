import QtQuick
import QtQuick.Window
import QtQuick.Scene3D
import Qt3D.Core
import Qt3D.Render
import Qt3D.Input
import Qt3D.Extras

Window {
    id: root
    visible: true
    width: 800
    height: 600
    title: "Qt6 3D Test - RPi5"

    Scene3D {
        id: scene3d
        anchors.fill: parent
        aspects: ["render", "input", "logic"]
        focus: true

        Entity {
            id: sceneRoot

            Camera {
                id: camera
                projectionType: CameraLens.PerspectiveProjection
                fieldOfView: 45
                aspectRatio: scene3d.width / scene3d.height
                nearPlane: 0.1
                farPlane: 1000.0
                position: Qt.vector3d(0, 0, 10)
                viewCenter: Qt.vector3d(0, 0, 0)
            }

            RenderSettings {
                id: renderSettings
                activeFrameGraph: ForwardRenderer {
                    camera: camera
                    clearColor: "black"
                }
            }

            InputSettings {
                id: inputSettings
            }

            components: [
                renderSettings,
                inputSettings
            ]

            Entity {
                id: cubeEntity

                Transform {
                    id: cubeTransform
                }

                CuboidMesh {
                    id: cubeMesh
                }

                PhongMaterial {
                    id: cubeMaterial
                    diffuse: "orange"
                }

                components: [
                    cubeMesh,
                    cubeMaterial,
                    cubeTransform
                ]

                SequentialAnimation {
                    running: true
                    loops: Animation.Infinite

                    NumberAnimation {
                        target: cubeTransform
                        property: "rotationY"
                        from: 0
                        to: 360
                        duration: 4000
                    }
                }
            }
        }
    }
}
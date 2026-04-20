import QtQuick
import QtQuick.Window
import QtQuick.Scene3D
import Qt3D.Core
import Qt3D.Render
import Qt3D.Input
import Qt3D.Extras
import Qt3DTest

Window {
    id: root
    visible: true
    width: 1024
    height: 768
    title: "Drone Attitude Viewer - RPi5"

    //── MAVLink receiver ─────────────────────────────────────────────────────
    MavlinkReceiver {
        id: mavlink
        Component.onCompleted: mavlink.startListening("udpin://0.0.0.0:14550")
    }

    // ── HUD overlay ──────────────────────────────────────────────────────────
    Rectangle {
        z: 10
        width: 420
        height: 129
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.margins: 12
        color: "#BB000000"
        radius: 8

        Column {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 4

            Text {
                color: mavlink.connected ? "#00FF88" : "#FF4444"
                font.pixelSize: 13
                font.family: "monospace"
                text: (mavlink.connected ? "● " : "○ ") + mavlink.statusText
                elide: Text.ElideRight
                width: parent.width - 20
            }

            Text {
                color: "white"
                font.pixelSize: 13
                font.family: "monospace"
                text: "Roll  : " + mavlink.roll.toFixed(2)  + "°"
            }

            Text {
                color: "white"
                font.pixelSize: 13
                font.family: "monospace"
                text: "Pitch : " + mavlink.pitch.toFixed(2) + "°"
            }

            Text {
                color: "white"
                font.pixelSize: 13
                font.family: "monospace"
                text: "Yaw   : " + mavlink.yaw.toFixed(2)   + "°"
            }
        }
    }

    // ── 3D Scene ─────────────────────────────────────────────────────────────
    Scene3D {
        id: scene3d
        anchors.fill: parent
        aspects: ["render", "input", "logic"]
        focus: true
        multisample: true

        Entity {
            id: sceneRoot

            // ── Camera ───────────────────────────────────────────────────────
            Camera {
                id: camera
                projectionType: CameraLens.PerspectiveProjection
                fieldOfView: 50
                aspectRatio: scene3d.width / scene3d.height
                nearPlane: 1.0
                farPlane: 5000.0
                // STL largest dim = 246 units → camera at ~615 Z
                position: Qt.vector3d(0, 100, 615)
                viewCenter: Qt.vector3d(0, 0, 0)
                upVector: Qt.vector3d(0, 1, 0)
            }

            // ── Render settings ───────────────────────────────────────────────
            RenderSettings {
                id: renderSettings
                activeFrameGraph: ForwardRenderer {
                    camera: camera
                    clearColor: "#1a1a2e"
                }
            }

            // ── Camera controller (mouse/touch orbit) ────────────────────────
            OrbitCameraController {
                id: cameraController
                camera: camera
                linearSpeed: 50
                lookSpeed: 180
            }

            components: [renderSettings]

            // ── Drone STL entity ─────────────────────────────────────────────
            // Two-entity pattern:
            //   rotateEntity  → applies MAVLink attitude rotation at world origin
            //   centerEntity  → offsets the STL so its center sits at parent origin
            Entity {
                id: rotateEntity

                // Outer transform: attitude rotation (around world origin = drone center)
                Transform {
                    id: rotateTransform

                    // ArduPilot → Qt3D axis mapping:
                    //   roll  → X
                    //   yaw   → Y
                    //   pitch → Z (sign flipped: ArduPilot nose-down+ vs Qt nose-up+)
                    rotationX: mavlink.roll
                    rotationY: mavlink.yaw
                    rotationZ: -mavlink.pitch

                    Behavior on rotationX {
                        NumberAnimation { duration: 80; easing.type: Easing.OutQuad }
                    }
                    Behavior on rotationY {
                        NumberAnimation { duration: 80; easing.type: Easing.OutQuad }
                    }
                    Behavior on rotationZ {
                        NumberAnimation { duration: 80; easing.type: Easing.OutQuad }
                    }
                }

                components: [rotateTransform]

                // Inner entity: shifts OBJ so its geometric center is at (0,0,0)
                // STL centers — X:(17+89.66)/2=53.3  Y:(37+283)/2=160  Z:(-2.94+30)/2=13.5
                Entity {
                    id: centerEntity

                    Transform {
                        id: centerTransform
                        translation: Qt.vector3d(-53.3, -160.0, -13.5)
                    }

                    // Custom C++ loader — no scene parser plugin needed
                    ObjMesh {
                        id: droneMesh
                        source: "./DroneFull.obj"
                        //source: "qrc:/Qt3DTest/DroneFull.obj"
                    }

                    PhongMaterial {
                        id: droneMaterial
                        diffuse: "#4488CC"
                        specular: "#AACCFF"
                        shininess: 80
                        ambient: "#112233"
                    }

                    components: [droneMesh, droneMaterial, centerTransform]
                }
            }

            // ── Ground reference plane ────────────────────────────────────────
            Entity {
                id: groundEntity

                PlaneMesh {
                    id: groundMesh
                    width: 2000
                    height: 2000
                    meshResolution: Qt.size(10, 10)
                }

                PhongMaterial {
                    id: groundMaterial
                    diffuse: "#1a3a1a"
                    specular: "black"
                    ambient: "#0a0a0a"
                }

                Transform {
                    id: groundTransform
                    // STL Y bottom = 37, centered = 37-160 = -123 → place ground just below
                    translation: Qt.vector3d(0, -130, 0)
                }

                components: [groundMesh, groundMaterial, groundTransform]
            }

            // ── Directional light ─────────────────────────────────────────────
            Entity {
                id: lightEntity1

                DirectionalLight {
                    id: dirLight1
                    color: "white"
                    intensity: 0.8
                    worldDirection: Qt.vector3d(-1, -2, -1)
                }

                Transform {
                    id: lightTransform1
                    translation: Qt.vector3d(500, 500, 500)
                }

                components: [dirLight1, lightTransform1]
            }

            // ── Fill light ────────────────────────────────────────────────────
            Entity {
                id: lightEntity2

                DirectionalLight {
                    id: dirLight2
                    color: "#8899BB"
                    intensity: 0.4
                    worldDirection: Qt.vector3d(1, -1, 1)
                }

                Transform {
                    id: lightTransform2
                    translation: Qt.vector3d(-500, 300, -500)
                }

                components: [dirLight2, lightTransform2]
            }
        }
    }
}

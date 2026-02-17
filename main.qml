import QtQuick
import QtQuick.Window
import QtQuick.Scene3D
import QtQuick.Controls
import Qt3D.Core
import Qt3D.Render
import Qt3D.Extras
import Qt3DTest  // our app URI

Window {
    id: root
    visible: true
    width: 1024
    height: 768
    title: "Quadcopter Attitude Viewer - RPi5"

    // ── MAVLink receiver (C++ QML_ELEMENT) ──────────────────────────────────
    MavlinkReceiver {
        id: mavlink
        Component.onCompleted: mavlink.startListening("udp://:14550")
    }

    // ── HUD overlay ─────────────────────────────────────────────────────────
    Rectangle {
        id: hud
        z: 10
        width: 260
        height: 130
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

            // Camera
            Camera {
                id: camera
                projectionType: CameraLens.PerspectiveProjection
                fieldOfView: 50
                aspectRatio: scene3d.width / scene3d.height
                nearPlane: 0.1
                farPlane: 200.0
                position: Qt.vector3d(0, 4, 12)
                viewCenter: Qt.vector3d(0, 0, 0)
                upVector: Qt.vector3d(0, 1, 0)
            }

            // Render settings
            RenderSettings {
                id: renderSettings
                activeFrameGraph: ForwardRenderer {
                    id: forwardRenderer
                    camera: camera
                    clearColor: "#1a1a2e"
                }
            }

            components: [renderSettings]

            // ── Quadcopter root entity ─────────────────────────────────────
            Entity {
                id: quadRoot

                // Master transform — driven by MAVLink attitude
                Transform {
                    id: quadTransform

                    // ArduPilot convention:
                    //   roll  = rotation around X (right)
                    //   pitch = rotation around Y (forward) — note: ArduPilot pitch nose-down is positive
                    //   yaw   = rotation around Z (up)
                    //
                    // Qt3D applies rotations in order: X then Y then Z
                    rotationX: mavlink.roll
                    rotationY: mavlink.yaw
                    rotationZ: -mavlink.pitch   // flip sign: ArduPilot nose-down positive → Qt nose-up positive

                    // Smooth the incoming values with Behaviors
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

                components: [quadTransform]

                // ── Central body ──────────────────────────────────────────
                Entity {
                    id: bodyEntity

                    CuboidMesh {
                        id: bodyMesh
                        xExtent: 1.2
                        yExtent: 0.25
                        zExtent: 1.2
                    }

                    PhongMaterial {
                        id: bodyMaterial
                        diffuse: "#222244"
                        specular: "#8888FF"
                        shininess: 80
                    }

                    Transform {
                        id: bodyTransform
                    }

                    components: [bodyMesh, bodyMaterial, bodyTransform]
                }

                // ── Arm helper: creates one arm + motor + rotor ───────────
                // Front-Right arm (+X, -Z)
                Entity {
                    id: armFR

                    CylinderMesh {
                        id: armFRMesh
                        radius: 0.06
                        length: 2.2
                        rings: 4
                        slices: 8
                    }

                    PhongMaterial {
                        id: armFRMat
                        diffuse: "#444444"
                    }

                    Transform {
                        id: armFRTransform
                        rotationZ: 45
                        translation: Qt.vector3d(0.78, 0, -0.78)
                    }

                    components: [armFRMesh, armFRMat, armFRTransform]
                }

                // Front-Right motor housing
                Entity {
                    id: motorFR

                    CylinderMesh {
                        id: motorFRMesh
                        radius: 0.18
                        length: 0.22
                        rings: 2
                        slices: 12
                    }

                    PhongMaterial {
                        id: motorFRMat
                        diffuse: "#CC2222"
                        specular: "white"
                        shininess: 120
                    }

                    Transform {
                        id: motorFRTransform
                        translation: Qt.vector3d(1.4, 0.1, -1.4)
                    }

                    components: [motorFRMesh, motorFRMat, motorFRTransform]
                }

                // Front-Left arm (-X, -Z)
                Entity {
                    id: armFL

                    CylinderMesh {
                        id: armFLMesh
                        radius: 0.06
                        length: 2.2
                        rings: 4
                        slices: 8
                    }

                    PhongMaterial {
                        id: armFLMat
                        diffuse: "#444444"
                    }

                    Transform {
                        id: armFLTransform
                        rotationZ: -45
                        translation: Qt.vector3d(-0.78, 0, -0.78)
                    }

                    components: [armFLMesh, armFLMat, armFLTransform]
                }

                Entity {
                    id: motorFL

                    CylinderMesh {
                        id: motorFLMesh
                        radius: 0.18
                        length: 0.22
                        rings: 2
                        slices: 12
                    }

                    PhongMaterial {
                        id: motorFLMat
                        diffuse: "#CC2222"
                        specular: "white"
                        shininess: 120
                    }

                    Transform {
                        id: motorFLTransform
                        translation: Qt.vector3d(-1.4, 0.1, -1.4)
                    }

                    components: [motorFLMesh, motorFLMat, motorFLTransform]
                }

                // Rear-Right arm (+X, +Z)
                Entity {
                    id: armRR

                    CylinderMesh {
                        id: armRRMesh
                        radius: 0.06
                        length: 2.2
                        rings: 4
                        slices: 8
                    }

                    PhongMaterial {
                        id: armRRMat
                        diffuse: "#444444"
                    }

                    Transform {
                        id: armRRTransform
                        rotationZ: -45
                        translation: Qt.vector3d(0.78, 0, 0.78)
                    }

                    components: [armRRMesh, armRRMat, armRRTransform]
                }

                Entity {
                    id: motorRR

                    CylinderMesh {
                        id: motorRRMesh
                        radius: 0.18
                        length: 0.22
                        rings: 2
                        slices: 12
                    }

                    PhongMaterial {
                        id: motorRRMat
                        diffuse: "#333333"
                        specular: "white"
                        shininess: 120
                    }

                    Transform {
                        id: motorRRTransform
                        translation: Qt.vector3d(1.4, 0.1, 1.4)
                    }

                    components: [motorRRMesh, motorRRMat, motorRRTransform]
                }

                // Rear-Left arm (-X, +Z)
                Entity {
                    id: armRL

                    CylinderMesh {
                        id: armRLMesh
                        radius: 0.06
                        length: 2.2
                        rings: 4
                        slices: 8
                    }

                    PhongMaterial {
                        id: armRLMat
                        diffuse: "#444444"
                    }

                    Transform {
                        id: armRLTransform
                        rotationZ: 45
                        translation: Qt.vector3d(-0.78, 0, 0.78)
                    }

                    components: [armRLMesh, armRLMat, armRLTransform]
                }

                Entity {
                    id: motorRL

                    CylinderMesh {
                        id: motorRLMesh
                        radius: 0.18
                        length: 0.22
                        rings: 2
                        slices: 12
                    }

                    PhongMaterial {
                        id: motorRLMat
                        diffuse: "#333333"
                        specular: "white"
                        shininess: 120
                    }

                    Transform {
                        id: motorRLTransform
                        translation: Qt.vector3d(-1.4, 0.1, 1.4)
                    }

                    components: [motorRLMesh, motorRLMat, motorRLTransform]
                }

                // ── Rotors (spinning discs) ────────────────────────────────
                Entity {
                    id: rotorFR

                    CylinderMesh {
                        id: rotorFRMesh
                        radius: 0.55
                        length: 0.03
                        rings: 2
                        slices: 20
                    }

                    PhongAlphaMaterial {
                        id: rotorFRMat
                        diffuse: "#AADDFF"
                        alpha: 0.4
                    }

                    Transform {
                        id: rotorFRTransform
                        translation: Qt.vector3d(1.4, 0.22, -1.4)
                    }

                    components: [rotorFRMesh, rotorFRMat, rotorFRTransform]
                }

                Entity {
                    id: rotorFL

                    CylinderMesh {
                        id: rotorFLMesh
                        radius: 0.55
                        length: 0.03
                        rings: 2
                        slices: 20
                    }

                    PhongAlphaMaterial {
                        id: rotorFLMat
                        diffuse: "#AADDFF"
                        alpha: 0.4
                    }

                    Transform {
                        id: rotorFLTransform
                        translation: Qt.vector3d(-1.4, 0.22, -1.4)
                    }

                    components: [rotorFLMesh, rotorFLMat, rotorFLTransform]
                }

                Entity {
                    id: rotorRR

                    CylinderMesh {
                        id: rotorRRMesh
                        radius: 0.55
                        length: 0.03
                        rings: 2
                        slices: 20
                    }

                    PhongAlphaMaterial {
                        id: rotorRRMat
                        diffuse: "#AADDFF"
                        alpha: 0.4
                    }

                    Transform {
                        id: rotorRRTransform
                        translation: Qt.vector3d(1.4, 0.22, 1.4)
                    }

                    components: [rotorRRMesh, rotorRRMat, rotorRRTransform]
                }

                Entity {
                    id: rotorRL

                    CylinderMesh {
                        id: rotorRLMesh
                        radius: 0.55
                        length: 0.03
                        rings: 2
                        slices: 20
                    }

                    PhongAlphaMaterial {
                        id: rotorRLMat
                        diffuse: "#AADDFF"
                        alpha: 0.4
                    }

                    Transform {
                        id: rotorRLTransform
                        translation: Qt.vector3d(-1.4, 0.22, 1.4)
                    }

                    components: [rotorRLMesh, rotorRLMat, rotorRLTransform]
                }

                // ── Landing legs ──────────────────────────────────────────
                Entity {
                    id: legFront

                    CuboidMesh {
                        id: legFrontMesh
                        xExtent: 1.6
                        yExtent: 0.06
                        zExtent: 0.06
                    }

                    PhongMaterial {
                        id: legFrontMat
                        diffuse: "#555555"
                    }

                    Transform {
                        id: legFrontTransform
                        translation: Qt.vector3d(0, -0.28, -0.5)
                    }

                    components: [legFrontMesh, legFrontMat, legFrontTransform]
                }

                Entity {
                    id: legRear

                    CuboidMesh {
                        id: legRearMesh
                        xExtent: 1.6
                        yExtent: 0.06
                        zExtent: 0.06
                    }

                    PhongMaterial {
                        id: legRearMat
                        diffuse: "#555555"
                    }

                    Transform {
                        id: legRearTransform
                        translation: Qt.vector3d(0, -0.28, 0.5)
                    }

                    components: [legRearMesh, legRearMat, legRearTransform]
                }
            }

            // ── World grid (reference plane) ───────────────────────────────
            Entity {
                id: gridEntity

                PlaneMesh {
                    id: gridMesh
                    width: 20
                    height: 20
                    meshResolution: Qt.size(20, 20)
                }

                PhongMaterial {
                    id: gridMat
                    diffuse: "#1a3a1a"
                    specular: "black"
                }

                Transform {
                    id: gridTransform
                    translation: Qt.vector3d(0, -2.5, 0)
                }

                components: [gridMesh, gridMat, gridTransform]
            }

            // ── Directional light ──────────────────────────────────────────
            Entity {
                id: lightEntity

                DirectionalLight {
                    id: dirLight
                    color: "white"
                    intensity: 1.0
                    worldDirection: Qt.vector3d(-1, -2, -1)
                }

                Transform {
                    id: lightTransform
                    translation: Qt.vector3d(5, 10, 5)
                }

                components: [dirLight, lightTransform]
            }
        }
    }
}

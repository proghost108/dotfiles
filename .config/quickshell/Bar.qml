import QtQuick
import Quickshell

PanelWindow {
    id: bar

    anchors {
        top: true
        left: true
        right: true
    }

    margins {
        top: Theme.marginTop
        left: Theme.marginSide
        right: Theme.marginSide
    }

    implicitHeight: Theme.barHeight
    color: "transparent"

    Item {
        anchors.fill: parent

        // Left: Morphing workspace dots/pills + submap indicator
        Row {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.gap

            WorkspacesModule {}
            SubmapModule {}
            MediaModule {}

            Island {
                visible: Services.recording
                active: true
                horizontalPadding: 10

                Row {
                    anchors.centerIn: parent
                    spacing: 6

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 7
                        height: 7
                        radius: 4
                        color: Theme.inkBg

                        SequentialAnimation on opacity {
                            running: Services.recording
                            loops: Animation.Infinite
                            NumberAnimation { to: 0.2; duration: 550; easing.type: Easing.InOutSine }
                            NumberAnimation { to: 1.0; duration: 550; easing.type: Easing.InOutSine }
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "REC " + Services.recordingLabel
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize - 1
                        font.weight: Font.Bold
                        color: Theme.inkBg
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Services.stopRecording()
                }
            }
        }

        // Center: Editorial time/date + Calendar popup
        ClockModule {
            anchors.centerIn: parent
            barWindow: bar
        }

        // Right: Unified Status Capsule (+ Quick Control Drawer), Tray, Notification
        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.gap

            StatusCapsule {
                barWindow: bar
            }
            TrayModule {
                barWindow: bar
            }
            NotificationModule {}
        }
    }
}

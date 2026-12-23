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

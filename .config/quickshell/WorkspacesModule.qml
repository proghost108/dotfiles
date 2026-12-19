import QtQuick
import Quickshell.Hyprland

Island {
    id: root
    horizontalPadding: 10

    readonly property int maxWorkspaceId: {
        let maxId = 5;
        const list = Hyprland.workspaces.values;
        for (let i = 0; i < list.length; i++) {
            if (list[i].id > maxId && list[i].id < 100) {
                maxId = list[i].id;
            }
        }
        return maxId;
    }

    Row {
        anchors.centerIn: parent
        spacing: 6

        Repeater {
            model: root.maxWorkspaceId

            delegate: Item {
                id: slot
                required property int index
                readonly property int wsId: index + 1
                readonly property var wsObj: Hyprland.workspaces.values.find(w => w.id === wsId) ?? null
                readonly property bool isActive: Hyprland.focusedWorkspace?.id === wsId
                readonly property bool isOccupied: wsObj !== null
                readonly property bool isHovered: wsMouse.containsMouse

                implicitWidth: isActive ? 32 : (isHovered ? 24 : (isOccupied ? 14 : 7))
                implicitHeight: 22

                Behavior on implicitWidth {
                    NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
                }

                Rectangle {
                    id: pill
                    anchors.centerIn: parent
                    width: parent.implicitWidth
                    height: slot.isActive ? 20 : (slot.isHovered ? 20 : (slot.isOccupied ? 8 : 7))
                    radius: height / 2
                    clip: true

                    color: slot.isActive
                        ? Theme.paperFg
                        : (slot.isHovered
                            ? Theme.inkHover
                            : (slot.isOccupied ? Theme.paperMuted : Theme.paperDim))
                    border.width: (!slot.isActive && slot.isHovered) ? 1 : 0
                    border.color: Theme.inkBorder

                    Behavior on height {
                        NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
                    }
                    Behavior on color {
                        ColorAnimation { duration: 140 }
                    }

                    Text {
                        anchors.centerIn: parent
                        opacity: (pill.width >= 20 && (slot.isActive || slot.isHovered)) ? 1.0 : 0.0
                        visible: opacity > 0.02
                        text: slot.wsId.toString()
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        font.weight: slot.isActive ? Font.Bold : Font.Medium
                        color: slot.isActive ? Theme.inkBg : Theme.paperFg

                        Behavior on opacity {
                            NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
                        }
                    }
                }

                MouseArea {
                    id: wsMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Hyprland.dispatch("workspace " + slot.wsId)
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        onWheel: wheel => {
            if (wheel.angleDelta.y > 0) {
                Hyprland.dispatch("workspace e-1");
            } else if (wheel.angleDelta.y < 0) {
                Hyprland.dispatch("workspace e+1");
            }
        }
    }
}

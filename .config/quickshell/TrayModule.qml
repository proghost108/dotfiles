import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.SystemTray

Island {
    id: root
    horizontalPadding: 7
    visible: SystemTray.items.values.length > 0

    Row {
        anchors.centerIn: parent
        spacing: 6

        Repeater {
            model: SystemTray.items

            delegate: Item {
                id: trayDelegate
                required property var modelData

                width: 20
                height: 20

                QsMenuAnchor {
                    id: menuAnchor
                    anchor.item: trayDelegate
                    menu: trayDelegate.modelData.menu
                }

                Rectangle {
                    anchors.fill: parent
                    radius: 3
                    color: trayMouse.containsMouse ? Theme.inkHover : "transparent"
                }

                IconImage {
                    anchors.centerIn: parent
                    width: 15
                    height: 15
                    source: trayDelegate.modelData.icon
                }

                MouseArea {
                    id: trayMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => {
                        const item = trayDelegate.modelData;
                        if (mouse.button === Qt.RightButton || (mouse.button === Qt.LeftButton && item.onlyMenu)) {
                            if (item.hasMenu) {
                                menuAnchor.open();
                            }
                        } else if (mouse.button === Qt.MiddleButton) {
                            item.secondaryActivate();
                        } else {
                            item.activate();
                        }
                    }
                }
            }
        }
    }
}

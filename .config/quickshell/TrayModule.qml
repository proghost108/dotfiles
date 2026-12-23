import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.SystemTray

Island {
    id: root

    required property var barWindow

    horizontalPadding: 7
    visible: SystemTray.items.values.length > 0

    // --- Shared tooltip state ---
    property var hoveredItem: null
    property real hoveredCenterX: 0

    function cleanText(s) {
        if (!s) return "";
        return String(s).replace(/<[^>]*>/g, "").replace(/\s+/g, " ").trim();
    }

    function itemTitle(item) {
        if (!item) return "";
        return cleanText(item.tooltipTitle) || cleanText(item.title) || cleanText(item.id);
    }

    function itemDesc(item) {
        if (!item) return "";
        const t = itemTitle(item);
        const d = cleanText(item.tooltipDescription);
        return (d && d !== t) ? d : "";
    }

    Timer {
        id: tooltipTimer
        interval: 350
        repeat: false
        onTriggered: {
            if (root.hoveredItem && root.itemTitle(root.hoveredItem) !== "") {
                tooltipPopup.visible = true;
            }
        }
    }

    // --- Tray icons row ---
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

                // Native Quickshell DBusMenu popup (handles clicks, submenus, checks, and dismissal natively)
                QsMenuAnchor {
                    id: menuAnchor
                    menu: trayDelegate.modelData.menu
                    anchor.window: root.barWindow
                    anchor.edges: Edges.Bottom
                    anchor.gravity: Edges.Bottom
                }

                Rectangle {
                    anchors.fill: parent
                    radius: 3
                    color: (trayMouse.containsMouse || menuAnchor.visible)
                        ? Theme.inkHover
                        : "transparent"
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

                    onEntered: {
                        if (menuAnchor.visible) return;
                        const pt = trayDelegate.mapToItem(null, trayDelegate.width / 2, 0);
                        root.hoveredItem = trayDelegate.modelData;
                        root.hoveredCenterX = pt.x;
                        tooltipTimer.restart();
                    }

                    onExited: {
                        if (root.hoveredItem === trayDelegate.modelData) {
                            tooltipTimer.stop();
                            tooltipPopup.visible = false;
                            root.hoveredItem = null;
                        }
                    }

                    onClicked: mouse => {
                        tooltipTimer.stop();
                        tooltipPopup.visible = false;

                        const item = trayDelegate.modelData;
                        if (mouse.button === Qt.RightButton || (mouse.button === Qt.LeftButton && item.onlyMenu)) {
                            const pt = trayDelegate.mapToItem(null, Math.round(trayDelegate.width / 2), trayDelegate.height);
                            if (item.hasMenu && item.menu) {
                                menuAnchor.anchor.rect.x = Math.round(pt.x);
                                menuAnchor.anchor.rect.y = Math.round((root.barWindow ? root.barWindow.height : pt.y) + 4);
                                menuAnchor.anchor.rect.width = 1;
                                menuAnchor.anchor.rect.height = 1;
                                menuAnchor.open();
                            } else if (root.barWindow) {
                                item.display(root.barWindow, Math.round(pt.x), Math.round(pt.y));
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

    // --- E-ink hover tooltip ---
    PopupWindow {
        id: tooltipPopup
        visible: false
        color: "transparent"
        implicitWidth: Math.min(280, Math.max(80, ttCol.width + 20))
        implicitHeight: ttCol.implicitHeight + 12

        anchor.window: root.barWindow
        anchor.rect.x: {
            const winW = root.barWindow ? root.barWindow.width : 1920;
            const ideal = Math.round(root.hoveredCenterX - implicitWidth / 2);
            return Math.max(0, Math.min(winW - implicitWidth, ideal));
        }
        anchor.rect.y: (root.barWindow ? root.barWindow.height : Theme.barHeight) + 6

        Rectangle {
            anchors.fill: parent
            radius: 6
            color: Theme.inkBg
            border.width: 1
            border.color: Theme.inkBorder

            Column {
                id: ttCol
                anchors.centerIn: parent
                spacing: 2
                width: Math.min(260, Math.max(ttTitle.implicitWidth, ttDesc.visible ? ttDesc.implicitWidth : 0))

                Text {
                    id: ttTitle
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: root.itemTitle(root.hoveredItem)
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    font.weight: Font.Bold
                    color: Theme.paperFg
                }

                Text {
                    id: ttDesc
                    readonly property string desc: root.itemDesc(root.hoveredItem)
                    visible: desc !== ""
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: desc
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                    color: Theme.paperMuted
                }
            }
        }
    }
}

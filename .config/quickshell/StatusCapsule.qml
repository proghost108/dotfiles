import QtQuick
import Quickshell
import Quickshell.Hyprland

Item {
    id: root

    required property var barWindow
    implicitWidth: statusIsland.implicitWidth
    implicitHeight: Theme.barHeight

    function volumeGlyph() {
        if (Services.muted || Services.volume === 0) return "󰝟";
        if (Services.volume < 35) return "󰕿";
        if (Services.volume < 70) return "󰖀";
        return "󰕾";
    }

    function netGlyph() {
        if (Services.netType === "ethernet") return "󰈀";
        if (Services.netType === "offline") return "󰤭";
        if (Services.netSignal >= 75) return "󰤨";
        if (Services.netSignal >= 50) return "󰤥";
        if (Services.netSignal >= 25) return "󰤢";
        return "󰤟";
    }

    function btGlyph() {
        if (!Services.btPowered) return "󰂲";
        return Services.btDevice !== "" ? "󰂱" : "󰂯";
    }

    Island {
        id: statusIsland
        horizontalPadding: 12
        hovered: capsuleMouse.containsMouse
        active: drawer.visible

        Row {
            anchors.centerIn: parent
            spacing: 10

            // Audio segment
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 5

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.volumeGlyph()
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize + 2
                    color: drawer.visible ? Theme.inkBg : (Services.muted ? Theme.paperDim : Theme.paperFg)
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Services.muted ? "--" : (Services.volume + "%")
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize
                    font.weight: Font.Medium
                    color: drawer.visible ? Theme.inkBg : (Services.muted ? Theme.paperDim : Theme.paperFg)
                }
            }

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 1
                height: 12
                color: drawer.visible ? Theme.inkBg : Theme.inkDivider
            }

            // Network glyph
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.netGlyph()
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize + 2
                color: drawer.visible ? Theme.inkBg : (Services.netType === "offline" ? Theme.paperDim : Theme.paperFg)
            }

            // Bluetooth glyph
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.btGlyph()
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize + 2
                color: drawer.visible ? Theme.inkBg : (Services.btPowered ? Theme.paperFg : Theme.paperDim)
            }

            // Optional battery segment
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                visible: Services.hasBattery
                width: 1
                height: 12
                color: drawer.visible ? Theme.inkBg : Theme.inkDivider
            }

            Row {
                anchors.verticalCenter: parent.verticalCenter
                visible: Services.hasBattery
                spacing: 4

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Services.batteryCharging ? "󰂄" : "󰁹"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize + 1
                    color: drawer.visible ? Theme.inkBg : Theme.paperFg
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Services.batteryPercent + "%"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize
                    color: drawer.visible ? Theme.inkBg : Theme.paperFg
                }
            }
        }

        MouseArea {
            id: capsuleMouse
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton) {
                    Services.toggleMute();
                } else {
                    drawer.visible = !drawer.visible;
                }
            }
            onWheel: wheel => {
                if (wheel.angleDelta.y > 0) {
                    Services.stepVolume(0.02);
                } else if (wheel.angleDelta.y < 0) {
                    Services.stepVolume(-0.02);
                }
            }
        }
    }

    HyprlandFocusGrab {
        windows: [root.barWindow, drawer]
        active: drawer.visible
        onCleared: drawer.visible = false
    }

    // Quick Control Center Drawer
    PopupWindow {
        id: drawer
        visible: false
        color: "transparent"
        implicitWidth: 288
        implicitHeight: drawerCol.implicitHeight + 24

        anchor.window: root.barWindow
        anchor.rect.x: Math.max(0, Math.round(root.mapToItem(null, root.width, 0).x - implicitWidth))
        anchor.rect.y: root.barWindow.height + 6

        onVisibleChanged: {
            if (visible) drawerKeyScope.forceActiveFocus();
        }

        Rectangle {
            anchors.fill: parent
            color: Theme.inkBg
            border.width: 1
            border.color: Theme.inkBorder
            radius: Theme.cardRadius

            Item {
                id: drawerKeyScope
                anchors.fill: parent
                focus: drawer.visible
                Keys.onEscapePressed: event => {
                    drawer.visible = false;
                    event.accepted = true;
                }
            }

            Column {
                id: drawerCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 12
                spacing: 10

                // --- Volume Slider Card ---
                Rectangle {
                    width: parent.width
                    height: 58
                    radius: 6
                    color: Theme.inkSurface
                    border.width: 1
                    border.color: Theme.inkDivider

                    Column {
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 8

                        Item {
                            width: parent.width
                            height: 16

                            Text {
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.volumeGlyph() + "  AUDIO"
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                font.weight: Font.Bold
                                color: Theme.paperMuted
                            }

                            Text {
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                text: Services.muted ? "MUTED" : (Services.volume + "%")
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                font.weight: Font.Bold
                                color: Services.muted ? Theme.paperDim : Theme.paperFg
                            }
                        }

                        // Interactive e-ink slider track
                        Item {
                            id: sliderBox
                            width: parent.width
                            height: 14

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width
                                height: 6
                                radius: 3
                                color: Theme.inkBg
                                border.width: 1
                                border.color: Theme.inkDivider

                                Rectangle {
                                    anchors.left: parent.left
                                    anchors.top: parent.top
                                    anchors.bottom: parent.bottom
                                    width: Math.round(parent.width * (Services.muted ? 0 : Math.min(1, Services.volume / 100)))
                                    radius: 3
                                    color: Theme.paperFg
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onPressed: mouse => Services.setVolume(mouse.x / width)
                                onPositionChanged: mouse => {
                                    if (pressed) Services.setVolume(mouse.x / width);
                                }
                            }
                        }
                    }
                }

                // --- Connectivity Cards (Wi-Fi + Bluetooth) ---
                Row {
                    width: parent.width
                    spacing: 8

                    // Wi-Fi card
                    Rectangle {
                        width: (parent.width - 8) / 2
                        height: 60
                        radius: 6
                        color: Services.wifiEnabled ? Theme.paperFg : Theme.inkSurface
                        border.width: 1
                        border.color: Services.wifiEnabled ? Theme.paperFg : Theme.inkDivider

                        Behavior on color { ColorAnimation { duration: 140 } }

                        Column {
                            anchors.left: parent.left
                            anchors.right: wifiGear.left
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.leftMargin: 10
                            anchors.rightMargin: 4
                            spacing: 3

                            Text {
                                text: root.netGlyph() + "  NET"
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                font.weight: Font.Bold
                                color: Services.wifiEnabled ? Theme.inkBg : Theme.paperFg
                            }

                            Text {
                                width: parent.width
                                elide: Text.ElideRight
                                text: Services.netLabel
                                font.family: Theme.fontFamily
                                font.pixelSize: 10
                                color: Services.wifiEnabled ? Theme.inkHover : Theme.paperMuted
                            }
                        }

                        MouseArea {
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            anchors.right: wifiGear.left
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Services.toggleWifi()
                        }

                        Rectangle {
                            id: wifiGear
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.rightMargin: 6
                            width: 22
                            height: 22
                            radius: 4
                            color: wifiGearMouse.containsMouse ? (Services.wifiEnabled ? Theme.paperMuted : Theme.inkHover) : "transparent"

                            Text {
                                anchors.centerIn: parent
                                text: ""
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                color: Services.wifiEnabled ? Theme.inkBg : Theme.paperMuted
                            }

                            MouseArea {
                                id: wifiGearMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    drawer.visible = false;
                                    Quickshell.execDetached(["nm-connection-editor"]);
                                }
                            }
                        }
                    }

                    // Bluetooth card
                    Rectangle {
                        width: (parent.width - 8) / 2
                        height: 60
                        radius: 6
                        color: Services.btPowered ? Theme.paperFg : Theme.inkSurface
                        border.width: 1
                        border.color: Services.btPowered ? Theme.paperFg : Theme.inkDivider

                        Behavior on color { ColorAnimation { duration: 140 } }

                        Column {
                            anchors.left: parent.left
                            anchors.right: btGear.left
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.leftMargin: 10
                            anchors.rightMargin: 4
                            spacing: 3

                            Text {
                                text: root.btGlyph() + "  BT"
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                font.weight: Font.Bold
                                color: Services.btPowered ? Theme.inkBg : Theme.paperFg
                            }

                            Text {
                                width: parent.width
                                elide: Text.ElideRight
                                text: !Services.btPowered ? "Off" : (Services.btDevice !== "" ? Services.btDevice : "Ready")
                                font.family: Theme.fontFamily
                                font.pixelSize: 10
                                color: Services.btPowered ? Theme.inkHover : Theme.paperMuted
                            }
                        }

                        MouseArea {
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            anchors.right: btGear.left
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Services.toggleBluetooth()
                        }

                        Rectangle {
                            id: btGear
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.rightMargin: 6
                            width: 22
                            height: 22
                            radius: 4
                            color: btGearMouse.containsMouse ? (Services.btPowered ? Theme.paperMuted : Theme.inkHover) : "transparent"

                            Text {
                                anchors.centerIn: parent
                                text: ""
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                color: Services.btPowered ? Theme.inkBg : Theme.paperMuted
                            }

                            MouseArea {
                                id: btGearMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    drawer.visible = false;
                                    Quickshell.execDetached(["blueman-manager"]);
                                }
                            }
                        }
                    }
                }

                // --- Power Profiles Switcher ---
                Row {
                    width: parent.width
                    spacing: 6

                    Repeater {
                        model: Services.hasPerformanceProfile
                            ? [
                                { label: "Saver", prof: 0 },
                                { label: "Balanced", prof: 1 },
                                { label: "Perf", prof: 2 }
                              ]
                            : [
                                { label: "Saver", prof: 0 },
                                { label: "Balanced", prof: 1 }
                              ]

                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool isCur: Services.powerProfile === modelData.prof
                            width: (drawerCol.width - (Services.hasPerformanceProfile ? 12 : 6)) / (Services.hasPerformanceProfile ? 3 : 2)
                            height: 28
                            radius: 6
                            color: isCur ? Theme.paperFg : (profMouse.containsMouse ? Theme.inkHover : Theme.inkSurface)
                            border.width: 1
                            border.color: isCur ? Theme.paperFg : Theme.inkDivider

                            Behavior on color { ColorAnimation { duration: 120 } }

                            Text {
                                anchors.centerIn: parent
                                text: modelData.label
                                font.family: Theme.fontFamily
                                font.pixelSize: 10
                                font.weight: isCur ? Font.Bold : Font.Medium
                                color: isCur ? Theme.inkBg : Theme.paperMuted
                            }

                            MouseArea {
                                id: profMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Services.setPowerProfile(modelData.prof)
                            }
                        }
                    }
                }

                // --- Session Actions Strip ---
                Row {
                    width: parent.width
                    spacing: 6

                    Repeater {
                        model: [
                            { icon: "󰌾", label: "Lock", id: "lock" },
                            { icon: "󰒲", label: "Sleep", cmd: ["systemctl", "suspend"] },
                            { icon: "󰜉", label: "Reboot", cmd: ["systemctl", "reboot"] },
                            { icon: "󰐥", label: "Off", cmd: ["systemctl", "poweroff"] }
                        ]

                        delegate: Rectangle {
                            required property var modelData
                            width: (drawerCol.width - 18) / 4
                            height: 34
                            radius: 6
                            color: pwrMouse.containsMouse ? Theme.paperFg : Theme.inkSurface
                            border.width: 1
                            border.color: pwrMouse.containsMouse ? Theme.paperFg : Theme.inkDivider

                            Behavior on color { ColorAnimation { duration: 120 } }

                            Row {
                                anchors.centerIn: parent
                                spacing: 4

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: modelData.icon
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                    color: pwrMouse.containsMouse ? Theme.inkBg : Theme.paperFg
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: modelData.label
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 10
                                    font.weight: Font.Medium
                                    color: pwrMouse.containsMouse ? Theme.inkBg : Theme.paperMuted
                                }
                            }

                            MouseArea {
                                id: pwrMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    drawer.visible = false;
                                    if (modelData.id === "lock") {
                                        LockContext.lock();
                                    } else {
                                        Quickshell.execDetached(modelData.cmd);
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

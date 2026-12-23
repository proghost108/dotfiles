import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: win

    property bool open: false
    property string query: ""

    visible: open || backdrop.opacity > 0.01
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "qs-cheatsheet"

    readonly property var allEntries: [
        // Essentials
        { group: "ESSENTIALS", keys: "ALT + Enter", desc: "Open terminal (kitty)" },
        { group: "ESSENTIALS", keys: "ALT + Shift + Enter", desc: "Open browser (Helium)" },
        { group: "ESSENTIALS", keys: "ALT + E", desc: "Open file manager (Nautilus)" },
        { group: "ESSENTIALS", keys: "ALT + Q", desc: "Close focused window" },
        { group: "ESSENTIALS", keys: "ALT + L", desc: "Lock screen" },
        { group: "ESSENTIALS", keys: "ALT + R", desc: "Restart Quickshell" },
        { group: "ESSENTIALS", keys: "ALT + M", desc: "Exit Hyprland" },

        // Overlays & Capture
        { group: "OVERLAYS & CAPTURE", keys: "ALT + D", desc: "App launcher" },
        { group: "OVERLAYS & CAPTURE", keys: "ALT + V", desc: "Clipboard history" },
        { group: "OVERLAYS & CAPTURE", keys: "ALT + W", desc: "Wallpaper picker" },
        { group: "OVERLAYS & CAPTURE", keys: "ALT + B", desc: "Bluetooth manager" },
        { group: "OVERLAYS & CAPTURE", keys: "ALT + A", desc: "Per-app audio mixer" },
        { group: "OVERLAYS & CAPTURE", keys: "ALT + N", desc: "Toggle notifications (SwayNC)" },
        { group: "OVERLAYS & CAPTURE", keys: "ALT + X", desc: "Power menu" },
        { group: "OVERLAYS & CAPTURE", keys: "ALT + /", desc: "Keybind cheatsheet" },
        { group: "OVERLAYS & CAPTURE", keys: "ALT + Shift + P", desc: "Screenshot & record hub" },
        { group: "OVERLAYS & CAPTURE", keys: "ALT + Shift + N", desc: "Quick-note scratchpad" },
        { group: "OVERLAYS & CAPTURE", keys: "ALT + I", desc: "System monitor" },
        { group: "OVERLAYS & CAPTURE", keys: "Print", desc: "Region screenshot (annotate)" },
        { group: "OVERLAYS & CAPTURE", keys: "Shift + Print", desc: "Fullscreen screenshot to clipboard" },

        // Windows & Layout
        { group: "WINDOWS & LAYOUT", keys: "ALT + Arrows", desc: "Move focus" },
        { group: "WINDOWS & LAYOUT", keys: "ALT + Shift + Arrows", desc: "Move active window" },
        { group: "WINDOWS & LAYOUT", keys: "ALT + T", desc: "Toggle floating" },
        { group: "WINDOWS & LAYOUT", keys: "ALT + F", desc: "Toggle fullscreen" },
        { group: "WINDOWS & LAYOUT", keys: "ALT + P", desc: "Toggle pseudotile" },
        { group: "WINDOWS & LAYOUT", keys: "ALT + J", desc: "Toggle split direction" },
        { group: "WINDOWS & LAYOUT", keys: "ALT + Drag (LMB/RMB)", desc: "Move / resize floating window" },

        // Resize Mode
        { group: "RESIZE MODE", keys: "ALT + Shift + R", desc: "Enter resize submap" },
        { group: "RESIZE MODE", keys: "Arrows / h j k l", desc: "Resize window" },
        { group: "RESIZE MODE", keys: "Esc / Enter", desc: "Exit resize submap" },

        // Workspaces
        { group: "WORKSPACES", keys: "ALT + 1..0", desc: "Switch workspace" },
        { group: "WORKSPACES", keys: "ALT + Shift + 1..0", desc: "Send window to workspace" },
        { group: "WORKSPACES", keys: "ALT + Scroll", desc: "Cycle workspaces" },
        { group: "WORKSPACES", keys: "ALT + S", desc: "Toggle scratchpad" },
        { group: "WORKSPACES", keys: "ALT + Shift + S", desc: "Send window to scratchpad" },

        // System
        { group: "SYSTEM", keys: "Super + Shift + N", desc: "Toggle night light (hyprsunset)" },
        { group: "SYSTEM", keys: "XF86 Audio / Mic", desc: "Volume & mute controls" },
        { group: "SYSTEM", keys: "XF86 Brightness", desc: "Screen brightness" },
        { group: "SYSTEM", keys: "XF86 Media", desc: "Play / Pause / Next / Prev" }
    ]

    readonly property var displayRows: {
        const q = query.trim().toLowerCase();
        const filtered = q === ""
            ? allEntries
            : allEntries.filter(e =>
                e.keys.toLowerCase().indexOf(q) !== -1 ||
                e.desc.toLowerCase().indexOf(q) !== -1 ||
                e.group.toLowerCase().indexOf(q) !== -1);
        const rows = [];
        let lastGroup = "";
        for (let i = 0; i < filtered.length; i++) {
            const item = filtered[i];
            if (item.group !== lastGroup) {
                rows.push({ isHeader: true, title: item.group });
                lastGroup = item.group;
            }
            rows.push({ isHeader: false, keys: item.keys, desc: item.desc });
        }
        return rows;
    }

    function show() {
        query = "";
        open = true;
        searchInput.forceActiveFocus();
        focusTimer.restart();
    }

    function hide() {
        open = false;
    }

    function toggle() {
        if (open) hide(); else show();
    }

    onVisibleChanged: {
        if (visible && open) searchInput.forceActiveFocus();
    }

    Timer {
        id: focusTimer
        interval: 60
        onTriggered: {
            if (win.open) searchInput.forceActiveFocus();
        }
    }

    IpcHandler {
        target: "cheatsheet"
        function toggle(): void { win.toggle(); }
        function open(): void { win.show(); }
        function close(): void { win.hide(); }
    }

    Rectangle {
        id: backdrop
        anchors.fill: parent
        color: Qt.rgba(0.02, 0.02, 0.02, 0.56)
        opacity: win.open ? 1.0 : 0.0

        Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

        MouseArea {
            anchors.fill: parent
            onClicked: win.hide()
        }
    }

    Rectangle {
        width: Math.min(parent.width - 48, 640)
        height: Math.min(parent.height - 88, 560)
        anchors.centerIn: parent
        anchors.verticalCenterOffset: win.open ? -16 : 0
        opacity: win.open ? 1.0 : 0.0
        radius: 22
        color: Qt.rgba(0.04, 0.04, 0.04, 0.94)
        border.width: 1
        border.color: Qt.rgba(0.92, 0.92, 0.89, 0.16)
        clip: true

        Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
        Behavior on anchors.verticalCenterOffset { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

        MouseArea { anchors.fill: parent }

        Column {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 12

            // Search bar
            Rectangle {
                width: parent.width
                height: 44
                radius: 22
                color: Theme.inkSurface
                border.width: 1
                border.color: searchInput.activeFocus ? Qt.rgba(0.92, 0.92, 0.89, 0.45) : Theme.inkBorder

                Text {
                    id: iconTxt
                    anchors.left: parent.left
                    anchors.leftMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    text: "󰌌"
                    font.family: Theme.fontFamily
                    font.pixelSize: 15
                    color: Theme.paperMuted
                }

                TextInput {
                    id: searchInput
                    anchors.left: iconTxt.right
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.leftMargin: 10
                    anchors.rightMargin: 14
                    verticalAlignment: TextInput.AlignVCenter
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    color: Theme.paperFg
                    text: win.query
                    focus: win.open
                    onTextChanged: win.query = text

                    Keys.priority: Keys.BeforeItem
                    Keys.onEscapePressed: event => { win.hide(); event.accepted = true; }
                }

                Text {
                    anchors.left: iconTxt.right
                    anchors.leftMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    visible: searchInput.text.length === 0
                    text: "Filter keybinds…"
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    color: Theme.paperDim
                }
            }

            ListView {
                id: listView
                width: parent.width
                height: parent.height - 80
                clip: true
                spacing: 4
                model: win.displayRows

                delegate: Item {
                    id: row
                    required property var modelData
                    width: listView.width
                    height: modelData.isHeader ? 26 : 32

                    // Section header
                    Text {
                        visible: row.modelData.isHeader
                        anchors.left: parent.left
                        anchors.leftMargin: 8
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 4
                        text: row.modelData.title || ""
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                        font.weight: Font.Bold
                        font.letterSpacing: 1.4
                        color: Theme.paperMuted
                    }

                    // Keybind entry
                    Rectangle {
                        visible: !row.modelData.isHeader
                        anchors.fill: parent
                        radius: 8
                        color: Theme.inkSurface
                        border.width: 1
                        border.color: Theme.inkDivider

                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: 12
                            anchors.right: keyBadge.left
                            anchors.rightMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            elide: Text.ElideRight
                            text: row.modelData.desc || ""
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            color: Theme.paperFg
                        }

                        Rectangle {
                            id: keyBadge
                            anchors.right: parent.right
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            height: 20
                            width: keyText.implicitWidth + 14
                            radius: 5
                            color: Theme.inkBg
                            border.width: 1
                            border.color: Theme.inkBorder

                            Text {
                                id: keyText
                                anchors.centerIn: parent
                                text: row.modelData.keys || ""
                                font.family: Theme.fontFamily
                                font.pixelSize: 10
                                font.weight: Font.Bold
                                color: Theme.paperFg
                            }
                        }
                    }
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "type to filter  ·  esc close"
                font.family: Theme.fontFamily
                font.pixelSize: 9
                font.letterSpacing: 0.4
                color: Theme.paperDim
            }
        }
    }
}

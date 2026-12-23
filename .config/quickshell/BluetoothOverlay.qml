import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Bluetooth

PanelWindow {
    id: win

    property bool open: false
    property int selectedIndex: 0
    property bool _startedScan: false

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool btEnabled: adapter !== null && adapter.enabled
    readonly property bool btDiscovering: adapter !== null && adapter.discovering

    readonly property var sortedDevices: {
        if (!adapter || !adapter.devices) return [];
        const raw = adapter.devices.values;
        const list = [];
        for (let i = 0; i < raw.length; i++) {
            const d = raw[i];
            if (!d) continue;
            list.push(d);
        }
        list.sort((a, b) => {
            const rank = dev => {
                if (dev.connected) return 0;
                if (dev.state === BluetoothDeviceState.Connecting || dev.pairing) return 1;
                if (dev.paired || dev.bonded) return 2;
                const label = (dev.name || dev.deviceName || "").trim();
                return label !== "" && label !== dev.address ? 3 : 4;
            };
            const ra = rank(a);
            const rb = rank(b);
            if (ra !== rb) return ra - rb;
            const na = (a.name || a.deviceName || a.address || "").toLowerCase();
            const nb = (b.name || b.deviceName || b.address || "").toLowerCase();
            return na.localeCompare(nb);
        });
        return list;
    }

    visible: open || backdrop.opacity > 0.01
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "qs-bluetooth"

    function deviceLabel(d) {
        if (!d) return "";
        const n = (d.name || d.deviceName || "").trim();
        return n !== "" ? n : d.address;
    }

    function deviceGlyph(d) {
        if (!d) return "󰂯";
        const hint = ((d.icon || "") + " " + (d.name || "") + " " + (d.deviceName || "")).toLowerCase();
        if (hint.indexOf("headset") !== -1) return "󰋎";
        if (hint.indexOf("headphone") !== -1 || hint.indexOf("audio-card") !== -1 || hint.indexOf("buds") !== -1 || hint.indexOf("airpods") !== -1) return "󰋋";
        if (hint.indexOf("speaker") !== -1 || hint.indexOf("soundbar") !== -1) return "󰓃";
        if (hint.indexOf("mouse") !== -1) return "󰍽";
        if (hint.indexOf("keyboard") !== -1) return "󰌌";
        if (hint.indexOf("phone") !== -1) return "󰏲";
        if (hint.indexOf("gaming") !== -1 || hint.indexOf("gamepad") !== -1 || hint.indexOf("controller") !== -1) return "󰊖";
        if (hint.indexOf("watch") !== -1) return "󰢗";
        if (hint.indexOf("computer") !== -1 || hint.indexOf("laptop") !== -1) return "󰟀";
        return "󰂯";
    }

    function statusText(d) {
        if (!d) return "";
        if (d.pairing) return "Pairing…";
        if (d.state === BluetoothDeviceState.Connecting) return "Connecting…";
        if (d.state === BluetoothDeviceState.Disconnecting) return "Disconnecting…";
        if (d.connected) {
            if (d.batteryAvailable) {
                const pct = Math.round(d.battery <= 1.0 ? d.battery * 100 : d.battery);
                return "Connected · " + pct + "%";
            }
            return "Connected";
        }
        if (d.paired || d.bonded) return "Paired · " + d.address;
        return d.address;
    }

    function actionLabel(d) {
        if (!d) return "";
        if (d.pairing) return "CANCEL";
        if (d.state === BluetoothDeviceState.Connecting) return "…";
        if (d.state === BluetoothDeviceState.Disconnecting) return "…";
        if (d.connected) return "DISCONNECT";
        if (d.paired || d.bonded) return "CONNECT";
        return "PAIR";
    }

    function activateDevice(d) {
        if (!d || !btEnabled) return;
        if (d.pairing) {
            d.cancelPair();
        } else if (d.connected) {
            d.disconnect();
        } else if (d.paired || d.bonded) {
            d.connect();
        } else {
            d.trusted = true;
            d.pair();
        }
    }

    function activateSelected() {
        if (sortedDevices.length === 0) return;
        const idx = Math.max(0, Math.min(selectedIndex, sortedDevices.length - 1));
        activateDevice(sortedDevices[idx]);
    }

    function forgetSelected() {
        if (sortedDevices.length === 0) return;
        const idx = Math.max(0, Math.min(selectedIndex, sortedDevices.length - 1));
        const d = sortedDevices[idx];
        if (d && (d.paired || d.bonded)) {
            d.forget();
        }
    }

    function togglePower() {
        if (!adapter) return;
        const next = !adapter.enabled;
        if (!next && adapter.discovering) {
            adapter.discovering = false;
            _startedScan = false;
        }
        adapter.enabled = next;
    }

    function toggleScan() {
        if (!adapter || !adapter.enabled) return;
        adapter.discovering = !adapter.discovering;
        _startedScan = adapter.discovering;
    }

    function show() {
        selectedIndex = 0;
        open = true;
        if (adapter && adapter.enabled && !adapter.discovering) {
            adapter.discovering = true;
            _startedScan = true;
        }
        keyScope.forceActiveFocus();
        focusTimer.restart();
    }

    function hide() {
        if (_startedScan && adapter && adapter.discovering) {
            adapter.discovering = false;
        }
        _startedScan = false;
        open = false;
    }

    function toggle() {
        if (open) hide(); else show();
    }

    onSortedDevicesChanged: {
        if (selectedIndex >= sortedDevices.length) {
            selectedIndex = Math.max(0, sortedDevices.length - 1);
        }
    }

    onVisibleChanged: {
        if (visible && open) keyScope.forceActiveFocus();
    }

    Timer {
        id: focusTimer
        interval: 60
        onTriggered: {
            if (win.open) keyScope.forceActiveFocus();
        }
    }

    IpcHandler {
        target: "bluetooth"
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
        id: card
        width: Math.min(parent.width - 48, 560)
        height: Math.min(parent.height - 96, 460)
        anchors.centerIn: parent
        anchors.verticalCenterOffset: win.open ? -20 : 0
        opacity: win.open ? 1.0 : 0.0
        radius: 22
        color: Qt.rgba(0.04, 0.04, 0.04, 0.94)
        border.width: 1
        border.color: Qt.rgba(0.92, 0.92, 0.89, 0.16)
        clip: true

        Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
        Behavior on anchors.verticalCenterOffset { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

        MouseArea { anchors.fill: parent }

        Item {
            id: keyScope
            anchors.fill: parent
            focus: win.open
            Keys.priority: Keys.BeforeItem

            Keys.onEscapePressed: event => { win.hide(); event.accepted = true; }
            Keys.onReturnPressed: event => { win.activateSelected(); event.accepted = true; }
            Keys.onEnterPressed: event => { win.activateSelected(); event.accepted = true; }
            Keys.onDeletePressed: event => { win.forgetSelected(); event.accepted = true; }
            Keys.onDownPressed: event => {
                if (win.sortedDevices.length > 0) {
                    win.selectedIndex = (win.selectedIndex + 1) % win.sortedDevices.length;
                    listView.positionViewAtIndex(win.selectedIndex, ListView.Contain);
                }
                event.accepted = true;
            }
            Keys.onUpPressed: event => {
                if (win.sortedDevices.length > 0) {
                    win.selectedIndex = (win.selectedIndex - 1 + win.sortedDevices.length) % win.sortedDevices.length;
                    listView.positionViewAtIndex(win.selectedIndex, ListView.Contain);
                }
                event.accepted = true;
            }
            Keys.onPressed: event => {
                if (event.key === Qt.Key_J) {
                    if (win.sortedDevices.length > 0) {
                        win.selectedIndex = (win.selectedIndex + 1) % win.sortedDevices.length;
                        listView.positionViewAtIndex(win.selectedIndex, ListView.Contain);
                    }
                    event.accepted = true;
                } else if (event.key === Qt.Key_K) {
                    if (win.sortedDevices.length > 0) {
                        win.selectedIndex = (win.selectedIndex - 1 + win.sortedDevices.length) % win.sortedDevices.length;
                        listView.positionViewAtIndex(win.selectedIndex, ListView.Contain);
                    }
                    event.accepted = true;
                } else if (event.key === Qt.Key_S) {
                    win.toggleScan();
                    event.accepted = true;
                } else if (event.key === Qt.Key_P) {
                    win.togglePower();
                    event.accepted = true;
                } else if (event.key === Qt.Key_X) {
                    win.forgetSelected();
                    event.accepted = true;
                }
            }
        }

        Column {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 12

            // Header bar: Title + Scan + Power
            Row {
                width: parent.width
                spacing: 8

                Item {
                    width: parent.width - scanBtn.width - pwrBtn.width - 16
                    height: 38

                    Row {
                        anchors.left: parent.left
                        anchors.leftMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 10

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: win.btEnabled ? "󰂯" : "󰂲"
                            font.family: Theme.fontFamily
                            font.pixelSize: 16
                            color: win.btEnabled ? Theme.paperFg : Theme.paperDim
                        }

                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 1

                            Text {
                                text: "BLUETOOTH"
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                font.weight: Font.Bold
                                font.letterSpacing: 1.4
                                color: Theme.paperFg
                            }

                            Text {
                                text: !win.adapter
                                    ? "No adapter"
                                    : (!win.btEnabled
                                        ? "Powered off"
                                        : (win.btDiscovering ? "Scanning…" : (win.sortedDevices.length + " devices")))
                                font.family: Theme.fontFamily
                                font.pixelSize: 10
                                color: Theme.paperMuted
                            }
                        }
                    }
                }

                // Scan toggle pill
                Rectangle {
                    id: scanBtn
                    width: 78
                    height: 38
                    radius: 19
                    opacity: win.btEnabled ? 1.0 : 0.4
                    color: win.btDiscovering
                        ? Theme.inkHover
                        : (scanMouse.containsMouse && win.btEnabled ? Theme.paperFg : Theme.inkSurface)
                    border.width: 1
                    border.color: win.btDiscovering ? Theme.paperMuted : Theme.inkBorder

                    Behavior on color { ColorAnimation { duration: 120 } }

                    Row {
                        anchors.centerIn: parent
                        spacing: 5

                        Rectangle {
                            visible: win.btDiscovering
                            anchors.verticalCenter: parent.verticalCenter
                            width: 6
                            height: 6
                            radius: 3
                            color: Theme.paperFg

                            SequentialAnimation on opacity {
                                running: win.btDiscovering
                                loops: Animation.Infinite
                                NumberAnimation { to: 0.25; duration: 600; easing.type: Easing.InOutSine }
                                NumberAnimation { to: 1.0; duration: 600; easing.type: Easing.InOutSine }
                            }
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: win.btDiscovering ? "STOP" : "SCAN"
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                            font.weight: Font.Bold
                            font.letterSpacing: 0.8
                            color: (scanMouse.containsMouse && win.btEnabled && !win.btDiscovering)
                                ? Theme.inkBg
                                : Theme.paperFg
                        }
                    }

                    MouseArea {
                        id: scanMouse
                        anchors.fill: parent
                        enabled: win.btEnabled
                        hoverEnabled: true
                        cursorShape: win.btEnabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: win.toggleScan()
                    }
                }

                // Power toggle pill
                Rectangle {
                    id: pwrBtn
                    width: 70
                    height: 38
                    radius: 19
                    color: win.btEnabled ? Theme.paperFg : Theme.inkSurface
                    border.width: 1
                    border.color: win.btEnabled ? Theme.paperFg : Theme.inkBorder

                    Behavior on color { ColorAnimation { duration: 140 } }

                    Text {
                        anchors.centerIn: parent
                        text: win.btEnabled ? "ON" : "OFF"
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                        font.weight: Font.Bold
                        font.letterSpacing: 0.8
                        color: win.btEnabled ? Theme.inkBg : Theme.paperMuted
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: win.adapter !== null
                        hoverEnabled: true
                        cursorShape: win.adapter !== null ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: win.togglePower()
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: 1
                color: Theme.inkDivider
            }

            // Device list / empty state
            Item {
                width: parent.width
                height: parent.height - 88

                Column {
                    visible: !win.adapter || !win.btEnabled || win.sortedDevices.length === 0
                    anchors.centerIn: parent
                    spacing: 6

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: !win.adapter ? "󰂲" : (!win.btEnabled ? "󰂲" : "󰂰")
                        font.family: Theme.fontFamily
                        font.pixelSize: 28
                        color: Theme.paperDim
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: !win.adapter
                            ? "No Bluetooth adapter found"
                            : (!win.btEnabled
                                ? "Bluetooth is off · press P to enable"
                                : (win.btDiscovering ? "Looking for nearby devices…" : "No devices · press S to scan"))
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        color: Theme.paperMuted
                    }
                }

                ListView {
                    id: listView
                    anchors.fill: parent
                    visible: win.btEnabled && win.sortedDevices.length > 0
                    clip: true
                    spacing: 4
                    model: win.sortedDevices

                    delegate: Rectangle {
                        id: row
                        required property var modelData
                        required property int index
                        readonly property bool isSel: index === win.selectedIndex
                        readonly property bool isConn: modelData.connected
                        readonly property bool isPaired: modelData.paired || modelData.bonded

                        width: listView.width
                        height: 50
                        radius: 12
                        color: isSel
                            ? Theme.paperFg
                            : (rowMouse.containsMouse ? Theme.inkHover : (isConn ? Theme.inkSurface : "transparent"))
                        border.width: (!isSel && isConn) ? 1 : 0
                        border.color: Theme.inkBorder

                        Behavior on color { ColorAnimation { duration: 110 } }

                        MouseArea {
                            id: rowMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: win.selectedIndex = row.index
                            onClicked: {
                                win.selectedIndex = row.index;
                                win.activateDevice(row.modelData);
                            }
                        }

                        Row {
                            anchors.left: parent.left
                            anchors.right: rightControls.left
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.leftMargin: 12
                            anchors.rightMargin: 8
                            spacing: 12

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 30
                                height: 30
                                radius: 15
                                color: row.isSel ? Theme.inkBg : (row.isConn ? Theme.paperFg : Theme.inkSurface)
                                border.width: 1
                                border.color: row.isSel ? Theme.inkBg : (row.isConn ? Theme.paperFg : Theme.inkDivider)

                                Text {
                                    anchors.centerIn: parent
                                    text: win.deviceGlyph(row.modelData)
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 14
                                    color: row.isSel ? Theme.paperFg : (row.isConn ? Theme.inkBg : Theme.paperFg)
                                }
                            }

                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - 42
                                spacing: 2

                                Text {
                                    width: parent.width
                                    elide: Text.ElideRight
                                    text: win.deviceLabel(row.modelData)
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                    font.weight: (row.isSel || row.isConn) ? Font.Bold : Font.Medium
                                    color: row.isSel ? Theme.inkBg : Theme.paperFg
                                }

                                Text {
                                    width: parent.width
                                    elide: Text.ElideRight
                                    text: win.statusText(row.modelData)
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 10
                                    color: row.isSel ? Theme.inkHover : (row.isConn ? Theme.paperFg : Theme.paperMuted)
                                }
                            }
                        }

                        Row {
                            id: rightControls
                            anchors.right: parent.right
                            anchors.rightMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 6

                            Rectangle {
                                visible: row.isPaired && !row.modelData.pairing && row.modelData.state !== BluetoothDeviceState.Connecting
                                anchors.verticalCenter: parent.verticalCenter
                                width: 26
                                height: 26
                                radius: 13
                                color: forgetMouse.containsMouse
                                    ? (row.isSel ? Theme.inkBg : Theme.inkHover)
                                    : "transparent"
                                border.width: 1
                                border.color: row.isSel ? Qt.rgba(0.04, 0.04, 0.04, 0.25) : Theme.inkDivider

                                Text {
                                    anchors.centerIn: parent
                                    text: "󰆴"
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                    color: row.isSel
                                        ? (forgetMouse.containsMouse ? Theme.paperFg : Theme.inkBg)
                                        : Theme.paperMuted
                                }

                                MouseArea {
                                    id: forgetMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: row.modelData.forget()
                                }
                            }

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                height: 26
                                width: actText.implicitWidth + 18
                                radius: 13
                                color: row.isSel
                                    ? Theme.inkBg
                                    : (row.isConn ? Theme.paperFg : Theme.inkSurface)
                                border.width: 1
                                border.color: row.isSel ? Theme.inkBg : (row.isConn ? Theme.paperFg : Theme.inkBorder)

                                Text {
                                    id: actText
                                    anchors.centerIn: parent
                                    text: win.actionLabel(row.modelData)
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 9
                                    font.weight: Font.Bold
                                    font.letterSpacing: 0.6
                                    color: row.isSel ? Theme.paperFg : (row.isConn ? Theme.inkBg : Theme.paperFg)
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        win.selectedIndex = row.index;
                                        win.activateDevice(row.modelData);
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Minimal keybind footer hint
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 16

                Repeater {
                    model: [
                        "↑↓ / jk move",
                        "↵ connect",
                        "s scan",
                        "p power",
                        "x forget",
                        "esc close"
                    ]

                    delegate: Text {
                        required property string modelData
                        text: modelData
                        font.family: Theme.fontFamily
                        font.pixelSize: 9
                        font.letterSpacing: 0.4
                        color: Theme.paperDim
                    }
                }
            }
        }
    }
}

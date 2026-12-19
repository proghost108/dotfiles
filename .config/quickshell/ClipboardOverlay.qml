import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: win

    property bool open: false
    property int selectedIndex: 0
    property string query: ""
    property var rawItems: []
    property var _buffer: []

    visible: open || backdrop.opacity > 0.01
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "qs-clipboard"

    readonly property var filteredItems: {
        const q = query.trim().toLowerCase();
        if (q === "") return rawItems;
        return rawItems.filter(item => item.preview.toLowerCase().indexOf(q) !== -1);
    }

    onQueryChanged: {
        selectedIndex = 0;
        listView.positionViewAtBeginning();
    }

    function show() {
        query = "";
        selectedIndex = 0;
        _buffer = [];
        listProc.running = true;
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

    function copySelected() {
        if (filteredItems.length === 0) return;
        const item = filteredItems[Math.min(selectedIndex, filteredItems.length - 1)];
        hide();
        Quickshell.execDetached([
            "sh", "-c",
            "printf '%s' \"$1\" | cliphist decode | wl-copy",
            "--", item.raw
        ]);
    }

    function wipeHistory() {
        Quickshell.execDetached(["cliphist", "wipe"]);
        rawItems = [];
        selectedIndex = 0;
    }

    Process {
        id: listProc
        command: ["sh", "-c", "cliphist list 2>/dev/null | head -n 60"]
        stdout: SplitParser {
            onRead: line => {
                if (!line || line.length === 0) return;
                const tab = line.indexOf("\t");
                const preview = tab !== -1 ? line.slice(tab + 1) : line;
                win._buffer.push({ raw: line, preview: preview });
            }
        }
        onExited: {
            win.rawItems = win._buffer.slice();
            win._buffer = [];
        }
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
        target: "clipboard"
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
        width: Math.min(parent.width - 48, 620)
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

        Column {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 12

            Row {
                width: parent.width
                spacing: 8

                Rectangle {
                    width: parent.width - 78
                    height: 44
                    radius: 22
                    color: Theme.inkSurface
                    border.width: 1
                    border.color: searchInput.activeFocus ? Qt.rgba(0.92, 0.92, 0.89, 0.45) : Theme.inkBorder

                    Text {
                        id: clipIcon
                        anchors.left: parent.left
                        anchors.leftMargin: 16
                        anchors.verticalCenter: parent.verticalCenter
                        text: "󰅌"
                        font.family: Theme.fontFamily
                        font.pixelSize: 15
                        color: Theme.paperMuted
                    }

                    TextInput {
                        id: searchInput
                        anchors.left: clipIcon.right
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
                        Keys.onReturnPressed: event => { win.copySelected(); event.accepted = true; }
                        Keys.onEnterPressed: event => { win.copySelected(); event.accepted = true; }
                        Keys.onDownPressed: event => {
                            if (win.filteredItems.length > 0) {
                                win.selectedIndex = (win.selectedIndex + 1) % win.filteredItems.length;
                                listView.positionViewAtIndex(win.selectedIndex, ListView.Contain);
                            }
                            event.accepted = true;
                        }
                        Keys.onUpPressed: event => {
                            if (win.filteredItems.length > 0) {
                                win.selectedIndex = (win.selectedIndex - 1 + win.filteredItems.length) % win.filteredItems.length;
                                listView.positionViewAtIndex(win.selectedIndex, ListView.Contain);
                            }
                            event.accepted = true;
                        }
                    }

                    Text {
                        anchors.left: clipIcon.right
                        anchors.leftMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        visible: searchInput.text.length === 0
                        text: "Search clipboard history…"
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        color: Theme.paperDim
                    }
                }

                // Clear history button
                Rectangle {
                    width: 70
                    height: 44
                    radius: 22
                    color: wipeMouse.containsMouse ? Theme.paperFg : Theme.inkSurface
                    border.width: 1
                    border.color: wipeMouse.containsMouse ? Theme.paperFg : Theme.inkBorder

                    Behavior on color { ColorAnimation { duration: 120 } }

                    Text {
                        anchors.centerIn: parent
                        text: "CLEAR"
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                        font.weight: Font.Bold
                        color: wipeMouse.containsMouse ? Theme.inkBg : Theme.paperMuted
                    }

                    MouseArea {
                        id: wipeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: win.wipeHistory()
                    }
                }
            }

            ListView {
                id: listView
                width: parent.width
                height: parent.height - 56
                clip: true
                spacing: 4
                model: win.filteredItems

                delegate: Rectangle {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool isSel: index === win.selectedIndex

                    width: listView.width
                    height: 38
                    radius: 10
                    color: isSel ? Theme.paperFg : (cm.containsMouse ? Theme.inkHover : "transparent")

                    Text {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        verticalAlignment: Text.AlignVCenter
                        elide: Text.ElideRight
                        text: row.modelData.preview
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.weight: row.isSel ? Font.Bold : Font.Normal
                        color: row.isSel ? Theme.inkBg : Theme.paperFg
                    }

                    MouseArea {
                        id: cm
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: win.selectedIndex = row.index
                        onClicked: {
                            win.selectedIndex = row.index;
                            win.copySelected();
                        }
                    }
                }
            }
        }
    }
}

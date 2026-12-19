import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: win

    property bool open: false
    property int selectedIndex: 0
    property var wallpapers: []
    property var _buffer: []

    readonly property string wallDir: "/home/rai/Pictures/Wallpapers"

    visible: open || backdrop.opacity > 0.01
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "qs-wallpaper"

    function show() {
        selectedIndex = 0;
        _buffer = [];
        scanProc.running = true;
        open = true;
        keyScope.forceActiveFocus();
        focusTimer.restart();
    }

    function hide() {
        open = false;
    }

    function toggle() {
        if (open) hide(); else show();
    }

    function applySelected() {
        if (wallpapers.length === 0) return;
        const item = wallpapers[Math.min(selectedIndex, wallpapers.length - 1)];
        hide();
        Quickshell.execDetached([
            "awww", "img", item.path,
            "--transition-type", "wipe",
            "--transition-fps", "60",
            "--transition-duration", "1"
        ]);
    }

    Process {
        id: scanProc
        command: [
            "sh", "-c",
            "find '" + win.wallDir + "' -maxdepth 1 -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \\) | sort"
        ]
        stdout: SplitParser {
            onRead: line => {
                const p = line.trim();
                if (!p) return;
                const name = p.split("/").pop();
                win._buffer.push({ path: p, name: name });
            }
        }
        onExited: {
            win.wallpapers = win._buffer.slice();
            win._buffer = [];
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
        target: "wallpaper"
        function toggle(): void { win.toggle(); }
        function open(): void { win.show(); }
        function close(): void { win.hide(); }
    }

    Rectangle {
        id: backdrop
        anchors.fill: parent
        color: Qt.rgba(0.02, 0.02, 0.02, 0.62)
        opacity: win.open ? 1.0 : 0.0

        Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

        MouseArea {
            anchors.fill: parent
            onClicked: win.hide()
        }
    }

    Rectangle {
        width: Math.min(parent.width - 48, 860)
        height: 248
        anchors.centerIn: parent
        anchors.verticalCenterOffset: win.open ? 0 : 20
        opacity: win.open ? 1.0 : 0.0
        radius: 24
        color: Qt.rgba(0.04, 0.04, 0.04, 0.94)
        border.width: 1
        border.color: Qt.rgba(0.92, 0.92, 0.89, 0.16)
        clip: true

        Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
        Behavior on anchors.verticalCenterOffset { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

        Item {
            id: keyScope
            anchors.fill: parent
            focus: win.open
            Keys.onEscapePressed: event => { win.hide(); event.accepted = true; }
            Keys.onReturnPressed: event => { win.applySelected(); event.accepted = true; }
            Keys.onEnterPressed: event => { win.applySelected(); event.accepted = true; }
            Keys.onRightPressed: event => {
                if (win.wallpapers.length > 0) {
                    win.selectedIndex = (win.selectedIndex + 1) % win.wallpapers.length;
                    gallery.positionViewAtIndex(win.selectedIndex, ListView.Contain);
                }
                event.accepted = true;
            }
            Keys.onLeftPressed: event => {
                if (win.wallpapers.length > 0) {
                    win.selectedIndex = (win.selectedIndex - 1 + win.wallpapers.length) % win.wallpapers.length;
                    gallery.positionViewAtIndex(win.selectedIndex, ListView.Contain);
                }
                event.accepted = true;
            }
            Keys.onDownPressed: event => {
                if (win.wallpapers.length > 0) {
                    win.selectedIndex = (win.selectedIndex + 1) % win.wallpapers.length;
                    gallery.positionViewAtIndex(win.selectedIndex, ListView.Contain);
                }
                event.accepted = true;
            }
            Keys.onUpPressed: event => {
                if (win.wallpapers.length > 0) {
                    win.selectedIndex = (win.selectedIndex - 1 + win.wallpapers.length) % win.wallpapers.length;
                    gallery.positionViewAtIndex(win.selectedIndex, ListView.Contain);
                }
                event.accepted = true;
            }
        }

        Column {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 12

            Text {
                text: "WALLPAPERS  ·  " + win.wallpapers.length
                font.family: Theme.fontFamily
                font.pixelSize: 10
                font.weight: Font.Bold
                font.letterSpacing: 1.4
                color: Theme.paperMuted
            }

            ListView {
                id: gallery
                width: parent.width
                height: parent.height - 28
                orientation: ListView.Horizontal
                spacing: 12
                clip: true
                model: win.wallpapers

                delegate: Rectangle {
                    id: tile
                    required property var modelData
                    required property int index
                    readonly property bool isSel: index === win.selectedIndex

                    width: 240
                    height: gallery.height
                    radius: 14
                    color: Theme.inkSurface
                    border.width: isSel ? 2 : 1
                    border.color: isSel ? Theme.paperFg : Theme.inkBorder
                    clip: true

                    Behavior on border.color { ColorAnimation { duration: 120 } }

                    Image {
                        anchors.fill: parent
                        anchors.margins: isSel ? 2 : 1
                        source: "file://" + tile.modelData.path
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        sourceSize.width: 480
                        sourceSize.height: 270
                    }

                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: 30
                        color: tile.isSel ? Theme.paperFg : Qt.rgba(0.04, 0.04, 0.04, 0.85)

                        Text {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            verticalAlignment: Text.AlignVCenter
                            elide: Text.ElideRight
                            text: tile.modelData.name
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                            font.weight: tile.isSel ? Font.Bold : Font.Medium
                            color: tile.isSel ? Theme.inkBg : Theme.paperFg
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: win.selectedIndex = tile.index
                        onClicked: {
                            win.selectedIndex = tile.index;
                            win.applySelected();
                        }
                    }
                }
            }
        }
    }
}

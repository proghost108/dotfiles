import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: win

    property bool open: false
    property bool dirty: false
    property bool saving: false
    property string statusText: "SAVED"
    property string loadedText: ""

    readonly property string notesPath: (Quickshell.env("HOME") || "/home/rai") + "/.local/share/quickshell/notes.md"

    readonly property int wordCount: {
        const t = editor.text.trim();
        if (t === "") return 0;
        return t.split(/\s+/).length;
    }

    visible: open || backdrop.opacity > 0.01
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "qs-notes"

    function show() {
        loadProc.running = true;
        open = true;
        editor.forceActiveFocus();
        focusTimer.restart();
    }

    function hide() {
        if (dirty) saveNow();
        open = false;
    }

    function toggle() {
        if (open) hide(); else show();
    }

    function saveNow() {
        saveDebounce.stop();
        if (!dirty && !saving) return;
        saving = true;
        statusText = "SAVING…";
        saveProc.command = [
            "sh", "-c",
            "mkdir -p \"$(dirname \"$1\")\" && printf '%s' \"$2\" > \"$1\"",
            "--", notesPath, editor.text
        ];
        saveProc.running = true;
    }

    Process {
        id: loadProc
        command: ["sh", "-c", "mkdir -p \"$(dirname \"$1\")\" && [ -f \"$1\" ] && cat \"$1\" || true", "--", win.notesPath]
        stdout: StdioCollector {
            id: loadCollector
        }
        onExited: {
            const content = loadCollector.text;
            win.dirty = false;
            win.saving = false;
            win.statusText = "SAVED";
            if (editor.text !== content) {
                win.loadedText = content;
                editor.text = content;
                editor.cursorPosition = editor.text.length;
            }
        }
    }

    Process {
        id: saveProc
        onExited: exitCode => {
            win.saving = false;
            if (exitCode === 0) {
                win.dirty = false;
                win.statusText = "SAVED";
            } else {
                win.statusText = "ERROR";
            }
        }
    }

    Timer {
        id: saveDebounce
        interval: 450
        repeat: false
        onTriggered: win.saveNow()
    }

    onVisibleChanged: {
        if (visible && open) editor.forceActiveFocus();
    }

    Timer {
        id: focusTimer
        interval: 60
        onTriggered: {
            if (win.open) editor.forceActiveFocus();
        }
    }

    IpcHandler {
        target: "notes"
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
        height: Math.min(parent.height - 96, 480)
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

            // Header bar
            Row {
                width: parent.width
                spacing: 8

                Item {
                    width: parent.width - clearBtn.width - 8
                    height: 36

                    Row {
                        anchors.left: parent.left
                        anchors.leftMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 10

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "󰎞"
                            font.family: Theme.fontFamily
                            font.pixelSize: 16
                            color: Theme.paperFg
                        }

                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 1

                            Text {
                                text: "SCRATCHPAD"
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                font.weight: Font.Bold
                                font.letterSpacing: 1.4
                                color: Theme.paperFg
                            }

                            Text {
                                text: win.statusText + "  ·  " + win.wordCount + (win.wordCount === 1 ? " word" : " words") + "  ·  " + editor.text.length + " chars"
                                font.family: Theme.fontFamily
                                font.pixelSize: 10
                                color: win.dirty ? Theme.paperFg : Theme.paperMuted
                            }
                        }
                    }
                }

                Rectangle {
                    id: clearBtn
                    width: 66
                    height: 32
                    anchors.verticalCenter: parent.verticalCenter
                    radius: 16
                    color: clearMouse.containsMouse ? Theme.paperFg : Theme.inkSurface
                    border.width: 1
                    border.color: clearMouse.containsMouse ? Theme.paperFg : Theme.inkBorder

                    Behavior on color { ColorAnimation { duration: 120 } }

                    Text {
                        anchors.centerIn: parent
                        text: "CLEAR"
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                        font.weight: Font.Bold
                        font.letterSpacing: 0.6
                        color: clearMouse.containsMouse ? Theme.inkBg : Theme.paperMuted
                    }

                    MouseArea {
                        id: clearMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            editor.text = "";
                            win.dirty = true;
                            win.saveNow();
                            editor.forceActiveFocus();
                        }
                    }
                }
            }

            // Note editor surface
            Rectangle {
                width: parent.width
                height: parent.height - 82
                radius: 12
                color: Theme.inkSurface
                border.width: 1
                border.color: editor.activeFocus ? Qt.rgba(0.92, 0.92, 0.89, 0.35) : Theme.inkDivider
                clip: true

                Flickable {
                    id: flick
                    anchors.fill: parent
                    anchors.margins: 12
                    contentWidth: width
                    contentHeight: Math.max(height, editor.contentHeight + 24)
                    clip: true

                    function ensureVisible(r) {
                        if (contentY >= r.y)
                            contentY = r.y;
                        else if (contentY + height <= r.y + r.height)
                            contentY = r.y + r.height - height;
                    }

                    TextEdit {
                        id: editor
                        width: flick.width
                        height: Math.max(flick.height, contentHeight)
                        wrapMode: TextEdit.Wrap
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        color: Theme.paperFg
                        selectionColor: Theme.paperFg
                        selectedTextColor: Theme.inkBg
                        selectByMouse: true
                        focus: win.open

                        onCursorRectangleChanged: flick.ensureVisible(cursorRectangle)

                        onTextChanged: {
                            if (!win.open) return;
                            win.dirty = true;
                            win.statusText = "EDITING…";
                            saveDebounce.restart();
                        }

                        Keys.priority: Keys.BeforeItem
                        Keys.onEscapePressed: event => {
                            win.hide();
                            event.accepted = true;
                        }
                        Keys.onTabPressed: event => {
                            insert(cursorPosition, "  ");
                            event.accepted = true;
                        }
                        Keys.onPressed: event => {
                            if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_S) {
                                win.dirty = true;
                                win.saveNow();
                                event.accepted = true;
                            }
                        }
                    }

                    Text {
                        anchors.top: parent.top
                        anchors.left: parent.left
                        visible: editor.text.length === 0
                        text: "Jot something down… (auto-saved to ~/.local/share/quickshell/notes.md)"
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        color: Theme.paperDim
                    }
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "auto-saves while typing  ·  ctrl+s save  ·  esc close"
                font.family: Theme.fontFamily
                font.pixelSize: 9
                font.letterSpacing: 0.4
                color: Theme.paperDim
            }
        }
    }
}

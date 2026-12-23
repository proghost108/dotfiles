import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: win

    property bool open: false
    property int selectedIndex: 0

    visible: open || backdrop.opacity > 0.01
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "qs-capture"

    readonly property var actions: Services.recording
        ? [
            { id: "stop-rec", icon: "󰓛", label: "Stop Rec", hint: Services.recordingLabel },
            { id: "region-copy", icon: "󰆞", label: "Region", hint: "copy" },
            { id: "region-edit", icon: "󰏫", label: "Annotate", hint: "satty" },
            { id: "full-copy", icon: "󰹑", label: "Fullscreen", hint: "copy" }
          ]
        : [
            { id: "region-copy", icon: "󰆞", label: "Region", hint: "copy" },
            { id: "region-edit", icon: "󰏫", label: "Annotate", hint: "satty" },
            { id: "full-copy", icon: "󰹑", label: "Fullscreen", hint: "copy" },
            { id: "rec-region", icon: "󰕧", label: "Rec Region", hint: Services.hasRecorder ? "mp4" : "wf-rec" },
            { id: "rec-full", icon: "󰑊", label: "Rec Screen", hint: Services.hasRecorder ? "mp4" : "wf-rec" }
          ]

    function runAction(id) {
        hide();
        if (id === "stop-rec") {
            Services.stopRecording();
        } else if (id === "region-copy") {
            Quickshell.execDetached(["sh", "-c", "sleep 0.2; region=$(slurp) || exit 0; grim -g \"$region\" - | wl-copy && notify-send 'Screenshot copied' 'Region saved to clipboard'"]);
        } else if (id === "region-edit") {
            Quickshell.execDetached(["sh", "-c", "sleep 0.2; region=$(slurp) || exit 0; grim -g \"$region\" - | satty -f -"]);
        } else if (id === "full-copy") {
            Quickshell.execDetached(["sh", "-c", "sleep 0.2; grim - | wl-copy && notify-send 'Screenshot copied' 'Fullscreen saved to clipboard'"]);
        } else if (id === "rec-region") {
            recStartTimer.region = true;
            recStartTimer.restart();
        } else if (id === "rec-full") {
            recStartTimer.region = false;
            recStartTimer.restart();
        }
    }

    Timer {
        id: recStartTimer
        property bool region: false
        interval: 220
        onTriggered: Services.startRecording(region)
    }

    function show() {
        selectedIndex = 0;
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
        target: "capture"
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
        width: tileRow.implicitWidth + 32
        height: 158
        anchors.centerIn: parent
        anchors.verticalCenterOffset: win.open ? -16 : 0
        opacity: win.open ? 1.0 : 0.0
        radius: 22
        color: Qt.rgba(0.04, 0.04, 0.04, 0.94)
        border.width: 1
        border.color: Qt.rgba(0.92, 0.92, 0.89, 0.16)

        Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
        Behavior on anchors.verticalCenterOffset { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

        MouseArea { anchors.fill: parent }

        Item {
            id: keyScope
            anchors.fill: parent
            focus: win.open
            Keys.priority: Keys.BeforeItem

            Keys.onEscapePressed: event => { win.hide(); event.accepted = true; }
            Keys.onReturnPressed: event => {
                win.runAction(win.actions[Math.min(win.selectedIndex, win.actions.length - 1)].id);
                event.accepted = true;
            }
            Keys.onEnterPressed: event => {
                win.runAction(win.actions[Math.min(win.selectedIndex, win.actions.length - 1)].id);
                event.accepted = true;
            }
            Keys.onRightPressed: event => {
                win.selectedIndex = (win.selectedIndex + 1) % win.actions.length;
                event.accepted = true;
            }
            Keys.onLeftPressed: event => {
                win.selectedIndex = (win.selectedIndex - 1 + win.actions.length) % win.actions.length;
                event.accepted = true;
            }
            Keys.onPressed: event => {
                if (event.key >= Qt.Key_1 && event.key <= Qt.Key_5) {
                    const idx = event.key - Qt.Key_1;
                    if (idx < win.actions.length) win.runAction(win.actions[idx].id);
                    event.accepted = true;
                } else if (event.key === Qt.Key_L) {
                    win.selectedIndex = (win.selectedIndex + 1) % win.actions.length;
                    event.accepted = true;
                } else if (event.key === Qt.Key_H) {
                    win.selectedIndex = (win.selectedIndex - 1 + win.actions.length) % win.actions.length;
                    event.accepted = true;
                }
            }
        }

        Column {
            anchors.centerIn: parent
            spacing: 12

            Row {
                id: tileRow
                spacing: 10

                Repeater {
                    model: win.actions

                    delegate: Rectangle {
                        id: tile
                        required property var modelData
                        required property int index
                        readonly property bool isSel: index === win.selectedIndex

                        width: 102
                        height: 98
                        radius: 16
                        color: isSel ? Theme.paperFg : (tm.containsMouse ? Theme.inkHover : Theme.inkSurface)
                        border.width: 1
                        border.color: isSel ? Theme.paperFg : Theme.inkBorder

                        Behavior on color { ColorAnimation { duration: 120 } }

                        Column {
                            anchors.centerIn: parent
                            spacing: 6

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: tile.modelData.icon
                                font.family: Theme.fontFamily
                                font.pixelSize: 22
                                color: tile.isSel ? Theme.inkBg : Theme.paperFg
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: tile.modelData.label
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                font.weight: Font.Bold
                                color: tile.isSel ? Theme.inkBg : Theme.paperFg
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: tile.modelData.hint
                                font.family: Theme.fontFamily
                                font.pixelSize: 9
                                color: tile.isSel ? Theme.inkHover : Theme.paperMuted
                            }
                        }

                        MouseArea {
                            id: tm
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: win.selectedIndex = tile.index
                            onClicked: win.runAction(tile.modelData.id)
                        }
                    }
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: (!Services.hasRecorder && !Services.recording)
                    ? "1-5 / ←→ select  ·  install wf-recorder for video  ·  esc close"
                    : "1-5 / ←→ select  ·  enter run  ·  esc close"
                font.family: Theme.fontFamily
                font.pixelSize: 9
                font.letterSpacing: 0.4
                color: Theme.paperDim
            }
        }
    }
}

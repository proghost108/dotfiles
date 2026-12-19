import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: win

    property bool open: false
    property int selectedIndex: 0

    readonly property var actions: [
        { icon: "󰌾", label: "Lock",     id: "lock" },
        { icon: "󰒲", label: "Suspend",  cmd: ["systemctl", "suspend"] },
        { icon: "󰍃", label: "Logout",   cmd: ["hyprctl", "dispatch", "exit"] },
        { icon: "󰜉", label: "Reboot",   cmd: ["systemctl", "reboot"] },
        { icon: "󰐥", label: "Shutdown", cmd: ["systemctl", "poweroff"] }
    ]

    visible: open || backdrop.opacity > 0.01
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "qs-power"

    function show() {
        selectedIndex = 0;
        open = true;
        keyCatcher.forceActiveFocus();
        focusTimer.restart();
    }

    function hide() {
        open = false;
    }

    function toggle() {
        if (open) hide(); else show();
    }

    function runSelected() {
        const act = actions[selectedIndex];
        hide();
        if (act.id === "lock") {
            LockContext.lock();
        } else if (act.cmd) {
            Quickshell.execDetached(act.cmd);
        }
    }

    onVisibleChanged: {
        if (visible && open) keyCatcher.forceActiveFocus();
    }

    Timer {
        id: focusTimer
        interval: 60
        onTriggered: {
            if (win.open) keyCatcher.forceActiveFocus();
        }
    }

    IpcHandler {
        target: "power"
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
        id: card
        width: btnRow.implicitWidth + 32
        height: 118
        anchors.centerIn: parent
        anchors.verticalCenterOffset: win.open ? 0 : 18
        opacity: win.open ? 1.0 : 0.0
        radius: 26
        color: Qt.rgba(0.04, 0.04, 0.04, 0.94)
        border.width: 1
        border.color: Qt.rgba(0.92, 0.92, 0.89, 0.16)

        Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
        Behavior on anchors.verticalCenterOffset { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

        Item {
            id: keyCatcher
            anchors.fill: parent
            focus: win.open
            Keys.onEscapePressed: event => { win.hide(); event.accepted = true; }
            Keys.onReturnPressed: event => { win.runSelected(); event.accepted = true; }
            Keys.onEnterPressed: event => { win.runSelected(); event.accepted = true; }
            Keys.onRightPressed: event => { win.selectedIndex = (win.selectedIndex + 1) % win.actions.length; event.accepted = true; }
            Keys.onLeftPressed: event => { win.selectedIndex = (win.selectedIndex - 1 + win.actions.length) % win.actions.length; event.accepted = true; }
            Keys.onDownPressed: event => { win.selectedIndex = (win.selectedIndex + 1) % win.actions.length; event.accepted = true; }
            Keys.onUpPressed: event => { win.selectedIndex = (win.selectedIndex - 1 + win.actions.length) % win.actions.length; event.accepted = true; }
        }

        Row {
            id: btnRow
            anchors.centerIn: parent
            spacing: 10

            Repeater {
                model: win.actions

                delegate: Rectangle {
                    id: btn
                    required property var modelData
                    required property int index
                    readonly property bool isSel: index === win.selectedIndex

                    width: 88
                    height: 86
                    radius: 18
                    color: isSel ? Theme.paperFg : Theme.inkSurface
                    border.width: 1
                    border.color: isSel ? Theme.paperFg : Theme.inkDivider

                    Behavior on color { ColorAnimation { duration: 120 } }

                    Column {
                        anchors.centerIn: parent
                        spacing: 8

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: btn.modelData.icon
                            font.family: Theme.fontFamily
                            font.pixelSize: 22
                            color: btn.isSel ? Theme.inkBg : Theme.paperFg
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: btn.modelData.label
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            font.weight: btn.isSel ? Font.Bold : Font.Medium
                            color: btn.isSel ? Theme.inkBg : Theme.paperMuted
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: win.selectedIndex = btn.index
                        onClicked: {
                            win.selectedIndex = btn.index;
                            win.runSelected();
                        }
                    }
                }
            }
        }
    }
}

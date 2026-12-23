import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pipewire

PanelWindow {
    id: win

    property bool open: false
    property int selectedIndex: 0

    readonly property var masterSink: Pipewire.defaultAudioSink
    readonly property var streamNodes: {
        const all = Pipewire.nodes ? Pipewire.nodes.values : [];
        const out = [];
        for (let i = 0; i < all.length; i++) {
            const n = all[i];
            if (!n || !n.isStream || n.isSink || !n.audio) continue;
            const mc = n.properties && n.properties["media.class"] ? String(n.properties["media.class"]) : "";
            if (n.type === PwNodeType.AudioOutStream || mc.indexOf("Stream/Output/Audio") !== -1) {
                out.push(n);
            }
        }
        return out;
    }

    // Track master sink + all active output streams so volume/muted stay live
    PwObjectTracker {
        objects: {
            const list = [];
            if (win.masterSink) list.push(win.masterSink);
            for (let i = 0; i < win.streamNodes.length; i++) list.push(win.streamNodes[i]);
            return list;
        }
    }

    readonly property var allNodes: {
        const list = [];
        if (masterSink && masterSink.audio) list.push({ node: masterSink, isMaster: true });
        for (let i = 0; i < streamNodes.length; i++) {
            list.push({ node: streamNodes[i], isMaster: false });
        }
        return list;
    }

    visible: open || backdrop.opacity > 0.01
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "qs-audio"

    function nodeTitle(entry) {
        if (!entry || !entry.node) return "";
        if (entry.isMaster) return "Master Output";
        const n = entry.node;
        const props = n.properties || {};
        return props["application.name"] || n.nickname || n.description || n.name || "App Stream";
    }

    function nodeSubtitle(entry) {
        if (!entry || !entry.node) return "";
        const n = entry.node;
        if (entry.isMaster) return n.description || n.nickname || "Default sink";
        const props = n.properties || {};
        return props["media.name"] || n.description || "";
    }

    function nodeIcon(entry) {
        if (!entry || !entry.node || !entry.node.audio) return "󰕾";
        if (entry.node.audio.muted || entry.node.audio.volume === 0) return "󰝟";
        if (entry.isMaster) return "󰕾";
        return "󰎆";
    }

    function setNodeVolume(node, norm) {
        if (!node || !node.audio) return;
        const clamped = Math.max(0, Math.min(1.0, norm));
        node.audio.volume = clamped;
        if (node.audio.muted && clamped > 0) node.audio.muted = false;
    }

    function stepSelected(delta) {
        if (allNodes.length === 0) return;
        const entry = allNodes[Math.max(0, Math.min(selectedIndex, allNodes.length - 1))];
        if (entry && entry.node && entry.node.audio) {
            setNodeVolume(entry.node, entry.node.audio.volume + delta);
        }
    }

    function toggleMuteSelected() {
        if (allNodes.length === 0) return;
        const entry = allNodes[Math.max(0, Math.min(selectedIndex, allNodes.length - 1))];
        if (entry && entry.node && entry.node.audio) {
            entry.node.audio.muted = !entry.node.audio.muted;
        }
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

    onAllNodesChanged: {
        if (selectedIndex >= allNodes.length) {
            selectedIndex = Math.max(0, allNodes.length - 1);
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
        target: "audio"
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
        width: Math.min(parent.width - 48, 520)
        height: Math.min(parent.height - 96, Math.max(240, Math.min(460, 128 + win.allNodes.length * 72)))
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
            Keys.onDownPressed: event => {
                if (win.allNodes.length > 0) win.selectedIndex = (win.selectedIndex + 1) % win.allNodes.length;
                event.accepted = true;
            }
            Keys.onUpPressed: event => {
                if (win.allNodes.length > 0) win.selectedIndex = (win.selectedIndex - 1 + win.allNodes.length) % win.allNodes.length;
                event.accepted = true;
            }
            Keys.onRightPressed: event => { win.stepSelected(0.05); event.accepted = true; }
            Keys.onLeftPressed: event => { win.stepSelected(-0.05); event.accepted = true; }
            Keys.onPressed: event => {
                if (event.key === Qt.Key_J) {
                    if (win.allNodes.length > 0) win.selectedIndex = (win.selectedIndex + 1) % win.allNodes.length;
                    event.accepted = true;
                } else if (event.key === Qt.Key_K) {
                    if (win.allNodes.length > 0) win.selectedIndex = (win.selectedIndex - 1 + win.allNodes.length) % win.allNodes.length;
                    event.accepted = true;
                } else if (event.key === Qt.Key_L) {
                    win.stepSelected(0.05);
                    event.accepted = true;
                } else if (event.key === Qt.Key_H) {
                    win.stepSelected(-0.05);
                    event.accepted = true;
                } else if (event.key === Qt.Key_M) {
                    win.toggleMuteSelected();
                    event.accepted = true;
                }
            }
        }

        Column {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 12

            // Header
            Row {
                width: parent.width
                spacing: 10

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "󰕾"
                    font.family: Theme.fontFamily
                    font.pixelSize: 16
                    color: Theme.paperFg
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1

                    Text {
                        text: "AUDIO MIXER"
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.weight: Font.Bold
                        font.letterSpacing: 1.4
                        color: Theme.paperFg
                    }

                    Text {
                        text: win.streamNodes.length === 0
                            ? "Master output · no active app streams"
                            : (win.streamNodes.length + (win.streamNodes.length === 1 ? " app stream active" : " app streams active"))
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                        color: Theme.paperMuted
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: 1
                color: Theme.inkDivider
            }

            ListView {
                id: listView
                width: parent.width
                height: parent.height - 82
                clip: true
                spacing: 8
                model: win.allNodes

                delegate: Rectangle {
                    id: card
                    required property var modelData
                    required property int index
                    readonly property var audio: modelData.node.audio
                    readonly property bool isSel: index === win.selectedIndex
                    readonly property int pct: audio ? Math.round(audio.volume * 100) : 0
                    readonly property bool isMuted: audio ? audio.muted : false

                    width: listView.width
                    height: 62
                    radius: 12
                    color: Theme.inkSurface
                    border.width: 1
                    border.color: isSel ? Theme.paperFg : (modelData.isMaster ? Theme.inkBorder : Theme.inkDivider)

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: win.selectedIndex = card.index
                        onClicked: win.selectedIndex = card.index
                    }

                    Column {
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 8

                        Item {
                            width: parent.width
                            height: 20

                            // Mute toggle button
                            Rectangle {
                                id: muteBtn
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                width: 22
                                height: 22
                                radius: 11
                                color: card.isMuted ? Theme.paperFg : Theme.inkBg
                                border.width: 1
                                border.color: card.isMuted ? Theme.paperFg : Theme.inkBorder

                                Text {
                                    anchors.centerIn: parent
                                    text: win.nodeIcon(card.modelData)
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                    color: card.isMuted ? Theme.inkBg : Theme.paperFg
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (card.audio) card.audio.muted = !card.audio.muted;
                                    }
                                }
                            }

                            Column {
                                anchors.left: muteBtn.right
                                anchors.leftMargin: 8
                                anchors.right: pctTxt.left
                                anchors.rightMargin: 8
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 0

                                Text {
                                    width: parent.width
                                    elide: Text.ElideRight
                                    text: win.nodeTitle(card.modelData)
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                    font.weight: Font.Bold
                                    color: card.isMuted ? Theme.paperDim : Theme.paperFg
                                }

                                Text {
                                    readonly property string sub: win.nodeSubtitle(card.modelData)
                                    visible: sub !== "" && sub !== win.nodeTitle(card.modelData)
                                    width: parent.width
                                    elide: Text.ElideRight
                                    text: sub
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 9
                                    color: Theme.paperMuted
                                }
                            }

                            Text {
                                id: pctTxt
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                text: card.isMuted ? "MUTED" : (card.pct + "%")
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                font.weight: Font.Bold
                                color: card.isMuted ? Theme.paperDim : Theme.paperFg
                            }
                        }

                        // Interactive slider
                        Item {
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
                                    width: Math.round(parent.width * (card.isMuted ? 0 : Math.min(1, (card.audio ? card.audio.volume : 0))))
                                    radius: 3
                                    color: Theme.paperFg
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onPressed: mouse => {
                                    win.selectedIndex = card.index;
                                    win.setNodeVolume(card.modelData.node, mouse.x / width);
                                }
                                onPositionChanged: mouse => {
                                    if (pressed) win.setNodeVolume(card.modelData.node, mouse.x / width);
                                }
                            }
                        }
                    }
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "↑↓ / jk select  ·  ←→ / hl volume  ·  m mute  ·  esc close"
                font.family: Theme.fontFamily
                font.pixelSize: 9
                font.letterSpacing: 0.4
                color: Theme.paperDim
            }
        }
    }
}

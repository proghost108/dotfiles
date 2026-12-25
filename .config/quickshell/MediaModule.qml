import QtQuick
import Quickshell.Services.Mpris

Item {
    id: root

    property real _livePosition: 0

    readonly property var players: Mpris.players ? Mpris.players.values : []

    readonly property var player: {
        if (!players || players.length === 0) return null;
        for (let i = 0; i < players.length; i++) {
            if (players[i] && players[i].playbackState === MprisPlaybackState.Playing) return players[i];
        }
        for (let i = 0; i < players.length; i++) {
            if (players[i] && (players[i].trackTitle || "") !== "") return players[i];
        }
        return players[0] || null;
    }

    readonly property bool isPlaying: player !== null && player.playbackState === MprisPlaybackState.Playing
    readonly property real progress: (player && player.length > 0)
        ? Math.max(0, Math.min(1, _livePosition / player.length))
        : 0

    readonly property string displayText: {
        if (!player) return "";
        const title = (player.trackTitle || "").trim();
        const artist = (player.trackArtist || "").trim();
        if (title !== "" && artist !== "") return title + " · " + artist;
        if (title !== "") return title;
        return player.identity || "Playing";
    }

    visible: player !== null
    implicitWidth: visible ? 192 : 0
    implicitHeight: Theme.barHeight

    onPlayerChanged: syncPosition()
    onIsPlayingChanged: syncPosition()

    function syncPosition() {
        _livePosition = (player && player.position > 0) ? player.position : 0;
    }

    Connections {
        target: root.player
        ignoreUnknownSignals: true
        function onPositionChanged() { root.syncPosition(); }
        function onTrackChanged() { root.syncPosition(); }
        function onPostTrackChanged() { root.syncPosition(); }
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.isPlaying && root.visible
        onTriggered: {
            if (!root.player) return;
            if (root.player.length > 0) {
                root._livePosition = Math.min(root.player.length, root._livePosition + 1);
            } else {
                root._livePosition += 1;
            }
        }
    }

    // Pure display-only e-ink media pill (~2 inches wide on 27" 1080p)
    Rectangle {
        anchors.fill: parent
        radius: Theme.pillRadius
        color: Theme.inkBg
        border.width: 1
        border.color: root.isPlaying ? Theme.inkBorder : Theme.inkDivider
        clip: true

        Behavior on border.color { ColorAnimation { duration: 140 } }

        // Subtle progress bar along the bottom edge
        Rectangle {
            visible: root.player !== null && root.player.length > 0
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.leftMargin: 14
            height: 2
            radius: 1
            width: Math.max(0, Math.round((parent.width - 28) * root.progress))
            color: root.isPlaying ? Theme.paperFg : Theme.paperDim
            opacity: root.isPlaying ? 0.65 : 0.3

            Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
        }

        Row {
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 14
            spacing: 9

            // Minimal 3-bar equalizer
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                height: 12

                Repeater {
                    model: [
                        { lo: 3, hi: 11, dur: 420 },
                        { lo: 4, hi: 12, dur: 310 },
                        { lo: 3, hi: 9,  dur: 490 }
                    ]

                    delegate: Rectangle {
                        required property var modelData
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: root.isPlaying ? 0 : 4
                        width: 2
                        height: root.isPlaying ? modelData.hi : 3
                        radius: 1
                        color: root.isPlaying ? Theme.paperFg : Theme.paperDim

                        SequentialAnimation on height {
                            running: root.isPlaying
                            loops: Animation.Infinite
                            NumberAnimation { to: modelData.lo; duration: modelData.dur; easing.type: Easing.InOutSine }
                            NumberAnimation { to: modelData.hi; duration: modelData.dur; easing.type: Easing.InOutSine }
                        }
                    }
                }
            }

            // Track title · artist (elided cleanly to fit pill)
            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 21
                elide: Text.ElideRight
                text: root.displayText
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize - 1
                font.weight: root.isPlaying ? Font.Medium : Font.Normal
                font.italic: !root.isPlaying
                color: root.isPlaying ? Theme.paperFg : Theme.paperMuted
            }
        }
    }
}

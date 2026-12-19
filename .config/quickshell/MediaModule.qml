import QtQuick
import Quickshell.Services.Mpris

Island {
    id: root

    readonly property var player: Services.activePlayer
    readonly property bool isPlaying: player !== null && player.playbackState === MprisPlaybackState.Playing
    visible: player !== null
    hovered: mediaMouse.containsMouse
    dimmed: !isPlaying

    color: isPlaying ? Theme.inkSurface : (hovered ? Theme.inkSurface : Theme.inkBg)
    border.color: isPlaying ? Theme.paperMuted : (hovered ? Theme.paperMuted : Theme.inkDivider)

    progress: (player && player.length > 0) ? (player.position / player.length) : -1
    progressColor: isPlaying ? Theme.paperFg : Theme.paperDim

    function playerIcon(identity) {
        const id = (identity || "").toLowerCase();
        if (id.indexOf("spotify") !== -1) return "󰓇";
        if (id.indexOf("firefox") !== -1) return "󰈹";
        if (id.indexOf("chrom") !== -1) return "󰊯";
        if (id.indexOf("mpv") !== -1) return "";
        if (id.indexOf("vlc") !== -1) return "󰕼";
        return "󰎈";
    }

    function fmtTime(sec) {
        if (!sec || sec < 0 || isNaN(sec)) return "0:00";
        const total = Math.floor(sec);
        const m = Math.floor(total / 60);
        const s = total % 60;
        return m + ":" + (s < 10 ? "0" + s : s);
    }

    function truncate(str, maxLen) {
        if (!str) return "";
        return str.length > maxLen ? str.slice(0, maxLen - 1) + "…" : str;
    }

    Row {
        anchors.centerIn: parent
        spacing: 7

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.playerIcon(root.player?.identity)
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize + 2
            color: root.isPlaying ? Theme.paperFg : Theme.paperDim
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.isPlaying ? "󰐊" : "󰏤"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
            color: root.isPlaying ? Theme.paperFg : Theme.paperDim
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: {
                if (!root.player) return "";
                const title = root.truncate(root.player.trackTitle || "Unknown", 18);
                const artist = root.truncate(root.player.trackArtist || "", 12);
                let label = artist ? (title + " · " + artist) : title;
                if (root.player.length > 0) {
                    label += "  [" + root.fmtTime(root.player.position) + "/" + root.fmtTime(root.player.length) + "]";
                }
                return label;
            }
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
            font.italic: !root.isPlaying
            color: root.isPlaying ? Theme.paperFg : Theme.paperDim
        }
    }

    MouseArea {
        id: mediaMouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => {
            if (!root.player) return;
            if (mouse.button === Qt.LeftButton && root.player.canTogglePlaying) {
                root.player.togglePlaying();
            } else if (mouse.button === Qt.RightButton && root.player.canGoNext) {
                root.player.next();
            } else if (mouse.button === Qt.MiddleButton && root.player.canGoPrevious) {
                root.player.previous();
            }
        }
    }
}

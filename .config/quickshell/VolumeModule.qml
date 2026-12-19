import QtQuick

Island {
    id: root
    hovered: volMouse.containsMouse
    dimmed: Services.muted
    progress: (!Services.muted && Services.audioReady) ? (Services.volume / 100) : -1
    progressColor: Theme.paperMuted

    Text {
        anchors.centerIn: parent
        text: Services.muted ? "MUTED" : ("VOL " + Services.volume + "%")
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize
        font.weight: Font.Medium
        color: Services.muted ? Theme.paperDim : Theme.paperFg
    }

    MouseArea {
        id: volMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Services.toggleMute()
        onWheel: wheel => {
            if (wheel.angleDelta.y > 0) {
                Services.stepVolume(0.02);
            } else if (wheel.angleDelta.y < 0) {
                Services.stepVolume(-0.02);
            }
        }
    }
}

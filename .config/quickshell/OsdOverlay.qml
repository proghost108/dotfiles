import QtQuick
import Quickshell

PanelWindow {
    id: osd

    anchors {
        bottom: true
    }

    margins.bottom: 44
    implicitWidth: osdPill.width
    implicitHeight: osdPill.height
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    mask: Region {}

    visible: osdPill.opacity > 0.01

    function volumeGlyph() {
        if (Services.muted || Services.volume === 0) return "󰝟";
        if (Services.volume < 35) return "󰕿";
        if (Services.volume < 70) return "󰖀";
        return "󰕾";
    }

    Rectangle {
        id: osdPill
        width: 220
        height: 40
        radius: 20
        color: Theme.inkBg
        border.width: 1
        border.color: Theme.inkBorder
        opacity: Services.osdVisible ? 1.0 : 0.0

        Behavior on opacity {
            NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
        }

        Row {
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 14
            spacing: 10

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: osd.volumeGlyph()
                font.family: Theme.fontFamily
                font.pixelSize: 15
                color: Services.muted ? Theme.paperDim : Theme.paperFg
            }

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 68
                height: 6
                radius: 3
                color: Theme.inkSurface
                border.width: 1
                border.color: Theme.inkDivider

                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: Math.round(parent.width * (Services.muted ? 0 : Math.min(1, Services.volume / 100)))
                    radius: 3
                    color: Theme.paperFg

                    Behavior on width {
                        NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
                    }
                }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: 34
                horizontalAlignment: Text.AlignRight
                text: Services.muted ? "MUTE" : (Services.volume + "%")
                font.family: Theme.fontFamily
                font.pixelSize: 11
                font.weight: Font.Bold
                color: Services.muted ? Theme.paperDim : Theme.paperFg
            }
        }
    }
}

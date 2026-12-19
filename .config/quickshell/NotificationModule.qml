import QtQuick

Island {
    id: root
    horizontalPadding: 10
    hovered: notifMouse.containsMouse
    active: Services.notifHasUnread
    dimmed: Services.notifDnd && !Services.notifHasUnread

    function iconGlyph() {
        if (Services.notifDnd) {
            return Services.notifHasUnread ? "󰂠" : "󰪓";
        }
        return Services.notifHasUnread ? "󱅫" : "󰂜";
    }

    Row {
        anchors.centerIn: parent
        spacing: 5

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.iconGlyph()
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize + 2
            color: root.active ? Theme.inkBg : (root.dimmed ? Theme.paperDim : Theme.paperFg)
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: Services.notifCount > 0
            text: Services.notifCount.toString()
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize - 1
            font.weight: Font.Bold
            color: root.active ? Theme.inkBg : Theme.paperFg
        }
    }

    MouseArea {
        id: notifMouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                Services.toggleNotifDnd();
            } else {
                Services.toggleNotifPanel();
            }
        }
    }
}

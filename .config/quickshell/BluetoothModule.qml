import QtQuick
import Quickshell

Island {
    id: root
    hovered: btMouse.containsMouse
    dimmed: !Services.btPowered

    function truncate(str, maxLen) {
        if (!str) return "";
        return str.length > maxLen ? str.slice(0, maxLen - 1) + "…" : str;
    }

    Text {
        anchors.centerIn: parent
        text: {
            if (!Services.btPowered) return "BT OFF";
            if (Services.btDevice !== "") return "BT " + root.truncate(Services.btDevice, 14);
            return "BT ON";
        }
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize
        font.weight: Font.Medium
        color: Services.btPowered ? Theme.paperFg : Theme.paperDim
    }

    MouseArea {
        id: btMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Quickshell.execDetached(["blueman-manager"])
    }
}

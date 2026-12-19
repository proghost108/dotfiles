import QtQuick
import Quickshell

Island {
    id: root
    hovered: netMouse.containsMouse
    dimmed: Services.netType === "offline"

    Text {
        anchors.centerIn: parent
        text: {
            if (Services.netType === "wifi") return "WIFI " + Services.netSignal + "%";
            if (Services.netType === "ethernet") return "ETH";
            return "OFFLINE";
        }
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize
        font.weight: Font.Medium
        color: Services.netType === "offline" ? Theme.paperDim : Theme.paperFg
    }

    MouseArea {
        id: netMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Quickshell.execDetached(["nm-connection-editor"])
    }
}

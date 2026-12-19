import QtQuick

Island {
    visible: Services.activeSubmap !== ""
    active: true

    Text {
        anchors.centerIn: parent
        text: "MODE " + Services.activeSubmap.toUpperCase()
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize
        font.weight: Font.Bold
        color: Theme.inkBg
    }
}

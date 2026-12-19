import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: dclock

    anchors {
        bottom: true
        right: true
    }

    margins {
        bottom: 28
        right: 36
    }

    implicitWidth: col.implicitWidth + 12
    implicitHeight: col.implicitHeight + 8
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    mask: Region {}
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "qs-desktop-clock"

    SystemClock {
        id: clk
        precision: SystemClock.Minutes
    }

    Column {
        id: col
        anchors.centerIn: parent
        spacing: 2

        Text {
            anchors.right: parent.right
            text: Qt.formatDateTime(clk.date, "hh:mm")
            font.family: Theme.fontFamily
            font.pixelSize: 56
            font.weight: Font.Bold
            font.letterSpacing: -2
            color: Qt.rgba(0.92, 0.92, 0.89, 0.36)
        }

        Text {
            anchors.right: parent.right
            text: Qt.formatDateTime(clk.date, "dddd · dd MMM").toUpperCase()
            font.family: Theme.fontFamily
            font.pixelSize: 11
            font.weight: Font.Medium
            font.letterSpacing: 1.6
            color: Qt.rgba(0.92, 0.92, 0.89, 0.24)
        }
    }
}

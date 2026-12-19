import QtQuick

Island {
    id: root
    readonly property bool isCritical: Services.hasBattery && !Services.batteryCharging && Services.batteryPercent <= 15
    readonly property bool isWarning: Services.hasBattery && !Services.batteryCharging && Services.batteryPercent <= 30 && !isCritical

    visible: Services.hasBattery
    active: isCritical
    border.color: isCritical ? Theme.paperFg : (isWarning ? Theme.paperFg : (Services.batteryCharging ? Theme.paperMuted : Theme.inkBorder))

    Text {
        anchors.centerIn: parent
        text: {
            if (Services.batteryFull) return "FULL";
            if (Services.batteryCharging) return "CHG " + Services.batteryPercent + "%";
            return "BAT " + Services.batteryPercent + "%";
        }
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize
        font.weight: root.isCritical ? Font.Bold : Font.Medium
        color: root.isCritical ? Theme.inkBg : Theme.paperFg
    }
}

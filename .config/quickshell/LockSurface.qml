import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland

WlSessionLockSurface {
    id: surface

    color: "#0a0a0a"

    readonly property string wallpaperPath: "file:///home/rai/Pictures/Wallpapers/black-and-white-topographic-complexity-backiee-HD.jpg"
    property real reveal: 0.0
    property bool unlockedFlash: false
    property real shakeOffset: 0.0

    Component.onCompleted: {
        reveal = 1.0;
        pwInput.forceActiveFocus();
    }

    function volumeGlyph() {
        if (Services.muted || Services.volume === 0) return "󰝟";
        if (Services.volume < 35) return "󰕿";
        if (Services.volume < 70) return "󰖀";
        return "󰕾";
    }

    function netGlyph() {
        if (Services.netType === "ethernet") return "󰈀";
        if (Services.netType === "offline") return "󰤭";
        if (Services.netSignal >= 75) return "󰤨";
        if (Services.netSignal >= 50) return "󰤥";
        if (Services.netSignal >= 25) return "󰤢";
        return "󰤟";
    }

    Connections {
        target: LockContext

        function onAuthFailed() {
            pwInput.text = "";
            shakeAnim.restart();
            pwInput.forceActiveFocus();
        }

        function onUnlockSuccess() {
            surface.unlockedFlash = true;
        }
    }

    SequentialAnimation {
        id: shakeAnim
        NumberAnimation { target: surface; property: "shakeOffset"; to: -12; duration: 45; easing.type: Easing.OutQuad }
        NumberAnimation { target: surface; property: "shakeOffset"; to: 12;  duration: 55; easing.type: Easing.InOutQuad }
        NumberAnimation { target: surface; property: "shakeOffset"; to: -9;  duration: 50; easing.type: Easing.InOutQuad }
        NumberAnimation { target: surface; property: "shakeOffset"; to: 7;   duration: 45; easing.type: Easing.InOutQuad }
        NumberAnimation { target: surface; property: "shakeOffset"; to: -4;  duration: 40; easing.type: Easing.InOutQuad }
        NumberAnimation { target: surface; property: "shakeOffset"; to: 0;   duration: 40; easing.type: Easing.OutQuad }
    }

    Behavior on reveal {
        NumberAnimation { duration: 360; easing.type: Easing.OutCubic }
    }

    // --- Frosted blurred topographic backdrop ---
    Image {
        id: bgImg
        anchors.fill: parent
        source: surface.wallpaperPath
        fillMode: Image.PreserveAspectCrop
        smooth: true
        visible: false
    }

    MultiEffect {
        anchors.fill: parent
        source: bgImg
        blurEnabled: true
        blur: 0.72 * surface.reveal
        blurMax: 40
        brightness: -0.34
        contrast: 0.08
    }

    // Subtle dark vignette overlay
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(0.03, 0.03, 0.03, 0.58) }
            GradientStop { position: 0.5; color: Qt.rgba(0.04, 0.04, 0.04, 0.34) }
            GradientStop { position: 1.0; color: Qt.rgba(0.02, 0.02, 0.02, 0.68) }
        }
    }

    // Keep password field focused if user clicks anywhere on backdrop
    MouseArea {
        anchors.fill: parent
        onClicked: pwInput.forceActiveFocus()
    }

    // --- Caelestia-style frosted dashboard centerpiece ---
    Rectangle {
        id: mainCard
        width: Math.min(parent.width - 64, 780)
        height: 410
        anchors.centerIn: parent
        anchors.verticalCenterOffset: Math.round((1.0 - surface.reveal) * 26)
        opacity: surface.reveal
        radius: 32
        color: Qt.rgba(0.04, 0.04, 0.04, 0.74)
        border.width: 1
        border.color: Qt.rgba(0.92, 0.92, 0.89, 0.14)

        // Subtle inner highlight border
        Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            radius: 31
            color: "transparent"
            border.width: 1
            border.color: Qt.rgba(0.92, 0.92, 0.89, 0.04)
        }

        Row {
            anchors.fill: parent
            anchors.margins: 28
            spacing: 28

            // === LEFT COLUMN: Hero stacked clock & system chips ===
            Item {
                width: (parent.width - 28) * 0.48
                height: parent.height

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.right: parent.right
                    spacing: 14

                    // Stacked two-tone clock
                    Row {
                        spacing: 10

                        Column {
                            spacing: -20

                            Text {
                                text: Qt.formatDateTime(lockClock.date, "hh")
                                font.family: Theme.fontFamily
                                font.pixelSize: 104
                                font.weight: Font.Bold
                                color: Theme.paperFg
                            }

                            Text {
                                text: Qt.formatDateTime(lockClock.date, "mm")
                                font.family: Theme.fontFamily
                                font.pixelSize: 104
                                font.weight: Font.Light
                                color: Theme.paperMuted
                            }
                        }

                        // AM/PM pill tucked next to hours
                        Rectangle {
                            anchors.top: parent.top
                            anchors.topMargin: 24
                            width: ampmText.implicitWidth + 16
                            height: 24
                            radius: 12
                            color: Qt.rgba(0.92, 0.92, 0.89, 0.10)
                            border.width: 1
                            border.color: Qt.rgba(0.92, 0.92, 0.89, 0.16)

                            Text {
                                id: ampmText
                                anchors.centerIn: parent
                                text: Qt.formatDateTime(lockClock.date, "AP")
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                font.weight: Font.Bold
                                color: Theme.paperFg
                            }
                        }
                    }

                    // Date line
                    Row {
                        spacing: 8

                        Text {
                            text: Qt.formatDateTime(lockClock.date, "dddd").toUpperCase()
                            font.family: Theme.fontFamily
                            font.pixelSize: 13
                            font.weight: Font.Bold
                            font.letterSpacing: 1.0
                            color: Theme.paperFg
                        }

                        Text {
                            text: "·"
                            font.family: Theme.fontFamily
                            font.pixelSize: 13
                            color: Theme.paperDim
                        }

                        Text {
                            text: Qt.formatDateTime(lockClock.date, "dd MMM yyyy").toUpperCase()
                            font.family: Theme.fontFamily
                            font.pixelSize: 13
                            font.letterSpacing: 0.6
                            color: Theme.paperMuted
                        }
                    }

                    // Hairline divider
                    Rectangle {
                        width: parent.width * 0.88
                        height: 1
                        color: Qt.rgba(0.92, 0.92, 0.89, 0.10)
                    }

                    // Status chips row
                    Flow {
                        width: parent.width
                        spacing: 8

                        // Network chip
                        Rectangle {
                            height: 28
                            width: netChipRow.implicitWidth + 18
                            radius: 14
                            color: Qt.rgba(0.08, 0.08, 0.08, 0.85)
                            border.width: 1
                            border.color: Qt.rgba(0.92, 0.92, 0.89, 0.12)

                            Row {
                                id: netChipRow
                                anchors.centerIn: parent
                                spacing: 6

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: surface.netGlyph()
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 13
                                    color: Services.netType === "offline" ? Theme.paperDim : Theme.paperFg
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: Services.netType === "wifi" ? (Services.netSignal + "%") : (Services.netType === "ethernet" ? "ETH" : "OFF")
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                    color: Theme.paperMuted
                                }
                            }
                        }

                        // Audio chip
                        Rectangle {
                            height: 28
                            width: volChipRow.implicitWidth + 18
                            radius: 14
                            color: Qt.rgba(0.08, 0.08, 0.08, 0.85)
                            border.width: 1
                            border.color: Qt.rgba(0.92, 0.92, 0.89, 0.12)

                            Row {
                                id: volChipRow
                                anchors.centerIn: parent
                                spacing: 6

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: surface.volumeGlyph()
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 13
                                    color: Services.muted ? Theme.paperDim : Theme.paperFg
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: Services.muted ? "MUTE" : (Services.volume + "%")
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                    color: Theme.paperMuted
                                }
                            }
                        }

                        // Battery chip (only when present)
                        Rectangle {
                            visible: Services.hasBattery
                            height: 28
                            width: batChipRow.implicitWidth + 18
                            radius: 14
                            color: Qt.rgba(0.08, 0.08, 0.08, 0.85)
                            border.width: 1
                            border.color: Qt.rgba(0.92, 0.92, 0.89, 0.12)

                            Row {
                                id: batChipRow
                                anchors.centerIn: parent
                                spacing: 6

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: Services.batteryCharging ? "󰂄" : "󰁹"
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 13
                                    color: Theme.paperFg
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: Services.batteryPercent + "%"
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                    color: Theme.paperMuted
                                }
                            }
                        }

                        // Uptime chip
                        Rectangle {
                            visible: Services.uptimeText !== ""
                            height: 28
                            width: upChipRow.implicitWidth + 18
                            radius: 14
                            color: Qt.rgba(0.08, 0.08, 0.08, 0.85)
                            border.width: 1
                            border.color: Qt.rgba(0.92, 0.92, 0.89, 0.12)

                            Row {
                                id: upChipRow
                                anchors.centerIn: parent
                                spacing: 6

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "󰅐"
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 13
                                    color: Theme.paperFg
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: Services.uptimeText
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                    color: Theme.paperMuted
                                }
                            }
                        }
                    }
                }
            }

            // === RIGHT COLUMN: Frosted auth card ===
            Rectangle {
                width: (parent.width - 28) * 0.52
                height: parent.height
                radius: 24
                color: Qt.rgba(0.08, 0.08, 0.08, 0.82)
                border.width: 1
                border.color: Qt.rgba(0.92, 0.92, 0.89, 0.10)

                Column {
                    anchors.centerIn: parent
                    width: parent.width - 48
                    spacing: 18

                    // Circular monogram avatar with breathing auth ring
                    Item {
                        width: 102
                        height: 102
                        anchors.horizontalCenter: parent.horizontalCenter

                        // Outer animated halo ring
                        Rectangle {
                            id: haloRing
                            anchors.fill: parent
                            radius: width / 2
                            color: "transparent"
                            border.width: 1.5
                            border.color: LockContext.authenticating
                                ? Theme.paperFg
                                : (LockContext.errorText !== "" ? Theme.paperFg : Qt.rgba(0.92, 0.92, 0.89, 0.24))

                            SequentialAnimation on scale {
                                running: LockContext.authenticating
                                loops: Animation.Infinite
                                NumberAnimation { to: 1.07; duration: 480; easing.type: Easing.InOutSine }
                                NumberAnimation { to: 1.0;  duration: 480; easing.type: Easing.InOutSine }
                            }
                        }

                        // Inner avatar disc
                        Rectangle {
                            anchors.centerIn: parent
                            width: 82
                            height: 82
                            radius: width / 2
                            color: Theme.inkSurface
                            border.width: 1
                            border.color: Theme.inkBorder

                            Text {
                                anchors.centerIn: parent
                                text: Services.currentUser.charAt(0).toUpperCase()
                                font.family: Theme.fontFamily
                                font.pixelSize: 34
                                font.weight: Font.Bold
                                color: Theme.paperFg
                            }
                        }
                    }

                    // Greeting & username
                    Column {
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 3

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "SESSION LOCKED"
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                            font.weight: Font.Bold
                            font.letterSpacing: 1.6
                            color: Theme.paperDim
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: Services.currentUser
                            font.family: Theme.fontFamily
                            font.pixelSize: 20
                            font.weight: Font.Bold
                            color: Theme.paperFg
                        }
                    }

                    // Caelestia-style password pill
                    Item {
                        width: parent.width
                        height: 50

                        Rectangle {
                            id: pwPill
                            anchors.fill: parent
                            anchors.leftMargin: surface.shakeOffset
                            anchors.rightMargin: -surface.shakeOffset
                            radius: 25
                            color: Theme.inkBg
                            border.width: LockContext.errorText !== "" ? 1.5 : 1
                            border.color: LockContext.errorText !== ""
                                ? Theme.paperFg
                                : (pwInput.activeFocus ? Qt.rgba(0.92, 0.92, 0.89, 0.55) : Theme.inkBorder)

                            Behavior on border.color {
                                ColorAnimation { duration: 140 }
                            }

                            // Left lock glyph
                            Text {
                                id: lockIcon
                                anchors.left: parent.left
                                anchors.leftMargin: 16
                                anchors.verticalCenter: parent.verticalCenter
                                text: surface.unlockedFlash ? "󰌿" : "󰌾"
                                font.family: Theme.fontFamily
                                font.pixelSize: 15
                                color: LockContext.authenticating ? Theme.paperFg : Theme.paperMuted
                            }

                            // Hidden real input
                            TextInput {
                                id: pwInput
                                anchors.left: lockIcon.right
                                anchors.right: submitBtn.left
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                verticalAlignment: TextInput.AlignVCenter
                                echoMode: TextInput.Password
                                color: "transparent"
                                cursorVisible: false
                                selectionColor: "transparent"
                                selectedTextColor: "transparent"
                                focus: true
                                enabled: !LockContext.authenticating
                                onAccepted: LockContext.submitPassword(text)
                                onTextChanged: {
                                    if (text.length > 0 && LockContext.errorText !== "") {
                                        LockContext.errorText = "";
                                    }
                                }
                            }

                            // Placeholder text
                            Text {
                                anchors.left: lockIcon.right
                                anchors.leftMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                visible: pwInput.text.length === 0
                                text: LockContext.authenticating ? "Authenticating…" : "Enter password"
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                color: Theme.paperDim
                            }

                            // Animated circular password dots
                            Row {
                                anchors.left: lockIcon.right
                                anchors.right: submitBtn.left
                                anchors.leftMargin: 12
                                anchors.rightMargin: 8
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 7
                                clip: true
                                visible: pwInput.text.length > 0

                                Repeater {
                                    model: Math.min(pwInput.text.length, 16)
                                    delegate: Rectangle {
                                        width: 8
                                        height: 8
                                        radius: 4
                                        color: Theme.paperFg

                                        Component.onCompleted: dotPop.start()
                                        NumberAnimation on scale {
                                            id: dotPop
                                            from: 0.2
                                            to: 1.0
                                            duration: 120
                                            easing.type: Easing.OutBack
                                        }
                                    }
                                }
                            }

                            // Right circular submit button
                            Rectangle {
                                id: submitBtn
                                anchors.right: parent.right
                                anchors.rightMargin: 6
                                anchors.verticalCenter: parent.verticalCenter
                                width: 38
                                height: 38
                                radius: 19
                                color: (pwInput.text.length > 0 && !LockContext.authenticating)
                                    ? Theme.paperFg
                                    : Theme.inkSurface
                                border.width: 1
                                border.color: (pwInput.text.length > 0 && !LockContext.authenticating)
                                    ? Theme.paperFg
                                    : Theme.inkDivider

                                Behavior on color {
                                    ColorAnimation { duration: 140 }
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text: LockContext.authenticating ? "󰅐" : "󰁔"
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 15
                                    color: (pwInput.text.length > 0 && !LockContext.authenticating)
                                        ? Theme.inkBg
                                        : Theme.paperMuted
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: LockContext.submitPassword(pwInput.text)
                                }
                            }
                        }
                    }

                    // Feedback / error label
                    Item {
                        width: parent.width
                        height: 22

                        Rectangle {
                            anchors.centerIn: parent
                            visible: LockContext.errorText !== ""
                            width: errLabel.implicitWidth + 20
                            height: 22
                            radius: 11
                            color: Theme.paperFg

                            Text {
                                id: errLabel
                                anchors.centerIn: parent
                                text: LockContext.failCount > 1
                                    ? (LockContext.errorText + "  (" + LockContext.failCount + ")")
                                    : LockContext.errorText
                                font.family: Theme.fontFamily
                                font.pixelSize: 10
                                font.weight: Font.Bold
                                color: Theme.inkBg
                            }
                        }
                    }
                }
            }
        }
    }

    // --- Bottom floating session dock pill ---
    Rectangle {
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 28
        anchors.horizontalCenter: parent.horizontalCenter
        width: dockRow.implicitWidth + 16
        height: 44
        radius: 22
        color: Qt.rgba(0.04, 0.04, 0.04, 0.78)
        border.width: 1
        border.color: Qt.rgba(0.92, 0.92, 0.89, 0.14)
        opacity: surface.reveal

        Row {
            id: dockRow
            anchors.centerIn: parent
            spacing: 6

            Repeater {
                model: [
                    { icon: "󰒲", label: "Sleep", cmd: ["systemctl", "suspend"] },
                    { icon: "󰜉", label: "Reboot", cmd: ["systemctl", "reboot"] },
                    { icon: "󰐥", label: "Power", cmd: ["systemctl", "poweroff"] }
                ]

                delegate: Rectangle {
                    required property var modelData
                    height: 30
                    width: btnRow.implicitWidth + 20
                    radius: 15
                    color: dockMouse.containsMouse ? Theme.paperFg : "transparent"

                    Behavior on color {
                        ColorAnimation { duration: 120 }
                    }

                    Row {
                        id: btnRow
                        anchors.centerIn: parent
                        spacing: 6

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.icon
                            font.family: Theme.fontFamily
                            font.pixelSize: 13
                            color: dockMouse.containsMouse ? Theme.inkBg : Theme.paperFg
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.label
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            font.weight: Font.Medium
                            color: dockMouse.containsMouse ? Theme.inkBg : Theme.paperMuted
                        }
                    }

                    MouseArea {
                        id: dockMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Quickshell.execDetached(modelData.cmd)
                    }
                }
            }
        }
    }

    SystemClock {
        id: lockClock
        precision: SystemClock.Minutes
    }
}

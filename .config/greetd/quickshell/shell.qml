import QtQuick
import Quickshell
import Quickshell.Services.Greetd

ShellRoot {
    id: root

    // E-ink monochrome palette
    readonly property color inkBg:      "#070707"
    readonly property color inkSurface: "#121211"
    readonly property color inkHover:   "#1e1e1c"
    readonly property color inkBorder:  "#343430"
    readonly property color inkDivider: "#222220"
    readonly property color paperFg:    "#eaeae4"
    readonly property color paperMid:   "#a6a69e"
    readonly property color paperMuted: "#767670"
    readonly property color paperDim:   "#4a4a46"
    readonly property string fontName:  "JetBrainsMono Nerd Font"

    readonly property var sessions: [
        { name: "Hyprland", cmd: ["start-hyprland"] },
        { name: "Hyprland (uwsm)", cmd: ["uwsm", "start", "-e", "-D", "Hyprland", "hyprland.desktop"] }
    ]
    property int sessionIndex: 0
    property string username: "rai"
    property bool editingUser: false
    property bool authenticating: false
    property string errorText: ""
    property int failCount: 0
    property string _pendingPassword: ""
    property real shakeOffset: 0.0
    property real wavePhase: 0.0

    readonly property bool isPreview: !Greetd.available

    signal failShake()

    function startAuth(pw) {
        if (!pw || pw.length === 0 || authenticating) return;
        const user = username.trim();
        if (user.length === 0) {
            errorText = "Enter username";
            failShake();
            return;
        }
        errorText = "";

        if (isPreview) {
            errorText = "Preview mode · runs via greetd";
            failShake();
            return;
        }

        authenticating = true;
        _pendingPassword = pw;

        if (Greetd.state === GreetdState.Inactive) {
            Greetd.createSession(user);
        } else if (Greetd.state === GreetdState.Authenticating) {
            Greetd.respond(pw);
            _pendingPassword = "";
        }
    }

    Connections {
        target: Greetd

        function onAuthMessage(message, error, responseRequired, echoResponse) {
            if (error) {
                root.errorText = message || "Auth error";
                root.failShake();
            }
            if (responseRequired && root._pendingPassword !== "") {
                const pw = root._pendingPassword;
                root._pendingPassword = "";
                Greetd.respond(pw);
            }
        }

        function onAuthFailure(message) {
            root.authenticating = false;
            root._pendingPassword = "";
            root.errorText = "Incorrect password";
            root.failCount += 1;
            root.failShake();
            if (Greetd.state !== GreetdState.Inactive) {
                Greetd.cancelSession();
            }
        }

        function onReadyToLaunch() {
            root.authenticating = false;
            root.errorText = "";
            Greetd.launch(root.sessions[root.sessionIndex].cmd);
        }

        function onError(err) {
            root.authenticating = false;
            root._pendingPassword = "";
            root.errorText = err || "Login failed";
            root.failShake();
        }
    }

    SystemClock {
        id: clock
        precision: SystemClock.Seconds
    }

    FloatingWindow {
        id: win
        visible: true
        fullscreen: true
        title: "E-Ink Login"
        color: root.inkBg
        implicitWidth: 1280
        implicitHeight: 720

        property real reveal: 0.0
        readonly property bool colonBright: (clock.date.getSeconds() % 2) === 0

        Component.onCompleted: {
            reveal = 1.0;
            pwInput.forceActiveFocus();
        }

        Behavior on reveal {
            NumberAnimation { duration: 480; easing.type: Easing.OutCubic }
        }

        Connections {
            target: root
            function onFailShake() {
                pwInput.text = "";
                shakeSeq.restart();
                pwInput.forceActiveFocus();
            }
        }

        SequentialAnimation {
            id: shakeSeq
            NumberAnimation { target: root; property: "shakeOffset"; to: -12; duration: 42; easing.type: Easing.OutQuad }
            NumberAnimation { target: root; property: "shakeOffset"; to: 12;  duration: 50; easing.type: Easing.InOutQuad }
            NumberAnimation { target: root; property: "shakeOffset"; to: -8;  duration: 45; easing.type: Easing.InOutQuad }
            NumberAnimation { target: root; property: "shakeOffset"; to: 6;   duration: 42; easing.type: Easing.InOutQuad }
            NumberAnimation { target: root; property: "shakeOffset"; to: -3;  duration: 38; easing.type: Easing.InOutQuad }
            NumberAnimation { target: root; property: "shakeOffset"; to: 0;   duration: 38; easing.type: Easing.OutQuad }
        }

        // Gentle ~24fps animation timer for custom procedural backdrop
        Timer {
            interval: 42
            running: true
            repeat: true
            onTriggered: {
                root.wavePhase += 0.012;
                bgCanvas.requestPaint();
            }
        }

        // === CUSTOM PROCEDURAL BACKGROUND: Animated monochrome ridge contours + dot grid ===
        Canvas {
            id: bgCanvas
            anchors.fill: parent
            antialiasing: true

            onPaint: {
                const ctx = getContext("2d");
                const w = width;
                const h = height;
                const t = root.wavePhase;

                // Matte black base
                ctx.fillStyle = "#070707";
                ctx.fillRect(0, 0, w, h);

                // Subtle architectural dot matrix
                const step = 36;
                ctx.fillStyle = "rgba(234, 234, 228, 0.055)";
                for (let x = step / 2; x < w; x += step) {
                    for (let y = step / 2; y < h; y += step) {
                        ctx.fillRect(x, y, 1.3, 1.3);
                    }
                }

                // Flowing monochrome topographic contour lines across the canvas
                const lineCount = 26;
                const baseTop = h * 0.14;
                const spanY = h * 0.86;
                ctx.lineWidth = 1.05;

                for (let i = 0; i < lineCount; i++) {
                    const norm = i / (lineCount - 1);
                    const yBase = baseTop + norm * spanY;
                    // Lines fade gently near top and peak around lower-middle ridge
                    const ridgeFactor = Math.sin(norm * Math.PI);
                    const alpha = 0.05 + ridgeFactor * 0.19;
                    ctx.strokeStyle = "rgba(234, 234, 228, " + alpha.toFixed(3) + ")";

                    ctx.beginPath();
                    const segs = 90;
                    for (let s = 0; s <= segs; s++) {
                        const u = s / segs;
                        const x = u * w;
                        // Layered organic wave heightfield
                        const wave1 = Math.sin(u * 5.2 + t + i * 0.24) * 34;
                        const wave2 = Math.cos(u * 9.6 - t * 0.7 + i * 0.18) * 16;
                        const wave3 = Math.sin(u * 2.4 + t * 0.45 - i * 0.11) * 48;
                        // Subtle depression valley behind the center clock so typography breathes cleanly
                        const dx = u - 0.5;
                        const dy = norm - 0.36;
                        const distSq = dx * dx * 3.8 + dy * dy * 4.5;
                        const bell = Math.exp(-distSq * 2.2);
                        const y = yBase + (wave1 + wave2 + wave3) * (0.45 + 0.55 * (1.0 - bell)) + bell * 18;
                        if (s === 0) ctx.moveTo(x, y);
                        else ctx.lineTo(x, y);
                    }
                    ctx.stroke();
                }

                // Concentric whisper rings behind the hero clock
                const cx = w * 0.5;
                const cy = h * 0.44;
                for (let r = 0; r < 3; r++) {
                    const radius = Math.min(w, h) * (0.24 + r * 0.11) + Math.sin(t * 0.8 + r) * 5;
                    ctx.strokeStyle = "rgba(234, 234, 228, " + (0.075 - r * 0.02).toFixed(3) + ")";
                    ctx.lineWidth = 1;
                    ctx.beginPath();
                    ctx.arc(cx, cy, radius, 0, Math.PI * 2);
                    ctx.stroke();
                }

                // Soft vertical vignette so top & bottom edges frame the canvas
                const vig = ctx.createRadialGradient(cx, cy, Math.min(w, h) * 0.12, cx, cy, Math.max(w, h) * 0.72);
                vig.addColorStop(0.0, "rgba(7, 7, 7, 0.48)");
                vig.addColorStop(0.6, "rgba(7, 7, 7, 0.18)");
                vig.addColorStop(1.0, "rgba(7, 7, 7, 0.76)");
                ctx.fillStyle = vig;
                ctx.fillRect(0, 0, w, h);
            }
        }

        // Architectural corner crosshair fiducials
        Repeater {
            model: [
                { ax: 0, ay: 0, ox: 26, oy: 26 },
                { ax: 1, ay: 0, ox: -26, oy: 26 },
                { ax: 0, ay: 1, ox: 26, oy: -26 },
                { ax: 1, ay: 1, ox: -26, oy: -26 }
            ]

            delegate: Item {
                required property var modelData
                x: modelData.ax === 0 ? modelData.ox : (win.width + modelData.ox)
                y: modelData.ay === 0 ? modelData.oy : (win.height + modelData.oy)
                opacity: 0.35 * win.reveal

                Rectangle {
                    x: -6; y: -0.5; width: 12; height: 1
                    color: root.paperFg
                }
                Rectangle {
                    x: -0.5; y: -6; width: 1; height: 12
                    color: root.paperFg
                }
            }
        }

        // Click backdrop to refocus password field & close username editing
        MouseArea {
            anchors.fill: parent
            onClicked: {
                root.editingUser = false;
                pwInput.forceActiveFocus();
            }
        }

        // === TOP EDITORIAL BAR (minimal, unboxed) ===
        Item {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.topMargin: 28
            anchors.leftMargin: 52
            anchors.rightMargin: 52
            height: 28
            opacity: win.reveal

            // Left system tag
            Row {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 6
                    height: 6
                    radius: 3
                    color: root.authenticating ? root.paperFg : root.paperMid

                    SequentialAnimation on opacity {
                        running: true
                        loops: Animation.Infinite
                        NumberAnimation { to: 0.35; duration: 1400; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 1.0;  duration: 1400; easing.type: Easing.InOutSine }
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.isPreview ? "ARCH LINUX  ·  PREVIEW MODE" : "ARCH LINUX  ·  WAYLAND"
                    font.family: root.fontName
                    font.pixelSize: 10
                    font.weight: Font.Bold
                    font.letterSpacing: 1.6
                    color: root.paperMuted
                }
            }

            // Right session switcher pill
            Rectangle {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                height: 28
                width: sessRow.implicitWidth + 22
                radius: 14
                color: sessMouse.containsMouse ? root.inkHover : Qt.rgba(0.06, 0.06, 0.06, 0.65)
                border.width: 1
                border.color: sessMouse.containsMouse ? root.paperMuted : root.inkBorder

                Behavior on color { ColorAnimation { duration: 120 } }

                Row {
                    id: sessRow
                    anchors.centerIn: parent
                    spacing: 7

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "󰍹"
                        font.family: root.fontName
                        font.pixelSize: 12
                        color: root.paperFg
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.sessions[root.sessionIndex].name.toUpperCase()
                        font.family: root.fontName
                        font.pixelSize: 10
                        font.weight: Font.Bold
                        font.letterSpacing: 0.8
                        color: root.paperFg
                    }
                }

                MouseArea {
                    id: sessMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.sessionIndex = (root.sessionIndex + 1) % root.sessions.length;
                        pwInput.forceActiveFocus();
                    }
                }
            }
        }

        // === CENTERPIECE: Giant editorial full-bleed clock (no card!) ===
        Column {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -42 + Math.round((1.0 - win.reveal) * 18)
            spacing: 10
            opacity: win.reveal

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 0

                Text {
                    text: Qt.formatDateTime(clock.date, "hh")
                    font.family: root.fontName
                    font.pixelSize: Math.max(96, Math.min(168, Math.round(win.width * 0.115)))
                    font.weight: Font.Bold
                    font.letterSpacing: -4
                    color: root.paperFg
                }

                Text {
                    text: ":"
                    font.family: root.fontName
                    font.pixelSize: Math.max(96, Math.min(168, Math.round(win.width * 0.115)))
                    font.weight: Font.Light
                    color: root.paperMuted
                    opacity: win.colonBright ? 0.92 : 0.25

                    Behavior on opacity {
                        NumberAnimation { duration: 260; easing.type: Easing.InOutQuad }
                    }
                }

                Text {
                    text: Qt.formatDateTime(clock.date, "mm")
                    font.family: root.fontName
                    font.pixelSize: Math.max(96, Math.min(168, Math.round(win.width * 0.115)))
                    font.weight: Font.Light
                    font.letterSpacing: -4
                    color: root.paperMid
                }

                Text {
                    anchors.top: parent.top
                    anchors.topMargin: 24
                    leftPadding: 10
                    text: Qt.formatDateTime(clock.date, "AP")
                    font.family: root.fontName
                    font.pixelSize: 16
                    font.weight: Font.Bold
                    font.letterSpacing: 1.5
                    color: root.paperMuted
                }
            }

            // Date subtitle
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 14

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 28
                    height: 1
                    color: root.paperDim
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Qt.formatDateTime(clock.date, "dddd  ·  dd MMMM yyyy").toUpperCase()
                    font.family: root.fontName
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    font.letterSpacing: 2.2
                    color: root.paperMid
                }

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 28
                    height: 1
                    color: root.paperDim
                }
            }
        }

        // === BOTTOM-CENTER: Single minimal floating login pill ===
        Column {
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 64
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 10
            opacity: win.reveal

            // Floating error pill (only visible on error)
            Item {
                width: loginPill.width
                height: 22

                Rectangle {
                    anchors.centerIn: parent
                    visible: root.errorText !== ""
                    width: errTxt.implicitWidth + 22
                    height: 22
                    radius: 11
                    color: root.paperFg

                    Text {
                        id: errTxt
                        anchors.centerIn: parent
                        text: root.failCount > 1
                            ? (root.errorText + "  (" + root.failCount + ")")
                            : root.errorText
                        font.family: root.fontName
                        font.pixelSize: 10
                        font.weight: Font.Bold
                        color: root.inkBg
                    }
                }
            }

            // Single horizontal login capsule: [R] [rai] │ [••••••••] [→]
            Item {
                id: loginPill
                width: Math.min(win.width - 64, 440)
                height: 52

                Rectangle {
                    anchors.fill: parent
                    anchors.leftMargin: root.shakeOffset
                    anchors.rightMargin: -root.shakeOffset
                    radius: 26
                    color: Qt.rgba(0.05, 0.05, 0.05, 0.88)
                    border.width: root.errorText !== "" ? 1.5 : 1
                    border.color: root.errorText !== ""
                        ? root.paperFg
                        : (pwInput.activeFocus || userInput.activeFocus ? Qt.rgba(0.92, 0.92, 0.89, 0.5) : root.inkBorder)

                    Behavior on border.color { ColorAnimation { duration: 140 } }

                    // Left avatar + username button (click to edit username)
                    Rectangle {
                        id: userBadge
                        anchors.left: parent.left
                        anchors.leftMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        height: 40
                        width: root.editingUser ? 128 : Math.min(128, userDispRow.implicitWidth + 20)
                        radius: 20
                        color: (userMouse.containsMouse || root.editingUser) ? root.inkHover : root.inkSurface
                        border.width: 1
                        border.color: root.editingUser ? root.paperMuted : root.inkDivider

                        Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

                        Row {
                            id: userDispRow
                            anchors.centerIn: parent
                            spacing: 7
                            visible: !root.editingUser

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 24
                                height: 24
                                radius: 12
                                color: root.paperFg

                                Text {
                                    anchors.centerIn: parent
                                    text: (root.username.trim().length > 0 ? root.username.trim().charAt(0) : "?").toUpperCase()
                                    font.family: root.fontName
                                    font.pixelSize: 12
                                    font.weight: Font.Bold
                                    color: root.inkBg
                                }
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.username.trim() || "user"
                                font.family: root.fontName
                                font.pixelSize: 12
                                font.weight: Font.Bold
                                color: root.paperFg
                            }
                        }

                        TextInput {
                            id: userInput
                            anchors.fill: parent
                            anchors.leftMargin: 14
                            anchors.rightMargin: 14
                            verticalAlignment: TextInput.AlignVCenter
                            visible: root.editingUser
                            text: root.username
                            font.family: root.fontName
                            font.pixelSize: 12
                            font.weight: Font.Bold
                            color: root.paperFg
                            onTextChanged: root.username = text
                            onAccepted: {
                                root.editingUser = false;
                                pwInput.forceActiveFocus();
                            }
                            onActiveFocusChanged: {
                                if (!activeFocus && root.editingUser) {
                                    root.editingUser = false;
                                }
                            }
                        }

                        MouseArea {
                            id: userMouse
                            anchors.fill: parent
                            visible: !root.editingUser
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.editingUser = true;
                                userInput.forceActiveFocus();
                                userInput.selectAll();
                            }
                        }
                    }

                    // Password input (fills center)
                    TextInput {
                        id: pwInput
                        anchors.left: userBadge.right
                        anchors.right: goBtn.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        anchors.leftMargin: 14
                        anchors.rightMargin: 10
                        verticalAlignment: TextInput.AlignVCenter
                        echoMode: TextInput.Password
                        color: "transparent"
                        cursorVisible: false
                        selectionColor: "transparent"
                        selectedTextColor: "transparent"
                        focus: true
                        enabled: !root.authenticating
                        onAccepted: root.startAuth(text)
                        onTextChanged: {
                            if (text.length > 0 && root.errorText !== "") {
                                root.errorText = "";
                            }
                        }
                    }

                    Text {
                        anchors.left: userBadge.right
                        anchors.leftMargin: 16
                        anchors.verticalCenter: parent.verticalCenter
                        visible: pwInput.text.length === 0
                        text: root.authenticating ? "Signing in…" : "password"
                        font.family: root.fontName
                        font.pixelSize: 12
                        font.letterSpacing: 0.6
                        color: root.paperDim
                    }

                    // Popping password dots
                    Row {
                        anchors.left: userBadge.right
                        anchors.right: goBtn.left
                        anchors.leftMargin: 16
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 7
                        clip: true
                        visible: pwInput.text.length > 0

                        Repeater {
                            model: Math.min(pwInput.text.length, 16)
                            delegate: Rectangle {
                                width: 7
                                height: 7
                                radius: 4
                                color: root.paperFg

                                Component.onCompleted: dp.start()
                                NumberAnimation on scale {
                                    id: dp
                                    from: 0.2
                                    to: 1.0
                                    duration: 120
                                    easing.type: Easing.OutBack
                                }
                            }
                        }
                    }

                    // Circular submit button
                    Rectangle {
                        id: goBtn
                        anchors.right: parent.right
                        anchors.rightMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        width: 40
                        height: 40
                        radius: 20
                        color: (pwInput.text.length > 0 && !root.authenticating)
                            ? root.paperFg
                            : root.inkSurface
                        border.width: 1
                        border.color: (pwInput.text.length > 0 && !root.authenticating)
                            ? root.paperFg
                            : root.inkDivider

                        Behavior on color { ColorAnimation { duration: 140 } }

                        Text {
                            anchors.centerIn: parent
                            text: root.authenticating ? "󰅐" : "󰁔"
                            font.family: root.fontName
                            font.pixelSize: 15
                            color: (pwInput.text.length > 0 && !root.authenticating)
                                ? root.inkBg
                                : root.paperMuted
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.startAuth(pwInput.text)
                        }
                    }
                }
            }
        }

        // === BOTTOM-RIGHT: Minimal ghost power actions ===
        Row {
            anchors.bottom: parent.bottom
            anchors.right: parent.right
            anchors.bottomMargin: 24
            anchors.rightMargin: 48
            spacing: 8
            opacity: win.reveal

            Repeater {
                model: [
                    { icon: "󰒲", cmd: ["systemctl", "suspend"] },
                    { icon: "󰜉", cmd: ["systemctl", "reboot"] },
                    { icon: "󰐥", cmd: ["systemctl", "poweroff"] }
                ]

                delegate: Rectangle {
                    required property var modelData
                    width: 30
                    height: 30
                    radius: 15
                    color: pm.containsMouse ? root.paperFg : "transparent"
                    border.width: 1
                    border.color: pm.containsMouse ? root.paperFg : Qt.rgba(0.92, 0.92, 0.89, 0.14)

                    Behavior on color { ColorAnimation { duration: 120 } }

                    Text {
                        anchors.centerIn: parent
                        text: modelData.icon
                        font.family: root.fontName
                        font.pixelSize: 13
                        color: pm.containsMouse ? root.inkBg : root.paperMuted
                    }

                    MouseArea {
                        id: pm
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (!root.isPreview) Quickshell.execDetached(modelData.cmd);
                        }
                    }
                }
            }
        }
    }
}

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: win

    property bool open: false

    // Live metrics
    property int cpuPct: 0
    property int memPct: 0
    property string memLabel: "-- / --"
    property int diskPct: 0
    property string diskLabel: "-- / --"
    property string cpuTemp: "--°C"
    property string gpuTemp: "--°C"
    property string loadAvg: "--"
    property string kernelVer: "--"
    property string hostName: "--"

    property var cpuHistory: []
    property var memHistory: []
    property double _prevTotal: 0
    property double _prevIdle: 0

    readonly property int maxSamples: 32

    visible: open || backdrop.opacity > 0.01
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "qs-sysmon"

    function pushSample(arr, val) {
        const next = arr.slice();
        next.push(Math.max(0, Math.min(100, val)));
        while (next.length > maxSamples) next.shift();
        return next;
    }

    function show() {
        open = true;
        statsProc.running = true;
        keyScope.forceActiveFocus();
        focusTimer.restart();
    }

    function hide() {
        open = false;
    }

    function toggle() {
        if (open) hide(); else show();
    }

    // Only poll while open so there's zero background overhead
    Timer {
        interval: 1500
        repeat: true
        running: win.open
        onTriggered: {
            if (!statsProc.running) statsProc.running = true;
        }
    }

    Process {
        id: statsProc
        command: [
            "sh", "-c",
            "cpu=$(head -n1 /proc/stat); " +
            "mem=$(awk '/^MemTotal:/{t=$2} /^MemAvailable:/{a=$2} END{u=t-a; printf \"%d|%.1f|%.1f\", (t>0?u*100/t:0), u/1048576, t/1048576}' /proc/meminfo); " +
            "dsk=$(df -BG / | awk 'NR==2{gsub(\"G\",\"\",$2); gsub(\"G\",\"\",$3); gsub(\"%\",\"\",$5); printf \"%s|%s|%s\", $5, $3, $2}'); " +
            "ld=$(awk '{print $1\"  \"$2\"  \"$3}' /proc/loadavg); " +
            "ct='--'; gt='--'; " +
            "for h in /sys/class/hwmon/hwmon*; do " +
            "  n=$(cat \"$h/name\" 2>/dev/null); " +
            "  if [ \"$n\" = 'coretemp' ] && [ -f \"$h/temp1_input\" ]; then " +
            "    ct=$(awk '{printf \"%d°C\", $1/1000}' \"$h/temp1_input\"); " +
            "  fi; " +
            "  if [ \"$n\" = 'nouveau' ] || [ \"$n\" = 'amdgpu' ]; then " +
            "    [ -f \"$h/temp1_input\" ] && gt=$(awk '{printf \"%d°C\", $1/1000}' \"$h/temp1_input\"); " +
            "  fi; " +
            "done; " +
            "if [ \"$ct\" = '--' ]; then " +
            "  for h in /sys/class/hwmon/hwmon*; do " +
            "    n=$(cat \"$h/name\" 2>/dev/null); " +
            "    if [ \"$n\" = 'k10temp' ] || [ \"$n\" = 'zenpower' ]; then " +
            "      [ -f \"$h/temp1_input\" ] && ct=$(awk '{printf \"%d°C\", $1/1000}' \"$h/temp1_input\"); " +
            "    fi; " +
            "  done; " +
            "fi; " +
            "if [ \"$gt\" = '--' ]; then " +
            "  for h in /sys/class/hwmon/hwmon*; do " +
            "    [ \"$(cat \"$h/name\" 2>/dev/null)\" = 'pch_skylake' ] && [ -f \"$h/temp1_input\" ] && gt=$(awk '{printf \"%d°C\", $1/1000}' \"$h/temp1_input\"); " +
            "  done; " +
            "fi; " +
            "printf '%s\\n%s\\n%s\\n%s\\n%s\\n%s\\n%s\\n%s\\n' \"$cpu\" \"$mem\" \"$dsk\" \"$ld\" \"$ct\" \"$gt\" \"$(uname -r)\" \"$(uname -n)\""
        ]
        property var _lines: []
        onStarted: { _lines = []; }
        stdout: SplitParser {
            onRead: line => { statsProc._lines.push(line); }
        }
        onExited: {
            const L = statsProc._lines;
            if (L.length < 8) return;

            // CPU delta calculation from /proc/stat
            const parts = L[0].trim().split(/\s+/);
            if (parts.length >= 5) {
                let total = 0;
                for (let i = 1; i < parts.length; i++) total += Number(parts[i]) || 0;
                const idle = (Number(parts[4]) || 0) + (Number(parts[5]) || 0);
                if (win._prevTotal > 0 && total > win._prevTotal) {
                    const dt = total - win._prevTotal;
                    const di = idle - win._prevIdle;
                    win.cpuPct = Math.max(0, Math.min(100, Math.round((dt - di) * 100 / dt)));
                    win.cpuHistory = win.pushSample(win.cpuHistory, win.cpuPct);
                }
                win._prevTotal = total;
                win._prevIdle = idle;
            }

            // Memory
            const mp = L[1].split("|");
            if (mp.length >= 3) {
                win.memPct = parseInt(mp[0]) || 0;
                win.memLabel = mp[1] + " / " + mp[2] + " GB";
                win.memHistory = win.pushSample(win.memHistory, win.memPct);
            }

            // Disk
            const dp = L[2].split("|");
            if (dp.length >= 3) {
                win.diskPct = parseInt(dp[0]) || 0;
                win.diskLabel = dp[1] + " / " + dp[2] + " GB";
            }

            win.loadAvg = L[3].trim();
            win.cpuTemp = L[4].trim() === "--" ? "--°C" : L[4].trim();
            win.gpuTemp = L[5].trim() === "--" ? "--°C" : L[5].trim();
            win.kernelVer = L[6].trim();
            win.hostName = L[7].trim();

            cpuCanvas.requestPaint();
            memCanvas.requestPaint();
        }
    }

    onVisibleChanged: {
        if (visible && open) keyScope.forceActiveFocus();
    }

    Timer {
        id: focusTimer
        interval: 60
        onTriggered: {
            if (win.open) keyScope.forceActiveFocus();
        }
    }

    IpcHandler {
        target: "sysmon"
        function toggle(): void { win.toggle(); }
        function open(): void { win.show(); }
        function close(): void { win.hide(); }
    }

    Rectangle {
        id: backdrop
        anchors.fill: parent
        color: Qt.rgba(0.02, 0.02, 0.02, 0.56)
        opacity: win.open ? 1.0 : 0.0

        Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

        MouseArea {
            anchors.fill: parent
            onClicked: win.hide()
        }
    }

    Rectangle {
        width: Math.min(parent.width - 48, 560)
        height: mainCol.implicitHeight + 32
        anchors.centerIn: parent
        anchors.verticalCenterOffset: win.open ? -16 : 0
        opacity: win.open ? 1.0 : 0.0
        radius: 22
        color: Qt.rgba(0.04, 0.04, 0.04, 0.94)
        border.width: 1
        border.color: Qt.rgba(0.92, 0.92, 0.89, 0.16)

        Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
        Behavior on anchors.verticalCenterOffset { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

        MouseArea { anchors.fill: parent }

        Item {
            id: keyScope
            anchors.fill: parent
            focus: win.open
            Keys.priority: Keys.BeforeItem
            Keys.onEscapePressed: event => { win.hide(); event.accepted = true; }
            Keys.onPressed: event => {
                if (event.key === Qt.Key_R && !statsProc.running) {
                    statsProc.running = true;
                    event.accepted = true;
                }
            }
        }

        Column {
            id: mainCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 16
            spacing: 12

            // Header
            Item {
                width: parent.width
                height: 36

                Row {
                    anchors.left: parent.left
                    anchors.leftMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 10

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "󰍛"
                        font.family: Theme.fontFamily
                        font.pixelSize: 16
                        color: Theme.paperFg
                    }

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1

                        Text {
                            text: "SYSTEM MONITOR"
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.weight: Font.Bold
                            font.letterSpacing: 1.4
                            color: Theme.paperFg
                        }

                        Text {
                            text: win.hostName + "  ·  " + win.kernelVer
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                            color: Theme.paperMuted
                        }
                    }
                }

                Rectangle {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    height: 24
                    width: upTxt.implicitWidth + 18
                    radius: 12
                    color: Theme.inkSurface
                    border.width: 1
                    border.color: Theme.inkDivider

                    Text {
                        id: upTxt
                        anchors.centerIn: parent
                        text: "UP " + (Services.uptimeText || "--")
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                        font.weight: Font.Bold
                        font.letterSpacing: 0.5
                        color: Theme.paperMuted
                    }
                }
            }

            // CPU + RAM sparkline cards
            Row {
                width: parent.width
                spacing: 10

                // CPU card
                Rectangle {
                    width: (parent.width - 10) / 2
                    height: 118
                    radius: 12
                    color: Theme.inkSurface
                    border.width: 1
                    border.color: Theme.inkDivider

                    Column {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 8

                        Item {
                            width: parent.width
                            height: 20

                            Text {
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                text: "CPU"
                                font.family: Theme.fontFamily
                                font.pixelSize: 10
                                font.weight: Font.Bold
                                font.letterSpacing: 1.2
                                color: Theme.paperMuted
                            }

                            Text {
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                text: win.cpuPct + "%"
                                font.family: Theme.fontFamily
                                font.pixelSize: 16
                                font.weight: Font.Bold
                                color: Theme.paperFg
                            }
                        }

                        Canvas {
                            id: cpuCanvas
                            width: parent.width
                            height: 50
                            onPaint: {
                                const ctx = getContext("2d");
                                ctx.clearRect(0, 0, width, height);
                                // Baseline grid
                                ctx.strokeStyle = "rgba(234, 234, 228, 0.08)";
                                ctx.lineWidth = 1;
                                ctx.beginPath();
                                ctx.moveTo(0, height * 0.5);
                                ctx.lineTo(width, height * 0.5);
                                ctx.moveTo(0, height - 1);
                                ctx.lineTo(width, height - 1);
                                ctx.stroke();

                                const data = win.cpuHistory;
                                if (data.length < 2) return;
                                const step = width / (win.maxSamples - 1);
                                const offset = (win.maxSamples - data.length) * step;

                                ctx.beginPath();
                                for (let i = 0; i < data.length; i++) {
                                    const x = offset + i * step;
                                    const y = height - 2 - (data[i] / 100) * (height - 6);
                                    if (i === 0) ctx.moveTo(x, y);
                                    else ctx.lineTo(x, y);
                                }
                                ctx.strokeStyle = "#eaeae4";
                                ctx.lineWidth = 1.6;
                                ctx.stroke();

                                ctx.lineTo(offset + (data.length - 1) * step, height - 1);
                                ctx.lineTo(offset, height - 1);
                                ctx.closePath();
                                ctx.fillStyle = "rgba(234, 234, 228, 0.14)";
                                ctx.fill();
                            }
                        }

                        Text {
                            text: "LOAD  " + win.loadAvg
                            font.family: Theme.fontFamily
                            font.pixelSize: 9
                            color: Theme.paperDim
                        }
                    }
                }

                // RAM card
                Rectangle {
                    width: (parent.width - 10) / 2
                    height: 118
                    radius: 12
                    color: Theme.inkSurface
                    border.width: 1
                    border.color: Theme.inkDivider

                    Column {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 8

                        Item {
                            width: parent.width
                            height: 20

                            Text {
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                text: "MEMORY"
                                font.family: Theme.fontFamily
                                font.pixelSize: 10
                                font.weight: Font.Bold
                                font.letterSpacing: 1.2
                                color: Theme.paperMuted
                            }

                            Text {
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                text: win.memPct + "%"
                                font.family: Theme.fontFamily
                                font.pixelSize: 16
                                font.weight: Font.Bold
                                color: Theme.paperFg
                            }
                        }

                        Canvas {
                            id: memCanvas
                            width: parent.width
                            height: 50
                            onPaint: {
                                const ctx = getContext("2d");
                                ctx.clearRect(0, 0, width, height);
                                ctx.strokeStyle = "rgba(234, 234, 228, 0.08)";
                                ctx.lineWidth = 1;
                                ctx.beginPath();
                                ctx.moveTo(0, height * 0.5);
                                ctx.lineTo(width, height * 0.5);
                                ctx.moveTo(0, height - 1);
                                ctx.lineTo(width, height - 1);
                                ctx.stroke();

                                const data = win.memHistory;
                                if (data.length < 2) return;
                                const step = width / (win.maxSamples - 1);
                                const offset = (win.maxSamples - data.length) * step;

                                ctx.beginPath();
                                for (let i = 0; i < data.length; i++) {
                                    const x = offset + i * step;
                                    const y = height - 2 - (data[i] / 100) * (height - 6);
                                    if (i === 0) ctx.moveTo(x, y);
                                    else ctx.lineTo(x, y);
                                }
                                ctx.strokeStyle = "#d0d0c8";
                                ctx.lineWidth = 1.6;
                                ctx.stroke();

                                ctx.lineTo(offset + (data.length - 1) * step, height - 1);
                                ctx.lineTo(offset, height - 1);
                                ctx.closePath();
                                ctx.fillStyle = "rgba(208, 208, 200, 0.12)";
                                ctx.fill();
                            }
                        }

                        Text {
                            text: win.memLabel
                            font.family: Theme.fontFamily
                            font.pixelSize: 9
                            color: Theme.paperDim
                        }
                    }
                }
            }

            // Bottom stat strip: CPU temp, GPU/PCH temp, Disk
            Row {
                width: parent.width
                spacing: 10

                Repeater {
                    model: [
                        { label: "CPU TEMP", val: win.cpuTemp, sub: "coretemp" },
                        { label: "GPU / PCH", val: win.gpuTemp, sub: "thermal" },
                        { label: "ROOT DISK", val: win.diskPct + "%", sub: win.diskLabel }
                    ]

                    delegate: Rectangle {
                        required property var modelData
                        width: (mainCol.width - 20) / 3
                        height: 62
                        radius: 12
                        color: Theme.inkSurface
                        border.width: 1
                        border.color: Theme.inkDivider

                        Column {
                            anchors.centerIn: parent
                            spacing: 2

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: modelData.label
                                font.family: Theme.fontFamily
                                font.pixelSize: 9
                                font.weight: Font.Bold
                                font.letterSpacing: 1.0
                                color: Theme.paperMuted
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: modelData.val
                                font.family: Theme.fontFamily
                                font.pixelSize: 15
                                font.weight: Font.Bold
                                color: Theme.paperFg
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: modelData.sub
                                font.family: Theme.fontFamily
                                font.pixelSize: 9
                                color: Theme.paperDim
                            }
                        }
                    }
                }
            }

            // Disk bar
            Column {
                width: parent.width
                spacing: 6

                Item {
                    width: parent.width
                    height: 14

                    Text {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: "DISK"
                        font.family: Theme.fontFamily
                        font.pixelSize: 9
                        font.weight: Font.Bold
                        font.letterSpacing: 1.0
                        color: Theme.paperMuted
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: win.diskLabel + "  ·  " + win.diskPct + "%"
                        font.family: Theme.fontFamily
                        font.pixelSize: 9
                        color: Theme.paperDim
                    }
                }

                Rectangle {
                    width: parent.width
                    height: 6
                    radius: 3
                    color: Theme.inkSurface
                    border.width: 1
                    border.color: Theme.inkDivider

                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        width: Math.round(parent.width * Math.max(0, Math.min(1, win.diskPct / 100)))
                        radius: 3
                        color: Theme.paperFg
                        Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                    }
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "updates every 1.5s while open  ·  r refresh  ·  esc close"
                font.family: Theme.fontFamily
                font.pixelSize: 9
                font.letterSpacing: 0.4
                color: Theme.paperDim
            }
        }
    }
}

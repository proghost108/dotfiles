pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

Singleton {
    id: root

    // --- Hyprland Submap ---
    property string activeSubmap: ""

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "submap") {
                root.activeSubmap = event.data ? event.data.trim() : "";
            }
        }
    }

    // --- User & Uptime ---
    readonly property string currentUser: Quickshell.env("USER") || "user"
    property string uptimeText: ""

    Process {
        id: uptimeProc
        command: [
            "sh", "-c",
            "awk '{m=int($1/60); h=int(m/60); d=int(h/24); m%=60; h%=24; " +
            "if(d>0) printf \"%dd %dh\", d, h; else if(h>0) printf \"%dh %dm\", h, m; else printf \"%dm\", m}' /proc/uptime"
        ]
        running: true
        stdout: SplitParser {
            onRead: data => {
                const val = data.trim();
                if (val !== "") root.uptimeText = val;
            }
        }
    }

    Timer {
        interval: 30000
        running: true
        repeat: true
        onTriggered: uptimeProc.running = true
    }

    // --- Clock ---
    readonly property alias clockDate: sysClock.date

    SystemClock {
        id: sysClock
        precision: SystemClock.Minutes
    }

    // --- PipeWire Audio + OSD Trigger ---
    readonly property var audioSink: Pipewire.defaultAudioSink
    readonly property bool audioReady: audioSink !== null && audioSink.audio !== null
    readonly property int volume: audioReady ? Math.round(audioSink.audio.volume * 100) : 0
    readonly property bool muted: audioReady ? audioSink.audio.muted : false

    property bool osdVisible: false
    property bool _audioBootstrapped: false

    PwObjectTracker {
        objects: root.audioSink ? [root.audioSink] : []
    }

    Timer {
        id: osdArmTimer
        interval: 800
        running: true
        onTriggered: root._audioBootstrapped = true
    }

    onVolumeChanged: triggerOsd()
    onMutedChanged: triggerOsd()

    function triggerOsd() {
        if (!audioReady || !_audioBootstrapped) return;
        osdVisible = true;
        osdHideTimer.restart();
    }

    Timer {
        id: osdHideTimer
        interval: 1400
        onTriggered: root.osdVisible = false
    }

    function toggleMute() {
        if (audioReady) {
            audioSink.audio.muted = !audioSink.audio.muted;
        }
    }

    function setVolume(norm) {
        if (!audioReady) return;
        const clamped = Math.max(0, Math.min(1, norm));
        audioSink.audio.volume = clamped;
        if (audioSink.audio.muted && clamped > 0) {
            audioSink.audio.muted = false;
        }
    }

    function stepVolume(delta) {
        if (!audioReady) return;
        setVolume(audioSink.audio.volume + delta);
    }

    // --- Battery & Power Profiles (UPower) ---
    readonly property var batteryDevice: UPower.displayDevice
    readonly property bool hasBattery: batteryDevice !== null && batteryDevice.isPresent
    readonly property int batteryPercent: hasBattery ? Math.round(batteryDevice.percentage * 100) : 0
    readonly property bool batteryCharging: hasBattery && batteryDevice.state === UPowerDeviceState.Charging
    readonly property bool batteryFull: hasBattery && batteryDevice.state === UPowerDeviceState.FullyCharged

    readonly property int powerProfile: PowerProfiles.profile
    readonly property bool hasPerformanceProfile: PowerProfiles.hasPerformanceProfile

    function setPowerProfile(prof) {
        PowerProfiles.profile = prof;
    }

    // --- Network (nmcli) ---
    property string netType: "offline"   // "wifi" | "ethernet" | "offline"
    property int netSignal: 0
    property string netLabel: "Offline"
    property string netIp: ""
    property bool wifiEnabled: true

    Process {
        id: netProc
        command: [
            "sh", "-c",
            "radio=$(nmcli radio wifi 2>/dev/null); " +
            "line=$(nmcli -t -f DEVICE,TYPE,STATE,CONNECTION dev status 2>/dev/null | awk -F: '$3==\"connected\" && $2==\"ethernet\"{print; exit}'); " +
            "[ -z \"$line\" ] && line=$(nmcli -t -f DEVICE,TYPE,STATE,CONNECTION dev status 2>/dev/null | awk -F: '$3==\"connected\" && $2==\"wifi\"{print; exit}'); " +
            "if [ -z \"$line\" ]; then echo \"offline|0|Offline|${radio:-enabled}|\"; exit 0; fi; " +
            "iface=$(echo \"$line\" | cut -d: -f1); " +
            "type=$(echo \"$line\" | cut -d: -f2); " +
            "conn=$(echo \"$line\" | cut -d: -f4-); " +
            "ip=$(ip -4 -o addr show dev \"$iface\" 2>/dev/null | awk '{print $4}' | cut -d/ -f1 | head -n1); " +
            "if [ \"$type\" = 'wifi' ]; then " +
            "  sig=$(nmcli -t -f IN-USE,SIGNAL dev wifi 2>/dev/null | awk -F: '$1==\"*\"{print $2; exit}'); " +
            "  echo \"wifi|${sig:-0}|${conn}|${radio:-enabled}|${ip}\"; " +
            "else echo \"ethernet|100|${conn}|${radio:-enabled}|${ip}\"; fi"
        ]
        running: true
        stdout: SplitParser {
            onRead: data => {
                const parts = data.trim().split("|");
                if (parts.length >= 4) {
                    root.netType = parts[0];
                    root.netSignal = parseInt(parts[1]) || 0;
                    root.netLabel = parts[2] || "Offline";
                    root.wifiEnabled = (parts[3] === "enabled");
                    root.netIp = parts.length >= 5 ? parts[4] : "";
                }
            }
        }
    }

    Timer {
        interval: 4000
        running: true
        repeat: true
        onTriggered: netProc.running = true
    }

    function toggleWifi() {
        const next = wifiEnabled ? "off" : "on";
        wifiEnabled = !wifiEnabled;
        Quickshell.execDetached(["sh", "-c", "nmcli radio wifi " + next]);
        netRefreshDelay.restart();
    }

    Timer {
        id: netRefreshDelay
        interval: 700
        onTriggered: netProc.running = true
    }

    // --- Bluetooth (bluetoothctl) ---
    property bool btPowered: false
    property string btDevice: ""

    Process {
        id: btProc
        command: [
            "sh", "-c",
            "pwr=$(bluetoothctl show 2>/dev/null | awk '/Powered:/{print $2; exit}'); " +
            "dev=$(bluetoothctl devices Connected 2>/dev/null | head -n1 | cut -d' ' -f3-); " +
            "echo \"${pwr:-no}|${dev}\""
        ]
        running: true
        stdout: SplitParser {
            onRead: data => {
                const parts = data.trim().split("|");
                root.btPowered = (parts[0] === "yes");
                root.btDevice = parts.length > 1 ? parts[1] : "";
            }
        }
    }

    Timer {
        interval: 5000
        running: true
        repeat: true
        onTriggered: btProc.running = true
    }

    function toggleBluetooth() {
        const next = btPowered ? "off" : "on";
        btPowered = !btPowered;
        Quickshell.execDetached(["sh", "-c", "bluetoothctl power " + next]);
        btRefreshDelay.restart();
    }

    Timer {
        id: btRefreshDelay
        interval: 700
        onTriggered: btProc.running = true
    }

    // --- Notifications (swaync-client -swb) ---
    property string notifAlt: "none"
    property int notifCount: 0
    readonly property bool notifHasUnread: notifAlt.indexOf("notification") !== -1
    readonly property bool notifDnd: notifAlt.indexOf("dnd") !== -1

    Process {
        id: swayncSub
        command: ["swaync-client", "-swb"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                try {
                    const obj = JSON.parse(data);
                    if (obj.alt) root.notifAlt = obj.alt;
                    root.notifCount = parseInt(obj.text) || 0;
                } catch (e) {}
            }
        }
    }

    function toggleNotifPanel() {
        Quickshell.execDetached(["swaync-client", "-t", "-sw"]);
    }

    function toggleNotifDnd() {
        Quickshell.execDetached(["swaync-client", "-d", "-sw"]);
    }
}

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets

PanelWindow {
    id: win

    property bool open: false
    property int selectedIndex: 0
    property string query: ""

    visible: open || backdrop.opacity > 0.01
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "qs-launcher"

    readonly property var filteredApps: {
        const q = query.trim().toLowerCase();
        const all = DesktopEntries.applications.values;
        const out = [];
        for (let i = 0; i < all.length; i++) {
            const e = all[i];
            if (e.noDisplay) continue;
            if (q === "") {
                out.push(e);
            } else {
                const hay = (e.name + " " + (e.genericName || "") + " " + (e.comment || "") + " " + (e.id || "")).toLowerCase();
                if (hay.indexOf(q) !== -1) out.push(e);
            }
        }
        out.sort((a, b) => a.name.toLowerCase().localeCompare(b.name.toLowerCase()));
        return out.slice(0, 40);
    }

    onQueryChanged: {
        selectedIndex = 0;
        listView.positionViewAtBeginning();
    }

    function show() {
        query = "";
        selectedIndex = 0;
        open = true;
        searchInput.forceActiveFocus();
        focusTimer.restart();
    }

    function hide() {
        open = false;
    }

    function toggle() {
        if (open) hide(); else show();
    }

    function launchSelected() {
        if (filteredApps.length === 0) return;
        const entry = filteredApps[Math.min(selectedIndex, filteredApps.length - 1)];
        hide();
        if (entry.runInTerminal && entry.command.length > 0) {
            Quickshell.execDetached(["kitty", "-e"].concat(entry.command));
        } else {
            entry.execute();
        }
    }

    onVisibleChanged: {
        if (visible && open) searchInput.forceActiveFocus();
    }

    Timer {
        id: focusTimer
        interval: 60
        onTriggered: {
            if (win.open) searchInput.forceActiveFocus();
        }
    }

    IpcHandler {
        target: "launcher"
        function toggle(): void { win.toggle(); }
        function open(): void { win.show(); }
        function close(): void { win.hide(); }
    }

    // Dim backdrop
    Rectangle {
        id: backdrop
        anchors.fill: parent
        color: Qt.rgba(0.02, 0.02, 0.02, 0.56)
        opacity: win.open ? 1.0 : 0.0

        Behavior on opacity {
            NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: win.hide()
        }
    }

    // Centered frosted launcher card
    Rectangle {
        id: card
        width: Math.min(parent.width - 48, 560)
        height: Math.min(parent.height - 96, 460)
        anchors.centerIn: parent
        anchors.verticalCenterOffset: win.open ? -20 : 0
        opacity: win.open ? 1.0 : 0.0
        radius: 22
        color: Qt.rgba(0.04, 0.04, 0.04, 0.94)
        border.width: 1
        border.color: Qt.rgba(0.92, 0.92, 0.89, 0.16)
        clip: true

        Behavior on opacity {
            NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
        }
        Behavior on anchors.verticalCenterOffset {
            NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
        }

        MouseArea { anchors.fill: parent }

        Column {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 12

            // Search bar pill
            Rectangle {
                width: parent.width
                height: 44
                radius: 22
                color: Theme.inkSurface
                border.width: 1
                border.color: searchInput.activeFocus ? Qt.rgba(0.92, 0.92, 0.89, 0.45) : Theme.inkBorder

                Text {
                    id: searchIcon
                    anchors.left: parent.left
                    anchors.leftMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    text: "󰍉"
                    font.family: Theme.fontFamily
                    font.pixelSize: 15
                    color: Theme.paperMuted
                }

                TextInput {
                    id: searchInput
                    anchors.left: searchIcon.right
                    anchors.right: countBadge.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    verticalAlignment: TextInput.AlignVCenter
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    color: Theme.paperFg
                    text: win.query
                    focus: win.open
                    onTextChanged: win.query = text

                    Keys.priority: Keys.BeforeItem
                    Keys.onEscapePressed: event => { win.hide(); event.accepted = true; }
                    Keys.onReturnPressed: event => { win.launchSelected(); event.accepted = true; }
                    Keys.onEnterPressed: event => { win.launchSelected(); event.accepted = true; }
                    Keys.onDownPressed: event => {
                        if (win.filteredApps.length > 0) {
                            win.selectedIndex = (win.selectedIndex + 1) % win.filteredApps.length;
                            listView.positionViewAtIndex(win.selectedIndex, ListView.Contain);
                        }
                        event.accepted = true;
                    }
                    Keys.onUpPressed: event => {
                        if (win.filteredApps.length > 0) {
                            win.selectedIndex = (win.selectedIndex - 1 + win.filteredApps.length) % win.filteredApps.length;
                            listView.positionViewAtIndex(win.selectedIndex, ListView.Contain);
                        }
                        event.accepted = true;
                    }
                }

                Text {
                    anchors.left: searchIcon.right
                    anchors.leftMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    visible: searchInput.text.length === 0
                    text: "Search applications…"
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    color: Theme.paperDim
                }

                Text {
                    id: countBadge
                    anchors.right: parent.right
                    anchors.rightMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    text: win.filteredApps.length.toString()
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    color: Theme.paperDim
                }
            }

            // Results list
            ListView {
                id: listView
                width: parent.width
                height: parent.height - 56
                clip: true
                spacing: 4
                model: win.filteredApps

                delegate: Rectangle {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool isSel: index === win.selectedIndex

                    width: listView.width
                    height: 46
                    radius: 12
                    color: isSel ? Theme.paperFg : (rm.containsMouse ? Theme.inkHover : "transparent")

                    Row {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 12

                        IconImage {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 24
                            height: 24
                            source: Quickshell.iconPath(row.modelData.icon, true)
                        }

                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 42
                            spacing: 1

                            Text {
                                width: parent.width
                                elide: Text.ElideRight
                                text: row.modelData.name
                                font.family: Theme.fontFamily
                                font.pixelSize: 13
                                font.weight: row.isSel ? Font.Bold : Font.Medium
                                color: row.isSel ? Theme.inkBg : Theme.paperFg
                            }

                            Text {
                                width: parent.width
                                elide: Text.ElideRight
                                visible: (row.modelData.genericName || row.modelData.comment || "") !== ""
                                text: row.modelData.genericName || row.modelData.comment || ""
                                font.family: Theme.fontFamily
                                font.pixelSize: 10
                                color: row.isSel ? Theme.inkHover : Theme.paperDim
                            }
                        }
                    }

                    MouseArea {
                        id: rm
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: win.selectedIndex = row.index
                        onClicked: {
                            win.selectedIndex = row.index;
                            win.launchSelected();
                        }
                    }
                }
            }
        }
    }
}

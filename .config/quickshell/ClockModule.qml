import QtQuick
import Quickshell

Item {
    id: root

    required property var barWindow
    implicitWidth: clockIsland.implicitWidth
    implicitHeight: Theme.barHeight

    property int viewYear: Services.clockDate.getFullYear()
    property int viewMonth: Services.clockDate.getMonth()
    property double _lastCalCloseMs: 0

    function shiftMonth(delta) {
        let m = viewMonth + delta;
        let y = viewYear;
        if (m < 0) {
            m = 11;
            y -= 1;
        } else if (m > 11) {
            m = 0;
            y += 1;
        }
        viewMonth = m;
        viewYear = y;
    }

    Island {
        id: clockIsland
        horizontalPadding: 14
        hovered: clockMouse.containsMouse
        active: calPopup.visible

        Row {
            anchors.centerIn: parent
            spacing: 8

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Qt.formatDateTime(Services.clockDate, "hh:mm AP")
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize
                font.weight: Font.Bold
                color: calPopup.visible ? Theme.inkBg : Theme.paperFg
            }

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 3
                height: 3
                radius: 2
                color: calPopup.visible ? Theme.inkBg : Theme.paperDim
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Qt.formatDateTime(Services.clockDate, "ddd dd MMM").toUpperCase()
                font.family: Theme.fontFamily
                font.pixelSize: 11
                font.weight: Font.Medium
                font.letterSpacing: 0.4
                color: calPopup.visible ? Theme.inkBg : Theme.paperMuted
            }
        }

        MouseArea {
            id: clockMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (calPopup.visible) {
                    calPopup.visible = false;
                } else if (Date.now() - root._lastCalCloseMs > 180) {
                    root.viewYear = Services.clockDate.getFullYear();
                    root.viewMonth = Services.clockDate.getMonth();
                    calPopup.visible = true;
                }
            }
        }
    }

    PopupWindow {
        id: calPopup
        visible: false
        grabFocus: true
        color: "transparent"
        implicitWidth: 260
        implicitHeight: calColumn.implicitHeight + 24

        anchor.window: root.barWindow
        anchor.rect.x: Math.round(root.x + (root.width - implicitWidth) / 2)
        anchor.rect.y: root.barWindow.height + 6

        onVisibleChanged: {
            if (visible) {
                calKeyScope.forceActiveFocus();
            } else {
                root._lastCalCloseMs = Date.now();
            }
        }

        Rectangle {
            anchors.fill: parent
            color: Theme.inkBg
            border.width: 1
            border.color: Theme.inkBorder
            radius: Theme.cardRadius

            Item {
                id: calKeyScope
                anchors.fill: parent
                focus: calPopup.visible
                Keys.onEscapePressed: event => {
                    calPopup.visible = false;
                    event.accepted = true;
                }
            }

            Column {
                id: calColumn
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 12
                spacing: 10

                Row {
                    width: parent.width
                    height: 24

                    Rectangle {
                        width: 24
                        height: 24
                        radius: 4
                        color: prevMouse.containsMouse ? Theme.inkHover : Theme.inkSurface
                        border.width: 1
                        border.color: Theme.inkDivider

                        Text {
                            anchors.centerIn: parent
                            text: "<"
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize
                            color: Theme.paperFg
                        }

                        MouseArea {
                            id: prevMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.shiftMonth(-1)
                        }
                    }

                    Text {
                        width: parent.width - 48
                        height: 24
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        text: Qt.formatDate(new Date(root.viewYear, root.viewMonth, 1), "MMMM yyyy").toUpperCase()
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize
                        font.weight: Font.Bold
                        color: Theme.paperFg
                    }

                    Rectangle {
                        width: 24
                        height: 24
                        radius: 4
                        color: nextMouse.containsMouse ? Theme.inkHover : Theme.inkSurface
                        border.width: 1
                        border.color: Theme.inkDivider

                        Text {
                            anchors.centerIn: parent
                            text: ">"
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize
                            color: Theme.paperFg
                        }

                        MouseArea {
                            id: nextMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.shiftMonth(1)
                        }
                    }
                }

                Grid {
                    columns: 7
                    width: parent.width
                    columnSpacing: 4

                    Repeater {
                        model: ["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"]
                        delegate: Text {
                            required property string modelData
                            width: Math.floor((calColumn.width - 24) / 7)
                            height: 20
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            text: modelData
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            font.weight: Font.Bold
                            color: Theme.paperMuted
                        }
                    }
                }

                Grid {
                    columns: 7
                    width: parent.width
                    columnSpacing: 4
                    rowSpacing: 4

                    readonly property int firstWeekday: new Date(root.viewYear, root.viewMonth, 1).getDay()
                    readonly property int daysInMonth: new Date(root.viewYear, root.viewMonth + 1, 0).getDate()
                    readonly property int todayYear: Services.clockDate.getFullYear()
                    readonly property int todayMonth: Services.clockDate.getMonth()
                    readonly property int todayDay: Services.clockDate.getDate()

                    Repeater {
                        model: 42
                        delegate: Rectangle {
                            required property int index
                            readonly property int dayNum: index - parent.firstWeekday + 1
                            readonly property bool inMonth: dayNum >= 1 && dayNum <= parent.daysInMonth
                            readonly property bool isToday: inMonth &&
                                root.viewYear === parent.todayYear &&
                                root.viewMonth === parent.todayMonth &&
                                dayNum === parent.todayDay

                            width: Math.floor((calColumn.width - 24) / 7)
                            height: 24
                            radius: 4
                            color: isToday ? Theme.paperFg : "transparent"

                            Text {
                                anchors.centerIn: parent
                                visible: parent.inMonth
                                text: parent.dayNum.toString()
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                font.weight: parent.isToday ? Font.Bold : Font.Normal
                                color: parent.isToday ? Theme.inkBg : Theme.paperFg
                            }
                        }
                    }
                }
            }
        }
    }
}

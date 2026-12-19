import QtQuick

Rectangle {
    id: island

    property bool hovered: false
    property bool active: false
    property bool dimmed: false
    property int horizontalPadding: 12

    implicitWidth: contentItem ? contentItem.implicitWidth + horizontalPadding * 2 : 28
    implicitHeight: Theme.barHeight

    property Item contentItem: null
    default property alias content: container.data

    color: active ? Theme.paperFg : (hovered ? Theme.inkSurface : Theme.inkBg)
    border.width: 1
    border.color: active ? Theme.paperFg : (hovered ? Theme.paperMuted : (dimmed ? Theme.inkDivider : Theme.inkBorder))
    radius: Theme.pillRadius

    Behavior on color {
        ColorAnimation { duration: 140 }
    }
    Behavior on border.color {
        ColorAnimation { duration: 140 }
    }

    Item {
        id: container
        anchors.fill: parent
        Component.onCompleted: {
            if (children.length > 0) {
                island.contentItem = children[0];
            }
        }
    }
}

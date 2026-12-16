import qs.modules.common.widgets
import QtQuick

Item {
    id: root
    property string iconName: ""
    property string tooltipText: ""
    property bool active: false
    property color activeColor: "#0A84FF"
    signal leftClicked()
    signal rightClicked()

    implicitWidth: 36
    implicitHeight: 36

    Rectangle {
        anchors.centerIn: parent
        width: 34
        height: 34
        radius: 17
        color: root.active
            ? root.activeColor
            : (mouseArea.containsMouse ? Qt.rgba(1, 1, 1, 0.18) : Qt.rgba(1, 1, 1, 0.13))
        scale: mouseArea.containsMouse ? 1.08 : 1.0
        Behavior on color { ColorAnimation { duration: 130 } }
        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

        MaterialSymbol {
            anchors.centerIn: parent
            fill: 1
            text: root.iconName
            iconSize: 17
            color: "#FFFFFF"
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: event => {
            if (event.button === Qt.RightButton) root.rightClicked();
            else root.leftClicked();
        }
    }

    StyledToolTip {
        text: root.tooltipText
        extraVisibleCondition: mouseArea.containsMouse && root.tooltipText !== ""
    }
}

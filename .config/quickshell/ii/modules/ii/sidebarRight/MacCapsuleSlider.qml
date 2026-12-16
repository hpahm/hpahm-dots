import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    property string labelText: ""
    property string iconName: ""
    property real value: 0
    signal moved(real newValue)

    Layout.fillWidth: true
    spacing: 5

    RowLayout {
        Layout.fillWidth: true
        StyledText {
            Layout.fillWidth: true
            text: root.labelText
            font.pixelSize: 11
            font.weight: Font.DemiBold
            color: Qt.rgba(0.96, 0.96, 0.97, 0.78)
        }
        StyledText {
            text: `${Math.round(Math.max(0, Math.min(1, isNaN(root.value) ? 0 : root.value)) * 100)}%`
            font.pixelSize: 11
            font.weight: Font.Medium
            color: Qt.rgba(0.96, 0.96, 0.97, 0.55)
        }
    }

    Rectangle {
        id: trackRect
        Layout.fillWidth: true
        implicitHeight: 28
        radius: 14
        color: Qt.rgba(1, 1, 1, 0.11)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.10)
        clip: true

        readonly property real clampedValue: Math.max(0, Math.min(1, isNaN(root.value) ? 0 : root.value))

        Rectangle {
            id: fillRect
            anchors {
                left: parent.left
                top: parent.top
                bottom: parent.bottom
            }
            width: Math.max(trackRect.clampedValue > 0.01 ? 28 : 0, parent.width * trackRect.clampedValue)
            radius: 14
            color: "#F5F5F7"

            Behavior on width {
                enabled: !dragArea.pressed
                NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
            }
        }

        MaterialSymbol {
            anchors {
                left: parent.left
                leftMargin: 8
                verticalCenter: parent.verticalCenter
            }
            fill: 1
            iconSize: 16
            text: root.iconName
            color: fillRect.width > 22 ? "#1C1C1E" : "#F5F5F7"

            Behavior on color { ColorAnimation { duration: 120 } }
        }

        MouseArea {
            id: dragArea
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor

            function updateFromMouse(mouseX) {
                const ratio = Math.max(0, Math.min(1, mouseX / width));
                root.moved(ratio);
            }

            onPressed: mouse => updateFromMouse(mouse.x)
            onPositionChanged: mouse => {
                if (pressed) updateFromMouse(mouse.x);
            }
        }
    }
}

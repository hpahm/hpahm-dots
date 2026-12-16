import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

Item {
    id: root
    property string iconName: ""
    property string titleText: ""
    property bool active: false
    property color activeColor: "#0A84FF"
    signal leftClicked()
    signal rightClicked()

    Layout.fillWidth: true
    implicitHeight: 68

    Rectangle {
        anchors.fill: parent
        radius: 16
        color: mouseArea.containsMouse ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(1, 1, 1, 0.07)
        border.width: 1
        border.color: root.active
            ? Qt.rgba(root.activeColor.r, root.activeColor.g, root.activeColor.b, 0.55)
            : Qt.rgba(1, 1, 1, 0.11)
        Behavior on color { ColorAnimation { duration: 130 } }

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 5

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                width: 30
                height: 30
                radius: 15
                color: root.active ? root.activeColor : Qt.rgba(1, 1, 1, 0.13)
                Behavior on color { ColorAnimation { duration: 160 } }

                MaterialSymbol {
                    anchors.centerIn: parent
                    fill: 1
                    text: root.iconName
                    iconSize: 16
                    color: "#FFFFFF"
                }
            }

            StyledText {
                Layout.alignment: Qt.AlignHCenter
                text: root.titleText
                font.pixelSize: 11
                font.weight: Font.Medium
                color: root.active ? "#FFFFFF" : Qt.rgba(0.96, 0.96, 0.97, 0.78)
                elide: Text.ElideRight
            }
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
}

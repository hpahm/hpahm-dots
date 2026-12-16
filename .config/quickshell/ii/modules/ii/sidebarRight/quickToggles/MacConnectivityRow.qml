import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

Item {
    id: root
    property string iconName: ""
    property string titleText: ""
    property string subtitleText: ""
    property bool active: false
    property color activeColor: "#0A84FF"
    signal leftClicked()
    signal rightClicked()

    Layout.fillWidth: true
    implicitHeight: 42

    Rectangle {
        anchors.fill: parent
        radius: 12
        color: mouseArea.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : "transparent"
        Behavior on color { ColorAnimation { duration: 120 } }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 6
        anchors.rightMargin: 6
        spacing: 10

        Rectangle {
            Layout.alignment: Qt.AlignVCenter
            width: 32
            height: 32
            radius: 16
            color: root.active ? root.activeColor : Qt.rgba(1, 1, 1, 0.13)
            Behavior on color { ColorAnimation { duration: 160 } }

            MaterialSymbol {
                anchors.centerIn: parent
                fill: 1
                text: root.iconName
                iconSize: 17
                color: "#FFFFFF"
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 0

            StyledText {
                Layout.fillWidth: true
                text: root.titleText
                font.pixelSize: 13
                font.weight: Font.DemiBold
                color: "#F5F5F7"
                elide: Text.ElideRight
            }

            StyledText {
                Layout.fillWidth: true
                text: root.subtitleText
                font.pixelSize: 11
                color: Qt.rgba(0.96, 0.96, 0.97, 0.62)
                elide: Text.ElideRight
            }
        }

        MaterialSymbol {
            Layout.alignment: Qt.AlignVCenter
            text: "chevron_right"
            iconSize: 16
            color: Qt.rgba(1, 1, 1, 0.35)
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

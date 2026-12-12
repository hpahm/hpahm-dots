import qs.modules.common
import qs.modules.common.widgets
import QtQuick

Item {
    id: root
    property string text: ""
    property color color: Appearance.m3colors.m3onSurface
    property int fontPixelSize: Appearance.font.pixelSize.smaller
    property int fontWeight: Font.Medium
    property bool active: true

    readonly property bool needsScroll: active && width > 0 && titleText.implicitWidth > width
    readonly property real overflowDistance: Math.max(0, titleText.implicitWidth - width)

    clip: true
    implicitHeight: titleText.implicitHeight
    implicitWidth: titleText.implicitWidth

    onTextChanged: {
        titleText.x = 0;
        if (needsScroll) marqueeAnim.restart();
    }

    onNeedsScrollChanged: {
        if (!needsScroll) {
            marqueeAnim.stop();
            titleText.x = 0;
        } else {
            marqueeAnim.restart();
        }
    }

    StyledText {
        id: titleText
        anchors.verticalCenter: parent.verticalCenter
        x: 0
        text: root.text
        color: root.color
        font.pixelSize: root.fontPixelSize
        font.weight: root.fontWeight
        maximumLineCount: 1

        SequentialAnimation {
            id: marqueeAnim
            running: root.needsScroll
            loops: Animation.Infinite

            PauseAnimation { duration: 1500 }
            NumberAnimation {
                target: titleText
                property: "x"
                from: 0
                to: -root.overflowDistance
                duration: Math.max(800, Math.round(root.overflowDistance / 35 * 1000))
                easing.type: Easing.Linear
            }
            PauseAnimation { duration: 1500 }
            NumberAnimation {
                target: titleText
                property: "x"
                from: -root.overflowDistance
                to: 0
                duration: Math.max(800, Math.round(root.overflowDistance / 35 * 1000))
                easing.type: Easing.Linear
            }
        }
    }
}

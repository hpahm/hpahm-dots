import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import Qt5Compat.GraphicalEffects
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets

DockButton {
    id: root
    property var appToplevel
    property var appListRoot
    property int lastFocused: -1
    property real baseIconSize: 36
    property real countDotHeight: 4
    property bool appIsActive: appToplevel.toplevels.find(t => (t.activated == true)) !== undefined

    // Magnification state
    property bool isHovered: false

    readonly property bool isSeparator: appToplevel.appId === "SEPARATOR"
    property var desktopEntry: DesktopEntries.heuristicLookup(appToplevel.appId)
    enabled: !isSeparator
    implicitWidth: isSeparator ? 9 : (44 + (root.isHovered ? 10 : 0))
    implicitHeight: 58
    topPadding: 0
    bottomPadding: 0
    leftPadding: 0
    rightPadding: 0
    Behavior on implicitWidth {
        SpringAnimation { spring: 3.0; damping: 0.7 }
    }

    Connections {
        target: DesktopEntries
        function onApplicationsChanged() {
            root.desktopEntry = DesktopEntries.heuristicLookup(appToplevel.appId);
        }
    }

    // Bouncing animation for launching apps
    property real bounceY: 0
    property bool isBouncing: false

    function startBounce() {
        if (root.isBouncing) return
        root.isBouncing = true
        bounceAnim.start()
    }

    SequentialAnimation {
        id: bounceAnim
        NumberAnimation { target: root; property: "bounceY"; from: 0; to: -20; duration: 150; easing.type: Easing.OutQuad }
        NumberAnimation { target: root; property: "bounceY"; from: -20; to: 10; duration: 100; easing.type: Easing.InQuad }
        NumberAnimation { target: root; property: "bounceY"; from: 10; to: -8; duration: 80; easing.type: Easing.OutQuad }
        NumberAnimation { target: root; property: "bounceY"; from: -8; to: 3; duration: 60; easing.type: Easing.InQuad }
        NumberAnimation { target: root; property: "bounceY"; from: 3; to: -2; duration: 50; easing.type: Easing.OutQuad }
        NumberAnimation { target: root; property: "bounceY"; from: -2; to: 0; duration: 40; easing.type: Easing.InQuad }
        ScriptAction { script: root.isBouncing = false }
    }

    Loader {
        active: isSeparator
        anchors {
            fill: parent
            topMargin: 14
            bottomMargin: 14
            leftMargin: 4
            rightMargin: 4
        }
        sourceComponent: DockSeparator {}
    }

    Loader {
        anchors.fill: parent
        active: !root.isSeparator
        sourceComponent: MouseArea {
            id: mouseArea
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.NoButton
            onEntered: {
                appListRoot.lastHoveredButton = root
                appListRoot.buttonHovered = true
                root.isHovered = true
                lastFocused = appToplevel.toplevels.length - 1
            }
            onExited: {
                if (appListRoot.lastHoveredButton === root) {
                    appListRoot.buttonHovered = false
                }
                root.isHovered = false
            }
        }
    }

    onClicked: {
        if (appToplevel.toplevels.length === 0) {
            root.desktopEntry?.execute();
            root.startBounce()
            return;
        }
        lastFocused = (lastFocused + 1) % appToplevel.toplevels.length
        appToplevel.toplevels[lastFocused].activate()
    }

    middleClickAction: () => {
        root.desktopEntry?.execute();
        root.startBounce()
    }

    altAction: () => {
        TaskbarApps.togglePin(appToplevel.appId);
    }

    contentItem: Loader {
        active: !isSeparator
        sourceComponent: Item {
            id: contentRoot
            anchors.fill: parent
            y: root.bounceY

            // Tooltip pill above the icon when hovered (lazy-loaded to save RAM)
            Loader {
                active: root.isHovered
                z: 50
                anchors {
                    bottom: iconScaleWrapper.top
                    bottomMargin: 8
                    horizontalCenter: iconScaleWrapper.horizontalCenter
                }
                sourceComponent: Rectangle {
                    implicitWidth: tooltipText.implicitWidth + 16
                    implicitHeight: tooltipText.implicitHeight + 8
                    radius: 8
                    color: Qt.rgba(0.06, 0.06, 0.08, 0.88)
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, 0.12)

                    StyledText {
                        id: tooltipText
                        anchors.centerIn: parent
                        text: root.desktopEntry?.name ?? appToplevel.appId
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        color: "#FFFFFF"
                        maximumLineCount: 1
                    }
                }
            }

            // Icon container (36x36, centered with clean space below for running dot)
            Item {
                id: iconScaleWrapper
                width: root.baseIconSize
                height: root.baseIconSize
                anchors {
                    horizontalCenter: parent.horizontalCenter
                    top: parent.top
                    topMargin: 7
                }
                transformOrigin: Item.Bottom
                scale: root.isHovered ? 1.28 : 1.0
                y: root.isHovered ? -8 : 0

                Behavior on scale {
                    SpringAnimation { spring: 3.5; damping: 0.65 }
                }
                Behavior on y {
                    SpringAnimation { spring: 3.5; damping: 0.65 }
                }

                IconImage {
                    id: iconImage
                    anchors.fill: parent
                    implicitSize: root.baseIconSize
                    source: Quickshell.iconPath(AppSearch.guessIcon(appToplevel.appId), "image-missing")
                }

                // Monochrome overlay
                Loader {
                    active: Config.options.dock.monochromeIcons
                    anchors.fill: parent
                    sourceComponent: Item {
                        Desaturate {
                            id: desaturatedIcon
                            visible: false
                            anchors.fill: parent
                            source: iconImage
                            desaturation: 0.8
                        }
                        ColorOverlay {
                            anchors.fill: desaturatedIcon
                            source: desaturatedIcon
                            color: ColorUtils.transparentize(Appearance.colors.colPrimary, 0.9)
                        }
                    }
                }
            }

            // Running indicator dots (macOS style - strictly below the icon)
            RowLayout {
                id: dotsRow
                spacing: 3
                anchors {
                    top: iconScaleWrapper.bottom
                    topMargin: 5
                    horizontalCenter: parent.horizontalCenter
                }
                Repeater {
                    model: Math.min(appToplevel.toplevels.length, 5)
                    delegate: Item {
                        id: dotItem
                        width: 4
                        height: 4
                        Rectangle {
                            anchors.centerIn: parent
                            radius: 2
                            width: 4
                            height: 4
                            color: (index === root.lastFocused && root.appIsActive) ? "#FFFFFF" : Qt.rgba(1, 1, 1, 0.48)
                            Behavior on color { ColorAnimation { duration: 150 } }
                        }
                    }
                }
            }
        }
    }
}
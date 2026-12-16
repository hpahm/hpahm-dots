import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions as CF
import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell.Io
import Quickshell
import Quickshell.Widgets
import Quickshell.Wayland
import Quickshell.Hyprland

Scope { // Scope
    id: root
    property bool pinned: Config.options?.dock.pinnedOnStartup ?? false

    Variants {
        // For each monitor
        model: Quickshell.screens

        PanelWindow {
            id: dockRoot
            // Window
            required property var modelData
            screen: modelData
            visible: !GlobalStates.screenLocked && Config.options?.dock.enable

            property bool reveal: root.pinned || (Config.options?.dock.hoverToReveal && dockMouseArea.containsMouse) || dockApps.requestDockShow || (!ToplevelManager.activeToplevel?.activated)

            anchors {
                bottom: true
                left: true
                right: true
            }

            exclusiveZone: root.pinned ? (60 + Appearance.sizes.hyprlandGapsOut) : 0

            implicitWidth: dockBackground.implicitWidth
            WlrLayershell.namespace: "quickshell:dock"
            color: "transparent"

            implicitHeight: 100

            mask: Region {
                item: dockMouseArea
            }

            MouseArea {
                id: dockMouseArea
                height: parent.height
                anchors {
                    top: parent.top
                    topMargin: dockRoot.reveal ? 0 : Config.options?.dock.hoverToReveal ? (dockRoot.implicitHeight - Config.options.dock.hoverRegionHeight) : (dockRoot.implicitHeight + 1)
                    horizontalCenter: parent.horizontalCenter
                }
                implicitWidth: dockHoverRegion.implicitWidth + Appearance.sizes.elevationMargin * 2
                hoverEnabled: true

                Behavior on anchors.topMargin {
                    animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                }

                Item {
                    id: dockHoverRegion
                    anchors.fill: parent
                    implicitWidth: dockBackground.implicitWidth

                    Item { // Wrapper for the dock background
                        id: dockBackground
                        anchors {
                            top: parent.top
                            bottom: parent.bottom
                            horizontalCenter: parent.horizontalCenter
                        }

                        implicitWidth: dockRow.implicitWidth + 10 * 2
                        height: parent.height

                        // Frosted glass background with shadow
                        StyledRectangularShadow {
                            target: dockVisualBackground
                            opacity: 0.28
                            offset: Qt.vector2d(0, 4)
                            spread: 0.06
                        }

                        // Single uniform macOS frosted glass background
                        Rectangle {
                            id: dockVisualBackground
                            property real margin: Appearance.sizes.elevationMargin
                            anchors {
                                left: parent.left
                                right: parent.right
                                bottom: parent.bottom
                                bottomMargin: Appearance.sizes.hyprlandGapsOut
                            }
                            height: 58
                            color: Qt.rgba(0.07, 0.07, 0.09, 0.78)
                            border.width: 1
                            border.color: Qt.rgba(1, 1, 1, 0.16)
                            radius: 18
                        }

                        RowLayout {
                            id: dockRow
                            anchors {
                                bottom: parent.bottom
                                bottomMargin: Appearance.sizes.hyprlandGapsOut
                                horizontalCenter: parent.horizontalCenter
                            }
                            height: 58
                            spacing: 6
                            property real padding: 0

                            // Pinned + Running apps (handled cleanly by DockApps)
                            DockApps {
                                id: dockApps
                                buttonPadding: dockRow.padding
                            }

                            // Vertical divider before launcher button
                            DockSeparator {
                                orientation: "vertical"
                                Layout.topMargin: 14
                                Layout.bottomMargin: 14
                                Layout.leftMargin: 2
                                Layout.rightMargin: 2
                                implicitWidth: 1
                                implicitHeight: 30
                            }

                            // Clean 9-dot App Launcher button (no gray circle)
                            DockButton {
                                id: appsLaunchButton
                                Layout.preferredWidth: 38
                                Layout.preferredHeight: 58
                                topPadding: 0
                                bottomPadding: 0
                                leftPadding: 0
                                rightPadding: 0
                                onClicked: GlobalStates.overviewOpen = !GlobalStates.overviewOpen

                                contentItem: Item {
                                    anchors.fill: parent
                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        horizontalAlignment: Text.AlignHCenter
                                        text: "apps"
                                        iconSize: 22
                                        color: "#FFFFFF"
                                        scale: appsLaunchButton.hovered ? 1.2 : 1.0

                                        Behavior on scale {
                                            NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
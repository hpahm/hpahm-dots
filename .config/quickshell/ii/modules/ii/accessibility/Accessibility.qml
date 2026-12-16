import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland

Scope {
    id: accessibilityScope

    // Reusable card component (inline)
    Component {
        id: accessibilityCardComponent

        Item {
            width: 400
            height: 80

            property string title: ""
            property string subtitle: ""
            property string icon: ""
            property bool enabled: false
            signal toggled

            Rectangle {
                anchors.fill: parent
                radius: Appearance.rounding.card
                color: Appearance.m3colors.m3surfaceContainerHigh
                border.color: parent.enabled ? Appearance.m3colors.m3primary : "transparent"
                border.width: parent.enabled ? 2 : 0

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 16

                    MaterialSymbol {
                        text: parent.icon
                        iconSize: 28
                        color: parent.enabled ? Appearance.m3colors.m3primary : Appearance.m3colors.m3onSurfaceVariant
                    }

                    ColumnLayout {
                        Layout.fillWidth: true

                        StyledText {
                            text: parent.title
                            font.pixelSize: Appearance.font.pixelSize.normal
                            font.bold: true
                            color: Appearance.m3colors.m3onSurface
                        }

                        StyledText {
                            text: parent.subtitle
                            font.pixelSize: Appearance.font.pixelSize.small
                            color: Appearance.m3colors.m3onSurfaceVariant
                        }
                    }

                    StyledSwitch {
                        checked: parent.enabled
                        onCheckedChanged: parent.toggled()
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: parent.toggled()
                }
            }
        }
    }

    // Helper function to create card loader
    function createCard(title, subtitle, icon, enabled, onToggled) {
        var loader = Qt.createComponent("import QtQuick 2.0; Loader { sourceComponent: accessibilityCardComponent; property string title: ''; property string subtitle: ''; property string icon: ''; property bool enabled: false; onLoaded: { item.title = title; item.subtitle = subtitle; item.icon = icon; item.enabled = enabled; item.toggled.connect(onToggled) } }")
        return loader
    }

    PanelWindow {
        id: panelWindow
        visible: GlobalStates.accessibilityOpen

        WlrLayershell.namespace: "quickshell:accessibility"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: GlobalStates.accessibilityOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        color: "transparent"

        Connections {
            target: GlobalStates
            function onAccessibilityOpenChanged() {
                if (GlobalStates.accessibilityOpen) {
                    GlobalFocusGrab.addDismissable(panelWindow);
                } else {
                    GlobalFocusGrab.dismiss();
                }
            }
        }

        Column {
            anchors {
                horizontalCenter: parent.horizontalCenter
                top: parent.top
                topMargin: Appearance.sizes.screenRounding + 20
            }
            spacing: 16

            // Screen Reader
            Loader {
                sourceComponent: accessibilityCardComponent
                onLoaded: {
                    item.title = Translation.tr("Screen Reader")
                    item.subtitle = Translation.tr("Text-to-speech for UI elements")
                    item.icon = "record_voice_over"
                    item.enabled = AccessibilityService.screenReaderEnabled
                    item.toggled.connect(AccessibilityService.toggleScreenReader)
                }
            }

            // Magnifier
            Loader {
                sourceComponent: accessibilityCardComponent
                onLoaded: {
                    item.title = Translation.tr("Magnifier")
                    item.subtitle = Translation.tr("Zoom follow mouse/focus")
                    item.icon = "zoom_in"
                    item.enabled = AccessibilityService.magnifierEnabled
                    item.toggled.connect(AccessibilityService.toggleMagnifier)
                }
            }

            // High Contrast
            Loader {
                sourceComponent: accessibilityCardComponent
                onLoaded: {
                    item.title = Translation.tr("High Contrast")
                    item.subtitle = Translation.tr("Increase color contrast")
                    item.icon = "contrast"
                    item.enabled = AccessibilityService.highContrastEnabled
                    item.toggled.connect(AccessibilityService.toggleHighContrast)
                }
            }

            // Color Blindness
            Loader {
                sourceComponent: accessibilityCardComponent
                onLoaded: {
                    item.title = Translation.tr("Color Blindness Filter")
                    item.subtitle = Translation.tr("Daltonization shaders")
                    item.icon = "filter_frames"
                    item.enabled = AccessibilityService.colorBlindEnabled
                    item.toggled.connect(function() {
                        AccessibilityService.colorBlindEnabled = !AccessibilityService.colorBlindEnabled;
                        if (AccessibilityService.colorBlindEnabled) {
                            AccessibilityService.colorBlindType = "protanopia";
                        }
                    })
                }
            }

            // Voice Commands
            Loader {
                sourceComponent: accessibilityCardComponent
                onLoaded: {
                    item.title = Translation.tr("Voice Commands")
                    item.subtitle = Translation.tr("Local speech recognition")
                    item.icon = "mic"
                    item.enabled = AccessibilityService.voiceEnabled
                    item.toggled.connect(AccessibilityService.toggleVoice)
                }
            }

            // On-Screen Keyboard
            Loader {
                sourceComponent: accessibilityCardComponent
                onLoaded: {
                    item.title = Translation.tr("On-Screen Keyboard")
                    item.subtitle = Translation.tr("Virtual keyboard with swipe")
                    item.icon = "keyboard"
                    item.enabled = GlobalStates.oskOpen
                    item.toggled.connect(function() {
                        GlobalStates.oskOpen = !GlobalStates.oskOpen
                    })
                }
            }

            // Reduce Motion
            Loader {
                sourceComponent: accessibilityCardComponent
                onLoaded: {
                    item.title = Translation.tr("Reduce Motion")
                    item.subtitle = Translation.tr("Disable animations")
                    item.icon = "speed"
                    item.enabled = AccessibilityService.reduceMotion
                    item.toggled.connect(function() {
                        AccessibilityService.reduceMotion = !AccessibilityService.reduceMotion
                    })
                }
            }

            // Large Text
            Loader {
                sourceComponent: accessibilityCardComponent
                onLoaded: {
                    item.title = Translation.tr("Large Text")
                    item.subtitle = Translation.tr("Scale UI text")
                    item.icon = "format_size"
                    item.enabled = AccessibilityService.largeTextEnabled
                    item.toggled.connect(AccessibilityService.toggleLargeText)
                }
            }
        }
    }

    IpcHandler {
        target: "accessibility"

        function toggle() {
            GlobalStates.accessibilityOpen = !GlobalStates.accessibilityOpen;
        }

        function open() {
            GlobalStates.accessibilityOpen = true;
        }

        function close() {
            GlobalStates.accessibilityOpen = false;
        }
    }

    GlobalShortcut {
        name: "accessibilityToggle"
        description: "Toggle accessibility panel"

        onPressed: GlobalStates.accessibilityOpen = !GlobalStates.accessibilityOpen;
    }
}
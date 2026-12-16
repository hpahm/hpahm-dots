import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland

Scope {
    id: scope

    PanelWindow {
        id: panelWindow
        visible: GlobalStates.windowManagerOpen

        WlrLayershell.namespace: "quickshell:windowManager"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: GlobalStates.windowManagerOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        color: "transparent"

        anchors.fill: parent

        Connections {
            target: GlobalStates
            function onWindowManagerOpenChanged() {
                if (GlobalStates.windowManagerOpen) {
                    GlobalFocusGrab.addDismissable(panelWindow);
                    WindowManagerAssistant.loadRules();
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

            // Header
            Row {
                spacing: 12
                StyledText {
                    text: Translation.tr("Window Manager")
                    font.pixelSize: Appearance.font.pixelSize.title
                    font.bold: true
                    color: Appearance.m3colors.m3onSurface
                }
                StyledText {
                    text: Translation.tr("Hyprland Rules & Layouts")
                    font.pixelSize: Appearance.font.pixelSize.small
                    color: Appearance.m3colors.m3primary
                }
            }

            // Layout Presets
            ResourceSection {
                id: layoutSection
                title: Translation.tr("Layout Presets")
                icon: "grid_view"

                Column {
                    spacing: 8

                    RowLayout {
                        Repeater {
                            model: WindowManagerAssistant.layoutPresets
                            delegate: LayoutPresetButton {
                                preset: modelData
                                active: WindowManagerAssistant.currentLayout === modelData.id
                                onClicked: {
                                    WindowManagerAssistant.applyLayout(modelData.id);
                                }
                            }
                        }
                    }
                }
            }

            // Window Rules
            ResourceSection {
                id: rulesSection
                title: Translation.tr("Window Rules")
                icon: "rule"

                Column {
                    spacing: 8

                    // Add rule button
                    RowLayout {
                        MaterialTextField {
                            id: ruleActionsInput
                            Layout.fillWidth: true
                            placeholderText: Translation.tr("Actions (e.g., float, size 50% 50%, movetoworkspace 2)")
                            text: ""
                        }
                        MaterialTextField {
                            id: ruleMatchersInput
                            Layout.fillWidth: true
                            placeholderText: Translation.tr("Matchers (e.g., class:firefox, title:.*Terminal.*)")
                            text: ""
                        }
                        RippleButton {
                            contentItem: StyledText { text: Translation.tr("Add"); font.pixelSize: Appearance.font.pixelSize.small }
                            onClicked: {
                                const actions = ruleActionsInput.text.trim().split(/\s+/).filter(a => a);
                                const matchers = ruleMatchersInput.text.trim();
                                if (actions.length > 0 && matchers) {
                                    WindowManagerAssistant.addRule(actions, matchers);
                                    ruleActionsInput.text = "";
                                    ruleMatchersInput.text = "";
                                }
                            }
                        }
                    }

                    // Rules list
                    Repeater {
                        model: WindowManagerAssistant.windowRules
                        delegate: RuleRow {
                            rule: modelData
                            index: index
                            onRemove: WindowManagerAssistant.removeRule(index)
                        }
                    }

                    // Import/Export
                    RowLayout {
                        RippleButton {
                            contentItem: StyledText { text: Translation.tr("Export"); font.pixelSize: Appearance.font.pixelSize.small }
                            onClicked: {
                                const path = CF.FileUtils.expandPath("~/window-rules-backup.conf");
                                WindowManagerAssistant.exportRules(path);
                                Notifications.notify({ summary: "Rules Exported", body: path, urgency: "low" });
                            }
                        }
                        RippleButton {
                            contentItem: StyledText { text: Translation.tr("Import"); font.pixelSize: Appearance.font.pixelSize.small }
                            onClicked: {
                                // Would open file picker
                            }
                        }
                    }
                }
            }

            // Scratchpads
            ResourceSection {
                id: scratchpadSection
                title: Translation.tr("Scratchpads")
                icon: "widgets"

                Column {
                    spacing: 8

                    RowLayout {
                        MaterialTextField {
                            id: spNameInput
                            Layout.fillWidth: true
                            placeholderText: Translation.tr("Name")
                        }
                        MaterialTextField {
                            id: spClassInput
                            Layout.fillWidth: true
                            placeholderText: Translation.tr("Window Class (e.g., kitty, Alacritty)")
                        }
                        MaterialTextField {
                            id: spArgsInput
                            Layout.fillWidth: true
                            placeholderText: Translation.tr("Arguments (optional)")
                        }
                        RippleButton {
                            contentItem: StyledText { text: Translation.tr("Add"); font.pixelSize: Appearance.font.pixelSize.small }
                            onClicked: {
                                if (spNameInput.text && spClassInput.text) {
                                    WindowManagerAssistant.addScratchpad(spNameInput.text, spClassInput.text, spArgsInput.text);
                                    spNameInput.text = "";
                                    spClassInput.text = "";
                                    spArgsInput.text = "";
                                }
                            }
                        }
                    }

                    Repeater {
                        model: WindowManagerAssistant.scratchpads
                        delegate: ScratchpadRow {
                            scratchpad: modelData
                            onToggle: WindowManagerAssistant.toggleScratchpad(modelData.name)
                            onRemove: WindowManagerAssistant.removeScratchpad(modelData.name)
                        }
                    }
                }
            }

            // Current Windows (for rule creation)
            ResourceSection {
                id: windowsSection
                title: Translation.tr("Current Windows")
                icon: "window"

                Column {
                    spacing: 4
                    Repeater {
                        model: WindowManagerAssistant.getAllWindows()
                        delegate: WindowRow {
                            window: modelData
                            onCreateRule: {
                                // Open dialog with pre-filled values
                                console.log("Create rule for: " + JSON.stringify(modelData));
                            }
                        }
                    }
                }
            }

            // Swallowing
            ResourceSection {
                id: swallowSection
                title: Translation.tr("Window Swallowing")
                icon: "call_merge"

                Column {
                    spacing: 8
                    ConfigSwitch {
                        text: Translation.tr("Enable Swallowing (terminal swallows child processes)")
                        checked: Config.options.windowManager.swallowing ?? false
                        onCheckedChanged: {
                            WindowManagerAssistant.enableSwallowing(checked);
                            Config.options.windowManager.swallowing = checked;
                        }
                    }
                }
            }

            // Reload button
            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                RippleButtonWithIcon {
                    materialIcon: "refresh"
                    mainText: Translation.tr("Reload Hyprland")
                    onClicked: WindowManagerAssistant.reloadHyprland()
                }
            }
        }
    }

    IpcHandler {
        target: "windowManager"

        function toggle() {
            GlobalStates.windowManagerOpen = !GlobalStates.windowManagerOpen;
        }
    }

    GlobalShortcut {
        name: "windowManagerToggle"
        description: "Toggle window manager"

        onPressed: GlobalStates.windowManagerOpen = !GlobalStates.windowManagerOpen;
    }
}

// Components
Component {
    id: ResourceSection
    property string title: ""
    property string icon: ""

    Column {
        spacing: 12
        width: 500

        Rectangle { width: parent.width; height: 1; color: Appearance.m3colors.m3outlineVariant }

        Row {
            spacing: 8
            MaterialSymbol { text: ResourceSection.icon; color: Appearance.m3colors.m3primary }
            StyledText { text: ResourceSection.title; font.pixelSize: Appearance.font.pixelSize.large; font.bold: true; color: Appearance.m3colors.m3onSurface }
        }

        Column {
            Layout.fillWidth: true
            children: ResourceSection.children
        }
    }
}

Component {
    id: LayoutPresetButton
    property var preset: {}
    property bool active: false
    signal clicked

    RippleButton {
        checkable: true
        checked: LayoutPresetButton.active
        buttonRadius: Appearance.rounding.large
        Layout.fillWidth: true
        implicitHeight: 80
        onClicked: LayoutPresetButton.clicked()

        Column {
            anchors.centerIn: parent
            spacing: 4
            MaterialSymbol { text: LayoutPresetButton.preset.icon; fontSize: 24; color: LayoutPresetButton.active ? Appearance.m3colors.m3onPrimary : Appearance.m3colors.m3primary }
            StyledText { text: LayoutPresetButton.preset.name; font.pixelSize: Appearance.font.pixelSize.normal; font.bold: true; color: LayoutPresetButton.active ? Appearance.m3colors.m3onPrimary : Appearance.m3colors.m3onSurface }
            StyledText { text: LayoutPresetButton.preset.description; font.pixelSize: Appearance.font.pixelSize.small; color: LayoutPresetButton.active ? Appearance.m3colors.m3onPrimary : Appearance.m3colors.m3onSurfaceVariant }
        }

        background: Rectangle {
            radius: Appearance.rounding.large
            color: LayoutPresetButton.active ? Appearance.m3colors.m3primary : Appearance.m3colors.m3surfaceContainerHigh
            border.color: LayoutPresetButton.active ? "transparent" : Appearance.m3colors.m3outline
            border.width: 1
        }
    }
}

Component {
    id: RuleRow
    property var rule: {}
    property int index: 0
    signal remove

    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Rectangle {
            width: 4
            Layout.fillHeight: true
            color: Appearance.m3colors.m3primary
            radius: 2
        }

        ColumnLayout {
            Layout.fillWidth: true
            StyledText { text: RuleRow.rule.raw; font.pixelSize: Appearance.font.pixelSize.small; font.family: Appearance.font.family.monospace; color: Appearance.m3colors.m3onSurface; wrapMode: Text.Wrap }
        }

        RippleButton {
            buttonRadius: Appearance.rounding.full
            implicitWidth: 32
            implicitHeight: 32
            contentItem: MaterialSymbol { text: "delete"; iconSize: 18; color: "#FF5252" }
            onClicked: RuleRow.remove()
        }
    }
}

Component {
    id: ScratchpadRow
    property var scratchpad: {}
    signal toggle
    signal remove

    RowLayout {
        Layout.fillWidth: true
        spacing: 12

        MaterialSymbol { text: "widgets"; color: Appearance.m3colors.m3primary }
        StyledText { text: ScratchpadRow.scratchpad.name; font.pixelSize: Appearance.font.pixelSize.normal; font.bold: true; Layout.preferredWidth: 120 }
        StyledText { text: ScratchpadRow.scratchpad.class; font.pixelSize: Appearance.font.pixelSize.small; color: Appearance.m3colors.m3onSurfaceVariant; Layout.preferredWidth: 120 }

        Item { Layout.fillWidth: true }

        RippleButton {
            contentItem: StyledText { text: Translation.tr("Toggle"); font.pixelSize: Appearance.font.pixelSize.small }
            onClicked: ScratchpadRow.toggle()
        }
        RippleButton {
            buttonRadius: Appearance.rounding.full
            implicitWidth: 32
            implicitHeight: 32
            contentItem: MaterialSymbol { text: "delete"; iconSize: 18; color: "#FF5252" }
            onClicked: ScratchpadRow.remove()
        }
    }
}

Component {
    id: WindowRow
    property var window: {}
    signal createRule

    RowLayout {
        Layout.fillWidth: true
        spacing: 12

        MaterialSymbol { text: WindowRow.window.floating ? "crop_free" : "grid_on"; color: Appearance.m3colors.m3primary }
        StyledText { text: WindowRow.window.class; font.pixelSize: Appearance.font.pixelSize.small; font.bold: true; Layout.preferredWidth: 120 }
        StyledText { text: WindowRow.window.title.length > 30 ? WindowRow.window.title.substring(0, 30) + "..." : WindowRow.window.title; font.pixelSize: Appearance.font.pixelSize.small; color: Appearance.m3colors.m3onSurfaceVariant; Layout.preferredWidth: 150 }
        StyledText { text: "WS " + WindowRow.window.workspace; font.pixelSize: Appearance.font.pixelSize.small; color: Appearance.m3colors.m3onSurfaceVariant; Layout.preferredWidth: 50 }

        Item { Layout.fillWidth: true }

        RippleButton {
            contentItem: StyledText { text: Translation.tr("Rule"); font.pixelSize: Appearance.font.pixelSize.small }
            onClicked: WindowRow.createRule()
        }
    }
}
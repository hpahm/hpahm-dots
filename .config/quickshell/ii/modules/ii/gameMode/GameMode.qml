import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell

Scope {
    id: scope

    PanelWindow {
        id: panelWindow
        visible: GlobalStates.gameModeOpen

        WlrLayershell.namespace: "quickshell:gameMode"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: GlobalStates.gameModeOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        color: "transparent"

        anchors.fill: parent

        Connections {
            target: GlobalStates
            function onGameModeOpenChanged() {
                if (GlobalStates.gameModeOpen) {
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

            // Header with big toggle
            Row {
                spacing: 12
                StyledText {
                    text: Translation.tr("Game Mode")
                    font.pixelSize: Appearance.font.pixelSize.title
                    font.bold: true
                    color: Appearance.m3colors.m3onSurface
                }
                StyledText {
                    text: GameMode.enabled ? Translation.tr("ACTIVE") : Translation.tr("INACTIVE")
                    font.pixelSize: Appearance.font.pixelSize.large
                    font.bold: true
                    color: GameMode.enabled ? "#00C853" : Appearance.m3colors.m3onSurfaceVariant
                }
            }

            // Main toggle
            ResourceSection {
                id: mainSection
                title: ""
                icon: ""

                Column {
                    spacing: 12

                    // Big status card
                    Rectangle {
                        width: 480
                        height: 120
                        radius: Appearance.rounding.large
                        color: GameMode.enabled ? "#1B5E20" : Appearance.m3colors.m3surfaceContainerHigh
                        border.color: GameMode.enabled ? "#00C853" : Appearance.m3colors.m3outline
                        border.width: 2

                        Column {
                            anchors.centerIn: parent
                            spacing: 8

                            MaterialSymbol {
                                text: GameMode.enabled ? "sports_esports" : "sports_esports"
                                fontSize: 48
                                color: GameMode.enabled ? "#00C853" : Appearance.m3colors.m3onSurfaceVariant
                            }

                            StyledText {
                                text: GameMode.enabled ? Translation.tr("Game Mode Active") : Translation.tr("Game Mode Inactive")
                                font.pixelSize: Appearance.font.pixelSize.title
                                font.bold: true
                                color: GameMode.enabled ? "#00C853" : Appearance.m3colors.m3onSurface
                            }

                            StyledText {
                                text: GameMode.enabled
                                    ? Translation.tr("Optimized for ") + (GameMode.currentGame?.name || "Gaming")
                                    : Translation.tr("Click to enable manually or launch a game")
                                font.pixelSize: Appearance.font.pixelSize.normal
                                color: Appearance.m3colors.m3onSurfaceVariant
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: GameMode.toggle()
                        }
                    }

                    // Current game info
                    Item {
                        visible: GameMode.enabled && GameMode.currentGame
                        Column {
                            spacing: 8
                            StyledText {
                                text: Translation.tr("Current Game: ") + GameMode.currentGame.name
                                font.pixelSize: Appearance.font.pixelSize.normal
                                color: Appearance.m3colors.m3onSurface
                            }
                            StyledText {
                                text: Translation.tr("PID: ") + GameMode.currentGame.pid + " | " +
                                      Translation.tr("Running for: ") + formatDuration(Date.now() - GameMode.currentGame.startTime)
                                font.pixelSize: Appearance.font.pixelSize.small
                                color: Appearance.m3colors.m3onSurfaceVariant
                            }
                        }
                    }
                }
            }

            // Quick toggles
            ResourceSection {
                id: quickSection
                title: Translation.tr("Quick Toggles")
                icon: "tune"

                Column {
                    spacing: 8

                    ConfigRow {
                        ConfigSwitch {
                            text: Translation.tr("Auto-enable on game launch")
                            checked: GameMode.autoEnable
                            onCheckedChanged: GameMode.autoEnable = checked
                        }
                    }

                    ConfigRow {
                        ConfigSwitch {
                            text: Translation.tr("Performance CPU Governor")
                            checked: GameMode.cpuGovernor === "performance"
                            onCheckedChanged: GameMode.cpuGovernor = checked ? "performance" : "powersave"
                        }
                    }

                    ConfigRow {
                        ConfigSwitch {
                            text: Translation.tr("Disable Compositor Effects")
                            checked: GameMode.disableCompositorEffects
                            onCheckedChanged: GameMode.disableCompositorEffects = checked
                        }
                    }

                    ConfigRow {
                        ConfigSwitch {
                            text: Translation.tr("Mute Notifications")
                            checked: GameMode.muteNotifications
                            onCheckedChanged: GameMode.muteNotifications = checked
                        }
                    }

                    ConfigRow {
                        ConfigSwitch {
                            text: Translation.tr("Enable MangoHud")
                            checked: GameMode.enableMangoHud
                            onCheckedChanged: GameMode.enableMangoHud = checked
                        }
                    }

                    ConfigRow {
                        ConfigSwitch {
                            text: Translation.tr("Lower Audio Latency")
                            checked: GameMode.lowerAudioLatency
                            onCheckedChanged: GameMode.lowerAudioLatency = checked
                        }
                    }
                }
            }

            // Game Detection
            ResourceSection {
                id: detectionSection
                title: Translation.tr("Game Detection")
                icon: "search"

                Column {
                    spacing: 8

                    ConfigRow {
                        title: Translation.tr("Process Names")
                        StyledText { text: GameMode.gameProcesses.join(", "); font.pixelSize: Appearance.font.pixelSize.small; color: Appearance.m3colors.m3onSurfaceVariant; wrapMode: Text.Wrap }
                    }

                    ConfigRow {
                        title: Translation.tr("Window Classes")
                        StyledText { text: GameMode.gameWindowClasses.join(", "); font.pixelSize: Appearance.font.pixelSize.small; color: Appearance.m3colors.m3onSurfaceVariant; wrapMode: Text.Wrap }
                    }

                    RowLayout {
                        MaterialTextField {
                            id: newProcessInput
                            Layout.fillWidth: true
                            placeholderText: Translation.tr("Add process name (e.g., 'minecraft')")
                        }
                        RippleButton {
                            contentItem: StyledText { text: Translation.tr("Add"); font.pixelSize: Appearance.font.pixelSize.small }
                            onClicked: {
                                if (newProcessInput.text) {
                                    GameMode.addGameProcess(newProcessInput.text);
                                    newProcessInput.text = "";
                                }
                            }
                        }
                    }

                    RowLayout {
                        MaterialTextField {
                            id: newClassInput
                            Layout.fillWidth: true
                            placeholderText: Translation.tr("Add window class (e.g., 'Minecraft')")
                        }
                        RippleButton {
                            contentItem: StyledText { text: Translation.tr("Add"); font.pixelSize: Appearance.font.pixelSize.small }
                            onClicked: {
                                if (newClassInput.text) {
                                    GameMode.addGameWindowClass(newClassInput.text);
                                    newClassInput.text = "";
                                }
                            }
                        }
                    }
                }
            }

            // Performance Settings
            ResourceSection {
                id: perfSection
                title: Translation.tr("Performance Profile")
                icon: "speed"

                Column {
                    spacing: 8

                    ConfigRow {
                        ConfigSelectionArray {
                            currentValue: GameMode.cpuGovernor
                            onSelected: val => GameMode.cpuGovernor = val
                            options: [
                                { displayName: Translation.tr("Performance"), value: "performance" },
                                { displayName: Translation.tr("Powersave"), value: "powersave" },
                                { displayName: Translation.tr("On Demand"), value: "ondemand" },
                                { displayName: Translation.tr("Conservative"), value: "conservative" },
                                { displayName: Translation.tr("Schedutil"), value: "schedutil" }
                            ]
                        }
                    }

                    ConfigRow {
                        ConfigSelectionArray {
                            currentValue: GameMode.gpuPowerProfile
                            onSelected: val => GameMode.gpuPowerProfile = val
                            options: [
                                { displayName: Translation.tr("High"), value: "high" },
                                { displayName: Translation.tr("Balanced"), value: "balanced" },
                                { displayName: Translation.tr("Low"), value: "low" }
                            ]
                        }
                    }
                }
            }

            // Discord RPC
            ResourceSection {
                id: discordSection
                title: Translation.tr("Discord Rich Presence")
                icon: "chat"

                Column {
                    spacing: 8

                    ConfigSwitch {
                        text: Translation.tr("Enable Discord RPC Integration")
                        checked: GameMode.enableDiscordRpc
                        onCheckedChanged: GameMode.enableDiscordRpc = checked
                    }

                    StyledText {
                        text: Translation.tr("Shows current game in Discord status")
                        font.pixelSize: Appearance.font.pixelSize.small
                        color: Appearance.m3colors.m3onSurfaceVariant
                    }
                }
            }

            // Manual controls
            ResourceSection {
                id: manualSection
                title: Translation.tr("Manual Control")
                icon: "control_point"

                Column {
                    spacing: 8

                    RowLayout {
                        RippleButton {
                            enabled: !GameMode.enabled
                            contentItem: StyledText { text: Translation.tr("Enable Now"); font.pixelSize: Appearance.font.pixelSize.normal }
                            onClicked: GameMode.enableGameMode("Manual", 0)
                            Layout.fillWidth: true
                        }
                        RippleButton {
                            enabled: GameMode.enabled
                            contentItem: StyledText { text: Translation.tr("Disable Now"); font.pixelSize: Appearance.font.pixelSize.normal; color: "#FF5252" }
                            onClicked: GameMode.disableGameMode()
                            Layout.fillWidth: true
                        }
                    }

                    StyledText {
                        text: Translation.tr("Auto-detection runs every 5 seconds")
                        font.pixelSize: Appearance.font.pixelSize.small
                        color: Appearance.m3colors.m3onSurfaceVariant
                    }
                }
            }
        }
    }

    IpcHandler {
        target: "gameMode"

        function toggle() {
            GlobalStates.gameModeOpen = !GlobalStates.gameModeOpen;
        }
    }

    GlobalShortcut {
        name: "gameModeToggle"
        description: "Toggle game mode"

        onPressed: GlobalStates.gameModeOpen = !GlobalStates.gameModeOpen;
    }

    function formatDuration(ms) {
        const s = Math.floor(ms / 1000);
        const m = Math.floor(s / 60);
        const h = Math.floor(m / 60);
        if (h > 0) return h + "h " + (m % 60) + "m";
        return m + "m " + (s % 60) + "s";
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

        Item {
            visible: ResourceSection.title !== ""
            Column {
                spacing: 8
                Rectangle { width: parent.width; height: 1; color: Appearance.m3colors.m3outlineVariant }
                Row {
                    spacing: 8
                    MaterialSymbol { text: ResourceSection.icon; color: Appearance.m3colors.m3primary }
                    StyledText { text: ResourceSection.title; font.pixelSize: Appearance.font.pixelSize.large; font.bold: true; color: Appearance.m3colors.m3onSurface }
                }
            }
        }

        Column {
            Layout.fillWidth: true
            children: ResourceSection.children
        }
    }
}

Component {
    id: ConfigRow
    RowLayout {
        Layout.fillWidth: true
        spacing: 12
        children: ConfigRow.children
    }
}

Component {
    id: ConfigSwitch
    property string text: ""
    property bool checked: false
    signal checkedChanged

    RowLayout {
        Layout.fillWidth: true
        StyledText { text: ConfigSwitch.text; font.pixelSize: Appearance.font.pixelSize.normal; color: Appearance.m3colors.m3onSurface }
        Item { Layout.fillWidth: true }
        StyledSwitch { checked: ConfigSwitch.checked; onCheckedChanged: ConfigSwitch.checkedChanged(checked) }
    }
}

Component {
    id: ConfigSelectionArray
    property var currentValue: ""
    property list<var> options: []
    signal selected

    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Repeater {
            model: ConfigSelectionArray.options
            delegate: RippleButton {
                checkable: true
                checked: ConfigSelectionArray.currentValue === modelData.value
                buttonRadius: Appearance.rounding.large
                implicitHeight: 36
                onClicked: ConfigSelectionArray.selected(modelData.value)
                contentItem: StyledText { text: modelData.displayName; font.pixelSize: Appearance.font.pixelSize.small }
            }
        }
    }
}

Component {
    id: ConfigSpinBox
    property string text: ""
    property int value: 0
    property int from: 0
    property int to: 100
    property int stepSize: 1
    signal valueChanged

    RowLayout {
        Layout.fillWidth: true
        StyledText { text: ConfigSpinBox.text; font.pixelSize: Appearance.font.pixelSize.normal; color: Appearance.m3colors.m3onSurface }
        Item { Layout.fillWidth: true }
        RowLayout {
            spacing: 4
            RippleButton {
                buttonRadius: Appearance.rounding.full
                implicitWidth: 32
                implicitHeight: 32
                contentItem: MaterialSymbol { text: "remove"; iconSize: 18 }
                onClicked: ConfigSpinBox.valueChanged(Math.max(ConfigSpinBox.from, ConfigSpinBox.value - ConfigSpinBox.stepSize))
            }
            StyledText { text: ConfigSpinBox.value; font.pixelSize: Appearance.font.pixelSize.normal; Layout.preferredWidth: 50; horizontalAlignment: Text.AlignHCenter }
            RippleButton {
                buttonRadius: Appearance.rounding.full
                implicitWidth: 32
                implicitHeight: 32
                contentItem: MaterialSymbol { text: "add"; iconSize: 18 }
                onClicked: ConfigSpinBox.valueChanged(Math.min(ConfigSpinBox.to, ConfigSpinBox.value + ConfigSpinBox.stepSize))
            }
        }
    }
}

Component {
    id: MaterialTextField
    property string placeholderText: ""
    property string text: ""
    signal textChanged

    TextField {
        placeholderText: MaterialTextField.placeholderText
        text: MaterialTextField.text
        onTextChanged: MaterialTextField.textChanged(text)
        Layout.fillWidth: true
        background: Rectangle {
            radius: Appearance.rounding.small
            color: Appearance.m3colors.m3surfaceContainerHighest
            border.color: focus ? Appearance.m3colors.m3primary : Appearance.m3colors.m3outline
            border.width: focus ? 2 : 1
        }
    }
}
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Mpris

Scope {
    id: scope

    PanelWindow {
        id: panelWindow
        visible: GlobalStates.liveActivitiesOpen

        WlrLayershell.namespace: "quickshell:liveActivities"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: GlobalStates.liveActivitiesOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        color: "transparent"

        anchors.fill: parent

        Connections {
            target: GlobalStates
            function onLiveActivitiesOpenChanged() {
                if (GlobalStates.liveActivitiesOpen) {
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

            // Header
            Row {
                spacing: 12
                StyledText {
                    text: Translation.tr("Live Activities")
                    font.pixelSize: Appearance.font.pixelSize.title
                    font.bold: true
                    color: Appearance.m3colors.m3onSurface
                }
                StyledText {
                    text: Translation.tr("Dynamic Island Activities")
                    font.pixelSize: Appearance.font.pixelSize.small
                    color: Appearance.m3colors.m3primary
                }
            }

            // Activity List
            ResourceSection {
                id: activitiesSection
                title: Translation.tr("Active Activities (" + LiveActivities.activities.length + ")")
                icon: "dynamic_feed"

                Column {
                    spacing: 8

                    Item {
                        visible: LiveActivities.activities.length === 0
                        Column {
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: 16
                            MaterialSymbol { text: "dynamic_feed"; fontSize: 64; color: Appearance.m3colors.m3onSurfaceVariant }
                            StyledText { text: Translation.tr("No active activities"); font.pixelSize: Appearance.font.pixelSize.large; color: Appearance.m3colors.m3onSurfaceVariant }
                            StyledText { text: Translation.tr("Play media, start a timer, or download a file"); font.pixelSize: Appearance.font.pixelSize.normal; color: Appearance.m3colors.m3onSurfaceVariant }
                        }
                    }

                    Repeater {
                        model: LiveActivities.activities
                        delegate: ActivityCard {
                            activity: modelData
                            onAction: (actionId) => {
                                const activity = modelData;
                                if (activity.actions) {
                                    const action = activity.actions.find(a => a.id === actionId);
                                    if (action && action.action) action.action();
                                }
                            }
                            onToggleExpand: {
                                activity.expanded = !activity.expanded;
                            }
                        }
                    }
                }
            }

            // Settings
            ResourceSection {
                id: settingsSection
                title: Translation.tr("Activity Sources")
                icon: "source"

                Column {
                    spacing: 8

                    ConfigSwitch {
                        text: Translation.tr("Media Players (MPRIS)")
                        checked: LiveActivities.enableMedia
                        onCheckedChanged: LiveActivities.enableMedia = checked
                    }

                    ConfigSwitch {
                        text: Translation.tr("Timers")
                        checked: LiveActivities.enableTimers
                        onCheckedChanged: LiveActivities.enableTimers = checked
                    }

                    ConfigSwitch {
                        text: Translation.tr("Downloads")
                        checked: LiveActivities.enableDownloads
                        onCheckedChanged: LiveActivities.enableDownloads = checked
                    }

                    ConfigSwitch {
                        text: Translation.tr("Screen Recording")
                        checked: LiveActivities.enableRecording
                        onCheckedChanged: LiveActivities.enableRecording = checked
                    }

                    ConfigSwitch {
                        text: Translation.tr("Custom Activities (from apps)")
                        checked: LiveActivities.enableCustom
                        onCheckedChanged: LiveActivities.enableCustom = checked
                    }
                }
            }

            // Test buttons
            ResourceSection {
                id: testSection
                title: Translation.tr("Test Activities")
                icon: "science"

                Column {
                    spacing: 8

                    RowLayout {
                        RippleButton {
                            contentItem: StyledText { text: Translation.tr("Add Test Timer"); font.pixelSize: Appearance.font.pixelSize.small }
                            onClicked: {
                                TimerService.addTimer({
                                    id: "test-" + Date.now(),
                                    label: "Test Timer",
                                    total: 60,
                                    remaining: 60,
                                    running: true
                                });
                            }
                        }
                        RippleButton {
                            contentItem: StyledText { text: Translation.tr("Add Test Media"); font.pixelSize: Appearance.font.pixelSize.small }
                            onClicked: {
                                // Simulate media activity
                                LiveActivities.registerActivity({
                                    id: "test-media-" + Date.now(),
                                    type: "media",
                                    title: "Test Song",
                                    subtitle: "Test Artist",
                                    progress: 0.5,
                                    icon: "music_note",
                                    expanded: false,
                                    actions: [
                                        { id: "prev", icon: "skip_previous", action: () => {} },
                                        { id: "play", icon: "pause", action: () => {} },
                                        { id: "next", icon: "skip_next", action: () => {} }
                                    ]
                                });
                            }
                        }
                        RippleButton {
                            contentItem: StyledText { text: Translation.tr("Clear All"); font.pixelSize: Appearance.font.pixelSize.small }
                            onClicked: {
                                LiveActivities.customActivities = [];
                            }
                        }
                    }
                }
            }
        }
    }

    IpcHandler {
        target: "liveActivities"

        function toggle() {
            GlobalStates.liveActivitiesOpen = !GlobalStates.liveActivitiesOpen;
        }
    }

    GlobalShortcut {
        name: "liveActivitiesToggle"
        description: "Toggle live activities panel"

        onPressed: GlobalStates.liveActivitiesOpen = !GlobalStates.liveActivitiesOpen;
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
    id: ActivityCard
    property var activity: {}
    signal action(string actionId)
    signal toggleExpand

    Column {
        spacing: 0

        // Main card
        Rectangle {
            width: 480
            height: ActivityCard.activity.expanded ? 200 : 80
            radius: Appearance.rounding.large
            color: Appearance.m3colors.m3surfaceContainerHigh
            border.color: ActivityCard.activity.expanded ? Appearance.m3colors.m3primary : "transparent"
            border.width: 2

            Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

            MouseArea {
                anchors.fill: parent
                onClicked: ActivityCard.toggleExpand()
            }

            Row {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 12

                // Icon
                MaterialSymbol {
                    text: ActivityCard.activity.icon
                    fontSize: 32
                    color: getTypeColor(ActivityCard.activity.type)
                }

                // Content
                Column {
                    Layout.fillWidth: true
                    spacing: 4

                    Row {
                        spacing: 8
                        StyledText {
                            text: ActivityCard.activity.title
                            font.pixelSize: Appearance.font.pixelSize.normal
                            font.bold: true
                            color: Appearance.m3colors.m3onSurface
                        }
                        StyledText {
                            text: "[" + ActivityCard.activity.type + "]"
                            font.pixelSize: Appearance.font.pixelSize.small
                            color: Appearance.m3colors.m3primary
                        }
                    }

                    StyledText {
                        text: ActivityCard.activity.subtitle
                        font.pixelSize: Appearance.font.pixelSize.small
                        color: Appearance.m3colors.m3onSurfaceVariant
                    }

                    // Progress bar
                    ProgressBar {
                        value: ActivityCard.activity.progress
                        from: 0
                        to: 1
                        implicitHeight: 4
                        visible: ActivityCard.activity.progress > 0
                        background: Rectangle { radius: 2; color: Appearance.m3colors.m3surfaceContainerHighest }
                        contentItem: Rectangle { radius: 2; color: getTypeColor(ActivityCard.activity.type) }
                    }
                }

                // Expand indicator
                MaterialSymbol {
                    text: ActivityCard.activity.expanded ? "expand_less" : "expand_more"
                    color: Appearance.m3colors.m3onSurfaceVariant
                    rotation: ActivityCard.activity.expanded ? 180 : 0
                    Behavior on rotation { NumberAnimation { duration: 200 } }
                }
            }
        }

        // Expanded actions
        Item {
            visible: ActivityCard.activity.expanded
            height: 100

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 12

                Repeater {
                    model: ActivityCard.activity.actions || []
                    delegate: ActionButton {
                        action: modelData
                        onClicked: ActivityCard.action(modelData.id)
                    }
                }
            }
        }
    }

    function getTypeColor(type) {
        switch (type) {
            case "media": return "#7C4DFF";
            case "timer": return "#00C853";
            case "download": return "#2979FF";
            case "recording": return "#FF5252";
            case "custom": return "#FFAB00";
            default: return Appearance.m3colors.m3primary;
        }
    }
}

Component {
    id: ActionButton
    property var action: {}
    signal clicked

    RippleButton {
        buttonRadius: Appearance.rounding.full
        implicitWidth: 48
        implicitHeight: 48
        onClicked: ActionButton.clicked()

        MaterialSymbol {
            text: ActionButton.action.icon
            fontSize: 24
            color: Appearance.m3colors.m3onSurface
        }

        StyledToolTip {
            text: ActionButton.action.id
        }
    }
}
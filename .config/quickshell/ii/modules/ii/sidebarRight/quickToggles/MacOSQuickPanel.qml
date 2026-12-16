import qs
import qs.services
import qs.modules.common
import qs.modules.common.models.quickToggles
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth

AbstractQuickPanel {
    id: root
    property bool editMode: false
    Layout.fillWidth: true

    color: "transparent"
    radius: 0
    implicitHeight: mainColumn.implicitHeight

    readonly property color cardBg: Qt.rgba(1, 1, 1, 0.07)
    readonly property color cardBorder: Qt.rgba(1, 1, 1, 0.11)

    ColumnLayout {
        id: mainColumn
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: 10

        // Top Bento Grid: Connectivity Card (Left) + 2x2 Quick Tiles (Right)
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            // Left Bento Card: Wi-Fi, Bluetooth, Night Light
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                implicitHeight: connectivityCol.implicitHeight + 16
                radius: 18
                color: root.cardBg
                border.width: 1
                border.color: root.cardBorder

                ColumnLayout {
                    id: connectivityCol
                    anchors {
                        fill: parent
                        margins: 8
                    }
                    spacing: 4

                    MacConnectivityRow {
                        iconName: Network.materialSymbol
                        titleText: Translation.tr("Wi-Fi")
                        subtitleText: Network.wifiName || (Network.wifiEnabled ? Translation.tr("On") : Translation.tr("Off"))
                        active: Network.wifiEnabled
                        activeColor: "#0A84FF"
                        onLeftClicked: Network.toggleWifi()
                        onRightClicked: root.openWifiDialog()
                    }

                    MacConnectivityRow {
                        iconName: BluetoothStatus.connected ? "bluetooth_connected" : (BluetoothStatus.enabled ? "bluetooth" : "bluetooth_disabled")
                        titleText: Translation.tr("Bluetooth")
                        subtitleText: BluetoothStatus.connected
                            ? (BluetoothStatus.firstActiveDevice?.name ?? Translation.tr("Connected"))
                            : (BluetoothStatus.enabled ? Translation.tr("On") : Translation.tr("Off"))
                        active: BluetoothStatus.enabled
                        activeColor: "#0A84FF"
                        onLeftClicked: {
                            if (Bluetooth.defaultAdapter)
                                Bluetooth.defaultAdapter.enabled = !Bluetooth.defaultAdapter.enabled;
                        }
                        onRightClicked: root.openBluetoothDialog()
                    }

                    MacConnectivityRow {
                        iconName: "nightlight"
                        titleText: Translation.tr("Night Light")
                        subtitleText: Hyprsunset.temperatureActive ? Translation.tr("Active") : Translation.tr("Off")
                        active: Hyprsunset.temperatureActive
                        activeColor: "#FF9F0A"
                        onLeftClicked: Hyprsunset.toggleTemperature()
                        onRightClicked: root.openNightLightDialog()
                    }
                }
            }

            // Right Bento Grid: 2x2 Quick Tiles
            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    MacSquareTile {
                        iconName: Notifications.silent ? "notifications_off" : "bedtime"
                        titleText: Translation.tr("Silent")
                        active: Notifications.silent
                        activeColor: "#5E5CE6"
                        onLeftClicked: Notifications.silent = !Notifications.silent
                    }

                    MacSquareTile {
                        iconName: "coffee"
                        titleText: Translation.tr("Awake")
                        active: Idle.inhibit
                        activeColor: "#FF9F0A"
                        onLeftClicked: Idle.toggleInhibit()
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    MacSquareTile {
                        iconName: Appearance.m3colors.darkmode ? "dark_mode" : "light_mode"
                        titleText: Appearance.m3colors.darkmode ? Translation.tr("Dark") : Translation.tr("Light")
                        active: Appearance.m3colors.darkmode
                        activeColor: "#30D158"
                        onLeftClicked: MaterialThemeLoader.toggleLightDark()
                    }

                    MacSquareTile {
                        readonly property bool muted: Audio.sink?.audio?.muted ?? false
                        iconName: muted ? "volume_off" : "volume_up"
                        titleText: Translation.tr("Sound")
                        active: !muted
                        activeColor: "#0A84FF"
                        onLeftClicked: Audio.toggleMute()
                        onRightClicked: root.openAudioOutputDialog()
                    }
                }
            }
        }

        // Bottom Utility Pill Strip (all original quick utilities)
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: utilityFlow.implicitHeight + 14
            radius: 16
            color: root.cardBg
            border.width: 1
            border.color: root.cardBorder

            MicToggle { id: micToggleModel }
            ScreenSnipToggle { id: screenSnipModel }
            ColorPickerToggle { id: colorPickerModel }
            OnScreenKeyboardToggle { id: oskModel }
            MusicRecognitionToggle { id: musicRecModel }
            PowerProfilesToggle { id: powerProfileModel }
            GameModeToggle { id: gameModeModel }
            EasyEffectsToggle { id: easyEffectsModel }
            CloudflareWarpToggle { id: warpModel }

            Flow {
                id: utilityFlow
                anchors {
                    left: parent.left
                    right: parent.right
                    verticalCenter: parent.verticalCenter
                    leftMargin: 10
                    rightMargin: 10
                }
                spacing: 6

                MacUtilityCircle {
                    visible: micToggleModel.available
                    iconName: micToggleModel.icon
                    tooltipText: micToggleModel.tooltipText || micToggleModel.name
                    active: micToggleModel.toggled
                    activeColor: "#FF9F0A"
                    onLeftClicked: micToggleModel.mainAction()
                    onRightClicked: root.openAudioInputDialog()
                }

                MacUtilityCircle {
                    visible: screenSnipModel.available
                    iconName: screenSnipModel.icon
                    tooltipText: screenSnipModel.tooltipText || screenSnipModel.name
                    active: screenSnipModel.toggled
                    onLeftClicked: {
                        GlobalStates.sidebarRightOpen = false;
                        screenSnipModel.mainAction();
                    }
                }

                MacUtilityCircle {
                    visible: colorPickerModel.available
                    iconName: colorPickerModel.icon
                    tooltipText: colorPickerModel.tooltipText || colorPickerModel.name
                    active: colorPickerModel.toggled
                    onLeftClicked: {
                        GlobalStates.sidebarRightOpen = false;
                        colorPickerModel.mainAction();
                    }
                }

                MacUtilityCircle {
                    visible: oskModel.available
                    iconName: oskModel.icon
                    tooltipText: oskModel.tooltipText || oskModel.name
                    active: oskModel.toggled
                    onLeftClicked: oskModel.mainAction()
                }

                MacUtilityCircle {
                    visible: musicRecModel.available
                    iconName: musicRecModel.icon
                    tooltipText: musicRecModel.tooltipText || musicRecModel.name
                    active: musicRecModel.toggled
                    activeColor: "#FF375F"
                    onLeftClicked: musicRecModel.mainAction()
                }

                MacUtilityCircle {
                    visible: powerProfileModel.available
                    iconName: powerProfileModel.icon
                    tooltipText: `${powerProfileModel.name}: ${powerProfileModel.statusText}`
                    active: powerProfileModel.toggled
                    activeColor: "#FF9F0A"
                    onLeftClicked: powerProfileModel.mainAction()
                }

                MacUtilityCircle {
                    visible: gameModeModel.available
                    iconName: gameModeModel.icon
                    tooltipText: gameModeModel.tooltipText || gameModeModel.name
                    active: gameModeModel.toggled
                    activeColor: "#30D158"
                    onLeftClicked: gameModeModel.mainAction()
                }

                MacUtilityCircle {
                    visible: easyEffectsModel.available
                    iconName: easyEffectsModel.icon
                    tooltipText: easyEffectsModel.tooltipText || easyEffectsModel.name
                    active: easyEffectsModel.toggled
                    activeColor: "#5E5CE6"
                    onLeftClicked: easyEffectsModel.mainAction()
                }

                MacUtilityCircle {
                    visible: warpModel.available
                    iconName: warpModel.icon
                    tooltipText: warpModel.tooltipText || warpModel.name
                    active: warpModel.toggled
                    activeColor: "#FF9F0A"
                    onLeftClicked: warpModel.mainAction()
                }
            }
        }
    }
}

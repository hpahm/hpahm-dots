import qs.modules.ii.bar.weather
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.UPower
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

Item { // Bar content region
    id: root

    property var screen: root.QsWindow.window?.screen
    property var brightnessMonitor: Brightness.getMonitorForScreen(screen)
    property real useShortenedForm: (Appearance.sizes.barHellaShortenScreenWidthThreshold >= screen?.width) ? 2 : (Appearance.sizes.barShortenScreenWidthThreshold >= screen?.width) ? 1 : 0
    readonly property int centerSideModuleWidth: (useShortenedForm == 2) ? Appearance.sizes.barCenterSideModuleWidthHellaShortened : (useShortenedForm == 1) ? Appearance.sizes.barCenterSideModuleWidthShortened : Appearance.sizes.barCenterSideModuleWidth
    readonly property alias dynamicIslandItem: dynamicIsland
    property bool transparentBar: false
    signal toggleTransparentRequested()

    readonly property bool isLightBackground: !Appearance.m3colors.darkmode || Appearance.colors.colLayer0Base.hslLightness > 0.5
    readonly property color transparentFgColor: isLightBackground ? "#111111" : "#F5F5F7"
    readonly property color transparentSubFgColor: isLightBackground ? Qt.rgba(0.07, 0.07, 0.07, 0.72) : Qt.rgba(0.96, 0.96, 0.97, 0.75)
    readonly property color transparentPillBg: isLightBackground ? Qt.rgba(1, 1, 1, 0.55) : Qt.rgba(0, 0, 0, 0.45)
    readonly property color transparentPillBorder: isLightBackground ? Qt.rgba(0, 0, 0, 0.12) : Qt.rgba(1, 1, 1, 0.12)

    component VerticalBarSeparator: Rectangle {
        Layout.topMargin: Appearance.sizes.baseBarHeight / 3
        Layout.bottomMargin: Appearance.sizes.baseBarHeight / 3
        Layout.fillHeight: true
        implicitWidth: 1
        color: Appearance.colors.colOutlineVariant
    }

    // Background shadow
    Loader {
        active: Config.options.bar.showBackground && !root.transparentBar && Config.options.bar.cornerStyle === 1 && Config.options.bar.floatStyleShadow
        anchors.fill: barBackground
        sourceComponent: StyledRectangularShadow {
            anchors.fill: undefined // The loader's anchors act on this, and this should not have any anchor
            target: barBackground
        }
    }
    // Background
    Rectangle {
        id: barBackground
        anchors {
            fill: parent
            margins: Config.options.bar.cornerStyle === 1 ? (Appearance.sizes.hyprlandGapsOut) : 0 // idk why but +1 is needed
        }
        color: (Config.options.bar.showBackground && !root.transparentBar) ? Appearance.colors.colLayer0 : "transparent"
        radius: Config.options.bar.cornerStyle === 1 ? Appearance.rounding.windowRounding : 0
        border.width: (Config.options.bar.cornerStyle === 1 && !root.transparentBar) ? 1 : 0
        border.color: Appearance.colors.colLayer0Border

        Behavior on color {
            ColorAnimation { duration: 200 }
        }
    }

    FocusedScrollMouseArea { // Left side | scroll to change brightness
        id: barLeftSideMouseArea

        anchors {
            top: parent.top
            bottom: parent.bottom
            left: parent.left
            right: dynamicIsland.left
        }
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        implicitWidth: leftSectionRowLayout.implicitWidth
        implicitHeight: Appearance.sizes.baseBarHeight

        onScrollDown: Brightness.decreaseBrightness()
        onScrollUp: Brightness.increaseBrightness()
        onMovedAway: GlobalStates.osdBrightnessOpen = false
        onPressed: event => {
            if (event.button === Qt.MiddleButton) {
                root.toggleTransparentRequested();
            } else if (event.button === Qt.LeftButton) {
                GlobalStates.sidebarLeftOpen = !GlobalStates.sidebarLeftOpen;
            }
        }

        // Visual content
        ScrollHint {
            reveal: barLeftSideMouseArea.hovered
            icon: Hyprsunset.gamma === 100 ? "light_mode" : "wb_twilight"
            tooltipText: Translation.tr("Scroll to change brightness")
            side: "left"
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
        }

        // Fit-content pill for LeftSidebarButton + ActiveWindow
        Rectangle {
            id: leftPillBg
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.leftMargin: Math.max(6, Appearance.rounding.screenRounding - 6)
            width: Math.min(240, leftSectionRowLayout.implicitWidth + 24)
            height: 28
            radius: Appearance.rounding.full
            color: root.transparentBar
                ? root.transparentPillBg
                : (barLeftSideMouseArea.hovered ? Appearance.colors.colLayer1Hover : Appearance.colors.colLayer1)
            border.width: root.transparentBar ? 1 : 0
            border.color: root.transparentPillBorder

            Behavior on width {
                NumberAnimation {
                    duration: 180
                    easing.type: Easing.OutCubic
                }
            }

            Behavior on color {
                ColorAnimation { duration: 150 }
            }

            RowLayout {
                id: leftSectionRowLayout
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 12
                spacing: 8

                LeftSidebarButton { // Left sidebar button
                    id: leftSidebarButton
                    Layout.alignment: Qt.AlignVCenter
                    colBackground: "transparent"
                }

                ActiveWindow {
                    id: activeWindowItem
                    Layout.alignment: Qt.AlignVCenter
                    Layout.fillWidth: true
                    visible: root.useShortenedForm === 0
                    colAppId: root.transparentBar ? root.transparentSubFgColor : Appearance.colors.colSubtext
                    colTitle: root.transparentBar ? root.transparentFgColor : Appearance.colors.colOnLayer0
                }
            }
        }
    }

    // Dynamic Island: direct child of root (full bar width), strictly centered on screen
    DynamicIsland {
        id: dynamicIsland
        z: 100
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: Config.options.bar.bottom ? undefined : parent.top
        anchors.bottom: Config.options.bar.bottom ? parent.bottom : undefined
        anchors.topMargin: Config.options.bar.bottom ? 0 : Math.max(4, (Appearance.sizes.barHeight - 28) / 2)
        anchors.bottomMargin: Config.options.bar.bottom ? Math.max(4, (Appearance.sizes.barHeight - 28) / 2) : 0
    }

    FocusedScrollMouseArea { // Right side | scroll to change volume
        id: barRightSideMouseArea

        anchors {
            top: parent.top
            bottom: parent.bottom
            left: dynamicIsland.right
            right: parent.right
        }
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        implicitWidth: rightSectionRowLayout.implicitWidth
        implicitHeight: Appearance.sizes.baseBarHeight

        onScrollDown: Audio.decrementVolume();
        onScrollUp: Audio.incrementVolume();
        onMovedAway: GlobalStates.osdVolumeOpen = false;
        onPressed: event => {
            if (event.button === Qt.MiddleButton) {
                root.toggleTransparentRequested();
            } else if (event.button === Qt.LeftButton) {
                GlobalStates.sidebarRightOpen = !GlobalStates.sidebarRightOpen;
            }
        }

        // Visual content
        ScrollHint {
            reveal: barRightSideMouseArea.hovered
            icon: "volume_up"
            tooltipText: Translation.tr("Scroll to change volume")
            side: "right"
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
        }

        RowLayout {
            id: rightSectionRowLayout
            anchors.fill: parent
            spacing: 5
            layoutDirection: Qt.RightToLeft

            RippleButton { // Right sidebar button
                id: rightSidebarButton

                Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                Layout.rightMargin: Appearance.rounding.screenRounding
                Layout.fillWidth: false

                implicitWidth: indicatorsRowLayout.implicitWidth + 10 * 2
                implicitHeight: indicatorsRowLayout.implicitHeight + 5 * 2

                buttonRadius: Appearance.rounding.full
                colBackground: root.transparentBar ? root.transparentPillBg : (barRightSideMouseArea.hovered ? Appearance.colors.colLayer1Hover : ColorUtils.transparentize(Appearance.colors.colLayer1Hover, 1))
                colBackgroundHover: Appearance.colors.colLayer1Hover
                colRipple: Appearance.colors.colLayer1Active
                colBackgroundToggled: Appearance.colors.colSecondaryContainer
                colBackgroundToggledHover: Appearance.colors.colSecondaryContainerHover
                colRippleToggled: Appearance.colors.colSecondaryContainerActive
                toggled: GlobalStates.sidebarRightOpen
                property color colText: toggled ? Appearance.m3colors.m3onSecondaryContainer : (root.transparentBar ? root.transparentFgColor : Appearance.colors.colOnLayer0)

                Behavior on colText {
                    animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
                }

                onPressed: {
                    GlobalStates.sidebarRightOpen = !GlobalStates.sidebarRightOpen;
                }

                RowLayout {
                    id: indicatorsRowLayout
                    anchors.centerIn: parent
                    property real realSpacing: 15
                    spacing: 0

                    Revealer {
                        reveal: Audio.sink?.audio?.muted ?? false
                        Layout.fillHeight: true
                        Layout.rightMargin: reveal ? indicatorsRowLayout.realSpacing : 0
                        Behavior on Layout.rightMargin {
                            animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                        }
                        MaterialSymbol {
                            text: "volume_off"
                            iconSize: Appearance.font.pixelSize.larger
                            color: rightSidebarButton.colText
                        }
                    }
                    Revealer {
                        reveal: Audio.source?.audio?.muted ?? false
                        Layout.fillHeight: true
                        Layout.rightMargin: reveal ? indicatorsRowLayout.realSpacing : 0
                        Behavior on Layout.rightMargin {
                            animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                        }
                        MaterialSymbol {
                            text: "mic_off"
                            iconSize: Appearance.font.pixelSize.larger
                            color: rightSidebarButton.colText
                        }
                    }
                    HyprlandXkbIndicator {
                        Layout.alignment: Qt.AlignVCenter
                        Layout.rightMargin: indicatorsRowLayout.realSpacing
                        color: rightSidebarButton.colText
                    }
                    Revealer {
                        reveal: Notifications.silent || Notifications.unread > 0
                        Layout.fillHeight: true
                        Layout.rightMargin: reveal ? indicatorsRowLayout.realSpacing : 0
                        implicitHeight: reveal ? notificationUnreadCount.implicitHeight : 0
                        implicitWidth: reveal ? notificationUnreadCount.implicitWidth : 0
                        Behavior on Layout.rightMargin {
                            animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                        }
                        NotificationUnreadCount {
                            id: notificationUnreadCount
                        }
                    }
                    MaterialSymbol {
                        text: Network.materialSymbol
                        iconSize: Appearance.font.pixelSize.larger
                        color: rightSidebarButton.colText
                    }
                    MaterialSymbol {
                        Layout.leftMargin: indicatorsRowLayout.realSpacing
                        visible: BluetoothStatus.available
                        text: BluetoothStatus.connected ? "bluetooth_connected" : BluetoothStatus.enabled ? "bluetooth" : "bluetooth_disabled"
                        iconSize: Appearance.font.pixelSize.larger
                        color: rightSidebarButton.colText
                    }
                }
            }

            // Visual order (left-to-right in Qt.RightToLeft): Weather -> Battery -> SysTray -> System icons
            SysTray {
                visible: root.useShortenedForm === 0
                Layout.fillWidth: false
                Layout.fillHeight: true
                invertSide: Config?.options.bar.bottom
                showSeparator: false
            }

            // Battery % pill
            MouseArea {
                id: batteryRightPill
                visible: Battery.available
                opacity: dynamicIsland.isExpanded ? 0 : 1
                Behavior on opacity {
                    NumberAnimation { duration: 150 }
                }
                Layout.alignment: Qt.AlignVCenter
                Layout.leftMargin: 2
                Layout.rightMargin: 2
                implicitWidth: batteryPillBg.implicitWidth
                implicitHeight: batteryPillBg.implicitHeight
                hoverEnabled: !Config.options.bar.tooltips.clickToShow

                readonly property bool isCharging: Battery.isCharging
                readonly property bool isLow: !isCharging && Battery.percentage < 0.20
                readonly property color accentColor: isCharging
                    ? Appearance.m3colors.m3success
                    : (isLow ? Appearance.m3colors.m3error : (root.transparentBar ? root.transparentFgColor : Appearance.colors.colOnLayer1))

                Rectangle {
                    id: batteryPillBg
                    anchors.centerIn: parent
                    implicitWidth: batteryPillRow.implicitWidth + 14
                    implicitHeight: 26
                    radius: Appearance.rounding.full
                    color: batteryRightPill.isCharging
                        ? ColorUtils.transparentize(Appearance.m3colors.m3success, 0.85)
                        : (batteryRightPill.isLow
                            ? ColorUtils.transparentize(Appearance.m3colors.m3error, 0.85)
                            : (root.transparentBar ? root.transparentPillBg : Appearance.colors.colLayer1))
                    border.width: (batteryRightPill.isCharging || batteryRightPill.isLow || root.transparentBar) ? 1 : 0
                    border.color: (batteryRightPill.isCharging || batteryRightPill.isLow)
                        ? ColorUtils.transparentize(batteryRightPill.accentColor, 0.5)
                        : root.transparentPillBorder

                    RowLayout {
                        id: batteryPillRow
                        anchors.centerIn: parent
                        spacing: 4

                        MaterialSymbol {
                            Layout.alignment: Qt.AlignVCenter
                            fill: 1
                            iconSize: Appearance.font.pixelSize.normal
                            color: batteryRightPill.accentColor
                            text: {
                                if (batteryRightPill.isCharging) return "battery_charging_full";
                                if (Battery.percentage < 0.20) return "battery_alert";
                                if (Battery.percentage >= 0.95) return "battery_full";
                                if (Battery.percentage >= 0.70) return "battery_5_bar";
                                if (Battery.percentage >= 0.45) return "battery_3_bar";
                                return "battery_2_bar";
                            }
                        }

                        StyledText {
                            Layout.alignment: Qt.AlignVCenter
                            font.pixelSize: Appearance.font.pixelSize.smaller
                            font.weight: Font.Medium
                            color: batteryRightPill.accentColor
                            text: `${Math.round(Battery.percentage * 100)}%`
                        }
                    }
                }

                BatteryPopup {
                    hoverTarget: batteryRightPill
                }
            }

            // Weather
            Loader {
                id: weatherLoader
                opacity: dynamicIsland.isExpanded ? 0 : 1
                Behavior on opacity {
                    NumberAnimation { duration: 150 }
                }
                Layout.alignment: Qt.AlignVCenter
                Layout.leftMargin: 2
                Layout.rightMargin: 2
                active: Config.options.bar.weather.enable

                sourceComponent: BarGroup {
                    WeatherBar {}
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
            }
        }
    }
}

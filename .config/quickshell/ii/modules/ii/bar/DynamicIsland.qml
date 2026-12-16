import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import Quickshell.Services.Notifications
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

Item {
    id: root

    // State machine: "charging" > "systemAlert" > "osd" > "notification" > "media" > "idle"
    readonly property string activeState: {
        if (chargingAlertActive) return "charging";
        if (systemAlertActive) return "systemAlert";
        if (osdActive) return "osd";
        if (notificationActive && activeNotification !== null) return "notification";
        if (mediaActive) return "media";
        return "idle";
    }

    // Priority 1: Charging alert
    property bool chargingAlertActive: false
    readonly property bool isPluggedInNow: Battery.available && (Battery.isPluggedIn || Battery.isCharging || !UPower.onBattery)
    property bool wasPluggedIn: isPluggedInNow
    property real chargingProgress: 0

    // Priority 2: System Alerts (Low battery < 15% or CPU/RAM > 90% for 5s)
    property bool systemAlertActive: false
    property string systemAlertType: "battery" // "battery" | "load"
    property string systemAlertText: ""
    property color systemAlertColor: "#FF9500"
    property int _highLoadSeconds: 0
    property double _lastLoadAlertMs: 0
    property double _lastLowBattAlertMs: 0
    property bool _prevLowBatt: Battery.available && !Battery.isCharging && Battery.percentage < 0.15

    // Priority 3: Brightness & Volume OSD
    property bool osdActive: false
    property string osdMode: "volume" // "volume" | "brightness"
    property bool _osdReady: false
    readonly property var activeBrightnessMonitor: Brightness.getMonitorForScreen(root.QsWindow.window?.screen) ?? Brightness.monitors[0] ?? null
    readonly property real osdValue: osdMode === "brightness"
        ? (activeBrightnessMonitor?.brightness ?? 0)
        : (Audio.sink?.audio?.volume ?? 0)
    readonly property bool osdMuted: osdMode === "volume" && (Audio.sink?.audio?.muted ?? false)
    readonly property color osdAccentColor: osdMode === "brightness"
        ? "#FFD60A"
        : (osdMuted ? "#FF453A" : "#0A84FF")

    // Priority 4: Incoming notification
    property bool notificationActive: false
    property bool notificationExpanded: false
    property var activeNotification: null

    // Priority 4: Media (MPRIS) - hover-only expand
    readonly property MprisPlayer activePlayer: MprisController.activePlayer
    readonly property bool mediaActive: activePlayer !== null && (MprisController.isPlaying || (hoverHandler.hovered && _wasMediaActive))
    property bool _wasMediaActive: false

    onActivePlayerChanged: {
        if (activePlayer === null) {
            _wasMediaActive = false;
        }
    }

    onMediaActiveChanged: {
        if (mediaActive) _wasMediaActive = true;
    }

    readonly property bool isMediaExpanded: activeState === "media" && hoverHandler.hovered
    readonly property bool isNotifExpanded: activeState === "notification" && hoverHandler.hovered
    readonly property bool isExpanded: isMediaExpanded || isNotifExpanded

    // Clean app icon resolution for notifications (avoids red "image-missing" badge)
    readonly property string resolvedNotifAppIcon: {
        if (!activeNotification) return "";
        if ((activeNotification.image ?? "") !== "") return "";
        const rawIcon = activeNotification.appIcon ?? "";
        if (rawIcon !== "" && (rawIcon.startsWith("/") || rawIcon.startsWith("file://") || AppSearch.iconExists(rawIcon))) {
            return rawIcon;
        }
        const appGuess = AppSearch.guessIcon(activeNotification.appName ?? "");
        if (appGuess !== "image-missing" && AppSearch.iconExists(appGuess)) {
            return appGuess;
        }
        return "";
    }

    // Privacy indicators (Mic / Screen Share) - check actual active PipeWire link streams
    readonly property var activeMicLinks: Pipewire.linkGroups.values.filter(g =>
        g?.source?.type === PwNodeType.AudioSource &&
        g?.target?.type === PwNodeType.AudioInStream &&
        g?.target?.isStream &&
        g?.target?.ready !== false &&
        !(g?.source?.name ?? "").toLowerCase().includes("monitor")
    )
    readonly property var activeScreenLinks: Pipewire.linkGroups.values.filter(g =>
        g?.source?.type === PwNodeType.VideoSource &&
        g?.target &&
        g?.target?.ready !== false
    )
    readonly property bool micStreamActive: activeMicLinks.length > 0
    readonly property bool screenStreamActive: activeScreenLinks.length > 0
    readonly property bool hasPrivacyIndicator: micStreamActive || screenStreamActive
    readonly property real privacyReservedWidth: hasPrivacyIndicator ? (privacyRow.implicitWidth + 8) : 0
    readonly property string privacyTooltipText: {
        let lines = [];
        if (micStreamActive) {
            const micApps = activeMicLinks
                .map(g => g.target?.properties?.["application.name"] || g.target?.description || g.target?.name)
                .filter((v, i, a) => v && a.indexOf(v) === i);
            lines.push(micApps.length > 0 ? `Mic: ${micApps.join(", ")}` : Translation.tr("Microphone active"));
        }
        if (screenStreamActive) {
            const scrApps = activeScreenLinks
                .map(g => g.target?.properties?.["application.name"] || g.target?.description || g.target?.name)
                .filter((v, i, a) => v && a.indexOf(v) === i);
            lines.push(scrApps.length > 0 ? `Screen: ${scrApps.join(", ")}` : Translation.tr("Screen sharing active"));
        }
        return lines.join("\n");
    }

    // Dimensions per state (always include generous horizontal padding to prevent clipping)
    readonly property real targetWidth: {
        switch (activeState) {
            case "charging": return Math.max(236, chargingView.implicitWidth + 28) + privacyReservedWidth;
            case "systemAlert": return Math.max(220, systemAlertView.implicitWidth + 28) + privacyReservedWidth;
            case "osd": return 260 + privacyReservedWidth;
            case "notification": return (isNotifExpanded ? 376 : Math.min(Math.max(compactNotifRow.implicitWidth + 28, 140), 280)) + privacyReservedWidth;
            case "media": return (isMediaExpanded ? 372 : 244) + privacyReservedWidth;
            default: return clockText.implicitWidth + 32 + (hasPrivacyIndicator ? privacyRow.implicitWidth + 10 : 0);
        }
    }

    readonly property real targetHeight: {
        switch (activeState) {
            case "charging": return 34;
            case "systemAlert": return 36;
            case "osd": return 36;
            case "notification": return isNotifExpanded
                ? Math.min(120, Math.max(72, expandedNotifTextCol.implicitHeight + 24))
                : 28;
            case "media": return isMediaExpanded ? 104 : 32;
            default: return 28;
        }
    }

    implicitWidth: targetWidth
    implicitHeight: targetHeight

    Behavior on implicitWidth {
        NumberAnimation {
            duration: Appearance.animation.elementMove.duration
            easing.type: Appearance.animation.elementMove.type
            easing.bezierCurve: Appearance.animationCurves.expressiveFastSpatial
        }
    }

    Behavior on implicitHeight {
        NumberAnimation {
            duration: Appearance.animation.elementMove.duration
            easing.type: Appearance.animation.elementMove.type
            easing.bezierCurve: Appearance.animationCurves.expressiveFastSpatial
        }
    }

    // Track hover across the entire island including child buttons
    HoverHandler {
        id: hoverHandler
        onHoveredChanged: {
            if (hovered && root.activeState === "osd") {
                osdTimer.stop();
            } else if (!hovered && root.activeState === "osd") {
                osdTimer.restart();
            }
            if (hovered && root.activeState === "notification") {
                notifTimer.stop();
            } else if (!hovered && root.activeState === "notification") {
                notifTimer.interval = 1500;
                notifTimer.restart();
            }
            if (!hovered && !MprisController.isPlaying) {
                root._wasMediaActive = false;
            }
        }
    }

    // Arm OSD listeners after initial startup bindings settle
    Timer {
        interval: 800
        running: true
        repeat: false
        onTriggered: root._osdReady = true
    }

    Timer {
        id: osdTimer
        interval: 2200
        repeat: false
        onTriggered: root.osdActive = false
    }

    function triggerOsd(mode) {
        if (!root._osdReady) return;
        root.osdMode = mode;
        root.osdActive = true;
        osdIconPopAnim.restart();
        if (!hoverHandler.hovered) {
            osdTimer.restart();
        }
    }

    Connections {
        target: Audio.sink?.audio ?? null
        function onVolumeChanged() {
            root.triggerOsd("volume");
        }
        function onMutedChanged() {
            root.triggerOsd("volume");
        }
    }

    Connections {
        target: Brightness
        function onBrightnessChanged() {
            root.triggerOsd("brightness");
        }
    }

    // Priority 1 Connections & Timer: Battery charging (combines Battery.isPluggedIn, isCharging, and UPower.onBattery)
    onIsPluggedInNowChanged: {
        if (isPluggedInNow && !wasPluggedIn) {
            triggerChargingAlert();
        } else if (!isPluggedInNow) {
            chargingTimer.stop();
            chargingAlertActive = false;
        }
        wasPluggedIn = isPluggedInNow;
        _checkLowBattery();
    }

    function triggerChargingAlert() {
        root.chargingProgress = 0;
        chargingProgressAnim.to = Math.max(0.08, Math.min(1, Battery.percentage));
        chargingProgressAnim.restart();
        root.chargingAlertActive = true;
        chargingTimer.interval = 3500;
        chargingTimer.restart();
    }

    Connections {
        target: Battery
        function onPercentageChanged() {
            if (root.chargingAlertActive && !chargingProgressAnim.running) {
                root.chargingProgress = Math.max(0.08, Math.min(1, Battery.percentage));
            }
            root._checkLowBattery();
        }
    }

    function _checkLowBattery() {
        const isLowNow = Battery.available && !Battery.isCharging && Battery.percentage < 0.15;
        const now = Date.now();
        if (isLowNow && (!root._prevLowBatt || (now - root._lastLowBattAlertMs >= 120000))) {
            root._lastLowBattAlertMs = now;
            root.systemAlertType = "battery";
            root.systemAlertColor = "#FF453A";
            root.systemAlertText = `${Translation.tr("Low Battery")} (${Math.round(Battery.percentage * 100)}%)`;
            root.systemAlertActive = true;
            systemAlertTimer.interval = 4000;
            systemAlertTimer.restart();
        }
        root._prevLowBatt = isLowNow;
    }

    NumberAnimation {
        id: chargingProgressAnim
        target: root
        property: "chargingProgress"
        from: 0
        to: 1
        duration: 750
        easing.type: Easing.OutCubic
    }

    Timer {
        id: chargingTimer
        interval: 3800
        repeat: false
        onTriggered: {
            root.chargingAlertActive = false;
        }
    }

    // Priority 2: System Alerts (High CPU / RAM >= 90% for ~5s, 2m cooldown; event-driven from ResourceUsage)
    property double _highLoadStartMs: 0
    Connections {
        target: ResourceUsage
        function onCpuUsageChanged() {
            const cpuHigh = ResourceUsage.cpuUsage >= 0.90;
            const ramHigh = ResourceUsage.memoryUsedPercentage >= 0.90;
            const now = Date.now();
            if (cpuHigh || ramHigh) {
                if (root._highLoadStartMs === 0) {
                    root._highLoadStartMs = now;
                } else if ((now - root._highLoadStartMs >= 5000) && (now - root._lastLoadAlertMs >= 120000)) {
                    root._lastLoadAlertMs = now;
                    root._highLoadStartMs = 0;
                    const cpuPct = Math.round(ResourceUsage.cpuUsage * 100);
                    const ramPct = Math.round(ResourceUsage.memoryUsedPercentage * 100);
                    root.systemAlertType = "load";
                    root.systemAlertColor = "#FF9500";
                    if (cpuHigh && ramHigh) {
                        root.systemAlertText = `CPU ${cpuPct}% • RAM ${ramPct}%`;
                    } else if (cpuHigh) {
                        root.systemAlertText = `${Translation.tr("High CPU")} (${cpuPct}%)`;
                    } else {
                        root.systemAlertText = `${Translation.tr("High RAM")} (${ramPct}%)`;
                    }
                    root.systemAlertActive = true;
                    systemAlertTimer.interval = 4500;
                    systemAlertTimer.restart();
                }
            } else {
                root._highLoadStartMs = 0;
            }
        }
    }

    Timer {
        id: systemAlertTimer
        interval: 4000
        repeat: false
        onTriggered: {
            root.systemAlertActive = false;
        }
    }

    // Priority 3 Connections & Timer: Notifications
    Connections {
        target: Notifications
        function onNotify(notification) {
            if (!notification) return;
            root.activeNotification = notification;
            root.notificationExpanded = false;
            root.notificationActive = true;
            notifTimer.interval = 4500;
            if (!hoverHandler.hovered) {
                notifTimer.restart();
            }
        }
        function onDiscard(id) {
            if (root.activeNotification && root.activeNotification.notificationId === id) {
                root.dismissNotification();
            }
        }
        function onDiscardAll() {
            root.dismissNotification();
        }
    }

    Timer {
        id: notifTimer
        interval: 4500
        repeat: false
        onTriggered: {
            root.dismissNotification();
        }
    }

    function dismissNotification() {
        notifTimer.stop();
        root.notificationActive = false;
        root.notificationExpanded = false;
        root.activeNotification = null;
    }

    function activateNotification() {
        if (!root.activeNotification) return;
        const notif = root.activeNotification;
        const actions = notif.actions ?? [];
        if (actions.length > 0) {
            const defaultAction = actions.find(a => a.identifier === "default") ?? actions[0];
            if (defaultAction?.identifier) {
                Notifications.attemptInvokeAction(notif.notificationId, defaultAction.identifier);
            }
        }
        const appNameLower = (notif.appName ?? "").trim().toLowerCase();
        if (appNameLower !== "") {
            const win = HyprlandData.windowList.find(w => {
                const cls = (w?.class ?? "").toLowerCase();
                const initCls = (w?.initialClass ?? "").toLowerCase();
                const title = (w?.title ?? "").toLowerCase();
                return (cls !== "" && (cls.includes(appNameLower) || appNameLower.includes(cls)))
                    || (initCls !== "" && (initCls.includes(appNameLower) || appNameLower.includes(initCls)))
                    || (title !== "" && title.includes(appNameLower));
            });
            if (win?.address) {
                Hyprland.dispatch("focuswindow", `address:${win.address}`);
            }
        }
        root.dismissNotification();
    }

    function focusMediaPlayerWindow() {
        if (!root.activePlayer) return;
        const player = root.activePlayer;
        if (player.canRaise) {
            player.raise();
        }

        const trackTitle = (player.trackTitle ?? "").trim().toLowerCase();
        const cleanedTrack = StringUtils.cleanMusicTitle(player.trackTitle ?? "").trim().toLowerCase();
        const identity = (player.identity ?? "").trim().toLowerCase();
        const desktopEntry = (player.desktopEntry ?? "").trim().toLowerCase();
        const dbusShort = (player.dbusName ?? "")
            .replace(/^org\.mpris\.MediaPlayer2\./, "")
            .split(".")[0]
            .toLowerCase();

        // Build normalized candidate tokens (handles e.g. "Mozilla Firefox" -> "firefox")
        const rawTokens = [desktopEntry, identity, dbusShort];
        if (identity.includes("firefox")) rawTokens.push("firefox");
        if (identity.includes("chrome")) rawTokens.push("chrome", "chromium");
        if (identity.includes("brave")) rawTokens.push("brave");
        if (identity.includes("spotify")) rawTokens.push("spotify");
        const candidates = rawTokens.filter((c, i, a) => c !== "" && c !== "plasma-browser-integration" && a.indexOf(c) === i);

        // Search Hyprland.toplevels first (live), fallback to HyprlandData.windowList
        const windows = [];
        if (Hyprland.toplevels?.values) {
            for (const tl of Hyprland.toplevels.values) {
                windows.push({
                    address: tl.address ?? tl.lastIpcObject?.address ?? "",
                    title: tl.title ?? tl.lastIpcObject?.title ?? "",
                    winClass: tl.lastIpcObject?.class ?? tl.wayland?.appId ?? "",
                    initialTitle: tl.lastIpcObject?.initialTitle ?? ""
                });
            }
        }
        for (const w of (HyprlandData.windowList ?? [])) {
            windows.push({
                address: w.address ?? "",
                title: w.title ?? "",
                winClass: w.class ?? w.initialClass ?? "",
                initialTitle: w.initialTitle ?? ""
            });
        }

        // Priority 1: window title contains current track title
        let matched = windows.find(w => {
            const t = w.title.toLowerCase();
            return (trackTitle !== "" && t.includes(trackTitle)) || (cleanedTrack !== "" && t.includes(cleanedTrack));
        });

        // Priority 2: class or initialTitle matches player identity / desktopEntry
        if (!matched) {
            matched = windows.find(w => {
                const cls = w.winClass.toLowerCase();
                const initT = w.initialTitle.toLowerCase();
                return candidates.some(c =>
                    (cls !== "" && (cls.includes(c) || c.includes(cls))) ||
                    (initT !== "" && (initT.includes(c) || c.includes(initT)))
                );
            });
        }

        if (matched?.address) {
            const hexAddr = matched.address.startsWith("0x") ? matched.address : `0x${matched.address}`;
            Hyprland.dispatch("focuswindow", `address:${hexAddr}`);
        }
    }

    // Media position refresh timer
    Timer {
        id: mediaPositionTimer
        interval: 500
        running: root.activeState === "media" && MprisController.isPlaying
        repeat: true
        onTriggered: {
            root.activePlayer?.positionChanged();
        }
    }

    // Subtle shadow for the Dynamic Island pill
    StyledRectangularShadow {
        target: pill
    }

    // Pill container (Minimalist Black Pill - Option A)
    Rectangle {
        id: pill
        anchors.fill: parent
        radius: Math.min(height / 2, Appearance.rounding.verylarge)
        color: "#000000"
        border.width: (root.activeState === "charging" || root.activeState === "systemAlert" || root.activeState === "osd") ? 1.5 : 1
        border.color: {
            if (root.activeState === "charging") return "#30D158";
            if (root.activeState === "systemAlert") return root.systemAlertColor;
            if (root.activeState === "osd") return ColorUtils.transparentize(root.osdAccentColor, 0.35);
            return Qt.rgba(1, 1, 1, 0.1);
        }
        clip: true

        // Subtle pulsing glow border for charging or systemAlert
        Rectangle {
            anchors.fill: parent
            radius: pill.radius
            color: "transparent"
            border.width: 3
            border.color: ColorUtils.transparentize(
                root.activeState === "charging" ? "#30D158" : root.systemAlertColor,
                0.62
            )
            visible: root.activeState === "charging" || root.activeState === "systemAlert"
            opacity: 0.3

            SequentialAnimation on opacity {
                running: root.activeState === "charging" || root.activeState === "systemAlert"
                loops: Animation.Infinite
                NumberAnimation { from: 0.3; to: 1.0; duration: 650; easing.type: Easing.InOutSine }
                NumberAnimation { from: 1.0; to: 0.3; duration: 650; easing.type: Easing.InOutSine }
            }
        }

        Behavior on radius {
            NumberAnimation {
                duration: Appearance.animation.elementMoveFast.duration
                easing.type: Appearance.animation.elementMoveFast.type
                easing.bezierCurve: Appearance.animation.elementMoveFast.bezierCurve
            }
        }

        Behavior on border.color {
            ColorAnimation {
                duration: Appearance.animation.elementMoveFast.duration
            }
        }

        // Background click handler (below interactive child buttons)
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: (event) => {
                if (root.activeState === "charging") {
                    chargingTimer.stop();
                    root.chargingAlertActive = false;
                } else if (root.activeState === "systemAlert") {
                    systemAlertTimer.stop();
                    root.systemAlertActive = false;
                } else if (root.activeState === "notification") {
                    if (event.button === Qt.RightButton) {
                        root.dismissNotification();
                    } else {
                        root.activateNotification();
                    }
                } else if (root.activeState === "media") {
                    if (event.button === Qt.RightButton) {
                        GlobalStates.mediaControlsOpen = !GlobalStates.mediaControlsOpen;
                    } else {
                        root.focusMediaPlayerWindow();
                    }
                } else {
                    if (event.button === Qt.RightButton) {
                        GlobalStates.overviewOpen = !GlobalStates.overviewOpen;
                    } else {
                        GlobalStates.sidebarRightOpen = !GlobalStates.sidebarRightOpen;
                    }
                }
            }
        }

        // ============================================================
        // STATE 1: CHARGING ALERT
        // ============================================================
        RowLayout {
            id: chargingView
            anchors {
                top: parent.top
                bottom: parent.bottom
                left: parent.left
                right: privacyBadge.visible ? privacyBadge.left : parent.right
                leftMargin: 12
                rightMargin: privacyBadge.visible ? 6 : 12
            }
            spacing: 8
            visible: opacity > 0.01
            opacity: root.activeState === "charging" ? 1 : 0

            Behavior on opacity {
                NumberAnimation { duration: 180 }
            }

            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                width: 22
                height: 22
                radius: 11
                color: ColorUtils.transparentize(Appearance.m3colors.m3success, 0.8)

                MaterialSymbol {
                    anchors.centerIn: parent
                    fill: 1
                    text: "bolt"
                    iconSize: 15
                    color: Appearance.m3colors.m3success

                    SequentialAnimation on scale {
                        running: root.activeState === "charging"
                        loops: Animation.Infinite
                        NumberAnimation { from: 0.9; to: 1.18; duration: 550; easing.type: Easing.InOutSine }
                        NumberAnimation { from: 1.18; to: 0.9; duration: 550; easing.type: Easing.InOutSine }
                    }
                }
            }

            StyledText {
                Layout.alignment: Qt.AlignVCenter
                text: Translation.tr("Charging")
                font.pixelSize: Appearance.font.pixelSize.small
                font.weight: Font.Medium
                color: Appearance.m3colors.m3onSurface
            }

            // Mini green progress bar
            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                Layout.fillWidth: true
                height: 6
                radius: 3
                color: ColorUtils.transparentize(Appearance.m3colors.m3success, 0.82)
                clip: true

                Rectangle {
                    anchors {
                        left: parent.left
                        top: parent.top
                        bottom: parent.bottom
                    }
                    width: parent.width * root.chargingProgress
                    radius: 3
                    color: Appearance.m3colors.m3success
                }
            }

            StyledText {
                Layout.alignment: Qt.AlignVCenter
                text: `${Math.round(Battery.percentage * 100)}%`
                font.pixelSize: Appearance.font.pixelSize.small
                font.weight: Font.Bold
                color: Appearance.m3colors.m3success
            }
        }

        // ============================================================
        // STATE 2: SYSTEM ALERTS (LOW BATTERY / HIGH CPU-RAM)
        // ============================================================
        RowLayout {
            id: systemAlertView
            anchors {
                top: parent.top
                bottom: parent.bottom
                left: parent.left
                right: privacyBadge.visible ? privacyBadge.left : parent.right
                leftMargin: 12
                rightMargin: privacyBadge.visible ? 6 : 12
            }
            spacing: 8
            visible: opacity > 0.01
            opacity: root.activeState === "systemAlert" ? 1 : 0

            Behavior on opacity {
                NumberAnimation { duration: 180 }
            }

            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                width: 22
                height: 22
                radius: 11
                color: ColorUtils.transparentize(root.systemAlertColor, 0.82)

                MaterialSymbol {
                    anchors.centerIn: parent
                    fill: 1
                    text: root.systemAlertType === "battery" ? "battery_alert" : "warning"
                    iconSize: 15
                    color: root.systemAlertColor
                }
            }

            StyledText {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                text: root.systemAlertText
                font.pixelSize: Appearance.font.pixelSize.small
                font.weight: Font.DemiBold
                color: root.systemAlertColor
                elide: Text.ElideRight
            }
        }

        // ============================================================
        // STATE 2.5: BRIGHTNESS & VOLUME OSD (INTERACTIVE)
        // ============================================================
        RowLayout {
            id: osdView
            anchors {
                top: parent.top
                bottom: parent.bottom
                left: parent.left
                right: privacyBadge.visible ? privacyBadge.left : parent.right
                leftMargin: 10
                rightMargin: privacyBadge.visible ? 6 : 12
            }
            spacing: 10
            visible: opacity > 0.01
            opacity: root.activeState === "osd" ? 1 : 0

            Behavior on opacity {
                NumberAnimation { duration: 150 }
            }

            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: 24
                implicitHeight: 24
                radius: 12
                color: ColorUtils.transparentize(root.osdAccentColor, 0.78)

                MaterialSymbol {
                    id: osdIcon
                    anchors.centerIn: parent
                    fill: 1
                    iconSize: 15
                    color: root.osdAccentColor
                    text: {
                        if (root.osdMode === "brightness") return "light_mode";
                        if (root.osdMuted || root.osdValue <= 0.001) return "volume_off";
                        if (root.osdValue < 0.45) return "volume_down";
                        return "volume_up";
                    }

                    SequentialAnimation on scale {
                        id: osdIconPopAnim
                        running: false
                        NumberAnimation { from: 0.85; to: 1.22; duration: 140; easing.type: Easing.OutBack }
                        NumberAnimation { from: 1.22; to: 1.0; duration: 160; easing.type: Easing.OutCubic }
                    }
                }
            }

            Item {
                id: osdSliderContainer
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                implicitHeight: 20

                readonly property real clampedVal: Math.max(0, Math.min(1, isNaN(root.osdValue) ? 0 : root.osdValue))

                Rectangle {
                    anchors {
                        left: parent.left
                        right: parent.right
                        verticalCenter: parent.verticalCenter
                    }
                    height: osdSliderMouse.containsMouse || osdSliderMouse.pressed ? 8 : 6
                    radius: height / 2
                    color: Qt.rgba(1, 1, 1, 0.14)
                    clip: true

                    Behavior on height {
                        NumberAnimation { duration: 110 }
                    }

                    Rectangle {
                        anchors {
                            left: parent.left
                            top: parent.top
                            bottom: parent.bottom
                        }
                        width: parent.width * osdSliderContainer.clampedVal
                        radius: parent.radius
                        color: root.osdMuted ? "#FF453A" : "#F5F5F7"

                        Behavior on width {
                            enabled: !osdSliderMouse.pressed
                            NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
                        }
                    }
                }

                MouseArea {
                    id: osdSliderMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor

                    function applyValue(ratio) {
                        const clamped = Math.max(0, Math.min(1, ratio));
                        if (root.osdMode === "brightness") {
                            if (root.activeBrightnessMonitor) {
                                root.activeBrightnessMonitor.setBrightness(clamped);
                            }
                        } else if (Audio.sink?.audio) {
                            Audio.sink.audio.muted = false;
                            Audio.sink.audio.volume = clamped;
                        }
                        if (!hoverHandler.hovered) osdTimer.restart();
                    }

                    onPressed: mouse => applyValue(mouse.x / width)
                    onPositionChanged: mouse => {
                        if (pressed) applyValue(mouse.x / width);
                    }
                    onWheel: wheel => {
                        const step = wheel.angleDelta.y > 0 ? 0.05 : -0.05;
                        applyValue(osdSliderContainer.clampedVal + step);
                    }
                }
            }

            StyledText {
                Layout.alignment: Qt.AlignVCenter
                Layout.minimumWidth: 34
                horizontalAlignment: Text.AlignRight
                text: root.osdMuted ? "Mute" : `${Math.round(osdSliderContainer.clampedVal * 100)}%`
                font.pixelSize: 12
                font.weight: Font.Bold
                color: root.osdMuted ? "#FF453A" : "#F5F5F7"
            }
        }

        // ============================================================
        // STATE 3: INCOMING NOTIFICATION (2-STEP: COMPACT -> HOVER EXPAND)
        // ============================================================
        Item {
            id: notificationView
            anchors {
                top: parent.top
                bottom: parent.bottom
                left: parent.left
                right: privacyBadge.visible ? privacyBadge.left : parent.right
            }
            visible: opacity > 0.01
            opacity: root.activeState === "notification" ? 1 : 0

            Behavior on opacity {
                NumberAnimation { duration: 180 }
            }

            // Step 1: Compact 1-line pill
            RowLayout {
                id: compactNotifRow
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: privacyBadge.visible ? 6 : 12
                spacing: 8
                visible: opacity > 0.01
                opacity: root.isNotifExpanded ? 0 : 1

                Behavior on opacity {
                    NumberAnimation { duration: 140 }
                }

                NotificationAppIcon {
                    Layout.alignment: Qt.AlignVCenter
                    implicitSize: 20
                    appIcon: root.resolvedNotifAppIcon
                    summary: root.activeNotification?.summary ?? ""
                    image: root.activeNotification?.image ?? ""
                    urgency: root.activeNotification?.notification?.urgency ?? NotificationUrgency.Normal
                }

                StyledText {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    text: root.activeNotification?.summary || root.activeNotification?.appName || Translation.tr("Notification")
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    font.weight: Font.Medium
                    color: "#F5F5F7"
                    elide: Text.ElideRight
                    maximumLineCount: 1
                }
            }

            // Step 2: Expanded notification on hover
            RowLayout {
                id: expandedNotifRow
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: privacyBadge.visible ? 6 : 12
                anchors.topMargin: 10
                anchors.bottomMargin: 10
                spacing: 10
                visible: opacity > 0.01
                opacity: root.isNotifExpanded ? 1 : 0

                Behavior on opacity {
                    NumberAnimation { duration: 160 }
                }

                NotificationAppIcon {
                    Layout.alignment: Qt.AlignVCenter
                    implicitSize: 36
                    appIcon: root.resolvedNotifAppIcon
                    summary: root.activeNotification?.summary ?? ""
                    image: root.activeNotification?.image ?? ""
                    urgency: root.activeNotification?.notification?.urgency ?? NotificationUrgency.Normal
                }

                ColumnLayout {
                    id: expandedNotifTextCol
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 2

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        readonly property string summaryStr: root.activeNotification?.summary ?? ""
                        readonly property string appNameStr: root.activeNotification?.appName ?? ""
                        readonly property bool showAppName: appNameStr !== "" && summaryStr !== "" && appNameStr.trim().toLowerCase() !== summaryStr.trim().toLowerCase()

                        StyledText {
                            Layout.fillWidth: true
                            text: parent.summaryStr || parent.appNameStr || Translation.tr("Notification")
                            font.pixelSize: Appearance.font.pixelSize.small
                            font.weight: Font.DemiBold
                            color: "#F5F5F7"
                            elide: Text.ElideRight
                            maximumLineCount: 1
                        }

                        StyledText {
                            visible: parent.showAppName
                            text: parent.appNameStr
                            font.pixelSize: Appearance.font.pixelSize.smallest
                            color: Appearance.colors.colSubtext
                            elide: Text.ElideRight
                            Layout.maximumWidth: 90
                        }
                    }

                    StyledText {
                        Layout.fillWidth: true
                        visible: (root.activeNotification?.body ?? "") !== ""
                        text: root.activeNotification?.body ?? ""
                        font.pixelSize: Appearance.font.pixelSize.smaller
                        color: Appearance.colors.colOnLayer1
                        elide: Text.ElideRight
                        wrapMode: Text.Wrap
                        maximumLineCount: 3
                    }
                }

                RippleButton {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: 24
                    implicitHeight: 24
                    buttonRadius: 12
                    colBackground: ColorUtils.transparentize(Appearance.colors.colLayer2, 0.4)
                    colBackgroundHover: Appearance.colors.colLayer2Hover
                    releaseAction: () => root.dismissNotification()

                    contentItem: MaterialSymbol {
                        anchors.centerIn: parent
                        text: "close"
                        iconSize: 14
                        color: Appearance.colors.colOnLayer1
                    }
                }
            }
        }

        // ============================================================
        // STATE 4: MEDIA (MPRIS) - COMPACT & EXPANDED + SEEKBAR
        // ============================================================
        Item {
            id: mediaView
            anchors {
                top: parent.top
                bottom: parent.bottom
                left: parent.left
                right: privacyBadge.visible ? privacyBadge.left : parent.right
            }
            visible: opacity > 0.01
            opacity: root.activeState === "media" ? 1 : 0

            Behavior on opacity {
                NumberAnimation { duration: 180 }
            }

            // Compact Media
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 6
                anchors.rightMargin: privacyBadge.visible ? 6 : 10
                spacing: 8
                visible: opacity > 0.01
                opacity: root.isMediaExpanded ? 0 : 1

                Behavior on opacity {
                    NumberAnimation { duration: 150 }
                }

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    RowLayout {
                        anchors.fill: parent
                        spacing: 8

                        Rectangle {
                            Layout.alignment: Qt.AlignVCenter
                            width: 22
                            height: 22
                            radius: 11
                            color: Appearance.colors.colPrimaryContainer
                            clip: true

                            Image {
                                id: compactArt
                                anchors.fill: parent
                                source: MprisController.activeTrack?.artUrl ?? ""
                                sourceSize: Qt.size(22, 22)
                                cache: false
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                visible: status === Image.Ready
                                layer.enabled: true
                                layer.effect: OpacityMask {
                                    maskSource: Rectangle {
                                        width: compactArt.width
                                        height: compactArt.height
                                        radius: 11
                                    }
                                }
                            }

                            MaterialSymbol {
                                anchors.centerIn: parent
                                visible: compactArt.status !== Image.Ready
                                fill: 1
                                text: "music_note"
                                iconSize: 14
                                color: Appearance.colors.colOnPrimaryContainer
                            }
                        }

                        MarqueeText {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            text: StringUtils.cleanMusicTitle(MprisController.activeTrack?.title) || Translation.tr("No media")
                            fontPixelSize: Appearance.font.pixelSize.smaller
                            fontWeight: Font.Medium
                            color: Appearance.m3colors.m3onSurface
                            active: root.activeState === "media" && !root.isMediaExpanded
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.focusMediaPlayerWindow()
                    }
                }

                // Mini equalizer wave bars
                Row {
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 2
                    height: 14

                    Repeater {
                        model: [
                            { minH: 4, maxH: 13, dur: 380 },
                            { minH: 5, maxH: 14, dur: 290 },
                            { minH: 3, maxH: 11, dur: 440 },
                            { minH: 4, maxH: 12, dur: 340 }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            width: 2.5
                            radius: 1.25
                            anchors.verticalCenter: parent.verticalCenter
                            color: Appearance.m3colors.m3primary
                            height: MprisController.isPlaying ? modelData.maxH : 4

                            SequentialAnimation on height {
                                running: root.activeState === "media" && !root.isMediaExpanded && MprisController.isPlaying
                                loops: Animation.Infinite
                                NumberAnimation {
                                    from: modelData.minH
                                    to: modelData.maxH
                                    duration: modelData.dur
                                    easing.type: Easing.InOutSine
                                }
                                NumberAnimation {
                                    from: modelData.maxH
                                    to: modelData.minH
                                    duration: modelData.dur
                                    easing.type: Easing.InOutSine
                                }
                            }
                        }
                    }
                }
            }

            // Expanded Media with Controls & Seekbar
            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: privacyBadge.visible ? 6 : 12
                anchors.topMargin: 10
                anchors.bottomMargin: 10
                spacing: 8
                visible: opacity > 0.01
                opacity: root.isMediaExpanded ? 1 : 0

                Behavior on opacity {
                    NumberAnimation { duration: 180 }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Item {
                        Layout.fillWidth: true
                        implicitHeight: 48

                        RowLayout {
                            anchors.fill: parent
                            spacing: 10

                            Rectangle {
                                Layout.alignment: Qt.AlignVCenter
                                width: 48
                                height: 48
                                radius: Appearance.rounding.small
                                color: Appearance.colors.colPrimaryContainer
                                clip: true

                                Image {
                                    id: expandedArt
                                    anchors.fill: parent
                                    source: MprisController.activeTrack?.artUrl ?? ""
                                    sourceSize: Qt.size(48, 48)
                                    cache: false
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    visible: status === Image.Ready
                                    layer.enabled: true
                                    layer.effect: OpacityMask {
                                        maskSource: Rectangle {
                                            width: expandedArt.width
                                            height: expandedArt.height
                                            radius: Appearance.rounding.small
                                        }
                                    }
                                }

                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    visible: expandedArt.status !== Image.Ready
                                    fill: 1
                                    text: "music_note"
                                    iconSize: 22
                                    color: Appearance.colors.colOnPrimaryContainer
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignVCenter
                                spacing: 2

                                MarqueeText {
                                    Layout.fillWidth: true
                                    text: StringUtils.cleanMusicTitle(MprisController.activeTrack?.title) || Translation.tr("Unknown Title")
                                    fontPixelSize: Appearance.font.pixelSize.small
                                    fontWeight: Font.DemiBold
                                    color: Appearance.m3colors.m3onSurface
                                    active: root.activeState === "media" && root.isMediaExpanded
                                }

                                StyledText {
                                    Layout.fillWidth: true
                                    text: MprisController.activeTrack?.artist || Translation.tr("Unknown Artist")
                                    font.pixelSize: Appearance.font.pixelSize.smaller
                                    color: Appearance.colors.colSubtext
                                    elide: Text.ElideRight
                                    maximumLineCount: 1
                                }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.focusMediaPlayerWindow()
                        }
                    }

                    RowLayout {
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 2

                        RippleButton {
                            implicitWidth: 30
                            implicitHeight: 30
                            buttonRadius: 15
                            enabled: MprisController.canGoPrevious
                            colBackground: "transparent"
                            colBackgroundHover: Appearance.colors.colLayer2Hover
                            releaseAction: () => MprisController.previous()

                            contentItem: MaterialSymbol {
                                anchors.centerIn: parent
                                fill: 1
                                text: "skip_previous"
                                iconSize: 19
                                color: Appearance.m3colors.m3onSurface
                            }
                        }

                        RippleButton {
                            implicitWidth: 34
                            implicitHeight: 34
                            buttonRadius: 17
                            enabled: MprisController.canTogglePlaying
                            colBackground: Appearance.colors.colPrimaryContainer
                            colBackgroundHover: Appearance.colors.colPrimaryContainerHover
                            releaseAction: () => MprisController.togglePlaying()

                            contentItem: MaterialSymbol {
                                anchors.centerIn: parent
                                fill: 1
                                text: MprisController.isPlaying ? "pause" : "play_arrow"
                                iconSize: 20
                                color: Appearance.colors.colOnPrimaryContainer
                            }
                        }

                        RippleButton {
                            implicitWidth: 30
                            implicitHeight: 30
                            buttonRadius: 15
                            enabled: MprisController.canGoNext
                            colBackground: "transparent"
                            colBackgroundHover: Appearance.colors.colLayer2Hover
                            releaseAction: () => MprisController.next()

                            contentItem: MaterialSymbol {
                                anchors.centerIn: parent
                                fill: 1
                                text: "skip_next"
                                iconSize: 19
                                color: Appearance.m3colors.m3onSurface
                            }
                        }
                    }
                }

                // Interactive Seekbar + mm:ss labels
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    StyledText {
                        Layout.alignment: Qt.AlignVCenter
                        text: StringUtils.friendlyTimeForSeconds(root.activePlayer?.position ?? 0)
                        font.pixelSize: Appearance.font.pixelSize.smallest
                        color: Appearance.colors.colSubtext
                    }

                    Item {
                        id: seekbarItem
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        height: 16

                        readonly property real trackLength: root.activePlayer?.length ?? 0
                        readonly property real progressRatio: trackLength > 0
                            ? Math.max(0, Math.min(1, (root.activePlayer?.position ?? 0) / trackLength))
                            : 0

                        Rectangle {
                            id: seekTrack
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.right: parent.right
                            height: seekMouseArea.containsMouse || seekMouseArea.pressed ? 6 : 4
                            radius: height / 2
                            color: Qt.rgba(1, 1, 1, 0.16)

                            Behavior on height {
                                NumberAnimation { duration: 120 }
                            }

                            Rectangle {
                                anchors {
                                    left: parent.left
                                    top: parent.top
                                    bottom: parent.bottom
                                }
                                width: parent.width * seekbarItem.progressRatio
                                radius: parent.radius
                                color: Appearance.m3colors.m3primary
                            }
                        }

                        Rectangle {
                            visible: (root.activePlayer?.canSeek ?? false) && (seekMouseArea.containsMouse || seekMouseArea.pressed)
                            width: 10
                            height: 10
                            radius: 5
                            anchors.verticalCenter: parent.verticalCenter
                            x: Math.max(0, Math.min(parent.width - width, parent.width * seekbarItem.progressRatio - width / 2))
                            color: Appearance.m3colors.m3onSurface
                        }

                        MouseArea {
                            id: seekMouseArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: (root.activePlayer?.canSeek ?? false) ? Qt.PointingHandCursor : Qt.ArrowCursor

                            function seekAt(mouseX) {
                                if (!(root.activePlayer?.canSeek ?? false) || seekbarItem.trackLength <= 0) return;
                                const ratio = Math.max(0, Math.min(1, mouseX / width));
                                root.activePlayer.position = ratio * seekbarItem.trackLength;
                            }

                            onPressed: (mouse) => seekAt(mouse.x)
                            onPositionChanged: (mouse) => {
                                if (pressed) seekAt(mouse.x);
                            }
                        }
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignVCenter
                        text: StringUtils.friendlyTimeForSeconds(root.activePlayer?.length ?? 0)
                        font.pixelSize: Appearance.font.pixelSize.smallest
                        color: Appearance.colors.colSubtext
                    }
                }
            }
        }

        // ============================================================
        // STATE 5: IDLE (MINIMALIST BLACK PILL — CLOCK ONLY)
        // ============================================================
        Item {
            id: idleView
            anchors.fill: parent
            visible: opacity > 0.01
            opacity: root.activeState === "idle" ? 1 : 0

            Behavior on opacity {
                NumberAnimation { duration: 180 }
            }

            StyledText {
                id: clockText
                anchors.verticalCenter: parent.verticalCenter
                anchors.horizontalCenter: privacyBadge.visible ? undefined : parent.horizontalCenter
                anchors.left: privacyBadge.visible ? parent.left : undefined
                anchors.leftMargin: privacyBadge.visible ? 16 : 0
                text: DateTime.time
                font.pixelSize: 12
                font.weight: Font.DemiBold
                font.letterSpacing: 0.5
                color: "#F5F5F7"
            }
        }

        // ============================================================
        // PRIVACY INDICATOR (MIC / SCREEN SHARING) — ALWAYS VISIBLE WHEN ACTIVE
        // ============================================================
        MouseArea {
            id: privacyBadge
            visible: root.hasPrivacyIndicator
            anchors {
                right: parent.right
                verticalCenter: parent.verticalCenter
                rightMargin: 10
            }
            implicitWidth: privacyRow.implicitWidth
            implicitHeight: 20
            hoverEnabled: true

            RowLayout {
                id: privacyRow
                anchors.centerIn: parent
                spacing: 4

                // Screen sharing (green icon + dot)
                RowLayout {
                    visible: root.screenStreamActive
                    spacing: 3

                    MaterialSymbol {
                        Layout.alignment: Qt.AlignVCenter
                        fill: 1
                        text: "screen_share"
                        iconSize: 13
                        color: "#34C759"
                    }

                    Rectangle {
                        Layout.alignment: Qt.AlignVCenter
                        width: 6
                        height: 6
                        radius: 3
                        color: "#34C759"
                    }
                }

                // Microphone active (blinking orange dot)
                Rectangle {
                    visible: root.micStreamActive
                    Layout.alignment: Qt.AlignVCenter
                    width: 7
                    height: 7
                    radius: 3.5
                    color: "#FF9500"

                    SequentialAnimation on opacity {
                        running: root.micStreamActive
                        loops: Animation.Infinite
                        NumberAnimation { from: 1.0; to: 0.35; duration: 700; easing.type: Easing.InOutSine }
                        NumberAnimation { from: 0.35; to: 1.0; duration: 700; easing.type: Easing.InOutSine }
                    }
                }
            }

            StyledToolTip {
                text: root.privacyTooltipText
                extraVisibleCondition: privacyBadge.containsMouse && root.privacyTooltipText !== ""
            }
        }
    }
}

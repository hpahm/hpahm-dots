pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.modules.common
import qs.modules.common.functions as CF

Singleton {
    id: root

    property bool enabled: false
    property bool autoEnable: Config.options.gameMode.autoEnable ?? true
    property list<string> gameProcesses: Config.options.gameMode.gameProcesses ?? [
        "steam", "steamwebhelper", "lutris", "heroic", "bottles", "wine", "wineserver",
        "mangohud", "gamemoderun", "feral-gamemode", "proton", "dxvk", "vkd3d"
    ]
    property list<string> gameWindowClasses: Config.options.gameMode.gameWindowClasses ?? [
        "Steam", "Lutris", "Heroic", "Bottles", "Wine", "mangohud",
        "Minecraft", "Godot", "Unity", "UnrealEditor"
    ]

    // Performance profile settings
    property string cpuGovernor: "performance"
    property string gpuPowerProfile: "high"
    property bool disableCompositorEffects: Config.options.gameMode.disableCompositorEffects ?? true
    property bool muteNotifications: Config.options.gameMode.muteNotifications ?? true
    property bool disableIdleInhibitor: Config.options.gameMode.disableIdleInhibitor ?? false
    property bool enableMangoHud: Config.options.gameMode.enableMangoHud ?? true
    property bool enableDiscordRpc: Config.options.gameMode.enableDiscordRpc ?? true
    property bool lowerAudioLatency: Config.options.gameMode.lowerAudioLatency ?? true

    // Previous state for restoration
    property string prevCpuGovernor: "powersave"
    property string prevGpuProfile: "balanced"
    property bool prevCompositorEffects: true
    property bool prevNotifications: true
    property bool prevIdleInhibitor: false
    property bool prevMangoHud: false
    property bool prevDiscordRpc: false

    // Detected game
    property var currentGame: null
    property int gamePid: 0

    Timer {
        id: detectionTimer
        interval: 5000
        running: true
        repeat: true
        onTriggered: root.detectGame()
    }

    Timer {
        id: monitorTimer
        interval: 10000
        running: root.enabled
        repeat: true
        onTriggered: root.monitorGame()
    }

    function detectGame() {
        if (root.enabled) {
            root.monitorGame();
            return;
        }

        if (!root.autoEnable) return;

        // Check for game processes
        for (const proc of root.gameProcesses) {
            const pid = CF.ProcessUtils.runCommand(["pidof", "-s", proc]);
            if (pid.exitCode === 0 && pid.stdout.trim()) {
                root.enableGameMode(proc, parseInt(pid.stdout.trim()));
                return;
            }
        }

        // Check for game window classes
        for (const win of HyprlandData.windowList) {
            for (const cls of root.gameWindowClasses) {
                if (win.class.toLowerCase().includes(cls.toLowerCase())) {
                    root.enableGameMode(win.class, win.pid);
                    return;
                }
            }
        }
    }

    function enableGameMode(gameName, pid) {
        if (root.enabled) return;

        console.log("[GameMode] Enabling for " + gameName + " (PID: " + pid + ")");
        root.currentGame = { name: gameName, pid: pid, startTime: Date.now() };
        root.gamePid = pid;

        root.saveCurrentState();
        root.applyGameProfile();

        root.enabled = true;
        root.monitorTimer.running = true;

        // Notify
        if (Notifications.enabled) {
            Notifications.notify({
                summary: "Game Mode Enabled",
                body: "Optimized for " + gameName,
                urgency: "low",
                appName: "GameMode"
            });
        }
    }

    function disableGameMode() {
        if (!root.enabled) return;

        console.log("[GameMode] Disabling");
        root.restoreState();

        root.enabled = false;
        root.currentGame = null;
        root.gamePid = 0;
        root.monitorTimer.running = false;

        if (Notifications.enabled) {
            Notifications.notify({
                summary: "Game Mode Disabled",
                body: "Restored default settings",
                urgency: "low",
                appName: "GameMode"
            });
        }
    }

    function saveCurrentState() {
        // CPU Governor
        const gov = CF.ProcessUtils.readFile("/sys/devices/system/cpu/cpu0/cpufreq/scaling_governor");
        if (gov) root.prevCpuGovernor = gov.trim();

        // GPU Profile (AMD/Intel)
        try {
            const amdProfile = CF.ProcessUtils.readFile("/sys/class/drm/card0/device/power_dpm_force_performance_level");
            if (amdProfile) root.prevGpuProfile = amdProfile.trim();
        } catch (e) {}

        // Compositor effects (Hyprland)
        const hyprDecor = CF.ProcessUtils.runCommand(["hyprctl", "getoption", "decoration:blur:enabled"]);
        if (hyprDecor.exitCode === 0) {
            root.prevCompositorEffects = hyprDecor.stdout.trim() === "1";
        }

        // Notifications
        root.prevNotifications = Notifications.enabled;

        // Idle inhibitor
        const idle = CF.ProcessUtils.runCommand(["hyprctl", "getoption", "misc:disable_idle_inhibitor"]);
        if (idle.exitCode === 0) {
            root.prevIdleInhibitor = idle.stdout.trim() === "1";
        }

        // MangoHud
        root.prevMangoHud = CF.ProcessUtils.runCommand(["pidof", "mangohud"]).exitCode === 0;

        // Discord RPC
        root.prevDiscordRpc = CF.ProcessUtils.runCommand(["pidof", "discord-rpc"]).exitCode === 0;
    }

    function applyGameProfile() {
        // CPU Governor
        if (root.cpuGovernor) {
            const cpus = CF.ProcessUtils.runCommand(["ls", "/sys/devices/system/cpu/"]);
            if (cpus.exitCode === 0) {
                for (const cpu of cpus.stdout.trim().split("\n")) {
                    if (cpu.startsWith("cpu")) {
                        CF.ProcessUtils.runCommand(["bash", "-c", "echo " + root.cpuGovernor + " > /sys/devices/system/cpu/" + cpu + "/cpufreq/scaling_governor"]);
                    }
                }
            }
        }

        // GPU Profile (AMD)
        if (root.gpuPowerProfile === "high") {
            CF.ProcessUtils.runCommand(["bash", "-c", "echo high > /sys/class/drm/card0/device/power_dpm_force_performance_level 2>/dev/null"]);
        }

        // Disable compositor effects
        if (root.disableCompositorEffects) {
            Quickshell.execDetached(["hyprctl", "keyword", "decoration:blur:enabled", "0"]);
            Quickshell.execDetached(["hyprctl", "keyword", "decoration:shadow:enabled", "0"]);
            Quickshell.execDetached(["hyprctl", "keyword", "animations:enabled", "0"]);
        }

        // Mute notifications
        if (root.muteNotifications) {
            Notifications.enabled = false;
        }

        // Disable idle inhibitor
        if (root.disableIdleInhibitor) {
            Quickshell.execDetached(["hyprctl", "keyword", "misc:disable_idle_inhibitor", "1"]);
        }

        // Lower audio latency (PipeWire)
        if (root.lowerAudioLatency) {
            CF.ProcessUtils.runCommand(["pw-cli", "set-param", "0", "Props", '{ "api.alsa.period-size": 1024, "api.alsa.headroom": 4096 }']);
        }

        // Enable MangoHud
        if (root.enableMangoHud && !root.prevMangoHud) {
            Quickshell.execDetached(["mangohud", "--dlsym", "&"]);
        }

        // Discord RPC (if using a discord RPC client)
        if (root.enableDiscordRpc && !root.prevDiscordRpc) {
            // Would need specific discord rpc client
        }
    }

    function restoreState() {
        // CPU Governor
        for (const cpu of CF.ProcessUtils.runCommand(["ls", "/sys/devices/system/cpu/"]).stdout.trim().split("\n")) {
            if (cpu.startsWith("cpu")) {
                CF.ProcessUtils.runCommand(["bash", "-c", "echo " + root.prevCpuGovernor + " > /sys/devices/system/cpu/" + cpu + "/cpufreq/scaling_governor"]);
            }
        }

        // GPU Profile
        if (root.prevGpuProfile) {
            CF.ProcessUtils.runCommand(["bash", "-c", "echo " + root.prevGpuProfile + " > /sys/class/drm/card0/device/power_dpm_force_performance_level 2>/dev/null"]);
        }

        // Compositor effects
        if (root.prevCompositorEffects) {
            Quickshell.execDetached(["hyprctl", "keyword", "decoration:blur:enabled", "1"]);
            Quickshell.execDetached(["hyprctl", "keyword", "decoration:shadow:enabled", "1"]);
            Quickshell.execDetached(["hyprctl", "keyword", "animations:enabled", "1"]);
        }

        // Notifications
        Notifications.enabled = root.prevNotifications;

        // Idle inhibitor
        Quickshell.execDetached(["hyprctl", "keyword", "misc:disable_idle_inhibitor", root.prevIdleInhibitor ? "1" : "0"]);

        // MangoHud
        if (root.prevMangoHud && !root.enableMangoHud) {
            Quickshell.execDetached(["pkill", "mangohud"]);
        } else if (!root.prevMangoHud && root.enableMangoHud) {
            Quickshell.execDetached(["pkill", "mangohud"]);
        }

        // Audio latency - restore default
        CF.ProcessUtils.runCommand(["pw-cli", "set-param", "0", "Props", '{ "api.alsa.period-size": 2048, "api.alsa.headroom": 8192 }']);
    }

    function monitorGame() {
        if (!root.enabled || !root.gamePid) {
            root.disableGameMode();
            return;
        }

        // Check if process still exists
        const check = CF.ProcessUtils.runCommand(["ps", "-p", root.gamePid.toString()]);
        if (check.exitCode !== 0) {
            root.disableGameMode();
            return;
        }

        // Check if window still exists
        const hasWindow = HyprlandData.windowList.some(w => w.pid === root.gamePid);
        if (!hasWindow) {
            // Give some grace period
            root._noWindowCount = (root._noWindowCount || 0) + 1;
            if (root._noWindowCount > 3) {
                root.disableGameMode();
            }
        } else {
            root._noWindowCount = 0;
        }
    }

    function toggle() {
        if (root.enabled) {
            root.disableGameMode();
        } else {
            root.detectGame();
        }
    }

    // IPC for manual control
    IpcHandler {
        target: "gameMode"

        function enable(gameName) {
            root.enableGameMode(gameName || "Manual", 0);
        }

        function disable() {
            root.disableGameMode();
        }

        function toggle() {
            root.toggle();
        }

        function addGameProcess(process) {
            if (!root.gameProcesses.includes(process)) {
                root.gameProcesses.push(process);
            }
        }

        function addGameWindowClass(cls) {
            if (!root.gameWindowClasses.includes(cls)) {
                root.gameWindowClasses.push(cls);
            }
        }
    }

    GlobalShortcut {
        name: "gameModeToggle"
        description: "Toggle Game Mode"

        onPressed: root.toggle()
    }

    Component.onCompleted: {}
}
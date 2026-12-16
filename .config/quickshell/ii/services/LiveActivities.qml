pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.modules.common
import qs.modules.common.functions as CF

Singleton {
    id: root

    property int updateInterval: Config.options.liveActivities.updateInterval ?? 1000
    property bool enableMedia: Config.options.liveActivities.enableMedia ?? true
    property bool enableTimers: Config.options.liveActivities.enableTimers ?? true
    property bool enableDownloads: Config.options.liveActivities.enableDownloads ?? true
    property bool enableRecording: Config.options.liveActivities.enableRecording ?? true
    property bool enableCustom: Config.options.liveActivities.enableCustom ?? true

    property list<var> activities: []

    Timer {
        interval: root.updateInterval
        running: true
        repeat: true
        onTriggered: root.updateActivities()
    }

    // Activity types: "media", "timer", "download", "recording", "custom"
    // Each activity: { id, type, title, subtitle, progress, icon, expanded, actions, metadata }

    function updateActivities() {
        const newActivities = [];

        // Media (MPRIS)
        if (root.enableMedia && MprisController.activePlayer) {
            const player = MprisController.activePlayer;
            if (player.playbackStatus === "Playing" || player.playbackStatus === "Paused") {
                newActivities.push({
                    id: "media-" + player.identity,
                    type: "media",
                    title: player.metadata?.title || "Unknown",
                    subtitle: player.metadata?.artist || player.identity,
                    progress: player.position / Math.max(player.metadata?.length || 1, 1),
                    icon: "music_note",
                    expanded: false,
                    actions: [
                        { id: "prev", icon: "skip_previous", action: () => player.previous() },
                        { id: "play", icon: player.playbackStatus === "Playing" ? "pause" : "play_arrow", action: () => player.playPause() },
                        { id: "next", icon: "skip_next", action: () => player.next() }
                    ],
                    metadata: {
                        player: player.identity,
                        artUrl: player.metadata?.artUrl,
                        album: player.metadata?.album,
                        length: player.metadata?.length,
                        position: player.position
                    }
                });
            }
        }

        // Timers (from TimerService)
        if (root.enableTimers) {
            for (const timer of TimerService.activeTimers) {
                newActivities.push({
                    id: "timer-" + timer.id,
                    type: "timer",
                    title: timer.label || "Timer",
                    subtitle: root.formatTime(timer.remaining),
                    progress: timer.total > 0 ? 1 - timer.remaining / timer.total : 0,
                    icon: timer.running ? "timer" : "timer_off",
                    expanded: false,
                    actions: [
                        { id: "pause", icon: timer.running ? "pause" : "play_arrow", action: () => timer.toggle() },
                        { id: "reset", icon: "replay", action: () => timer.reset() },
                        { id: "cancel", icon: "close", action: () => TimerService.removeTimer(timer.id) }
                    ],
                    metadata: timer
                });
            }
        }

        // Downloads (monitor common download dirs)
        if (root.enableDownloads) {
            const downloads = root.scanDownloads();
            for (const dl of downloads) {
                newActivities.push({
                    id: "download-" + dl.path,
                    type: "download",
                    title: dl.name,
                    subtitle: root.formatBytes(dl.downloaded) + " / " + root.formatBytes(dl.total),
                    progress: dl.total > 0 ? dl.downloaded / dl.total : 0,
                    icon: "download",
                    expanded: false,
                    actions: [
                        { id: "open", icon: "folder_open", action: () => Quickshell.execDetached(["xdg-open", dl.dir]) },
                        { id: "cancel", icon: "cancel", action: () => { /* cancel logic */ } }
                    ],
                    metadata: dl
                });
            }
        }

        // Recording (screen recording)
        if (root.enableRecording) {
            const recording = root.checkRecording();
            if (recording.active) {
                newActivities.push({
                    id: "recording-screen",
                    type: "recording",
                    title: "Screen Recording",
                    subtitle: root.formatTime(recording.duration),
                    progress: 0, // Indeterminate
                    icon: "videocam",
                    expanded: false,
                    actions: [
                        { id: "stop", icon: "stop", action: () => ScreenRecord.stop() }
                    ],
                    metadata: recording
                });
            }
        }

        // Custom activities (from other services via IPC)
        if (root.enableCustom) {
            for (const custom of root.customActivities) {
                newActivities.push(custom);
            }
        }

        // Update list (preserve expanded state)
        const expandedIds = new Set(root.activities.filter(a => a.expanded).map(a => a.id));
        root.activities = newActivities.map(a => {
            const obj = {}
            for (const key in a) obj[key] = a[key]
            obj.expanded = expandedIds.has(a.id)
            return obj
        });
    }

    property list<var> customActivities: []

    function registerActivity(activity) {
        root.customActivities.push(activity);
        root.updateActivities();
    }

    function unregisterActivity(id) {
        root.customActivities = root.customActivities.filter(a => a.id !== id);
        root.updateActivities();
    }

    function updateActivity(id, updates) {
        const idx = root.customActivities.findIndex(a => a.id === id);
        if (idx !== -1) {
            const obj = {}
            for (const key in root.customActivities[idx]) obj[key] = root.customActivities[idx][key]
            for (const key in updates) obj[key] = updates[key]
            root.customActivities[idx] = obj
            root.updateActivities();
        }
    }

    function formatTime(seconds) {
        if (seconds < 0) return "∞";
        const h = Math.floor(seconds / 3600);
        const m = Math.floor((seconds % 3600) / 60);
        const s = Math.floor(seconds % 60);
        if (h > 0) return `${h}:${m.toString().padStart(2, '0')}:${s.toString().padStart(2, '0')}`;
        return `${m}:${s.toString().padStart(2, '0')}`;
    }

    function formatBytes(bytes) {
        if (bytes < 1024) return bytes + " B";
        if (bytes < 1024 * 1024) return (bytes / 1024).toFixed(1) + " KB";
        if (bytes < 1024 * 1024 * 1024) return (bytes / (1024 * 1024)).toFixed(1) + " MB";
        return (bytes / (1024 * 1024 * 1024)).toFixed(1) + " GB";
    }

    function scanDownloads() {
        const dirs = [
            CF.FileUtils.expandPath("~/Downloads"),
            CF.FileUtils.expandPath("~/Téléchargements"),
            CF.FileUtils.expandPath("~/Descargas")
        ];
        const downloads = [];
        for (const dir of dirs) {
            const ls = CF.ProcessUtils.runCommand(["find", dir, "-maxdepth", "1", "-name", "*.part", "-o", "-name", "*.crdownload", "-o", "-name", "*.tmp", "-o", "-name", "*.download"]);
            if (ls.exitCode === 0) {
                for (const file of ls.stdout.trim().split("\n")) {
                    if (!file) continue;
                    const stat = CF.ProcessUtils.runCommand(["stat", "-c", "%s", file]);
                    const total = CF.ProcessUtils.runCommand(["stat", "-c", "%s", file.replace(/\.(part|crdownload|tmp|download)$/, "")]);
                    if (stat.exitCode === 0) {
                        downloads.push({
                            path: file,
                            name: file.split("/").pop().replace(/\.(part|crdownload|tmp|download)$/, ""),
                            dir: dir,
                            downloaded: parseInt(stat.stdout.trim()),
                            total: total.exitCode === 0 ? parseInt(total.stdout.trim()) : 0
                        });
                    }
                }
            }
        }
        return downloads;
    }

    function checkRecording() {
        // Check if screen recording is active
        const pid = CF.ProcessUtils.runCommand(["pidof", "wf-recorder"]);
        if (pid.exitCode === 0 && pid.stdout.trim()) {
            return { active: true, pid: pid.stdout.trim(), duration: 0 }; // Duration would need tracking
        }
        return { active: false };
    }

    Component.onCompleted: root.updateActivities()
}
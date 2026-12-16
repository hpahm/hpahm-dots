pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.modules.common
import qs.modules.common.functions as CF

Singleton {
    id: root

    property list<var> windowRules: []
    property list<var> layouts: []
    property list<var> scratchpads: []
    property string hyprlandConfigPath: Config.options.windowManager.hyprlandConfigPath ?? CF.FileUtils.expandPath("~/.config/hypr/hyprland.conf")
    property bool autoApply: Config.options.windowManager.autoApply ?? false

    // Layout presets
    property var currentLayout: "default"
    property list<var> layoutPresets: [
        {
            id: "default",
            name: "Default",
            icon: "grid_view",
            description: "Standard tiling layout",
            gapsIn: 5,
            gapsOut: 10,
            borderSize: 2,
            rounding: 8
        },
        {
            id: "coding",
            name: "Coding",
            icon: "code",
            description: "Main editor + terminal + browser",
            gapsIn: 3,
            gapsOut: 5,
            borderSize: 1,
            rounding: 4,
            workspaceAssignments: {
                1: ["code", "vscode", "jetbrains"],
                2: ["terminal", "kitty", "alacritty"],
                3: ["browser", "firefox", "chrome"]
            }
        },
        {
            id: "media",
            name: "Media",
            icon: "tv",
            description: "Fullscreen media consumption",
            gapsIn: 0,
            gapsOut: 0,
            borderSize: 0,
            rounding: 0,
            workspaceAssignments: {
                1: ["mpv", "vlc", "spotify"],
                2: ["discord", "vesktop"]
            }
        },
        {
            id: "gaming",
            name: "Gaming",
            icon: "sports_esports",
            description: "Game + chat + monitoring",
            gapsIn: 0,
            gapsOut: 0,
            borderSize: 0,
            rounding: 0,
            workspaceAssignments: {
                1: ["steam", "lutris", "heroic"],
                2: ["discord", "vesktop"],
                3: ["obs", "mangohud"]
            }
        },
        {
            id: "meeting",
            name: "Meeting",
            icon: "videocam",
            description: "Video call + notes + browser",
            gapsIn: 5,
            gapsOut: 10,
            borderSize: 2,
            rounding: 8,
            workspaceAssignments: {
                1: ["zoom", "teams", "meet"],
                2: ["browser", "firefox", "chrome"],
                3: ["obsidian", "notion", "vscode"]
            }
        }
    ]

    function loadRules() {
        // Parse hyprland.conf for window rules
        const content = CF.FileUtils.readFile(root.hyprlandConfigPath);
        if (!content) return;

        const rules = [];
        const lines = content.split("\n");
        for (const line of lines) {
            const trimmed = line.trim();
            if (trimmed.startsWith("windowrule") || trimmed.startsWith("windowrulev2")) {
                rules.push({ raw: trimmed, parsed: root.parseRule(trimmed) });
            }
        }
        root.windowRules = rules;
    }

    function parseRule(rule) {
        // windowrule = <actions>, <matchers>
        // windowrulev2 = <actions>, <matchers>
        const match = rule.match(/^windowrulev?2?\s*=\s*(.+)$/);
        if (!match) return null;

        const parts = match[1].split(",");
        const actions = parts[0].trim().split(/\s+/);
        const matchers = parts.slice(1).join(",").trim();

        return {
            actions: actions,
            matchers: matchers,
            raw: rule
        };
    }

    function addRule(actions, matchers) {
        const rule = "windowrulev2 = " + actions.join(" ") + ", " + matchers;
        root.windowRules.push({ raw: rule, parsed: root.parseRule(rule) });
        root.saveRules();
    }

    function removeRule(index) {
        root.windowRules.splice(index, 1);
        root.saveRules();
    }

    function saveRules() {
        const content = CF.FileUtils.readFile(root.hyprlandConfigPath);
        if (!content) return;

        // Remove existing window rules
        let lines = content.split("\n");
        lines = lines.filter(l => !l.trim().startsWith("windowrule"));

        // Add new rules
        for (const rule of root.windowRules) {
            lines.push(rule.raw);
        }

        CF.FileUtils.writeFile(root.hyprlandConfigPath, lines.join("\n"));

        if (root.autoApply) {
            root.reloadHyprland();
        }
    }

    function reloadHyprland() {
        Quickshell.execDetached(["hyprctl", "reload"]);
    }

    function applyLayout(layoutId) {
        const layout = root.layoutPresets.find(l => l.id === layoutId);
        if (!layout) return;

        root.currentLayout = layoutId;

        // Apply gaps/borders
        Quickshell.execDetached(["hyprctl", "keyword", "general:gaps_in", layout.gapsIn.toString()]);
        Quickshell.execDetached(["hyprctl", "keyword", "general:gaps_out", layout.gapsOut.toString()]);
        Quickshell.execDetached(["hyprctl", "keyword", "general:border_size", layout.borderSize.toString()]);
        Quickshell.execDetached(["hyprctl", "keyword", "decoration:rounding", layout.rounding.toString()]);

        // Apply workspace assignments
        if (layout.workspaceAssignments) {
            for (const [ws, apps] of Object.entries(layout.workspaceAssignments)) {
                for (const app of apps) {
                    root.addRule(["movetoworkspace", ws], "class:.*" + app + ".*");
                }
            }
        }

        root.saveRules();
    }

    // Scratchpad management
    function addScratchpad(name, className, args) {
        const scratchpad = {
            name: name,
            class: className,
            args: args || "",
            visible: false
        };
        root.scratchpads.push(scratchpad);
        root.addRule(["scratchpad", "float", "size 80% 80%", "center"], "class:" + className);
        root.saveRules();
    }

    function removeScratchpad(name) {
        root.scratchpads = root.scratchpads.filter(s => s.name !== name);
        // Note: Would need to remove specific rule
        root.saveRules();
    }

    function toggleScratchpad(name) {
        const scratchpad = root.scratchpads.find(s => s.name === name);
        if (!scratchpad) return;

        Quickshell.execDetached(["hyprctl", "dispatch", "togglescratchpad", name]);
        scratchpad.visible = !scratchpad.visible;
    }

    function launchScratchpad(name) {
        const scratchpad = root.scratchpads.find(s => s.name === name);
        if (!scratchpad) return;

        Quickshell.execDetached([scratchpad.class + " " + scratchpad.args]);
    }

    // Window swallowing
    function enableSwallowing(enable) {
        if (enable) {
            root.addRule(["swallow", "regex:.*"], "class:.*");
        } else {
            // Remove swallow rules
            root.windowRules = root.windowRules.filter(r =>
                !r.parsed?.actions.includes("swallow")
            );
        }
        root.saveRules();
    }

    // Generate window rule for specific app
    function generateRuleForWindow(window) {
        return {
            class: window.class,
            title: window.title,
            suggestedRules: [
                { action: "float", matcher: "class:" + window.class, description: "Make floating" },
                { action: "tile", matcher: "class:" + window.class, description: "Force tiling" },
                { action: "movetoworkspace 2", matcher: "class:" + window.class, description: "Move to workspace 2" },
                { action: "size 50% 50%", matcher: "class:" + window.class, description: "Set size to 50%" },
                { action: "center", matcher: "class:" + window.class, description: "Center on screen" },
                { action: "pin", matcher: "class:" + window.class, description: "Pin (show on all workspaces)" },
                { action: "opacity 0.9", matcher: "class:" + window.class, description: "Set opacity" },
                { action: "blur", matcher: "class:" + window.class, description: "Enable blur" }
            ]
        };
    }

    // Get all windows for rule creation
    function getAllWindows() {
        return HyprlandData.windowList.map(w => ({
            address: w.address,
            class: w.class,
            title: w.title,
            workspace: w.workspace?.name || w.workspace?.id,
            floating: w.floating,
            pinned: w.pinned,
            fullscreen: w.fullscreen,
            size: { width: w.size?.width, height: w.size?.height },
            pos: { x: w.position?.x, y: w.position?.y }
        }));
    }

    // Export rules to file
    function exportRules(filePath) {
        const content = root.windowRules.map(r => r.raw).join("\n");
        CF.FileUtils.writeFile(filePath, content);
    }

    // Import rules from file
    function importRules(filePath) {
        const content = CF.FileUtils.readFile(filePath);
        if (!content) return;

        const rules = content.split("\n").filter(l => l.trim().startsWith("windowrule"));
        for (const rule of rules) {
            root.windowRules.push({ raw: rule, parsed: root.parseRule(rule) });
        }
        root.saveRules();
    }

    Component.onCompleted: root.loadRules()
}
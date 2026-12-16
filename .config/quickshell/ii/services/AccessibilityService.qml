pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.modules.common
import qs.modules.common.functions as CF

Singleton {
    id: root

    // Screen Reader (uses speech-dispatcher)
    property bool screenReaderEnabled: Config.options.accessibility.screenReaderEnabled ?? false
    property string screenReaderVoice: Config.options.accessibility.screenReaderVoice ?? "default"
    property real screenReaderRate: Config.options.accessibility.screenReaderRate ?? 1.0
    property real screenReaderPitch: Config.options.accessibility.screenReaderPitch ?? 1.0
    property real screenReaderVolume: Config.options.accessibility.screenReaderVolume ?? 1.0

    // Magnifier
    property bool magnifierEnabled: Config.options.accessibility.magnifierEnabled ?? false
    property real magnifierScale: Config.options.accessibility.magnifierScale ?? 2.0
    property bool magnifierFollowMouse: Config.options.accessibility.magnifierFollowMouse ?? true
    property bool magnifierFollowFocus: Config.options.accessibility.magnifierFollowFocus ?? true
    property bool magnifierSmooth: Config.options.accessibility.magnifierSmooth ?? true

    // High Contrast
    property bool highContrastEnabled: Config.options.accessibility.highContrastEnabled ?? false
    property string highContrastTheme: Config.options.accessibility.highContrastTheme ?? "auto" // "auto", "dark", "light"

    // Color Blindness
    property bool colorBlindEnabled: Config.options.accessibility.colorBlindEnabled ?? false
    property string colorBlindType: Config.options.accessibility.colorBlindType ?? "protanopia" // protanopia, deuteranopia, tritanopia, achromatopsia
    property real colorBlindStrength: Config.options.accessibility.colorBlindStrength ?? 1.0

    // Voice Commands (vosk/whisper.cpp)
    property bool voiceEnabled: Config.options.accessibility.voiceEnabled ?? false
    property string voiceModel: Config.options.accessibility.voiceModel ?? "vosk-small"
    property string voiceLanguage: Config.options.accessibility.voiceLanguage ?? "en-US"
    property real voiceThreshold: Config.options.accessibility.voiceThreshold ?? 0.5

    // Reduce Motion
    property bool reduceMotion: Config.options.accessibility.reduceMotion ?? false

    // Large Text
    property bool largeTextEnabled: Config.options.accessibility.largeTextEnabled ?? false
    property real textScaleFactor: Config.options.accessibility.textScaleFactor ?? 1.25

    // Sticky Keys
    property bool stickyKeys: Config.options.accessibility.stickyKeys ?? false

    // Slow Keys
    property bool slowKeys: Config.options.accessibility.slowKeys ?? false
    property int slowKeysDelay: Config.options.accessibility.slowKeysDelay ?? 500 // ms

    // Bounce Keys
    property bool bounceKeys: Config.options.accessibility.bounceKeys ?? false
    property int bounceKeysDelay: Config.options.accessibility.bounceKeysDelay ?? 500

    // Mouse Keys
    property bool mouseKeys: Config.options.accessibility.mouseKeys ?? false
    property int mouseKeysSpeed: Config.options.accessibility.mouseKeysSpeed ?? 10

    // Screen Flash (for audio alerts)
    property bool screenFlash: Config.options.accessibility.screenFlash ?? false

    // Speech Dispatcher process
    property var speechProc: null

    function toggleScreenReader() {
        root.screenReaderEnabled = !root.screenReaderEnabled;
        if (root.screenReaderEnabled) {
            root.startScreenReader();
            root.speak(Translation.tr("Screen reader enabled"));
        } else {
            root.stopScreenReader();
        }
    }

    function startScreenReader() {
        // Start speech-dispatcher if not running
        const status = CF.ProcessUtils.runCommand(["systemctl", "--user", "is-active", "speech-dispatcher"]);
        if (status.exitCode !== 0) {
            CF.ProcessUtils.runCommand(["systemctl", "--user", "start", "speech-dispatcher"]);
        }

        // Configure speech-dispatcher
        CF.ProcessUtils.runCommand(["spd-conf", "-u"]);
    }

    function stopScreenReader() {
        CF.ProcessUtils.runCommand(["systemctl", "--user", "stop", "speech-dispatcher"]);
    }

    function speak(text) {
        if (!root.screenReaderEnabled) return;
        CF.ProcessUtils.runCommand(["spd-say", "-r", (root.screenReaderRate * 100).toString(),
                                    "-p", (root.screenReaderPitch * 100).toString(),
                                    "-v", root.screenReaderVoice,
                                    text]);
    }

    function toggleMagnifier() {
        root.magnifierEnabled = !root.magnifierEnabled;
        root.applyMagnifier();
    }

    function applyMagnifier() {
        if (root.magnifierEnabled) {
            // Use Hyprland's magnifier or wlroots magnifier
            Quickshell.execDetached(["hyprctl", "keyword", "misc:enable_magnifier", "1"]);
            Quickshell.execDetached(["hyprctl", "keyword", "misc:magnifier_scale", root.magnifierScale.toString()]);
        } else {
            Quickshell.execDetached(["hyprctl", "keyword", "misc:enable_magnifier", "0"]);
        }
    }

    function toggleHighContrast() {
        root.highContrastEnabled = !root.highContrastEnabled;
        root.applyHighContrast();
    }

    function applyHighContrast() {
        if (root.highContrastEnabled) {
            // Apply high contrast via GTK/Qt theme or CSS
            Quickshell.execDetached(["gsettings", "set", "org.gnome.desktop.interface", "high-contrast", "true"]);
            // For Qt
            CF.ProcessUtils.runCommand(["bash", "-c", "echo 'QT_STYLE_OVERRIDE=highcontrast' >> ~/.profile"]);
        } else {
            Quickshell.execDetached(["gsettings", "set", "org.gnome.desktop.interface", "high-contrast", "false"]);
        }
        MaterialThemeLoader.reapplyTheme();
    }

    function toggleVoice() {
        root.voiceEnabled = !root.voiceEnabled;
        if (root.voiceEnabled) {
            root.startVoiceRecognition();
        } else {
            root.stopVoiceRecognition();
        }
    }

    function startVoiceRecognition() {
        // Start vosk/whisper.cpp server
        // This would typically run a local HTTP server for speech recognition
        const modelPath = CF.FileUtils.expandPath("~/.local/share/vosk/models/" + root.voiceModel);
        if (CF.FileUtils.exists(modelPath)) {
            root.speechProc = CF.ProcessUtils.runCommand(["vosk-server", "-m", modelPath, "-i", "0.0.0.0:2700"]);
        }
    }

    function stopVoiceRecognition() {
        if (root.speechProc) {
            root.speechProc.kill();
            root.speechProc = null;
        }
    }

    function toggleLargeText() {
        root.largeTextEnabled = !root.largeTextEnabled;
        root.applyTextScale();
    }

    function applyTextScale() {
        const scale = root.largeTextEnabled ? root.textScaleFactor : 1.0;
        // Apply to Qt
        Quickshell.execDetached(["gsettings", "set", "org.gnome.desktop.interface", "text-scaling-factor", scale.toString()]);
        // Apply to Quickshell via Appearance
        Appearance.font.pixelSize.normal = Math.round(Appearance.font.pixelSize.normal * scale);
        Appearance.font.pixelSize.small = Math.round(Appearance.font.pixelSize.small * scale);
        Appearance.font.pixelSize.title = Math.round(Appearance.font.pixelSize.title * scale);
        MaterialThemeLoader.reapplyTheme();
    }

    // Color blindness shader
    function getColorBlindShader() {
        const shaders = {
            protanopia: `
                mat3 protanopia = mat3(
                    0.567, 0.433, 0.000,
                    0.558, 0.442, 0.000,
                    0.000, 0.242, 0.758
                );
                return protanopia;
            `,
            deuteranopia: `
                mat3 deuteranopia = mat3(
                    0.625, 0.375, 0.000,
                    0.700, 0.300, 0.000,
                    0.000, 0.300, 0.700
                );
                return deuteranopia;
            `,
            tritanopia: `
                mat3 tritanopia = mat3(
                    0.950, 0.050, 0.000,
                    0.000, 0.433, 0.567,
                    0.000, 0.475, 0.525
                );
                return tritanopia;
            `,
            achromatopsia: `
                mat3 achromatopsia = mat3(
                    0.299, 0.587, 0.114,
                    0.299, 0.587, 0.114,
                    0.299, 0.587, 0.114
                );
                return achromatopsia;
            `
        };
        return shaders[root.colorBlindType] || shaders.protanopia;
    }

    // Apply color blindness filter (would need custom shader in Quickshell)
    function applyColorBlindFilter() {
        // This would be applied via a custom shader on the root window
        // or via a KWin/Hyprland shader effect
        console.log("[Accessibility] Color blind filter: " + root.colorBlindType);
    }

    function announce(text) {
        root.speak(text);
    }

    function announceWindow(window) {
        if (!root.screenReaderEnabled) return;
        root.speak(window.title + ", " + window.class);
    }

    function announceFocusChange(element) {
        if (!root.screenReaderEnabled) return;
        root.speak(element);
    }

    Component.onCompleted: {
        // Apply saved settings
        if (root.magnifierEnabled) root.applyMagnifier();
        if (root.highContrastEnabled) root.applyHighContrast();
        if (root.largeTextEnabled) root.applyTextScale();
        if (root.colorBlindEnabled) root.applyColorBlindFilter();
    }
}
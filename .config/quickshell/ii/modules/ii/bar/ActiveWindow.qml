import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Wayland
import Quickshell.Hyprland

Item {
    id: root
    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(root.QsWindow.window?.screen)
    readonly property Toplevel activeWindow: ToplevelManager.activeToplevel

    property bool focusingThisMonitor: HyprlandData.activeWorkspace?.monitor == monitor?.name
    property var biggestWindow: HyprlandData.biggestWindowForWorkspace(HyprlandData.monitors[root.monitor?.id]?.activeWorkspace.id)

    property color colAppId: Appearance.colors.colSubtext
    property color colTitle: Appearance.colors.colOnLayer0

    readonly property string rawAppClass: {
        if (root.focusingThisMonitor && root.activeWindow?.activated && root.biggestWindow) {
            return root.activeWindow?.appId ?? "";
        }
        return root.biggestWindow?.class ?? "";
    }

    readonly property bool hasWindow: rawAppClass !== ""
    readonly property string formattedAppName: formatAppName(rawAppClass)

    function formatAppName(rawClass) {
        const cleaned = (rawClass ?? "").trim();
        if (cleaned === "") return Translation.tr("Desktop");

        const lower = cleaned.toLowerCase();
        const knownMap = {
            "code": "Visual Studio Code",
            "code-url-handler": "Visual Studio Code",
            "google-chrome": "Google Chrome",
            "chromium": "Chromium",
            "microsoft-edge": "Microsoft Edge",
            "zen": "Zen Browser",
            "zen-browser": "Zen Browser",
            "obs": "OBS Studio",
            "com.obsproject.studio": "OBS Studio",
            "telegram-desktop": "Telegram",
            "org.telegram.desktop": "Telegram",
            "vesktop": "Vesktop"
        };
        if (knownMap[lower]) return knownMap[lower];

        // Extract last segment for reverse-DNS IDs (e.g. "org.kde.dolphin" -> "dolphin")
        const parts = cleaned.split(".");
        const base = parts.length > 1 ? parts[parts.length - 1] : cleaned;
        return base
            .replace(/[-_]+/g, " ")
            .replace(/\b\w/g, c => c.toUpperCase());
    }

    implicitWidth: rowLayout.implicitWidth
    implicitHeight: rowLayout.implicitHeight

    RowLayout {
        id: rowLayout
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: 6

        Item {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: 16
            implicitHeight: 16

            IconImage {
                id: appIconImg
                anchors.fill: parent
                visible: root.hasWindow
                implicitSize: 16
                asynchronous: true
                source: Quickshell.iconPath(AppSearch.guessIcon(root.rawAppClass), "application-x-executable")
            }

            MaterialSymbol {
                anchors.centerIn: parent
                visible: !root.hasWindow
                fill: 1
                text: "desktop_windows"
                iconSize: 15
                color: root.colTitle
            }
        }

        StyledText {
            Layout.alignment: Qt.AlignVCenter
            Layout.fillWidth: true
            Layout.maximumWidth: 180
            font.pixelSize: 13
            font.weight: Font.Medium
            color: root.colTitle
            elide: Text.ElideRight
            maximumLineCount: 1
            text: root.formattedAppName
        }
    }
}

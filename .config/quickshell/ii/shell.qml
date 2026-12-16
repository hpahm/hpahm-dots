//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic
//@ pragma Env QT_QUICK_FLICKABLE_WHEEL_DECELERATION=10000
//@ pragma Env QT_QPA_PLATFORM=wayland
//@ pragma Env XDG_CURRENT_DESKTOP=Hyprland
//@ pragma Env XDG_SESSION_DESKTOP=Hyprland
//@ pragma Env QT_WAYLAND_DISABLE_WINDOWDECORATION=1
//@ pragma Env KDE_FULL_SESSION=false
//@ pragma Env DESKTOP_SESSION=Hyprland
//@ pragma Env QT_AUTO_SCREEN_SCALE_FACTOR=0

// Remove two slashes below and adjust the value to change the UI scale
////@ pragma Env QT_SCALE_FACTOR=1

import "modules/common"
import "services"
import "panelFamilies"

import QtQuick
import QtQuick.Window
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

ShellRoot {
    id: root

    // Stuff for every panel family
    ReloadPopup {}

    Component.onCompleted: {
        MaterialThemeLoader.reapplyTheme()
        Hyprsunset.load()
        FirstRunExperience.load()
        ConflictKiller.load()
        Cliphist.refresh()
        Wallpapers.load()
        Updates.load()
    }


    // Panel families
    property list<string> families: ["ii", "waffle"]
    function cyclePanelFamily() {
        const currentIndex = families.indexOf(Config.options.panelFamily)
        const nextIndex = (currentIndex + 1) % families.length
        Config.options.panelFamily = families[nextIndex]
    }

    component PanelFamilyLoader: LazyLoader {
        required property string identifier
        property bool extraCondition: true
        active: Config.ready && Config.options.panelFamily === identifier && extraCondition
    }
    
    PanelFamilyLoader {
        identifier: "ii"
        component: IllogicalImpulseFamily {}
    }

    PanelFamilyLoader {
        identifier: "waffle"
        component: WaffleFamily {}
    }


    // Shortcuts
    IpcHandler {
        target: "panelFamily"

        function cycle(): void {
            root.cyclePanelFamily()
        }
    }

    GlobalShortcut {
        name: "panelFamilyCycle"
        description: "Cycles panel family"

        onPressed: root.cyclePanelFamily()
    }

    // New feature panel shortcuts
    GlobalShortcut {
        name: "accessibilityToggle"
        description: "Toggle accessibility panel"
        onPressed: GlobalStates.accessibilityOpen = !GlobalStates.accessibilityOpen
    }
    GlobalShortcut {
        name: "resourceDashboardToggle"
        description: "Toggle resource dashboard"
        onPressed: GlobalStates.resourceDashboardOpen = !GlobalStates.resourceDashboardOpen
    }
    GlobalShortcut {
        name: "windowManagerToggle"
        description: "Toggle window manager"
        onPressed: GlobalStates.windowManagerOpen = !GlobalStates.windowManagerOpen
    }
    GlobalShortcut {
        name: "dotfilesSyncToggle"
        description: "Toggle dotfiles sync"
        onPressed: GlobalStates.dotfilesSyncOpen = !GlobalStates.dotfilesSyncOpen
    }
    GlobalShortcut {
        name: "gameModeToggle"
        description: "Toggle game mode"
        onPressed: GlobalStates.gameModeOpen = !GlobalStates.gameModeOpen
    }
    GlobalShortcut {
        name: "liveActivitiesToggle"
        description: "Toggle live activities"
        onPressed: GlobalStates.liveActivitiesOpen = !GlobalStates.liveActivitiesOpen
    }
}


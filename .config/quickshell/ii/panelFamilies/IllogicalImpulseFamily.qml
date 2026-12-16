import QtQuick
import Quickshell

import qs.modules.common
import qs.modules.ii.background
import qs.modules.ii.bar
import qs.modules.ii.cheatsheet
import qs.modules.ii.dock
import qs.modules.ii.lock
import qs.modules.ii.mediaControls
import qs.modules.ii.notificationPopup
import qs.modules.ii.onScreenDisplay
import qs.modules.ii.onScreenKeyboard
import qs.modules.ii.overview
import qs.modules.ii.polkit
import qs.modules.ii.regionSelector
import qs.modules.ii.screenCorners
import qs.modules.ii.screenTranslator
import qs.modules.ii.sessionScreen
import qs.modules.ii.sidebarLeft
import qs.modules.ii.sidebarRight
import qs.modules.ii.overlay
import qs.modules.ii.verticalBar
import qs.modules.ii.wallpaperSelector
import qs.modules.ii.accessibility
import qs.modules.ii.resourceDashboard
import qs.modules.ii.windowManager
import qs.modules.ii.dotfilesSync
import qs.modules.ii.gameMode
import qs.modules.ii.liveActivities

Scope {
    PanelLoader { extraCondition: !Config.options.bar.vertical; component: Bar {} }
    PanelLoader { component: Background {} }
    PanelLoader { component: Cheatsheet {} }
    PanelLoader { extraCondition: Config.options.dock.enable; component: Dock {} }
    PanelLoader { component: Lock {} }
    PanelLoader { component: MediaControls {} }
    // PanelLoader { component: NotificationPopup {} } // Disabled in favor of DynamicIsland notifications
    // PanelLoader { component: OnScreenDisplay {} } // Disabled in favor of DynamicIsland OSD
    PanelLoader { component: OnScreenKeyboard {} }
    PanelLoader { component: Overlay {} }
    PanelLoader { component: Overview {} }
    PanelLoader { component: Polkit {} }
    PanelLoader { component: RegionSelector {} }
    PanelLoader { component: ScreenCorners {} }
    PanelLoader { component: ScreenTranslator {} }
    PanelLoader { component: SessionScreen {} }
    PanelLoader { component: SidebarLeft {} }
    PanelLoader { component: SidebarRight {} }
    PanelLoader { extraCondition: Config.options.bar.vertical; component: VerticalBar {} }
    PanelLoader { component: WallpaperSelector {} }

    // New feature panels
    PanelLoader { extraCondition: Config.options.accessibility.screenReaderEnabled || Config.options.accessibility.magnifierEnabled || Config.options.accessibility.highContrastEnabled; component: Accessibility {} }
    // PanelLoader { extraCondition: true; component: ResourceDashboard {} }  // TODO: Fix Component syntax
    // PanelLoader { extraCondition: true; component: WindowManager {} }  // TODO: Fix Component syntax
    // PanelLoader { extraCondition: true; component: DotfilesSync {} }  // TODO: Fix Component syntax
    // PanelLoader { extraCondition: Config.options.gameMode.autoEnable; component: GameMode {} }  // TODO: Fix Component syntax
    // PanelLoader { extraCondition: Config.options.liveActivities.enableMedia || Config.options.liveActivities.enableTimers; component: LiveActivities {} }  // TODO: Fix Component syntax
}

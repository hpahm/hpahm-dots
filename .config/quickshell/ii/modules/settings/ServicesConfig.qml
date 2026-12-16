import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets

ContentPage {
    forceWidth: true

    ContentSection {
        icon: "security"
        title: Translation.tr("KDE6 Compatibility")

        ConfigSwitch {
            text: Translation.tr("Enable System Tray (StatusNotifier)")
            checked: Config.options.tray.enable
            onCheckedChanged: {
                Config.options.tray.enable = checked;
            }
            StyledToolTip {
                text: Translation.tr("Disable if experiencing crashes with KDE6 system tray apps")
            }
        }

        ConfigSwitch {
            text: Translation.tr("Enable Notification Daemon")
            checked: Config.options.notifications.enable
            onCheckedChanged: {
                Config.options.notifications.enable = checked;
            }
            StyledToolTip {
                text: Translation.tr("Disable if using KDE's notification daemon instead")
            }
        }

        ConfigSwitch {
            text: Translation.tr("Enable Polkit Agent")
            checked: Config.options.polkit.enable
            onCheckedChanged: {
                Config.options.polkit.enable = checked;
            }
            StyledToolTip {
                text: Translation.tr("Disable if using KDE's polkit agent (kde-polkit-agent)")
            }
        }
    }

    ContentSection {
        icon: "dashboard"
        title: Translation.tr("Resource Dashboard")

        ConfigSpinBox {
            icon: "av_timer"
            text: Translation.tr("Update interval (ms)")
            value: Config.options.resourcesExt.updateInterval
            from: 500
            to: 10000
            stepSize: 500
            onValueChanged: Config.options.resourcesExt.updateInterval = value
        }

        ConfigSwitch {
            text: Translation.tr("Enable GPU monitoring")
            checked: Config.options.resourcesExt.enableGpu
            onCheckedChanged: Config.options.resourcesExt.enableGpu = checked
        }

        ConfigSwitch {
            text: Translation.tr("Enable Disk I/O monitoring")
            checked: Config.options.resourcesExt.enableDisk
            onCheckedChanged: Config.options.resourcesExt.enableDisk = checked
        }

        ConfigSwitch {
            text: Translation.tr("Enable Network monitoring")
            checked: Config.options.resourcesExt.enableNetwork
            onCheckedChanged: Config.options.resourcesExt.enableNetwork = checked
        }

        ConfigSwitch {
            text: Translation.tr("Enable Thermal monitoring")
            checked: Config.options.resourcesExt.enableThermal
            onCheckedChanged: Config.options.resourcesExt.enableThermal = checked
        }

        ConfigSpinBox {
            icon: "history"
            text: Translation.tr("History length")
            value: Config.options.resourcesExt.historyLength
            from: 30
            to: 300
            stepSize: 10
            onValueChanged: Config.options.resourcesExt.historyLength = value
        }
    }

    ContentSection {
        icon: "dynamic_feed"
        title: Translation.tr("Live Activities")

        ConfigSwitch {
            text: Translation.tr("Media Players (MPRIS)")
            checked: Config.options.liveActivities.enableMedia
            onCheckedChanged: Config.options.liveActivities.enableMedia = checked
        }

        ConfigSwitch {
            text: Translation.tr("Timers")
            checked: Config.options.liveActivities.enableTimers
            onCheckedChanged: Config.options.liveActivities.enableTimers = checked
        }

        ConfigSwitch {
            text: Translation.tr("Downloads")
            checked: Config.options.liveActivities.enableDownloads
            onCheckedChanged: Config.options.liveActivities.enableDownloads = checked
        }

        ConfigSwitch {
            text: Translation.tr("Screen Recording")
            checked: Config.options.liveActivities.enableRecording
            onCheckedChanged: Config.options.liveActivities.enableRecording = checked
        }

        ConfigSpinBox {
            icon: "av_timer"
            text: Translation.tr("Update interval (ms)")
            value: Config.options.liveActivities.updateInterval
            from: 500
            to: 5000
            stepSize: 500
            onValueChanged: Config.options.liveActivities.updateInterval = value
        }
    }

    ContentSection {
        icon: "folder_git"
        title: Translation.tr("Dotfiles Sync")

        MaterialTextArea {
            Layout.fillWidth: true
            placeholderText: Translation.tr("Repository path")
            text: Config.options.dotfilesSync.repoPath
            wrapMode: TextEdit.Wrap
            onTextChanged: Config.options.dotfilesSync.repoPath = text
        }

        ConfigSelectionArray {
            currentValue: Config.options.dotfilesSync.method
            onSelected: val => Config.options.dotfilesSync.method = val
            options: [
                { displayName: "GNU Stow", value: "stow" },
                { displayName: "Chezmoi", value: "chezmoi" },
                { displayName: "Git Bare", value: "git-bare" },
                { displayName: "Symlink Script", value: "symlink" }
            ]
        }

        ConfigSwitch {
            text: Translation.tr("Auto-commit changes")
            checked: Config.options.dotfilesSync.autoCommit
            onCheckedChanged: Config.options.dotfilesSync.autoCommit = checked
        }

        ConfigSpinBox {
            icon: "av_timer"
            text: Translation.tr("Auto-commit interval (seconds)")
            value: Config.options.dotfilesSync.autoCommitInterval
            from: 60
            to: 3600
            stepSize: 60
            onValueChanged: Config.options.dotfilesSync.autoCommitInterval = value
        }

        ConfigSwitch {
            text: Translation.tr("Auto-push after commit")
            checked: Config.options.dotfilesSync.autoPush
            onCheckedChanged: Config.options.dotfilesSync.autoPush = checked
        }

        ConfigSwitch {
            text: Translation.tr("Encrypt secrets")
            checked: Config.options.dotfilesSync.useSecrets
            onCheckedChanged: Config.options.dotfilesSync.useSecrets = checked
        }
    }

    ContentSection {
        icon: "window"
        title: Translation.tr("Window Manager")

        MaterialTextArea {
            Layout.fillWidth: true
            placeholderText: Translation.tr("Hyprland config path")
            text: Config.options.windowManager.hyprlandConfigPath
            wrapMode: TextEdit.Wrap
            onTextChanged: Config.options.windowManager.hyprlandConfigPath = text
        }

        ConfigSwitch {
            text: Translation.tr("Auto-apply rules on change")
            checked: Config.options.windowManager.autoApply
            onCheckedChanged: Config.options.windowManager.autoApply = checked
        }

        ConfigSwitch {
            text: Translation.tr("Enable window swallowing")
            checked: Config.options.windowManager.swallowing
            onCheckedChanged: Config.options.windowManager.swallowing = checked
        }
    }

    ContentSection {
        icon: "sports_esports"
        title: Translation.tr("Game Mode")

        ConfigSwitch {
            text: Translation.tr("Auto-enable on game launch")
            checked: Config.options.gameMode.autoEnable
            onCheckedChanged: Config.options.gameMode.autoEnable = checked
        }

        ConfigSwitch {
            text: Translation.tr("Disable compositor effects")
            checked: Config.options.gameMode.disableCompositorEffects
            onCheckedChanged: Config.options.gameMode.disableCompositorEffects = checked
        }

        ConfigSwitch {
            text: Translation.tr("Mute notifications")
            checked: Config.options.gameMode.muteNotifications
            onCheckedChanged: Config.options.gameMode.muteNotifications = checked
        }

        ConfigSwitch {
            text: Translation.tr("Enable MangoHud")
            checked: Config.options.gameMode.enableMangoHud
            onCheckedChanged: Config.options.gameMode.enableMangoHud = checked
        }

        ConfigSwitch {
            text: Translation.tr("Lower audio latency")
            checked: Config.options.gameMode.lowerAudioLatency
            onCheckedChanged: Config.options.gameMode.lowerAudioLatency = checked
        }

        ConfigSelectionArray {
            currentValue: Config.options.gameMode.cpuGovernor
            onSelected: val => Config.options.gameMode.cpuGovernor = val
            options: [
                { displayName: "Performance", value: "performance" },
                { displayName: "Powersave", value: "powersave" },
                { displayName: "On Demand", value: "ondemand" },
                { displayName: "Conservative", value: "conservative" },
                { displayName: "Schedutil", value: "schedutil" }
            ]
        }
    }

    ContentSection {
        icon: "accessibility"
        title: Translation.tr("Accessibility")

        ConfigSwitch {
            text: Translation.tr("Screen Reader")
            checked: Config.options.accessibility.screenReaderEnabled
            onCheckedChanged: Config.options.accessibility.screenReaderEnabled = checked
        }

        ConfigSwitch {
            text: Translation.tr("Magnifier")
            checked: Config.options.accessibility.magnifierEnabled
            onCheckedChanged: Config.options.accessibility.magnifierEnabled = checked
        }

        ConfigSpinBox {
            icon: "zoom_in"
            text: Translation.tr("Magnifier scale")
            value: Math.round(Config.options.accessibility.magnifierScale * 10)
            from: 10
            to: 50
            stepSize: 5
            onValueChanged: Config.options.accessibility.magnifierScale = value / 10
        }

        ConfigSwitch {
            text: Translation.tr("High Contrast")
            checked: Config.options.accessibility.highContrastEnabled
            onCheckedChanged: Config.options.accessibility.highContrastEnabled = checked
        }

        ConfigSwitch {
            text: Translation.tr("Color Blindness Filter")
            checked: Config.options.accessibility.colorBlindEnabled
            onCheckedChanged: Config.options.accessibility.colorBlindEnabled = checked
        }

        ConfigSelectionArray {
            currentValue: Config.options.accessibility.colorBlindType
            onSelected: val => Config.options.accessibility.colorBlindType = val
            options: [
                { displayName: "Protanopia (Red-blind)", value: "protanopia" },
                { displayName: "Deuteranopia (Green-blind)", value: "deuteranopia" },
                { displayName: "Tritanopia (Blue-blind)", value: "tritanopia" },
                { displayName: "Achromatopsia (Monochrome)", value: "achromatopsia" }
            ]
        }

        ConfigSwitch {
            text: Translation.tr("Voice Commands")
            checked: Config.options.accessibility.voiceEnabled
            onCheckedChanged: Config.options.accessibility.voiceEnabled = checked
        }

        ConfigSwitch {
            text: Translation.tr("Reduce Motion")
            checked: Config.options.accessibility.reduceMotion
            onCheckedChanged: Config.options.accessibility.reduceMotion = checked
        }

        ConfigSwitch {
            text: Translation.tr("Large Text")
            checked: Config.options.accessibility.largeTextEnabled
            onCheckedChanged: Config.options.accessibility.largeTextEnabled = checked
        }

        ConfigSpinBox {
            icon: "format_size"
            text: Translation.tr("Text scale factor")
            value: Math.round(Config.options.accessibility.textScaleFactor * 100)
            from: 100
            to: 200
            stepSize: 10
            onValueChanged: Config.options.accessibility.textScaleFactor = value / 100
        }
    }

    ContentSection {
        icon: "neurology"
        title: Translation.tr("AI")

        MaterialTextArea {
            Layout.fillWidth: true
            placeholderText: Translation.tr("System prompt")
            text: Config.options.ai.systemPrompt
            wrapMode: TextEdit.Wrap
            onTextChanged: {
                Qt.callLater(() => {
                    Config.options.ai.systemPrompt = text;
                });
            }
        }
    }

    ContentSection {
        icon: "music_cast"
        title: Translation.tr("Music Recognition")

        ConfigSpinBox {
            icon: "timer_off"
            text: Translation.tr("Total duration timeout (s)")
            value: Config.options.musicRecognition.timeout
            from: 10
            to: 100
            stepSize: 2
            onValueChanged: {
                Config.options.musicRecognition.timeout = value;
            }
        }
        ConfigSpinBox {
            icon: "av_timer"
            text: Translation.tr("Polling interval (s)")
            value: Config.options.musicRecognition.interval
            from: 2
            to: 10
            stepSize: 1
            onValueChanged: {
                Config.options.musicRecognition.interval = value;
            }
        }
    }

    ContentSection {
        icon: "cell_tower"
        title: Translation.tr("Networking")

        MaterialTextArea {
            Layout.fillWidth: true
            placeholderText: Translation.tr("User agent (for services that require it)")
            text: Config.options.networking.userAgent
            wrapMode: TextEdit.Wrap
            onTextChanged: {
                Config.options.networking.userAgent = text;
            }
        }
    }

    ContentSection {
        icon: "memory"
        title: Translation.tr("Resources")

        ConfigSpinBox {
            icon: "av_timer"
            text: Translation.tr("Polling interval (ms)")
            value: Config.options.resources.updateInterval
            from: 100
            to: 10000
            stepSize: 100
            onValueChanged: {
                Config.options.resources.updateInterval = value;
            }
        }
        
    }

    ContentSection {
        icon: "file_open"
        title: Translation.tr("Save paths")

        MaterialTextArea {
            Layout.fillWidth: true
            placeholderText: Translation.tr("Video Recording Path")
            text: Config.options.screenRecord.savePath
            wrapMode: TextEdit.Wrap
            onTextChanged: {
                Config.options.screenRecord.savePath = text;
            }
        }
        
        MaterialTextArea {
            Layout.fillWidth: true
            placeholderText: Translation.tr("Screenshot Path (leave empty to just copy)")
            text: Config.options.screenSnip.savePath
            wrapMode: TextEdit.Wrap
            onTextChanged: {
                Config.options.screenSnip.savePath = text;
            }
        }
    }

    ContentSection {
        icon: "search"
        title: Translation.tr("Search")

        ConfigSwitch {
            text: Translation.tr("Use Levenshtein distance-based algorithm instead of fuzzy")
            checked: Config.options.search.sloppy
            onCheckedChanged: {
                Config.options.search.sloppy = checked;
            }
            StyledToolTip {
                text: Translation.tr("Could be better if you make a ton of typos,\nbut results can be weird and might not work with acronyms\n(e.g. \"GIMP\" might not give you the paint program)")
            }
        }

        ContentSubsection {
            title: Translation.tr("Prefixes")
            ConfigRow {
                uniform: true
                MaterialTextArea {
                    Layout.fillWidth: true
                    placeholderText: Translation.tr("Action")
                    text: Config.options.search.prefix.action
                    wrapMode: TextEdit.Wrap
                    onTextChanged: {
                        Config.options.search.prefix.action = text;
                    }
                }
                MaterialTextArea {
                    Layout.fillWidth: true
                    placeholderText: Translation.tr("Clipboard")
                    text: Config.options.search.prefix.clipboard
                    wrapMode: TextEdit.Wrap
                    onTextChanged: {
                        Config.options.search.prefix.clipboard = text;
                    }
                }
                MaterialTextArea {
                    Layout.fillWidth: true
                    placeholderText: Translation.tr("Emojis")
                    text: Config.options.search.prefix.emojis
                    wrapMode: TextEdit.Wrap
                    onTextChanged: {
                        Config.options.search.prefix.emojis = text;
                    }
                }
            }

            ConfigRow {
                uniform: true
                MaterialTextArea {
                    Layout.fillWidth: true
                    placeholderText: Translation.tr("Math")
                    text: Config.options.search.prefix.math
                    wrapMode: TextEdit.Wrap
                    onTextChanged: {
                        Config.options.search.prefix.math = text;
                    }
                }
                MaterialTextArea {
                    Layout.fillWidth: true
                    placeholderText: Translation.tr("Shell command")
                    text: Config.options.search.prefix.shellCommand
                    wrapMode: TextEdit.Wrap
                    onTextChanged: {
                        Config.options.search.prefix.shellCommand = text;
                    }
                }
                MaterialTextArea {
                    Layout.fillWidth: true
                    placeholderText: Translation.tr("Web search")
                    text: Config.options.search.prefix.webSearch
                    wrapMode: TextEdit.Wrap
                    onTextChanged: {
                        Config.options.search.prefix.webSearch = text;
                    }
                }
            }
        }
        ContentSubsection {
            title: Translation.tr("Web search")
            MaterialTextArea {
                Layout.fillWidth: true
                placeholderText: Translation.tr("Base URL")
                text: Config.options.search.engineBaseUrl
                wrapMode: TextEdit.Wrap
                onTextChanged: {
                    Config.options.search.engineBaseUrl = text;
                }
            }
        }
    }

    // There's no update indicator in ii for now so we shouldn't show this yet
    // ContentSection {
    //     icon: "deployed_code_update"
    //     title: Translation.tr("System updates (Arch only)")

    //     ConfigSwitch {
    //         text: Translation.tr("Enable update checks")
    //         checked: Config.options.updates.enableCheck
    //         onCheckedChanged: {
    //             Config.options.updates.enableCheck = checked;
    //         }
    //     }

    //     ConfigSpinBox {
    //         icon: "av_timer"
    //         text: Translation.tr("Check interval (mins)")
    //         value: Config.options.updates.checkInterval
    //         from: 60
    //         to: 1440
    //         stepSize: 60
    //         onValueChanged: {
    //             Config.options.updates.checkInterval = value;
    //         }
    //     }
    // }

    ContentSection {
        icon: "weather_mix"
        title: Translation.tr("Weather")
        ConfigRow {
            ConfigSwitch {
                buttonIcon: "assistant_navigation"
                text: Translation.tr("Enable GPS based location")
                checked: Config.options.bar.weather.enableGPS
                onCheckedChanged: {
                    Config.options.bar.weather.enableGPS = checked;
                }
            }
            ConfigSwitch {
                buttonIcon: "thermometer"
                text: Translation.tr("Fahrenheit unit")
                checked: Config.options.bar.weather.useUSCS
                onCheckedChanged: {
                    Config.options.bar.weather.useUSCS = checked;
                }
                StyledToolTip {
                    text: Translation.tr("It may take a few seconds to update")
                }
            }
        }
        
        MaterialTextArea {
            Layout.fillWidth: true
            placeholderText: Translation.tr("City name")
            text: Config.options.bar.weather.city
            wrapMode: TextEdit.Wrap
            onTextChanged: {
                Config.options.bar.weather.city = text;
            }
        }
        ConfigSpinBox {
            icon: "av_timer"
            text: Translation.tr("Polling interval (m)")
            value: Config.options.bar.weather.fetchInterval
            from: 5
            to: 50
            stepSize: 5
            onValueChanged: {
                Config.options.bar.weather.fetchInterval = value;
            }
        }
    }
}

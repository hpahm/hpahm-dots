import qs
import qs.services
import qs.modules.common
import QtQuick
import QtQuick.Layouts
import Quickshell

Rectangle {
    id: root

    property var screen: root.QsWindow.window?.screen
    property var brightnessMonitor: Brightness.getMonitorForScreen(screen)

    implicitWidth: contentCol.implicitWidth + 24
    implicitHeight: contentCol.implicitHeight + 22
    radius: 18
    color: Qt.rgba(1, 1, 1, 0.07)
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.11)

    ColumnLayout {
        id: contentCol
        anchors {
            fill: parent
            margins: 12
        }
        spacing: 10

        Loader {
            Layout.fillWidth: true
            visible: active
            active: Config.options.sidebar.quickSliders.showBrightness
            sourceComponent: MacCapsuleSlider {
                labelText: Translation.tr("Display")
                iconName: "light_mode"
                value: root.brightnessMonitor?.brightness ?? 0
                onMoved: newValue => {
                    if (!root.brightnessMonitor) return;
                    root.brightnessMonitor.setBrightness(newValue);
                }
            }
        }

        Loader {
            Layout.fillWidth: true
            visible: active
            active: Config.options.sidebar.quickSliders.showVolume
            sourceComponent: MacCapsuleSlider {
                labelText: Translation.tr("Sound")
                iconName: (Audio.sink?.audio?.muted ?? false) ? "volume_off" : "volume_up"
                value: Audio.sink?.audio?.volume ?? 0
                onMoved: newValue => {
                    if (Audio.sink?.audio) Audio.sink.audio.volume = newValue;
                }
            }
        }

        Loader {
            Layout.fillWidth: true
            visible: active
            active: Config.options.sidebar.quickSliders.showMic
            sourceComponent: MacCapsuleSlider {
                labelText: Translation.tr("Microphone")
                iconName: (Audio.source?.audio?.muted ?? false) ? "mic_off" : "mic"
                value: Audio.source?.audio?.volume ?? 0
                onMoved: newValue => {
                    if (Audio.source?.audio) Audio.source.audio.volume = newValue;
                }
            }
        }
    }
}

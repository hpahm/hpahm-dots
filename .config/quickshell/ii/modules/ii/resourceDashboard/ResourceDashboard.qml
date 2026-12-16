import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.widgets.widgetCanvas
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Charts
import Quickshell
import Quickshell.Hyprland

Scope {
    id: scope

    PanelWindow {
        id: panelWindow
        visible: GlobalStates.resourceDashboardOpen

        WlrLayershell.namespace: "quickshell:resourceDashboard"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: GlobalStates.resourceDashboardOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        color: "transparent"

        anchors.fill: parent

        Connections {
            target: GlobalStates
            function onResourceDashboardOpenChanged() {
                if (GlobalStates.resourceDashboardOpen) {
                    GlobalFocusGrab.addDismissable(panelWindow);
                } else {
                    GlobalFocusGrab.dismiss();
                }
            }
        }

        Column {
            anchors {
                horizontalCenter: parent.horizontalCenter
                top: parent.top
                topMargin: Appearance.sizes.screenRounding + 20
            }
            spacing: 16

            // Header
            Row {
                spacing: 12
                StyledText {
                    text: Translation.tr("System Resources")
                    font.pixelSize: Appearance.font.pixelSize.title
                    font.bold: true
                    color: Appearance.m3colors.m3onSurface
                }
                StyledText {
                    text: Translation.tr("Live Monitoring")
                    font.pixelSize: Appearance.font.pixelSize.small
                    color: Appearance.m3colors.m3primary
                }
            }

            // CPU Section
            ResourceSection {
                id: cpuSection
                title: Translation.tr("CPU")
                icon: "memory"
                visible: true

                Column {
                    spacing: 8

                    // Overall usage
                    ResourceGauge {
                        label: Translation.tr("Total Usage")
                        value: ResourcesExt.cpuUsage
                        maxValue: 1.0
                        color: Appearance.m3colors.m3primary
                        format: (v) => (v * 100).toFixed(1) + "%"
                    }

                    // Per-core bars
                    RowLayout {
                        Layout.fillWidth: true
                        Repeater {
                            model: ResourcesExt.cpuPerCore
                            delegate: ResourceMiniBar {
                                label: "Core " + index
                                value: modelData
                                maxValue: 1.0
                            }
                        }
                    }

                    // History chart
                    ResourceChart {
                        title: Translation.tr("History (2 min)")
                        data: ResourcesExt.cpuHistory
                        color: Appearance.m3colors.m3primary
                        maxValue: 1.0
                    }

                    // Details
                    ResourceDetailRow {
                        label: Translation.tr("Temperature")
                        value: ResourcesExt.cpuTemp.toFixed(1) + "°C"
                        icon: "thermostat"
                    }
                    ResourceDetailRow {
                        label: Translation.tr("Frequency")
                        value: ResourcesExt.cpuFreq.toFixed(0) + " MHz"
                        icon: "speed"
                    }
                    ResourceDetailRow {
                        label: Translation.tr("Governor")
                        value: ResourcesExt.cpuGovernor
                        icon: "tune"
                    }
                }
            }

            // Memory Section
            ResourceSection {
                id: memSection
                title: Translation.tr("Memory")
                icon: "storage"

                Column {
                    spacing: 8

                    ResourceGauge {
                        label: Translation.tr("RAM Usage")
                        value: ResourcesExt.memUsage
                        maxValue: 1.0
                        color: Appearance.m3colors.m3secondary
                        format: (v) => (v * 100).toFixed(1) + "%"
                    }

                    ResourceGauge {
                        label: Translation.tr("Swap Usage")
                        value: ResourcesExt.swapUsage
                        maxValue: 1.0
                        color: Appearance.m3colors.m3tertiary
                        format: (v) => (v * 100).toFixed(1) + "%"
                    }

                    ResourceChart {
                        title: Translation.tr("RAM History")
                        data: ResourcesExt.memHistory
                        color: Appearance.m3colors.m3secondary
                        maxValue: 1.0
                    }

                    ResourceDetailRow {
                        label: Translation.tr("Total")
                        value: formatBytes(ResourcesExt.memTotal)
                        icon: "storage"
                    }
                    ResourceDetailRow {
                        label: Translation.tr("Available")
                        value: formatBytes(ResourcesExt.memAvailable)
                        icon: "cloud_download"
                    }
                    ResourceDetailRow {
                        label: Translation.tr("Swap Total")
                        value: formatBytes(ResourcesExt.swapTotal)
                        icon: "swap_horiz"
                    }
                }
            }

            // GPU Section (if available)
            ResourceSection {
                id: gpuSection
                title: Translation.tr("GPU") + (ResourcesExt.gpuVendor ? " (" + ResourcesExt.gpuVendor + ")" : "")
                icon: "video_card"
                visible: ResourcesExt.gpuVendor !== ""

                Column {
                    spacing: 8

                    ResourceGauge {
                        label: Translation.tr("GPU Usage")
                        value: ResourcesExt.gpuUsage
                        maxValue: 1.0
                        color: "#7C4DFF"
                        format: (v) => (v * 100).toFixed(1) + "%"
                    }

                    ResourceGauge {
                        label: Translation.tr("VRAM Usage")
                        value: ResourcesExt.gpuMemTotal > 0 ? ResourcesExt.gpuMemUsage / ResourcesExt.gpuMemTotal : 0
                        maxValue: 1.0
                        color: "#651FFF"
                        format: (v) => formatBytes(v * ResourcesExt.gpuMemTotal)
                    }

                    ResourceDetailRow {
                        label: Translation.tr("Temperature")
                        value: ResourcesExt.gpuTemp > 0 ? ResourcesExt.gpuTemp.toFixed(1) + "°C" : Translation.tr("N/A")
                        icon: "thermostat"
                    }
                    ResourceDetailRow {
                        label: Translation.tr("Model")
                        value: ResourcesExt.gpuName || Translation.tr("Unknown")
                        icon: "info"
                    }
                }
            }

            // Disk Section
            ResourceSection {
                id: diskSection
                title: Translation.tr("Disk I/O")
                icon: "hard_drive"

                Column {
                    spacing: 8

                    Repeater {
                        model: ResourcesExt.diskDevices
                        delegate: DiskRow {
                            name: modelData.name
                            readBps: modelData.readBps
                            writeBps: modelData.writeBps
                            iops: modelData.iops
                        }
                    }

                    ResourceDetailRow {
                        label: Translation.tr("Total Read")
                        value: formatBytes(ResourcesExt.diskHistory.length > 0 ? ResourcesExt.diskHistory[ResourcesExt.diskHistory.length - 1].readBps : 0) + "/s"
                        icon: "arrow_downward"
                    }
                    ResourceDetailRow {
                        label: Translation.tr("Total Write")
                        value: formatBytes(ResourcesExt.diskHistory.length > 0 ? ResourcesExt.diskHistory[ResourcesExt.diskHistory.length - 1].writeBps : 0) + "/s"
                        icon: "arrow_upward"
                    }
                }
            }

            // Partitions
            ResourceSection {
                id: partSection
                title: Translation.tr("Partitions")
                icon: "folder"

                Column {
                    spacing: 4
                    Repeater {
                        model: ResourcesExt.partitions
                        delegate: PartitionRow {
                            device: modelData.device
                            mount: modelData.mount
                            used: modelData.used
                            size: modelData.size
                            usePercent: modelData.usePercent
                            fsType: modelData.fsType
                        }
                    }
                }
            }

            // Network Section
            ResourceSection {
                id: netSection
                title: Translation.tr("Network")
                icon: "wifi"

                Column {
                    spacing: 8

                    ResourceGauge {
                        label: Translation.tr("Download")
                        value: ResourcesExt.totalRxBps
                        maxValue: 10 * 1024 * 1024 // 10 MB/s
                        color: "#00C853"
                        format: (v) => formatBytes(v) + "/s"
                    }

                    ResourceGauge {
                        label: Translation.tr("Upload")
                        value: ResourcesExt.totalTxBps
                        maxValue: 10 * 1024 * 1024
                        color: "#FF6D00"
                        format: (v) => formatBytes(v) + "/s"
                    }

                    ResourceChart {
                        title: Translation.tr("Network History")
                        data: ResourcesExt.networkHistory
                        color: "#00C853"
                        secondaryData: ResourcesExt.networkHistory.map(d => d.txBps)
                        secondaryColor: "#FF6D00"
                        maxValue: 10 * 1024 * 1024
                    }

                    Repeater {
                        model: ResourcesExt.networkInterfaces
                        delegate: NetworkRow {
                            name: modelData.name
                            rxBps: modelData.rxBps
                            txBps: modelData.txBps
                        }
                    }
                }
            }

            // Thermal Section
            ResourceSection {
                id: thermalSection
                title: Translation.tr("Thermal")
                icon: "whatshot"
                visible: ResourcesExt.thermalZones.length > 0

                Column {
                    spacing: 4
                    Repeater {
                        model: ResourcesExt.thermalZones
                        delegate: ThermalRow {
                            name: modelData.name
                            type: modelData.type
                            temp: modelData.temp
                        }
                    }
                }
            }

            // Fans
            ResourceSection {
                id: fanSection
                title: Translation.tr("Fans")
                icon: "air"
                visible: ResourcesExt.fans.length > 0

                Column {
                    spacing: 4
                    Repeater {
                        model: ResourcesExt.fans
                        delegate: FanRow {
                            label: modelData.label
                            speed: modelData.speed
                            max: modelData.max
                        }
                    }
                }
            }

            // Top Processes
            ResourceSection {
                id: procSection
                title: Translation.tr("Top Processes")
                icon: "process_chart"

                Column {
                    spacing: 4
                    Repeater {
                        model: ResourcesExt.topProcesses
                        delegate: ProcessRow {
                            pid: modelData.pid
                            user: modelData.user
                            cpu: modelData.cpu
                            mem: modelData.mem
                            cmd: modelData.cmd
                        }
                    }
                }
            }
        }
    }

    IpcHandler {
        target: "resourceDashboard"

        function toggle() {
            GlobalStates.resourceDashboardOpen = !GlobalStates.resourceDashboardOpen;
        }
    }

    GlobalShortcut {
        name: "resourceDashboardToggle"
        description: "Toggle resource dashboard"

        onPressed: GlobalStates.resourceDashboardOpen = !GlobalStates.resourceDashboardOpen;
    }

    function formatBytes(bytes) {
        if (bytes < 1024) return bytes + " B";
        if (bytes < 1024 * 1024) return (bytes / 1024).toFixed(1) + " KB";
        if (bytes < 1024 * 1024 * 1024) return (bytes / (1024 * 1024)).toFixed(1) + " MB";
        return (bytes / (1024 * 1024 * 1024)).toFixed(1) + " GB";
    }
}

// Components
Component {
    id: ResourceSection
    property string title: ""
    property string icon: ""
    property bool visible: true

    Column {
        visible: ResourceSection.visible
        spacing: 12
        width: 500

        Rectangle {
            width: parent.width
            height: 1
            color: Appearance.m3colors.m3outlineVariant
        }

        Row {
            spacing: 8
            MaterialSymbol {
                text: ResourceSection.icon
                color: Appearance.m3colors.m3primary
            }
            StyledText {
                text: ResourceSection.title
                font.pixelSize: Appearance.font.pixelSize.large
                font.bold: true
                color: Appearance.m3colors.m3onSurface
            }
        }

        Column {
            Layout.fillWidth: true
            children: ResourceSection.children
        }
    }
}

Component {
    id: ResourceGauge
    property string label: ""
    property real value: 0
    property real maxValue: 1
    property color color: Appearance.m3colors.m3primary
    property var format: (v) => (v * 100).toFixed(0) + "%"

    RowLayout {
        Layout.fillWidth: true
        spacing: 12

        StyledText {
            text: ResourceGauge.label
            font.pixelSize: Appearance.font.pixelSize.normal
            color: Appearance.m3colors.m3onSurface
            Layout.preferredWidth: 120
        }

        ProgressBar {
            Layout.fillWidth: true
            value: ResourceGauge.value / ResourceGauge.maxValue
            from: 0
            to: 1
            implicitHeight: 8
            background: Rectangle {
                radius: 4
                color: Appearance.m3colors.m3surfaceContainerHighest
            }
            contentItem: Rectangle {
                radius: 4
                color: ResourceGauge.color
            }
        }

        StyledText {
            text: ResourceGauge.format(ResourceGauge.value)
            font.pixelSize: Appearance.font.pixelSize.normal
            font.bold: true
            color: ResourceGauge.color
            Layout.preferredWidth: 80
            horizontalAlignment: Text.AlignRight
        }
    }
}

Component {
    id: ResourceMiniBar
    property string label: ""
    property real value: 0
    property real maxValue: 1

    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        StyledText {
            text: ResourceMiniBar.label
            font.pixelSize: Appearance.font.pixelSize.small
            color: Appearance.m3colors.m3onSurfaceVariant
            Layout.preferredWidth: 60
        }

        ProgressBar {
            Layout.fillWidth: true
            value: ResourceMiniBar.value / ResourceMiniBar.maxValue
            from: 0
            to: 1
            implicitHeight: 4
            background: Rectangle {
                radius: 2
                color: "transparent"
            }
            contentItem: Rectangle {
                radius: 2
                color: Appearance.m3colors.m3primary
            }
        }

        StyledText {
            text: (ResourceMiniBar.value * 100).toFixed(0) + "%"
            font.pixelSize: Appearance.font.pixelSize.small
            color: Appearance.m3colors.m3onSurfaceVariant
            Layout.preferredWidth: 40
            horizontalAlignment: Text.AlignRight
        }
    }
}

Component {
    id: ResourceChart
    property string title: ""
    property list<real> data: []
    property list<real> secondaryData: []
    property color color: Appearance.m3colors.m3primary
    property color secondaryColor: Appearance.m3colors.m3secondary
    property real maxValue: 1

    Column {
        spacing: 4

        StyledText {
            text: ResourceChart.title
            font.pixelSize: Appearance.font.pixelSize.small
            color: Appearance.m3colors.m3onSurfaceVariant
        }

        Canvas {
            width: 480
            height: 100
            onPaint: {
                const ctx = getContext("2d");
                ctx.clearRect(0, 0, width, height);

                // Grid lines
                ctx.strokeStyle = Appearance.m3colors.m3outlineVariant;
                ctx.lineWidth = 1;
                for (let i = 0; i <= 4; i++) {
                    const y = (height / 4) * i;
                    ctx.beginPath();
                    ctx.moveTo(0, y);
                    ctx.lineTo(width, y);
                    ctx.stroke();
                }

                // Primary data
                if (ResourceChart.data.length > 1) {
                    ctx.strokeStyle = ResourceChart.color;
                    ctx.lineWidth = 2;
                    ctx.beginPath();
                    const step = width / (ResourceChart.data.length - 1);
                    for (let i = 0; i < ResourceChart.data.length; i++) {
                        const x = i * step;
                        const y = height - (ResourceChart.data[i] / ResourceChart.maxValue) * height;
                        if (i === 0) ctx.moveTo(x, y);
                        else ctx.lineTo(x, y);
                    }
                    ctx.stroke();
                }

                // Secondary data
                if (ResourceChart.secondaryData.length > 1) {
                    ctx.strokeStyle = ResourceChart.secondaryColor;
                    ctx.lineWidth = 2;
                    ctx.beginPath();
                    const step = width / (ResourceChart.secondaryData.length - 1);
                    for (let i = 0; i < ResourceChart.secondaryData.length; i++) {
                        const x = i * step;
                        const y = height - (ResourceChart.secondaryData[i] / ResourceChart.maxValue) * height;
                        if (i === 0) ctx.moveTo(x, y);
                        else ctx.lineTo(x, y);
                    }
                    ctx.stroke();
                }
            }
        }
    }
}

Component {
    id: ResourceDetailRow
    property string label: ""
    property string value: ""
    property string icon: ""

    RowLayout {
        Layout.fillWidth: true
        spacing: 12

        MaterialSymbol {
            text: ResourceDetailRow.icon
            color: Appearance.m3colors.m3onSurfaceVariant
        }

        StyledText {
            text: ResourceDetailRow.label
            font.pixelSize: Appearance.font.pixelSize.normal
            color: Appearance.m3colors.m3onSurface
        }

        Item { Layout.fillWidth: true }

        StyledText {
            text: ResourceDetailRow.value
            font.pixelSize: Appearance.font.pixelSize.normal
            font.bold: true
            color: Appearance.m3colors.m3onSurfaceVariant
        }
    }
}

Component {
    id: DiskRow
    property string name: ""
    property real readBps: 0
    property real writeBps: 0
    property real iops: 0

    RowLayout {
        Layout.fillWidth: true
        spacing: 12

        MaterialSymbol { text: "circle"; color: Appearance.m3colors.m3primary; fontSize: 10 }
        StyledText { text: DiskRow.name; font.pixelSize: Appearance.font.pixelSize.small; Layout.preferredWidth: 80 }
        StyledText { text: "R: " + formatBytes(DiskRow.readBps) + "/s"; font.pixelSize: Appearance.font.pixelSize.small; color: "#00C853"; Layout.preferredWidth: 100 }
        StyledText { text: "W: " + formatBytes(DiskRow.writeBps) + "/s"; font.pixelSize: Appearance.font.pixelSize.small; color: "#FF6D00"; Layout.preferredWidth: 100 }
        StyledText { text: "IOPS: " + DiskRow.iops.toFixed(0); font.pixelSize: Appearance.font.pixelSize.small; color: Appearance.m3colors.m3onSurfaceVariant; Layout.preferredWidth: 80 }
    }
}

Component {
    id: PartitionRow
    property string device: ""
    property string mount: ""
    property real used: 0
    property real size: 0
    property real usePercent: 0
    property string fsType: ""

    RowLayout {
        Layout.fillWidth: true
        spacing: 12

        MaterialSymbol { text: "partition"; color: Appearance.m3colors.m3primary }
        StyledText { text: PartitionRow.mount; font.pixelSize: Appearance.font.pixelSize.small; Layout.preferredWidth: 100 }
        StyledText { text: PartitionRow.fsType; font.pixelSize: Appearance.font.pixelSize.small; color: Appearance.m3colors.m3onSurfaceVariant; Layout.preferredWidth: 60 }

        ProgressBar {
            Layout.fillWidth: true
            value: PartitionRow.usePercent
            from: 0
            to: 1
            implicitHeight: 6
            background: Rectangle { radius: 3; color: Appearance.m3colors.m3surfaceContainerHighest }
            contentItem: Rectangle {
                radius: 3
                color: PartitionRow.usePercent > 0.9 ? "#FF5252" : PartitionRow.usePercent > 0.7 ? "#FFAB00" : "#00C853"
            }
        }

        StyledText {
            text: formatBytes(PartitionRow.used) + " / " + formatBytes(PartitionRow.size) + " (" + (PartitionRow.usePercent * 100).toFixed(1) + "%)"
            font.pixelSize: Appearance.font.pixelSize.small
            color: Appearance.m3colors.m3onSurfaceVariant
            Layout.preferredWidth: 180
            horizontalAlignment: Text.AlignRight
        }
    }
}

Component {
    id: NetworkRow
    property string name: ""
    property real rxBps: 0
    property real txBps: 0

    RowLayout {
        Layout.fillWidth: true
        spacing: 12

        MaterialSymbol { text: "router"; color: Appearance.m3colors.m3primary; fontSize: 16 }
        StyledText { text: NetworkRow.name; font.pixelSize: Appearance.font.pixelSize.small; Layout.preferredWidth: 80 }
        StyledText { text: "↓ " + formatBytes(NetworkRow.rxBps) + "/s"; font.pixelSize: Appearance.font.pixelSize.small; color: "#00C853"; Layout.preferredWidth: 120 }
        StyledText { text: "↑ " + formatBytes(NetworkRow.txBps) + "/s"; font.pixelSize: Appearance.font.pixelSize.small; color: "#FF6D00"; Layout.preferredWidth: 120 }
    }
}

Component {
    id: ThermalRow
    property string name: ""
    property string type: ""
    property real temp: 0

    RowLayout {
        Layout.fillWidth: true
        spacing: 12

        MaterialSymbol { text: "thermostat"; color: ThermalRow.temp > 80 ? "#FF5252" : ThermalRow.temp > 60 ? "#FFAB00" : "#00C853" }
        StyledText { text: ThermalRow.name + " (" + ThermalRow.type + ")"; font.pixelSize: Appearance.font.pixelSize.small; Layout.preferredWidth: 150 }
        StyledText {
            text: ThermalRow.temp.toFixed(1) + "°C"
            font.pixelSize: Appearance.font.pixelSize.small
            font.bold: true
            color: ThermalRow.temp > 80 ? "#FF5252" : ThermalRow.temp > 60 ? "#FFAB00" : Appearance.m3colors.m3onSurface
        }
    }
}

Component {
    id: FanRow
    property string label: ""
    property real speed: 0
    property real max: 0

    RowLayout {
        Layout.fillWidth: true
        spacing: 12

        MaterialSymbol { text: "air"; color: Appearance.m3colors.m3primary }
        StyledText { text: FanRow.label; font.pixelSize: Appearance.font.pixelSize.small; Layout.preferredWidth: 100 }

        ProgressBar {
            Layout.fillWidth: true
            value: FanRow.max > 0 ? FanRow.speed / FanRow.max : 0
            from: 0
            to: 1
            implicitHeight: 6
            background: Rectangle { radius: 3; color: Appearance.m3colors.m3surfaceContainerHighest }
            contentItem: Rectangle { radius: 3; color: Appearance.m3colors.m3primary }
        }

        StyledText {
            text: FanRow.speed.toFixed(0) + " RPM" + (FanRow.max > 0 ? " / " + FanRow.max.toFixed(0) : "")
            font.pixelSize: Appearance.font.pixelSize.small
            color: Appearance.m3colors.m3onSurfaceVariant
        }
    }
}

Component {
    id: ProcessRow
    property string pid: ""
    property string user: ""
    property real cpu: 0
    property real mem: 0
    property string cmd: ""

    RowLayout {
        Layout.fillWidth: true
        spacing: 12

        StyledText { text: ProcessRow.pid; font.pixelSize: Appearance.font.pixelSize.small; color: Appearance.m3colors.m3onSurfaceVariant; Layout.preferredWidth: 60 }
        StyledText { text: ProcessRow.user; font.pixelSize: Appearance.font.pixelSize.small; color: Appearance.m3colors.m3onSurfaceVariant; Layout.preferredWidth: 80 }
        StyledText { text: ProcessRow.cpu.toFixed(1) + "%"; font.pixelSize: Appearance.font.pixelSize.small; color: Appearance.m3colors.m3primary; Layout.preferredWidth: 50 }
        StyledText { text: ProcessRow.mem.toFixed(1) + "%"; font.pixelSize: Appearance.font.pixelSize.small; color: Appearance.m3colors.m3secondary; Layout.preferredWidth: 50 }
        StyledText { text: ProcessRow.cmd.length > 40 ? ProcessRow.cmd.substring(0, 40) + "..." : ProcessRow.cmd; font.pixelSize: Appearance.font.pixelSize.small; color: Appearance.m3colors.m3onSurface; Layout.fillWidth: true }
    }
}
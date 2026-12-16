pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.common
import qs.modules.common.functions as CF

Singleton {
    id: root

    property int updateInterval: Config.options.resourcesExt.updateInterval ?? 2000
    property bool enableGpu: Config.options.resourcesExt.enableGpu ?? true
    property bool enableDisk: Config.options.resourcesExt.enableDisk ?? true
    property bool enableNetwork: Config.options.resourcesExt.enableNetwork ?? true
    property bool enableThermal: Config.options.resourcesExt.enableThermal ?? true
    property bool enableFan: Config.options.resourcesExt.enableFan ?? false
    property int historyLength: Config.options.resourcesExt.historyLength ?? 120

    // CPU
    property real cpuUsage: 0
    property list<real> cpuHistory: []
    property list<real> cpuPerCore: []
    property real cpuTemp: 0
    property real cpuFreq: 0
    property string cpuGovernor: "powersave"

    // Memory
    property real memUsage: 0
    property real memTotal: 0
    property real memAvailable: 0
    property list<real> memHistory: []
    property real swapUsage: 0
    property real swapTotal: 0

    // GPU (NVIDIA/AMD/Intel)
    property real gpuUsage: 0
    property real gpuTemp: 0
    property real gpuMemUsage: 0
    property real gpuMemTotal: 0
    property string gpuVendor: ""
    property string gpuName: ""

    // Disk I/O
    property list<var> diskDevices: []
    property list<var> diskHistory: [] // [{readBps, writeBps, iops}]
    property list<var> partitions: []

    // Network
    property list<var> networkInterfaces: []
    property list<var> networkHistory: [] // [{rxBps, txBps}]
    property real totalRxBps: 0
    property real totalTxBps: 0

    // Thermal
    property list<var> thermalZones: []
    property real maxTemp: 0

    // Fan
    property list<var> fans: []
    property real fanSpeed: 0
    property real fanMax: 0

    // Battery (extend UPower)
    property real batteryPower: 0 // Watts
    property real batteryEnergyRate: 0
    property int batteryTimeRemaining: 0 // seconds

    // Process
    property var topProcesses: []
    property int processCount: 0
    property int threadCount: 0

    Timer {
        interval: root.updateInterval
        running: true
        repeat: true
        onTriggered: root.updateAll()
    }

    function updateAll() {
        root.updateCpu();
        root.updateMemory();
        if (root.enableGpu) root.updateGpu();
        if (root.enableDisk) root.updateDisk();
        if (root.enableNetwork) root.updateNetwork();
        if (root.enableThermal) root.updateThermal();
        if (root.enableFan) root.updateFan();
        root.updateBattery();
        root.updateProcesses();
    }

    function updateCpu() {
        // CPU usage from /proc/stat
        const proc = CF.ProcessUtils.readFile("/proc/stat");
        const lines = proc.split("\n");
        const cpuLine = lines[0];
        const parts = cpuLine.split(/\s+/);
        const user = parseInt(parts[1]);
        const nice = parseInt(parts[2]);
        const system = parseInt(parts[3]);
        const idle = parseInt(parts[4]);
        const iowait = parseInt(parts[5]);
        const irq = parseInt(parts[6]);
        const softirq = parseInt(parts[7]);
        const steal = parseInt(parts[8] || 0);
        const guest = parseInt(parts[9] || 0);
        const guestNice = parseInt(parts[10] || 0);

        const total = user + nice + system + idle + iowait + irq + softirq + steal;
        const busy = total - idle - iowait;

        // Calculate delta
        if (root._prevTotal !== undefined) {
            const totalDelta = total - root._prevTotal;
            const busyDelta = busy - root._prevBusy;
            if (totalDelta > 0) {
                root.cpuUsage = busyDelta / totalDelta;
            }
        }
        root._prevTotal = total;
        root._prevBusy = busy;

        // Per-core
        const cores = [];
        for (let i = 1; i < lines.length; i++) {
            if (lines[i].startsWith("cpu")) {
                const coreParts = lines[i].split(/\s+/);
                const cUser = parseInt(coreParts[1]);
                const cNice = parseInt(coreParts[2]);
                const cSystem = parseInt(coreParts[3]);
                const cIdle = parseInt(coreParts[4]);
                const cIowait = parseInt(coreParts[5]);
                const cTotal = cUser + cNice + cSystem + cIdle + cIowait;
                const cBusy = cTotal - cIdle - cIowait;
                if (root._prevCoreTotal[i] !== undefined) {
                    const delta = cTotal - root._prevCoreTotal[i];
                    const busyDelta = cBusy - root._prevCoreBusy[i];
                    cores.push(delta > 0 ? busyDelta / delta : 0);
                } else {
                    cores.push(0);
                }
                root._prevCoreTotal[i] = cTotal;
                root._prevCoreBusy[i] = cBusy;
            }
        }
        root.cpuPerCore = cores;

        // History
        root.cpuHistory.push(root.cpuUsage);
        if (root.cpuHistory.length > root.historyLength) root.cpuHistory.shift();

        // CPU temp (first thermal zone or coretemp)
        const temps = CF.ProcessUtils.readFile("/sys/class/thermal/thermal_zone0/temp");
        const temp = parseInt(temps.trim()) / 1000;
        if (!isNaN(temp)) root.cpuTemp = temp;

        // CPU freq
        const freq = CF.ProcessUtils.readFile("/sys/devices/system/cpu/cpu0/cpufreq/scaling_cur_freq");
        root.cpuFreq = parseInt(freq.trim()) / 1000; // MHz

        // Governor
        const gov = CF.ProcessUtils.readFile("/sys/devices/system/cpu/cpu0/cpufreq/scaling_governor");
        root.cpuGovernor = gov.trim();
    }

    function updateMemory() {
        const meminfo = CF.ProcessUtils.readFile("/proc/meminfo");
        const lines = meminfo.split("\n");
        let memTotal = 0, memFree = 0, memAvailable = 0, buffers = 0, cached = 0, swapTotal = 0, swapFree = 0;
        for (const line of lines) {
            if (line.startsWith("MemTotal:")) memTotal = parseInt(line.split(/\s+/)[1]);
            else if (line.startsWith("MemFree:")) memFree = parseInt(line.split(/\s+/)[1]);
            else if (line.startsWith("MemAvailable:")) memAvailable = parseInt(line.split(/\s+/)[1]);
            else if (line.startsWith("Buffers:")) buffers = parseInt(line.split(/\s+/)[1]);
            else if (line.startsWith("Cached:")) cached = parseInt(line.split(/\s+/)[1]);
            else if (line.startsWith("SwapTotal:")) swapTotal = parseInt(line.split(/\s+/)[1]);
            else if (line.startsWith("SwapFree:")) swapFree = parseInt(line.split(/\s+/)[1]);
        }
        root.memTotal = memTotal * 1024; // KB to bytes
        root.memAvailable = memAvailable * 1024;
        const used = memTotal - memAvailable;
        root.memUsage = memTotal > 0 ? used / memTotal : 0;
        root.swapTotal = swapTotal * 1024;
        root.swapUsage = swapTotal > 0 ? (swapTotal - swapFree) / swapTotal : 0;

        root.memHistory.push(root.memUsage);
        if (root.memHistory.length > root.historyLength) root.memHistory.shift();
    }

    function updateGpu() {
        // Try nvidia-smi first
        const nvidia = CF.ProcessUtils.runCommand(["nvidia-smi", "--query-gpu=utilization.gpu,temperature.gpu,memory.used,memory.total,name", "--format=csv,noheader,nounits"]);
        if (nvidia.exitCode === 0 && nvidia.stdout.trim()) {
            const parts = nvidia.stdout.trim().split(", ");
            root.gpuUsage = parseFloat(parts[0]) / 100;
            root.gpuTemp = parseFloat(parts[1]);
            root.gpuMemUsage = parseFloat(parts[2]) * 1024 * 1024; // MiB to bytes
            root.gpuMemTotal = parseFloat(parts[3]) * 1024 * 1024;
            root.gpuVendor = "NVIDIA";
            root.gpuName = parts[4];
            return;
        }

        // Try AMD (rocm-smi or /sys/class/drm)
        const amdUsage = CF.ProcessUtils.readFile("/sys/class/drm/card0/device/gpu_busy_percent");
        if (amdUsage && !isNaN(parseInt(amdUsage.trim()))) {
            root.gpuUsage = parseInt(amdUsage.trim()) / 100;
            root.gpuVendor = "AMD";
            const amdTemp = CF.ProcessUtils.readFile("/sys/class/drm/card0/device/hwmon/hwmon*/temp1_input");
            if (amdTemp) root.gpuTemp = parseInt(amdTemp.trim()) / 1000;
            const amdName = CF.ProcessUtils.readFile("/sys/class/drm/card0/device/uevent");
            if (amdName) {
                const match = amdName.match(/DRM_CARD_NAME=(.+)/);
                if (match) root.gpuName = match[1];
            }
            return;
        }

        // Intel (i915)
        const intelUsage = CF.ProcessUtils.readFile("/sys/class/drm/card0/engine/rcs0/busy");
        if (intelUsage) {
            // This gives raw busy time, need to calculate delta
            root.gpuVendor = "Intel";
            return;
        }

        root.gpuVendor = "";
    }

    function updateDisk() {
        const diskstats = CF.ProcessUtils.readFile("/proc/diskstats");
        const lines = diskstats.split("\n");
        const devices = [];
        const history = [];

        for (const line of lines) {
            const parts = line.trim().split(/\s+/);
            if (parts.length < 14) continue;
            const major = parts[0];
            const minor = parts[1];
            const name = parts[2];
            const reads = parseInt(parts[3]);
            const readMerged = parseInt(parts[4]);
            const readSectors = parseInt(parts[5]);
            const readTime = parseInt(parts[6]);
            const writes = parseInt(parts[7]);
            const writeMerged = parseInt(parts[8]);
            const writeSectors = parseInt(parts[9]);
            const writeTime = parseInt(parts[10]);

            // Skip loops, ram, dm- (unless we want them)
            if (name.startsWith("loop") || name.startsWith("ram") || name.startsWith("dm-")) continue;

            const prev = root._prevDisk[name];
            let readBps = 0, writeBps = 0, iops = 0;
            if (prev) {
                const dt = (Date.now() - prev.time) / 1000;
                if (dt > 0) {
                    readBps = (readSectors - prev.readSectors) * 512 / dt;
                    writeBps = (writeSectors - prev.writeSectors) * 512 / dt;
                    iops = ((reads - prev.reads) + (writes - prev.writes)) / dt;
                }
            }
            root._prevDisk[name] = { reads, readSectors, writes, writeSectors, time: Date.now() };

            devices.push({ name, readBps, writeBps, iops });
            history.push({ readBps, writeBps, iops });
        }
        root.diskDevices = devices;
        root.diskHistory = history;

        // Partitions (df)
        const df = CF.ProcessUtils.runCommand(["df", "-B1", "--output=source,target,size,used,avail,pcent,fstype"]);
        if (df.exitCode === 0) {
            const parts = df.stdout.trim().split("\n").slice(1);
            const partitions = [];
            for (const line of parts) {
                const cols = line.trim().split(/\s+/);
                if (cols.length >= 7) {
                    partitions.push({
                        device: cols[0],
                        mount: cols[1],
                        size: parseInt(cols[2]),
                        used: parseInt(cols[3]),
                        avail: parseInt(cols[4]),
                        usePercent: parseFloat(cols[5].replace("%", "")) / 100,
                        fsType: cols[6]
                    });
                }
            }
            root.partitions = partitions;
        }
    }

    function updateNetwork() {
        const netdev = CF.ProcessUtils.readFile("/proc/net/dev");
        const lines = netdev.split("\n").slice(2);
        const interfaces = [];
        let totalRx = 0, totalTx = 0;

        for (const line of lines) {
            const parts = line.trim().split(/\s+/);
            if (parts.length < 10) continue;
            const name = parts[0].replace(":", "");
            if (name === "lo") continue;

            const rxBytes = parseInt(parts[1]);
            const txBytes = parseInt(parts[9]);

            const prev = root._prevNet[name];
            let rxBps = 0, txBps = 0;
            if (prev) {
                const dt = (Date.now() - prev.time) / 1000;
                if (dt > 0) {
                    rxBps = (rxBytes - prev.rxBytes) / dt;
                    txBps = (txBytes - prev.txBytes) / dt;
                }
            }
            root._prevNet[name] = { rxBytes, txBytes, time: Date.now() };

            totalRx += rxBps;
            totalTx += txBps;
            interfaces.push({ name, rxBps, txBps, rxBytes, txBytes });
        }
        root.networkInterfaces = interfaces;
        root.totalRxBps = totalRx;
        root.totalTxBps = totalTx;

        root.networkHistory.push({ rxBps: totalRx, txBps: totalTx });
        if (root.networkHistory.length > root.historyLength) root.networkHistory.shift();
    }

    function updateThermal() {
        const zones = [];
        let maxT = 0;
        const thermalDir = "/sys/class/thermal";
        try {
            const entries = CF.ProcessUtils.runCommand(["ls", thermalDir]);
            if (entries.exitCode === 0) {
                for (const zone of entries.stdout.trim().split("\n")) {
                    if (!zone.startsWith("thermal_zone")) continue;
                    const type = CF.ProcessUtils.readFile(`${thermalDir}/${zone}/type`);
                    const temp = CF.ProcessUtils.readFile(`${thermalDir}/${zone}/temp`);
                    if (type && temp) {
                        const t = parseInt(temp.trim()) / 1000;
                        zones.push({ name: zone, type: type.trim(), temp: t });
                        if (t > maxT) maxT = t;
                    }
                }
            }
        } catch (e) {}
        root.thermalZones = zones;
        root.maxTemp = maxT;
    }

    function updateFan() {
        const fans = [];
        try {
            const entries = CF.ProcessUtils.runCommand(["find", "/sys/class/hwmon", "-name", "fan*_input"]);
            if (entries.exitCode === 0) {
                for (const fan of entries.stdout.trim().split("\n")) {
                    if (!fan) continue;
                    const speed = CF.ProcessUtils.readFile(fan);
                    const label = CF.ProcessUtils.readFile(fan.replace("_input", "_label"));
                    const max = CF.ProcessUtils.readFile(fan.replace("_input", "_max"));
                    if (speed) {
                        const s = parseInt(speed.trim());
                        const m = max ? parseInt(max.trim()) : 0;
                        fans.push({ path: fan, label: label?.trim() || "Fan", speed: s, max: m });
                        if (s > root.fanSpeed) root.fanSpeed = s;
                        if (m > root.fanMax) root.fanMax = m;
                    }
                }
            }
        } catch (e) {}
        root.fans = fans;
    }

    function updateBattery() {
        // Extend UPower data
        if (UPower.available) {
            // Power in watts = voltage * current / 1e6 (µV * µA)
            const voltage = UPower.voltage * 1e-6;
            const current = UPower.rate * 1e-6; // Negative when discharging
            root.batteryPower = voltage * Math.abs(current);
            root.batteryEnergyRate = UPower.rate * 1e-6; // W

            // Time remaining estimate
            if (UPower.percentage > 0 && UPower.rate !== 0) {
                const energyFull = UPower.energyFull * 1e-6; // Wh
                const energyNow = UPower.energy * 1e-6;
                if (UPower.rate < 0) { // Discharging
                    root.batteryTimeRemaining = Math.round((energyNow / Math.abs(UPower.rate * 1e-6)) * 3600);
                } else { // Charging
                    root.batteryTimeRemaining = Math.round(((energyFull - energyNow) / (UPower.rate * 1e-6)) * 3600);
                }
            }
        }
    }

    function updateProcesses() {
        const ps = CF.ProcessUtils.runCommand(["ps", "aux", "--sort=-%cpu"]);
        if (ps.exitCode === 0) {
            const lines = ps.stdout.trim().split("\n").slice(1, 11); // Top 10
            const processes = [];
            for (const line of lines) {
                const parts = line.trim().split(/\s+/);
                if (parts.length >= 11) {
                    processes.push({
                        user: parts[0],
                        pid: parts[1],
                        cpu: parseFloat(parts[2]),
                        mem: parseFloat(parts[3]),
                        vsz: parts[4],
                        rss: parts[5],
                        tty: parts[6],
                        stat: parts[7],
                        start: parts[8],
                        time: parts[9],
                        cmd: parts.slice(10).join(" ")
                    });
                }
            }
            root.topProcesses = processes;
        }

        // Count
        const procCount = CF.ProcessUtils.runCommand(["ps", "aux", "--no-headers"]);
        root.processCount = procCount.stdout.trim().split("\n").length;

        const threadCount = CF.ProcessUtils.runCommand(["ps", "aux", "-T", "--no-headers"]);
        root.threadCount = threadCount.stdout.trim().split("\n").length;
    }

    Component.onCompleted: root.updateAll()
}
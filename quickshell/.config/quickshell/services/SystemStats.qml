pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property int cpu: 0
    property int memory: 0
    property string memoryDetail: ""
    property int temperature: 0
    property var previousCpu: null

    function updateCpu(stat) {
        const fields = stat.split("\n")[0].trim().split(/\s+/).slice(1, 9).map(Number);
        const total = fields.reduce((sum, value) => sum + value, 0);
        const idle = fields[3] + fields[4];
        if (previousCpu && total > previousCpu.total)
            cpu = Math.round(100 * (1 - (idle - previousCpu.idle) / (total - previousCpu.total)));
        previousCpu = {
            total: total,
            idle: idle
        };
    }

    function updateMemory(meminfo) {
        const total = meminfo.match(/MemTotal:\s+(\d+)/);
        const available = meminfo.match(/MemAvailable:\s+(\d+)/);
        if (!total || !available)
            return;
        const used = total[1] - available[1];
        memory = Math.round(100 * used / total[1]);
        memoryDetail = `${(used / 1048576).toFixed(1)} de ${(total[1] / 1048576).toFixed(1)} GiB`;
    }

    FileView {
        id: statFile
        path: "/proc/stat"
        onLoaded: root.updateCpu(text())
    }

    FileView {
        id: memoryFile
        path: "/proc/meminfo"
        onLoaded: root.updateMemory(text())
    }

    FileView {
        id: temperatureFile
        onLoaded: root.temperature = Math.round(Number(text()) / 1000)
    }

    Process {
        running: true
        command: ["sh", "-c", 'for h in /sys/class/hwmon/hwmon*; do [ "$(cat "$h/name")" = "$1" ] && echo "$h/temp1_input" && exit; done; echo /sys/class/thermal/thermal_zone0/temp', "sh", Settings.temperatureSensor]
        stdout: StdioCollector {
            onStreamFinished: temperatureFile.path = text.trim()
        }
    }

    Timer {
        interval: 5000
        running: true
        repeat: true
        onTriggered: {
            statFile.reload();
            memoryFile.reload();
            temperatureFile.reload();
        }
    }
}

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// CPU / memory usage, sampled from /proc every 2s.
Singleton {
    id: root

    property int cpu: 0
    property int mem: 0
    property real memUsedGiB: 0

    property real _lastIdle: 0
    property real _lastTotal: 0

    Process {
        id: proc
        command: ["sh", "-c", "head -n1 /proc/stat; grep -E '^(MemTotal|MemAvailable):' /proc/meminfo"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                const f = lines[0].trim().split(/\s+/).slice(1).map(Number);
                const idle = f[3] + (f[4] || 0);
                const total = f.reduce((a, b) => a + b, 0);
                if (root._lastTotal > 0 && total > root._lastTotal)
                    root.cpu = Math.round(100 * (1 - (idle - root._lastIdle) / (total - root._lastTotal)));
                root._lastIdle = idle;
                root._lastTotal = total;

                let memTotal = 0, memAvail = 0;
                for (const l of lines.slice(1)) {
                    const v = Number(l.split(/\s+/)[1]);
                    if (l.startsWith("MemTotal")) memTotal = v;
                    else memAvail = v;
                }
                if (memTotal > 0) {
                    root.mem = Math.round(100 * (memTotal - memAvail) / memTotal);
                    root.memUsedGiB = (memTotal - memAvail) / 1048576;
                }
            }
        }
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: proc.running = true
    }
}

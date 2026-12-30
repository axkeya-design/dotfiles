import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

PanelWindow {
    id: vizWindow

    property color bgColor: "#071426"
    property color borderColor: "#00e5ff"
    property color cyanColor: "#22d3ee"
    property color blueMid: "#2f8fdc"
    property int barCount: 28          // чётное число (стерео cava)
    property int barGap: 6

    property var targetValues: Array.from({ length: barCount }, () => 0.0)
    property var smoothValues: Array.from({ length: barCount }, () => 0.0)
    property bool hasSignal: false

    anchors {
        bottom: true
        left: true
    }

    margins {
        bottom: 6
        left: 13
    }

    implicitWidth: screen ? screen.width / 2 - 13 : 627
    implicitHeight: screen ? screen.height - 314 : 406

    color: "transparent"
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region {}

    Timer {
        interval: 16
        running: true
        repeat: true
        onTriggered: {
            let changed = false
            const next = vizWindow.smoothValues.slice()
            for (let i = 0; i < vizWindow.barCount; i++) {
                const target = vizWindow.targetValues[i] ?? 0.0
                const speed = target > next[i] ? 0.48 : 0.14
                let val = next[i] + (target - next[i]) * speed
                if (val < 0.003) val = 0.0
                if (val !== next[i]) changed = true
                next[i] = val
            }
            if (changed) {
                vizWindow.smoothValues = next
                vizCanvas.requestPaint()
            }
        }
    }

    Process {
        id: cavaProc
        running: true
        command: [
            "sh", "-c",
            "printf '[general]\\nframerate=60\\nautosens=1\\nbars=" + vizWindow.barCount + "\\n[input]\\nmethod=pipewire\\nsource=auto\\n[smoothing]\\nmonstercat=1\\nnoise_reduction=77\\n[output]\\nmethod=raw\\nraw_target=/dev/stdout\\ndata_format=ascii\\nascii_max_range=1000\\nchannels=stereo\\n' | cava -p /dev/stdin"
        ]

        stdout: SplitParser {
            onRead: line => {
                const parts = line.trim().split(";")
                if (parts.length < vizWindow.barCount) return
                const next = []
                let sum = 0
                for (let i = 0; i < vizWindow.barCount; i++) {
                    const v = Math.max(0, Math.min(1, (parseFloat(parts[i]) || 0) / 1000.0))
                    next.push(v)
                    sum += v
                }
                vizWindow.targetValues = next
                vizWindow.hasSignal = sum > 0.12
            }
        }

        onExited: restartTimer.start()
    }

    Timer {
        id: restartTimer
        interval: 2000
        onTriggered: cavaProc.running = true
    }

    Canvas {
        id: vizCanvas
        anchors.fill: parent

        onPaint: {
            const ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)

            const n = vizWindow.barCount
            const gap = vizWindow.barGap
            const barW = (width - gap * (n - 1)) / n
            const baselineY = height - 6
            const maxBarH = baselineY - 4

            // палитра виджетов: тёмно-синий корпус, голубая кромка
            const grad = ctx.createLinearGradient(0, baselineY, 0, baselineY - maxBarH)
            grad.addColorStop(0.0, "#eb071426")
            grad.addColorStop(0.5, "#eb0c2a4d")
            grad.addColorStop(1.0, "#eb1f6fd0")

            for (let i = 0; i < n; i++) {
                const val = vizWindow.smoothValues[i] ?? 0
                const h = Math.max(4, val * maxBarH)
                const x = i * (barW + gap)
                const y = baselineY - h

                ctx.fillStyle = grad
                ctx.fillRect(x, y, barW, h)

                ctx.strokeStyle = "#7300e5ff"
                ctx.lineWidth = 1
                ctx.strokeRect(x + 0.5, y + 0.5, barW - 1, h - 1)

                ctx.fillStyle = vizWindow.borderColor
                ctx.fillRect(x, y, barW, 2)
            }

            ctx.fillStyle = vizWindow.borderColor
            ctx.globalAlpha = 0.45
            ctx.fillRect(0, baselineY + 2, width, 2)
            ctx.globalAlpha = 1.0
        }
    }
}

import Quickshell
import Quickshell.Io
import QtQuick

Scope {
    id: root

    property string command: ""
    property int interval: 3000
    property string values: ""

    Process {
        id: proc
        command: ["sh", "-c", root.command]
        running: true

        stdout: StdioCollector {
            onStreamFinished: root.values = this.text.trim()
        }
    }

    Timer {
        interval: root.interval
        running: true
        repeat: true
        onTriggered: proc.running = true
    }
}

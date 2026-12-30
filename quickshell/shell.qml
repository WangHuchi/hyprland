import Quickshell
import QtQuick
import QtQuick.Layouts

import Quickshell.Services.Mpris

PanelWindow {
    id: bar

    anchors {
        top: true
        left: true
        right: true
    }

    margins {
        top: 10
        left: 20
        right: 20
        bottom: 0
    }
    implicitHeight: 33
    color: "transparent"

    Poller {
        id: clock
        command: "date +%H:%M"
        interval: 60000
    }

    Poller {
        id: vol
        command: "wpctl get-volume @DEFAULT_AUDIO_SINK@ | awk '{printf\"%d\", $2*100)'"
        interval: 1000
    }

    Poller {
        id: bt
        command: "bluetoothctl show | grep -q 'Powered: yes' && echo on || echo off"
        interval: 5000
    }

    Poller {
        id: net
        command: "nmcli -t -f NAME connection show --active | head -n1"
        interval: 5000
    }

    readonly property var player: Mpris.player.values.find(p => p.isPlaying) ?? Mpris.player.values[0] ?? null

    RowLayout {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: 14
        spacing: 8

        Pill {
            icon: "󰎈"
            maxLabelWidth: 200
            label: bar.player ? `${bar.player.trackArtist || "Unknown"} - ${bar.player.trackTitle || ""}` : "Nothing playing"
        }
    }

    RowLayout { 
        id: centerGroup
        anchors.centerIn: parent
        spacing: 8

        Pill { icon: "󰥔"; label: clock.values }
        Workspaces {}
    }

    RowLayout {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.rightMargin: 14
        spacing: 8

        Pill { icon: "󰕾"; label: "79%" ; iconColor: "#3dd1b0"}
        Pill { icon: "󰂯"; label: "cmf-headphone-pro" ; iconColor: "#7ad9a8"}
        Pill { icon: ""; label: "Tokyo 33" ; iconColor: "#ff6048"}
    }
}

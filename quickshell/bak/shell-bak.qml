import QtQuick
import Quickshell
import Quickshell.Hyprland

ShellRoot {
    id: root

    // ─────────────────────────────────────────────────────────────
    // Monochrome palette
    // ─────────────────────────────────────────────────────────────

    readonly property color black: "#050505"
    readonly property color panelBlack: "#090909"
    readonly property color raisedBlack: "#111111"
    readonly property color borderGray: "#292929"
    readonly property color dimGray: "#666666"
    readonly property color softWhite: "#c6c6c6"
    readonly property color white: "#f4f4f4"

    readonly property int quickMotion: 130
    readonly property int contentMotion: 190
    readonly property int shapeMotion: 320

    // ─────────────────────────────────────────────────────────────
    // Shared state
    // ─────────────────────────────────────────────────────────────

    property string clockText: ""
    property string dateText: ""

    // The offset is measured in days from today.
    // Zero means the current day is at the center of the strip.
    property int weekOffset: 0
    property int selectedOffset: 0

    function updateClock() {
        const now = new Date();

        clockText = Qt.formatTime(now, "hh:mm");
        dateText = Qt.formatDate(now, "dddd, d MMMM");
    }

    function dateAt(offset) {
        const result = new Date();

        // Noon avoids edge cases around local daylight-saving changes.
        result.setHours(12, 0, 0, 0);
        result.setDate(result.getDate() + offset);

        return result;
    }

    function weekdayFor(offset) {
        return Qt.formatDate(dateAt(offset), "ddd").toUpperCase();
    }

    function dayNumberFor(offset) {
        return Qt.formatDate(dateAt(offset), "d");
    }

    function monthFor(offset) {
        return Qt.formatDate(dateAt(offset), "MMM").toUpperCase();
    }

    function longDateFor(offset) {
        return Qt.formatDate(dateAt(offset), "dddd, d MMMM");
    }

    function returnToToday() {
        weekOffset = 0;
        selectedOffset = 0;
        updateClock();
    }

    function shiftCalendar(direction) {
        weekOffset += direction * 7;
        selectedOffset = weekOffset;
    }

    Component.onCompleted: updateClock()

    Timer {
        interval: 15000
        repeat: true
        running: true

        onTriggered: root.updateClock()
    }

    // ─────────────────────────────────────────────────────────────
    // One panel per monitor
    // The window stays the same size; only the island animates.
    // ─────────────────────────────────────────────────────────────

    Variants {
        model: Quickshell.screens

        delegate: PanelWindow {
            id: islandWindow

            required property var modelData

            screen: modelData
            color: "transparent"
            focusable: false
            aboveWindows: true
            exclusionMode: ExclusionMode.Ignore

            // Fixed geometry avoids repeated Wayland surface resizes.
            implicitWidth: 660
            implicitHeight: 350

            anchors {
                top: true
                left: true
            }

            margins {
                top: 8
                left: Math.max(0, (screen.width - implicitWidth) / 2)
            }

            // Only the visible island receives pointer input.
            // Clicks elsewhere pass through to the window below.
            mask: Region {
                item: island
            }

            property bool expanded: false

            // ─────────────────────────────────────────────────────
            // Island surface
            // ─────────────────────────────────────────────────────

            Rectangle {
                id: island

                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.top
                anchors.topMargin: 8

                width: islandWindow.expanded ? 620 : 286
                height: islandWindow.expanded ? 314 : 60
                radius: islandWindow.expanded ? 28 : 30

                color: root.black
                border.width: 1
                border.color: islandHover.containsMouse ? root.softWhite : root.borderGray

                clip: true

                Behavior on width {
                    NumberAnimation {
                        duration: root.shapeMotion
                        easing.type: Easing.OutCubic
                    }
                }

                Behavior on height {
                    NumberAnimation {
                        duration: root.shapeMotion
                        easing.type: Easing.OutCubic
                    }
                }

                Behavior on radius {
                    NumberAnimation {
                        duration: root.shapeMotion
                        easing.type: Easing.OutCubic
                    }
                }

                Behavior on border.color {
                    ColorAnimation {
                        duration: root.contentMotion
                        easing.type: Easing.OutCubic
                    }
                }

                // ─────────────────────────────────────────────────
                // Header
                // ─────────────────────────────────────────────────

                MouseArea {
                    id: islandHover

                    x: 0
                    y: 0
                    width: parent.width
                    height: 60

                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton
                    cursorShape: Qt.PointingHandCursor
                    z: 1

                    onClicked: {
                        islandWindow.expanded = !islandWindow.expanded;
                    }
                }

                Rectangle {
                    id: statusDot

                    x: 18
                    y: 25

                    width: 8
                    height: 8
                    radius: 4

                    color: root.white
                    z: 3

                    SequentialAnimation on opacity {
                        running: true
                        loops: Animation.Infinite

                        NumberAnimation {
                            to: 0.42
                            duration: 1100
                            easing.type: Easing.InOutSine
                        }

                        NumberAnimation {
                            to: 1.0
                            duration: 1100
                            easing.type: Easing.InOutSine
                        }
                    }
                }

                Text {
                    id: productLabel

                    x: 34
                    y: 22

                    text: "HYPR"
                    color: root.dimGray
                    font.pixelSize: 9
                    font.bold: true
                    font.letterSpacing: 1.5

                    z: 3
                }

                Text {
                    id: clockLabel

                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 16

                    text: root.clockText
                    color: root.white
                    font.pixelSize: 20
                    font.weight: Font.DemiBold
                    font.letterSpacing: 1.1

                    z: 3
                }

                Rectangle {
                    id: workspaceBadge

                    anchors.right: expandButton.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: clockLabel.verticalCenter

                    width: 30
                    height: 26
                    radius: 13

                    color: root.raisedBlack
                    border.width: 1
                    border.color: root.borderGray

                    z: 3

                    Text {
                        anchors.centerIn: parent

                        text: {
                            const workspace = Hyprland.focusedWorkspace;

                            if (!workspace)
                                return "—";

                            return workspace.name.length > 0 ? workspace.name : String(workspace.id);
                        }

                        color: root.white
                        font.pixelSize: 10
                        font.bold: true
                    }
                }

                Rectangle {
                    id: expandButton

                    anchors.right: parent.right
                    anchors.rightMargin: 15
                    y: 17

                    width: 26
                    height: 26
                    radius: 13

                    color: expandButtonMouse.containsMouse ? root.white : root.raisedBlack

                    border.width: 1
                    border.color: root.borderGray
                    z: 4

                    Behavior on color {
                        ColorAnimation {
                            duration: root.quickMotion
                        }
                    }

                    Text {
                        anchors.centerIn: parent

                        text: islandWindow.expanded ? "−" : "+"
                        color: expandButtonMouse.containsMouse ? root.black : root.white
                        font.pixelSize: 16
                        font.weight: Font.Medium

                        Behavior on color {
                            ColorAnimation {
                                duration: root.quickMotion
                            }
                        }
                    }

                    MouseArea {
                        id: expandButtonMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        z: 2

                        onClicked: {
                            islandWindow.expanded = !islandWindow.expanded;
                        }
                    }
                }

                // ─────────────────────────────────────────────────
                // Expanded view
                // ─────────────────────────────────────────────────

                Item {
                    id: expandedContents

                    x: 0
                    y: 0
                    width: parent.width
                    height: parent.height

                    opacity: islandWindow.expanded ? 1 : 0
                    enabled: islandWindow.expanded
                    z: 2

                    Behavior on opacity {
                        NumberAnimation {
                            duration: root.contentMotion
                            easing.type: Easing.OutCubic
                        }
                    }

                    // ─────────────────────────────────────────────
                    // Calendar heading and date navigation
                    // ─────────────────────────────────────────────

                    Text {
                        id: calendarHeading

                        x: 20
                        y: 76

                        text: "FIVE DAY VIEW"
                        color: root.softWhite
                        font.pixelSize: 9
                        font.bold: true
                        font.letterSpacing: 1.6
                    }

                    Text {
                        id: calendarSubheading

                        x: 20
                        y: 93

                        text: "CURRENT DAY CENTERED"
                        color: root.dimGray
                        font.pixelSize: 8
                        font.letterSpacing: 1.0
                    }

                    Rectangle {
                        id: previousWeekButton

                        anchors.right: todayButton.left
                        anchors.rightMargin: 5
                        y: 76

                        width: 42
                        height: 24
                        radius: 12

                        color: previousWeekMouse.containsMouse ? root.raisedBlack : "transparent"

                        border.width: 1
                        border.color: root.borderGray

                        Behavior on color {
                            ColorAnimation {
                                duration: root.quickMotion
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: "-7D"
                            color: root.softWhite
                            font.pixelSize: 8
                            font.bold: true
                        }

                        MouseArea {
                            id: previousWeekMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor

                            onClicked: root.shiftCalendar(-1)
                        }
                    }

                    Rectangle {
                        id: todayButton

                        anchors.right: nextWeekButton.left
                        anchors.rightMargin: 5
                        y: 76

                        width: 52
                        height: 24
                        radius: 12

                        color: todayMouse.containsMouse ? root.white : root.raisedBlack

                        border.width: 1
                        border.color: root.borderGray

                        Behavior on color {
                            ColorAnimation {
                                duration: root.quickMotion
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: "TODAY"
                            color: todayMouse.containsMouse ? root.black : root.white
                            font.pixelSize: 8
                            font.bold: true
                            font.letterSpacing: 0.5

                            Behavior on color {
                                ColorAnimation {
                                    duration: root.quickMotion
                                }
                            }
                        }

                        MouseArea {
                            id: todayMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor

                            onClicked: root.returnToToday()
                        }
                    }

                    Rectangle {
                        id: nextWeekButton

                        anchors.right: parent.right
                        anchors.rightMargin: 20
                        y: 76

                        width: 42
                        height: 24
                        radius: 12

                        color: nextWeekMouse.containsMouse ? root.raisedBlack : "transparent"

                        border.width: 1
                        border.color: root.borderGray

                        Behavior on color {
                            ColorAnimation {
                                duration: root.quickMotion
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: "+7D"
                            color: root.softWhite
                            font.pixelSize: 8
                            font.bold: true
                        }

                        MouseArea {
                            id: nextWeekMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor

                            onClicked: root.shiftCalendar(1)
                        }
                    }

                    // ─────────────────────────────────────────────
                    // Five day calendar strip
                    // Outer days fade; the center day is strongest.
                    // ─────────────────────────────────────────────

                    Row {
                        id: calendarRow

                        x: 20
                        y: 115
                        width: parent.width - 40
                        height: 82

                        spacing: 8

                        Repeater {
                            model: 5

                            delegate: Rectangle {
                                id: dayCard

                                required property int index

                                readonly property int dayOffset: root.weekOffset + index - 2

                                readonly property bool isToday: dayOffset === 0

                                readonly property bool isSelected: dayOffset === root.selectedOffset

                                width: (calendarRow.width - 32) / 5
                                height: calendarRow.height
                                radius: 18

                                color: isSelected ? root.white : root.panelBlack

                                border.width: isSelected ? 0 : 1
                                border.color: root.borderGray

                                opacity: {
                                    if (index === 2)
                                        return 1.0;

                                    if (index === 1 || index === 3)
                                        return 0.58;

                                    return 0.30;
                                }

                                scale: isSelected ? 1.0 : 0.97

                                Behavior on opacity {
                                    NumberAnimation {
                                        duration: root.contentMotion
                                        easing.type: Easing.OutCubic
                                    }
                                }

                                Behavior on scale {
                                    NumberAnimation {
                                        duration: root.contentMotion
                                        easing.type: Easing.OutCubic
                                    }
                                }

                                Behavior on color {
                                    ColorAnimation {
                                        duration: root.contentMotion
                                        easing.type: Easing.OutCubic
                                    }
                                }

                                Text {
                                    id: weekdayLabel

                                    anchors.horizontalCenter: parent.horizontalCenter
                                    y: 12

                                    text: root.weekdayFor(dayCard.dayOffset)
                                    color: dayCard.isSelected ? root.black : root.softWhite
                                    font.pixelSize: 9
                                    font.bold: true
                                    font.letterSpacing: 0.7

                                    Behavior on color {
                                        ColorAnimation {
                                            duration: root.contentMotion
                                        }
                                    }
                                }

                                Text {
                                    id: dayNumberLabel

                                    anchors.horizontalCenter: parent.horizontalCenter
                                    y: 28

                                    text: root.dayNumberFor(dayCard.dayOffset)
                                    color: dayCard.isSelected ? root.black : root.white
                                    font.pixelSize: 23
                                    font.weight: Font.DemiBold

                                    Behavior on color {
                                        ColorAnimation {
                                            duration: root.contentMotion
                                        }
                                    }
                                }

                                Text {
                                    id: monthLabel

                                    anchors.horizontalCenter: parent.horizontalCenter
                                    y: 59

                                    text: dayCard.isToday ? "TODAY" : root.monthFor(dayCard.dayOffset)

                                    color: dayCard.isSelected ? root.black : root.dimGray
                                    font.pixelSize: 8
                                    font.bold: true
                                    font.letterSpacing: 0.7

                                    Behavior on color {
                                        ColorAnimation {
                                            duration: root.contentMotion
                                        }
                                    }
                                }

                                MouseArea {
                                    id: dayMouse

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor

                                    onClicked: {
                                        root.selectedOffset = dayCard.dayOffset;
                                    }
                                }
                            }
                        }
                    }

                    // ─────────────────────────────────────────────
                    // Selected date readout
                    // ─────────────────────────────────────────────

                    Text {
                        id: selectedDateLabel

                        x: 20
                        y: 205

                        text: "SELECTED"
                        color: root.dimGray
                        font.pixelSize: 8
                        font.bold: true
                        font.letterSpacing: 1.2
                    }

                    Text {
                        id: selectedDateValue

                        x: 20
                        y: 220

                        text: root.longDateFor(root.selectedOffset)
                        color: root.white
                        font.pixelSize: 12
                        font.weight: Font.Medium
                    }

                    // ─────────────────────────────────────────────
                    // Divider
                    // ─────────────────────────────────────────────

                    Rectangle {
                        id: contentDivider

                        x: 20
                        y: 246
                        width: parent.width - 40
                        height: 1

                        color: root.borderGray
                        opacity: 0.8
                    }

                    // ─────────────────────────────────────────────
                    // Hyprland workspace switcher
                    // ─────────────────────────────────────────────

                    Text {
                        id: workspaceHeading

                        x: 20
                        y: 260

                        text: "WORKSPACES"
                        color: root.dimGray
                        font.pixelSize: 8
                        font.bold: true
                        font.letterSpacing: 1.3
                    }

                    Flickable {
                        id: workspaceFlickable

                        x: 20
                        y: 276
                        width: parent.width - 40
                        height: 30

                        contentWidth: workspaceRow.implicitWidth
                        contentHeight: height
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        flickableDirection: Flickable.HorizontalFlick

                        Row {
                            id: workspaceRow

                            height: parent.height
                            spacing: 7

                            Repeater {
                                model: Hyprland.workspaces

                                delegate: Rectangle {
                                    id: workspaceChip

                                    required property var modelData

                                    readonly property bool isFocused: modelData.focused

                                    width: Math.max(34, workspaceText.implicitWidth + 18)

                                    height: 28
                                    radius: 14

                                    color: isFocused ? root.white : workspaceMouse.containsMouse ? root.raisedBlack : "transparent"

                                    border.width: isFocused ? 0 : 1
                                    border.color: root.borderGray

                                    Behavior on color {
                                        ColorAnimation {
                                            duration: root.quickMotion
                                        }
                                    }

                                    Text {
                                        id: workspaceText

                                        anchors.centerIn: parent

                                        text: workspaceChip.modelData.name.length > 0 ? workspaceChip.modelData.name : String(workspaceChip.modelData.id)

                                        color: workspaceChip.isFocused ? root.black : root.white

                                        font.pixelSize: 10
                                        font.bold: workspaceChip.isFocused

                                        Behavior on color {
                                            ColorAnimation {
                                                duration: root.quickMotion
                                            }
                                        }
                                    }

                                    MouseArea {
                                        id: workspaceMouse

                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor

                                        onClicked: {
                                            workspaceChip.modelData.activate();
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // ─────────────────────────────────────────────
                    // Active window title
                    // ─────────────────────────────────────────────

                    Text {
                        id: activeWindowLabel

                        x: 20
                        y: 310
                        width: parent.width - 40

                        text: {
                            const active = Hyprland.activeToplevel;

                            if (!active || active.title.length === 0)
                                return "No focused window";

                            return active.title;
                        }

                        color: root.dimGray
                        font.pixelSize: 9
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }
}

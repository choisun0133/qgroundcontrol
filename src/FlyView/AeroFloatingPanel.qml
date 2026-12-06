import QtCore
import QtQuick
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

// Floating panel used by the AeroResearch Fly View widgets.
// - drag the title bar to move it, press "-" to collapse it to a small pill
// - position and collapsed state are saved per panel (settingsKey)
Item {
    id: control

    property string title
    property string settingsKey
    property string badgeText:      ""
    property color  badgeColor:     qgcPal.colorRed
    property real   panelWidth:     ScreenTools.defaultFontPixelWidth * 40
    property real   defaultX:       0
    property real   defaultY:       0
    property bool   collapsed:      false
    property bool   defaultCollapsed: false     // first run only (no saved position yet)
    property real   minY:           0

    default property alias content: contentColumn.data

    readonly property real _margin: ScreenTools.defaultFontPixelWidth

    width:  collapsed ? pill.width : panelWidth
    height: collapsed ? pill.height : panel.height

    QGCPalette { id: qgcPal; colorGroupEnabled: true }

    Settings {
        id:         saved
        category:   "AeroPanel3_" + control.settingsKey

        property real posX:         -1
        property real posY:         -1
        property bool collapsed:    false
    }

    function _clamp() {
        if (!parent) {
            return
        }
        x = Math.max(0, Math.min(x, parent.width - width))
        y = Math.max(minY, Math.min(y, parent.height - height))
    }

    function _save() {
        saved.posX = x
        saved.posY = y
        saved.collapsed = collapsed
    }

    // Place the panel only once the parent has its real size and the panel is shown.
    // (At startup the fly view is still 0x0 / hidden behind the start screen, which used
    // to pile every panel into the top-left corner.)
    property bool _placed: false

    function _place() {
        if (_placed || !parent || parent.width <= 0 || parent.height <= 0 || !visible) {
            return
        }
        _placed = true
        collapsed = saved.posX >= 0 ? saved.collapsed : defaultCollapsed
        x = saved.posX >= 0 ? saved.posX : defaultX
        y = saved.posY >= 0 ? saved.posY : defaultY
        _clamp()
    }

    Component.onCompleted:  Qt.callLater(_place)
    onHeightChanged:        if (_placed) { Qt.callLater(_clamp) }
    onVisibleChanged:       Qt.callLater(_place)

    onCollapsedChanged: {
        if (_placed) {
            Qt.callLater(function() { control._clamp(); control._save() })
        }
    }

    Connections {
        target:                 control.parent
        function onWidthChanged()  { control._placed ? control._clamp() : Qt.callLater(control._place) }
        function onHeightChanged() { control._placed ? control._clamp() : Qt.callLater(control._place) }
    }

    // ---- Expanded panel ----
    Rectangle {
        id:             panel
        width:          control.panelWidth
        height:         layout.height + control._margin * 2
        visible:        !control.collapsed
        radius:         ScreenTools.defaultFontPixelWidth * 0.75
        color:          Qt.rgba(qgcPal.window.r, qgcPal.window.g, qgcPal.window.b, 0.92)
        border.color:   qgcPal.groupBorder
        border.width:   1

        // Swallow wheel and clicks that reach the panel background, so scrolling a list that hits
        // its end (or clicking a gap between controls) doesn't zoom or click the map underneath.
        MouseArea {
            anchors.fill:       parent
            acceptedButtons:    Qt.AllButtons
            onWheel:            (wheel) => { wheel.accepted = true }
        }

        ColumnLayout {
            id:         layout
            x:          control._margin
            y:          control._margin
            width:      parent.width - control._margin * 2
            spacing:    control._margin

            // Title bar: drag handle + collapse button
            Item {
                Layout.fillWidth:       true
                Layout.preferredHeight: ScreenTools.defaultFontPixelHeight * 1.8

                MouseArea {
                    anchors.fill:   parent
                    cursorShape:    pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    drag.target:    control
                    drag.minimumX:  0
                    drag.minimumY:  control.minY
                    drag.maximumX:  control.parent ? control.parent.width - control.width : 0
                    drag.maximumY:  control.parent ? control.parent.height - control.height : 0
                    drag.threshold: 0
                    onReleased:     control._save()
                }

                RowLayout {
                    anchors.fill:   parent
                    spacing:        control._margin

                    QGCLabel {
                        text:       "≡"
                        opacity:    0.6
                    }
                    QGCLabel {
                        text:       control.title
                        font.bold:  true
                    }
                    Rectangle {
                        visible:                control.badgeText !== ""
                        Layout.preferredHeight: badgeLabel.height + 4
                        Layout.preferredWidth:  Math.max(Layout.preferredHeight, badgeLabel.width + control._margin)
                        radius:                 Layout.preferredHeight / 2
                        color:                  Qt.rgba(control.badgeColor.r, control.badgeColor.g, control.badgeColor.b, 0.2)

                        QGCLabel {
                            id:                 badgeLabel
                            anchors.centerIn:   parent
                            text:               control.badgeText
                            color:              control.badgeColor
                            font.bold:          true
                            font.pointSize:     ScreenTools.smallFontPointSize
                        }
                    }
                    Item { Layout.fillWidth: true }
                    QGCButton {
                        text:           "−"
                        heightFactor:   0.3
                        onClicked:      control.collapsed = true
                    }
                }
            }

            ColumnLayout {
                id:                 contentColumn
                Layout.fillWidth:   true
                spacing:            control._margin
            }
        }
    }

    // ---- Collapsed pill ----
    // Drag to move (same as the title bar); a click without moving opens the panel again.
    Rectangle {
        id:             pill
        visible:        control.collapsed
        width:          pillRow.width + control._margin * 2
        height:         ScreenTools.defaultFontPixelHeight * 1.9
        radius:         height / 2
        color:          Qt.rgba(qgcPal.window.r, qgcPal.window.g, qgcPal.window.b, 0.92)
        border.color:   pillMouse.containsMouse ? qgcPal.buttonHighlight : qgcPal.groupBorder
        border.width:   1

        Row {
            id:                 pillRow
            anchors.centerIn:   parent
            spacing:            control._margin * 0.6

            QGCLabel { text: "≡"; opacity: 0.6; anchors.verticalCenter: parent.verticalCenter }
            QGCLabel { text: control.title; font.bold: true; anchors.verticalCenter: parent.verticalCenter }
            QGCLabel {
                visible:                control.badgeText !== ""
                text:                   control.badgeText
                color:                  control.badgeColor
                font.bold:              true
                font.pointSize:         ScreenTools.smallFontPointSize
                anchors.verticalCenter: parent.verticalCenter
            }
            QGCLabel { text: "▴"; anchors.verticalCenter: parent.verticalCenter }
        }

        MouseArea {
            id:             pillMouse
            anchors.fill:   parent
            hoverEnabled:   true
            onWheel:        (wheel) => { wheel.accepted = true }
            cursorShape:    pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
            drag.target:    control
            drag.minimumX:  0
            drag.minimumY:  control.minY
            drag.maximumX:  control.parent ? control.parent.width - control.width : 0
            drag.maximumY:  control.parent ? control.parent.height - control.height : 0

            property real _pressX: 0
            property real _pressY: 0

            onPressed: {
                _pressX = control.x
                _pressY = control.y
            }
            onReleased: {
                const moved = Math.abs(control.x - _pressX) + Math.abs(control.y - _pressY)
                if (moved < ScreenTools.defaultFontPixelWidth) {
                    control.collapsed = false
                } else {
                    control._save()
                }
            }
        }
    }
}

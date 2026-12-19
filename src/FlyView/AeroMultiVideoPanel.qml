import QtCore
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtMultimedia

import QGroundControl
import QGroundControl.Controls

// AeroResearch: video of every connected vehicle in a grid. Each vehicle's stream comes from the saved
// video source tied to it (vehicle number or connection, set in 영상 소스 편집). Tapping a tile makes
// that vehicle the active one. Players only run while the panel is open (each stream costs LTE data).
// The window can be moved (drag the title bar) and resized (drag the bottom-right corner); its place and
// size are kept as fractions of the free area, so they survive restarts and screen rotation.
Item {
    id: area

    signal closeRequested()
    signal detachRequested()                // open in its own window (second monitor)

    property bool windowMode: false         // true: fills its own window, not movable/resizable

    Settings {
        id:         geom
        category:   "AeroMultiVideoPanel"
        property real fx: 0
        property real fy: 0
        property real fw: 1
        property real fh: 1
    }

    readonly property real _minW: Math.min(width,  ScreenTools.defaultFontPixelWidth * 40)
    readonly property real _minH: Math.min(height, ScreenTools.defaultFontPixelHeight * 12)

    function _clamp(v, lo, hi) { return Math.max(lo, Math.min(hi, v)) }

    Rectangle {
    id: panel

    x:      area.windowMode ? 0 : area._clamp(geom.fx, 0, 1) * area.width
    y:      area.windowMode ? 0 : area._clamp(geom.fy, 0, 1) * area.height
    width:  area.windowMode ? area.width  : area._clamp(geom.fw * area.width,  area._minW, area.width  - x)
    height: area.windowMode ? area.height : area._clamp(geom.fh * area.height, area._minH, area.height - y)

    property var    _vehicles:      QGroundControl.multiVehicleManager.vehicles
    property var    _activeVehicle: QGroundControl.multiVehicleManager.activeVehicle
    property int    _count:         _vehicles.count
    property int    _cols:          _count <= 1 ? 1 : (_count <= 4 ? 2 : 3)
    property int    _rows:          Math.max(1, Math.ceil(_count / _cols))
    property real   _gap:           ScreenTools.defaultFontPixelWidth / 2

    color:      Qt.rgba(0, 0, 0, 0.85)
    radius:     ScreenTools.defaultFontPixelHeight / 2

    // Swallow clicks so the map below does not get them
    MouseArea { anchors.fill: parent }

    // Title bar: drag to move
    MouseArea {
        anchors.left:   parent.left
        anchors.right:  parent.right
        anchors.top:    parent.top
        height:         header.height + panel._gap * 4
        enabled:        !area.windowMode
        cursorShape:    Qt.SizeAllCursor
        property point _start
        property real  _sx
        property real  _sy
        onPressed: (mouse) => { _start = mapToItem(area, mouse.x, mouse.y); _sx = panel.x; _sy = panel.y }
        onPositionChanged: (mouse) => {
            var p = mapToItem(area, mouse.x, mouse.y)
            geom.fx = area._clamp(_sx + p.x - _start.x, 0, area.width  - panel.width)  / Math.max(1, area.width)
            geom.fy = area._clamp(_sy + p.y - _start.y, 0, area.height - panel.height) / Math.max(1, area.height)
        }
        onDoubleClicked: { geom.fx = 0; geom.fy = 0; geom.fw = 1; geom.fh = 1 }   // back to full size
    }

    RowLayout {
        id:                 header
        anchors.left:       parent.left
        anchors.right:      parent.right
        anchors.top:        parent.top
        anchors.margins:    panel._gap * 2

        QGCLabel {
            text:               qsTr("전체 영상")
            font.bold:          true
            color:              "white"
            Layout.fillWidth:   true
        }
        QGCLabel {
            text:       qsTr("영상을 누르면 그 기체를 선택합니다")
            color:      "#9BA1A6"
            font.pointSize: ScreenTools.smallFontPointSize
        }
        QGCButton {
            text:       qsTr("새 창으로")
            visible:    !area.windowMode && !ScreenTools.isMobile
            onClicked:  area.detachRequested()
        }
        QGCButton {
            text:       area.windowMode ? qsTr("창 닫기") : qsTr("닫기")
            onClicked:  area.closeRequested()
        }
    }

    GridLayout {
        id:                 grid
        anchors.left:       parent.left
        anchors.right:      parent.right
        anchors.top:        header.bottom
        anchors.bottom:     parent.bottom
        anchors.margins:    panel._gap * 2
        columns:            panel._cols
        rowSpacing:         panel._gap
        columnSpacing:      panel._gap

        Repeater {
            model: panel._vehicles

            Rectangle {
                id: tile

                required property var object

                property var    _entry:     aeroVideo.entryForVehicle(object)
                property string _url:       _entry ? aeroVideo.urlFor(_entry) : ""
                property bool   _isActive:  object === panel._activeVehicle

                Layout.fillWidth:       true
                Layout.fillHeight:      true
                Layout.preferredWidth:  (grid.width - grid.columnSpacing * (panel._cols - 1)) / panel._cols
                Layout.preferredHeight: (grid.height - grid.rowSpacing * (panel._rows - 1)) / panel._rows
                color:          "black"
                border.width:   _isActive ? 3 : 1
                border.color:   _isActive ? QGroundControl.globalPalette.colorOrange : "#2A2D31"
                clip:           true

                property bool _reloading: false
                property bool _ready:     false     // player configured (timeout) before the first source

                MediaPlayer {
                    id:             player
                    source:         tile._ready && panel.visible && tile._url !== "" && !tile._reloading ? tile._url : ""
                    videoOutput:    output
                    // Network timeout (set in C++, not settable from QML): lets FFmpeg fall back from UDP to
                    // TCP when RTP over UDP does not get through (LTE). Without it the tile waits forever.
                    Component.onCompleted: {
                        QGroundControl.videoManager.aeroConfigureStreamPlayer(player, 3000)
                        tile._ready = true
                    }
                    onSourceChanged: {
                        if (source.toString() !== "") {
                            play()
                        } else {
                            stop()
                        }
                    }
                    onErrorOccurred: reloadSoon.restart()
                    onMediaStatusChanged: {
                        if (mediaStatus === MediaPlayer.EndOfMedia || mediaStatus === MediaPlayer.InvalidMedia) {
                            reloadSoon.restart()
                        }
                    }
                }

                function _reload() {
                    tile._reloading = true
                    Qt.callLater(function() { tile._reloading = false })
                }

                // After an error / end of stream: a failed RTSP load leaves the player without an engine, so
                // reload the source (clear and set again)
                Timer {
                    id:         reloadSoon
                    interval:   3000
                    onTriggered: {
                        if (panel.visible && tile._url !== "" && player.playbackState !== MediaPlayer.PlayingState) {
                            tile._reload()
                        }
                    }
                }

                // Watchdog: still not playing long after the UDP->TCP fallback would have happened
                Timer {
                    interval:   20000
                    repeat:     true
                    running:    panel.visible && tile._url !== "" && player.playbackState !== MediaPlayer.PlayingState
                    onTriggered: tile._reload()
                }

                VideoOutput {
                    id:             output
                    anchors.fill:   parent
                    anchors.margins: tile.border.width
                    fillMode:       VideoOutput.PreserveAspectFit
                }

                QGCLabel {
                    anchors.centerIn:   parent
                    width:              parent.width * 0.85
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode:           Text.WordWrap
                    color:              "#9BA1A6"
                    visible:            player.playbackState !== MediaPlayer.PlayingState || player.mediaStatus === MediaPlayer.LoadingMedia
                    text: tile._url === "" ? qsTr("영상 소스 편집에서 이 기체 번호(%1)를 지정하세요").arg(tile.object.id)
                        : (player.error !== MediaPlayer.NoError ? qsTr("영상을 받지 못했습니다. 다시 연결하는 중…")
                                                               : qsTr("영상 연결 중…"))
                }

                Rectangle {
                    anchors.left:       parent.left
                    anchors.top:        parent.top
                    anchors.margins:    panel._gap
                    width:              idLabel.implicitWidth + panel._gap * 3
                    height:             idLabel.implicitHeight + panel._gap
                    radius:             height / 2
                    color:              tile._isActive ? QGroundControl.globalPalette.colorOrange : Qt.rgba(0, 0, 0, 0.6)

                    QGCLabel {
                        id:                 idLabel
                        anchors.centerIn:   parent
                        text:               tile.object.aeroName + (tile.object.armed ? qsTr(" · 시동") : "")
                        color:              tile._isActive ? "black" : "white"
                        font.bold:          true
                    }
                }

                MouseArea {
                    anchors.fill:   parent
                    onClicked: {
                        if (!tile._isActive) {
                            QGroundControl.multiVehicleManager.activeVehicle = tile.object
                        }
                    }
                }
            }
        }
    }

    // Bottom-right corner: drag to resize
    Rectangle {
        anchors.right:  parent.right
        anchors.bottom: parent.bottom
        width:          ScreenTools.defaultFontPixelHeight * 1.6
        height:         width
        color:          "transparent"
        z:              10
        visible:        !area.windowMode

        QGCLabel {
            anchors.right:      parent.right
            anchors.bottom:     parent.bottom
            anchors.margins:    2
            text:               "◢"
            color:              "#9BA1A6"
        }

        MouseArea {
            anchors.fill:   parent
            anchors.margins: -ScreenTools.defaultFontPixelHeight * 0.4     // easier to hit with a finger
            cursorShape:    Qt.SizeFDiagCursor
            property point _start
            property real  _sw
            property real  _sh
            onPressed: (mouse) => { _start = mapToItem(area, mouse.x, mouse.y); _sw = panel.width; _sh = panel.height }
            onPositionChanged: (mouse) => {
                var p = mapToItem(area, mouse.x, mouse.y)
                geom.fw = area._clamp(_sw + p.x - _start.x, area._minW, area.width  - panel.x) / Math.max(1, area.width)
                geom.fh = area._clamp(_sh + p.y - _start.y, area._minH, area.height - panel.y) / Math.max(1, area.height)
            }
        }
    }
    }
}

import QtQuick
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

// AeroResearch: arm-to-disarm flight timer, always on the fly view.
// Runs while armed; after disarm the last flight time stays until the next arm.
Rectangle {
    id: control

    property var    _vehicle:       QGroundControl.multiVehicleManager.activeVehicle
    // Vehicle restarts flightTime on arm and stops it on disarm
    property var    _timeFact:      _vehicle ? _vehicle.getFact("flightTime") : null
    readonly property bool  _armed:     !!_vehicle && _vehicle.armed
    readonly property real  _seconds:   _timeFact && !isNaN(_timeFact.rawValue) ? _timeFact.rawValue : 0
    readonly property bool  _hasLast:   !_armed && _seconds > 0
    readonly property real  _u:         ScreenTools.defaultFontPixelHeight

    function _hms(sec) {
        var s = Math.max(0, Math.floor(sec))
        var h = Math.floor(s / 3600)
        var m = Math.floor((s % 3600) / 60)
        s = s % 60
        function two(n) { return (n < 10 ? "0" : "") + n }
        return two(h) + ":" + two(m) + ":" + two(s)
    }

    visible:        _armed || _hasLast
    width:          row.implicitWidth + _u * 1.2
    height:         _u * 2
    radius:         height / 2
    color:          Qt.rgba(0.07, 0.08, 0.09, 0.85)
    border.color:   _armed ? "#3DDC84" : Qt.rgba(1, 1, 1, 0.15)

    RowLayout {
        id:                 row
        anchors.centerIn:   parent
        spacing:            control._u * 0.4

        Rectangle {
            Layout.preferredWidth:  control._u * 0.55
            Layout.preferredHeight: width
            radius:                 width / 2
            color:                  control._armed ? "#3DDC84" : "#9BA1A6"
            SequentialAnimation on opacity {
                running:        control._armed
                loops:          Animation.Infinite
                alwaysRunToEnd: true
                NumberAnimation { to: 0.3; duration: 600 }
                NumberAnimation { to: 1.0; duration: 600 }
            }
        }
        QGCLabel {
            text:           control._armed ? qsTr("비행 시간") : qsTr("마지막 비행")
            color:          "#9BA1A6"
            font.pointSize: ScreenTools.smallFontPointSize
        }
        QGCLabel {
            text:           control._hms(control._seconds)
            color:          control._armed ? "#EEF1F3" : "#C9CDD1"
            font.family:    ScreenTools.fixedFontFamily
            font.bold:      true
            font.pointSize: ScreenTools.mediumFontPointSize
        }
    }
}

import QtQuick
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

// AeroResearch: 다중 관제 — one table for every connected vehicle (mode, arm state, battery, altitude,
// speed, link, mission progress) and the warnings of all vehicles in one place. Tapping a row selects
// that vehicle; the tool strip, confirmations and video then act on it as in the normal Fly view.
Rectangle {
    id: panel

    property var    _vehicles:      QGroundControl.multiVehicleManager.vehicles
    property var    _activeVehicle: QGroundControl.multiVehicleManager.activeVehicle
    readonly property real _u:      ScreenTools.defaultFontPixelWidth
    readonly property color _accent:  "#2F7CF6"
    readonly property color _muted:   "#8E949B"
    readonly property color _warn:    "#FFB547"
    readonly property color _bad:     "#FF5A5A"
    readonly property color _good:    "#3ECF7A"

    // Column widths (shared by the header and the rows)
    readonly property real _cName:  _u * 11
    readonly property real _cMode:  _u * 8
    readonly property real _cBatt:  _u * 9
    readonly property real _cAlt:   _u * 6
    readonly property real _cSpd:   _u * 6
    readonly property real _cLink:  _u * 5
    readonly property real _cMis:   _u * 6

    implicitWidth:  content.implicitWidth + _u * 2
    implicitHeight: content.implicitHeight + _u * 2
    color:          "#1C1F24"
    border.color:   "#2C3138"
    border.width:   1
    radius:         ScreenTools.defaultFontPixelHeight * 0.5

    function _battery(v) {
        if (!v || !v.batteries || v.batteries.count === 0) {
            return -1
        }
        var b = v.batteries.get(0)
        return b && b.percentRemaining ? b.percentRemaining.rawValue : -1
    }
    function _num(f, digits) {
        if (!f || isNaN(f.rawValue)) {
            return "-"
        }
        return Number(f.rawValue).toFixed(digits)
    }

    // Swallow clicks so the map below does not get them
    MouseArea { anchors.fill: parent }

    ColumnLayout {
        id:                 content
        anchors.left:       parent.left
        anchors.top:        parent.top
        anchors.margins:    panel._u
        spacing:            panel._u * 0.4

        RowLayout {
            Layout.fillWidth: true
            QGCLabel {
                text:           qsTr("다중 관제 · %1대").arg(panel._vehicles.count)
                font.bold:      true
                color:          "white"
                Layout.fillWidth: true
            }
            QGCLabel {
                text:           qsTr("줄을 누르면 그 기체를 조종합니다")
                font.pointSize: ScreenTools.smallFontPointSize
                color:          panel._muted
            }
        }

        // Header
        Row {
            spacing: 0
            Repeater {
                model: [ [qsTr("기체"), panel._cName], [qsTr("모드"), panel._cMode], [qsTr("배터리"), panel._cBatt],
                         [qsTr("고도 m"), panel._cAlt], [qsTr("속도"), panel._cSpd], [qsTr("링크"), panel._cLink], [qsTr("임무"), panel._cMis] ]
                QGCLabel {
                    width:          modelData[1]
                    leftPadding:    panel._u * 0.6
                    text:           modelData[0]
                    font.pointSize: ScreenTools.smallFontPointSize
                    color:          panel._muted
                }
            }
        }

        Repeater {
            model: panel._vehicles

            Rectangle {
                id: row

                required property var object
                readonly property bool  _sel:   object === panel._activeVehicle
                readonly property real  _bat:   panel._battery(object)
                readonly property bool  _lost:  object.vehicleLinkManager ? object.vehicleLinkManager.communicationLost : false
                readonly property var   _mm:    object.missionManager

                width:  rowContent.implicitWidth
                height: ScreenTools.defaultFontPixelHeight * 2.2
                radius: ScreenTools.defaultFontPixelHeight * 0.3
                color:  _sel ? "#18263D" : (rowMouse.containsMouse ? "#22262B" : "transparent")
                border.color: _sel ? panel._accent : "transparent"
                border.width: 1

                Row {
                    id:                     rowContent
                    anchors.verticalCenter: parent.verticalCenter

                    // Name with arm state dot
                    Item {
                        width: panel._cName; height: nameLabel.implicitHeight
                        Rectangle {
                            id: armDot
                            x: panel._u * 0.6; anchors.verticalCenter: parent.verticalCenter
                            width: panel._u * 0.9; height: width; radius: width / 2
                            color: row.object.armed ? panel._bad : "#5E646B"
                        }
                        QGCLabel {
                            id: nameLabel
                            anchors.left: armDot.right; anchors.leftMargin: panel._u * 0.5
                            anchors.right: parent.right
                            text: row.object.aeroName
                            elide: Text.ElideRight
                            font.bold: row._sel
                            color: "white"
                        }
                    }
                    QGCLabel { width: panel._cMode; leftPadding: panel._u * 0.6; text: row.object.flightMode; elide: Text.ElideRight; color: "white" }
                    Item {
                        width: panel._cBatt; height: battLabel.implicitHeight
                        Rectangle {
                            id: battBar
                            x: panel._u * 0.6; anchors.verticalCenter: parent.verticalCenter
                            width: panel._u * 3.6; height: panel._u * 0.7; radius: height / 2; color: "#2A2F35"
                            Rectangle {
                                height: parent.height; radius: parent.radius
                                width: row._bat < 0 ? 0 : parent.width * Math.min(100, row._bat) / 100
                                color: row._bat < 0 ? "transparent" : (row._bat < 25 ? panel._bad : (row._bat < 40 ? panel._warn : panel._good))
                            }
                        }
                        QGCLabel {
                            id: battLabel
                            anchors.left: battBar.right; anchors.leftMargin: panel._u * 0.4
                            text: row._bat < 0 ? "-" : Math.round(row._bat) + "%"
                            color: row._bat >= 0 && row._bat < 25 ? panel._bad : "white"
                        }
                    }
                    QGCLabel { width: panel._cAlt; leftPadding: panel._u * 0.6; text: panel._num(row.object.altitudeRelative, 1); color: "white" }
                    QGCLabel { width: panel._cSpd; leftPadding: panel._u * 0.6; text: panel._num(row.object.groundSpeed, 1); color: "white" }
                    QGCLabel { width: panel._cLink; leftPadding: panel._u * 0.6; text: row._lost ? qsTr("끊김") : qsTr("정상"); color: row._lost ? panel._bad : panel._good }
                    QGCLabel {
                        width: panel._cMis; leftPadding: panel._u * 0.6
                        // ArduPilot lists home as item 0, so count from 1 the way the plan editor does
                        text: !row._mm || row._mm.aeroItemCount <= 1 ? "-"
                              : (row._mm.aeroCurrentIndex > 0 ? (row._mm.aeroCurrentIndex + "/" + (row._mm.aeroItemCount - 1))
                                                              : qsTr("%1개").arg(row._mm.aeroItemCount - 1))
                        color: row._mm && row._mm.aeroCurrentIndex > 0 ? panel._accent : "white"
                    }
                }

                MouseArea {
                    id:             rowMouse
                    anchors.fill:   parent
                    hoverEnabled:   true
                    onClicked: {
                        if (!row._sel) {
                            QGroundControl.multiVehicleManager.activeVehicle = row.object
                        }
                    }
                }
            }
        }

        // Warnings of every vehicle in one place
        Repeater {
            model: panel._vehicles
            QGCLabel {
                required property var object
                readonly property real _bat:  panel._battery(object)
                readonly property bool _lost: object.vehicleLinkManager ? object.vehicleLinkManager.communicationLost : false
                readonly property string _msg: _lost ? qsTr("통신 끊김")
                                              : (_bat >= 0 && _bat < 25 ? qsTr("배터리 %1%").arg(Math.round(_bat)) : "")
                visible:        _msg !== ""
                text:           "⚠ " + object.aeroName + " · " + _msg
                color:          _lost || (_bat >= 0 && _bat < 25) ? panel._bad : panel._warn
                font.pointSize: ScreenTools.smallFontPointSize
            }
        }
    }
}

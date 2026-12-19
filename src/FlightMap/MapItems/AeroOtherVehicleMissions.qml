import QtQuick
import QtLocation
import QtPositioning

import QGroundControl
import QGroundControl.Controls

// AeroResearch: missions of the vehicles that are not selected, drawn in grey so only the selected vehicle's
// mission stands out. Uses the mission last synced with each vehicle (downloaded at connect or uploaded).
MapItemView {
    id: control

    property var map

    readonly property var   _activeVehicle: QGroundControl.multiVehicleManager.activeVehicle
    readonly property color _grey:          "#A7ADB3"

    model: QGroundControl.multiVehicleManager.vehicles

    delegate: MapItemGroup {
        id: group

        required property var object

        property var _path: object && object.missionManager ? object.missionManager.aeroPath : []

        visible: object !== control._activeVehicle && _path.length > 0

        MapPolyline {
            line.width: 3
            line.color: control._grey
            opacity:    0.8
            path:       group._path
            z:          QGroundControl.zOrderWaypointLines - 1
        }

        MapItemView {
            model: group._path

            delegate: MapQuickItem {
                required property var modelData
                coordinate:     modelData
                anchorPoint.x:  dot.width / 2
                anchorPoint.y:  dot.height / 2
                z:              QGroundControl.zOrderWaypointLines - 1
                sourceItem: Rectangle {
                    id:             dot
                    width:          ScreenTools.defaultFontPixelHeight * 0.6
                    height:         width
                    radius:         width / 2
                    color:          control._grey
                    border.color:   "#4A4F55"
                    border.width:   1
                }
            }
        }

        // Vehicle number at the end of its route
        MapQuickItem {
            coordinate:     group._path.length > 0 ? group._path[group._path.length - 1] : QtPositioning.coordinate()
            anchorPoint.x:  0
            anchorPoint.y:  tag.height + ScreenTools.defaultFontPixelHeight * 0.3
            z:              QGroundControl.zOrderWaypointLines - 1
            sourceItem: Rectangle {
                id:         tag
                width:      tagLabel.implicitWidth + ScreenTools.defaultFontPixelWidth
                height:     tagLabel.implicitHeight + ScreenTools.defaultFontPixelHeight * 0.2
                radius:     height / 2
                color:      control._grey
                QGCLabel {
                    id:                 tagLabel
                    anchors.centerIn:   parent
                    text:               qsTr("%1 임무").arg(group.object.aeroName)
                    color:              "black"
                    font.pointSize:     ScreenTools.smallFontPointSize
                }
            }
        }
    }
}

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

// AeroResearch: active vehicle selector shown as a pill ("기체 N ▾"). The active vehicle is the one that
// receives commands and plan uploads. Used pinned in the Fly toolbar and next to Upload in the Plan toolbar.
Rectangle {
    id: control

    property string prefix:             ""          // e.g. "업로드 대상: "
    property bool   compact:            false

    property var    _activeVehicle:     QGroundControl.multiVehicleManager.activeVehicle
    property var    _vehicles:          QGroundControl.multiVehicleManager.vehicles
    property bool   _multipleVehicles:  _vehicles.count > 1

    implicitWidth:  row.implicitWidth + ScreenTools.defaultFontPixelWidth * 1.5
    implicitHeight: row.implicitHeight + ScreenTools.defaultFontPixelHeight * 0.4
    radius:         height / 2
    color:          _multipleVehicles ? qgcPal.colorOrange : "transparent"
    border.width:   1
    border.color:   _multipleVehicles ? qgcPal.colorOrange : qgcPal.text
    visible:        !!_activeVehicle

    QGCPalette { id: qgcPal }

    RowLayout {
        id:                 row
        anchors.centerIn:   parent
        spacing:            ScreenTools.defaultFontPixelWidth / 2

        QGCLabel {
            text:       control._activeVehicle ? (control.compact ? "" : control.prefix) + qsTr("기체 %1").arg(control._activeVehicle.id) : ""
            color:      control._multipleVehicles ? "black" : qgcPal.text
            font.bold:  true
        }
        QGCLabel {
            text:       "▾"
            visible:    control._multipleVehicles
            color:      "black"
            font.bold:  true
        }
    }

    MouseArea {
        anchors.fill:   parent
        enabled:        control._multipleVehicles
        onClicked:      mainWindow.showIndicatorDrawer(vehicleListDrawer, control)
    }

    Component {
        id: vehicleListDrawer

        ToolIndicatorPage {
            contentComponent: Component {
                ColumnLayout {
                    spacing: ScreenTools.defaultFontPixelHeight / 2

                    QGCLabel {
                        text:       qsTr("조종·임무 업로드할 기체 선택")
                        font.bold:  true
                    }

                    Repeater {
                        model: control._vehicles

                        QGCButton {
                            required property var object
                            Layout.fillWidth:   true
                            Layout.minimumWidth: ScreenTools.defaultFontPixelWidth * 22
                            text:       qsTr("기체 %1").arg(object.id) + (object === control._activeVehicle ? qsTr("  (현재)") : "")
                            primary:    object === control._activeVehicle
                            onClicked: {
                                // Switch first: closing the drawer unloads this delegate's context
                                if (object !== control._activeVehicle) {
                                    QGroundControl.multiVehicleManager.activeVehicle = object
                                }
                                mainWindow.closeIndicatorDrawer()
                            }
                        }
                    }
                }
            }
        }
    }
}

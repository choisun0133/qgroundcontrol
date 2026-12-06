import QtQuick

import QGroundControl
import QGroundControl.Controls
import QGroundControl.Toolbar

Item {
    objectName:    "flyViewToolBarIndicators"
    implicitWidth: mainLayout.width + _widthMargin

    property var  _activeVehicle:           QGroundControl.multiVehicleManager.activeVehicle
    property real _toolIndicatorMargins:    ScreenTools.defaultFontPixelHeight * 0.66
    property real _widthMargin:             _toolIndicatorMargins * 2

    // Stock indicators already covered by AeroStatusGroup
    readonly property var _replacedIndicators: [ "VehicleGPSIndicator.qml", "TelemetryRSSIIndicator.qml", "RCRSSIIndicator.qml", "BatteryIndicator.qml" ]

    function _filteredIndicators(list) {
        var out = []
        for (var i = 0; i < list.length; i++) {
            var url = String(list[i])
            var replaced = false
            for (var j = 0; j < _replacedIndicators.length; j++) {
                if (url.endsWith("/" + _replacedIndicators[j])) {
                    replaced = true
                }
            }
            if (!replaced) {
                out.push(list[i])
            }
        }
        return out
    }

    Row {
        id:                 mainLayout
        anchors.margins:    _toolIndicatorMargins
        anchors.left:       parent.left
        anchors.top:        parent.top
        anchors.bottom:     parent.bottom
        spacing:            ScreenTools.defaultFontPixelWidth * 1.75

        // AeroResearch: telemetry / RC / LTE / GPS / battery in one group (replaces the stock indicators below)
        AeroStatusGroup {
            anchors.top:    parent.top
            anchors.bottom: parent.bottom
            // Narrow windows: drop the chips that only say "not used" (사용 안 함)
            compact:        Window.width > 0 && Window.width < ScreenTools.defaultFontPixelHeight * 80
        }

        Repeater {
            id:     appRepeater
            model:  QGroundControl.corePlugin.toolBarIndicators
            Loader {
                anchors.top:        parent.top
                anchors.bottom:     parent.bottom
                source:             modelData
                visible:            item.showIndicator
            }
        }

        Repeater {
            id:     toolIndicatorsRepeater
            model:  _activeVehicle ? _filteredIndicators(_activeVehicle.toolIndicators) : []

            Loader {
                anchors.top:        parent.top
                anchors.bottom:     parent.bottom
                source:             modelData
                visible:            item.showIndicator
            }
        }

        // AeroResearch: armed state at the far right of the toolbar (filled red pill while armed)
        Item {
            anchors.top:    parent.top
            anchors.bottom: parent.bottom
            width:          armedPill.width
            visible:        !!_activeVehicle

            Rectangle {
                id:                     armedPill
                anchors.verticalCenter: parent.verticalCenter
                width:                  armedLabel.contentWidth + ScreenTools.defaultFontPixelWidth * 2
                height:                 ScreenTools.defaultFontPixelHeight * 1.8
                radius:                 height / 2
                color:                  _activeVehicle && _activeVehicle.armed ? "#D93636" : "transparent"
                border.color:           _activeVehicle && _activeVehicle.armed ? "#D93636" : "#2A2D31"
                QGCLabel {
                    id:                 armedLabel
                    anchors.centerIn:   parent
                    text:               _activeVehicle && _activeVehicle.armed ? qsTr("시동 걸림") : qsTr("시동 꺼짐")
                    color:              _activeVehicle && _activeVehicle.armed ? "#FFFFFF" : "#9BA1A6"
                    font.bold:          true
                }
            }
        }
    }
}

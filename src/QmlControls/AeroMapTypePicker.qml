import QtQuick
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

// AeroResearch: quick map picker on the fly / plan map. Sets the same provider + type the
// Settings → 지도 page uses, so the choice is saved and every map follows it.
Item {
    id:             control
    implicitWidth:  button.width
    implicitHeight: button.height

    readonly property real  _u:         ScreenTools.defaultFontPixelHeight
    readonly property var   _settings:  QGroundControl.settingsManager.flightMapSettings
    readonly property string _current:  _settings.mapProvider.rawValue + " " + _settings.mapType.rawValue
    property bool _open: false

    readonly property var _choices: [
        { label: qsTr("VWorld 위성"),       provider: "VWorld", type: "Satellite Map" },
        { label: qsTr("VWorld 일반"),       provider: "VWorld", type: "Street Map" },
        { label: qsTr("VWorld 회색"),       provider: "VWorld", type: "Gray Map" },
        { label: qsTr("VWorld 야간"),       provider: "VWorld", type: "Night Map" },
        { label: qsTr("구글 위성"),         provider: "Google", type: "Satellite" },
        { label: qsTr("구글 하이브리드"),   provider: "Google", type: "Hybrid" },
        { label: qsTr("Bing 하이브리드"),   provider: "Bing",   type: "Hybrid" },
        { label: qsTr("Esri 위성"),         provider: "Esri",   type: "World Satellite" }
    ]
    // Only providers compiled into this build (e.g. no Google maps in some builds)
    readonly property var _available: {
        var providers = QGroundControl.mapEngineManager.mapProviderList
        return _choices.filter(function(c) {
            return providers.indexOf(c.provider) >= 0
                    && QGroundControl.mapEngineManager.mapTypeList(c.provider).indexOf(c.type) >= 0
        })
    }
    function _labelOf(full) {
        for (var i = 0; i < _choices.length; i++) {
            if (_choices[i].provider + " " + _choices[i].type === full) {
                return _choices[i].label
            }
        }
        return full
    }
    function _select(choice) {
        // Type first: the map refreshes on each change and provider + old type may not exist
        _settings.mapType.rawValue = choice.type
        _settings.mapProvider.rawValue = choice.provider
        _open = false
    }

    Rectangle {
        id:             button
        width:          buttonRow.implicitWidth + control._u * 0.9
        height:         control._u * 2
        radius:         height / 2
        color:          Qt.rgba(0.07, 0.08, 0.09, 0.85)
        border.color:   control._open ? QGroundControl.globalPalette.brandingBlue : Qt.rgba(1, 1, 1, 0.15)

        RowLayout {
            id:                 buttonRow
            anchors.centerIn:   parent
            spacing:            control._u * 0.3
            QGCColoredImage {
                Layout.preferredWidth:  control._u * 1.1
                Layout.preferredHeight: control._u * 1.1
                source:                 "/InstrumentValueIcons/layers.svg"
                color:                  "#EEF1F3"
                sourceSize.height:      height
            }
            QGCLabel {
                text:           control._labelOf(control._current)
                color:          "#EEF1F3"
                font.pointSize: ScreenTools.smallFontPointSize
            }
        }

        QGCMouseArea {
            anchors.fill:       parent
            preventStealing:    true
            onClicked:          control._open = !control._open
        }
    }

    Rectangle {
        id:                 menu
        visible:            control._open
        anchors.left:       button.left
        anchors.top:        button.bottom
        anchors.topMargin:  control._u * 0.3
        width:              menuColumn.implicitWidth + control._u
        height:             menuColumn.implicitHeight + control._u * 0.6
        radius:             control._u * 0.5
        color:              Qt.rgba(0.07, 0.08, 0.09, 0.95)
        border.color:       Qt.rgba(1, 1, 1, 0.15)
        z:                  10

        // Swallow clicks and wheel on the menu background so they never reach the map
        // (plan view would add a waypoint behind the menu)
        MouseArea {
            anchors.fill:       parent
            acceptedButtons:    Qt.AllButtons
            preventStealing:    true
            onWheel: (wheel) => { wheel.accepted = true }
        }

        ColumnLayout {
            id:                 menuColumn
            anchors.centerIn:   parent
            spacing:            control._u * 0.15

            QGCLabel {
                text:           qsTr("지도 선택")
                color:          "#9BA1A6"
                font.pointSize: ScreenTools.smallFontPointSize
            }
            Repeater {
                model: control._available
                QGCButton {
                    Layout.fillWidth:   true
                    text:               modelData.label
                    heightFactor:       0.35
                    checkable:          true
                    checked:            control._current === modelData.provider + " " + modelData.type
                    onClicked:          control._select(modelData)
                }
            }
            QGCLabel {
                Layout.maximumWidth:    control._u * 14
                wrapMode:               Text.WordWrap
                visible:                control._settings.mapProvider.rawValue === "VWorld"
                text:                   qsTr("VWorld는 회사 지도 중계 서버로 받아옵니다 (대한민국 범위).")
                color:                  "#9BA1A6"
                font.pointSize:         ScreenTools.smallFontPointSize
            }
        }
    }
}

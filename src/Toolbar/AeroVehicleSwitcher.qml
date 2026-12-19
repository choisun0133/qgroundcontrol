import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs

import QGroundControl
import QGroundControl.Controls

// AeroResearch: active vehicle selector shown as a pill ("<vehicle name> ▾"). The active vehicle is the one that
// receives commands and plan uploads. Used pinned in the Fly toolbar and next to Upload in the Plan toolbar.
Rectangle {
    id: control

    property string prefix:             ""          // e.g. "업로드 대상: "
    property bool   compact:            false
    property var    planMasterController: null  // Plan view: keeps each vehicle's plan separate when switching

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
            text:       control._activeVehicle ? (control.compact ? "" : control.prefix) + control._activeVehicle.aeroName : ""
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

    function _connected(vehicle) {
        for (var i = 0; i < _vehicles.count; i++) {
            if (_vehicles.get(i) === vehicle) {
                return true
            }
        }
        return false
    }

    function _setActive(vehicle) {
        if (vehicle && vehicle !== QGroundControl.multiVehicleManager.activeVehicle) {
            QGroundControl.multiVehicleManager.activeVehicle = vehicle
        }
    }

    // In the Plan view the editor holds one plan, for the active vehicle. Clear it before switching so the
    // next vehicle's own mission is shown instead of carrying this plan over (which mixed routes up).
    function switchTo(vehicle) {
        if (!vehicle || vehicle === _activeVehicle) {
            return
        }
        var pmc = planMasterController
        if (!pmc || pmc.offline || !pmc.containsItems) {
            _setActive(vehicle)
            return
        }
        if (!pmc.dirtyForUpload && !pmc.dirtyForSave) {
            // This plan is already on the current vehicle and saved
            pmc.clearEditor()
            _setActive(vehicle)
            return
        }
        var fromId = _activeVehicle ? _activeVehicle.aeroName : "-"
        var msg = pmc.dirtyForUpload
            ? qsTr("%1에 아직 업로드하지 않은 경로가 있습니다.\n%2(으)로 바꾸면 이 경로는 편집기에서 지워집니다. 바꿀까요?\n\n"
                   + "경로를 지키려면 취소한 뒤 먼저 업로드하세요.").arg(fromId).arg(vehicle.aeroName)
            : qsTr("%1의 경로는 업로드됐지만 파일로 저장하지 않았습니다.\n%2(으)로 바꾸면 편집기에서 지워지고, 나중에 기체에서 다시 불러오면 "
                   + "서베이·회랑 같은 패턴 설정은 일반 경유점으로만 돌아옵니다. 바꿀까요?\n\n패턴 설정을 지키려면 취소한 뒤 먼저 저장하세요.").arg(fromId).arg(vehicle.aeroName)
        QGroundControl.showMessageDialog(control, pmc.dirtyForUpload ? qsTr("업로드하지 않은 경로") : qsTr("저장하지 않은 경로"),
            msg,
            Dialog.Yes | Dialog.Cancel,
            function() {
                if (!control._connected(vehicle)) {
                    return
                }
                pmc.clearEditor()
                control._setActive(vehicle)
            })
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

                        ColumnLayout {
                            id:                 vrow
                            required property var object
                            property bool       _editing: false
                            Layout.fillWidth:   true
                            spacing:            ScreenTools.defaultFontPixelHeight / 4

                            RowLayout {
                                Layout.fillWidth:   true
                                spacing:            ScreenTools.defaultFontPixelWidth / 2

                                QGCButton {
                                    Layout.fillWidth:   true
                                    Layout.minimumWidth: ScreenTools.defaultFontPixelWidth * 22
                                    // Connection(s) the vehicle is heard on: a vehicle on two connections (e.g. two
                                    // relay ports) gets its commands and missions sent on only one of them
                                    property var _links: vrow.object.vehicleLinkManager ? vrow.object.vehicleLinkManager.linkNames : []
                                    text:       vrow.object.aeroName + " (" + vrow.object.id + ")"
                                                + (vrow.object === control._activeVehicle ? qsTr("  (현재)") : "")
                                                + (_links.length > 0 ? "  ·  " + _links.join(", ") : "")
                                                + (_links.length > 1 ? qsTr("  ⚠ 연결 %1개").arg(_links.length) : "")
                                    primary:    vrow.object === control._activeVehicle
                                    onClicked: {
                                        // Capture before closing: closing the drawer unloads this delegate's context
                                        var target = vrow.object
                                        var switcher = control
                                        mainWindow.closeIndicatorDrawer()
                                        switcher.switchTo(target)
                                    }
                                }
                                QGCButton {
                                    text:       vrow._editing ? qsTr("취소") : qsTr("이름")
                                    onClicked: {
                                        vrow._editing = !vrow._editing
                                        if (vrow._editing) {
                                            nameField.text = vrow.object.aeroCustomName !== "" ? vrow.object.aeroCustomName : vrow.object.aeroName
                                            nameField.forceActiveFocus()
                                        }
                                    }
                                }
                            }

                            RowLayout {
                                visible:            vrow._editing
                                Layout.fillWidth:   true
                                spacing:            ScreenTools.defaultFontPixelWidth / 2

                                QGCTextField {
                                    id:                 nameField
                                    Layout.fillWidth:   true
                                    placeholderText:    qsTr("예: 드론03 (비우면 기본 이름)")
                                    maximumLength:      24
                                    onAccepted:         saveButton.clicked()
                                }
                                QGCButton {
                                    id:         saveButton
                                    text:       qsTr("저장")
                                    onClicked: {
                                        vrow.object.setAeroCustomName(nameField.text)
                                        vrow._editing = false
                                    }
                                }
                            }
                        }
                    }

                    QGCLabel {
                        text:               qsTr("이름은 이 기기에 기체 번호별로 저장됩니다. 비우면 영상 소스 이름이나 \"기체 N\"으로 보입니다.")
                        font.pointSize:     ScreenTools.smallFontPointSize
                        color:              "#9BA1A6"
                        wrapMode:           Text.WordWrap
                        Layout.fillWidth:   true
                        Layout.maximumWidth: ScreenTools.defaultFontPixelWidth * 40
                    }
                }
            }
        }
    }
}

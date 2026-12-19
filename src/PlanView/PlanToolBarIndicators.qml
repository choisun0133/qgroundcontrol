import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs

import QGroundControl
import QGroundControl.Controls
import QGroundControl.FactControls

// Toolbar for Plan View
RowLayout {
    required property var planMasterController
    property bool showRallyPointsHelp: false
    property bool compact: false             // AeroResearch: icon-only buttons on narrow screens

    signal toolbarButtonClicked()

    id: root
    spacing: ScreenTools.defaultFontPixelWidth

    property var _planMasterController: planMasterController
    property var _missionController: _planMasterController.missionController
    property var _geoFenceController: _planMasterController.geoFenceController
    property var _rallyPointController: _planMasterController.rallyPointController
    property bool _controllerOffline: _planMasterController.offline
    property var _saveDirty: _planMasterController.dirtyForSave
    property var _uploadDirty: _planMasterController.dirtyForUpload
    property var _syncInProgress: _planMasterController.syncInProgress
    property var _visualItems: _missionController.visualItems
    property bool _hasPlanItems: _planMasterController.containsItems

    readonly property real _margins: ScreenTools.defaultFontPixelWidth

    // AeroResearch: the plan always goes to the active vehicle (top bar selector), not to vehicles
    // checked in the multi-vehicle list. Show the target and, with several vehicles, confirm it first.
    property var  _targetVehicle:       QGroundControl.multiVehicleManager.activeVehicle
    property bool _multipleVehicles:    QGroundControl.multiVehicleManager.vehicles.count > 1
    property int  _targetChanges:       0     // counts every active vehicle change (also A -> B -> A, reconnects)

    Connections {
        target: QGroundControl.multiVehicleManager
        function onActiveVehicleChanged() { root._targetChanges++ }
    }

    function _uploadClicked() {
        if (!_targetVehicle) {
            return
        }
        if (!_multipleVehicles) {
            _planMasterController.upload()
            return
        }
        var target      = _targetVehicle
        var targetId    = target.id
        var changesAtAsk = _targetChanges
        QGroundControl.showMessageDialog(root, qsTr("업로드 대상 확인"),
            qsTr("이 경로를 기체 %1에만 업로드합니다.\n\n"
                 + "다른 기체에 올리려면 취소한 뒤 상단의 기체 선택에서 기체를 바꾸세요. "
                 + "다중 기체 목록의 선택(테두리)은 업로드 대상과 관계없습니다.").arg(targetId),
            Dialog.Yes | Dialog.Cancel,
            function() {
                // The active vehicle may have changed (or reconnected as a new object) while the dialog was open
                var v = QGroundControl.multiVehicleManager.activeVehicle
                if (!v || v !== target || root._targetChanges !== changesAtAsk) {
                    QGroundControl.showMessageDialog(root, qsTr("업로드 취소"),
                        qsTr("확인하는 동안 선택된 기체가 바뀌어 업로드하지 않았습니다. 다시 눌러 주세요."))
                    return
                }
                _planMasterController.upload()
            })
    }

    function _downloadClicked() {
        if (_saveDirty) {
            QGroundControl.showMessageDialog(root, qsTr("Download"),
                                         qsTr("You have unsaved changes. Downloading from the Vehicle will lose these changes. Are you sure?"),
                                         Dialog.Yes | Dialog.Cancel,
                                         function() { _planMasterController.loadFromVehicle() })
        } else {
            _planMasterController.loadFromVehicle()
        }
    }

    function _openButtonClicked() {
        // Unsent changes don't matter when offline or when the plan is safely saved to a file
        let planSafeOnDisk = !_saveDirty && _planMasterController.currentPlanFile !== ""
        let unsentChanges = _uploadDirty && !_controllerOffline && !planSafeOnDisk
        if (_saveDirty || unsentChanges) {
            let msg
            if (_saveDirty && unsentChanges) {
                msg = qsTr("You have unsaved/unsent changes. Loading a new Plan will lose these changes. Are you sure?")
            } else if (_saveDirty) {
                msg = qsTr("You have unsaved changes. Loading a new Plan will lose these changes. Are you sure?")
            } else {
                msg = qsTr("You have unsent changes. Loading a new Plan will lose these changes. Are you sure?")
            }
            QGroundControl.showMessageDialog(root, qsTr("Open Plan"),
                                        msg,
                                        Dialog.Yes | Dialog.Cancel,
                                        function() { _planMasterController.loadFromSelectedFile() } )
        } else {
            _planMasterController.loadFromSelectedFile()
        }
    }

    function _saveButtonClicked() {
        if (_planMasterController.currentPlanFile === "") {
            _planMasterController.saveToSelectedFile()
        } else {
            _planMasterController.saveToCurrent()
        }
    }

    function _saveAsKMLClicked() {
        // Don't save if we only have Mission Settings item
        if (_visualItems.count > 1) {
            _planMasterController.saveKmlToSelectedFile()
        }
    }

    // AeroResearch: 전체 삭제 always empties the editor first, so a vehicle that does not answer
    // (LTE delay, rejected clear) can no longer leave the plan stuck with an error. Clearing the
    // mission stored on the vehicle is a separate, optional question and is not offered while armed.
    function _clearClicked() {
        QGroundControl.showMessageDialog(root, qsTr("전체 삭제"),
                                         qsTr("편집 중인 임무(웨이포인트·지오펜스·랠리 포인트)를 모두 지울까요?"),
                                         Dialog.Yes | Dialog.Cancel,
                                         function() {
                                             _planMasterController.clearEditor()
                                             Qt.callLater(_offerVehicleClear)   // after the first dialog has closed
                                         })
    }

    function _offerVehicleClear() {
        if (_planMasterController.offline || _planMasterController.syncInProgress) {
            return
        }
        var vehicle = QGroundControl.multiVehicleManager.activeVehicle
        if (!vehicle || vehicle.armed) {
            return
        }
        QGroundControl.showMessageDialog(root, qsTr("기체 임무 삭제"),
                                         qsTr("편집 화면은 비웠습니다.\n기체에 저장된 임무도 지울까요? (아니요를 누르면 기체 임무는 그대로 둡니다)"),
                                         Dialog.Yes | Dialog.No,
                                         function() { _planMasterController.removeAllFromVehicle() })
    }

    QGCPalette { id: qgcPal }

    QGCButton {
        objectName: "planToolbar_openButton"
        text: root.compact ? "" : qsTr("Open")
        iconSource: "/qmlimages/Plan.svg"
        enabled: !_planMasterController.syncInProgress
        onClicked: { toolbarButtonClicked(); _openButtonClicked() }
    }

    QGCButton {
        objectName: "planToolbar_saveButton"
        text: root.compact ? "" : qsTr("Save")
        iconSource: "/res/SaveToDisk.svg"
        enabled: !_syncInProgress && _hasPlanItems
        primary: _saveDirty
        onClicked: { toolbarButtonClicked(); _saveButtonClicked() }
    }

    // Upload target: the active vehicle
    Rectangle {
        objectName:         "planToolbar_uploadTarget"
        visible:            !_controllerOffline && _targetVehicle
        Layout.alignment:   Qt.AlignVCenter
        implicitWidth:      targetLabel.implicitWidth + ScreenTools.defaultFontPixelWidth * 1.5
        implicitHeight:     targetLabel.implicitHeight + ScreenTools.defaultFontPixelHeight * 0.4
        radius:             height / 2
        color:              _multipleVehicles ? qgcPal.colorOrange : "transparent"
        border.width:       1
        border.color:       _multipleVehicles ? qgcPal.colorOrange : qgcPal.text

        QGCLabel {
            id:                 targetLabel
            anchors.centerIn:   parent
            text:               _targetVehicle ? (root.compact ? qsTr("기체 %1").arg(_targetVehicle.id)
                                                               : qsTr("업로드 대상: 기체 %1").arg(_targetVehicle.id)) : ""
            color:              _multipleVehicles ? "black" : qgcPal.text
            font.bold:          true
        }
    }

    QGCButton {
        id: uploadButton
        objectName: "planToolbar_uploadButton"
        text: root.compact ? "" : qsTr("Upload")
        iconSource: "/res/UploadToVehicle.svg"
        enabled: !_syncInProgress && _hasPlanItems && !_controllerOffline
        visible: !_syncInProgress
        primary: _uploadDirty && !_controllerOffline
        onClicked: { toolbarButtonClicked(); _uploadClicked() }
    }

    QGCButton {
        objectName: "planToolbar_downloadButton"
        text: root.compact ? "" : qsTr("Download")
        iconSource: "/res/Download.svg"
        enabled: !_syncInProgress && !_controllerOffline
        visible: !_syncInProgress
        primary: QGroundControl.multiVehicleManager.activeVehicle ? QGroundControl.multiVehicleManager.activeVehicle.missionManager.vehicleMissionOutOfSync : false
        onClicked: { toolbarButtonClicked(); _downloadClicked() }
    }

    QGCButton {
        objectName: "planToolbar_clearButton"
        text: root.compact ? "" : qsTr("Clear")
        iconSource: "/res/TrashCan.svg"
        enabled: !_syncInProgress
        onClicked: { toolbarButtonClicked(); _clearClicked() }
    }

    QGCButton {
        objectName: "planToolbar_hamburgerButton"
        iconSource: "qrc:/qmlimages/Hamburger.svg"

        onClicked: {
            let position = Qt.point(width, height / 2)
            // For some strange reason using mainWindow in mapToItem doesn't work, so we use globals.parent instead which also gets us mainWindow
            position = mapToItem(globals.parent, position)
            var dropPanel = hamburgerDropPanelComponent.createObject(mainWindow, { clickRect: Qt.rect(position.x, position.y, 0, 0) })
            dropPanel.open()
        }
    }

    QGCLabel {
        text:    qsTr("Click in map to add rally points")
        visible: root.showRallyPointsHelp
        Layout.alignment: Qt.AlignVCenter
    }

    Component {
        id: hamburgerDropPanelComponent

        DropPanel {
            id: dropPanel

            sourceComponent: Component {
                ColumnLayout {
                    spacing: ScreenTools.defaultFontPixelHeight / 2

                    QGCButton {
                        objectName: "planToolbar_saveAsButton"
                        Layout.fillWidth: true
                        text: qsTr("Save as...")
                        enabled: !_syncInProgress && _hasPlanItems

                        onClicked: {
                            dropPanel.close()
                            _planMasterController.saveToSelectedFile()
                        }
                    }

                    QGCButton {
                        Layout.fillWidth: true
                        text: qsTr("Save as KML")
                        enabled: !_syncInProgress && _hasPlanItems

                        onClicked: {
                            dropPanel.close()
                            _saveAsKMLClicked()
                        }
                    }
                }
            }
        }
    }
}

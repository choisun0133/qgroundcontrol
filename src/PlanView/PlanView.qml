import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtLocation
import QtPositioning
import QtQuick.Layouts
import QtQuick.Window

import QGroundControl
import QGroundControl.FlightMap
import QGroundControl.Controls
import QGroundControl.FactControls
import QGroundControl.FlyView
import QGroundControl.Geo
import QGroundControl.Toolbar

Item {
    id: _root

    readonly property int   _decimalPlaces: 8
    readonly property real  _margin: ScreenTools.defaultFontPixelHeight * 0.5
    readonly property real  _toolsMargin: ScreenTools.defaultFontPixelWidth * 0.75
    readonly property real  _rightPanelWidth: Math.min(width / 3, ScreenTools.defaultFontPixelWidth * 30)

    property var    _planMasterController: planMasterController
    property var    _missionController: _planMasterController.missionController
    property var    _geoFenceController: _planMasterController.geoFenceController
    property var    _rallyPointController: _planMasterController.rallyPointController
    property var    _visualItems: _missionController.visualItems
    property bool   _singleComplexItem: _missionController.complexMissionItems.length === 1
    property int    _editingLayer: _layerMission
    property var    _appSettings: QGroundControl.settingsManager.appSettings
    property var    _planViewSettings: QGroundControl.settingsManager.planViewSettings
    property bool   _promptForPlanUsageShowing: false
    property bool   _addROIOnClick: false
    property bool   _addWaypointOnClick: true    // AeroResearch: clicking the map adds a waypoint by default (Mission Planner style)

    readonly property int _layerMission: PlanEditLayers.layerMission
    readonly property int _layerFence: PlanEditLayers.layerFence
    readonly property int _layerRally: PlanEditLayers.layerRally

    onVisibleChanged: {
        if(visible) {
            editorMap.zoomLevel = QGroundControl.flightMapZoom
            editorMap.center    = QGroundControl.flightMapPosition
        }
    }

    Connections {
        target: planToolBar
        function onToolbarButtonClicked() {
            _addROIOnClick = false
        }
    }

    function mapCenter() {
        var coordinate = editorMap.center
        coordinate.latitude  = coordinate.latitude.toFixed(_decimalPlaces)
        coordinate.longitude = coordinate.longitude.toFixed(_decimalPlaces)
        coordinate.altitude  = coordinate.altitude.toFixed(_decimalPlaces)
        return coordinate
    }

    MapFitFunctions {
        id: mapFitFunctions  // The name for this id cannot be changed without breaking references outside of this code. Beware!
        map: editorMap
        usePlannedHomePosition: true
        planMasterController: _planMasterController
    }

    PlanMasterController {
        id: planMasterController
        flyView: false

        Component.onCompleted: {
            _planMasterController.start()
            _missionController.setCurrentPlanViewSeqNum(0, true)
        }

        onPromptForPlanUsageOnVehicleChange: {
            if (!_promptForPlanUsageShowing) {
                _promptForPlanUsageShowing = true
                promptForPlanUsageOnVehicleChangePopupFactory.open()
            }
        }

        function waitingOnIncompleteDataMessage(save) {
            var saveOrUpload = save ? qsTr("Save") : qsTr("Upload")
            QGroundControl.showMessageDialog(_root, qsTr("Unable to %1").arg(saveOrUpload), qsTr("Plan has incomplete items. Complete all items and %1 again.").arg(saveOrUpload))
        }

        function waitingOnTerrainDataMessage(save) {
            var saveOrUpload = save ? qsTr("Save") : qsTr("Upload")
            QGroundControl.showMessageDialog(_root, qsTr("Unable to %1").arg(saveOrUpload), qsTr("Plan is waiting on terrain data from server for correct altitude values."))
        }

        function checkReadyForSaveUpload(save) {
            if (readyForSaveState() == VisualMissionItem.NotReadyForSaveData) {
                waitingOnIncompleteDataMessage(save)
                return false
            } else if (readyForSaveState() == VisualMissionItem.NotReadyForSaveTerrain) {
                waitingOnTerrainDataMessage(save)
                return false
            }
            return true
        }

        function upload() {
            if (!checkReadyForSaveUpload(false /* save */)) {
                return
            }
            switch (_missionController.sendToVehiclePreCheck()) {
                case MissionController.SendToVehiclePreCheckStateOk: sendToVehicle()
                    break
                case MissionController.SendToVehiclePreCheckStateActiveMission: QGroundControl.showMessageDialog(_root, qsTr("Send To Vehicle"), qsTr("Current mission must be paused prior to uploading a new Plan"))
                    break
                case MissionController.SendToVehiclePreCheckStateFirwmareVehicleMismatch: QGroundControl.showMessageDialog(_root, qsTr("Plan Upload"),
                                                 qsTr("This Plan was created for a different firmware or vehicle type than the firmware/vehicle type of vehicle you are uploading to. " +
                                                      "This can lead to errors or incorrect behavior. " +
                                                      "It is recommended to recreate the Plan for the correct firmware/vehicle type.\n\n" +
                                                      "Click 'Ok' to upload the Plan anyway."),
                                                 Dialog.Ok | Dialog.Cancel,
                                                 function() { _planMasterController.sendToVehicle() })
                    break
            }
        }

        function loadFromSelectedFile() {
            fileDialog.title =          qsTr("Select Plan File")
            fileDialog.planFiles =      true
            fileDialog.nameFilters =    _planMasterController.loadNameFilters
            fileDialog.openForLoad()
        }

        function saveToSelectedFile() {
            if (!checkReadyForSaveUpload(true /* save */)) {
                return
            }
            fileDialog.title =          qsTr("Save Plan")
            fileDialog.planFiles =      true
            fileDialog.nameFilters =    _planMasterController.saveNameFilters
            fileDialog.openForSave()
        }

        function fitViewportToItems() {
            mapFitFunctions.fitMapViewportToMissionItems()
        }

        function saveKmlToSelectedFile() {
            if (!checkReadyForSaveUpload(true /* save */)) {
                return
            }
            fileDialog.title =          qsTr("Save KML")
            fileDialog.planFiles =      false
            fileDialog.nameFilters =    ShapeFileHelper.fileDialogKMLFilters
            fileDialog.openForSave()
        }
    }

    Connections {
        target: _missionController

        function onNewItemsFromVehicle() {
            if (_visualItems && _visualItems.count !== 1) {
                mapFitFunctions.fitMapViewportToMissionItems()
            }
            _missionController.setCurrentPlanViewSeqNum(0, true)
        }
    }

    // AeroResearch: the mission always starts with the takeoff item; every other item goes after it
    function _takeoffIndex() {
        for (var i = 1; i < _visualItems.count; i++) {
            if (_visualItems.get(i).isTakeoffItem) {
                return i
            }
        }
        return -1
    }

    function _nextInsertIndex() {
        return Math.max(_missionController.currentPlanViewVIIndex + 1, _takeoffIndex() + 1, 1)
    }

    // AeroResearch: when the first item of an empty mission is added, ask whether a takeoff item
    // should go in front of it. Missions written while the vehicle is flying get no takeoff.
    function _vehicleFlying() {
        var vehicle = QGroundControl.multiVehicleManager.activeVehicle
        return vehicle ? vehicle.flying : false
    }

    function _shouldAskForTakeoff() {
        return _visualItems.count <= 1 && _takeoffIndex() < 0 && !_vehicleFlying()
                && _missionController.isInsertTakeoffValid && !_planMasterController.controllerVehicle.rover
    }

    function _withTakeoffChoice(insertFunction) {
        if (_shouldAskForTakeoff()) {
            takeoffPromptPopup.pendingInsert = insertFunction
            takeoffPromptPopup.open()
        } else {
            insertFunction()
        }
    }

    // AeroResearch: takeoff goes where the vehicle is (then planned home, then map center), so no
    // map click is needed to place it. Fixed wing keeps QGC's climb-out wizard.
    function _takeoffCoordinate() {
        var vehicle = QGroundControl.multiVehicleManager.activeVehicle
        if (vehicle && vehicle.coordinate.isValid) {
            return vehicle.coordinate
        }
        var home = _missionController.plannedHomePosition
        if (home && home.isValid) {
            return home
        }
        return mapCenter()
    }

    // AeroResearch: a new plan has no planned home yet, and QGC allows no takeoff without one.
    // Put the home where the vehicle is (else the map centre) so 이륙 works right away.
    readonly property bool _aeroHomeSet: _missionController.plannedHomePosition && _missionController.plannedHomePosition.isValid
    readonly property bool _aeroTakeoffButtonEnabled: _takeoffIndex() < 0 && !_planMasterController.controllerVehicle.rover
                                                      && (_missionController.isInsertTakeoffValid || !_aeroHomeSet)

    function _ensureHomeForTakeoff() {
        if (_aeroHomeSet) {
            return
        }
        var vehicle = QGroundControl.multiVehicleManager.activeVehicle
        _missionController.setHomePosition(vehicle && vehicle.coordinate.isValid ? vehicle.coordinate : mapCenter())
        _missionController.setCurrentPlanViewSeqNum(0, true)   // recalculates isInsertTakeoffValid
    }

    function _insertTakeoff(makeCurrentItem) {
        _ensureHomeForTakeoff()
        if (!_missionController.isInsertTakeoffValid) {
            return
        }
        var item = _missionController.insertTakeoffItem(mapCenter(), 1, makeCurrentItem)
        if (!item) {
            return
        }
        var coord = _takeoffCoordinate()
        if (item.launchTakeoffAtSameLocation) {
            item.coordinate = coord
            item.wizardMode = false
        } else {
            item.launchCoordinate = coord
        }
    }

    function _insertTakeoffFirst() {
        if (_takeoffIndex() < 0 && _missionController.isInsertTakeoffValid) {
            _insertTakeoff(false /* makeCurrentItem */)
        }
    }

    function insertSimpleItemAfterCurrent(coordinate) {
        _withTakeoffChoice(function() {
            _missionController.insertSimpleMissionItem(coordinate, _nextInsertIndex(), true /* makeCurrentItem */)
        })
    }

    // AeroResearch: AI drafts are in metres above the takeoff point. Force the relative frame
    // (the plan default may be AMSL / terrain) and write rawValue (metres, not display units).
    function _aeroSetRelativeAltitude(item, metres) {
        if (!item || !item.altitude) {
            return
        }
        if (item.altitudeFrame !== undefined) {
            item.altitudeFrame = QGroundControl.AltitudeFrameRelative
        }
        item.altitude.rawValue = metres
    }

    function _aeroIsEndItem(visualItem) {
        return !!visualItem && (visualItem.isLandCommand || visualItem.command === 20 /* MAV_CMD_NAV_RETURN_TO_LAUNCH */)
    }

    // AeroResearch: takeoff state for the AI draft, read when the dialog opens. The dialog
    // decides whether a takeoff is added (draft request or plan setting) and checks its altitude.
    function _aeroTakeoffRequired() {
        return !QGroundControl.settingsManager.planViewSettings.takeoffItemNotRequired.rawValue
                && !_planMasterController.controllerVehicle.rover
    }

    function _aeroCanAddTakeoff() {
        return _takeoffIndex() < 0 && !_vehicleFlying() && !_planMasterController.controllerVehicle.rover
    }

    // AeroResearch: add the "AI 임무" draft. Returns "" on success or a Korean error message
    // (then nothing was added). addTakeoff / takeoffAltitude are the values shown in the preview.
    function _aeroApplyAIMission(items, addTakeoff, takeoffAltitude) {
        if (addTakeoff && _takeoffIndex() < 0) {
            // A new offline plan has no home yet, and a takeoff cannot be inserted without one
            var home = _missionController.plannedHomePosition
            if (!home || !home.isValid) {
                var vehicle = QGroundControl.multiVehicleManager.activeVehicle
                var homeCoord = vehicle && vehicle.coordinate.isValid ? vehicle.coordinate : null
                for (var h = 0; !homeCoord && h < items.length; h++) {
                    if (items[h].coordinate && items[h].coordinate.isValid) {
                        homeCoord = items[h].coordinate
                    }
                }
                _missionController.setHomePosition(homeCoord ? homeCoord : mapCenter())
                _missionController.setCurrentPlanViewSeqNum(0, true)   // recalculates isInsertTakeoffValid
            }
            if (!_missionController.isInsertTakeoffValid) {
                return qsTr("이륙 항목을 넣을 수 없어 추가하지 않았습니다. 지도에서 홈 위치를 정한 뒤 다시 시도하세요.")
            }
            _insertTakeoff(false /* makeCurrentItem */)
            var takeoffIndex = _takeoffIndex()
            if (takeoffIndex < 0) {
                return qsTr("이륙 항목을 넣지 못해 추가하지 않았습니다.")
            }
            if (!isNaN(takeoffAltitude)) {
                _aeroSetRelativeAltitude(_visualItems.get(takeoffIndex), takeoffAltitude)
            }
        }
        _planMasterController.userSelectedManualCreation = true
        // Insert in front of an existing land / RTL ending, so the vehicle flies the draft before it ends
        var index = _visualItems.count
        while (index > 1 && _aeroIsEndItem(_visualItems.get(index - 1))) {
            index--
        }
        index = Math.max(index, 1)
        var missionHasEnd = index < _visualItems.count
        for (var i = 0; i < items.length; i++) {
            var it = items[i]
            var item = null
            if ((it.type === "rtl" || it.type === "land") && missionHasEnd) {
                continue    // keep the mission's own ending
            }
            if (it.type === "rtl") {
                item = _missionController.insertSimpleMissionItem(mapCenter(), index, false)
                if (item) {
                    item.command = 20   // MAV_CMD_NAV_RETURN_TO_LAUNCH
                }
            } else if (it.type === "land" && _planMasterController.controllerVehicle.fixedWing && !_planMasterController.controllerVehicle.vtol) {
                // Fixed wing: QGC's landing pattern (approach + land), same as the Land tool
                item = _missionController.insertLandItem(it.coordinate, index, false)
            } else {
                item = _missionController.insertSimpleMissionItem(it.coordinate, index, false)
                if (item && it.type === "land") {
                    // VTOL: transition to multirotor and land vertically (as VTOLLandingComplexItem does)
                    item.command = _planMasterController.controllerVehicle.vtol ? 85 /* MAV_CMD_NAV_VTOL_LAND */ : 21 /* MAV_CMD_NAV_LAND */
                } else if (item && !isNaN(it.altitude)) {
                    _aeroSetRelativeAltitude(item, it.altitude)
                }
            }
            if (item) {
                index++
            }
        }
        _missionController.setCurrentPlanViewSeqNum(0, true)
        mapFitFunctions.fitMapViewportToMissionItems()
        return ""
    }

    function insertROIAfterCurrent(coordinate) {
        var nextIndex = _nextInsertIndex()
        _missionController.insertROIMissionItem(coordinate, nextIndex, true /* makeCurrentItem */)
    }

    function insertCancelROIAfterCurrent() {
        var nextIndex = _nextInsertIndex()
        _missionController.insertCancelROIMissionItem(nextIndex, true /* makeCurrentItem */)
    }

    function insertComplexItemAfterCurrent(complexItemName) {
        _withTakeoffChoice(function() {
            _missionController.insertComplexMissionItem(complexItemName, mapCenter(), _nextInsertIndex(), true /* makeCurrentItem */)
        })
    }

    function insertTakeoffItemAfterCurrent() {
        _insertTakeoff(true /* makeCurrentItem */)
    }

    function insertLandItemAfterCurrent() {
        var nextIndex = _nextInsertIndex()
        _missionController.insertLandItem(mapCenter(), nextIndex, true /* makeCurrentItem */)
    }

    function _landButtonText() {
        // Must mirror MissionController::insertLandItem: only fixed-wing/VTOL get landing patterns
        if (!_planMasterController.controllerVehicle.fixedWing && !_planMasterController.controllerVehicle.vtol) {
            return qsTr("Return")
        }
        if (_missionController.isInsertLandValid && _missionController.hasLandItem) {
            return qsTr("Alt Land")
        }
        return qsTr("Land")
    }

    QGCFileDialog {
        id: fileDialog
        folder: _appSettings ? _appSettings.missionSavePath : ""

        property bool planFiles: true    ///< true: working with plan files, false: working with kml file

        onAcceptedForSave: (file) => {
            if (planFiles) {
                if (_planMasterController.saveToFile(file)) {
                    close()
                }
            } else {
                _planMasterController.saveToKml(file)
                close()
            }
        }

        onAcceptedForLoad: (file) => {
            _planMasterController.loadFromFile(file)
            _planMasterController.fitViewportToItems()
            _missionController.setCurrentPlanViewSeqNum(0, true)
            close()
        }
    }

    PlanViewToolBar {
        id: planToolBar
        planMasterController: _planMasterController
        showRallyPointsHelp: _editingLayer === _layerRally
    }

    Item {
        id: mainPlanViewArea
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: planToolBar.bottom
        anchors.bottom: parent.bottom

        FlightMap {
            id: editorMap
            objectName: "planView_map"
            anchors.fill: parent
            mapName: "MissionEditor"
            allowGCSLocationCenter: true
            allowVehicleLocationCenter: true
            planView: true

            zoomLevel: QGroundControl.flightMapZoom
            center: QGroundControl.flightMapPosition

            // This is the center rectangle of the map which is not obscured by tools
            property rect centerViewport: Qt.rect(_leftToolWidth + _margin,  _margin, editorMap.width - _leftToolWidth - _rightToolWidth - (_margin * 2), (missionStatus.visible ? missionStatus.y : height - _margin) - _margin)

            property real _leftToolWidth: toolStrip.x + toolStrip.width
            property real _rightToolWidth: rightPanel.width + rightPanel.anchors.rightMargin
            property real _nonInteractiveOpacity: 0.5

            // Initial map position duplicates Fly view position
            Component.onCompleted: editorMap.center = QGroundControl.flightMapPosition

            onZoomLevelChanged: {
                QGroundControl.flightMapZoom = editorMap.zoomLevel
            }
            onCenterChanged: {
                QGroundControl.flightMapPosition = editorMap.center
            }

            onMapClicked: (mouse) => {
                // Take focus to close any previous editing
                editorMap.focus = true

                // Collapse layer switcher on any map click
                layerSwitcher.expanded = false
                collapseTimer.stop()

                if (!mainWindow.allowViewSwitch()) {
                    return
                }
                var coordinate = editorMap.toCoordinate(Qt.point(mouse.x, mouse.y), false /* clipToViewPort */)
                coordinate.latitude = coordinate.latitude.toFixed(_decimalPlaces)
                coordinate.longitude = coordinate.longitude.toFixed(_decimalPlaces)
                coordinate.altitude = coordinate.altitude.toFixed(_decimalPlaces)

                switch (_editingLayer) {
                case _layerMission:
                    if (_planMasterController.showCreateFromTemplate && !_addWaypointOnClick) {
                        _missionController.setHomePosition(coordinate)
                    } else if (_addROIOnClick) {
                        _addROIOnClick = false
                        if (_missionController.isROIActive) {
                            var pos = Qt.point(mouse.x, mouse.y)
                            // For some strange reason using mainWindow in mapToItem doesn't work, so we use globals.parent instead which also gets us mainWindow
                            pos = editorMap.mapToItem(globals.parent, pos)
                            var dropPanel = insertOrCancelROIDropPanelComponent.createObject(mainWindow, { mapClickCoord: coordinate, clickRect: Qt.rect(pos.x, pos.y, 0, 0) })
                            dropPanel.open()
                        } else {
                            insertROIAfterCurrent(coordinate)
                        }
                    } else if (_addWaypointOnClick) {
                        // Leave the empty-plan template mode so the click inserts a waypoint
                        if (_planMasterController.showCreateFromTemplate) {
                            _planMasterController.userSelectedManualCreation = true
                        }
                        // First waypoint of an empty plan asks about a takeoff item (see _withTakeoffChoice)
                        insertSimpleItemAfterCurrent(coordinate)
                    }
                    break
                case _layerRally:
                    if (_rallyPointController.supported) {
                        _rallyPointController.addPoint(coordinate)
                    }
                    break
                }
            }

            // Add the mission item visuals to the map
            Repeater {
                model: _missionController.visualItems
                delegate: MissionItemMapVisual {
                    map: editorMap
                    opacity: _editingLayer == _layerMission ? 1 : editorMap._nonInteractiveOpacity
                    interactive: _editingLayer == _layerMission
                    vehicle: _planMasterController.controllerVehicle
                    onClicked: (sequenceNumber) => { _missionController.setCurrentPlanViewSeqNum(sequenceNumber, false) }
                }
            }

            // Add lines between waypoints
            MissionLineView {
                showSpecialVisual: _missionController.isROIBeginCurrentItem
                model: _missionController.simpleFlightPathSegments
                opacity: _editingLayer == _layerMission ? 1 : editorMap._nonInteractiveOpacity
            }

            // Direction arrows in waypoint lines
            MapItemView {
                model: _editingLayer == _layerMission ? _missionController.directionArrows : undefined

                delegate: MapLineArrow {
                    fromCoord: object ? object.coordinate1 : undefined
                    toCoord: object ? object.coordinate2 : undefined
                    arrowPosition: 3
                    z: QGroundControl.zOrderWaypointLines + 1
                }
            }

            // UI for splitting the current segment
            MapQuickItem {
                id: splitSegmentItem
                anchorPoint.x: sourceItem.width / 2
                anchorPoint.y: sourceItem.height / 2
                z: QGroundControl.zOrderWaypointLines + 1
                visible: _editingLayer == _layerMission

                sourceItem: SplitIndicator {
                    onClicked: _missionController.insertSimpleMissionItem(splitSegmentItem.coordinate,
                                                                           _missionController.currentPlanViewVIIndex,
                                                                           true /* makeCurrentItem */)
                }

                function _updateSplitCoord() {
                    if (_missionController.splitSegment) {
                        var distance = _missionController.splitSegment.coordinate1.distanceTo(_missionController.splitSegment.coordinate2)
                        var azimuth = _missionController.splitSegment.coordinate1.azimuthTo(_missionController.splitSegment.coordinate2)
                        splitSegmentItem.coordinate = _missionController.splitSegment.coordinate1.atDistanceAndAzimuth(distance / 2, azimuth)
                    } else {
                        coordinate = QtPositioning.coordinate()
                    }
                }

                Connections {
                    target: _missionController
                    function onSplitSegmentChanged()  { splitSegmentItem._updateSplitCoord() }
                }

                Connections {
                    target: _missionController.splitSegment
                    function onCoordinate1Changed()   { splitSegmentItem._updateSplitCoord() }
                    function onCoordinate2Changed()   { splitSegmentItem._updateSplitCoord() }
                }
            }

            // AeroResearch: the other vehicles' missions in grey
            AeroOtherVehicleMissions {
                map: editorMap
            }

            // Add the vehicles to the map
            MapItemView {
                model: QGroundControl.multiVehicleManager.vehicles
                delegate: VehicleMapItem {
                    vehicle: object
                    coordinate: object.coordinate
                    map: editorMap
                    size: ScreenTools.defaultFontPixelHeight * 3
                    z: QGroundControl.zOrderMapItems - 1
                }
            }

            GeoFenceMapVisuals {
                objectName: "planView_geoFenceMapVisuals"
                map: editorMap
                myGeoFenceController: _geoFenceController
                interactive: _editingLayer == _layerFence
                homePosition: _missionController.plannedHomePosition
                planView: true
                opacity: _editingLayer != _layerFence ? editorMap._nonInteractiveOpacity : 1
            }

            RallyPointMapVisuals {
                objectName: "planView_rallyPointMapVisuals"
                map: editorMap
                myRallyPointController: _rallyPointController
                interactive: _editingLayer == _layerRally
                planView: true
                opacity: _editingLayer != _layerRally ? editorMap._nonInteractiveOpacity : 1
            }

        }

        //-----------------------------------------------------------
        // Left tool strip
        ToolStrip {
            id: toolStrip
            anchors.margins: _toolsMargin
            anchors.left: parent.left
            anchors.top: parent.top
            z: QGroundControl.zOrderWidgets
            maxHeight: parent.height - toolStrip.y
            visible: _editingLayer == _layerMission

            property bool _isMissionLayer: _editingLayer == _layerMission

            Binding {
                target: waypointButton
                property: "checked"
                value: _addWaypointOnClick
            }

            Binding {
                target: roiButton
                property: "checked"
                value: _addROIOnClick
            }

            ToolStripActionList {
                id: toolStripActionList
                model: [
                    ToolStripAction {
                        objectName: "planToolStrip_takeoffButton"
                        text: qsTr("Takeoff")
                        iconSource: "/res/takeoff.svg"
                        enabled: _aeroTakeoffButtonEnabled
                        // Shown only when the plan has no takeoff yet; it is always inserted as item 1
                        visible: _visualItems.count > 0 && _takeoffIndex() < 0
                        onTriggered: {
                            insertTakeoffItemAfterCurrent()
                        }
                    },
                    ToolStripAction {
                        objectName: "planToolStrip_patternButton"
                        text: _singleComplexItem ? _missionController.complexMissionItems[0].translatedName : qsTr("Pattern")
                        iconSource: "/qmlimages/MapDrawShape.svg"
                        enabled: _missionController.flyThroughCommandsAllowed
                        visible: toolStrip._isMissionLayer
                        dropPanelComponent: _singleComplexItem ? undefined : patternDropPanel
                        onTriggered: {
                            if (_singleComplexItem) {
                                insertComplexItemAfterCurrent(_missionController.complexMissionItems[0].canonicalName)
                            }
                        }
                    },
                    ToolStripAction {
                        id: waypointButton
                        objectName: "planToolStrip_waypointButton"
                        text: qsTr("Waypoint")
                        iconSource: "/res/waypoint.svg"
                        enabled: _missionController.flyThroughCommandsAllowed
                        visible: toolStrip._isMissionLayer
                        checkable: true
                        onTriggered: {
                            _addWaypointOnClick = !_addWaypointOnClick
                            if (_addWaypointOnClick) {
                                _addROIOnClick = false
                                // Arming an insert tool leaves template-creation mode, otherwise
                                // map clicks keep moving the home position instead of inserting
                                _planMasterController.userSelectedManualCreation = true
                            }
                        }
                    },
                    ToolStripAction {
                        id: roiButton
                        objectName: "planToolStrip_roiButton"
                        text: _missionController.isROIActive ? qsTr("Cancel ROI") : qsTr("ROI")
                        iconSource: "/qmlimages/roi.svg"
                        enabled: _missionController.isInsertROIValid
                        visible: toolStrip._isMissionLayer && _planMasterController.controllerVehicle.supports.roiMode
                        checkable: true
                        onTriggered: {
                            _addROIOnClick = !_addROIOnClick
                            if (_addROIOnClick) {
                                _addWaypointOnClick = false
                                _planMasterController.userSelectedManualCreation = true
                            }
                        }
                    },
                    ToolStripAction {
                        objectName: "planToolStrip_landButton"
                        text: _landButtonText()
                        iconSource: "/res/rtl.svg"
                        enabled: _missionController.isInsertLandValid
                        visible: toolStrip._isMissionLayer
                        onTriggered: {
                            insertLandItemAfterCurrent()
                        }
                    },
                    ToolStripAction {
                        objectName: "planToolStrip_aeroAIButton"
                        text: qsTr("AI 임무")
                        iconSource: "/res/AeroAI.svg"
                        // Not tied to flyThroughCommandsAllowed: the draft adds the takeoff itself and
                        // goes in front of an existing land / RTL, so it also works on an empty plan
                        enabled: !_planMasterController.syncInProgress
                        visible: toolStrip._isMissionLayer
                        onTriggered: {
                            aeroAIMissionDialog.takeoffRequired = _aeroTakeoffRequired()
                            aeroAIMissionDialog.canAddTakeoff = _aeroCanAddTakeoff()
                            aeroAIMissionDialog.openDialog()
                        }
                    },
                    ToolStripAction {
                        text: qsTr("Stats")
                        iconSource: "/res/chevron-double-right.svg"
                        visible: missionStatus.hidden && QGroundControl.corePlugin.options.showMissionStatus
                        onTriggered: missionStatus.showMissionStatus()
                    }
                ]
            }

            model: toolStripActionList.model
        }

        MapScale {
            id: planMapScale
            anchors.margins: _toolsMargin
            anchors.left: toolStrip.right
            anchors.top: parent.top
            mapControl: editorMap
            autoHide: true
        }

        AeroMapTypePicker {
            anchors.left: planMapScale.left
            anchors.top: planMapScale.bottom
            anchors.topMargin: _toolsMargin
        }

        PlanViewRightPanel {
            id: rightPanel
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.right: parent.right
            width: _rightPanelWidth
            planMasterController: _planMasterController
            editorMap: editorMap
            onEditingLayerChangeRequested: (layer) => _editingLayer = layer
        }

        // Layer switching icons — only active icon visible; click to expand choices leftward
        Item {
            id:                     layerSwitcher
            objectName:             "planView_layerSwitcher"
            anchors.right:          rightPanel.left
            anchors.rightMargin:    _toolsMargin
            anchors.top:            parent.top
            anchors.topMargin:      _toolsMargin
            width:                  layerRow.width
            height:                 _layerButtonSize
            z:                      QGroundControl.zOrderWidgets
            visible:                !_planMasterController.showCreateFromTemplate

            property bool   expanded: false
            property real   _layerButtonSize: ScreenTools.defaultFontPixelHeight * 2.0
            property real   _spacing: ScreenTools.defaultFontPixelHeight * 0.25

            Timer {
                id: collapseTimer
                interval: 5000
                onTriggered: layerSwitcher.expanded = false
            }

            function toggle() {
                expanded = !expanded
                if (expanded) {
                    collapseTimer.restart()
                } else {
                    collapseTimer.stop()
                }
            }

            function choose(nodeType) {
                expanded = false
                collapseTimer.stop()
                rightPanel.selectLayer(nodeType)
            }

            // Row laid out right-to-left: active icon on the right, choices expand left
            Row {
                id:             layerRow
                anchors.right:  parent.right
                spacing:        layerSwitcher._spacing
                layoutDirection: Qt.RightToLeft

                // Active layer button (always visible)
                Rectangle {
                    objectName: "layerSwitcher_activeButton"
                    width:  layerSwitcher._layerButtonSize
                    height: width
                    radius: ScreenTools.defaultBorderRadius
                    color:  QGroundControl.globalPalette.buttonHighlight

                    QGCColoredImage {
                        anchors.centerIn:   parent
                        width:              parent.width * 0.6
                        height:             width
                        source:             PlanEditLayers.layerInfos.find(l => l.layer === _editingLayer)?.icon ?? "/res/waypoint.svg"
                        color:              QGroundControl.globalPalette.buttonHighlightText
                    }

                    QGCMouseArea {
                        anchors.fill: parent
                        onClicked:    layerSwitcher.toggle()
                    }
                }

                // Choice buttons (only layers that are NOT the current one)
                Repeater {
                    model: PlanEditLayers.layerInfos.filter(l => l.layer !== _editingLayer)

                    Rectangle {
                        required property var modelData
                        objectName: "layerSwitcher_choice_" + modelData.nodeType
                        width:   choiceRow.implicitWidth + layerSwitcher._spacing * 2
                        height:  layerSwitcher._layerButtonSize
                        radius:  ScreenTools.defaultBorderRadius
                        color:   QGroundControl.globalPalette.button
                        visible: opacity > 0
                        opacity: layerSwitcher.expanded ? 1 : 0

                        Behavior on opacity { NumberAnimation { duration: 150 } }

                        Row {
                            id:                     choiceRow
                            anchors.centerIn:       parent
                            spacing:                layerSwitcher._spacing

                            QGCColoredImage {
                                anchors.verticalCenter: parent.verticalCenter
                                width:                  layerSwitcher._layerButtonSize * 0.6
                                height:                 width
                                source:                 modelData.icon
                                color:                  QGroundControl.globalPalette.buttonText
                            }

                            QGCLabel {
                                anchors.verticalCenter: parent.verticalCenter
                                text:                   modelData.name
                                color:                  QGroundControl.globalPalette.buttonText
                            }
                        }

                        QGCMouseArea {
                            anchors.fill: parent
                            onClicked:    layerSwitcher.choose(modelData.nodeType)
                        }
                    }
                }
            }
        }

        RowLayout {
            id: missionStatus
            anchors.margins: _toolsMargin
            anchors.left: _calcLeftAnchor()
            anchors.right: rightPanel.left
            anchors.bottom: parent.bottom
            spacing: 0
            visible: !hidden && _editingLayer == _layerMission && QGroundControl.corePlugin.options.showMissionStatus

            readonly property bool hidden: _planViewSettings.showMissionItemStatus.rawValue ? false : true

            function showMissionStatus() {
                _planViewSettings.showMissionItemStatus.rawValue = true
            }

            function _calcLeftAnchor() {
                let bottomOfToolStrip = toolStrip.y + toolStrip.height
                let largestStatsHeight = Math.max(terrainStatus.height, missionStats.height)
                if (bottomOfToolStrip + largestStatsHeight > parent.height - missionStatus.anchors.margins) {
                    return toolStrip.right
                }
                return parent.left
            }

            function _toggleMissionStatusVisibility() {
                _planViewSettings.showMissionItemStatus.rawValue = _planViewSettings.showMissionItemStatus.rawValue ? false : true
            }

            ColumnLayout {
                id: missionStatsButtonLayout
                Layout.alignment: Qt.AlignBottom
                spacing: 0

                property real _buttonImplicitWidth: ScreenTools.defaultFontPixelHeight * 1.5
                property real _buttonImageMargins: _buttonImplicitWidth * 0.15

                Rectangle {
                    id: terrainButton
                    implicitWidth: missionStatsButtonLayout._buttonImplicitWidth
                    implicitHeight: implicitWidth
                    color: checked ? QGroundControl.globalPalette.buttonHighlight : QGroundControl.globalPalette.button

                    property bool checked: true

                    QGCColoredImage {
                        anchors.margins: missionStatsButtonLayout._buttonImageMargins
                        anchors.fill: parent
                        source: "/res/terrain.svg"
                        color: parent.checked ? QGroundControl.globalPalette.buttonHighlightText : QGroundControl.globalPalette.buttonText
                    }

                    QGCMouseArea {
                        anchors.fill: parent
                        onClicked: {
                            terrainButton.checked = true
                            missionStatsButton.checked = false
                        }
                    }
                }

                Rectangle {
                    id: missionStatsButton
                    implicitWidth: missionStatsButtonLayout._buttonImplicitWidth
                    implicitHeight: implicitWidth
                    color: checked ? QGroundControl.globalPalette.buttonHighlight : QGroundControl.globalPalette.button

                    property bool checked: false

                    QGCColoredImage {
                        anchors.margins: missionStatsButtonLayout._buttonImageMargins
                        anchors.fill: parent
                        source: "/res/sliders.svg"
                        color: parent.checked ? QGroundControl.globalPalette.buttonHighlightText : QGroundControl.globalPalette.buttonText
                    }

                    QGCMouseArea {
                        anchors.fill: parent
                        onClicked: {
                            missionStatsButton.checked = true
                            terrainButton.checked = false
                        }
                    }
                }

                Rectangle {
                    id: bottomStatusOpenCloseButton
                    implicitWidth: missionStatsButtonLayout._buttonImplicitWidth
                    implicitHeight: implicitWidth
                    color: QGroundControl.globalPalette.button

                    QGCColoredImage {
                        anchors.margins: missionStatsButtonLayout._buttonImageMargins
                        anchors.fill: parent
                        source: "/res/chevron-double-left.svg"
                        color: QGroundControl.globalPalette.buttonText
                    }

                    QGCMouseArea {
                        anchors.fill: parent
                        onClicked: missionStatus._toggleMissionStatusVisibility()
                    }
                }
            }

            TerrainStatus {
                id: terrainStatus
                Layout.alignment: Qt.AlignBottom
                Layout.fillWidth: true
                height: ScreenTools.defaultFontPixelHeight * 7
                missionController: _missionController
                visible: terrainButton.checked
                onSetCurrentSeqNum: _missionController.setCurrentPlanViewSeqNum(seqNum, true)
            }

            MissionStats {
                id: missionStats
                Layout.alignment: Qt.AlignBottom
                Layout.fillWidth: true
                visible: missionStatsButton.checked
                planMasterController: _root._planMasterController
            }
        }
    }

        //- ToolStrip ToolStripDropPanel Components

    Component {
        id: patternDropPanel

        ColumnLayout {
            spacing: ScreenTools.defaultFontPixelWidth * 0.5

            QGCLabel { text: qsTr("Create complex pattern:") }

            Repeater {
                model: _missionController.complexMissionItems

                QGCButton {
                    text: modelData.translatedName
                    Layout.fillWidth: true

                    onClicked: {
                        insertComplexItemAfterCurrent(modelData.canonicalName)
                        dropPanel.hide()
                    }
                }
            }
        } // Column
    }

    QGCPopupDialogFactory {
        id: promptForPlanUsageOnVehicleChangePopupFactory

        dialogComponent: promptForPlanUsageOnVehicleChangePopupComponent
    }

    Component {
        id: promptForPlanUsageOnVehicleChangePopupComponent
        QGCPopupDialog {
            title: _planMasterController.managerVehicle.isOfflineEditingVehicle ? qsTr("Plan View - Vehicle Disconnected") : qsTr("Plan View - Vehicle Changed")
            buttons: Dialog.NoButton

            ColumnLayout {
                QGCLabel {
                    Layout.maximumWidth: parent.width
                    wrapMode: QGCLabel.WordWrap
                    text: _planMasterController.managerVehicle.isOfflineEditingVehicle ?
                                                qsTr("The vehicle associated with the plan in the Plan View is no longer available. What would you like to do with that plan?") : qsTr("The plan being worked on in the Plan View is not from the current vehicle. What would you like to do with that plan?")
                }

                QGCButton {
                    Layout.fillWidth: true
                    text: (_planMasterController.dirtyForSave) ?
                                            (_planMasterController.managerVehicle.isOfflineEditingVehicle ?
                                                 qsTr("Discard Unsaved Changes") : qsTr("Discard Unsaved Changes, Load New Plan From Vehicle")) : qsTr("Load New Plan From Vehicle")
                    onClicked: {
                        _planMasterController.showPlanFromManagerVehicle()
                        _promptForPlanUsageShowing = false
                        close();
                    }
                }

                QGCButton {
                    Layout.fillWidth: true
                    text: _planMasterController.managerVehicle.isOfflineEditingVehicle ?
                                            qsTr("Keep Current Plan") : qsTr("Keep Current Plan, Don't Update From Vehicle")
                    onClicked: {
                        _promptForPlanUsageShowing = false
                        close()
                    }
                }
            }
        }
    }

    Component {
        id: insertOrCancelROIDropPanelComponent

        DropPanel {
            id: insertOrCancelROIDropPanel
            onClosed: destroy()

            property var mapClickCoord

            sourceComponent: Component {
                ColumnLayout {
                    spacing: ScreenTools.defaultFontPixelWidth / 2

                    QGCButton {
                        Layout.fillWidth: true
                        text: qsTr("Insert ROI")

                        onClicked: {
                            insertOrCancelROIDropPanel.close()
                            insertROIAfterCurrent(mapClickCoord)
                        }
                    }

                    QGCButton {
                        Layout.fillWidth: true
                        text: qsTr("Insert Cancel ROI")

                        onClicked: {
                            insertOrCancelROIDropPanel.close()
                            insertCancelROIAfterCurrent()
                        }
                    }
                }
            }
        }
    }

    // AeroResearch: natural-language mission draft (GPT)
    AeroAIMissionDialog {
        id:                     aeroAIMissionDialog
        vehicleCoordinate:      QGroundControl.multiVehicleManager.activeVehicle ? QGroundControl.multiVehicleManager.activeVehicle.coordinate : QtPositioning.coordinate()
        homeCoordinate:         _missionController.plannedHomePosition
        mapCenterCoordinate:    editorMap.center
        existingItemCount:      Math.max(_visualItems.count - 1, 0)
        defaultAltitude:        _appSettings ? _appSettings.defaultMissionItemAltitude.rawValue : 50
        vehicleType:            _planMasterController.controllerVehicle.vehicleTypeString
        applyHandler:           function(items, addTakeoff, takeoffAltitude) { return _aeroApplyAIMission(items, addTakeoff, takeoffAltitude) }
    }

    // AeroResearch: asked when the first waypoint/pattern of an empty plan is added
    Popup {
        id:             takeoffPromptPopup
        parent:         Overlay.overlay
        x:              Math.round((parent.width - width) / 2)
        y:              Math.round((parent.height - height) / 3)
        width:          ScreenTools.defaultFontPixelHeight * 22
        padding:        ScreenTools.defaultFontPixelHeight * 0.8
        modal:          true
        focus:          true
        closePolicy:    Popup.CloseOnEscape

        property var pendingInsert: null

        function _finish(addTakeoff) {
            var insertFunction = pendingInsert
            pendingInsert = null
            close()
            if (addTakeoff) {
                _insertTakeoffFirst()
            }
            if (insertFunction) {
                insertFunction()
            }
        }

        // Esc cancels the click entirely
        onClosed: pendingInsert = null

        background: Rectangle {
            color:          "#0E0F11"
            border.color:   "#2A2D31"
            radius:         ScreenTools.defaultFontPixelHeight * 0.5
        }

        contentItem: ColumnLayout {
            spacing: ScreenTools.defaultFontPixelHeight * 0.6

            QGCLabel {
                text:       qsTr("이륙 항목 추가")
                font.bold:  true
            }
            QGCLabel {
                Layout.fillWidth:   true
                text:               qsTr("1번 웨이포인트 앞에 이륙(0번)을 넣을까요?\n비행 중인 기체에 보낼 미션이면 이륙 없이 만드세요.")
                color:              "#C9CDD1"
                wrapMode:           Text.WordWrap
            }
            RowLayout {
                Layout.alignment:   Qt.AlignRight
                spacing:            ScreenTools.defaultFontPixelHeight * 0.4
                QGCButton {
                    text:       qsTr("이륙 없이")
                    onClicked:  takeoffPromptPopup._finish(false)
                }
                QGCButton {
                    text:       qsTr("이륙 넣기")
                    primary:    true
                    onClicked:  takeoffPromptPopup._finish(true)
                }
            }
        }
    }
}

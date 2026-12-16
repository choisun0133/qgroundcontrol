import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

// AeroResearch: guided action confirmation shown as a card next to the left tool strip.
// Keeps the confirmDialog API used by GuidedActionsController (show/reset/confirmCancelled,
// title/message/action/actionData/hideTrigger/mapIndicator/option*), but the action only
// runs after the confirm button has been held until its progress bar fills
// (시동 is a centred 예/아니요 dialog instead, pause/altitude use plain buttons).
Item {
    id:         control
    width:      0
    visible:    false

    property var    guidedController
    property var    guidedValueSlider
    property var    messageDisplay
    property string title
    property string message
    property int    action
    property var    actionData
    property bool   hideTrigger:        false
    property var    mapIndicator
    property alias  optionText:         optionCheckBox.text
    property alias  optionChecked:      optionCheckBox.checked

    property bool _emergencyAction: action === guidedController.actionEmergencyStop

    // AeroResearch: pause only holds the vehicle in place, so it uses plain 확인/취소 buttons
    // instead of hold-to-confirm, and skips the altitude slider (holds the current altitude)
    // Change altitude: typed target altitude + 확인/취소 (no slider, no hold)
    property bool _altInput:        action === guidedController.actionChangeAlt
    property bool _quickConfirm:    action === guidedController.actionPause || _altInput
    // 시동: one press opens a centred 예/아니요 dialog right away (no hold). Force arm keeps the hold.
    // Centred 예/아니요 popup: arm (then 3·2·1 countdown) and mission start (runs on 예)
    property bool _isArm:           action === guidedController.actionArm
    property bool _yesNo:           _isArm || action === guidedController.actionStartMission
    property real _altMin:          0
    property real _altMax:          120
    property real _altCurrent:      NaN
    readonly property real _altEntered: parseFloat(altField.text)
    readonly property bool _altValid:   !isNaN(_altEntered) && _altEntered >= _altMin && _altEntered <= _altMax

    function _stepAlt(d) {
        var v = isNaN(_altEntered) ? (isNaN(_altCurrent) ? _altMin : _altCurrent) : _altEntered
        altField.text = Math.round(Math.max(_altMin, Math.min(_altMax, v + d)))
    }

    // Takeoff altitude is picked inside the card instead of the right-edge slider
    property bool _takeoffPicker:   false
    property real _pickerValue:     0
    property real _pickerMin:       0
    property real _pickerMax:       120

    readonly property var    _activeVehicle:    QGroundControl.multiVehicleManager.activeVehicle
    readonly property color  _accent:           QGroundControl.globalPalette.brandingBlue
    readonly property color  _red:              "#FF4D4D"
    readonly property color  _yellow:           "#F5C518"
    readonly property color  _green:            "#3DDC84"
    readonly property real   _u:                ScreenTools.defaultFontPixelHeight

    readonly property color _tone: {
        var g = guidedController
        if (action === g.actionLand || action === g.actionDisarm || action === g.actionMVDisarm || _emergencyAction) {
            return _red
        }
        if (action === g.actionPause || action === g.actionMVPause || action === g.actionRTL) {
            return _yellow
        }
        return _accent
    }

    readonly property string _subtitle: {
        var g = guidedController
        switch (action) {
        case g.actionArm:           return qsTr("모터가 회전을 시작합니다")
        case g.actionForceArm:      return qsTr("점검을 무시하고 강제로 시동합니다")
        case g.actionDisarm:        return qsTr("모터를 정지합니다")
        case g.actionEmergencyStop: return qsTr("비행 중 모터를 즉시 정지합니다 · 기체가 추락합니다")
        case g.actionTakeoff:       return qsTr("설정한 고도까지 상승 후 정지 비행")
        case g.actionStartMission:  return qsTr("업로드된 미션을 처음부터 수행")
        case g.actionContinueMission:
        case g.actionResumeMission: return qsTr("중단된 지점부터 미션을 이어서 수행")
        case g.actionPause:         return qsTr("현재 위치에서 정지 비행 (호버링)")
        case g.actionRTL:           return qsTr("복귀 고도로 상승 후 이륙 지점에 착륙")
        case g.actionLand:          return qsTr("현재 위치에서 수직으로 착륙")
        case g.actionGoto:          return qsTr("지도에서 선택한 위치로 이동")
        case g.actionChangeAlt:     return qsTr("현재 위치에서 고도 변경")
        case g.actionOrbit:         return qsTr("선택한 지점을 중심으로 선회")
        default:                    return ""
        }
    }

    readonly property string _iconSource: {
        var g = guidedController
        switch (action) {
        case g.actionArm:
        case g.actionForceArm:
        case g.actionDisarm:
        case g.actionEmergencyStop: return "/res/AeroPower.svg"
        case g.actionTakeoff:       return "/res/takeoff.svg"
        case g.actionStartMission:
        case g.actionContinueMission:
        case g.actionResumeMission: return "/res/AeroStartMission.svg"
        case g.actionPause:         return "/res/pause-mission.svg"
        case g.actionRTL:           return "/res/rtl.svg"
        case g.actionLand:          return "/res/land.svg"
        default:                    return ""
        }
    }

    // Short pre-flight checks shown in the card
    readonly property var _checks: {
        var list = []
        var v = _activeVehicle
        if (!v) {
            return list
        }
        var g = guidedController
        if (action === g.actionArm || action === g.actionTakeoff || action === g.actionStartMission) {
            var lock = v.gps ? v.gps.lock.rawValue : 0
            var count = v.gps ? v.gps.count.rawValue : 0
            var lockText = lock >= 6 ? "RTK Fix" : (lock === 5 ? "RTK Float" : (lock >= 3 ? "3D" : qsTr("위치 없음")))
            list.push({ text: qsTr("GPS %1 · 위성 %2개").arg(lockText).arg(count), color: lock >= 3 ? _green : _red })
            if (v.batteries && v.batteries.count > 0) {
                var pct = v.batteries.get(0).percentRemaining.rawValue
                if (!isNaN(pct)) {
                    list.push({ text: qsTr("배터리 %1%").arg(Math.round(pct)), color: pct > 40 ? _green : (pct > 20 ? _yellow : _red) })
                }
            }
        }
        if (action === g.actionTakeoff || action === g.actionStartMission) {
            list.push({ text: v.armed ? qsTr("시동 걸림") : qsTr("시동 꺼짐 · 먼저 시동을 거세요"), color: v.armed ? _green : _red })
        }
        if (action === g.actionLand || action === g.actionArm) {
            list.push({ text: action === g.actionArm ? qsTr("프로펠러 주변에 사람이 없는지 확인") : qsTr("하강 지점 아래 사람·장애물 확인"), color: _yellow })
        }
        return list
    }

    Component.onCompleted: guidedController.confirmDialog = this

    onHideTriggerChanged: {
        if (hideTrigger) {
            confirmCancelled()
        }
    }

    function show(immediate) {
        if (immediate || action === guidedController.actionArm) {
            _reallyShow()
        } else {
            // Delay a little so other state changes settle first and only the final state shows
            visibleTimer.restart()
        }
    }

    function reset() {
        _stopArmCountdown()
        visible = false
        guidedValueSlider.visible = false
        hideTrigger = false
        visibleTimer.stop()
        _takeoffPicker = false
        if (messageDisplay) {
            messageDisplay.opacity = 1.0
        }
    }

    // Cancel the pending action and notify its map indicator (see GuidedActionsController.confirmAction)
    function confirmCancelled(incomingIndicator) {
        reset()
        if (mapIndicator && mapIndicator !== incomingIndicator) {
            mapIndicator.actionCancelled()
        }
        mapIndicator = undefined
    }

    function _reallyShow() {
        // Takeoff: take over the right-edge altitude slider with the in-card picker
        if (action === guidedController.actionTakeoff && guidedValueSlider.visible) {
            _pickerMin = guidedValueSlider._sliderMinVal
            _pickerMax = guidedValueSlider._sliderMaxVal
            _pickerValue = Math.max(_pickerMin, Math.min(_pickerMax, 20))
            _takeoffPicker = true
            guidedValueSlider.visible = false
        }
        if (_altInput) {
            _altMin = guidedValueSlider._sliderMinVal
            _altMax = guidedValueSlider._sliderMaxVal
            _altCurrent = _activeVehicle ? _activeVehicle.altitudeRelative.value : NaN
            altField.text = isNaN(_altCurrent) ? "" : Math.round(_altCurrent)
        }
        if (_quickConfirm) {
            guidedValueSlider.visible = false
        }
        visible = true
        if (_altInput) {
            altField.forceActiveFocus()
            altField.selectAll()
        }
    }

    function _setPicker(v) {
        _pickerValue = Math.max(_pickerMin, Math.min(_pickerMax, v))
    }

    function _execute() {
        var sliderOutputValue = 0
        if (_takeoffPicker) {
            sliderOutputValue = _pickerValue
        } else if (_altInput) {
            if (!_altValid) {
                return
            }
            sliderOutputValue = _altEntered
        } else if (_quickConfirm) {
            sliderOutputValue = NaN     // executeAction: pause at the current altitude
        } else if (guidedValueSlider.visible) {
            sliderOutputValue = guidedValueSlider.getOutputValue()
        }
        var act = action
        var data = actionData
        var opt = optionChecked
        var indicator = mapIndicator
        visible = false
        guidedValueSlider.visible = false
        _takeoffPicker = false
        hideTrigger = false
        let success = guidedController.executeAction(act, data, sliderOutputValue, opt)
        if (indicator) {
            if (success) {
                indicator.actionConfirmed()
            } else {
                indicator.actionCancelled()
            }
            mapIndicator = undefined
        }
        if (success) {
            if (act === guidedController.actionStartMission) {
                missionBanner.showBanner()
            } else {
                doneToast.show(title)
            }
        }
    }

    Timer {
        id:             visibleTimer
        interval:       1000
        repeat:         false
        onTriggered:    _reallyShow()
    }

    QGCPalette { id: qgcPal }

    // ---------------- Card ----------------
    Popup {
        id:             card
        parent:         Overlay.overlay
        visible:        control.visible
        modal:          control._yesNo
        dim:            control._yesNo
        focus:          false
        closePolicy:    Popup.NoAutoClose
        x:              control._yesNo ? Math.round((parent.width - width) / 2) : control._u * 6.2
        y:              control._yesNo ? Math.round((parent.height - height) / 2) : ScreenTools.toolbarHeight + control._u * 0.8
        width:          control._u * 21
        padding:        control._u * 0.9

        background: Rectangle {
            color:          "#0E0F11"
            radius:         control._u * 0.5
            border.color:   "#2A2D31"
            border.width:   1
            Rectangle {
                anchors.left:   parent.left
                anchors.right:  parent.right
                anchors.top:    parent.top
                height:         3
                radius:         1.5
                color:          control._tone
            }
        }

        contentItem: ColumnLayout {
            spacing: control._u * 0.7

            RowLayout {
                Layout.fillWidth:   true
                spacing:            control._u * 0.6

                Rectangle {
                    Layout.preferredWidth:  control._u * 2.3
                    Layout.preferredHeight: Layout.preferredWidth
                    radius:                 control._u * 0.5
                    color:                  Qt.rgba(control._tone.r, control._tone.g, control._tone.b, 0.15)
                    visible:                control._iconSource !== ""
                    QGCColoredImage {
                        anchors.centerIn:   parent
                        width:              parent.width * 0.55
                        height:             width
                        source:             control._iconSource
                        color:              control._tone
                        sourceSize.height:  height
                    }
                }
                ColumnLayout {
                    Layout.fillWidth:   true
                    spacing:            0
                    QGCLabel {
                        text:           control.title
                        font.pointSize: ScreenTools.mediumFontPointSize
                        font.bold:      true
                    }
                    QGCLabel {
                        Layout.fillWidth:   true
                        text:               control._subtitle
                        color:              "#9BA1A6"
                        font.pointSize:     ScreenTools.smallFontPointSize
                        wrapMode:           Text.WordWrap
                        visible:            text !== ""
                    }
                }
                QGCButton {
                    text:           "✕"
                    heightFactor:   0.3
                    onClicked:      control.confirmCancelled()
                }
            }

            QGCLabel {
                Layout.fillWidth:   true
                text:               control.message
                wrapMode:           Text.WordWrap
                color:              "#C9CDD1"
                visible:            text !== ""
            }

            // Change altitude: type the target altitude
            Rectangle {
                Layout.fillWidth:       true
                Layout.preferredHeight: altColumn.implicitHeight + control._u
                visible:                control._altInput
                color:                  "#15181B"
                border.color:           "#2A2D31"
                radius:                 control._u * 0.4

                ColumnLayout {
                    id:         altColumn
                    x:          control._u * 0.5
                    y:          control._u * 0.5
                    width:      parent.width - control._u
                    spacing:    control._u * 0.4

                    QGCLabel {
                        text:           qsTr("목표 고도 (이륙 지점 기준) · 현재 %1 %2")
                                            .arg(isNaN(control._altCurrent) ? "—" : control._altCurrent.toFixed(1))
                                            .arg(QGroundControl.unitsConversion.appSettingsVerticalDistanceUnitsString)
                        color:          "#9BA1A6"
                        font.pointSize: ScreenTools.smallFontPointSize
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        QGCButton {
                            text:                   "−5"
                            Layout.preferredWidth:  control._u * 2.8
                            onClicked:              control._stepAlt(-5)
                        }
                        QGCTextField {
                            id:                     altField
                            Layout.fillWidth:       true
                            horizontalAlignment:    Text.AlignHCenter
                            inputMethodHints:       Qt.ImhFormattedNumbersOnly
                            font.pointSize:         ScreenTools.largeFontPointSize
                            font.bold:              true
                            onAccepted:             control._execute()
                        }
                        QGCLabel {
                            text:   QGroundControl.unitsConversion.appSettingsVerticalDistanceUnitsString
                        }
                        QGCButton {
                            text:                   "+5"
                            Layout.preferredWidth:  control._u * 2.8
                            onClicked:              control._stepAlt(5)
                        }
                    }
                    QGCLabel {
                        Layout.fillWidth:   true
                        text:               control._altValid ? qsTr("입력 후 Enter 또는 확인")
                                                              : qsTr("%1 ~ %2 사이 숫자를 입력하세요").arg(control._altMin.toFixed(0)).arg(control._altMax.toFixed(0))
                        color:              control._altValid ? "#6E757B" : control._yellow
                        font.pointSize:     ScreenTools.smallFontPointSize
                        wrapMode:           Text.WordWrap
                    }
                }
            }

            // Takeoff altitude picker
            Rectangle {
                Layout.fillWidth:       true
                Layout.preferredHeight: pickerColumn.implicitHeight + control._u
                visible:                control._takeoffPicker
                color:                  "#15181B"
                border.color:           "#2A2D31"
                radius:                 control._u * 0.4

                ColumnLayout {
                    id:         pickerColumn
                    x:          control._u * 0.5
                    y:          control._u * 0.5
                    width:      parent.width - control._u
                    spacing:    control._u * 0.4

                    QGCLabel {
                        text:           qsTr("이륙 고도 (이륙 지점 기준)")
                        color:          "#9BA1A6"
                        font.pointSize: ScreenTools.smallFontPointSize
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        QGCButton {
                            text:                   "−"
                            Layout.preferredWidth:  control._u * 2.4
                            onClicked:              control._setPicker(control._pickerValue - 5)
                        }
                        QGCLabel {
                            Layout.fillWidth:       true
                            horizontalAlignment:    Text.AlignHCenter
                            text:                   control._pickerValue.toFixed(0) + " " + QGroundControl.unitsConversion.appSettingsVerticalDistanceUnitsString
                            font.family:            ScreenTools.fixedFontFamily
                            font.pointSize:         ScreenTools.largeFontPointSize
                            font.bold:              true
                        }
                        QGCButton {
                            text:                   "+"
                            Layout.preferredWidth:  control._u * 2.4
                            onClicked:              control._setPicker(control._pickerValue + 5)
                        }
                    }
                    RowLayout {
                        Layout.fillWidth:   true
                        spacing:            control._u * 0.3
                        Repeater {
                            model: [10, 20, 30, 50]
                            QGCButton {
                                Layout.fillWidth:   true
                                Layout.preferredWidth: 1
                                text:               modelData
                                heightFactor:       0.3
                                checkable:          false
                                backgroundColor:    control._pickerValue === modelData ? Qt.rgba(control._accent.r, control._accent.g, control._accent.b, 0.25) : qgcPal.button
                                enabled:            modelData >= control._pickerMin && modelData <= control._pickerMax
                                onClicked:          control._setPicker(modelData)
                            }
                        }
                    }
                }
            }

            // Checks
            Repeater {
                model: control._checks
                RowLayout {
                    spacing: control._u * 0.4
                    Rectangle {
                        Layout.preferredWidth:  control._u * 0.4
                        Layout.preferredHeight: Layout.preferredWidth
                        radius:                 width / 2
                        color:                  modelData.color
                    }
                    QGCLabel {
                        text:           modelData.text
                        color:          "#C9CDD1"
                        font.pointSize: ScreenTools.smallFontPointSize
                    }
                }
            }

            QGCCheckBox {
                id:         optionCheckBox
                visible:    text !== ""
            }

            // Hold-to-confirm: the bar fills while held, the action runs when it is full
            DelayButton {
                id:                     holdButton
                visible:                !control._quickConfirm && !control._yesNo
                Layout.fillWidth:       true
                Layout.preferredHeight: control._u * 2.6
                delay:                  1500
                text:                   qsTr("누르고 있으면 %1").arg(control.title)

                onActivated: control._execute()

                background: Rectangle {
                    radius:         control._u * 0.4
                    color:          Qt.rgba(control._tone.r, control._tone.g, control._tone.b, 0.14)
                    border.color:   control._tone
                    border.width:   1
                    clip:           true
                    Rectangle {
                        width:  parent.width * holdButton.progress
                        height: parent.height
                        radius: parent.radius
                        color:  control._tone
                    }
                }
                contentItem: QGCLabel {
                    text:                   holdButton.text
                    horizontalAlignment:    Text.AlignHCenter
                    verticalAlignment:      Text.AlignVCenter
                    font.bold:              true
                    color:                  holdButton.progress > 0.55 ? (Qt.colorEqual(control._tone, control._red) ? "#FFFFFF" : "#0E0F11") : qgcPal.text
                }
            }

            // Pause / altitude: plain confirm / cancel. 시동: 예 / 아니요
            RowLayout {
                Layout.fillWidth:   true
                visible:            control._quickConfirm || control._yesNo
                spacing:            control._u * 0.5

                QGCButton {
                    Layout.fillWidth:       true
                    Layout.preferredHeight: control._u * 2.6
                    text:                   control._yesNo ? qsTr("아니요") : qsTr("취소")
                    onClicked:              control.confirmCancelled()
                }
                Button {
                    id:                     quickConfirmButton
                    Layout.fillWidth:       true
                    Layout.preferredHeight: control._u * 2.6
                    text:                   control._isArm ? qsTr("예 · 시동") : (control._yesNo ? qsTr("예 · 미션 시작") : qsTr("확인 · %1").arg(control.title))
                    enabled:                !control._altInput || control._altValid
                    opacity:                enabled ? 1 : 0.4
                    onClicked:              control._isArm ? control._startArmCountdown() : control._execute()

                    background: Rectangle {
                        radius:         control._u * 0.4
                        color:          quickConfirmButton.pressed ? Qt.darker(control._tone, 1.2) : control._tone
                    }
                    contentItem: QGCLabel {
                        text:                   quickConfirmButton.text
                        horizontalAlignment:    Text.AlignHCenter
                        verticalAlignment:      Text.AlignVCenter
                        font.bold:              true
                        color:                  "#0E0F11"
                    }
                }
            }

            QGCLabel {
                Layout.fillWidth:       true
                visible:                !control._quickConfirm && !control._yesNo
                horizontalAlignment:    Text.AlignHCenter
                text:                   holdButton.pressed ? qsTr("계속 누르고 있으세요 · 손을 떼면 취소됩니다") : qsTr("버튼을 누르고 있으면 바가 차오르고, 끝까지 차면 실행됩니다")
                color:                  "#6E757B"
                font.pointSize:         ScreenTools.smallFontPointSize
                wrapMode:               Text.WordWrap
            }
        }
    }

    // ---------------- 시동 countdown (big 3·2·1 in the middle of the screen) ----------------
    property int    _count:         0
    property var    _countVehicle:  null
    property int    _countAction:   0
    property var    _countData
    property double _countLastRx:   0       // ms: last MAVLink message from _countVehicle
    readonly property int _rxStaleMs: 2000  // heartbeat-loss detection takes ~3.5 s, too slow for a 3 s count

    function _startArmCountdown() {
        _countVehicle = _activeVehicle
        _countAction = action
        _countData = actionData
        if (!_countVehicle || _countVehicle.armed || _commLost(_countVehicle)) {
            confirmCancelled()
            return
        }
        visible = false
        guidedValueSlider.visible = false
        _countLastRx = Date.now()
        _count = 3
        countOverlay.open()
        countTimer.restart()
        QGroundControl.audioOutput.sayClip("count_3", "3")
    }

    function _commLost(vehicle) {
        return !vehicle || !vehicle.vehicleLinkManager || vehicle.vehicleLinkManager.communicationLost
    }

    function _rxStale() {
        return Date.now() - _countLastRx > _rxStaleMs
    }

    // Any cancel path (취소, Esc, hideTrigger from the controller, reset) ends the countdown
    function _stopArmCountdown() {
        countTimer.stop()
        _count = 0
        _countVehicle = null
        countOverlay.close()
    }

    function _cancelArmCountdown() {
        confirmCancelled()      // reset() -> _stopArmCountdown()
    }

    function _finishArmCountdown() {
        var vehicle = _countVehicle
        _stopArmCountdown()
        // Re-check at zero: same vehicle, link alive (recent messages), not armed yet
        if (!vehicle || vehicle !== _activeVehicle || vehicle.armed || _commLost(vehicle)) {
            confirmCancelled()
            return
        }
        if (_rxStale()) {
            confirmCancelled()
            armResult.fail(qsTr("기체 신호가 끊겨 시동하지 않았습니다"))
            return
        }
        hideTrigger = false
        if (guidedController.executeAction(_countAction, _countData, 0, false)) {
            armResult.watch(vehicle)
        } else {
            armResult.fail(qsTr("시동 명령을 보내지 못했습니다"))
        }
    }

    Timer {
        id:         countTimer
        interval:   1000
        repeat:     true
        onTriggered: {
            control._count--
            if (control._count > 0 && control._rxStale()) {
                control._cancelArmCountdown()
                armResult.fail(qsTr("기체 신호가 끊겨 시동을 취소했습니다"))
                return
            }
            if (control._count <= 0) {
                control._finishArmCountdown()
            } else {
                QGroundControl.audioOutput.sayClip("count_" + control._count, String(control._count))
            }
        }
    }

    // Vehicle lost or switched during the countdown: cancel
    Connections {
        target: QGroundControl.multiVehicleManager
        enabled: control._count > 0
        function onActiveVehicleChanged() { control._cancelArmCountdown() }
    }
    // Heartbeat lost (link still open, so the vehicle stays active): cancel too
    Connections {
        target:     control._countVehicle && control._countVehicle.vehicleLinkManager ? control._countVehicle.vehicleLinkManager : null
        enabled:    control._count > 0
        ignoreUnknownSignals: true
        function onCommunicationLostChanged() { control._cancelArmCountdown() }
    }
    // Armed from the RC (or anything else) during the countdown: nothing left to do
    Connections {
        target:     control._countVehicle
        enabled:    control._count > 0
        ignoreUnknownSignals: true
        function onArmedChanged() { control._cancelArmCountdown() }
        function onMessagesReceivedChanged() { control._countLastRx = Date.now() }
    }

    // Big centred "미션 비행 시작" after 예 on mission start; does not block the map
    Popup {
        id:             missionBanner
        parent:         Overlay.overlay
        x:              Math.round((parent.width - width) / 2)
        y:              Math.round((parent.height - height) / 2)
        modal:          false
        focus:          false
        closePolicy:    Popup.NoAutoClose
        padding:        control._u * 2.2
        opacity:        1

        function showBanner() {
            missionBannerFade.stop()
            opacity = 1
            open()
            missionBannerTimer.restart()
            QGroundControl.audioOutput.sayClip("mission_start", "Mission start")
        }

        background: Rectangle {
            radius:         control._u * 1.2
            color:          Qt.rgba(0.05, 0.06, 0.07, 0.88)
            border.color:   "#22C55E"
            border.width:   control._u * 0.35
        }

        contentItem: ColumnLayout {
            spacing: control._u * 0.6
            QGCLabel {
                Layout.alignment:   Qt.AlignHCenter
                text:               qsTr("미션 비행 시작")
                color:              "#FFFFFF"
                font.bold:          true
                font.pointSize:     ScreenTools.largeFontPointSize * 2.4
            }
            QGCLabel {
                Layout.alignment:   Qt.AlignHCenter
                text:               qsTr("기체가 업로드된 경로를 따라 비행합니다")
                color:              "#C9CDD2"
                font.pointSize:     ScreenTools.mediumFontPointSize
            }
        }

        Timer {
            id:             missionBannerTimer
            interval:       2200
            onTriggered:    missionBannerFade.start()
        }
        NumberAnimation {
            id:             missionBannerFade
            target:         missionBanner
            property:       "opacity"
            to:             0
            duration:       500
            onFinished:     missionBanner.close()
        }
    }

    Popup {
        id:             countOverlay
        parent:         Overlay.overlay
        width:          parent.width
        height:         parent.height
        modal:          true
        dim:            false
        focus:          true
        closePolicy:    Popup.CloseOnEscape
        padding:        0
        onClosed: {
            if (control._count > 0) {      // Esc
                control._cancelArmCountdown()
            }
        }

        background: Rectangle { color: Qt.rgba(0, 0, 0, 0.55) }

        contentItem: Item {
            ColumnLayout {
                anchors.centerIn:   parent
                spacing:            control._u * 1.2

                QGCLabel {
                    Layout.alignment:   Qt.AlignHCenter
                    text:               qsTr("시동 준비 · 프로펠러에서 떨어지세요")
                    color:              "#FFFFFF"
                    font.bold:          true
                    font.pointSize:     ScreenTools.largeFontPointSize
                }

                // Big number in a ring that empties each second
                Item {
                    Layout.alignment:       Qt.AlignHCenter
                    Layout.preferredWidth:  control._u * 14
                    Layout.preferredHeight: control._u * 14

                    Rectangle {
                        anchors.fill:   parent
                        radius:         width / 2
                        color:          Qt.rgba(0.05, 0.06, 0.07, 0.85)
                        border.color:   "#2A2D31"
                        border.width:   control._u * 0.5
                    }
                    Canvas {
                        id:             ring
                        anchors.fill:   parent
                        property real fraction: 1
                        onFractionChanged: requestPaint()
                        onPaint: {
                            var ctx = getContext("2d")
                            ctx.reset()
                            var w = control._u * 0.5
                            ctx.strokeStyle = control._accent
                            ctx.lineWidth = w
                            ctx.lineCap = "round"
                            ctx.beginPath()
                            ctx.arc(width / 2, height / 2, width / 2 - w / 2, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * fraction, false)
                            ctx.stroke()
                        }
                        NumberAnimation on fraction {
                            id:         ringAnim
                            from:       1
                            to:         0
                            duration:   1000
                            running:    false
                        }
                    }
                    QGCLabel {
                        id:                 countLabel
                        anchors.centerIn:   parent
                        text:               control._count > 0 ? control._count : ""
                        color:              "#FFFFFF"
                        font.family:        ScreenTools.fixedFontFamily
                        font.bold:          true
                        font.pixelSize:     control._u * 8
                        onTextChanged: {
                            if (countLabel.text !== "") {
                                ringAnim.restart()
                                countPulse.restart()
                            }
                        }
                        SequentialAnimation on scale {
                            id:         countPulse
                            running:    false
                            NumberAnimation { from: 1.35; to: 1.0; duration: 300; easing.type: Easing.OutCubic }
                        }
                    }
                }

                Button {
                    id:                     countCancelButton
                    Layout.alignment:       Qt.AlignHCenter
                    Layout.preferredWidth:  control._u * 14
                    Layout.preferredHeight: control._u * 3
                    text:                   qsTr("취소")
                    onClicked:              control._cancelArmCountdown()
                    background: Rectangle {
                        radius:         control._u * 0.5
                        color:          countCancelButton.pressed ? "#B02A2A" : "#D93636"
                    }
                    contentItem: QGCLabel {
                        text:                   countCancelButton.text
                        horizontalAlignment:    Text.AlignHCenter
                        verticalAlignment:      Text.AlignVCenter
                        color:                  "#FFFFFF"
                        font.bold:              true
                        font.pointSize:         ScreenTools.largeFontPointSize
                    }
                }
                QGCLabel {
                    Layout.alignment:   Qt.AlignHCenter
                    text:               qsTr("Esc 또는 취소를 누르면 시동하지 않습니다")
                    color:              "#C9CDD1"
                    font.pointSize:     ScreenTools.smallFontPointSize
                }
            }
        }
    }

    // After the command: confirm the vehicle actually armed, else say so
    QtObject {
        id: armResult
        property var vehicle: null
        function watch(v) {
            if (v.armed) {
                doneToast.showText(qsTr("시동 걸림"))
                return
            }
            vehicle = v
            armWaitTimer.restart()
        }
        function fail(reason) {
            vehicle = null
            armWaitTimer.stop()
            failToast.show(reason)
        }
    }
    Connections {
        target:     armResult.vehicle
        ignoreUnknownSignals: true
        function onArmedChanged() {
            if (armResult.vehicle && armResult.vehicle.armed) {
                armWaitTimer.stop()
                armResult.vehicle = null
                doneToast.showText(qsTr("시동 걸림"))
            }
        }
    }
    Timer {
        id:         armWaitTimer
        interval:   4000
        onTriggered: armResult.fail(qsTr("시동이 걸리지 않았습니다 · 메시지 창에서 거부 이유를 확인하세요"))
    }

    Popup {
        id:             failToast
        parent:         Overlay.overlay
        modal:          false
        focus:          false
        closePolicy:    Popup.NoAutoClose
        x:              (parent.width - width) / 2
        y:              Math.round(parent.height * 0.2)     // below the message pill and the comm-lost banner
        padding:        control._u * 0.6

        property string text
        function show(t) {
            text = t
            open()
            failTimer.restart()
        }
        background: Rectangle {
            radius:         height / 2
            color:          Qt.rgba(0.07, 0.08, 0.09, 0.94)
            border.color:   control._red
        }
        contentItem: QGCLabel {
            text:       "✕  " + failToast.text
            color:      control._red
            font.bold:  true
        }
        Timer {
            id:             failTimer
            interval:       5000
            onTriggered:    failToast.close()
        }
    }

    // ---------------- Done toast ----------------
    Popup {
        id:             doneToast
        parent:         Overlay.overlay
        modal:          false
        focus:          false
        closePolicy:    Popup.NoAutoClose
        x:              (parent.width - width) / 2
        y:              Math.round(parent.height * 0.2)     // below the message pill and the comm-lost banner
        padding:        control._u * 0.6

        property string text

        function show(actionTitle) {
            showText(qsTr("%1 명령을 보냈습니다").arg(actionTitle))
        }
        function showText(t) {
            text = t
            open()
            toastTimer.restart()
        }

        background: Rectangle {
            radius:         height / 2
            color:          Qt.rgba(0.07, 0.08, 0.09, 0.94)
            border.color:   control._green
        }
        contentItem: QGCLabel {
            text:       "✓  " + doneToast.text
            color:      control._green
            font.bold:  true
        }

        Timer {
            id:             toastTimer
            interval:       2500
            onTriggered:    doneToast.close()
        }
    }
}

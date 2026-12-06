import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

// AeroResearch quick tools (Mission Planner style Ctrl+F): FC reboot and window toggles.
Popup {
    id:             control
    parent:         Overlay.overlay
    x:              Math.round((parent.width - width) / 2)
    width:          _u * 22
    padding:        _u * 0.8
    modal:          true
    focus:          true
    closePolicy:    Popup.CloseOnEscape | Popup.CloseOnPressOutside

    readonly property real _u:          ScreenTools.defaultFontPixelHeight
    property var  _vehicle:             QGroundControl.multiVehicleManager.activeVehicle
    property bool _armed:               _vehicle ? _vehicle.armed : false
    property bool _confirmReboot:       false

    function toggle() {
        if (opened) {
            close()
        } else {
            _confirmReboot = false
            open()
        }
    }

    onClosed: _confirmReboot = false

    background: Rectangle {
        color:          "#0E0F11"
        border.color:   "#2A2D31"
        radius:         control._u * 0.5
    }

    // Scrolls when the window is shorter than the tool list (laptops)
    height:         Math.min(quickColumn.implicitHeight + topPadding + bottomPadding, parent.height - _u * 2)
    y:              Math.max(_u, Math.round((parent.height - height) / 3))

    contentItem: QGCFlickable {
        clip:           true
        contentWidth:   width
        contentHeight:  quickColumn.implicitHeight
        flickableDirection: Flickable.VerticalFlick

    ColumnLayout {
        id:         quickColumn
        width:      parent.width - control._u * 0.6    // room for the scroll bar
        spacing:    control._u * 0.5

        RowLayout {
            Layout.fillWidth: true
            QGCLabel {
                Layout.fillWidth:   true
                text:               qsTr("빠른 도구")
                font.bold:          true
            }
            QGCLabel {
                text:           Qt.platform.os === "osx" ? "⌘F" : "Ctrl+F"
                color:          "#6E757B"
                font.pointSize: ScreenTools.smallFontPointSize
            }
        }

        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: "#2A2D31" }

        // ---- FC reboot ----
        Rectangle {
            Layout.fillWidth:       true
            Layout.preferredHeight: rebootColumn.implicitHeight + control._u * 0.8
            radius:                 control._u * 0.35
            color:                  control._confirmReboot ? Qt.rgba(1, 0.3, 0.3, 0.12) : "#15181B"
            border.color:           control._confirmReboot ? "#FF4D4D" : "#2A2D31"

            ColumnLayout {
                id:                 rebootColumn
                anchors.left:       parent.left
                anchors.right:      parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.margins:    control._u * 0.5
                spacing:            control._u * 0.3

                RowLayout {
                    Layout.fillWidth: true
                    ColumnLayout {
                        Layout.fillWidth:   true
                        spacing:            0
                        QGCLabel { text: qsTr("FC 재부팅"); font.bold: true }
                        QGCLabel {
                            Layout.fillWidth:   true
                            text:               !control._vehicle ? qsTr("기체 연결 안 됨")
                                              : (control._armed ? qsTr("시동 중에는 재부팅할 수 없습니다") : qsTr("비행 컨트롤러를 다시 시작합니다"))
                            color:              control._armed ? "#FFB020" : "#9BA1A6"
                            font.pointSize:     ScreenTools.smallFontPointSize
                            wrapMode:           Text.WordWrap
                        }
                    }
                    QGCButton {
                        visible:    !control._confirmReboot
                        enabled:    !!control._vehicle && !control._armed
                        text:       qsTr("재부팅")
                        onClicked:  control._confirmReboot = true
                    }
                }

                RowLayout {
                    Layout.fillWidth:   true
                    visible:            control._confirmReboot
                    QGCLabel {
                        Layout.fillWidth:   true
                        text:               qsTr("정말 재부팅할까요? 잠시 연결이 끊깁니다.")
                        color:              "#FF8A8A"
                        font.pointSize:     ScreenTools.smallFontPointSize
                        wrapMode:           Text.WordWrap
                    }
                    QGCButton {
                        text:       qsTr("취소")
                        onClicked:  control._confirmReboot = false
                    }
                    QGCButton {
                        text:       qsTr("재부팅 실행")
                        enabled:    !!control._vehicle && !control._armed
                        onClicked: {
                            if (control._vehicle && !control._armed) {
                                control._vehicle.rebootVehicle()
                            }
                            control.close()
                        }
                    }
                }
            }
        }

        // ---- Window toggles ----
        Repeater {
            model: [
                { label: qsTr("근접 센서 창"),  sub: qsTr("방향별 장애물 거리"),        key: "proximity" },
                { label: qsTr("진동 · EKF 창"), sub: qsTr("진동 · EKF 상태 · 플래그"),  key: "health" },
                { label: qsTr("키보드 조종"),   sub: qsTr("비행 중 · W/S/A/D + 방향키 (모드2)"), key: "keyboard" },
                { label: qsTr("AI 비서"),       sub: qsTr("GPT 질문 · 비행 요약 · 경고 해설"), key: "ai" }
            ]

            Rectangle {
                id:                     toggleItem
                Layout.fillWidth:       true
                Layout.preferredHeight: toggleRow.implicitHeight + control._u * 0.6
                radius:                 control._u * 0.35
                color:                  toggleMouse.containsMouse ? "#1C1F23" : "#15181B"
                border.color:           "#2A2D31"

                property bool _on: modelData.key === "proximity" ? globals.aeroProximityPanelVisible
                                 : (modelData.key === "keyboard" ? globals.aeroKeyboardControlActive
                                 : (modelData.key === "ai" ? globals.aeroAIPanelVisible : globals.aeroHealthPanelVisible))

                RowLayout {
                    id:                 toggleRow
                    anchors.left:       parent.left
                    anchors.right:      parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.margins:    control._u * 0.5

                    ColumnLayout {
                        Layout.fillWidth:   true
                        spacing:            0
                        QGCLabel { Layout.fillWidth: true; text: modelData.label; font.bold: true }
                        QGCLabel { Layout.fillWidth: true; text: modelData.sub; color: "#9BA1A6"; wrapMode: Text.WordWrap; font.pointSize: ScreenTools.smallFontPointSize }
                    }
                    // on/off pill (same right edge on every row)
                    Rectangle {
                        Layout.alignment:       Qt.AlignRight | Qt.AlignVCenter
                        Layout.preferredWidth:  control._u * 3.2
                        Layout.preferredHeight: control._u * 1.4
                        radius:                 height / 2
                        color:                  toggleItem._on ? QGroundControl.globalPalette.brandingBlue : "#2A2D31"
                        QGCLabel {
                            anchors.centerIn:   parent
                            text:               toggleItem._on ? "ON" : "OFF"
                            color:              toggleItem._on ? "#0E0F11" : "#9BA1A6"
                            font.bold:          true
                            font.pointSize:     ScreenTools.smallFontPointSize
                        }
                    }
                }

                MouseArea {
                    id:             toggleMouse
                    anchors.fill:   parent
                    hoverEnabled:   true
                    cursorShape:    Qt.PointingHandCursor
                    onClicked: {
                        if (modelData.key === "proximity") {
                            globals.aeroProximityPanelVisible = !globals.aeroProximityPanelVisible
                        } else if (modelData.key === "ai") {
                            globals.aeroAIPanelVisible = !globals.aeroAIPanelVisible
                        } else if (modelData.key === "keyboard") {
                            globals.aeroKeyboardControlActive = !globals.aeroKeyboardControlActive
                            control.close()     // give keyboard focus back to the fly view
                        } else {
                            globals.aeroHealthPanelVisible = !globals.aeroHealthPanelVisible
                        }
                    }
                }
            }
        }

        // ---- Video diagnostics ----
        Rectangle {
            Layout.fillWidth:       true
            Layout.preferredHeight: diagRow.implicitHeight + control._u * 0.6
            radius:                 control._u * 0.35
            color:                  "#15181B"
            border.color:           "#2A2D31"

            RowLayout {
                id:                     diagRow
                anchors.left:           parent.left
                anchors.right:          parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.margins:        control._u * 0.5

                ColumnLayout {
                    Layout.fillWidth:   true
                    spacing:            0
                    QGCLabel { text: qsTr("영상 진단 로그"); font.bold: true }
                    QGCLabel {
                        Layout.fillWidth:   true
                        text:               QGroundControl.videoManager.diagnosticsRunning ? qsTr("기록 중… 60초 뒤 바탕화면에 저장")
                                                                                          : qsTr("영상을 다시 연결하며 60초 동안 기록")
                        color:              "#9BA1A6"
                        font.pointSize:     ScreenTools.smallFontPointSize
                        wrapMode:           Text.WordWrap
                    }
                }
                QGCButton {
                    text:       qsTr("기록 시작")
                    enabled:    !QGroundControl.videoManager.diagnosticsRunning
                    onClicked:  QGroundControl.videoManager.startVideoDiagnostics()
                }
            }
        }

        // ---- Payload buttons ----
        Rectangle {
            Layout.fillWidth:       true
            Layout.preferredHeight: payloadColumn.implicitHeight + control._u * 0.8
            radius:                 control._u * 0.35
            color:                  "#15181B"
            border.color:           "#2A2D31"

            ColumnLayout {
                id:                     payloadColumn
                anchors.left:           parent.left
                anchors.right:          parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.margins:        control._u * 0.5
                spacing:                control._u * 0.3

                QGCLabel { text: qsTr("화물 버튼"); font.bold: true }
                RowLayout {
                    id:                 payloadModeRow
                    Layout.fillWidth:   true
                    spacing:            control._u * 0.3

                    Repeater {
                        model: [ { mode: "off", label: qsTr("끄기") }, { mode: "hook", label: qsTr("후크 + 윈치") }, { mode: "gripper", label: qsTr("그리퍼") } ]

                        QGCButton {
                            required property var modelData
                            Layout.fillWidth:   true
                            text:               modelData.label
                            checkable:          true
                            checked:            globals.aeroPayloadMode === modelData.mode
                            onClicked:          globals.aeroPayloadMode = modelData.mode
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth:   true
                    visible:            globals.aeroPayloadMode !== "off"
                    spacing:            control._u * 0.3

                    QGCLabel { text: qsTr("버튼 크기"); Layout.fillWidth: true }
                    QGCButton {
                        text:       "−"
                        enabled:    globals.aeroPayloadScale > 0.6
                        onClicked:  globals.aeroPayloadScale = Math.round(Math.max(0.6, globals.aeroPayloadScale - 0.1) * 10) / 10
                    }
                    QGCLabel {
                        Layout.preferredWidth:  control._u * 3
                        horizontalAlignment:    Text.AlignHCenter
                        text:                   Math.round(globals.aeroPayloadScale * 100) + "%"
                    }
                    QGCButton {
                        text:       "+"
                        enabled:    globals.aeroPayloadScale < 2.0
                        onClicked:  globals.aeroPayloadScale = Math.round(Math.min(2.0, globals.aeroPayloadScale + 0.1) * 10) / 10
                    }
                }

                // Hook / winch outputs: servo number and PWM (max = open / up, min = close / down)
                GridLayout {
                    Layout.fillWidth:   true
                    visible:            globals.aeroPayloadMode === "hook"
                    columns:            4
                    rowSpacing:         control._u * 0.25
                    columnSpacing:      control._u * 0.3

                    QGCLabel { text: qsTr("후크 서보") }
                    QGCTextField {
                        Layout.preferredWidth:  control._u * 3
                        text:                   globals.aeroPayloadHookServo
                        inputMethodHints:       Qt.ImhDigitsOnly
                        validator:              IntValidator { bottom: 1; top: 32 }
                        onEditingFinished:      if (acceptableInput) { globals.aeroPayloadHookServo = parseInt(text) }
                    }
                    QGCLabel { text: qsTr("열림(최대)") }
                    QGCTextField {
                        Layout.preferredWidth:  control._u * 4
                        text:                   globals.aeroPayloadHookOpenPwm
                        inputMethodHints:       Qt.ImhDigitsOnly
                        validator:              IntValidator { bottom: 800; top: 2200 }
                        onEditingFinished:      if (acceptableInput) { globals.aeroPayloadHookOpenPwm = parseInt(text) }
                    }
                    Item { Layout.columnSpan: 2; Layout.preferredHeight: 1 }
                    QGCLabel { text: qsTr("닫힘(최소)") }
                    QGCTextField {
                        Layout.preferredWidth:  control._u * 4
                        text:                   globals.aeroPayloadHookClosePwm
                        inputMethodHints:       Qt.ImhDigitsOnly
                        validator:              IntValidator { bottom: 800; top: 2200 }
                        onEditingFinished:      if (acceptableInput) { globals.aeroPayloadHookClosePwm = parseInt(text) }
                    }

                    QGCLabel { text: qsTr("줄 서보") }
                    QGCTextField {
                        Layout.preferredWidth:  control._u * 3
                        text:                   globals.aeroPayloadLineServo
                        inputMethodHints:       Qt.ImhDigitsOnly
                        validator:              IntValidator { bottom: 1; top: 32 }
                        onEditingFinished:      if (acceptableInput) { globals.aeroPayloadLineServo = parseInt(text) }
                    }
                    QGCLabel { text: qsTr("올림(최대)") }
                    QGCTextField {
                        Layout.preferredWidth:  control._u * 4
                        text:                   globals.aeroPayloadLineUpPwm
                        inputMethodHints:       Qt.ImhDigitsOnly
                        validator:              IntValidator { bottom: 800; top: 2200 }
                        onEditingFinished:      if (acceptableInput) { globals.aeroPayloadLineUpPwm = parseInt(text) }
                    }
                    Item { Layout.columnSpan: 2; Layout.preferredHeight: 1 }
                    QGCLabel { text: qsTr("내림(최소)") }
                    QGCTextField {
                        Layout.preferredWidth:  control._u * 4
                        text:                   globals.aeroPayloadLineDownPwm
                        inputMethodHints:       Qt.ImhDigitsOnly
                        validator:              IntValidator { bottom: 800; top: 2200 }
                        onEditingFinished:      if (acceptableInput) { globals.aeroPayloadLineDownPwm = parseInt(text) }
                    }
                    Item { Layout.columnSpan: 2; Layout.preferredHeight: 1 }
                    QGCLabel { text: qsTr("멈춤(중립)") }
                    QGCTextField {
                        Layout.preferredWidth:  control._u * 4
                        text:                   globals.aeroPayloadLineStopPwm
                        inputMethodHints:       Qt.ImhDigitsOnly
                        validator:              IntValidator { bottom: 800; top: 2200 }
                        onEditingFinished:      if (acceptableInput) { globals.aeroPayloadLineStopPwm = parseInt(text) }
                    }
                }

                // Gripper output: the flight controller's gripper function, or a servo output directly
                RowLayout {
                    Layout.fillWidth:   true
                    visible:            globals.aeroPayloadMode === "gripper"
                    spacing:            control._u * 0.3

                    Repeater {
                        model: [ { output: "fc", label: qsTr("FC 그리퍼 기능") }, { output: "servo", label: qsTr("서보 직접") } ]

                        QGCButton {
                            required property var modelData
                            Layout.fillWidth:   true
                            text:               modelData.label
                            checkable:          true
                            checked:            globals.aeroPayloadGripperOutput === modelData.output
                            onClicked:          globals.aeroPayloadGripperOutput = modelData.output
                        }
                    }
                }

                GridLayout {
                    Layout.fillWidth:   true
                    visible:            globals.aeroPayloadMode === "gripper" && globals.aeroPayloadGripperOutput === "servo"
                    columns:            4
                    rowSpacing:         control._u * 0.25
                    columnSpacing:      control._u * 0.3

                    QGCLabel { text: qsTr("그리퍼 서보") }
                    QGCTextField {
                        Layout.preferredWidth:  control._u * 3
                        text:                   globals.aeroPayloadGripperServo
                        inputMethodHints:       Qt.ImhDigitsOnly
                        validator:              IntValidator { bottom: 1; top: 32 }
                        onEditingFinished:      if (acceptableInput) { globals.aeroPayloadGripperServo = parseInt(text) }
                    }
                    QGCLabel { text: qsTr("잡기") }
                    QGCTextField {
                        Layout.preferredWidth:  control._u * 4
                        text:                   globals.aeroPayloadGripperGrabPwm
                        inputMethodHints:       Qt.ImhDigitsOnly
                        validator:              IntValidator { bottom: 800; top: 2200 }
                        onEditingFinished:      if (acceptableInput) { globals.aeroPayloadGripperGrabPwm = parseInt(text) }
                    }
                    Item { Layout.columnSpan: 2; Layout.preferredHeight: 1 }
                    QGCLabel { text: qsTr("투하") }
                    QGCTextField {
                        Layout.preferredWidth:  control._u * 4
                        text:                   globals.aeroPayloadGripperReleasePwm
                        inputMethodHints:       Qt.ImhDigitsOnly
                        validator:              IntValidator { bottom: 800; top: 2200 }
                        onEditingFinished:      if (acceptableInput) { globals.aeroPayloadGripperReleasePwm = parseInt(text) }
                    }
                }

                QGCLabel {
                    Layout.fillWidth:   true
                    visible:            globals.aeroPayloadMode === "gripper" && globals.aeroPayloadGripperOutput !== "servo"
                    wrapMode:           Text.WordWrap
                    color:              "#9BA1A6"
                    font.pointSize:     ScreenTools.smallFontPointSize
                    text:               qsTr("비행 컨트롤러의 그리퍼 기능(잡기/놓기 명령)을 씁니다. 서보 번호와 값은 비행 컨트롤러 그리퍼 설정을 따릅니다.")
                }
            }
        }

        // ---- Video source ----
        Rectangle {
            Layout.fillWidth:       true
            Layout.preferredHeight: videoSourceColumn.implicitHeight + control._u * 0.8
            radius:                 control._u * 0.35
            color:                  "#15181B"
            border.color:           "#2A2D31"

            ColumnLayout {
                id:                     videoSourceColumn
                anchors.left:           parent.left
                anchors.right:          parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.margins:        control._u * 0.5
                spacing:                control._u * 0.3

                QGCLabel { text: qsTr("영상 선택"); font.bold: true }
                AeroVideoSourcePicker { Layout.fillWidth: true }
            }
        }

        // ---- Voice announcements ----
        Rectangle {
            Layout.fillWidth:       true
            Layout.preferredHeight: voiceColumn.implicitHeight + control._u * 0.8
            radius:                 control._u * 0.35
            color:                  "#15181B"
            border.color:           "#2A2D31"

            ColumnLayout {
                id:                 voiceColumn
                anchors.left:       parent.left
                anchors.right:      parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.margins:    control._u * 0.5
                spacing:            control._u * 0.35

                RowLayout {
                    Layout.fillWidth: true
                    ColumnLayout {
                        Layout.fillWidth:   true
                        spacing:            0
                        QGCLabel { text: qsTr("음성 안내"); font.bold: true }
                        QGCLabel {
                            Layout.fillWidth:   true
                            text:               QGroundControl.audioOutput && QGroundControl.audioOutput.korean
                                                ? qsTr("한국어로 안내합니다") : qsTr("한국어 목소리를 고르면 한국어로 안내합니다")
                            color:              "#9BA1A6"
                            font.pointSize:     ScreenTools.smallFontPointSize
                            wrapMode:           Text.WordWrap
                        }
                    }
                    QGCButton {
                        text:       qsTr("테스트")
                        onClicked:  QGroundControl.audioOutput.testVoice()
                    }
                }

                QGCComboBox {
                    id:                 voiceCombo
                    Layout.fillWidth:   true
                    model:              QGroundControl.audioOutput ? QGroundControl.audioOutput.voiceNames : []
                    currentIndex:       QGroundControl.audioOutput ? model.indexOf(QGroundControl.audioOutput.voiceName) : -1
                    onActivated:        (index) => QGroundControl.audioOutput.voiceName = model[index]
                }

                RowLayout {
                    Layout.fillWidth:   true
                    QGCLabel { text: qsTr("속도"); color: "#9BA1A6"; font.pointSize: ScreenTools.smallFontPointSize }
                    QGCButton {
                        text:       "−"
                        onClicked:  QGroundControl.audioOutput.rate = Math.round((QGroundControl.audioOutput.rate - 0.1) * 10) / 10
                    }
                    QGCLabel {
                        Layout.preferredWidth:  control._u * 3
                        horizontalAlignment:    Text.AlignHCenter
                        text:                   QGroundControl.audioOutput ? (QGroundControl.audioOutput.rate > 0 ? "+" : "") + Math.round(QGroundControl.audioOutput.rate * 100) + "%" : ""
                        font.family:            ScreenTools.fixedFontFamily
                    }
                    QGCButton {
                        text:       "+"
                        onClicked:  QGroundControl.audioOutput.rate = Math.round((QGroundControl.audioOutput.rate + 0.1) * 10) / 10
                    }
                    Item { Layout.fillWidth: true }
                }

                // Recorded voice pack (male voice actor)
                RowLayout {
                    Layout.fillWidth: true
                    QGCCheckBox {
                        text:       qsTr("녹음 음성 사용")
                        checked:    QGroundControl.audioOutput ? QGroundControl.audioOutput.voicePack : false
                        onClicked:  QGroundControl.audioOutput.voicePack = checked
                    }
                    QGCLabel {
                        Layout.fillWidth:   true
                        horizontalAlignment: Text.AlignRight
                        text:               QGroundControl.audioOutput ? qsTr("%1개 있음").arg(QGroundControl.audioOutput.voicePackClips) : ""
                        color:              "#9BA1A6"
                        font.pointSize:     ScreenTools.smallFontPointSize
                    }
                    QGCButton {
                        text:       qsTr("폴더")
                        visible:    !ScreenTools.isMobile
                        onClicked: {
                            QGroundControl.audioOutput.reloadVoicePack()
                            Qt.openUrlExternally("file:///" + QGroundControl.audioOutput.voicePackFolder)
                        }
                    }
                }
            }
        }

        QGCLabel {
            Layout.fillWidth:   true
            text:               qsTr("Esc 또는 바깥을 누르면 닫힙니다")
            color:              "#6E757B"
            font.pointSize:     ScreenTools.smallFontPointSize
            horizontalAlignment: Text.AlignHCenter
        }
    }
    }
}

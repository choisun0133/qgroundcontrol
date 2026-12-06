import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

// AeroResearch start screen: shown over the Fly View until a vehicle connects.
// Lets the operator pick USB / RF telemetry / LTE server, connect, or reuse a saved link.
Rectangle {
    id:     control
    color:  qgcPal.windowShadeDark

    // Set by the "start without connection" button; reset when a vehicle disconnects.
    property bool   dismissed:      false
    property var    _activeVehicle: QGroundControl.multiVehicleManager.activeVehicle
    property var    _linkManager:   QGroundControl.linkManager
    property var    _linkConfigs:   _linkManager.linkConfigurations
    property int    _mode:          ScreenTools.isSerialAvailable ? 1 : 2   // 0 USB, 1 RF, 2 LTE
    property bool   _connecting:    false
    property string _errorText:     ""

    readonly property color _accent:        qgcPal.brandingBlue
    readonly property color _waitColor:     "#F5C518"
    readonly property color _okColor:       qgcPal.colorGreen
    readonly property real  _cardWidth:     Math.min(width - ScreenTools.defaultFontPixelWidth * 4, ScreenTools.defaultFontPixelWidth * 62)
    readonly property real  _margin:        ScreenTools.defaultFontPixelWidth * 2
    readonly property var   _baudRates:     [ "57600", "115200", "921600" ]

    // Also reopened from the menu (연결 화면) while a vehicle is connected, to switch vehicles
    readonly property bool _reopened: globals.aeroStartScreenOpen
    visible: (!_activeVehicle && !dismissed) || _reopened

    // A vehicle coming in while the screen was reopened: back to the fly view
    Connections {
        target: QGroundControl.multiVehicleManager
        function onVehicleAdded(vehicle) {
            control._connecting = false
            connectTimeout.stop()
            globals.aeroStartScreenOpen = false
        }
    }

    function _setAutoConnect(cfg, on) {
        if (!cfg || cfg.autoConnect === on) {
            return
        }
        var edited = _linkManager.startConfigurationEditing(cfg)
        if (edited.linkType === LinkConfiguration.TypeUdp) {
            // UDPConfiguration::setAutoConnect also rewrites the local port (14550) and the global
            // target host; only the auto-connect flag should change here, so put both back.
            var port = edited.localPort
            var hosts = edited.hostList.slice()
            edited.autoConnect = on
            edited.localPort = port
            var now = edited.hostList.slice()
            for (var i = 0; i < now.length; i++) {
                if (hosts.indexOf(now[i]) < 0) {
                    edited.removeHost(now[i])
                }
            }
            for (var j = 0; j < hosts.length; j++) {
                if (edited.hostList.indexOf(hosts[j]) < 0) {
                    edited.addHost(hosts[j])
                }
            }
        } else {
            edited.autoConnect = on
        }
        _linkManager.endConfigurationEditing(cfg, edited)
    }

    on_ActiveVehicleChanged: {
        if (_activeVehicle) {
            _connecting = false
            _errorText = ""
        } else {
            dismissed = false
        }
    }

    // Swallow input so the map underneath does not react while the screen is up
    MouseArea {
        anchors.fill:       parent
        acceptedButtons:    Qt.AllButtons
        onWheel:            (wheel) => { wheel.accepted = true }
    }

    QGCPalette { id: qgcPal; colorGroupEnabled: true }

    function _findConfig(name) {
        for (var i = 0; i < _linkConfigs.count; i++) {
            var cfg = _linkConfigs.get(i)
            if (cfg.name === name) {
                return cfg
            }
        }
        return null
    }

    function _connectConfig(cfg) {
        if (!cfg) {
            return
        }
        _errorText = ""
        _connecting = true
        connectTimeout.restart()
        if (!cfg.link) {
            _linkManager.createConnectedLink(cfg)
        }
    }

    function _connect() {
        _errorText = ""
        if (_mode === 0) {
            // USB direct: auto-connect handles it as soon as the board is plugged in
            _connecting = true
            connectTimeout.restart()
            return
        }

        var host = hostField.text.trim()
        var port = parseInt(portField.text)
        var tcp = protocolCombo.currentIndex === 0
        var name = nameField.text.trim()
        if (name === "") {
            name = _mode === 1 ? qsTr("RF %1").arg(rfPortCombo.currentText)
                               : qsTr("LTE %1 %2:%3").arg(tcp ? "TCP" : "UDP").arg(host).arg(portField.text.trim())
        }

        // Reuse a saved link only if its settings match what is entered now; otherwise replace it
        // (previously a saved link with the same name kept its old protocol/port silently).
        var existing = _findConfig(name)
        if (existing) {
            var same = false
            if (_mode === 1) {
                same = existing.linkType === LinkConfiguration.TypeSerial
                        && existing.portName === _linkManager.serialPorts[Math.max(0, rfPortCombo.currentIndex)]
                        && existing.baud === parseInt(rfBaudCombo.currentText)
            } else if (tcp) {
                same = existing.linkType === LinkConfiguration.TypeTcp && existing.host === host && existing.port === port
            } else {
                same = existing.linkType === LinkConfiguration.TypeUdp && existing.hostList.indexOf(host + ":" + port) >= 0
                        && existing.localPort === 0
            }
            if (same) {
                _connectConfig(existing)
                return
            }
            if (existing.link) {
                // Never replace a link that is up (a vehicle may be flying on it); disconnect it first
                _errorText = qsTr("'%1' 연결이 사용 중입니다. 먼저 연결을 끊거나 다른 이름을 입력해 주세요.").arg(name)
                return
            }
            _linkManager.removeConfiguration(existing)
        }

        var cfg
        if (_mode === 1) {
            if (_linkManager.serialPorts.length === 0) {
                _errorText = qsTr("연결된 텔레메트리 포트가 없습니다. 무선 모뎀을 USB에 꽂아 주세요.")
                return
            }
            cfg = _linkManager.createConfiguration(LinkConfiguration.TypeSerial, name)
            cfg.portName = _linkManager.serialPorts[Math.max(0, rfPortCombo.currentIndex)]
            cfg.baud = parseInt(rfBaudCombo.currentText)
        } else {
            if (host === "" || isNaN(port)) {
                _errorText = qsTr("서버 주소와 포트를 입력해 주세요.")
                return
            }
            if (tcp) {
                cfg = _linkManager.createConfiguration(LinkConfiguration.TypeTcp, name)
                cfg.host = host
                cfg.port = port
            } else {
                cfg = _linkManager.createConfiguration(LinkConfiguration.TypeUdp, name)
                cfg.addHost(host, port)
            }
        }
        cfg.dynamic = false
        cfg.autoConnect = autoConnectCheck.checked
        if (_mode === 2 && !tcp) {
            // UDP client (Mission Planner "UDPCl"): let the OS pick the local port. Auto-connect would
            // bind 14550, which the built-in UDP listener already holds, so replies went to the wrong socket.
            cfg.localPort = 0
        }
        _linkManager.endCreateConfiguration(cfg)
        _connectConfig(_findConfig(name))
    }

    Timer {
        id:         connectTimeout
        interval:   15000
        onTriggered: {
            // No vehicle came in for this attempt (also when another vehicle is already connected)
            if (control._connecting) {
                control._connecting = false
                control._errorText = qsTr("기체 응답이 없습니다. 전원, 안테나, 주소/포트를 확인해 주세요.")
            }
        }
    }

    // Blueprint-style drone line art
    // Rasterised once at window size (cheaper than a curve-rendered full-screen vector)
    Image {
        anchors.fill:       parent
        source:             "/res/AeroDroneLineArt.svg"
        sourceSize.width:   width
        sourceSize.height:  height
        fillMode:           Image.PreserveAspectFit
        asynchronous:       true
        cache:              false
        opacity:            0.9
    }

    // Top accent line
    Rectangle {
        anchors.left:   parent.left
        anchors.right:  parent.right
        height:         Math.max(3, ScreenTools.defaultFontPixelHeight * 0.2)
        color:          control._accent
    }

    // Short windows (laptops): smaller logo so the 연결 button stays on screen without scrolling
    readonly property bool _short: height < ScreenTools.defaultFontPixelHeight * 44

    QGCFlickable {
        anchors.fill:       parent
        contentWidth:       width
        contentHeight:      Math.max(height, column.height + control._margin * 2)
        flickableDirection: Flickable.VerticalFlick

        ColumnLayout {
            id:                         column
            anchors.horizontalCenter:   parent.horizontalCenter
            y:                          Math.max(control._margin, (parent.height - height) / 2)
            width:                      control._cardWidth
            spacing:                    ScreenTools.defaultFontPixelHeight

            // ---- Logo ----
            // Dark disc keeps the mark readable over the line art
            Rectangle {
                Layout.alignment:       Qt.AlignHCenter
                Layout.preferredHeight: ScreenTools.defaultFontPixelHeight * (control._short ? 3.4 : 6.6)
                Layout.preferredWidth:  Layout.preferredHeight
                radius:                 width / 2
                color:                  control.color

                QGCVectorImage {
                    anchors.centerIn:   parent
                    width:              ScreenTools.defaultFontPixelHeight * (control._short ? 3.1 : 6)
                    height:             width
                    source:             "/res/QGCLogoFull.svg"
                }
            }
            Image {
                Layout.alignment:       Qt.AlignHCenter
                Layout.preferredHeight: ScreenTools.defaultFontPixelHeight * 1.1 * QGroundControl.aeroWordmarkScale
                Layout.preferredWidth:  Layout.preferredHeight * QGroundControl.aeroWordmarkAspect
                source:                 "/res/AeroWordmark.svg"
                sourceSize.height:      Layout.preferredHeight * 2
                fillMode:               Image.PreserveAspectFit
            }
            QGCLabel {
                Layout.alignment:   Qt.AlignHCenter
                visible:            !control._short
                text:               "GROUND CONTROL"
                color:              control._accent
                font.bold:          true
                font.letterSpacing: ScreenTools.defaultFontPixelWidth * 0.6
            }

            // ---- Connection card ----
            Rectangle {
                Layout.fillWidth:       true
                Layout.topMargin:       control._short ? 0 : ScreenTools.defaultFontPixelHeight
                Layout.preferredHeight: card.height + control._margin * 2
                radius:                 ScreenTools.defaultFontPixelWidth
                color:                  Qt.rgba(0.07, 0.08, 0.09, 0.55)
                border.color:           Qt.rgba(1, 1, 1, 0.14)
                border.width:           1

                ColumnLayout {
                    id:         card
                    x:          control._margin
                    y:          control._margin
                    width:      parent.width - control._margin * 2
                    spacing:    ScreenTools.defaultFontPixelHeight * 0.8

                    // Reopened while connected: current vehicle, disconnect / close
                    Rectangle {
                        Layout.fillWidth:       true
                        visible:                !!control._activeVehicle
                        Layout.preferredHeight: currentRow.implicitHeight + ScreenTools.defaultFontPixelWidth * 1.4
                        radius:                 ScreenTools.defaultFontPixelWidth * 0.6
                        color:                  Qt.rgba(0.24, 0.86, 0.52, 0.10)
                        border.color:           control._okColor

                        RowLayout {
                            id:                     currentRow
                            anchors.left:           parent.left
                            anchors.right:          parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.margins:        ScreenTools.defaultFontPixelWidth
                            spacing:                ScreenTools.defaultFontPixelWidth

                            ColumnLayout {
                                Layout.fillWidth:   true
                                spacing:            0
                                QGCLabel {
                                    text:       qsTr("지금 연결된 기체")
                                    font.bold:  true
                                }
                                QGCLabel {
                                    Layout.fillWidth:   true
                                    text:               control._activeVehicle ? control._activeVehicle.vehicleLinkManager.primaryLinkName
                                                                                 + (control._activeVehicle.armed ? qsTr(" · 시동 중") : "") : ""
                                    color:              "#9BA1A6"
                                    elide:              Text.ElideRight
                                }
                            }
                            QGCButton {
                                text:       qsTr("연결 끊기")
                                // Never drop the link of an armed vehicle from here
                                enabled:    !!control._activeVehicle && !control._activeVehicle.armed
                                onClicked: {
                                    var vehicle = control._activeVehicle
                                    if (!vehicle || vehicle.armed) {
                                        return
                                    }
                                    // Mark the vehicle's saved links as explicitly disconnected, so an
                                    // auto-connect link is not brought straight back by the reconnect timer
                                    // (links another vehicle also uses are left up; closeVehicle only drops this one)
                                    var names = vehicle.vehicleLinkManager.linkNames
                                    var vehicles = QGroundControl.multiVehicleManager.vehicles
                                    for (var i = 0; i < control._linkConfigs.count; i++) {
                                        var cfg = control._linkConfigs.get(i)
                                        if (!cfg || !cfg.link || names.indexOf(cfg.name) < 0) {
                                            continue
                                        }
                                        var shared = false
                                        for (var v = 0; v < vehicles.count; v++) {
                                            var other = vehicles.get(v)
                                            if (other && other !== vehicle && other.vehicleLinkManager.linkNames.indexOf(cfg.name) >= 0) {
                                                shared = true
                                                break
                                            }
                                        }
                                        if (!shared) {
                                            control._linkManager.disconnectLinkConfiguration(cfg)
                                        }
                                    }
                                    vehicle.closeVehicle()
                                }
                            }
                        }
                    }

                    QGCLabel {
                        text:           qsTr("기체 연결")
                        font.pointSize: ScreenTools.mediumFontPointSize
                        font.bold:      true
                    }

                    // Status banner
                    Rectangle {
                        id:                     statusBanner
                        Layout.fillWidth:       true
                        Layout.preferredHeight: ScreenTools.defaultFontPixelHeight * 2.8
                        radius:                 ScreenTools.defaultFontPixelWidth * 0.75
                        color:                  Qt.rgba(statusColor.r, statusColor.g, statusColor.b, 0.15)
                        border.color:           statusColor
                        border.width:           1

                        property color statusColor: control._errorText !== "" ? qgcPal.colorRed : (control._connecting ? control._accent : control._waitColor)

                        RowLayout {
                            anchors.fill:           parent
                            anchors.leftMargin:     control._margin * 0.75
                            anchors.rightMargin:    control._margin * 0.75
                            spacing:                ScreenTools.defaultFontPixelWidth

                            Rectangle {
                                width:      ScreenTools.defaultFontPixelHeight * 0.7
                                height:     width
                                radius:     width / 2
                                color:      statusBanner.statusColor

                                SequentialAnimation on opacity {
                                    loops:      Animation.Infinite
                                    running:    control.visible
                                    NumberAnimation { to: 0.3; duration: 700 }
                                    NumberAnimation { to: 1.0; duration: 700 }
                                }
                            }
                            QGCLabel {
                                text:           control._errorText !== "" ? qsTr("연결 실패") : (control._connecting ? qsTr("연결 중…") : qsTr("연결 대기 중"))
                                color:          statusBanner.statusColor
                                font.pointSize: ScreenTools.largeFontPointSize
                                font.bold:      true
                            }
                            QGCLabel {
                                Layout.fillWidth:       true
                                horizontalAlignment:    Text.AlignRight
                                elide:                  Text.ElideRight
                                text:                   control._errorText !== "" ? control._errorText : (control._connecting ? qsTr("기체와 통신 확인 중") : qsTr("기체 신호를 기다리는 중"))
                            }
                        }
                    }

                    // Connection type selector
                    RowLayout {
                        Layout.fillWidth:   true
                        spacing:            2

                        Repeater {
                            model: [ qsTr("USB 자동"), qsTr("RF 텔레메트리"), qsTr("LTE 서버") ]

                            QGCButton {
                                Layout.fillWidth:       true
                                Layout.preferredWidth:  1
                                text:                   modelData
                                visible:            index !== 1 || ScreenTools.isSerialAvailable
                                heightFactor:       0.7
                                fontWeight:         Font.Bold
                                backgroundColor:    control._mode === index ? control._accent : Qt.rgba(0.11, 0.12, 0.14, 0.7)
                                textColor:          control._mode === index ? "#0E0F11" : "#ECEDEE"
                                onClicked: {
                                    control._mode = index
                                    control._errorText = ""
                                }
                            }
                        }
                    }

                    // USB
                    QGCLabel {
                        Layout.fillWidth:   true
                        visible:            control._mode === 0
                        wrapMode:           Text.WordWrap
                        text:               qsTr("USB 케이블로 FC를 꽂으면 자동으로 연결됩니다. 별도 설정이 필요 없어요.")
                    }

                    // RF telemetry
                    GridLayout {
                        Layout.fillWidth:   true
                        visible:            control._mode === 1
                        columns:            2
                        columnSpacing:      ScreenTools.defaultFontPixelWidth
                        rowSpacing:         ScreenTools.defaultFontPixelHeight * 0.3

                        QGCLabel { text: qsTr("포트") }
                        QGCLabel { text: qsTr("통신 속도 (baud)") }
                        QGCComboBox {
                            id:                 rfPortCombo
                            Layout.fillWidth:   true
                            model:              control._linkManager.serialPortStrings.length > 0 ? control._linkManager.serialPortStrings : [ qsTr("포트 없음") ]
                        }
                        QGCComboBox {
                            id:                     rfBaudCombo
                            Layout.preferredWidth:  ScreenTools.defaultFontPixelWidth * 16
                            model:                  control._baudRates
                            currentIndex:           0
                        }
                    }

                    // LTE server
                    GridLayout {
                        Layout.fillWidth:   true
                        visible:            control._mode === 2
                        columns:            3
                        columnSpacing:      ScreenTools.defaultFontPixelWidth
                        rowSpacing:         ScreenTools.defaultFontPixelHeight * 0.3

                        QGCLabel { text: qsTr("서버 주소"); Layout.columnSpan: 2 }
                        QGCLabel { text: qsTr("포트") }
                        QGCTextField {
                            id:                 hostField
                            Layout.fillWidth:   true
                            Layout.columnSpan:  2
                            placeholderText:    qsTr("서버 IP 또는 도메인")
                        }
                        QGCTextField {
                            id:                     portField
                            Layout.preferredWidth:  ScreenTools.defaultFontPixelWidth * 12
                            text:                   "5760"
                            inputMethodHints:       Qt.ImhDigitsOnly
                        }
                        QGCLabel { text: qsTr("프로토콜") }
                        QGCLabel { text: qsTr("연결 이름"); Layout.columnSpan: 2 }
                        QGCComboBox {
                            id:                     protocolCombo
                            Layout.preferredWidth:  ScreenTools.defaultFontPixelWidth * 12
                            model:                  [ "TCP", "UDP" ]
                        }
                        QGCTextField {
                            id:                 nameField
                            Layout.fillWidth:   true
                            Layout.columnSpan:  2
                            placeholderText:    qsTr("예: AR-01 LTE")
                        }
                    }

                    QGCCheckBox {
                        id:         autoConnectCheck
                        visible:    control._mode !== 0
                        text:       qsTr("다음 실행 때 이 설정으로 자동 연결")
                        checked:    false
                    }

                    RowLayout {
                        Layout.fillWidth:   true
                        spacing:            ScreenTools.defaultFontPixelWidth

                        QGCButton {
                            Layout.fillWidth:   true
                            text:               control._connecting ? qsTr("연결 중…") : qsTr("연결")
                            enabled:            !control._connecting
                            heightFactor:       0.9
                            pointSize:          ScreenTools.mediumFontPointSize
                            fontWeight:         Font.Bold
                            backgroundColor:    control._accent
                            textColor:          "#0E0F11"
                            onClicked:          control._connect()
                        }
                        QGCButton {
                            text:           control._activeVehicle ? qsTr("닫기") : qsTr("연결 없이 시작")
                            heightFactor:   0.9
                            onClicked: {
                                control.dismissed = true
                                globals.aeroStartScreenOpen = false
                            }
                        }
                    }

                    // Saved connections
                    QGCLabel {
                        text:       qsTr("저장된 연결")
                        visible:    savedFlow.visibleChildren.length > 1
                        opacity:    0.7
                    }
                    Flow {
                        id:                 savedFlow
                        Layout.fillWidth:   true
                        spacing:            ScreenTools.defaultFontPixelWidth

                        Repeater {
                            model: control._linkConfigs

                            // Saved connection + its "auto-connect at start" switch
                            Rectangle {
                                visible:        !object.dynamic
                                width:          savedRow.implicitWidth + ScreenTools.defaultFontPixelWidth
                                height:         savedRow.implicitHeight + ScreenTools.defaultFontPixelWidth * 0.6
                                radius:         ScreenTools.defaultFontPixelWidth * 0.6
                                color:          Qt.rgba(1, 1, 1, 0.04)
                                border.color:   Qt.rgba(1, 1, 1, 0.12)

                                Row {
                                    id:                 savedRow
                                    anchors.centerIn:   parent
                                    spacing:            ScreenTools.defaultFontPixelWidth * 0.6

                                    QGCButton {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text:       object.name + (object.link ? qsTr(" (연결됨)") : "")
                                        enabled:    !control._connecting && !object.link
                                        onClicked:  control._connectConfig(object)
                                    }
                                    QGCCheckBox {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text:       qsTr("자동 연결")
                                        checked:    object.autoConnect
                                        onClicked:  control._setAutoConnect(object, checked)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Footer
    RowLayout {
        anchors.left:           parent.left
        anchors.right:          parent.right
        anchors.bottom:         parent.bottom
        anchors.margins:        control._margin
        visible:                !ScreenTools.isMobile

        QGCLabel { text: QGroundControl.aeroCopyright; opacity: 0.6 }
        Item { Layout.fillWidth: true }
        QGCLabel { text: QGroundControl.qgcVersion; opacity: 0.6 }
    }
}

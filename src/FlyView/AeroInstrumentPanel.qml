import QtCore
import QtQuick
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

// Bottom-right primary flight display (design "A"): ground-speed tape, artificial horizon with
// pitch ladder and roll scale, altitude tape with climb-rate bar, heading strip and summary chips.
Rectangle {
    id:             control
    implicitWidth:  _collapsed ? collapsedPill.width : (_full ? _u * 30 : Math.max(compactHud.implicitWidth, _u * 5))
    implicitHeight: _collapsed ? collapsedPill.height : (_full ? mainColumn.implicitHeight + _headerH + _pad : compactHud.implicitHeight + _headerH)
    radius:         _u * 0.5
    color:          _collapsed || !_full ? "transparent" : Qt.rgba(0.055, 0.059, 0.067, 0.94 * _userOpacity)
    border.color:   Qt.rgba(0.165, 0.176, 0.192, _userOpacity)
    border.width:   _collapsed || !_full ? 0 : 1

    // AeroResearch: user size / transparency / minimize (saved between runs)
    scale:              _collapsed ? 1 : Math.min(_userScale, _fitScale)
    transformOrigin:    Item.BottomRight

    // Never cover more than about half the window (small laptops, tablets)
    readonly property real _fitScale: implicitHeight > 0 && implicitWidth > 0 && Window.height > 0
                                      ? Math.max(0.4, Math.min((Window.height * 0.5) / implicitHeight, (Window.width * 0.42) / implicitWidth))
                                      : 1

    property real _userScale:   prefs.panelScale
    property real _userOpacity: prefs.panelOpacity
    property bool _collapsed:   prefs.collapsed
    property bool _showPrefs:   false

    Settings {
        id:         prefs
        category:   "AeroInstrumentPanel"
        property real panelScale:   1.0
        property real panelOpacity: 1.0
        property bool collapsed:    false
        property string hudStyle:   "full"      // see _styleGroups
    }

    // Instrument styles, grouped like folders in the ⚙ menu. "full" is the original panel.
    readonly property var _styleGroups: [
        { name: qsTr("기존"),   styles: [ { key: "full",     label: qsTr("전체 계기판") } ] },
        { name: qsTr("간단형"), styles: [ { key: "card",     label: qsTr("숫자 카드") },
                                          { key: "round",    label: qsTr("둥근 계기") },
                                          { key: "strip",    label: qsTr("한 줄 띠") },
                                          { key: "landing",  label: qsTr("착륙 집중") } ] },
        { name: qsTr("세련형"), styles: [ { key: "hud",      label: qsTr("HUD 수평선") },
                                          { key: "capsule",  label: qsTr("글래스 캡슐") },
                                          { key: "droneapp", label: qsTr("드론 앱") },
                                          { key: "minimal",  label: qsTr("미니멀") } ] },
        { name: qsTr("실사형"), styles: [ { key: "arc",      label: qsTr("반원 아크") },
                                          { key: "bars",     label: qsTr("세로 바") },
                                          { key: "analog",   label: qsTr("아날로그 계기") },
                                          { key: "ball",     label: qsTr("3D 자세구") },
                                          { key: "glass",    label: qsTr("글래스 콕핏") } ] }
    ]
    function _groupOf(key) {
        for (var g = 0; g < _styleGroups.length; g++) {
            for (var i = 0; i < _styleGroups[g].styles.length; i++) {
                if (_styleGroups[g].styles[i].key === key) {
                    return g
                }
            }
        }
        return 0
    }
    readonly property string _style:    _groupOf(prefs.hudStyle) === 0 && prefs.hudStyle !== "full" ? "full" : prefs.hudStyle
    readonly property bool   _full:     _style === "full"
    readonly property real   _headerH:  _u * 1.7     // room for the buttons above a compact style
    property int             _pickGroup: _groupOf(prefs.hudStyle)

    // Low-ground warning blink, shared by the compact styles
    property bool _blinkOn: true
    Timer {
        interval:       350
        repeat:         true
        running:        control._groundState === "danger"
        onTriggered:    control._blinkOn = !control._blinkOn
        onRunningChanged: if (!running) control._blinkOn = true
    }

    function _clampScale(s)     { return Math.max(0.6, Math.min(1.6, s)) }
    function _stepScale(d)      { prefs.panelScale = Math.round(_clampScale(prefs.panelScale + d) * 10) / 10 }
    function _stepOpacity(d)    { prefs.panelOpacity = Math.round(Math.max(0.3, Math.min(1.0, prefs.panelOpacity + d)) * 10) / 10 }

    property var    _activeVehicle: QGroundControl.multiVehicleManager.activeVehicle

    readonly property real  _u:         ScreenTools.defaultFontPixelHeight
    readonly property real  _pad:       _u * 0.6
    readonly property color _accent:    QGroundControl.globalPalette.brandingBlue
    readonly property color _border:    "#2A2D31"
    readonly property color _tapeBg:    "#0B0C0D"
    readonly property color _muted:     "#9BA1A6"
    readonly property color _sky:       "#2F6FA8"
    readonly property color _ground:    "#7A5432"

    // Always SI (m, m/s, deg): the labels and the ground warning thresholds are metric, so the
    // operator's display-unit setting (ft, km/h) must not change the numbers shown here
    function _num(fact) {
        return fact && !isNaN(fact.rawValue) ? fact.rawValue : NaN
    }

    // No attitude (disconnected / no data): horizons go grey instead of showing level flight
    readonly property bool _attitudeOk: !isNaN(_roll) && !isNaN(_pitch)
    property real _roll:        _activeVehicle ? _num(_activeVehicle.roll) : NaN
    property real _pitch:       _activeVehicle ? _num(_activeVehicle.pitch) : NaN
    property real _heading:     _activeVehicle ? _num(_activeVehicle.heading) : NaN
    property real _speed:       _activeVehicle ? _num(_activeVehicle.groundSpeed) : NaN
    property real _alt:         _activeVehicle ? _num(_activeVehicle.altitudeRelative) : NaN
    property real _climb:       _activeVehicle ? _num(_activeVehicle.climbRate) : NaN

    // AeroResearch: downward lidar / rangefinder (DISTANCE_SENSOR, orientation PITCH_270)
    property var  _sensors:         _activeVehicle ? _activeVehicle.distanceSensors : null
    property real _lidarGround:          _sensors ? _num(_sensors.rotationPitch270) : NaN
    property real _groundMax:       _sensors ? _num(_sensors.maxDistance) : NaN
    property bool _groundInRange:   !isNaN(_lidarGround) && (isNaN(_groundMax) || _groundMax <= 0 || _lidarGround < _groundMax - 0.05)
    readonly property real _groundWarn:     5.0     // m: yellow
    readonly property real _groundDanger:   2.0     // m: red, blinking
    property string _groundState: isNaN(_lidarGround) ? "none" : (!_groundInRange ? "far"
                                  : (_lidarGround <= _groundDanger ? "danger" : (_lidarGround <= _groundWarn ? "warn" : "ok")))
    property color _groundColor: _groundState === "danger" ? "#FF4D4D" : (_groundState === "warn" ? "#F5C518"
                                 : (_groundState === "ok" ? "#3DDC84" : "#5A6066"))

    // Voice: "지면 2미터" / "지면 1미터" when descending through those heights while flying
    property real _lastGroundCall: Infinity
    on_LidarGroundChanged: {
        if (!_groundInRange || !_activeVehicle || !_activeVehicle.flying) {
            _lastGroundCall = Infinity
            return
        }
        if (_lidarGround > 3.0) {
            _lastGroundCall = Infinity
        } else if (_lidarGround <= 1.0 && _lastGroundCall > 1.0) {
            _lastGroundCall = 1.0
            QGroundControl.audioOutput.sayClip("ground_1m", "ground 1 meter")
        } else if (_lidarGround <= 2.0 && _lastGroundCall > 2.0) {
            _lastGroundCall = 2.0
            QGroundControl.audioOutput.sayClip("ground_2m", "ground 2 meters")
        }
    }
    property real _homeDist:    _activeVehicle ? _num(_activeVehicle.distanceToHome) : NaN
    property real _flightDist:  _activeVehicle ? _num(_activeVehicle.flightDistance) : NaN
    // flightTime has no Q_PROPERTY on Vehicle; look it up by name
    property var  _flightTimeFact: _activeVehicle ? _activeVehicle.getFact("flightTime") : null
    property string _flightTimeText: _flightTimeFact ? _flightTimeFact.valueString : "—"

    function _fmt(v, d)     { return isNaN(v) ? "—" : v.toFixed(d) }
    function _signed(v, d)  { return isNaN(v) ? "—" : (v > 0.05 ? "+" : (v < -0.05 ? "−" : "")) + Math.abs(v).toFixed(d) }
    function _hdgText(h)    { return isNaN(h) ? "—" : ("00" + (Math.round(h) % 360)).slice(-3) }

    // Tick list for a moving tape centred on value; pxPerUnit sets the scale
    function _tape(value, step, pxPerUnit, halfHeight, minValue) {
        var list = []
        if (isNaN(value)) {
            return list
        }
        var base = Math.round(value / step) * step
        for (var v = base - step * 4; v <= base + step * 4; v += step) {
            var y = halfHeight + (value - v) * pxPerUnit
            // keep clear of the title (top), the value box (centre) and the bottom edge
            if (y > _u * 1.5 && y < halfHeight * 2 - _u * 0.5 && Math.abs(y - halfHeight) > _u * 1.1 && v >= minValue) {
                list.push({ y: y, label: v.toFixed(0) })
            }
        }
        return list
    }

    component Tape: Rectangle {
        id:         tape
        property string title
        property real   value:      NaN
        property int    decimals:   1
        property real   step:       2
        property real   pxPerUnit:  10
        property bool   leftSide:   true
        property real   minValue:   -1e9
        color:          control._tapeBg
        border.color:   control._border
        radius:         control._u * 0.25
        clip:           true

        QGCLabel {
            anchors.horizontalCenter: parent.horizontalCenter
            y:              control._u * 0.2
            text:           tape.title
            color:          control._muted
            font.pointSize: ScreenTools.smallFontPointSize
            z:              2
        }

        Repeater {
            model: control._tape(tape.value, tape.step, tape.pxPerUnit, tape.height / 2, tape.minValue)

            Item {
                y:      modelData.y
                width:  tape.width
                Rectangle {
                    x:      tape.leftSide ? tape.width - width : 0
                    width:  control._u * 0.5
                    height: 2
                    color:  "#5A6066"
                }
                QGCLabel {
                    x:              tape.leftSide ? tape.width - width - control._u * 0.7 : control._u * 0.7
                    y:              -height / 2
                    text:           modelData.label
                    color:          control._muted
                    font.family:    ScreenTools.fixedFontFamily
                    font.pointSize: ScreenTools.smallFontPointSize
                }
            }
        }

        // Current value box (above the ground band added by the altitude tape)
        Rectangle {
            z:              4
            x:              tape.leftSide ? control._u * 0.2 : 0
            width:          tape.width - control._u * 0.2
            height:         control._u * 1.9
            anchors.verticalCenter: parent.verticalCenter
            color:          "#0E0F11"
            border.color:   control._accent
            border.width:   2
            radius:         control._u * 0.2
            QGCLabel {
                anchors.centerIn:   parent
                text:               control._fmt(tape.value, tape.decimals)
                font.family:        ScreenTools.fixedFontFamily
                font.pointSize:     ScreenTools.mediumFontPointSize
                font.bold:          true
            }
        }
    }

    ColumnLayout {
        id:         mainColumn
        x:          control._pad
        y:          control._headerH
        width:      control.width - control._pad * 2
        spacing:    control._pad
        opacity:    control._userOpacity
        visible:    !control._collapsed && control._full

        RowLayout {
            Layout.fillWidth:       true
            Layout.preferredHeight: control._u * 13
            spacing:                control._pad

            Tape {
                Layout.preferredWidth:  control._u * 3.6
                Layout.fillHeight:      true
                title:                  qsTr("속도 m/s")
                value:                  control._speed
                step:                   2
                pxPerUnit:              control._u * 1.2
                leftSide:               true
                minValue:               0
            }

            // Artificial horizon
            Rectangle {
                id:                     horizon
                Layout.fillWidth:       true
                Layout.fillHeight:      true
                radius:                 control._u * 0.25
                color:                  control._attitudeOk ? control._sky : "#2A2D31"
                border.color:           control._border
                clip:                   true

                readonly property real pxPerDeg: height / 50
                readonly property real rollDeg:  isNaN(control._roll) ? 0 : control._roll
                readonly property real pitchDeg: isNaN(control._pitch) ? 0 : control._pitch

                QGCLabel {
                    anchors.centerIn:   parent
                    visible:            !control._attitudeOk
                    z:                  5
                    text:               qsTr("자세 정보 없음")
                    color:              "#C9CDD1"
                    font.bold:          true
                }

                Item {
                    id:             horizonBody
                    visible:        control._attitudeOk
                    width:          horizon.width * 3
                    height:         horizon.height * 4
                    x:              (horizon.width - width) / 2
                    y:              (horizon.height - height) / 2 + horizon.pitchDeg * horizon.pxPerDeg
                    transformOrigin: Item.Center
                    rotation:       -horizon.rollDeg

                    Rectangle {
                        y:      parent.height / 2
                        width:  parent.width
                        height: parent.height / 2
                        color:  control._ground
                    }
                    Rectangle {
                        y:      parent.height / 2 - 1
                        width:  parent.width
                        height: 2
                        color:  "#ECEDEE"
                    }

                    // Pitch ladder: long lines every 10°, short every 5°
                    Repeater {
                        model: [-30, -25, -20, -15, -10, -5, 5, 10, 15, 20, 25, 30]
                        Item {
                            readonly property bool major: modelData % 10 === 0
                            x:      horizonBody.width / 2
                            y:      horizonBody.height / 2 - modelData * horizon.pxPerDeg
                            Rectangle {
                                x:      -width / 2
                                width:  parent.major ? control._u * 3.2 : control._u * 1.4
                                height: 2
                                color:  "#ECEDEE"
                            }
                            QGCLabel {
                                visible:        parent.major
                                x:              control._u * 1.9
                                y:              -height / 2
                                text:           Math.abs(modelData)
                                font.family:    ScreenTools.fixedFontFamily
                                font.pointSize: ScreenTools.smallFontPointSize
                            }
                        }
                    }
                }

                // Roll scale (fixed) and roll pointer (rotates with the vehicle)
                Item {
                    id:         rollScale
                    anchors.horizontalCenter: parent.horizontalCenter
                    y:          control._u * 0.6
                    width:      1
                    height:     1
                    readonly property real radius: horizon.height * 0.42

                    Repeater {
                        model: [-60, -45, -30, -20, -10, 0, 10, 20, 30, 45, 60]
                        Rectangle {
                            width:      2
                            height:     modelData % 30 === 0 ? control._u * 0.7 : control._u * 0.4
                            color:      "#ECEDEE"
                            x:          -1
                            y:          0
                            transform:  Rotation { origin.x: 1; origin.y: rollScale.radius; angle: modelData }
                        }
                    }
                    Canvas {
                        id:         rollPointer
                        width:      control._u * 0.8
                        height:     control._u * 0.6
                        x:          -width / 2
                        y:          control._u * 0.75
                        transform:  Rotation { origin.x: rollPointer.width / 2; origin.y: rollScale.radius - control._u * 0.75; angle: -horizon.rollDeg }
                        onPaint: {
                            var ctx = getContext("2d")
                            ctx.reset()
                            ctx.fillStyle = control._accent
                            ctx.beginPath()
                            ctx.moveTo(width / 2, 0)
                            ctx.lineTo(width, height)
                            ctx.lineTo(0, height)
                            ctx.closePath()
                            ctx.fill()
                        }
                    }
                }

                // Fixed aircraft symbol
                Item {
                    visible:        control._attitudeOk
                    anchors.centerIn: parent
                    width:  control._u * 7
                    height: control._u
                    Rectangle { x: 0;                          y: 0; width: parent.width * 0.3; height: control._u * 0.28; radius: height / 2; color: control._accent }
                    Rectangle { x: parent.width * 0.7;         y: 0; width: parent.width * 0.3; height: control._u * 0.28; radius: height / 2; color: control._accent }
                    Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: -height / 2 + control._u * 0.14; width: control._u * 0.5; height: width; radius: width / 2; color: control._accent }
                }

                QGCLabel {
                    anchors.left:       parent.left
                    anchors.bottom:     parent.bottom
                    anchors.margins:    control._u * 0.4
                    text:               qsTr("롤 %1° · 피치 %2°").arg(control._signed(control._roll, 0)).arg(control._signed(control._pitch, 0))
                    font.family:        ScreenTools.fixedFontFamily
                    font.pointSize:     ScreenTools.smallFontPointSize
                    style:              Text.Outline
                    styleColor:         "#000000"
                }
            }

            ColumnLayout {
                Layout.preferredWidth:  control._u * 4
                Layout.fillWidth:       false   // layouts fill by default; keep the tape narrow
                Layout.fillHeight:      true
                spacing:                control._pad * 0.6

            Tape {
                id:                     altTape
                Layout.fillWidth:       true
                Layout.fillHeight:      true
                title:                  qsTr("고도 m")
                value:                  control._alt
                step:                   10
                pxPerUnit:              control._u * 0.22
                leftSide:               false

                // Ground from the downward lidar: hatched band from the ground level down
                Item {
                    readonly property real groundY: altTape.height / 2 + control._lidarGround * altTape.pxPerUnit
                    visible:    control._groundInRange && groundY < altTape.height
                    x:          0
                    y:          Math.max(control._u * 1.4, groundY)
                    width:      altTape.width
                    height:     Math.max(0, altTape.height - y)
                    z:          1
                    clip:       true
                    Rectangle {
                        anchors.fill:   parent
                        color:          Qt.rgba(0.48, 0.33, 0.2, 0.55)
                    }
                    Repeater {
                        model: Math.ceil((parent.width + parent.height) / (control._u * 0.6))
                        Rectangle {
                            x:          index * control._u * 0.6 - parent.height
                            y:          0
                            width:      2
                            height:     parent.height * 1.5
                            rotation:   45
                            transformOrigin: Item.Top
                            color:      Qt.rgba(0.48, 0.33, 0.2, 0.9)
                        }
                    }
                    Rectangle {
                        width:  parent.width
                        height: 2
                        color:  control._groundColor
                    }
                }

                // Climb-rate bar on the right edge: up = climbing, down = descending
                Rectangle {
                    readonly property real len: isNaN(control._climb) ? 0 : Math.min(altTape.height * 0.4, Math.abs(control._climb) * control._u * 1.2)
                    x:      altTape.width - width - 2
                    width:  control._u * 0.3
                    radius: width / 2
                    height: len
                    y:      control._climb >= 0 ? altTape.height / 2 - len : altTape.height / 2
                    color:  Math.abs(control._climb) > 0.2 ? "#C9CDD1" : "#5A6066"
                    z:      3
                }
            }

            // Distance to the ground (downward lidar); hidden without lidar data
            Rectangle {
                id:                     groundBox
                Layout.fillWidth:       true
                Layout.preferredHeight: control._u * 2.6
                visible:                control._groundState !== "none"
                radius:                 control._u * 0.25
                color:                  control._groundState === "danger" ? Qt.rgba(1, 0.3, 0.3, 0.18) : "#0E0F11"
                border.color:           control._groundColor
                border.width:           2

                SequentialAnimation on opacity {
                    running:    control._groundState === "danger"
                    loops:      Animation.Infinite
                    onRunningChanged: if (!running) groundBox.opacity = 1
                    NumberAnimation { to: 0.35; duration: 350 }
                    NumberAnimation { to: 1.0;  duration: 350 }
                }

                Column {
                    anchors.centerIn: parent
                    QGCLabel {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text:           control._groundState === "danger" ? qsTr("위험") : qsTr("지면")
                        color:          control._muted
                        font.pointSize: ScreenTools.smallFontPointSize
                    }
                    QGCLabel {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text:           control._groundState === "far" ? qsTr("범위 밖") : control._fmt(control._lidarGround, 1) + " m"
                        color:          control._groundColor
                        font.family:    ScreenTools.fixedFontFamily
                        font.bold:      true
                    }
                }
            }
            }
        }

        // Heading strip
        Rectangle {
            id:                     hdgStrip
            Layout.fillWidth:       true
            Layout.preferredHeight: control._u * 1.8
            color:                  control._tapeBg
            border.color:           control._border
            radius:                 control._u * 0.25
            clip:                   true

            readonly property real pxPerDeg: width / 120

            Repeater {
                model: {
                    var list = []
                    if (isNaN(control._heading)) {
                        return list
                    }
                    var names = { 0: qsTr("북"), 90: qsTr("동"), 180: qsTr("남"), 270: qsTr("서") }
                    var base = Math.round(control._heading / 15) * 15
                    for (var d = base - 75; d <= base + 75; d += 15) {
                        var h = ((d % 360) + 360) % 360
                        var off = d - control._heading
                        if (Math.abs(off) < 10) {
                            continue
                        }
                        list.push({ x: hdgStrip.width / 2 + off * hdgStrip.pxPerDeg, label: names[h] !== undefined ? names[h] : String(h), cardinal: names[h] !== undefined })
                    }
                    return list
                }
                QGCLabel {
                    x:              modelData.x - width / 2
                    anchors.verticalCenter: parent.verticalCenter
                    text:           modelData.label
                    color:          modelData.cardinal ? "#ECEDEE" : control._muted
                    font.bold:      modelData.cardinal
                    font.family:    ScreenTools.fixedFontFamily
                    font.pointSize: ScreenTools.smallFontPointSize
                }
            }

            Rectangle {
                anchors.horizontalCenter:   parent.horizontalCenter
                height:                     parent.height
                width:                      hdgLabel.width + control._u
                color:                      "#0E0F11"
                border.color:               control._accent
                border.width:               2
                radius:                     control._u * 0.2
                QGCLabel {
                    id:                 hdgLabel
                    anchors.centerIn:   parent
                    text:               control._hdgText(control._heading) + "°"
                    font.family:        ScreenTools.fixedFontFamily
                    font.bold:          true
                }
            }
        }

        // Summary chips
        GridLayout {
            Layout.fillWidth:   true
            columns:            4
            columnSpacing:      control._pad
            rowSpacing:         control._pad

            Repeater {
                model: [
                    { k: qsTr("상승/하강"), v: control._signed(control._climb, 1) + " m/s" },
                    { k: qsTr("홈 거리"),   v: control._fmt(control._homeDist, 0) + " m" },
                    { k: qsTr("비행 거리"), v: control._fmt(control._flightDist, 0) + " m" },
                    { k: qsTr("비행 시간"), v: control._flightTimeText }
                ]
                Rectangle {
                    Layout.fillWidth:       true
                    Layout.preferredHeight: chipCol.implicitHeight + control._u * 0.5
                    color:                  "#15181B"
                    border.color:           control._border
                    radius:                 control._u * 0.25
                    Column {
                        id:     chipCol
                        x:      control._u * 0.4
                        anchors.verticalCenter: parent.verticalCenter
                        QGCLabel { text: modelData.k; color: control._muted; font.pointSize: ScreenTools.smallFontPointSize }
                        QGCLabel { text: modelData.v; font.family: ScreenTools.fixedFontFamily; font.bold: true }
                    }
                }
            }
        }
    }

    // Low-ground warning for the compact styles: the full panel has its own red box
    Rectangle {
        id:                 groundBanner
        anchors.right:      parent.right
        anchors.bottom:     parent.top
        anchors.bottomMargin: control._u * 0.3
        visible:            !control._collapsed && !control._full && !control._showPrefs
                            && (control._groundState === "warn" || control._groundState === "danger")
        width:              bannerText.implicitWidth + control._u * 1.4
        height:             control._u * 2.2
        radius:             control._u * 0.4
        color:              control._groundState === "danger" ? "#D93636" : "#F5C518"
        opacity:            control._groundState === "danger" && !control._blinkOn ? 0.45 : 1
        QGCLabel {
            id:                 bannerText
            anchors.centerIn:   parent
            text:               control._groundState === "danger"
                                ? qsTr("지면 %1 m · 위험").arg(control._fmt(control._lidarGround, 1))
                                : qsTr("지면 %1 m · 주의").arg(control._fmt(control._lidarGround, 1))
            color:              control._groundState === "danger" ? "#FFFFFF" : "#1A1400"
            font.bold:          true
            font.pointSize:     ScreenTools.mediumFontPointSize
        }
    }

    // Compact styles (all show the attitude)
    AeroCompactHud {
        id:             compactHud
        anchors.right:  parent.right
        anchors.bottom: parent.bottom
        visible:        !control._collapsed && !control._full
        hud:            control
        style:          control._full ? "card" : control._style
        opacity:        control._userOpacity
    }

    // Header strip holding the buttons, so they never float alone over the video
    Rectangle {
        anchors.left:   parent.left
        anchors.right:  parent.right
        anchors.top:    parent.top
        height:         control._headerH
        radius:         control._u * 0.5
        visible:        !control._collapsed && !control._full
        color:          Qt.rgba(0.055, 0.059, 0.067, 0.8 * control._userOpacity)
    }
    QGCLabel {
        anchors.left:           parent.left
        anchors.leftMargin:     control._u * 1.6
        anchors.verticalCenter: gearButton.verticalCenter
        visible:                !control._collapsed && control.width > control._u * 9
        text:                   qsTr("계기판")
        color:                  control._muted
        font.pointSize:         ScreenTools.smallFontPointSize
    }

    // Gear button (top-right corner, always fully visible)
    Rectangle {
        id:             gearButton
        anchors.right:  parent.right
        anchors.top:    parent.top
        anchors.margins: control._u * 0.15
        width:          control._u * 1.4
        height:         width
        radius:         width / 2
        z:              10
        visible:        !control._collapsed
        color:          control._showPrefs ? control._accent : "#1C1F23"
        border.color:   "#2A2D31"
        QGCLabel {
            anchors.centerIn:   parent
            text:               "⚙"
            color:              control._showPrefs ? "#0E0F11" : "#C9CDD1"
        }
        MouseArea {
            anchors.fill:   parent
            cursorShape:    Qt.PointingHandCursor
            onClicked:      control._showPrefs = !control._showPrefs
        }
    }

    // Minimize button (left of the gear)
    Rectangle {
        id:             minimizeButton
        anchors.right:  gearButton.left
        anchors.top:    parent.top
        anchors.margins: control._u * 0.15
        width:          control._u * 1.4
        height:         width
        radius:         width / 2
        z:              10
        visible:        !control._collapsed
        color:          minimizeMouse.containsMouse ? "#2A2D31" : "#1C1F23"
        border.color:   "#2A2D31"
        QGCLabel {
            anchors.centerIn:   parent
            text:               "−"
            font.bold:          true
            color:              "#C9CDD1"
        }
        MouseArea {
            id:             minimizeMouse
            anchors.fill:   parent
            hoverEnabled:   true
            cursorShape:    Qt.PointingHandCursor
            onClicked: {
                control._showPrefs = false
                prefs.collapsed = true
            }
        }
    }

    // Resize grip (top-left corner): drag up/left to enlarge, down/right to shrink.
    // The panel scales around its bottom-right corner, so the grip follows the mouse.
    Rectangle {
        id:             resizeGrip
        anchors.left:   parent.left
        anchors.top:    parent.top
        width:          control._u * 1.3
        height:         width
        radius:         control._u * 0.25
        z:              10
        visible:        !control._collapsed
        color:          resizeMouse.containsMouse || resizeMouse.pressed ? Qt.rgba(control._accent.r, control._accent.g, control._accent.b, 0.35) : "transparent"

        // diagonal grip lines
        Repeater {
            model: 3
            Rectangle {
                x:          control._u * 0.15 + index * control._u * 0.28
                y:          control._u * 0.15
                width:      2
                height:     control._u * 0.9 - index * control._u * 0.28
                color:      "#9BA1A6"
                rotation:   45
                transformOrigin: Item.Top
            }
        }

        MouseArea {
            id:             resizeMouse
            anchors.fill:   parent
            hoverEnabled:   true
            cursorShape:    Qt.SizeFDiagCursor
            preventStealing: true

            property point _startPos
            property real  _startScale: 1

            onPressed: (mouse) => {
                _startPos = mapToGlobal(mouse.x, mouse.y)
                _startScale = prefs.panelScale
            }
            onPositionChanged: (mouse) => {
                if (!pressed) {
                    return
                }
                var p = mapToGlobal(mouse.x, mouse.y)
                // average of left/up movement, relative to the unscaled panel size
                var grow = ((_startPos.x - p.x) / control.width + (_startPos.y - p.y) / control.height) / 2
                prefs.panelScale = Math.round(control._clampScale(_startScale + grow) * 20) / 20
            }
        }
    }

    // Collapsed state: small pill at the bottom-right, click to restore
    Rectangle {
        id:             collapsedPill
        anchors.right:  parent.right
        anchors.bottom: parent.bottom
        width:          pillRow.implicitWidth + control._u * 1.2
        height:         control._u * 1.8
        radius:         height / 2
        visible:        control._collapsed
        color:          pillMouse.containsMouse ? "#1C1F23" : "#0E0F11"
        border.color:   control._accent

        RowLayout {
            id:                 pillRow
            anchors.centerIn:   parent
            spacing:            control._u * 0.4
            QGCLabel {
                text:           qsTr("계기판")
                font.bold:      true
            }
            QGCLabel {
                text:           control._fmt(control._alt, 0) + " m · " + control._hdgText(control._heading) + "°"
                color:          control._muted
                font.family:    ScreenTools.fixedFontFamily
                font.pointSize: ScreenTools.smallFontPointSize
            }
            QGCLabel {
                text:           "▴"
                color:          control._accent
            }
        }

        MouseArea {
            id:             pillMouse
            anchors.fill:   parent
            hoverEnabled:   true
            cursorShape:    Qt.PointingHandCursor
            onClicked:      prefs.collapsed = false
        }
    }

    // Size / transparency controls
    Rectangle {
        anchors.right:      minimizeButton.left
        // Opens upwards so it never covers the instrument it is changing; keeps its normal size
        // when the panel itself is shrunk to fit the window
        anchors.bottom:     parent.top
        scale:              control.scale > 0 ? 1 / control.scale : 1
        transformOrigin:    Item.BottomRight
        anchors.margins:    control._u * 0.15
        width:              prefsCol.implicitWidth + control._u
        height:             prefsCol.implicitHeight + control._u * 0.6
        radius:             control._u * 0.3
        z:                  10
        visible:            control._showPrefs && !control._collapsed
        color:              "#0E0F11"
        border.color:       "#2A2D31"

        ColumnLayout {
            id:                 prefsCol
            anchors.centerIn:   parent
            spacing:            control._u * 0.35

        RowLayout {
            id:                 prefsRow
            spacing:            control._u * 0.3

            QGCLabel { text: qsTr("크기"); color: control._muted; font.pointSize: ScreenTools.smallFontPointSize }
            QGCButton { text: "−"; heightFactor: 0.2; onClicked: control._stepScale(-0.1) }
            QGCLabel {
                Layout.preferredWidth:  control._u * 2.4
                horizontalAlignment:    Text.AlignHCenter
                text:                   Math.round(control._userScale * 100) + "%"
                font.family:            ScreenTools.fixedFontFamily
            }
            QGCButton { text: "+"; heightFactor: 0.2; onClicked: control._stepScale(0.1) }

            Rectangle { Layout.preferredWidth: 1; Layout.preferredHeight: control._u; color: "#2A2D31" }

            QGCLabel { text: qsTr("불투명도"); color: control._muted; font.pointSize: ScreenTools.smallFontPointSize }
            QGCButton { text: "−"; heightFactor: 0.2; onClicked: control._stepOpacity(-0.1) }
            QGCLabel {
                Layout.preferredWidth:  control._u * 2.4
                horizontalAlignment:    Text.AlignHCenter
                text:                   Math.round(control._userOpacity * 100) + "%"
                font.family:            ScreenTools.fixedFontFamily
            }
            QGCButton { text: "+"; heightFactor: 0.2; onClicked: control._stepOpacity(0.1) }
        }

        // Style picker: folder (group) tabs, then the styles in that folder
        QGCLabel { text: qsTr("계기판 모양"); color: control._muted; font.pointSize: ScreenTools.smallFontPointSize }
        RowLayout {
            spacing: control._u * 0.3
            Repeater {
                model: control._styleGroups
                QGCButton {
                    text:           (control._groupOf(control._style) === index ? "● " : "") + modelData.name
                    heightFactor:   0.3
                    checkable:      true
                    checked:        control._pickGroup === index
                    onClicked:      control._pickGroup = index
                }
            }
        }
        Flow {
            Layout.preferredWidth:  Math.max(prefsRow.implicitWidth, control._u * 24)
            spacing:                control._u * 0.3
            Repeater {
                model: control._styleGroups[Math.max(0, Math.min(control._styleGroups.length - 1, control._pickGroup))].styles
                // Live mini preview of each style
                Rectangle {
                    width:          control._u * 7.4
                    height:         control._u * 5.6
                    radius:         control._u * 0.3
                    color:          control._style === modelData.key ? Qt.rgba(control._accent.r, control._accent.g, control._accent.b, 0.25) : "#16181B"
                    border.color:   control._style === modelData.key ? control._accent : "#2A2D31"
                    border.width:   control._style === modelData.key ? 2 : 1

                    Item {
                        id:                 previewBox
                        anchors.top:        parent.top
                        anchors.topMargin:  control._u * 0.3
                        anchors.horizontalCenter: parent.horizontalCenter
                        width:              parent.width - control._u * 0.6
                        height:             control._u * 3.8
                        clip:               true
                        Rectangle { anchors.fill: parent; color: "#3B5568"; radius: control._u * 0.2 }
                        Item {
                            readonly property real s: preview.implicitWidth > 0
                                                      ? Math.min(previewBox.width / preview.implicitWidth, previewBox.height / preview.implicitHeight)
                                                      : 1
                            anchors.centerIn: parent
                            width:  preview.implicitWidth * s
                            height: preview.implicitHeight * s
                            AeroCompactHud {
                                id:                 preview
                                visible:            modelData.key !== "full"
                                scale:              parent.s
                                transformOrigin:    Item.TopLeft
                                hud:                control
                                style:              modelData.key === "full" ? "card" : modelData.key
                            }
                        }
                        QGCLabel {
                            anchors.centerIn:   parent
                            visible:            modelData.key === "full"
                            text:               qsTr("기존")
                            font.bold:          true
                        }
                    }
                    QGCLabel {
                        anchors.bottom:             parent.bottom
                        anchors.bottomMargin:       control._u * 0.2
                        anchors.horizontalCenter:   parent.horizontalCenter
                        text:                       modelData.label
                        font.pointSize:             ScreenTools.smallFontPointSize
                    }
                    MouseArea {
                        anchors.fill:   parent
                        cursorShape:    Qt.PointingHandCursor
                        onClicked:      prefs.hudStyle = modelData.key
                    }
                }
            }
        }
        }
    }
}

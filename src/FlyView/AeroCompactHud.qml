import QtQuick
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

// AeroResearch: compact instrument styles for AeroInstrumentPanel (chosen in its ⚙ menu).
// Every style shows the attitude; values come from the panel (hud).
Item {
    id: root

    property var    hud                 // AeroInstrumentPanel
    property string style: "card"

    implicitWidth:  loader.item ? loader.item.implicitWidth : 0
    implicitHeight: loader.item ? loader.item.implicitHeight : 0

    readonly property real  _u:         hud ? hud._u : ScreenTools.defaultFontPixelHeight
    readonly property color _muted:     "#9BA1A6"
    readonly property color _glass:     Qt.rgba(0.07, 0.08, 0.09, 0.80)
    readonly property color _edge:      Qt.rgba(1, 1, 1, 0.12)
    readonly property color _hudGreen:  "#7CFFB2"

    readonly property real _roll:   !!hud && !isNaN(hud._roll) ? hud._roll : 0
    readonly property real _pitch:  !!hud && !isNaN(hud._pitch) ? hud._pitch : 0

    function _f(v, d)   { return hud ? hud._fmt(v, d) : "—" }
    function _alt()     { return _f(hud ? hud._alt : NaN, 1) }
    function _altU()    { return !!hud && !isNaN(hud._alt) ? hud._alt.toFixed(1) + " m" : "—" }
    function _spdU()    { return !!hud && !isNaN(hud._speed) ? hud._speed.toFixed(1) + " m/s" : "—" }
    readonly property bool _attOk:  !!hud && hud._attitudeOk
    function _spd()     { return _f(hud ? hud._speed : NaN, 1) }
    function _hdg()     { return hud ? hud._hdgText(hud._heading) : "—" }
    function _dir() {
        if (!hud || isNaN(hud._heading)) {
            return ""
        }
        var names = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
        return names[Math.round(((hud._heading % 360) + 360) % 360 / 45) % 8]
    }
    function _vs() {
        if (!hud || isNaN(hud._climb)) {
            return "—"
        }
        return (hud._climb >= 0 ? "▲" : "▼") + Math.abs(hud._climb).toFixed(1)
    }
    // Ground (downward lidar)
    function _gnd() {
        if (!hud || hud._groundState === "none") {
            return "—"
        }
        return hud._groundState === "far" ? qsTr("범위 밖") : hud._fmt(hud._lidarGround, 1) + " m"
    }
    readonly property color _gndColor:  hud ? hud._groundColor : _muted
    readonly property real  _gndOpacity: !!hud && hud._groundState === "danger" && !hud._blinkOn ? 0.35 : 1

    component V: QGCLabel {        // value text
        font.family:    ScreenTools.fixedFontFamily
        color:          "#EEF1F3"
    }
    component K: QGCLabel {        // key text
        color:          root._muted
        font.pointSize: ScreenTools.smallFontPointSize
    }
    component O: QGCLabel {        // outlined text for transparent styles, on a dark backing
        font.family:    ScreenTools.fixedFontFamily
        style:          Text.Outline
        styleColor:     "#000000"
        color:          root._hudGreen
        Rectangle {
            z:              -1
            anchors.centerIn: parent
            width:          parent.paintedWidth + root._u * 0.6
            height:         parent.paintedHeight + root._u * 0.2
            radius:         root._u * 0.25
            color:          Qt.rgba(0, 0, 0, 0.55)
        }
    }
    component Glass: Rectangle {
        color:          root._glass
        border.color:   root._edge
        radius:         root._u * 0.6
    }

    Loader {
        id: loader
        sourceComponent: {
            switch (root.style) {
            case "round":       return roundStyle
            case "strip":       return stripStyle
            case "landing":     return landingStyle
            case "hud":         return hudStyle
            case "capsule":     return capsuleStyle
            case "droneapp":    return droneAppStyle
            case "minimal":     return minimalStyle
            case "arc":         return arcStyle
            case "bars":        return barsStyle
            case "analog":      return analogStyle
            case "ball":        return ballStyle
            case "glass":       return glassStyle
            default:            return cardStyle
            }
        }
    }

    // Side column of values used by the analog / sphere styles
    component SideValues: Glass {
        implicitWidth:  sideCol.implicitWidth + root._u * 1.2
        implicitHeight: sideCol.implicitHeight + root._u * 0.9
        ColumnLayout {
            id:                 sideCol
            anchors.centerIn:   parent
            spacing:            root._u * 0.15
            K { text: qsTr("고도 m") }
            V { text: root._alt(); font.pointSize: ScreenTools.mediumFontPointSize; font.bold: true }
            V { text: root._vs(); color: "#EEF1F3"; font.pointSize: ScreenTools.smallFontPointSize }
            K { text: qsTr("속도 m/s") }
            V { text: root._spd() }
            K { text: qsTr("방위") }
            V { text: root._hdg() + "°" }
            K { text: qsTr("지면") }
            V { text: root._gnd(); color: root._gndColor; opacity: root._gndOpacity }
        }
    }

    // A · mini attitude + value card
    Component {
        id: cardStyle
        Glass {
            implicitWidth:  cardRow.implicitWidth + root._u
            implicitHeight: cardRow.implicitHeight + root._u
            RowLayout {
                id:                 cardRow
                anchors.centerIn:   parent
                spacing:            root._u * 0.6
                AeroHorizon {
                    Layout.preferredWidth:  root._u * 6
                    Layout.preferredHeight: root._u * 6
                    roll: root._roll; pitch: root._pitch; valid: root._attOk
                    shape: "circle"; rollScale: true; degSpan: 60
                }
                GridLayout {
                    columns:        2
                    rowSpacing:     root._u * 0.1
                    columnSpacing:  root._u * 0.4
                    K { text: qsTr("고도") }
                    RowLayout {
                        spacing: root._u * 0.3
                        V { text: root._altU(); font.bold: true; font.pointSize: ScreenTools.mediumFontPointSize }
                        V { text: root._vs(); font.pointSize: ScreenTools.smallFontPointSize; color: "#EEF1F3" }
                    }
                    K { text: qsTr("속도") }
                    V { text: root._spdU() }
                    K { text: qsTr("방위") }
                    V { text: root._dir() + " " + root._hdg() + "°" }
                    K { text: qsTr("지면") }
                    V { text: root._gnd(); color: root._gndColor; opacity: root._gndOpacity }
                }
            }
        }
    }

    // C · round instrument, values around the circle
    Component {
        id: roundStyle
        Rectangle {
            implicitWidth:  root._u * 11
            implicitHeight: root._u * 11
            radius:         width / 2
            color:          root._glass
            border.color:   root._edge
            AeroHorizon {
                anchors.centerIn: parent
                width: root._u * 6.4; height: width
                roll: root._roll; pitch: root._pitch; valid: root._attOk; shape: "circle"; degSpan: 60
            }
            V { anchors.horizontalCenter: parent.horizontalCenter; y: root._u * 0.45; text: root._hdg() + "°" }
            Column {
                anchors.verticalCenter: parent.verticalCenter; x: root._u * 0.35
                V { text: root._spd(); anchors.horizontalCenter: parent.horizontalCenter }
                K { text: "m/s"; anchors.horizontalCenter: parent.horizontalCenter }
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter; anchors.right: parent.right; anchors.rightMargin: root._u * 0.35
                V { text: root._alt(); anchors.horizontalCenter: parent.horizontalCenter }
                K { text: "m"; anchors.horizontalCenter: parent.horizontalCenter }
            }
            V {
                anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: root._u * 0.45
                text: qsTr("지면 ") + root._gnd(); color: root._gndColor; opacity: root._gndOpacity
                font.pointSize: ScreenTools.smallFontPointSize
            }
        }
    }

    // D · one-line strip with a small horizon bar
    Component {
        id: stripStyle
        Glass {
            implicitWidth:  stripRow.implicitWidth + root._u
            implicitHeight: stripRow.implicitHeight + root._u * 0.6
            RowLayout {
                id:                 stripRow
                anchors.centerIn:   parent
                spacing:            root._u * 0.7
                AeroHorizon {
                    Layout.preferredWidth:  root._u * 3.4
                    Layout.preferredHeight: root._u * 1.8
                    roll: root._roll; pitch: root._pitch; valid: root._attOk; shape: "rect"; ladder: false; degSpan: 40
                    cornerRadius: root._u * 0.25
                }
                RowLayout { spacing: root._u * 0.25; K { text: qsTr("고도") } V { text: root._altU() } }
                V { text: root._vs(); color: "#EEF1F3" }
                RowLayout { spacing: root._u * 0.25; K { text: qsTr("속도") } V { text: root._spdU() } }
                RowLayout { spacing: root._u * 0.25; K { text: qsTr("방위") } V { text: root._hdg() } }
                RowLayout { spacing: root._u * 0.25; K { text: qsTr("지면") } V { text: root._gnd(); color: root._gndColor; opacity: root._gndOpacity } }
            }
        }
    }

    // E · landing / low altitude: big ground distance + small attitude
    Component {
        id: landingStyle
        Glass {
            implicitWidth:  landRow.implicitWidth + root._u * 1.2
            implicitHeight: landRow.implicitHeight + root._u
            RowLayout {
                id:                 landRow
                anchors.centerIn:   parent
                spacing:            root._u * 0.8
                AeroHorizon {
                    Layout.preferredWidth:  root._u * 5
                    Layout.preferredHeight: root._u * 5
                    roll: root._roll; pitch: root._pitch; valid: root._attOk; shape: "circle"; degSpan: 60
                }
                ColumnLayout {
                    spacing: root._u * 0.1
                    readonly property bool noLidar: !root.hud || root.hud._groundState === "none"
                    K { Layout.alignment: Qt.AlignHCenter; text: parent.noLidar ? qsTr("상대고도 (라이다 없음)") : qsTr("지면까지 (라이다)") }
                    V {
                        Layout.alignment:   Qt.AlignHCenter
                        text:               parent.noLidar ? root._altU() : root._gnd()
                        color:              root._gndColor
                        opacity:            root._gndOpacity
                        font.pointSize:     ScreenTools.largeFontPointSize * 1.3
                        font.bold:          true
                    }
                    Rectangle {
                        visible:                !parent.noLidar
                        Layout.preferredWidth:  root._u * 7
                        Layout.preferredHeight: root._u * 0.3
                        radius:                 height / 2
                        color:                  "#2A2D31"
                        Rectangle {
                            height:     parent.height
                            radius:     height / 2
                            color:      root._gndColor
                            width:      !!root.hud && root.hud._groundInRange ? parent.width * Math.min(1, root.hud._lidarGround / 20) : 0
                        }
                    }
                    RowLayout {
                        visible:            !parent.noLidar
                        Layout.preferredWidth: root._u * 7
                        K { text: "0" }
                        Item { Layout.fillWidth: true }
                        K { text: "20 m" }
                    }
                    V {
                        Layout.alignment:   Qt.AlignHCenter
                        text:               parent.noLidar ? root._vs() : root._vs() + qsTr(" · 고도 ") + root._altU()
                        font.pointSize:     ScreenTools.smallFontPointSize
                    }
                }
            }
        }
    }

    // B · transparent HUD horizon line over the video
    Component {
        id: hudStyle
        Item {
            implicitWidth:  root._u * 22
            implicitHeight: root._u * 12
            AeroHorizon {
                anchors.fill: parent
                roll: root._roll; pitch: root._pitch; valid: root._attOk; mode: "line"; shape: "rect"; degSpan: 50
                lineColor: root._hudGreen; cornerRadius: 0
            }
            O { anchors.horizontalCenter: parent.horizontalCenter; y: 0; text: root._dir() + " " + root._hdg() + "°" }
            Column {
                anchors.verticalCenter: parent.verticalCenter; x: 0
                O { text: root._spd(); font.pointSize: ScreenTools.largeFontPointSize; font.bold: true }
                O { text: "m/s"; font.pointSize: ScreenTools.smallFontPointSize }
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter; anchors.right: parent.right
                O { anchors.right: parent.right; text: root._alt(); font.pointSize: ScreenTools.largeFontPointSize; font.bold: true }
                O { anchors.right: parent.right; text: root._vs(); font.pointSize: ScreenTools.smallFontPointSize }
            }
            O {
                anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom
                text: qsTr("지면 ") + root._gnd(); color: !!root.hud && root.hud._groundState !== "none" ? root._gndColor : "#EEF1F3"
                opacity: root._gndOpacity
            }
        }
    }

    // F · glass capsule with the horizon as its background
    Component {
        id: capsuleStyle
        Item {
            implicitWidth:  root._u * 21
            implicitHeight: root._u * 4.6
            AeroHorizon {
                anchors.fill: parent
                roll: root._roll; pitch: root._pitch; valid: root._attOk; shape: "capsule"; ladder: false; degSpan: 30
                overlay: 0.45
            }
            V { anchors.horizontalCenter: parent.horizontalCenter; y: root._u * 0.15; text: root._hdg() + "°"; font.pointSize: ScreenTools.smallFontPointSize }
            Column {
                anchors.verticalCenter: parent.verticalCenter; x: root._u * 1.6
                K { text: qsTr("속도 m/s") }
                V { text: root._spd(); font.pointSize: ScreenTools.mediumFontPointSize; font.bold: true }
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter; anchors.right: parent.right; anchors.rightMargin: root._u * 1.6
                Row {
                    anchors.right: parent.right; spacing: root._u * 0.2
                    K { text: qsTr("고도 · 지면") }
                    V { text: root._gnd(); color: root._gndColor; opacity: root._gndOpacity; font.pointSize: ScreenTools.smallFontPointSize }
                }
                Row {
                    anchors.right: parent.right; spacing: root._u * 0.3
                    V { text: root._alt(); font.pointSize: ScreenTools.mediumFontPointSize; font.bold: true }
                    V { anchors.bottom: parent.bottom; text: root._vs(); font.pointSize: ScreenTools.smallFontPointSize; color: "#EEF1F3" }
                }
            }
        }
    }

    // G · drone app style: attitude ball with H.S / V.S / H
    Component {
        id: droneAppStyle
        Glass {
            implicitWidth:  appRow.implicitWidth + root._u * 1.4
            implicitHeight: appRow.implicitHeight + root._u * 0.8
            RowLayout {
                id:                 appRow
                anchors.centerIn:   parent
                spacing:            root._u * 0.9
                GridLayout {
                    columns: 2; rowSpacing: 0; columnSpacing: root._u * 0.3
                    K { text: qsTr("속도") } V { text: root._spd() }
                    K { text: qsTr("상승") } V { text: root._vs(); color: "#EEF1F3" }
                }
                Item {
                    Layout.preferredWidth:  root._u * 4.6
                    Layout.preferredHeight: root._u * 4.6
                    AeroHorizon {
                        anchors.centerIn: parent
                        width: root._u * 4; height: width
                        roll: root._roll; pitch: root._pitch; valid: root._attOk; shape: "circle"; ladder: false; degSpan: 60; symbol: "dot"
                    }
                    // heading arrow around the ball
                    Item {
                        anchors.fill:   parent
                        rotation:       !!root.hud && !isNaN(root.hud._heading) ? root.hud._heading : 0
                        QGCLabel { anchors.horizontalCenter: parent.horizontalCenter; y: -root._u * 0.35; text: "▲"; color: "#EEF1F3"; font.pointSize: ScreenTools.smallFontPointSize }
                    }
                }
                GridLayout {
                    columns: 2; rowSpacing: 0; columnSpacing: root._u * 0.3
                    K { text: qsTr("고도") } V { text: root._alt() }
                    K { text: qsTr("지면") } V { text: root._gnd(); color: root._gndColor; opacity: root._gndOpacity }
                }
            }
        }
    }

    // I · minimal typography with a thin horizon line
    Component {
        id: minimalStyle
        Glass {
            implicitWidth:  root._u * 17
            implicitHeight: root._u * 7.4
            clip:           true
            AeroHorizon {
                anchors.fill: parent
                roll: root._roll; pitch: root._pitch; valid: root._attOk; mode: "line"; shape: "rect"; degSpan: 40
                lineColor: Qt.rgba(1, 1, 1, 0.55); symbol: "dot"
            }
            Column {
                x: root._u * 0.8; y: root._u * 0.5
                K { text: qsTr("고도") }
                V { text: root._alt(); font.pointSize: ScreenTools.largeFontPointSize * 1.4; font.weight: Font.Light }
            }
            Column {
                anchors.right: parent.right; anchors.rightMargin: root._u * 0.8; y: root._u * 0.5
                K { anchors.right: parent.right; text: qsTr("속도") }
                V { anchors.right: parent.right; text: root._spd(); font.pointSize: ScreenTools.largeFontPointSize * 1.4; font.weight: Font.Light }
            }
            RowLayout {
                anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                anchors.margins: root._u * 0.5
                V { text: root._vs(); font.pointSize: ScreenTools.smallFontPointSize; color: "#EEF1F3" }
                Item { Layout.fillWidth: true }
                V { text: root._hdg() + "°"; color: root._muted; font.pointSize: ScreenTools.smallFontPointSize }
                Item { Layout.fillWidth: true }
                V { text: qsTr("지면 ") + root._gnd(); color: root._gndColor; opacity: root._gndOpacity; font.pointSize: ScreenTools.smallFontPointSize }
            }
        }
    }

    // H · half-circle arc with roll scale
    Component {
        id: arcStyle
        Glass {
            implicitWidth:  root._u * 16
            implicitHeight: root._u * 9.4
            AeroHorizon {
                anchors.horizontalCenter: parent.horizontalCenter
                y: root._u * 0.2
                width: root._u * 11; height: root._u * 7.6
                roll: root._roll; pitch: root._pitch; valid: root._attOk; shape: "semi"; rollScale: true; degSpan: 45
            }
            Column {
                x: root._u * 0.5; anchors.bottom: parent.bottom; anchors.bottomMargin: root._u * 0.4
                V { text: root._spd(); font.pointSize: ScreenTools.mediumFontPointSize; font.bold: true }
                K { text: "m/s" }
            }
            Column {
                anchors.right: parent.right; anchors.rightMargin: root._u * 0.5; anchors.bottom: parent.bottom; anchors.bottomMargin: root._u * 0.4
                V { anchors.right: parent.right; text: root._alt(); font.pointSize: ScreenTools.mediumFontPointSize; font.bold: true }
                K { anchors.right: parent.right; text: "m · " + root._vs() }
            }
            V {
                anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: root._u * 0.3
                text: root._hdg() + "° · " + qsTr("지면 ") + root._gnd()
                color: !!root.hud && root.hud._groundState !== "none" ? root._gndColor : "#EEF1F3"
                opacity: root._gndOpacity
                font.pointSize: ScreenTools.smallFontPointSize
            }
        }
    }

    // J · vertical speed / altitude bars around the horizon, lidar ground marker
    Component {
        id: barsStyle
        Glass {
            implicitWidth:  barsRow.implicitWidth + root._u
            implicitHeight: barsRow.implicitHeight + root._u
            readonly property real barH: root._u * 5.6
            RowLayout {
                id:                 barsRow
                anchors.centerIn:   parent
                spacing:            root._u * 0.5
                ColumnLayout {
                    spacing: root._u * 0.15
                    K { Layout.alignment: Qt.AlignHCenter; text: qsTr("속도") }
                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        width: root._u * 0.45; height: barH; radius: width / 2; color: Qt.rgba(1, 1, 1, 0.12)
                        Rectangle {
                            anchors.bottom: parent.bottom; width: parent.width; radius: width / 2; color: "#7CC4FF"
                            height: !!root.hud && !isNaN(root.hud._speed) ? parent.height * Math.min(1, root.hud._speed / 15) : 0
                        }
                    }
                    V { Layout.alignment: Qt.AlignHCenter; text: root._spd() }
                    K { Layout.alignment: Qt.AlignHCenter; text: qsTr("0~15 m/s") }
                }
                AeroHorizon {
                    Layout.preferredWidth:  root._u * 6.4
                    Layout.preferredHeight: root._u * 7.6
                    roll: root._roll; pitch: root._pitch; valid: root._attOk; shape: "rect"; degSpan: 50; cornerRadius: root._u * 0.6
                    V { anchors.horizontalCenter: parent.horizontalCenter; y: root._u * 0.3; text: root._hdg() + "°"; style: Text.Outline; styleColor: "#000000" }
                }
                ColumnLayout {
                    spacing: root._u * 0.15
                    K { Layout.alignment: Qt.AlignHCenter; text: qsTr("고도") }
                    Rectangle {
                        id: altBar
                        Layout.alignment: Qt.AlignHCenter
                        width: root._u * 0.45; height: barH; radius: width / 2; color: Qt.rgba(1, 1, 1, 0.12)
                        readonly property real scaleTop: Math.max(50, !!root.hud && !isNaN(root.hud._alt) ? Math.ceil(root.hud._alt / 50) * 50 : 50)
                        Rectangle {
                            anchors.bottom: parent.bottom; width: parent.width; radius: width / 2; color: "#EEF1F3"
                            height: !!root.hud && !isNaN(root.hud._alt) ? parent.height * Math.max(0, Math.min(1, root.hud._alt / altBar.scaleTop)) : 0
                        }
                        // ground under the vehicle, from the lidar
                        Rectangle {
                            visible: !!root.hud && root.hud._groundInRange && !isNaN(root.hud._alt)
                            x: -root._u * 0.3; width: parent.width + root._u * 0.6; height: 2; color: root._gndColor
                            y: visible ? parent.height * (1 - Math.max(0, Math.min(1, (root.hud._alt - root.hud._lidarGround) / altBar.scaleTop))) : 0
                        }
                    }
                    V { Layout.alignment: Qt.AlignHCenter; text: root._alt() }
                    K { Layout.alignment: Qt.AlignHCenter; text: qsTr("0~%1 m").arg(altBar.scaleTop) }
                }
            }
        }
    }

    // K · analog aircraft instrument (values beside it)
    Component {
        id: analogStyle
        RowLayout {
            spacing: root._u * 0.4
            SideValues { Layout.alignment: Qt.AlignBottom }
            AeroHorizon {
                Layout.preferredWidth:  root._u * 11
                Layout.preferredHeight: root._u * 11
                roll: root._roll; pitch: root._pitch; valid: root._attOk; shape: "circle"; mode: "real"
                bezel: true; rollScale: true; symbol: "orange"; degSpan: 60
            }
        }
    }

    // L · 3D attitude sphere with heading on the horizon
    Component {
        id: ballStyle
        RowLayout {
            spacing: root._u * 0.4
            SideValues { Layout.alignment: Qt.AlignBottom }
            Rectangle {
                Layout.preferredWidth:  root._u * 10.5
                Layout.preferredHeight: root._u * 10.5
                radius:         width / 2
                color:          "#0E1012"
                border.color:   "#3A3E43"
                border.width:   2
                AeroHorizon {
                    anchors.centerIn: parent
                    width: parent.width - root._u * 0.5; height: width
                    roll: root._roll; pitch: root._pitch; valid: root._attOk; shape: "circle"; mode: "ball"; rollScale: true; degSpan: 70
                    heading: root.hud ? root.hud._heading : NaN
                }
            }
        }
    }

    // M · glass cockpit: horizon with speed / altitude boxes and heading
    Component {
        id: glassStyle
        Glass {
            implicitWidth:  root._u * 18
            implicitHeight: root._u * 11
            radius:         root._u * 0.4
            AeroHorizon {
                x: root._u * 3.2; y: root._u * 0.4
                width: parent.width - root._u * 6.4; height: parent.height - root._u * 2.4
                roll: root._roll; pitch: root._pitch; valid: root._attOk; shape: "rect"; mode: "real"; rollScale: false; degSpan: 45
                cornerRadius: root._u * 0.3
            }
            // speed column
            Rectangle {
                x: root._u * 0.3; y: root._u * 0.4; width: root._u * 2.7; height: parent.height - root._u * 2.4
                color: "#0B0C0D"; border.color: "#3A3E43"; radius: root._u * 0.2
                K { anchors.horizontalCenter: parent.horizontalCenter; y: root._u * 0.2; text: qsTr("속도") }
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: root._u * 1.6
                    color: "#000000"; border.color: "#FFFFFF"
                    V { anchors.centerIn: parent; text: root._spd(); font.bold: true }
                }
            }
            // altitude column
            Rectangle {
                id: altCol
                anchors.right: parent.right; anchors.rightMargin: root._u * 0.3; y: root._u * 0.4
                width: root._u * 2.7; height: parent.height - root._u * 2.4
                color: "#0B0C0D"; border.color: "#3A3E43"; radius: root._u * 0.2; clip: true
                K { anchors.horizontalCenter: parent.horizontalCenter; y: root._u * 0.2; text: qsTr("고도") }
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: root._u * 1.6
                    color: "#000000"; border.color: "#FFFFFF"
                    V { anchors.centerIn: parent; text: root._alt(); font.bold: true }
                }
                V { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: root._u * 0.2; text: root._vs(); font.pointSize: ScreenTools.smallFontPointSize }
            }
            RowLayout {
                anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: root._u * 0.35
                spacing: root._u * 0.8
                Rectangle {
                    Layout.preferredWidth: hdgTxt.implicitWidth + root._u; Layout.preferredHeight: root._u * 1.4
                    color: "#000000"; border.color: "#3A3E43"; radius: root._u * 0.2
                    V { id: hdgTxt; anchors.centerIn: parent; text: root._hdg() + "°" }
                }
                V { text: qsTr("지면 ") + root._gnd(); color: root._gndColor; opacity: root._gndOpacity; font.pointSize: ScreenTools.smallFontPointSize }
            }
        }
    }
}

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

// AeroResearch: pick a saved video source (MainWindow `aeroVideo`) and edit the list.
ColumnLayout {
    id:         control
    spacing:    _u * 0.3

    readonly property real _u: ScreenTools.defaultFontPixelHeight
    property string _error: ""
    readonly property bool _activeIsRelay: {
        var i = aeroVideo.indexOfName(aeroVideo.activeName)
        return i >= 0 && !aeroVideo.isFullUrl(aeroVideo.entries[i].value)
    }

    // "rtsp://user:pass@host/..." -> "rtsp://***@host/..."
    function _masked(url) {
        return String(url).replace(/^([a-z][a-z0-9+.-]*:\/\/)[^@\/]*@/i, "$1***@")
    }

    Connections {
        target:         aeroVideo
        function onApplyFailed(reason) { control._error = reason }
    }

    RowLayout {
        Layout.fillWidth:   true
        spacing:            control._u * 0.3

        QGCComboBox {
            id:                 sourceCombo
            Layout.fillWidth:   true
            enabled:            aeroVideo.entries.length > 0
            model:              aeroVideo.entries.length > 0 ? aeroVideo.entries.map(function(e) { return e.name }) : [ qsTr("저장된 영상 없음") ]
            currentIndex:       aeroVideo.entries.length > 0 ? aeroVideo.indexOfName(aeroVideo.activeName) : 0
            displayText:        currentIndex < 0 ? qsTr("선택 안 됨") : currentText
            onActivated: (index) => {
                control._error = ""
                if (!aeroVideo.apply(aeroVideo.entries[index].name)) {
                    // Activation already moved currentIndex (and broke its binding): show the
                    // entry that is actually playing again
                    currentIndex = Qt.binding(function() {
                        return aeroVideo.entries.length > 0 ? aeroVideo.indexOfName(aeroVideo.activeName) : 0
                    })
                }
            }
        }
        QGCButton {
            text:       qsTr("편집")
            onClicked:  editor.openEditor()
        }
    }

    QGCLabel {
        Layout.fillWidth:   true
        visible:            text !== ""
        // The relay address of 에어로 서버 sources is not shown; 일반 RTSP shows its masked URL
        text:               control._error !== "" ? control._error
                            : (control._activeIsRelay ? "" : control._masked(QGroundControl.settingsManager.videoSettings.rtspUrl.rawValue))
        color:              control._error !== "" ? "#FF6B6B" : "#9BA1A6"
        font.pointSize:     ScreenTools.smallFontPointSize
        elide:              Text.ElideMiddle
    }

    Popup {
        id:             editor
        parent:         Overlay.overlay
        x:              Math.round((parent.width - width) / 2)
        y:              Math.round((parent.height - height) / 4)
        width:          Math.min(parent.width - control._u * 2, control._u * 40)
        padding:        control._u * 0.8
        modal:          true
        focus:          true
        closePolicy:    Popup.CloseOnEscape

        property var _links: [ qsTr("(자동 전환 안 함)") ]
        // Per row: 에어로 서버 = device key appended to the base URL, 일반 RTSP = complete rtsp:// URL
        readonly property var _kinds: [ qsTr("에어로 서버"), qsTr("일반 RTSP") ]

        function _kindOf(value) {
            return aeroVideo.isFullUrl(value) ? "rtsp" : "aero"
        }

        function openEditor() {
            baseField.text = aeroVideo.baseUrl
            _err = ""
            _baseEdit = false
            rows.clear()
            for (var i = 0; i < aeroVideo.entries.length; i++) {
                var e = aeroVideo.entries[i]
                rows.append({ name: e.name, value: e.value, link: e.link || "", vehicle: e.vehicle || "", kind: _kindOf(e.value), wasSelected: e.name === aeroVideo.activeName })
            }
            if (rows.count === 0) {
                rows.append({ name: "", value: "", link: "", vehicle: "", kind: "aero", wasSelected: false })
            }
            var names = [ qsTr("(자동 전환 안 함)") ]
            var configs = QGroundControl.linkManager.linkConfigurations
            for (var c = 0; c < configs.count; c++) {
                var cfg = configs.get(c)
                if (cfg && !cfg.dynamic && cfg.name !== "") {
                    names.push(cfg.name)
                }
            }
            _links = names
            open()
        }

        property string _err: ""
        // Base URL field only when the build has no default, the device uses another base, or asked
        property bool _baseEdit: false
        readonly property bool _showBase: _baseEdit || QGroundControl.aeroDefaultRtspBaseUrl === ""
                                          || aeroVideo.clean(aeroVideo.baseUrl) !== aeroVideo.clean(QGroundControl.aeroDefaultRtspBaseUrl)

        function save() {
            var list = []
            for (var i = 0; i < rows.count; i++) {
                var r = rows.get(i)
                if (r.kind === "rtsp" && r.value !== "" && !aeroVideo.isFullUrl(r.value)) {
                    _err = qsTr("%1: 일반 RTSP는 rtsp:// 로 시작하는 전체 주소를 넣어 주세요").arg(r.name !== "" ? r.name : qsTr("%1번 줄").arg(i + 1))
                    return
                }
                if (r.vehicle !== "" && aeroVideo._vehicleNumber(r.vehicle) === "") {
                    _err = qsTr("%1: 기체 번호는 1~255 숫자로 넣어 주세요").arg(r.name !== "" ? r.name : qsTr("%1번 줄").arg(i + 1))
                    return
                }
                list.push({ name: r.name, value: r.value, link: r.link, vehicle: r.vehicle, wasSelected: r.wasSelected })
            }
            aeroVideo.baseUrl = aeroVideo.clean(baseField.text)
            aeroVideo.setEntries(list)
            control._error = ""
            var playingKept = list.some(function(r) { return r.wasSelected && aeroVideo.clean(r.value) !== "" })
            if (playingKept && aeroVideo.selected !== "") {
                aeroVideo.apply(aeroVideo.selected)     // the playing entry may have been edited
            }
            close()
        }

        ListModel { id: rows }

        background: Rectangle {
            color:          "#0E0F11"
            border.color:   "#2A2D31"
            radius:         control._u * 0.5
        }

        contentItem: ColumnLayout {
            spacing: control._u * 0.4

            QGCLabel { text: qsTr("영상 주소 목록"); font.bold: true }

            QGCLabel {
                text:       qsTr("에어로 서버 기본 주소 (디바이스 키 앞부분)")
                visible:    editor._showBase
            }
            QGCLabel {
                text:               editor._showBase ? "" : qsTr("에어로 서버 주소는 앱에 들어 있습니다. 디바이스 키만 넣으면 됩니다.  <a href=\"#\">주소 변경</a>")
                visible:            !editor._showBase
                textFormat:         Text.StyledText
                linkColor:          "#5AB0FF"
                color:              "#9BA1A6"
                font.pointSize:     ScreenTools.smallFontPointSize
                onLinkActivated:    editor._baseEdit = true
            }
            RowLayout {
                visible:            editor._showBase
                Layout.fillWidth:   true
                spacing:            control._u * 0.3
                QGCTextField {
                    id:                 baseField
                    Layout.fillWidth:   true
                    echoMode:           activeFocus ? TextInput.Normal : TextInput.Password
                    placeholderText:    "rtsp://아이디:비번@서버:8554/경로?DeviceKey="
                }
                QGCButton {
                    text:       qsTr("기본값")
                    visible:    QGroundControl.aeroDefaultRtspBaseUrl !== ""
                    onClicked:  baseField.text = QGroundControl.aeroDefaultRtspBaseUrl
                }
            }
            QGCLabel {
                Layout.fillWidth:   true
                wrapMode:           Text.WordWrap
                color:              "#9BA1A6"
                font.pointSize:     ScreenTools.smallFontPointSize
                text:               qsTr("종류가 \"에어로 서버\"면 디바이스 키만 넣습니다(기본 주소 뒤에 붙음). \"일반 RTSP\"면 rtsp:// 로 시작하는 전체 주소를 넣습니다. "
                                         + "기체 번호(예: 3)나 연결을 정하면 그 기체를 선택할 때 이 영상으로 자동 전환되고, 전체 영상 화면에도 나옵니다.")
            }

            RowLayout {
                Layout.fillWidth:   true
                spacing:            control._u * 0.3
                QGCLabel { Layout.preferredWidth: control._u * 7; text: qsTr("이름");                 font.pointSize: ScreenTools.smallFontPointSize; color: "#9BA1A6" }
                QGCLabel { Layout.preferredWidth: control._u * 7; text: qsTr("종류");                 font.pointSize: ScreenTools.smallFontPointSize; color: "#9BA1A6" }
                QGCLabel { Layout.fillWidth: true;                text: qsTr("디바이스 키 / 전체 주소"); font.pointSize: ScreenTools.smallFontPointSize; color: "#9BA1A6" }
                QGCLabel { Layout.preferredWidth: control._u * 4; text: qsTr("기체 번호");             font.pointSize: ScreenTools.smallFontPointSize; color: "#9BA1A6" }
                QGCLabel { Layout.preferredWidth: control._u * 8; text: qsTr("연결 시 자동");          font.pointSize: ScreenTools.smallFontPointSize; color: "#9BA1A6" }
                Item     { Layout.preferredWidth: control._u * 2 }
            }

            Repeater {
                model: rows

                RowLayout {
                    required property int    index
                    required property string name
                    required property string value
                    required property string link
                    required property string vehicle
                    required property string kind

                    Layout.fillWidth:   true
                    spacing:            control._u * 0.3

                    QGCTextField {
                        Layout.preferredWidth:  control._u * 7
                        text:                   name
                        placeholderText:        qsTr("예: AR-01")
                        onTextChanged:          rows.setProperty(index, "name", text)
                    }
                    QGCComboBox {
                        Layout.preferredWidth:  control._u * 7
                        model:                  editor._kinds
                        currentIndex:           kind === "rtsp" ? 1 : 0
                        onActivated: (i) => { rows.setProperty(index, "kind", i === 1 ? "rtsp" : "aero") }
                    }
                    QGCTextField {
                        Layout.fillWidth:   true
                        text:               value
                        placeholderText:    kind === "rtsp" ? "rtsp://아이디:비번@주소:554/경로" : qsTr("디바이스 키")
                        echoMode:           activeFocus || !aeroVideo.isFullUrl(text) ? TextInput.Normal : TextInput.Password
                        onTextChanged:      rows.setProperty(index, "value", aeroVideo.clean(text))
                    }
                    QGCTextField {
                        Layout.preferredWidth:  control._u * 4
                        text:                   vehicle
                        placeholderText:        qsTr("예: 3")
                        inputMethodHints:       Qt.ImhDigitsOnly
                        onTextChanged:          rows.setProperty(index, "vehicle", aeroVideo.clean(text))
                    }
                    QGCComboBox {
                        Layout.preferredWidth:  control._u * 8
                        model:                  editor._links
                        currentIndex:           Math.max(0, editor._links.indexOf(link))
                        onActivated: (i) => { rows.setProperty(index, "link", i === 0 ? "" : editor._links[i]) }
                    }
                    QGCButton {
                        Layout.preferredWidth:  control._u * 2
                        text:                   "✕"
                        onClicked:              rows.remove(index)
                    }
                }
            }

            QGCButton {
                text:       qsTr("+ 영상 추가")
                onClicked:  rows.append({ name: "", value: "", link: "", vehicle: "", kind: "aero", wasSelected: false })
            }

            QGCLabel {
                Layout.fillWidth:   true
                visible:            editor._err !== ""
                text:               editor._err
                color:              "#FF6B6B"
                wrapMode:           Text.WordWrap
            }

            RowLayout {
                Layout.fillWidth:   true
                spacing:            control._u * 0.4
                Item { Layout.fillWidth: true }
                QGCButton {
                    text:       qsTr("취소")
                    onClicked:  editor.close()
                }
                QGCButton {
                    text:       qsTr("저장")
                    onClicked:  editor.save()
                }
            }
        }
    }
}

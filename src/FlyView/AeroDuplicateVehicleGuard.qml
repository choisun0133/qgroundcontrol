import QtQuick
import QtQuick.Controls

import QGroundControl

// AeroResearch: QGC tells vehicles apart by MAVLink system id. When a second link brings in a vehicle
// with an id that is already connected (e.g. two drones that both use sysid 1, or a relay slot without
// its own id), QGC merges it into the existing vehicle: telemetry of both drones mixes and commands go
// out on both links. Ask the operator right away whether the new link is a backup link of the same
// vehicle (RF + LTE) or another vehicle, and drop it in the second case.
Item {
    id:         control
    visible:    false

    property var _linkManager: QGroundControl.linkManager

    function _findConfig(name) {
        var configs = _linkManager.linkConfigurations
        for (var i = 0; i < configs.count; i++) {
            var cfg = configs.get(i)
            if (cfg && cfg.name === name) {
                return cfg
            }
        }
        return null
    }

    function _ask(vehicle, linkName) {
        QGroundControl.showMessageDialog(control,
            qsTr("같은 번호의 기체가 또 연결됨"),
            qsTr("기체 %1이(가) 새 연결 '%2'로도 들어왔습니다.\n\n"
                 + "다른 기체라면 두 기체의 번호(sysid)가 같은 것입니다. 이대로 두면 두 기체의 정보가 섞이고 "
                 + "명령이 양쪽 기체로 갈 수 있습니다.\n\n"
                 + "예: 새 연결 끊기 (다른 기체 — 기체 sysid 또는 서버 슬롯 번호를 바꾸세요)\n"
                 + "아니요: 유지 (같은 기체의 예비 연결, 예: 무선 모뎀 + LTE)").arg(vehicle.id).arg(linkName),
            Dialog.Yes | Dialog.No,
            function() {
                var cfg = control._findConfig(linkName)
                if (cfg) {
                    control._linkManager.disconnectLinkConfiguration(cfg)
                }
            })
    }

    Instantiator {
        model: QGroundControl.multiVehicleManager.vehicles

        delegate: QtObject {
            required property var object
            property var known: []      // set once below: a binding would pick up the new link first

            Component.onCompleted: {
                known = object && object.vehicleLinkManager ? object.vehicleLinkManager.linkNames.slice() : []
            }

            property Connections watch: Connections {
                target: object ? object.vehicleLinkManager : null
                function onLinkNamesChanged() {
                    var names = object.vehicleLinkManager.linkNames
                    for (var i = 0; i < names.length; i++) {
                        var name = names[i]
                        if (known.indexOf(name) < 0) {
                            var k = known.slice()
                            k.push(name)
                            known = k
                            if (names.length > 1) {
                                control._ask(object, name)
                            }
                        }
                    }
                }
            }
        }
    }
}

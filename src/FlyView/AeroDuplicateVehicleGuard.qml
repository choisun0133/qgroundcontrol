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

    // expectedCount: links with this name when the question was asked (1 = a new name, 2+ = same name twice)
    function _ask(vehicle, linkName, expectedCount) {
        QGroundControl.showMessageDialog(control,
            qsTr("같은 번호의 기체가 또 연결됨"),
            qsTr("%1(번호 %3)이(가) 새 연결 '%2'로도 들어왔습니다.\n\n"
                 + "다른 기체라면 두 기체의 번호(sysid)가 같은 것입니다. 이대로 두면 두 기체의 정보가 섞이고 "
                 + "명령이 양쪽 기체로 갈 수 있습니다.\n\n"
                 + "예: 새 연결 끊기 (다른 기체 — 기체 sysid 또는 서버 슬롯 번호를 바꾸세요)\n"
                 + "아니요: 유지 (같은 기체의 예비 연결, 예: 무선 모뎀 + LTE)").arg(vehicle.aeroName).arg(linkName).arg(vehicle.id),
            Dialog.Yes | Dialog.No,
            function() {
                // By the vehicle's own link list: auto-connected serial links have no saved configuration
                if (!vehicle || !vehicle.vehicleLinkManager) {
                    return
                }
                // Only while the duplicate is still there: if the new link already went away, the
                // remaining link of that name is the original one and must stay
                var names = vehicle.vehicleLinkManager.linkNames
                var count = 0
                for (var i = 0; i < names.length; i++) {
                    if (names[i] === linkName) {
                        count++
                    }
                }
                if (names.length > 1 && (count > 1 || count === 1 && expectedCount === 1)) {
                    vehicle.vehicleLinkManager.disconnectLinkByName(linkName)
                }
            })
    }

    Instantiator {
        model: QGroundControl.multiVehicleManager.vehicles

        delegate: QtObject {
            id:     tracker
            required property var object
            property var known: []      // set once below: a binding would pick up the new link first

            Component.onCompleted: {
                known = object && object.vehicleLinkManager ? object.vehicleLinkManager.linkNames.slice() : []
            }

            // linkNamesChanged comes before a removed link leaves the list, so compare after the
            // event: names that appeared are asked about, names that went away are forgotten (a link
            // that reconnects later is checked again)
            function sync() {
                if (!object || !object.vehicleLinkManager) {
                    return
                }
                var names = object.vehicleLinkManager.linkNames.slice()
                // Count per name: two different links may carry the same name
                var left = known.slice()
                for (var i = 0; i < names.length; i++) {
                    var k = left.indexOf(names[i])
                    if (k >= 0) {
                        left.splice(k, 1)
                    } else if (names.length > 1) {
                        control._ask(object, names[i], names.filter(n => n === names[i]).length)
                    }
                }
                known = names
            }

            property Connections watch: Connections {
                target: object ? object.vehicleLinkManager : null
                function onLinkNamesChanged() { Qt.callLater(function() { tracker.sync() }) }
            }
        }
    }
}

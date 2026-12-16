import QtQuick
import QtTest
import "../NoticeLogic.js" as Notices

TestCase {
    name: "NoticeLogic"
    function test_notification_art_prefers_registered_desktop_entry() {
        const entries = [{id: "firefox", name: "Firefox", icon: "firefox"},
                         {id: "org.telegram.desktop", name: "Telegram", icon: "telegram"}]
        compare(Notices.appArtwork(entries, "org.telegram.desktop.desktop", "Firefox"), "telegram")
        compare(Notices.appArtwork(entries, "", "FIREFOX"), "firefox")
        compare(Notices.appArtwork(entries, "/tmp/odd.svg", "unknown"), "")
    }
    function test_banner_queue() {
        let records = [{id:1, until:20},{id:2, until:40},{id:3, until:50}]
        compare(Notices.upsert(records, {id:4,until:60}, 25).map(x => x.id), [4,2,3])
        compare(Notices.upsert(records, {id:2,until:70}, 25).map(x => x.id), [2,3])
        compare(Notices.prune(records, 42).map(x => x.id), [3])
    }
    function test_battery_alerts_only_on_battery_and_crossing() {
        compare(Notices.batteryWarning(31, 19, true), 20)
        compare(Notices.batteryWarning(19, 18, true), 0)
        compare(Notices.batteryWarning(19, 4, true), 5)
        compare(Notices.batteryWarning(19, 4, false), 0)
        compare(Notices.batteryWarning(-1, -1, true), 0)
    }
}

import QtQuick
import QtTest
import ".."

TestCase {
    name: "UsageCard"
    UsageCard { id: card; width: 276 }
    function test_reset_formats() {
        const iso = "2026-12-20T19:25:40Z"
        const seconds = Date.parse(iso) / 1000
        compare(card.resetText(iso), card.resetText(seconds))
        compare(card.resetText(iso), "Resets " + Qt.formatDateTime(new Date(iso), "ddd d MMM, HH:mm t"))
        compare(card.resetText(null), "Reset time unavailable")
        compare(card.resetText("not a timestamp"), "Reset time unavailable")
        compare(card.resetText(0), "Reset time unavailable")
    }
    function test_five_hour_time_only() {
        const iso = "2026-12-20T19:25:40Z"
        const seconds = Date.parse(iso) / 1000
        compare(card.resetText(seconds, true), "Resets " + Qt.formatTime(new Date(iso), "HH:mm"))
    }
    function test_three_windows_in_both_views() {
        card.quotaRows = [{label: "Weekly", left: 86, reset: 1797971710},
                          {label: "5-hour", left: 9, reset: 1797384910}]
        card.antigravity = {state: "ready", left: 54, reset: "2026-12-20T19:25:40Z"}
        for (const showGauges of [false, true]) {
            card.showGauges = showGauges
            compare(card.displayedResets(), [card.resetText(1797384910, true), card.resetText(1797971710), card.resetText(card.antigravity.reset)])
        }
        card.quotaRows = []
        card.antigravity = {state: "unavailable"}
        compare(card.displayedResets(), Array(3).fill("Reset time unavailable"))
    }
}

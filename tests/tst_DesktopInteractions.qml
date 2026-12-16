import QtQuick
import QtTest
import "../DesktopInteractions.js" as Desktop

TestCase {
    name: "DesktopInteractions"
    function test_choose_running_window() {
        const minimized = {minimized: true}
        const open = {}
        const active = {activated: true}
        compare(Desktop.preferredWindow([minimized, open, active]), active)
        compare(Desktop.preferredWindow([minimized, open]), open)
        compare(Desktop.preferredWindow([minimized]), minimized)
        compare(Desktop.preferredWindow([]), null)
    }
    function test_activate_restores_before_focusing() {
        let restored = false
        const window = {minimized: true, activate: function() { restored = !this.minimized }}
        Desktop.activateWindow(window)
        verify(restored)
    }
    function test_parked_window_restore_selector() {
        compare(Desktop.restoreSelector("addb0", "special:archtheme1-minimized-4"), {address:"0xaddb0", workspace:4})
        compare(Desktop.restoreSelector("0xaddb0", "special:archtheme1-minimized-4"), {address:"0xaddb0", workspace:4})
        compare(Desktop.restoreSelector("0xaddb0", "special:other"), null)
        compare(Desktop.restoreSelector("0xaddb0", "special:archtheme1-minimized-0"), null)
        compare(Desktop.restoreSelector("bad;exit", "special:archtheme1-minimized-4"), null)
    }
    function test_network_never_shows_two_icons() {
        compare(Desktop.networkGlyph(true, true, true), "ethernet")
        compare(Desktop.networkGlyph(false, true, true), "wifi")
        compare(Desktop.networkGlyph(false, true, false), "wifi-off")
        compare(Desktop.networkGlyph(false, false, false), "wifi-off")
    }
    function test_notification_center_dismisses_pointer_click_after_departure() {
        verify(Desktop.shouldCloseMenu(true, true, true, false, false))
        verify(!Desktop.shouldCloseMenu(true, true, true, true, false))
        verify(!Desktop.shouldCloseMenu(true, true, true, false, true))
        verify(!Desktop.shouldCloseMenu(true, true, false, false, false))
        verify(Desktop.shouldCloseMenu(true, false, false, false, false))
        verify(!Desktop.shouldCloseMenu(false, false, true, false, false))
    }
    function test_explicit_click_pins_hover_menu() {
        verify(Desktop.shouldOpenMenu(true, false))
        verify(Desktop.shouldOpenMenu(false, true))
        verify(!Desktop.shouldOpenMenu(true, true))
    }
}

import QtQuick
import QtTest
import ".."

Item {
    width: 120; height: 120
    AppGlassIcon { id: spotify; width: 54; height: 54; desktopId: "Spotify.desktop" }
    AppGlassIcon { id: telegram; width: 37; height: 37; desktopId: "org.telegram.desktop" }
    AppGlassIcon { id: noArtwork; desktopId: "local.unknown.desktop" }
    AppGlassIcon {
        id: terminal
        appKey: "terminal"
        width: 37; height: 37
    }
    TestCase {
        name: "AppGlassIcon"
        when: windowShown
        function test_shared_tile_uses_registered_artwork_color() {
            verify(spotify.tint.g > spotify.tint.r * 2 && spotify.tint.g > spotify.tint.b)
            verify(telegram.tint.b > telegram.tint.r * 2 && telegram.tint.b > telegram.tint.g)
            verify(noArtwork.tint.r < 0.4 && noArtwork.tint.b < 0.4)
        }
        function test_terminal_is_near_black() {
            verify(terminal.tint.r < 0.15 && terminal.tint.g < 0.15 && terminal.tint.b < 0.15)
        }
    }
}

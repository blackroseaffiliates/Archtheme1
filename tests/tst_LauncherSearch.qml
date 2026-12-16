import QtQuick
import QtTest
import "../LauncherSearch.js" as Search

TestCase {
    name: "LauncherSearch"
    property var apps: [
        {id:"firefox-developer-edition",name:"Firefox Developer Edition",genericName:"Web Browser",command:["firefox-developer-edition"]},
        {id:"firefox",name:"Firefox",genericName:"Web Browser",command:["firefox"]},
        {id:"org.gnome.Nautilus",name:"Files",keywords:["folder","manager","nautilus"],command:["nautilus"]},
        {id:"kitty",name:"Kitty",genericName:"Terminal",command:["kitty"]},
        {id:"internal",name:"Internal",command:[]}
    ]
    function ids(result) { return Array.from(result).map(app => app.id) }
    function test_pins_first_only_without_query() {
        compare(ids(Search.find(apps, "", ["org.gnome.Nautilus.desktop","KITTY"])), ["org.gnome.Nautilus","kitty","firefox","firefox-developer-edition"])
        compare(ids(Search.find(apps, " firefox ", ["firefox-developer-edition"])), ["firefox","firefox-developer-edition"])
    }
    function test_grid_navigation() {
        compare(Search.nextIndex(0, 0, 1, 6, 9), 6)
        compare(Search.nextIndex(5, 0, 1, 6, 9), 8)
        compare(Search.nextIndex(5, 1, 0, 6, 9), 5)
        compare(Search.nextIndex(6, -1, 0, 6, 9), 6)
        compare(Search.nextIndex(8, 0, -1, 6, 9), 2)
        compare(Search.nextIndex(-1, 1, 0, 6, 0), -1)
    }
    function test_app_metadata_and_empty() {
        compare(ids(Search.find(apps," FILE manager ",[])), ["org.gnome.Nautilus"])
        compare(ids(Search.find(apps,"not an app",[])), [])
    }
}

import QtQuick

// The menu of a sidebar section's header: fold it away or back, or move it
// up or down among the sections (dragging its header does the same).
FolioMenu {
    id: menu

    // The section ("home", "pinned", "views", "devices", "plugin:<id>"), and
    // whether it's folded, first or last.
    property string key
    property bool folded: false
    property bool first: false
    property bool last: false

    signal toggleRequested(string key)
    signal moveRequested(string key, int by)

    function show(section, isFolded, isFirst, isLast, at) {
        key = section
        folded = isFolded
        first = isFirst
        last = isLast
        openAt(null, at)
    }

    FolioMenuItem {
        text: menu.folded ? qsTr("Expand") : qsTr("Collapse")
        onTriggered: menu.toggleRequested(menu.key)
    }
    MenuLine { }
    FolioMenuItem {
        text: qsTr("Move Up")
        enabled: !menu.first
        onTriggered: menu.moveRequested(menu.key, -1)
    }
    FolioMenuItem {
        text: qsTr("Move Down")
        enabled: !menu.last
        onTriggered: menu.moveRequested(menu.key, 1)
    }
}

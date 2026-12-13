import QtQuick
import QtQuick.Layouts
import "Format.js" as Format

// Properties, from an item's right-click menu (and the file manager D-Bus
// interface's ShowItemProperties): what the item is, how big, where, when it
// changed, who owns it and who may read, change or run it. A folder says how
// much is in it once it's been counted. The owner can change the permissions
// and whether a file runs as a program; the dialog follows the file, so a
// change made elsewhere shows at once. Escape or Close leaves it.
FolioDialog {
    id: dialog

    property string path: ""
    property var info: ({})
    // A folder's contents, counted off the UI thread: null until they are.
    property var counted: null
    readonly property bool folder: info.isDir === true

    title: qsTr("Properties")
    visible: path.length > 0
    cardWidth: 540
    onScrimClicked: close()

    function open(target) {
        path = target
        counted = null
        load()
        if (folder)
            fileOps.measure(target)
        closeButton.forceActiveFocus()
    }
    function close() {
        fileOps.stopMeasuring()
        path = ""
        info = ({})
        counted = null
    }
    function load() { info = fileOps.properties(path) }
    // The nine permission bits, with the bit each box stands for.
    function bit(who, what) { return 256 >> (3 * who + what) }
    function allowed(who, what) { return (info.mode & bit(who, what)) !== 0 }
    function symbolic() {
        let text = ""
        for (let who = 0; who < 3; ++who)
            text += (allowed(who, 0) ? "r" : "-") + (allowed(who, 1) ? "w" : "-") + (allowed(who, 2) ? "x" : "-")
        return text
    }
    function sizeText() {
        if (!folder)
            return info.size === undefined || info.size < 0 ? "" : qsTr("%1 (%2 bytes)").arg(Format.size(info.size)).arg(Format.integer(info.size))
        if (!counted)
            return qsTr("Counting…")
        return qsTr("%1 (%2 bytes)").arg(Format.size(counted.bytes)).arg(Format.integer(counted.bytes))
    }
    function containsText() {
        if (!counted)
            return qsTr("Counting…")
        if (counted.files + counted.folders === 0)
            return qsTr("Empty")
        return qsTr("%Ln files", "", counted.files) + ", " + qsTr("%Ln folders", "", counted.folders)
    }
    function stampOf(date) {
        return date && !isNaN(date.getTime()) ? Format.stamp(date, translator.dateLocale) : ""
    }

    Connections {
        target: fileOps
        function onMeasured(measuredPath, files, folders, bytes) {
            if (measuredPath === dialog.path)
                dialog.counted = { files: files, folders: folders, bytes: bytes }
        }
        function onModesChanged(paths) {
            if (paths.indexOf(dialog.path) >= 0)
                dialog.load()
        }
    }

    Keys.onEscapePressed: dialog.close()

    component Label: FolioText {
        color: theme.secondaryForeground
        size: 12
        Layout.alignment: Qt.AlignTop
    }
    component Value: FolioText {
        objectName: "propertyValue"
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignLeft
        color: theme.foreground
        size: 12
        wrapMode: Text.WrapAnywhere
    }

    FolioText {
        objectName: "propertyName"
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignLeft
        text: dialog.info.name || ""
        color: theme.brightForeground
        wrapMode: Text.WrapAnywhere
    }
    GridLayout {
        Layout.fillWidth: true
        columns: 2
        columnSpacing: 18
        rowSpacing: 8

        Label { text: qsTr("Type") }
        Value { text: dialog.info.type || "" }
        Label { text: dialog.folder ? qsTr("Contains") : qsTr("Size") }
        Value { objectName: "propertySize"; text: dialog.folder ? dialog.containsText() : dialog.sizeText() }
        Label { visible: dialog.folder; text: qsTr("Total size") }
        Value { visible: dialog.folder; text: dialog.sizeText() }
        Label { visible: !!dialog.info.isLink; text: qsTr("Link to") }
        Value { visible: !!dialog.info.isLink; text: dialog.info.linkTarget || "" }
        Label { text: qsTr("Location") }
        Value { text: dialog.info.folder || "" }
        Label { text: qsTr("Modified") }
        Value { text: dialog.stampOf(dialog.info.modified) }
        Label { text: qsTr("Accessed") }
        Value { text: dialog.stampOf(dialog.info.accessed) }
        Label { visible: dialog.stampOf(dialog.info.created).length > 0; text: qsTr("Created") }
        Value { visible: dialog.stampOf(dialog.info.created).length > 0; text: dialog.stampOf(dialog.info.created) }
        Label { text: qsTr("Owner") }
        Value { text: dialog.info.owner || "" }
        Label { text: qsTr("Group") }
        Value { text: dialog.info.group || "" }
        Label { visible: !dialog.info.isLink; text: qsTr("Permissions") }
        Value { objectName: "propertyPermissions"; visible: !dialog.info.isLink; text: dialog.symbolic() }
    }

    // Who may read, change and run it: the owner's to set.
    ColumnLayout {
        id: permissions
        objectName: "permissionBoxes"
        Layout.fillWidth: true
        visible: dialog.info.canChange === true
        spacing: 4
        RowLayout {
            spacing: 18
            Item { Layout.preferredWidth: 80 }
            Label { Layout.preferredWidth: 80; text: qsTr("Read") }
            Label { Layout.preferredWidth: 80; text: qsTr("Write") }
            Label { Layout.preferredWidth: 80; text: dialog.folder ? qsTr("Enter") : qsTr("Run") }
        }
        Repeater {
            model: [qsTr("Owner"), qsTr("Group"), qsTr("Others")]
            delegate: RowLayout {
                id: who
                required property string modelData
                required property int index
                spacing: 18
                Label { Layout.preferredWidth: 80; text: who.modelData }
                Repeater {
                    model: 3
                    delegate: FolioCheckBox {
                        id: box
                        required property int index
                        objectName: "permission-" + who.index + "-" + box.index
                        Layout.preferredWidth: 80
                        checked: dialog.allowed(who.index, box.index)
                        Accessible.name: who.modelData
                        // Follows the file, not the click: the box shows what's
                        // on disk once the change is made.
                        onToggled: {
                            checked = Qt.binding(() => dialog.allowed(who.index, box.index))
                            fileOps.setPermissions(dialog.path, dialog.info.mode ^ dialog.bit(who.index, box.index))
                        }
                    }
                }
            }
        }
    }
    FolioCheckBox {
        objectName: "allowRunning"
        Layout.fillWidth: true
        visible: dialog.info.canRun === true
        text: qsTr("Allow running as a program")
        checked: dialog.info.runs === true
        onToggled: {
            checked = Qt.binding(() => dialog.info.runs === true)
            fileOps.setExecutable([dialog.path], !dialog.info.runs)
        }
    }

    actions: [
        PlainButton {
            id: closeButton
            width: Math.min(implicitWidth, dialog.actionsWidth)
            text: qsTr("Close")
            primary: true
            onClicked: dialog.close()
        }
    ]
}

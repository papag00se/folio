import QtQuick
import QtQuick.Layouts

// Copy To and Move To's Other Folder…: a typed path ("~" is home) to copy or
// move the chosen items into. Enter goes ahead, Escape leaves them alone; a
// path that isn't a folder is said here and nothing happens.
FolioDialog {
    id: dialog

    property var paths: []
    property bool move: false
    property bool wrong: false

    title: move ? qsTr("Move To") : qsTr("Copy To")
    visible: paths.length > 0
    onScrimClicked: close()

    function open(items, moving, start) {
        move = moving
        wrong = false
        field.text = start
        paths = items
        field.forceActiveFocus()
        field.selectAll()
    }
    function close() { paths = [] }
    function submit() {
        const folder = fileOps.folderPath(field.text)
        wrong = folder.length === 0
        if (wrong)
            return
        const items = paths
        close()
        fileOps.transfer(items, folder, move)
    }

    Keys.onEscapePressed: dialog.close()

    PlainField {
        id: field
        Layout.fillWidth: true
        placeholderText: qsTr("Folder")
        onTextChanged: dialog.wrong = false
        onAccepted: dialog.submit()
    }
    FolioText {
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignLeft
        visible: dialog.wrong
        text: qsTr("That isn't a folder.")
        color: theme.red
        size: 12
    }
    actions: [
        PlainButton {
            width: Math.min(implicitWidth, dialog.actionsWidth)
            text: qsTr("Cancel")
            onClicked: dialog.close()
        },
        PlainButton {
            width: Math.min(implicitWidth, dialog.actionsWidth)
            text: dialog.move ? qsTr("Move") : qsTr("Copy")
            primary: true
            onClicked: dialog.submit()
        }
    ]
}

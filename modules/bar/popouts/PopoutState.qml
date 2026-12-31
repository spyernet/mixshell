import QtQuick

QtObject {
    property string currentName
    property bool hasCurrent
    property var appTarget: null
    property string appPopoutMode: "preview"
    property var activeWindowDock: null

    signal detachRequested(mode: string)
}

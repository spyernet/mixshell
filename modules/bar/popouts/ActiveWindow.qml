pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Wayland
import Quickshell.Widgets
import Caelestia.Config
import Caelestia.Scheme
import qs.components
import qs.services
import qs.utils

Item {
    id: root

    required property PopoutState popouts

    readonly property var dock: popouts.activeWindowDock
    readonly property var target: popouts.appTarget
    readonly property string targetClass: String(target?.appClass ?? "")
    readonly property string mode: popouts.appPopoutMode || "preview"
    readonly property var windows: (dock && targetClass) ? dock.windowsForClass(targetClass) : []
    readonly property bool isRunning: windows.length > 0
    readonly property bool isPinnedApp: (dock && targetClass) ? dock.isPinned(targetClass) : false
    readonly property string appName: (dock && targetClass) ? dock.resolveAppName(targetClass) : targetClass
    readonly property string iconSource: (dock && targetClass) ? dock.resolveIconPath(targetClass) : ""

    // Primary window for single-window actions in context menu (focused window if any, else first)
    readonly property var primaryWin: {
        for (let i = 0; i < windows.length; i++) {
            if (windows[i].focused)
                return windows[i];
        }
        return windows.length > 0 ? windows[0] : null;
    }

    function closePopout(): void {
        popouts.hasCurrent = false;
        popouts.appPopoutMode = "preview";
    }

    readonly property int previewWidth: MizenLayout.previewWidth
    readonly property int previewHeight: Math.round(previewWidth * 0.58)
    readonly property int menuWidth: 230

    implicitWidth: mode === "menu" ? menuWidth : root.previewWidth
    implicitHeight: mode === "menu" ? menuCol.implicitHeight : previewCol.implicitHeight

    // ===== HOVER PREVIEW MODE =====
    ColumnLayout {
        id: previewCol
        visible: root.mode !== "menu"
        spacing: Tokens.spacing.medium
        width: root.previewWidth

        RowLayout {
            id: headerRow
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            Image {
                Layout.preferredWidth: 18
                Layout.preferredHeight: 18
                sourceSize.width: 36
                sourceSize.height: 36
                source: root.iconSource
                smooth: true
                mipmap: true
                visible: root.iconSource.length > 0 && status === Image.Ready
            }

            MaterialIcon {
                visible: !root.iconSource.length
                text: Icons.getAppCategoryIcon(root.targetClass, "desktop_windows")
                color: Colours.palette.onSurface
                fontStyle: Tokens.font.icon.medium
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                StyledText {
                    Layout.fillWidth: true
                    text: root.appName || root.targetClass
                    font: Tokens.font.body.medium
                    elide: Text.ElideRight
                }

                StyledText {
                    Layout.fillWidth: true
                    text: root.isRunning
                        ? (root.windows.length === 1 ? "1 window" : root.windows.length + " windows")
                        : "Not running"
                    color: Colours.palette.onSurfaceVariant
                    font: Tokens.font.body.small
                    elide: Text.ElideRight
                }
            }

            // Pin / unpin button
            StyledRect {
                implicitWidth: 26
                implicitHeight: 26
                radius: Tokens.rounding.full
                color: root.isPinnedApp ? Colours.palette.primaryContainer : "transparent"

                StateLayer {
                    radius: parent.radius
                    color: root.isPinnedApp ? Colours.palette.onPrimaryContainer : Colours.palette.onSurface
                    onClicked: {
                        if (root.dock && root.targetClass)
                            root.dock.togglePin(root.targetClass);
                    }
                }

                MaterialIcon {
                    anchors.centerIn: parent
                    text: "push_pin"
                    color: root.isPinnedApp ? Colours.palette.onPrimaryContainer : Colours.palette.onSurfaceVariant
                    fontStyle: Tokens.font.icon.small
                }
            }
        }

        // Empty / not running launch card
        StyledRect {
            visible: !root.isRunning
            Layout.fillWidth: true
            implicitHeight: launchRow.implicitHeight + Tokens.padding.medium * 2
            radius: Tokens.rounding.medium
            color: Colours.tPalette.surfaceContainer

            StateLayer {
                radius: parent.radius
                onClicked: {
                    if (root.dock && root.targetClass)
                        root.dock.launchApp(root.targetClass);
                    root.closePopout();
                }
            }

            RowLayout {
                id: launchRow
                anchors.centerIn: parent
                width: Math.min(implicitWidth, parent.width - Tokens.padding.medium * 2)
                spacing: Tokens.spacing.small

                MaterialIcon {
                    text: "rocket_launch"
                    color: Colours.palette.primary
                    fontStyle: Tokens.font.icon.medium
                }

                StyledText {
                    Layout.fillWidth: true
                    text: "Launch"
                    font: Tokens.font.body.small
                    color: Colours.palette.onSurface
                    elide: Text.ElideRight
                }
            }
        }

        // Window preview cards
        Repeater {
            model: root.mode !== "menu" ? root.windows : []

            delegate: StyledRect {
                id: card
                required property var modelData

                Layout.fillWidth: true
                Layout.preferredWidth: root.previewWidth
                implicitHeight: cardCol.implicitHeight + Tokens.padding.small * 2
                radius: Tokens.rounding.medium
                color: modelData.focused
                    ? Colours.palette.primaryContainer
                    : Colours.tPalette.surfaceContainer
                border.width: modelData.focused ? 1 : 0
                border.color: Colours.palette.primary

                MouseArea {
                    id: cardHit
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (root.dock)
                            root.dock.toggleFocusOrMinimize(card.modelData.address);
                        root.closePopout();
                    }
                }

                ColumnLayout {
                    id: cardCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: Tokens.padding.small
                    spacing: Tokens.spacing.extraSmall

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Tokens.spacing.extraSmall

                        StyledText {
                            Layout.fillWidth: true
                            text: card.modelData.title || card.modelData.appClass
                            font: Tokens.font.body.small
                            color: card.modelData.focused ? Colours.palette.onPrimaryContainer : Colours.palette.onSurface
                            elide: Text.ElideRight
                        }

                        // Focus / Restore / Minimize icon button
                        StyledRect {
                            implicitWidth: 22
                            implicitHeight: 22
                            radius: Tokens.rounding.full
                            color: focusHit.containsMouse
                                ? Colours.palette.primary
                                : (card.modelData.focused ? Colours.palette.primary : "transparent")
                            opacity: (focusHit.containsMouse || card.modelData.focused) ? 1.0 : 0.8

                            MaterialIcon {
                                anchors.centerIn: parent
                                text: card.modelData.focused ? "remove" : (card.modelData.minimized ? "open_in_new" : "center_focus_strong")
                                color: (focusHit.containsMouse || card.modelData.focused)
                                    ? Colours.palette.onPrimary
                                    : Colours.palette.onSurfaceVariant
                                fontStyle: Tokens.font.icon.small
                            }

                            MouseArea {
                                id: focusHit
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (root.dock)
                                        root.dock.toggleFocusOrMinimize(card.modelData.address);
                                    root.closePopout();
                                }
                            }
                        }

                        // Per-window close icon button
                        StyledRect {
                            implicitWidth: 22
                            implicitHeight: 22
                            radius: Tokens.rounding.full
                            color: closeHit.containsMouse ? Colours.palette.errorContainer : "transparent"

                            MaterialIcon {
                                anchors.centerIn: parent
                                text: "close"
                                color: closeHit.containsMouse ? Colours.palette.onErrorContainer : Colours.palette.onSurfaceVariant
                                fontStyle: Tokens.font.icon.small
                            }

                            MouseArea {
                                id: closeHit
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (root.dock)
                                        root.dock.closeWindow(card.modelData.address);
                                }
                            }
                        }
                    }

                    // Live ScreencopyView preview (hidden when minimized)
                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: root.previewHeight

                        Rectangle {
                            anchors.fill: parent
                            radius: Tokens.rounding.small
                            color: Colours.tPalette.surfaceContainerLowest
                            opacity: card.modelData.minimized ? 1.0 : 0.35
                        }

                        ClippingWrapperRectangle {
                            anchors.centerIn: parent
                            visible: !card.modelData.minimized
                            color: "transparent"
                            radius: Tokens.rounding.small

                            ScreencopyView {
                                captureSource: card.modelData.toplevel?.wayland ?? null
                                live: visible && root.mode !== "menu"
                                constraintSize.width: root.previewWidth - Tokens.padding.small * 2
                                constraintSize.height: root.previewHeight
                            }
                        }

                        ColumnLayout {
                            anchors.centerIn: parent
                            visible: card.modelData.minimized
                            spacing: 2

                            MaterialIcon {
                                Layout.alignment: Qt.AlignHCenter
                                text: "minimize"
                                color: Colours.palette.outline
                                fontStyle: Tokens.font.icon.large
                            }

                            StyledText {
                                Layout.alignment: Qt.AlignHCenter
                                text: "Minimized · Click to restore"
                                font.pointSize: 9
                                color: Colours.palette.outline
                            }
                        }
                    }
                }
            }
        }
    }

    // ===== RIGHT-CLICK WINDOW ACTIONS MENU =====
    ColumnLayout {
        id: menuCol
        visible: root.mode === "menu"
        width: root.menuWidth
        spacing: Tokens.spacing.extraSmall

        RowLayout {
            Layout.fillWidth: true
            Layout.bottomMargin: Tokens.spacing.extraSmall
            spacing: Tokens.spacing.small

            Image {
                Layout.preferredWidth: 18
                Layout.preferredHeight: 18
                sourceSize.width: 36
                sourceSize.height: 36
                source: root.iconSource
                smooth: true
                mipmap: true
                visible: root.iconSource.length > 0 && status === Image.Ready
            }

            MaterialIcon {
                visible: !root.iconSource.length
                text: Icons.getAppCategoryIcon(root.targetClass, "desktop_windows")
                color: Colours.palette.onSurface
                fontStyle: Tokens.font.icon.medium
            }

            StyledText {
                Layout.fillWidth: true
                text: root.appName || root.targetClass
                font: Tokens.font.body.medium
                elide: Text.ElideRight
            }
        }

        // Primary focus / restore / minimize action
        MenuAction {
            icon: !root.isRunning ? "rocket_launch"
                : (root.windows.length === 1 && root.primaryWin?.focused ? "minimize"
                : (root.primaryWin?.minimized ? "open_in_new" : "tab"))
            label: !root.isRunning ? "Launch"
                : (root.windows.length === 1 && root.primaryWin?.focused ? "Minimize window"
                : (root.primaryWin?.minimized ? "Restore window"
                : (root.windows.length > 1 ? "Switch to next window" : "Focus window")))
            onTriggered: {
                if (root.dock) {
                    if (!root.isRunning)
                        root.dock.launchApp(root.targetClass);
                    else if (root.windows.length === 1 && root.primaryWin)
                        root.dock.toggleFocusOrMinimize(root.primaryWin.address);
                    else
                        root.dock.focusOrLaunch({
                            appClass: root.targetClass,
                            running: true,
                            addresses: root.windows.map(w => w.address)
                        });
                }
                root.closePopout();
            }
        }

        MenuAction {
            icon: "add_box"
            label: "New window"
            onTriggered: {
                if (root.dock && root.targetClass)
                    root.dock.launchApp(root.targetClass);
                root.closePopout();
            }
        }

        MenuAction {
            icon: "push_pin"
            label: root.isPinnedApp ? "Unpin from sidebar" : "Pin to sidebar"
            onTriggered: {
                if (root.dock && root.targetClass)
                    root.dock.togglePin(root.targetClass);
                root.closePopout();
            }
        }

        Rectangle {
            visible: root.isRunning
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            Layout.topMargin: 2
            Layout.bottomMargin: 2
            color: Colours.palette.outlineVariant
            opacity: 0.6
        }

        MenuAction {
            visible: root.isRunning
            icon: root.primaryWin?.floating ? "grid_view" : "picture_in_picture_alt"
            label: root.primaryWin?.floating ? "Tile window" : "Float window"
            onTriggered: {
                if (root.dock && root.primaryWin)
                    root.dock.toggleFloat(root.primaryWin.address);
                root.closePopout();
            }
        }

        MenuAction {
            visible: root.isRunning && Boolean(root.primaryWin?.floating)
            icon: "keep"
            label: root.primaryWin?.pinned ? "Unpin from top" : "Keep on top"
            onTriggered: {
                if (root.dock && root.primaryWin)
                    root.dock.togglePinOnTop(root.primaryWin.address);
                root.closePopout();
            }
        }

        // Move to workspace quick row
        ColumnLayout {
            visible: root.isRunning
            Layout.fillWidth: true
            Layout.topMargin: 2
            spacing: 4

            StyledText {
                text: "Move to workspace"
                font.pointSize: 9
                color: Colours.palette.onSurfaceVariant
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 4

                Repeater {
                    model: [1, 2, 3, 4, 5]

                    delegate: StyledRect {
                        id: wsBtn
                        required property int modelData
                        readonly property bool isCurrent: String(root.primaryWin?.workspaceAddr ?? "") === String(modelData)

                        Layout.fillWidth: true
                        implicitHeight: 24
                        radius: Tokens.rounding.small
                        color: isCurrent ? Colours.palette.primary : Colours.tPalette.surfaceContainerHigh

                        StateLayer {
                            radius: parent.radius
                            color: wsBtn.isCurrent ? Colours.palette.onPrimary : Colours.palette.onSurface
                            disabled: wsBtn.isCurrent
                            onClicked: {
                                if (root.dock && root.primaryWin)
                                    root.dock.moveWindowToWs(root.primaryWin.address, String(wsBtn.modelData));
                                root.closePopout();
                            }
                        }

                        StyledText {
                            anchors.centerIn: parent
                            text: String(wsBtn.modelData)
                            font.pointSize: 9
                            color: wsBtn.isCurrent ? Colours.palette.onPrimary : Colours.palette.onSurface
                        }
                    }
                }
            }
        }

        Rectangle {
            visible: root.isRunning
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            Layout.topMargin: 2
            Layout.bottomMargin: 2
            color: Colours.palette.outlineVariant
            opacity: 0.6
        }

        MenuAction {
            visible: root.isRunning
            icon: "close"
            label: root.windows.length > 1 ? "Close window" : "Close"
            destructive: true
            onTriggered: {
                if (root.dock && root.primaryWin)
                    root.dock.closeWindow(root.primaryWin.address);
                root.closePopout();
            }
        }

        MenuAction {
            visible: root.windows.length > 1
            icon: "close_fullscreen"
            label: "Close all (" + root.windows.length + ")"
            destructive: true
            onTriggered: {
                if (root.dock && root.targetClass)
                    root.dock.closeAllWindows(root.targetClass);
                root.closePopout();
            }
        }
    }

    component MenuAction: StyledRect {
        id: act
        property string icon: ""
        property string label: ""
        property bool destructive: false
        signal triggered()

        Layout.fillWidth: true
        implicitHeight: actRow.implicitHeight + Tokens.padding.small * 2
        radius: Tokens.rounding.small
        color: actHit.containsMouse
            ? (act.destructive ? Colours.palette.errorContainer : Colours.tPalette.surfaceContainerHigh)
            : "transparent"

        RowLayout {
            id: actRow
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: Tokens.padding.small
            anchors.rightMargin: Tokens.padding.small
            spacing: Tokens.spacing.small

            MaterialIcon {
                text: act.icon
                color: act.destructive
                    ? (actHit.containsMouse ? Colours.palette.onErrorContainer : Colours.palette.error)
                    : Colours.palette.onSurfaceVariant
                fontStyle: Tokens.font.icon.medium
            }

            StyledText {
                Layout.fillWidth: true
                text: act.label
                font: Tokens.font.body.small
                color: act.destructive
                    ? (actHit.containsMouse ? Colours.palette.onErrorContainer : Colours.palette.error)
                    : Colours.palette.onSurface
                elide: Text.ElideRight
            }
        }

        MouseArea {
            id: actHit
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: act.triggered()
        }
    }
}

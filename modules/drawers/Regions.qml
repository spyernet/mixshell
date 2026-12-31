pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Caelestia.Config
import qs.modules.bar as Bar
import qs.services

Region {
    id: root

    required property Bar.BarWrapper bar
    required property Panels panels
    required property var win

    readonly property real borderThickness: win.contentItem.Config.border.thickness
    readonly property real clampedThickness: win.contentItem.Config.border.clampedThickness
    readonly property real barLeft: MizenLayout.barPosition === "left" ? bar.clampedWidth : clampedThickness
    readonly property real barRight: MizenLayout.barPosition === "right" ? bar.clampedWidth : clampedThickness
    readonly property real barTop: clampedThickness
    readonly property real barBottom: MizenLayout.barPosition === "bottom" ? Math.max(clampedThickness, bar.implicitHeight) : clampedThickness

    x: barLeft + win.dragMaskPadding
    y: barTop + win.dragMaskPadding
    width: win.width - barLeft - barRight - win.dragMaskPadding * 2
    height: win.height - barTop - barBottom - win.dragMaskPadding * 2
    intersection: Intersection.Xor

    R {
        panel: root.panels.dashboard
        y: 0
        height: panel.height * (1 - root.panels.dashboard.offsetScale) + root.borderThickness
    }

    R {
        panel: root.panels.launcher
        y: root.win.height - height
        height: panel.height * (1 - root.panels.launcher.offsetScale) + root.barBottom
    }

    R {
        id: sessionRegion

        panel: root.panels.sessionWrapper
        x: root.win.width - width
        width: panel.width * (1 - root.panels.session.offsetScale) + root.borderThickness + sidebarRegion.width
    }

    R {
        id: sidebarRegion

        panel: root.panels.sidebar
        x: root.win.width - width
        width: panel.width * (1 - root.panels.sidebar.offsetScale) + root.barRight
    }

    R {
        panel: root.panels.osdWrapper
        x: root.win.width - width
        width: panel.width * (1 - root.panels.osd.offsetScale) + root.borderThickness + sessionRegion.width
    }

    R {
        panel: root.panels.notifications
        y: 0
        height: panel.height + root.borderThickness
    }

    R {
        panel: root.panels.utilities
        y: root.win.height - height
        height: panel.height * (1 - root.panels.utilities.offsetScale) + root.barBottom
    }

    R {
        panel: root.panels.popoutsWrapper
        x: MizenLayout.barPosition === "right" ? root.win.width - root.barRight - width : panel.x + root.barLeft
        y: MizenLayout.barPosition === "bottom" ? root.win.height - root.barBottom - height : panel.y + root.barTop
        width: panel.width
        height: panel.height
    }

    component R: Region {
        required property Item panel

        x: panel.x + root.barLeft
        y: panel.y + root.barTop
        width: panel.width
        height: panel.height
        intersection: Intersection.Subtract
    }
}

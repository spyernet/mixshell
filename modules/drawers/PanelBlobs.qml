pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Blobs
import Caelestia.Config
import qs.components
import qs.modules.bar as Bar
import qs.services

Item {
    id: root

    required property Panels panels
    required property Bar.BarWrapper bar
    required property color color
    required property real smoothing
    required property real deformScale
    required property real borderThickness
    required property real borderRounding
    required property real sdfBorderOffset

    readonly property real barLeft: MizenLayout.barPosition === "left" ? root.bar.implicitWidth : root.borderThickness
    readonly property real barRight: MizenLayout.barPosition === "right" ? root.bar.implicitWidth : root.borderThickness
    readonly property real barTop: root.borderThickness
    readonly property real barBottom: MizenLayout.barPosition === "bottom" ? root.bar.implicitHeight : root.borderThickness

    readonly property alias dashboard: dashBg
    readonly property alias launcher: launcherBg
    readonly property alias session: sessionBg
    readonly property alias sidebar: sidebarBg
    readonly property alias osd: osdBg
    readonly property alias notifications: notifsBg
    readonly property alias utilities: utilsBg
    readonly property alias popouts: popoutBg

    BlobGroup {
        id: blobGroup

        color: root.color
        smoothing: root.smoothing
    }

    BlobInvertedRect {
        anchors.fill: parent
        anchors.margins: -50 // Make border thicker to smooth out bulge from closed drawers
        group: blobGroup
        radius: root.borderRounding
        borderLeft: root.barLeft - anchors.margins - root.sdfBorderOffset
        borderRight: root.barRight - anchors.margins - root.sdfBorderOffset
        borderTop: root.barTop - anchors.margins - root.sdfBorderOffset
        borderBottom: root.barBottom - anchors.margins - root.sdfBorderOffset
    }

    PanelBg {
        id: dashBg

        panel: root.panels.dashboard
        deformAmount: 0.1
    }

    PanelBg {
        id: launcherBg

        panel: root.panels.launcher
        deformAmount: 0.1
    }

    PanelBg {
        id: sessionBg

        panel: root.panels.sessionWrapper
        deformAmount: 0.2
        x: root.panels.sessionWrapper.x + root.panels.session.x + root.barLeft
        implicitWidth: root.panels.session.width
    }

    PanelBg {
        id: sidebarBg

        panel: root.panels.sidebar
        deformAmount: MizenLayout.barPosition === "left" ? 0.03 : 0.0
        implicitHeight: {
            const m22 = rawDeformMatrix.m22;
            return (MizenLayout.barPosition === "left" && m22 > 0.01) ? panel.height * (1 / m22) + 2 : panel.height;
        }
        exclude: root.panels.sidebar.offsetScale > 0.08 ? [] : [utilsBg]
        bottomLeftRadius: Math.max(0, Math.min(1, root.panels.sidebar.offsetScale / 0.3)) * radius
    }

    PanelBg {
        id: osdBg

        panel: root.panels.osdWrapper
        deformAmount: 0.25
        x: root.panels.osdWrapper.x + root.panels.osd.x + root.barLeft
        implicitWidth: root.panels.osd.width
    }

    PanelBg {
        id: notifsBg

        panel: root.panels.notifications
    }

    PanelBg {
        id: utilsBg

        panel: root.panels.utilities
        deformAmount: MizenLayout.barPosition === "left" ? (root.panels.sidebar.visible ? 0.1 : 0.15) : 0.0
        exclude: root.panels.sidebar.offsetScale > 0.08 ? [] : [sidebarBg]
        topLeftRadius: Math.max(0, Math.min(1, root.panels.sidebar.offsetScale / 0.3)) * radius
    }

    PanelBg {
        id: popoutBg

        readonly property bool onRight: MizenLayout.barPosition === "right"
        readonly property bool onBottom: MizenLayout.barPosition === "bottom"
        // Extra bleed toward bar edge to prevent deformation partially detaching panel from bar
        property real extraSize: root.panels.popouts.isDetached ? 0 : 0.2

        panel: root.panels.popoutsWrapper
        deformAmount: root.panels.popouts.isDetached ? 0.05 : (onRight || onBottom ? 0.0 : (root.panels.popouts.hasCurrent ? 0.15 : 0.1))
        x: root.panels.popoutsWrapper.x + root.panels.popouts.x + root.barLeft - (root.panels.popouts.isDetached || onRight || onBottom ? 0 : root.panels.popouts.width * extraSize)
        y: root.panels.popoutsWrapper.y + root.panels.popouts.y + root.barTop
        implicitWidth: root.panels.popouts.width * (onBottom ? 1 : 1 + extraSize)
        implicitHeight: root.panels.popouts.height * (onBottom ? 1 + extraSize : 1)

        Behavior on extraSize {
            Anim {}
        }
    }

    component PanelBg: BlobRect {
        required property Item panel
        property real deformAmount: 0.15

        group: blobGroup
        x: panel.x + root.barLeft
        y: panel.y + root.barTop
        implicitWidth: panel.width
        implicitHeight: panel.height
        radius: Tokens.rounding.extraLarge
        deformScale: (deformAmount * root.deformScale) / 10000
    }
}

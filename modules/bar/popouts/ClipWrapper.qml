pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.components
import qs.services
import qs.modules.bar.popouts // Need to import this module so the Wrapper type is the same as others

Item {
    id: root

    required property ShellScreen screen
    required property real borderThickness

    readonly property alias content: content
    readonly property bool onRight: MizenLayout.barPosition === "right"
    readonly property bool onBottom: MizenLayout.barPosition === "bottom"
    property real offsetScale: (content.isDetached || content.hasCurrent) ? 0 : 1

    visible: width > 0 && height > 0
    clip: true

    implicitWidth: root.onBottom ? content.implicitWidth : content.implicitWidth * (1 - offsetScale)
    implicitHeight: root.onBottom ? content.implicitHeight * (1 - offsetScale) : content.implicitHeight

    x: {
        if (content.isDetached)
            return (parent.width - content.nonAnimWidth) / 2;
        if (root.onBottom) {
            const off = content.currentCenter - borderThickness - content.nonAnimWidth / 2;
            const diff = parent.width - Math.floor(off + content.nonAnimWidth);
            return diff < 0 ? off + diff : Math.max(off, 0);
        }
        return root.onRight ? parent.width - implicitWidth : 0;
    }
    y: {
        if (content.isDetached)
            return (parent.height - content.nonAnimHeight) / 2;
        if (root.onBottom)
            return parent.height - implicitHeight;

        const off = content.currentCenter - borderThickness - content.nonAnimHeight / 2;
        const diff = parent.height - Math.floor(off + content.nonAnimHeight);
        if (diff < 0)
            return off + diff;
        return Math.max(off, 0);
    }

    Behavior on offsetScale {
        Anim {}
    }

    Behavior on x {
        enabled: !root.onBottom || root.offsetScale < 1

        Anim {
            duration: content.animLength
            easing: content.animCurve
        }
    }

    Behavior on y {
        enabled: root.onBottom || root.offsetScale < 1

        Anim {
            duration: content.animLength
            easing: content.animCurve
        }
    }

    Wrapper {
        id: content

        screen: root.screen
        offsetScale: root.offsetScale

        x: {
            if (root.onBottom)
                return (parent.width - width) / 2;
            const slide = (implicitWidth + 5) * root.offsetScale;
            return root.onRight ? parent.width - width + slide : -slide;
        }
        y: root.onBottom ? parent.height - height + (implicitHeight + 5) * root.offsetScale : (parent.height - height) / 2
    }
}

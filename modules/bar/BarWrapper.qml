pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Caelestia.Config
import qs.components
import qs.utils
import qs.services
import qs.modules.bar.popouts as BarPopouts

Item {
    id: root

    required property ShellScreen screen
    required property ScreenState screenState
    required property BarPopouts.Wrapper popouts
    required property bool fullscreen

    readonly property bool disabled: Strings.testRegexList(Config.bar.excludedScreens, screen.name)

    readonly property int clampedWidth: Math.max(Config.border.minThickness, implicitWidth)
    readonly property int padding: Math.max(Tokens.padding.small, Config.border.thickness)
    readonly property int contentWidth: Tokens.sizes.bar.innerWidth + padding * 2
    readonly property int exclusiveZone: !disabled && (Config.bar.persistent || screenState.bar) ? contentWidth : Config.border.thickness
    readonly property bool shouldBeVisible: !fullscreen && !disabled && (Config.bar.persistent || screenState.bar || isHovered)
    property bool isHovered

    function closeTray(): void {
        (content.item as Bar)?.closeTray();
    }

    function checkPopout(y: real): void {
        (content.item as Bar)?.checkPopout(y);
    }

    function handleWheel(y: real, angleDelta: point): void {
        (content.item as Bar)?.handleWheel(y, angleDelta);
    }

    // One animated value: states/transitions could be interrupted mid-switch and leave stale sizes
    property real thickness: shouldBeVisible ? contentWidth : Config.border.thickness

    Behavior on thickness {
        Anim {}
    }

    clip: true
    visible: MizenLayout.isHorizontal ? height > Config.border.thickness : width > Config.border.thickness
    implicitWidth: fullscreen ? 0 : (MizenLayout.isHorizontal ? (screen?.width ?? 0) : thickness)
    implicitHeight: fullscreen ? 0 : (MizenLayout.isHorizontal ? thickness : (screen?.height ?? 0))

    // Rebuild the bar on every position change so no layout geometry carries over
    Connections {
        function onBarPositionChanged(): void {
            root.popouts.hasCurrent = false;
            root.popouts.currentCenter = 0;
            content.active = false;
            content.active = Qt.binding(() => root.shouldBeVisible);
        }

        target: MizenLayout
    }

    Loader {
        id: content

        x: MizenLayout.barPosition === "left" ? root.width - width : 0
        width: MizenLayout.isHorizontal ? root.width : root.contentWidth
        height: MizenLayout.isHorizontal ? root.contentWidth : root.height

        active: root.shouldBeVisible

        sourceComponent: barComponent
    }

    Component {
        id: barComponent

        Bar {
            screen: root.screen
            screenState: root.screenState
            popouts: root.popouts
            fullscreen: root.fullscreen
        }
    }
}

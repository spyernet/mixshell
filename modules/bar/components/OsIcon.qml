// Copyright (c) 2026 Mizen. All rights reserved.
// LicenseRef-Proprietary. Sidebar launchpad button displaying the themed Mizen OS logo.

import QtQuick
import Caelestia.Config
import Caelestia.Scheme
import qs.components
import qs.services

Item {
    id: root

    implicitWidth: Math.round(Tokens.font.body.large.pointSize * 1.8)
    implicitHeight: Math.round(Tokens.font.body.large.pointSize * 1.8)

    MouseArea {
        id: hit
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            const screenState = ShellState.forActive();
            screenState.launcher = !screenState.launcher;
        }
    }

    Logo {
        anchors.centerIn: parent
        width: Math.round(Tokens.font.body.large.pointSize * 1.65)
        height: Math.round(Tokens.font.body.large.pointSize * 1.65)
        topColour: Colours.palette.primary
        bottomColour: Colours.palette.onSurface
        scale: hit.pressed ? 0.88 : (hit.containsMouse ? 1.10 : 1.0)

        Behavior on scale {
            NumberAnimation {
                duration: 140
                easing.type: Easing.OutBack
            }
        }
    }
}

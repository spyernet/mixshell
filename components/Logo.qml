// Copyright (c) 2026 Mizen. All rights reserved.
// LicenseRef-Proprietary. Mizen OS vector mark synced to live mixshell palette.

import QtQuick
import QtQuick.Shapes
import Caelestia.Scheme

Item {
    id: root

    readonly property real designWidth: 256
    readonly property real designHeight: 256

    property color topColour: Colours.palette.primary
    property color bottomColour: Colours.palette.onSurface

    implicitWidth: designWidth
    implicitHeight: designHeight

    Shape {
        anchors.centerIn: parent
        width: root.designWidth
        height: root.designHeight
        scale: Math.min(root.width / width, root.height / height)
        transformOrigin: Item.Center
        preferredRendererType: Shape.CurveRenderer

        // Left angled wing of the M
        ShapePath {
            fillColor: "transparent"
            strokeColor: root.bottomColour
            strokeWidth: 24
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin

            PathSvg {
                path: "M44 192 L72 68 L100 106"
            }
        }

        // Right angled wing of the M
        ShapePath {
            fillColor: "transparent"
            strokeColor: root.bottomColour
            strokeWidth: 24
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin

            PathSvg {
                path: "M212 192 L184 68 L156 106"
            }
        }

        // Solid circular core suspended in the middle
        ShapePath {
            fillColor: root.topColour
            strokeColor: "transparent"

            PathSvg {
                path: "M128 120 A22 22 0 1 1 127.99 120 Z"
            }
        }
    }
}

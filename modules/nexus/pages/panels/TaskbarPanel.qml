pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Scheme
import qs.components
import qs.components.controls
import qs.modules.nexus.common
import qs.services

PageBase {
    id: root

    title: Tr.tr("Taskbar")
    isSubPage: true

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        // Layout
        SectionHeader {
            first: true
            text: Tr.tr("Layout")
        }

        ConnectedRect {
            first: true
            Layout.fillWidth: true
            implicitHeight: posCol.implicitHeight + Tokens.padding.medium * 2

            ColumnLayout {
                id: posCol
                anchors.fill: parent
                anchors.margins: Tokens.padding.medium
                anchors.leftMargin: Tokens.padding.largeIncreased
                anchors.rightMargin: Tokens.padding.largeIncreased
                spacing: Tokens.spacing.small

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    StyledText {
                        Layout.fillWidth: true
                        text: Tr.tr("Position")
                        font: Tokens.font.body.small
                        elide: Text.ElideRight
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: Tr.tr("Screen edge for the taskbar / dock")
                        color: Colours.palette.outline
                        font: Tokens.font.label.small
                        elide: Text.ElideRight
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Tokens.spacing.extraSmall

                    Repeater {
                        model: [
                            { id: "left", label: Tr.tr("Left"), icon: "dock_to_left" },
                            { id: "right", label: Tr.tr("Right"), icon: "dock_to_right" },
                            { id: "bottom", label: Tr.tr("Bottom"), icon: "dock_to_bottom" }
                        ]

                        delegate: StyledRect {
                            id: posPill
                            required property var modelData
                            readonly property bool selected: MizenLayout.barPosition === modelData.id

                            Layout.fillWidth: true
                            implicitHeight: 34
                            radius: Tokens.rounding.medium
                            color: selected ? Colours.palette.primary : Colours.tPalette.surfaceContainerHigh

                            StateLayer {
                                radius: parent.radius
                                color: posPill.selected ? Colours.palette.onPrimary : Colours.palette.onSurface
                                onClicked: MizenLayout.setBarPosition(posPill.modelData.id)
                            }

                            RowLayout {
                                anchors.centerIn: parent
                                spacing: 4

                                MaterialIcon {
                                    text: posPill.modelData.icon
                                    color: posPill.selected ? Colours.palette.onPrimary : Colours.palette.onSurfaceVariant
                                    fontStyle: Tokens.font.icon.small
                                }

                                StyledText {
                                    text: posPill.modelData.label
                                    color: posPill.selected ? Colours.palette.onPrimary : Colours.palette.onSurface
                                    font: Tokens.font.label.medium
                                }
                            }
                        }
                    }
                }
            }
        }

        StepperRow {
            label: Tr.tr("App icon size")
            subtext: Tr.tr("Size of dock icons in pixels")
            value: MizenLayout.dockIconSize
            from: 24
            to: 44
            stepSize: 2
            onMoved: v => MizenLayout.setDockIconSize(v)
        }

        StepperRow {
            label: Tr.tr("Preview width")
            subtext: Tr.tr("Width of hover window previews")
            value: MizenLayout.previewWidth
            from: 180
            to: 360
            stepSize: 10
            onMoved: v => MizenLayout.setPreviewWidth(v)
        }

        ToggleRow {
            text: Tr.tr("Window count badge")
            subtext: Tr.tr("Show count when an app has multiple windows")
            checked: MizenLayout.showWindowCountBadge
            onToggled: MizenLayout.setShowWindowCountBadge(checked)
        }

        ToggleRow {
            last: true
            text: Tr.tr("Pinned app indicator")
            subtext: Tr.tr("Show corner dot on pinned sidebar icons")
            checked: MizenLayout.showPinnedDots
            onToggled: MizenLayout.setShowPinnedDots(checked)
        }

        // Behaviour
        SectionHeader {
            text: Tr.tr("Behaviour")
        }

        ToggleRow {
            first: true
            text: Tr.tr("Persistent")
            subtext: Tr.tr("Keep the bar visible at all times")
            checked: Config.bar.persistent
            onToggled: GlobalConfig.bar.persistent = checked
        }

        ToggleRow {
            text: Tr.tr("Show on hover")
            subtext: Tr.tr("Reveal the bar when the cursor reaches the screen edge")
            checked: Config.bar.showOnHover
            onToggled: GlobalConfig.bar.showOnHover = checked
        }

        StepperRow {
            last: true
            label: Tr.tr("Drag threshold")
            subtext: Tr.tr("Pixels dragged before the bar reveals")
            value: Config.bar.dragThreshold
            from: 0
            to: 200
            stepSize: 5
            onMoved: v => GlobalConfig.bar.dragThreshold = v
        }

        // Components
        SectionHeader {
            text: Tr.tr("Components")
        }

        NavRow {
            first: true
            icon: "workspaces"
            text: Tr.tr("Workspaces")
            subtext: Tr.tr("Indicators, window icons")
            onClicked: root.nState.openSubPage(7)
        }

        NavRow {
            icon: "web_asset"
            text: Tr.tr("Active window")
            subtext: Tr.tr("Title display, popout")
            onClicked: root.nState.openSubPage(8)
        }

        NavRow {
            icon: "widgets"
            text: Tr.tr("Tray")
            subtext: Tr.tr("System tray icons")
            onClicked: root.nState.openSubPage(9)
        }

        NavRow {
            icon: "signal_cellular_alt"
            text: Tr.tr("Status icons")
            subtext: Tr.tr("Visible indicators")
            onClicked: root.nState.openSubPage(10)
        }

        NavRow {
            last: true
            icon: "schedule"
            text: Tr.tr("Clock")
            subtext: Tr.tr("Date, icon, background")
            onClicked: root.nState.openSubPage(11)
        }

        // Scroll actions
        SectionHeader {
            text: Tr.tr("Scroll actions")
        }

        ToggleRow {
            first: true
            text: Tr.tr("Workspaces")
            subtext: Tr.tr("Scroll over the workspace indicator to switch workspaces")
            checked: Config.bar.scrollActions.workspaces
            onToggled: GlobalConfig.bar.scrollActions.workspaces = checked
        }

        ToggleRow {
            text: Tr.tr("Volume")
            subtext: Tr.tr("Scroll on the top half of the bar to adjust volume")
            checked: Config.bar.scrollActions.volume
            onToggled: GlobalConfig.bar.scrollActions.volume = checked
        }

        ToggleRow {
            last: true
            text: Tr.tr("Brightness")
            subtext: Tr.tr("Scroll on the bottom half of the bar to adjust brightness")
            checked: Config.bar.scrollActions.brightness
            onToggled: GlobalConfig.bar.scrollActions.brightness = checked
        }
    }
}

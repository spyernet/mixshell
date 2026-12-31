pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Scheme
import qs.components
import qs.components.controls
import qs.modules.nexus.common

PageBase {
    id: root

    title: Tr.tr("Colours")
    isSubPage: true

    function pickFlavourForScheme(schemeObj) {
        if (!schemeObj || !schemeObj.flavours || schemeObj.flavours.length === 0)
            return "";
        for (let i = 0; i < schemeObj.flavours.length; ++i) {
            if (schemeObj.flavours[i].flavour === Colours.flavour)
                return schemeObj.flavours[i].flavour;
        }
        return schemeObj.flavours[0].flavour;
    }

    function flavourSupportsMode(flavourObj, mode) {
        if (!flavourObj || !flavourObj.modes || flavourObj.modes.length === 0)
            return true;
        for (let i = 0; i < flavourObj.modes.length; ++i) {
            if (flavourObj.modes[i] === mode)
                return true;
        }
        return false;
    }

    function modeSupportedForCurrent(mode) {
        for (let i = 0; i < Colours.schemes.length; ++i) {
            const s = Colours.schemes[i];
            if (s.name !== Colours.scheme)
                continue;
            for (let j = 0; j < s.flavours.length; ++j) {
                const f = s.flavours[j];
                if (f.flavour === Colours.flavour)
                    return flavourSupportsMode(f, mode);
            }
        }
        return true;
    }

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall

        SectionHeader {
            first: true
            text: Tr.tr("Appearance")
        }

        ToggleRow {
            first: true
            last: true
            text: Tr.tr("Dark mode")
            subtext: Colours.scheme + (Colours.flavour ? " · " + Colours.flavour : "")
            checked: Colours.mode === Colours.Mode.Dark
            disabled: !root.modeSupportedForCurrent(checked ? Colours.Mode.Light : Colours.Mode.Dark)
            onToggled: {
                const nextMode = checked ? Colours.Mode.Dark : Colours.Mode.Light;
                Colours.setMode(nextMode, true);
            }
        }

        SectionHeader {
            text: Tr.tr("Active palette")
        }

        ConnectedRect {
            first: true
            last: true
            Layout.fillWidth: true
            implicitHeight: swatchRow.implicitHeight + Tokens.padding.large * 2

            RowLayout {
                id: swatchRow

                anchors.fill: parent
                anchors.margins: Tokens.padding.large
                spacing: Tokens.spacing.medium

                Repeater {
                    model: [
                        { label: "Primary", colour: Colours.palette.primary },
                        { label: "Secondary", colour: Colours.palette.secondary },
                        { label: "Tertiary", colour: Colours.palette.tertiary },
                        { label: "Container", colour: Colours.palette.primaryContainer },
                        { label: "Surface", colour: Colours.palette.surfaceContainerHigh },
                        { label: "Outline", colour: Colours.palette.outline },
                        { label: "Error", colour: Colours.palette.error }
                    ]

                    delegate: ColumnLayout {
                        required property var modelData

                        Layout.fillWidth: true
                        spacing: Tokens.spacing.extraSmall

                        Rectangle {
                            Layout.alignment: Qt.AlignHCenter
                            implicitWidth: 36
                            implicitHeight: 36
                            radius: 18
                            color: parent.modelData.colour
                            border.width: 1
                            border.color: Colours.palette.outlineVariant
                        }

                        StyledText {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: parent.modelData.label
                            color: Colours.palette.onSurfaceVariant
                            font: Tokens.font.label.small
                            elide: Text.ElideRight
                        }
                    }
                }
            }
        }

        SectionHeader {
            text: Tr.tr("Colour schemes")
        }

        ConnectedRect {
            visible: Colours.schemes.length === 0
            first: true
            last: true
            Layout.fillWidth: true
            implicitHeight: emptyCol.implicitHeight + Tokens.padding.extraLarge * 2

            ColumnLayout {
                id: emptyCol
                anchors.centerIn: parent
                spacing: Tokens.spacing.extraSmall

                MaterialIcon {
                    Layout.alignment: Qt.AlignHCenter
                    text: "palette"
                    color: Colours.palette.outlineVariant
                    fontStyle: Tokens.font.icon.large
                }

                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    text: Tr.tr("No colour schemes found")
                    color: Colours.palette.onSurfaceVariant
                    font: Tokens.font.body.medium
                }
            }
        }

        Repeater {
            model: Colours.schemes

            delegate: ConnectedRect {
                id: schemeRow

                required property var modelData
                required property int index

                readonly property bool isCurrent: modelData.name === Colours.scheme

                first: index === 0
                last: index === Colours.schemes.length - 1
                Layout.fillWidth: true
                implicitHeight: schemeContent.implicitHeight + Tokens.padding.medium * 2
                color: isCurrent ? Colours.palette.secondaryContainer : Colours.tPalette.surfaceContainer

                StateLayer {
                    onClicked: {
                        const targetFlavour = root.pickFlavourForScheme(schemeRow.modelData);
                        Colours.setScheme(schemeRow.modelData.name, targetFlavour, true);
                    }
                }

                ColumnLayout {
                    id: schemeContent

                    anchors.fill: parent
                    anchors.margins: Tokens.padding.medium
                    anchors.leftMargin: Tokens.padding.largeIncreased
                    anchors.rightMargin: Tokens.padding.largeIncreased
                    spacing: Tokens.spacing.small

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Tokens.spacing.medium

                        MaterialIcon {
                            text: schemeRow.isCurrent ? "check_circle" : "palette"
                            color: schemeRow.isCurrent ? Colours.palette.onSecondaryContainer : Colours.palette.onSurfaceVariant
                            fontStyle: Tokens.font.icon.medium
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: schemeRow.modelData.name
                            color: schemeRow.isCurrent ? Colours.palette.onSecondaryContainer : Colours.palette.onSurface
                            font: Tokens.font.body.medium
                            elide: Text.ElideRight
                        }

                        StyledText {
                            visible: schemeRow.isCurrent && Colours.flavour
                            text: Colours.flavour
                            color: Colours.palette.onSecondaryContainer
                            font: Tokens.font.label.small
                        }
                    }

                    Flow {
                        visible: schemeRow.modelData.flavours && schemeRow.modelData.flavours.length > 1
                        Layout.fillWidth: true
                        Layout.leftMargin: 32
                        spacing: Tokens.spacing.extraSmall

                        Repeater {
                            model: schemeRow.modelData.flavours

                            delegate: StyledRect {
                                id: flavourChip

                                required property var modelData
                                readonly property bool isActiveFlavour: schemeRow.isCurrent && modelData.flavour === Colours.flavour

                                implicitWidth: chipText.implicitWidth + Tokens.padding.medium * 2
                                implicitHeight: chipText.implicitHeight + Tokens.padding.extraSmall * 2
                                radius: Tokens.rounding.full
                                color: isActiveFlavour ? Colours.palette.primary : Colours.tPalette.surfaceContainerHigh

                                StateLayer {
                                    onClicked: {
                                        Colours.setScheme(schemeRow.modelData.name, flavourChip.modelData.flavour, true);
                                    }
                                }

                                StyledText {
                                    id: chipText
                                    anchors.centerIn: parent
                                    text: flavourChip.modelData.flavour
                                    color: flavourChip.isActiveFlavour ? Colours.palette.onPrimary : Colours.palette.onSurfaceVariant
                                    font: Tokens.font.label.small
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

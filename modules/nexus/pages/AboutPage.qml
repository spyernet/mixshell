import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import Caelestia
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Scheme
import qs.components
import qs.utils
import qs.modules.nexus.common

PageBase {
    id: root

    // Plugin support is not wired up yet; always 0 for now
    readonly property int pluginCount: 0

    property string cliVersion

    readonly property var mizenApps: [
        { name: "MizenCore", meta: "v0.1.0 · Proprietary" },
        { name: "MizenGo", meta: "v0.1.0 · Proprietary" },
        { name: "MizenBar", meta: "v0.1.0 · Proprietary" },
        { name: "MixLock", meta: "v0.1.0 · Proprietary" },
        { name: "Mizen Music", meta: "v0.1.0 · Proprietary" },
        { name: "MizenCenter", meta: "v0.1.0 · Proprietary" },
        { name: "Mizen Start", meta: "Proprietary" },
        { name: "Mizen Autopilot", meta: "Proprietary · Apache-2.0" }
    ]

    title: Tr.tr("About")

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        // Parsed from the MixShell CLI if installed; the sh wrapper avoids a
        // warning when the (optional) CLI isn't installed
        Process {
            running: true
            command: ["sh", "-c", "mixshell --version 2>/dev/null || caelestia --version 2>/dev/null"]
            stdout: StdioCollector {
                onStreamFinished: {
                    const m = text.match(/(?:mixshell|caelestia)-cli\S*\s+(\d+(?:\.\d+)*)/);
                    root.cliVersion = m ? m[1] : "";
                }
            }
        }

        // Hero
        ConnectedRect {
            Layout.fillWidth: true
            first: true
            last: true
            implicitHeight: hero.implicitHeight + Tokens.padding.extraLarge * 2

            ColumnLayout {
                id: hero

                anchors.centerIn: parent
                width: parent.width - Tokens.padding.largeIncreased * 2
                spacing: Tokens.spacing.small

                Image {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: 88
                    Layout.preferredHeight: 88
                    source: Qt.resolvedUrl("../../../assets/mizen-logos/mizen-logo.svg")
                    fillMode: Image.PreserveAspectFit
                    sourceSize.width: 256
                    sourceSize.height: 256
                    smooth: true
                }

                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: Tokens.spacing.small
                    text: "MixShell"
                    font: Tokens.font.headline.builders.large.width(110).build()
                }

                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    text: CUtils.version ? `v${CUtils.version}` : "…"
                    color: Colours.palette.onSurfaceVariant
                    font: Tokens.font.body.medium
                }
            }
        }

        // System
        SectionHeader {
            text: Tr.tr("System")
        }

        InfoRow {
            first: true
            label: Tr.tr("Hostname")
            value: SysInfo.hostname
        }

        InfoRow {
            label: Tr.trCtx("Device", "system model name")
            value: SysInfo.device
        }

        InfoRow {
            label: Tr.tr("OS")
            value: "MizenOS"
        }

        InfoRow {
            last: true
            // TRANSLATORS: BIOS or UEFI firmware version
            label: Tr.tr("Firmware")
            value: SysInfo.firmware
        }

        // Software
        SectionHeader {
            text: Tr.tr("Software")
        }

        InfoRow {
            first: true
            label: Tr.trCtx("Shell", "the caelestia shell itself, not a unix shell")
            value: CUtils.version ? `v${CUtils.version} · GPL-3.0` : "GPL-3.0"
        }

        InfoRow {
            label: Tr.trCtx("CLI", "the caelestia command line tool")
            value: root.cliVersion || "…"
        }

        InfoRow {
            last: true
            label: "Qt"
            value: CUtils.qtVersion || "…"
        }

        // Mizen OS Apps
        SectionHeader {
            text: Tr.tr("Mizen OS Apps")
        }

        Repeater {
            model: root.mizenApps

            InfoRow {
                required property var modelData
                required property int index

                first: index === 0
                last: index === root.mizenApps.length - 1
                label: modelData.name
                value: modelData.meta
            }
        }

        // Plugins
        SectionHeader {
            text: Tr.tr("Plugins")
        }

        InfoRow {
            first: true
            last: true
            label: Tr.tr("Loaded plugins")
            value: root.pluginCount.toString()
        }

        // Licenses
        SectionHeader {
            text: Tr.tr("Licenses")
        }

        InfoRow {
            first: true
            last: true
            label: Tr.tr("Third-Party Notices")
            value: Tr.tr("Open THIRD_PARTY_NOTICES.md")

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: Qt.openUrlExternally(Qt.resolvedUrl("../../../../../licenses/THIRD_PARTY_NOTICES.md"))
            }
        }
    }
}

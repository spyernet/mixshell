pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtCore
import Caelestia.Components
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Models
import Caelestia.Scheme
import Caelestia.State
import qs.components
import qs.components.controls
import qs.components.filedialog
import qs.modules.nexus.common
import qs.utils

PageBase {
    id: root

    title: Tr.tr("Wallpapers")
    isSubPage: true

    readonly property FileSystemModel downloadsModel: FileSystemModel {
        path: Paths.location(StandardPaths.DownloadLocation)
        recursive: false
        filter: FileSystemModel.Images | FileSystemModel.Videos
    }

    readonly property FileDialog browseDialog: FileDialog {
        title: Tr.tr("Select a wallpaper (Image, GIF, MP4, WebM)")
        filters: FileSystemModel.Images | FileSystemModel.Videos
        onAccepted: path => {
            Wallpapers.setWallpaper(path);
            PersistentState.wallpaperPlaying = true;
            GlobalConfig.background.wallpaperEnabled = true;
            root.nState.closeSubPage();
        }
    }

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.small

        ButtonRow {
            Layout.bottomMargin: Tokens.spacing.medium
            Layout.alignment: Qt.AlignHCenter
            spacing: Tokens.spacing.small

            IconTextButton {
                icon: "photo_library"
                text: Tr.tr("Browse")
                font: Tokens.font.body.large
                isRound: true
                shapeMorph: true
                horizontalPadding: Tokens.padding.extraLarge
                verticalPadding: Tokens.padding.medium
                onClicked: root.browseDialog.open()
            }

            IconTextButton {
                icon: "shuffle"
                text: Tr.tr("Random")
                font: Tokens.font.body.large
                isRound: true
                shapeMorph: true
                horizontalPadding: Tokens.padding.extraLarge
                verticalPadding: Tokens.padding.medium
                type: IconTextButton.Tonal
                onClicked: {
                    Wallpapers.setRandom(); // TODO: add random
                    root.nState.closeSubPage();
                }
            }
        }

        ToggleRow {
            Layout.fillWidth: true
            first: true
            last: true
            text: Tr.tr("Play live wallpaper")
            subtext: Tr.tr("Supports GIF, MP4, WebM, MKV, and MOV")
            checked: PersistentState.wallpaperPlaying
            onToggled: PersistentState.wallpaperPlaying = checked
        }

        WallItem {
            imgHeight: Math.round(width * 0.3)
            radius: Tokens.rounding.extraLarge
            source: Wallpapers.defaultWallpaper()
            text: Tr.tr("Featured wallpaper")
            fillLabel: false
            onClicked: {
                Wallpapers.setWallpaper(Wallpapers.defaultWallpaper());
                root.nState.closeSubPage();
            }
        }

        StyledText {
            Layout.topMargin: Tokens.spacing.large
            text: Tr.tr("Local wallpapers")
            font: Tokens.font.title.small
        }

        GridLayout {
            Layout.fillWidth: true
            visible: localWalls.count > 0

            columns: Config.nexus.wallpapersPerRow
            rowSpacing: Tokens.spacing.medium
            columnSpacing: Tokens.spacing.large

            Repeater {
                id: localWalls

                model: {
                    const walls = Wallpapers.model.entries;
                    const baseDir = LibConfig.wallpapersDir.replace(/\/+$/, "");
                    const categories = {};
                    const list = [];
                    for (const w of walls) {
                        const parentDir = (w.parentDir ?? "").replace(/\/+$/, "");
                        if (parentDir !== baseDir) {
                            const category = Wallpapers.categoryFor(w);
                            if (category && (!(category in categories) || categories[category].name.localeCompare(w.name) > 0))
                                categories[category] = w;
                        } else {
                            list.push(w);
                        }
                    }
                    list.push(...Object.values(categories));
                    list.sort((a, b) => (((a.parentDir ?? "").replace(/\/+$/, "") === baseDir) - ((b.parentDir ?? "").replace(/\/+$/, "") === baseDir)) || a.name.localeCompare(b.name));
                    while (list.length > 0 && list.length < Config.nexus.wallpapersPerRow)
                        list.push(null);
                    return list;
                }

                WallItem {
                    required property FileSystemEntry modelData

                    // Empty placeholders for sizing
                    opacity: modelData ? 1 : 0
                    enabled: modelData

                    source: String(modelData?.path ?? "")
                    text: {
                        if (!modelData)
                            return "";

                        if ((modelData.parentDir ?? "").replace(/\/+$/, "") !== LibConfig.wallpapersDir.replace(/\/+$/, "")) {
                            const category = Wallpapers.categoryFor(modelData);
                            return category.slice(0, 1).toUpperCase() + category.slice(1);
                        }
                        return modelData.name;
                    }
                    onClicked: {
                        if ((modelData.parentDir ?? "").replace(/\/+$/, "") !== LibConfig.wallpapersDir.replace(/\/+$/, "")) {
                            root.nState.selectedWallpaperCategory = Wallpapers.categoryFor(modelData);
                            root.nState.openSubPage(2); // Category page
                        } else {
                            Wallpapers.setWallpaper(modelData.path);
                            root.nState.closeSubPage();
                        }
                    }
                }
            }
        }

        Loader {
            Layout.fillWidth: true

            asynchronous: true
            active: localWalls.count === 0
            visible: active

            sourceComponent: StyledRect {
                color: Colours.tPalette.surfaceContainer
                radius: Tokens.rounding.extraLarge
                implicitHeight: noWallsLayout.implicitHeight + Tokens.padding.extraExtraLarge * 2

                ColumnLayout {
                    id: noWallsLayout

                    anchors.centerIn: parent
                    spacing: Tokens.spacing.extraSmall

                    MaterialIcon {
                        Layout.alignment: Qt.AlignHCenter
                        text: "hide_image"
                        color: Colours.palette.outline
                        fontStyle: Tokens.font.icon.extraLarge
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: Tr.tr("No local wallpapers found")
                        color: Colours.palette.outline
                        font: Tokens.font.title.small
                    }
                }
            }
        }

        StyledText {
            Layout.topMargin: Tokens.spacing.large
            text: Tr.tr("Downloads")
            font: Tokens.font.title.small
        }

        GridLayout {
            Layout.fillWidth: true
            visible: downloadWalls.count > 0

            columns: Config.nexus.wallpapersPerRow
            rowSpacing: Tokens.spacing.medium
            columnSpacing: Tokens.spacing.large

            Repeater {
                id: downloadWalls

                model: {
                    const list = [...root.downloadsModel.entries];
                    list.sort((a, b) => a.name.localeCompare(b.name));
                    while (list.length > 0 && list.length < Config.nexus.wallpapersPerRow)
                        list.push(null);
                    return list;
                }

                WallItem {
                    required property FileSystemEntry modelData

                    opacity: modelData ? 1 : 0
                    enabled: modelData

                    source: String(modelData?.path ?? "")
                    text: modelData?.name ?? ""
                    onClicked: {
                        Wallpapers.setWallpaper(modelData.path);
                        PersistentState.wallpaperPlaying = true;
                        GlobalConfig.background.wallpaperEnabled = true;
                        root.nState.closeSubPage();
                    }
                }
            }
        }

        Loader {
            Layout.fillWidth: true

            asynchronous: true
            active: downloadWalls.count === 0
            visible: active

            sourceComponent: StyledRect {
                color: Colours.tPalette.surfaceContainer
                radius: Tokens.rounding.extraLarge
                implicitHeight: noDownloadsLayout.implicitHeight + Tokens.padding.extraExtraLarge * 2

                ColumnLayout {
                    id: noDownloadsLayout

                    anchors.centerIn: parent
                    spacing: Tokens.spacing.extraSmall

                    MaterialIcon {
                        Layout.alignment: Qt.AlignHCenter
                        text: "hide_image"
                        color: Colours.palette.outline
                        fontStyle: Tokens.font.icon.extraLarge
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: Tr.tr("No images or videos in Downloads")
                        color: Colours.palette.outline
                        font: Tokens.font.title.small
                    }
                }
            }
        }
    }
}

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import qs.components
import qs.services
import qs.modules.bar.components
import qs.modules.bar.popouts as BarPopouts
import qs.modules.bar.components.workspaces

GridLayout {
    id: root

    required property ShellScreen screen
    required property ScreenState screenState
    required property BarPopouts.Wrapper popouts
    required property bool fullscreen
    readonly property int vPadding: Tokens.padding.large
    readonly property bool isHorizontal: MizenLayout.isHorizontal

    columns: isHorizontal ? 100 : 1
    rows: isHorizontal ? 1 : 100
    flow: isHorizontal ? GridLayout.LeftToRight : GridLayout.TopToBottom
    columnSpacing: Tokens.spacing.medium
    rowSpacing: Tokens.spacing.medium

    function closeTray(): void {
        if (!Config.bar.tray.compact)
            return;

        for (let i = 0; i < repeater.count; i++) {
            const tray = (repeater.itemAt(i) as EntryWrapper)?.item as Tray;
            if (tray)
                tray.expanded = false;
        }
    }

    function checkPopout(pos: real): void {
        const cx = root.isHorizontal ? pos : width / 2;
        const cy = root.isHorizontal ? height / 2 : pos;
        const ch = childAt(cx, cy) as EntryWrapper;

        if (ch?.entryId !== "tray")
            closeTray();

        if (!ch) {
            popouts.hasCurrent = false;
            return;
        }

        const id = ch.entryId;

        if (id === "statusIcons" && Config.bar.popouts.statusIcons) {
            const items = (ch.item as StatusIcons).items;
            const icon = root.isHorizontal
                ? items.childAt(mapToItem(items, pos, height / 2).x, items.height / 2)
                : items.childAt(items.width / 2, mapToItem(items, 0, pos).y);
            if (icon) {
                if (icon.name === "quickSettings") {
                    popouts.hasCurrent = false;
                    screenState.sidebar = true;
                } else {
                    if (root.isHorizontal && screenState.sidebar)
                        screenState.sidebar = false;
                    popouts.currentName = icon.name;
                    popouts.currentCenter = Qt.binding(() => root.isHorizontal
                        ? icon.mapToItem(root, icon.implicitWidth / 2, 0).x
                        : icon.mapToItem(root, 0, icon.implicitHeight / 2).y);
                    popouts.hasCurrent = true;
                }
            }
        } else if (id === "tray" && Config.bar.popouts.tray) {
            if (root.isHorizontal && screenState.sidebar)
                screenState.sidebar = false;
            const tray = ch.item as Tray;
            if (!Config.bar.tray.compact || (tray.expanded && !tray.expandIcon.contains(mapToItem(tray.expandIcon, root.isHorizontal ? cx : tray.implicitWidth / 2, cy)))) {
                const offset = root.isHorizontal ? cx - ch.x : cy - ch.y;
                const length = root.isHorizontal ? tray.layout.implicitWidth : tray.layout.implicitHeight;
                const index = Math.floor(((offset - tray.padding * 2 + tray.spacing) / Math.max(1, length)) * tray.items.count);
                const trayItem = tray.items.itemAt(index);
                if (trayItem) {
                    popouts.currentName = `traymenu${index}`;
                    popouts.currentCenter = Qt.binding(() => root.isHorizontal
                        ? trayItem.mapToItem(root, trayItem.implicitWidth / 2, 0).x
                        : trayItem.mapToItem(root, 0, trayItem.implicitHeight / 2).y);
                    popouts.hasCurrent = true;
                } else {
                    popouts.hasCurrent = false;
                }
            } else {
                popouts.hasCurrent = false;
                tray.expanded = true;
            }
        } else if (id === "activeWindow") {
            const aw = ch.item as ActiveWindow;
            if (aw && popouts.appPopoutMode !== "menu")
                aw.checkHover(pos);
        }
    }

    function handleWheel(pos: real, angleDelta: point): void {
        const ch = (isHorizontal ? childAt(pos, height / 2) : childAt(width / 2, pos)) as EntryWrapper;
        if (ch?.entryId === "workspaces" && Config.bar.scrollActions.workspaces) {
            // Workspace scroll
            const mon = Hypr.monitorFor(screen);
            if (!mon || angleDelta.y === 0)
                return;

            const specialWs = Hypr.specialWorkspaceFor(mon)?.address;
            if (specialWs)
                Hypr.toggleSpecial(specialWs);
            else if (mon.activeWorkspace && (angleDelta.y < 0 || mon.activeWorkspace.address !== "1"))
                Hypr.focusWorkspace(`r${angleDelta.y > 0 ? "-" : "+"}1`);
        } else if (pos < (isHorizontal ? screen.width : screen.height) / 2 && Config.bar.scrollActions.volume) {
            // Volume scroll on top half
            if (angleDelta.y > 0)
                Audio.incrementVolume();
            else if (angleDelta.y < 0)
                Audio.decrementVolume();
        } else if (Config.bar.scrollActions.brightness) {
            // Brightness scroll on bottom half
            const monitor = Brightness.getMonitorForScreen(screen);
            if (angleDelta.y > 0)
                monitor.setBrightness(monitor.brightness + GlobalConfig.services.brightnessIncrement);
            else if (angleDelta.y < 0)
                monitor.setBrightness(monitor.brightness - GlobalConfig.services.brightnessIncrement);
        }
    }

    Repeater {
        id: repeater

        model: ScriptModel {
            values: root.Config.bar.entries.values.filter(e => e.enabled)
        }

        DelegateChooser {
            role: "id"

            DelegateChoice {
                roleValue: "spacer"
                delegate: EntryWrapper {
                    Layout.fillHeight: !root.isHorizontal
                    Layout.fillWidth: root.isHorizontal
                }
            }
            DelegateChoice {
                roleValue: "logo"
                delegate: EntryWrapper {
                    OsIcon {
                        objectName: "taskbarLogo"
                    }
                }
            }
            DelegateChoice {
                roleValue: "workspaces"
                delegate: EntryWrapper {
                    // Workspaces is laid out vertically; rotate it for the bottom bar
                    Item {
                        implicitWidth: root.isHorizontal ? workspaces.implicitHeight : workspaces.implicitWidth
                        implicitHeight: root.isHorizontal ? workspaces.implicitWidth : workspaces.implicitHeight

                        Workspaces {
                            id: workspaces

                            objectName: "taskbarWorkspaces"
                            anchors.centerIn: parent
                            width: implicitWidth
                            height: implicitHeight
                            rotation: root.isHorizontal ? -90 : 0
                            screen: root.screen
                            fullscreen: root.fullscreen
                        }
                    }
                }
            }
            DelegateChoice {
                roleValue: "activeWindow"
                delegate: EntryWrapper {
                    ActiveWindow {
                        objectName: "taskbarActiveWindow"
                        bar: root
                        monitor: Brightness.getMonitorForScreen(root.screen)
                    }
                }
            }
            DelegateChoice {
                roleValue: "tray"
                delegate: EntryWrapper {
                    Tray {
                        objectName: "taskbarTray"
                    }
                }
            }
            DelegateChoice {
                roleValue: "clock"
                delegate: EntryWrapper {
                    Clock {
                        objectName: "taskbarClock"
                    }
                }
            }
            DelegateChoice {
                roleValue: "statusIcons"
                delegate: EntryWrapper {
                    StatusIcons {
                        objectName: "taskbarStatusIcons"
                    }
                }
            }
            DelegateChoice {
                roleValue: "power"
                delegate: EntryWrapper {
                    Power {
                        objectName: "taskbarPowerButton"
                        screenState: root.screenState
                    }
                }
            }
        }
    }

    component EntryWrapper: Item {
        required property var modelData
        required property int index
        default property Item item
        readonly property string entryId: modelData.id

        Layout.topMargin: !root.isHorizontal && index === 0 ? root.vPadding : 0
        Layout.bottomMargin: !root.isHorizontal && index === repeater.count - 1 ? root.vPadding : 0
        Layout.leftMargin: root.isHorizontal && index === 0 ? root.vPadding : 0
        Layout.rightMargin: root.isHorizontal && index === repeater.count - 1 ? root.vPadding : 0
        Layout.alignment: root.isHorizontal ? Qt.AlignVCenter : Qt.AlignHCenter

        implicitWidth: item?.implicitWidth ?? 0
        implicitHeight: item?.implicitHeight ?? 0

        children: item
    }
}

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Caelestia.Config
import Caelestia.Scheme
import qs.components
import qs.services
import qs.utils

Item {
    id: root

    required property var bar
    required property Brightness.Monitor monitor
    property color colour: Colours.palette.primary

    readonly property string pinnedFile: "/home/admin/.local/state/mizen-shell/pinned-apps.json"
    readonly property string minimizedWs: "special:minimized"
    readonly property int btnSize: MizenLayout.dockIconSize
    readonly property int itemSpacing: 6

    // Array of normalized lowercase app class strings
    property var pinnedClasses: []
    property bool pinsLoaded: false

    readonly property string activeAddress: normAddr(Hypr.activeToplevel?.address ?? "")
    readonly property string activeClass: (Hypr.activeToplevel?.lastIpcObject?.class ?? "").toLowerCase()

    function normAddr(addr: string): string {
        const a = String(addr || "").trim();
        if (!a)
            return "";
        return a.startsWith("0x") ? a : "0x" + a;
    }

    function isMinimizedToplevel(t): bool {
        if (!t)
            return false;
        const wn = String(t.workspace?.name ?? t.lastIpcObject?.workspace?.name ?? "");
        return wn === root.minimizedWs;
    }

    function toplevelByAddr(addr: string): var {
        const target = normAddr(addr);
        if (!target)
            return null;
        const tls = Hypr.toplevels?.values ?? [];
        for (let i = 0; i < tls.length; i++) {
            const t = tls[i];
            if (normAddr(t?.address ?? t?.lastIpcObject?.address ?? "") === target)
                return t;
        }
        return null;
    }

    function windowsForClass(appClass: string): var {
        const key = String(appClass || "").toLowerCase();
        if (!key)
            return [];
        const out = [];
        const tls = Hypr.toplevels?.values ?? [];
        for (let i = 0; i < tls.length; i++) {
            const t = tls[i];
            const ipc = t?.lastIpcObject;
            if (!ipc || !ipc.class || !ipc.mapped)
                continue;
            if (String(ipc.class).toLowerCase() !== key)
                continue;
            const addr = normAddr(t.address ?? ipc.address ?? "");
            out.push({
                address: addr,
                toplevel: t,
                title: String(t.title ?? ipc.title ?? ipc.class ?? ""),
                appClass: String(ipc.class),
                workspaceName: String(t.workspace?.name ?? ipc.workspace?.name ?? ""),
                workspaceAddr: String(t.workspace?.address ?? ipc.workspace?.address ?? ""),
                minimized: root.isMinimizedToplevel(t),
                focused: Boolean(addr && addr === root.activeAddress),
                floating: Boolean(ipc.floating),
                pinned: Boolean(ipc.pinned)
            });
        }
        return out;
    }

    function resolveEntry(appClass: string): var {
        if (!appClass)
            return null;
        try {
            return DesktopEntries.heuristicLookup(appClass) ?? DesktopEntries.byId(appClass) ?? null;
        } catch (e) {
            return null;
        }
    }

    function resolveAppName(appClass: string): string {
        const entry = resolveEntry(appClass);
        if (entry?.name)
            return String(entry.name);
        return String(appClass || "");
    }

    function resolveIconPath(appClass: string): string {
        const entry = resolveEntry(appClass);
        const iconName = entry?.icon ?? appClass;
        if (!iconName)
            return "";
        try {
            const p = Quickshell.iconPath(iconName, true);
            return p ? String(p) : "";
        } catch (e) {
            return "";
        }
    }

    function isPinned(appClass: string): bool {
        const k = String(appClass || "").toLowerCase();
        return root.pinnedClasses.indexOf(k) !== -1;
    }

    function togglePin(appClass: string): void {
        const k = String(appClass || "").toLowerCase();
        if (!k)
            return;
        const next = root.pinnedClasses.slice();
        const idx = next.indexOf(k);
        if (idx === -1)
            next.push(k);
        else
            next.splice(idx, 1);
        root.pinnedClasses = next;
        savePins(next);
    }

    function savePins(list): void {
        const payload = JSON.stringify(list);
        const b64 = Qt.btoa(payload);
        pinWriter.command = [
            "sh", "-c",
            "mkdir -p \"$(dirname '" + root.pinnedFile + "')\" && printf '%s' '" + b64 + "' | base64 -d > '" + root.pinnedFile + "'"
        ];
        pinWriter.running = true;
    }

    function loadPinsFromJson(raw: string): void {
        root.pinsLoaded = true;
        const txt = String(raw || "").trim();
        if (!txt)
            return;
        try {
            const parsed = JSON.parse(txt);
            if (Array.isArray(parsed)) {
                root.pinnedClasses = parsed
                    .map(v => String(v || "").trim().toLowerCase())
                    .filter(v => v.length > 0);
            }
        } catch (e) {}
    }

    function launchApp(appClass: string): void {
        const entry = resolveEntry(appClass);
        if (entry) {
            try {
                entry.execute();
                return;
            } catch (e) {}
        }
        Quickshell.execDetached(["sh", "-c", "nohup \"$1\" >/dev/null 2>&1 &", "sh", appClass]);
    }

    function minimizeWindow(addr: string): void {
        const a = normAddr(addr);
        if (!a)
            return;
        Hypr.dispatch(`hl.dsp.window.move({ window = ${Hypr.luaString("address:" + a)}, workspace = ${Hypr.luaString(root.minimizedWs)}, follow = false })`);
    }

    function focusWindow(addr: string): void {
        const a = normAddr(addr);
        if (!a)
            return;
        const t = toplevelByAddr(a);
        if (isMinimizedToplevel(t)) {
            const targetWs = String(Hypr.focusedWorkspace?.name || Hypr.activeWsNumber || "1");
            Hypr.dispatch(`hl.dsp.window.move({ window = ${Hypr.luaString("address:" + a)}, workspace = ${Hypr.luaString(targetWs)}, follow = false })`);
        }
        Hypr.dispatch(`hl.dsp.focus({ address = ${Hypr.luaString(a)} })`);
    }

    function toggleFocusOrMinimize(addr: string): void {
        const a = normAddr(addr);
        if (!a)
            return;
        if (a === root.activeAddress)
            minimizeWindow(a);
        else
            focusWindow(a);
    }

    function toggleFloat(addr: string): void {
        const a = normAddr(addr);
        if (!a)
            return;
        Hypr.dispatch(`hl.dsp.window.float({ window = ${Hypr.luaString("address:" + a)} })`);
    }

    function togglePinOnTop(addr: string): void {
        const a = normAddr(addr);
        if (!a)
            return;
        Hypr.dispatch(`hl.dsp.window.pin({ window = ${Hypr.luaString("address:" + a)} })`);
    }

    function moveWindowToWs(addr: string, ws: string): void {
        const a = normAddr(addr);
        if (!a || !ws)
            return;
        Hypr.dispatch(`hl.dsp.window.move({ window = ${Hypr.luaString("address:" + a)}, workspace = ${Hypr.luaString(String(ws))}, follow = false })`);
    }

    function closeWindow(addr: string): void {
        const a = normAddr(addr);
        if (!a)
            return;
        Hypr.dispatch(`hl.dsp.window.close({ window = ${Hypr.luaString("address:" + a)} })`);
    }

    function closeAllWindows(appClass: string): void {
        const wins = windowsForClass(appClass);
        for (let i = 0; i < wins.length; i++)
            closeWindow(wins[i].address);
    }

    function focusOrLaunch(item): void {
        if (!item)
            return;
        if (item.running && item.addresses.length > 0) {
            if (item.addresses.length === 1) {
                toggleFocusOrMinimize(item.addresses[0]);
                return;
            }
            const curIdx = item.addresses.indexOf(root.activeAddress);
            const targetAddr = curIdx !== -1
                ? item.addresses[(curIdx + 1) % item.addresses.length]
                : item.addresses[0];
            focusWindow(targetAddr);
            return;
        }
        launchApp(item.appClass);
    }

    function openPopout(item, btnItem: Item, mode: string): void {
        if (!root.bar?.popouts || !item || !btnItem)
            return;
        const p = root.bar.popouts;
        p.activeWindowDock = root;
        p.appTarget = {
            appClass: item.appClass,
            key: item.key,
            pinned: item.pinned,
            running: item.running
        };
        p.appPopoutMode = mode;
        p.currentName = "activewindow";
        p.currentCenter = MizenLayout.isHorizontal
            ? btnItem.mapToItem(root.bar, btnItem.width / 2, 0).x
            : btnItem.mapToItem(root.bar, 0, btnItem.height / 2).y;
        p.hasCurrent = true;
    }

    function buttonAtBarPos(barPos: real): Item {
        const localPt = MizenLayout.isHorizontal
            ? root.mapFromItem(root.bar, barPos, 0)
            : root.mapFromItem(root.bar, 0, barPos);
        const colPt = MizenLayout.isHorizontal
            ? dockCol.mapFromItem(root, localPt.x, root.height / 2)
            : dockCol.mapFromItem(root, root.width / 2, localPt.y);
        const ch = MizenLayout.isHorizontal
            ? dockCol.childAt(colPt.x, dockCol.height / 2)
            : dockCol.childAt(dockCol.width / 2, colPt.y);
        if (ch && ch.modelData !== undefined)
            return ch;
        return null;
    }

    function checkHover(barPos: real): void {
        const btn = buttonAtBarPos(barPos);
        if (btn && btn.modelData) {
            openPopout(btn.modelData, btn, "preview");
        } else if (root.bar?.popouts && root.bar.popouts.currentName === "activewindow" && root.bar.popouts.appPopoutMode === "preview") {
            root.bar.popouts.hasCurrent = false;
        }
    }

    readonly property var dockItems: {
        // Group all open mapped windows (including minimized) by normalized app class
        const byClass = {};
        const openOrder = [];
        const tls = Hypr.toplevels?.values ?? [];
        for (let i = 0; i < tls.length; i++) {
            const t = tls[i];
            const ipc = t?.lastIpcObject;
            if (!ipc || !ipc.class || !ipc.mapped)
                continue;
            const rawClass = String(ipc.class);
            const key = rawClass.toLowerCase();
            if (!byClass[key]) {
                byClass[key] = {
                    appClass: rawClass,
                    key: key,
                    addresses: [],
                    focused: false,
                    running: true,
                    minimizedCount: 0,
                    allMinimized: false,
                    pinned: root.isPinned(key)
                };
                openOrder.push(key);
            }
            const addr = root.normAddr(t.address ?? ipc.address ?? "");
            if (addr)
                byClass[key].addresses.push(addr);
            if (root.isMinimizedToplevel(t))
                byClass[key].minimizedCount += 1;
            if (addr && addr === root.activeAddress)
                byClass[key].focused = true;
            else if (!addr && key === root.activeClass)
                byClass[key].focused = true;
        }

        for (let i = 0; i < openOrder.length; i++) {
            const k = openOrder[i];
            const entry = byClass[k];
            entry.allMinimized = entry.addresses.length > 0 && entry.minimizedCount >= entry.addresses.length;
        }

        const pinnedOut = [];
        for (let i = 0; i < root.pinnedClasses.length; i++) {
            const pk = root.pinnedClasses[i];
            if (byClass[pk]) {
                byClass[pk].pinned = true;
                pinnedOut.push(byClass[pk]);
            } else {
                pinnedOut.push({
                    appClass: pk,
                    key: pk,
                    addresses: [],
                    focused: false,
                    running: false,
                    minimizedCount: 0,
                    allMinimized: false,
                    pinned: true
                });
            }
        }

        const unpinnedOut = [];
        for (let i = 0; i < openOrder.length; i++) {
            const uk = openOrder[i];
            if (!root.isPinned(uk))
                unpinnedOut.push(byClass[uk]);
        }

        return {
            pinned: pinnedOut,
            open: unpinnedOut
        };
    }

    readonly property int totalCount: dockItems.pinned.length + dockItems.open.length
    readonly property bool hasDivider: dockItems.pinned.length > 0 && dockItems.open.length > 0

    implicitWidth: MizenLayout.isHorizontal ? Math.max(root.btnSize, dockCol.implicitWidth) : root.btnSize + 4
    implicitHeight: MizenLayout.isHorizontal ? root.btnSize + 4 : Math.max(root.btnSize, dockCol.implicitHeight)

    Process {
        id: pinReader
        running: false
        property string collected: ""
        command: ["sh", "-c", "if [ -f '" + root.pinnedFile + "' ]; then cat '" + root.pinnedFile + "'; fi"]
        stdout: SplitParser {
            onRead: line => { pinReader.collected += line; }
        }
        onExited: (code, status) => {
            if (!root.pinsLoaded)
                root.loadPinsFromJson(collected);
        }
        onRunningChanged: {
            if (!running && !root.pinsLoaded)
                root.loadPinsFromJson(collected);
        }
    }

    Process {
        id: pinWriter
    }

    Component.onCompleted: {
        if (root.bar?.popouts)
            root.bar.popouts.activeWindowDock = root;
        pinReader.collected = "";
        pinReader.running = true;
    }

    GridLayout {
        id: dockCol
        anchors.centerIn: parent
        columns: MizenLayout.isHorizontal ? 100 : 1
        rows: MizenLayout.isHorizontal ? 1 : 100
        columnSpacing: root.itemSpacing
        rowSpacing: root.itemSpacing

        Repeater {
            model: root.dockItems.pinned
            delegate: AppIconButton {}
        }

        Rectangle {
            visible: root.hasDivider
            Layout.alignment: MizenLayout.isHorizontal ? Qt.AlignVCenter : Qt.AlignHCenter
            Layout.preferredWidth: MizenLayout.isHorizontal ? 1 : 18
            Layout.preferredHeight: MizenLayout.isHorizontal ? 18 : 1
            radius: Tokens.rounding.full
            color: Colours.tPalette.outlineVariant
            opacity: 0.7
        }

        Repeater {
            model: root.dockItems.open
            delegate: AppIconButton {}
        }
    }

    component AppIconButton: Item {
        id: btn
        required property var modelData

        readonly property string iconSource: root.resolveIconPath(modelData.appClass)
        readonly property bool isActive: Boolean(modelData.focused)
        readonly property bool isRunning: Boolean(modelData.running)
        readonly property bool isAllMin: Boolean(modelData.allMinimized)
        readonly property bool isPinnedApp: Boolean(modelData.pinned)
        readonly property int winCount: modelData.addresses ? modelData.addresses.length : 0

        Layout.alignment: MizenLayout.isHorizontal ? Qt.AlignVCenter : Qt.AlignHCenter
        implicitWidth: MizenLayout.isHorizontal ? root.btnSize : root.btnSize + 4
        implicitHeight: MizenLayout.isHorizontal ? root.btnSize + 4 : root.btnSize

        // Active / running / minimized pill indicator on left edge (vertical) or bottom edge (horizontal)
        Rectangle {
            x: MizenLayout.isHorizontal ? (parent.width - width) / 2 : 0
            y: MizenLayout.isHorizontal ? parent.height - height : (parent.height - height) / 2
            width: MizenLayout.isHorizontal ? (btn.isActive ? 16 : (btn.isRunning ? (btn.isAllMin ? 4 : 8) : 0)) : 3
            height: MizenLayout.isHorizontal ? 3 : (btn.isActive ? 16 : (btn.isRunning ? (btn.isAllMin ? 4 : 8) : 0))
            radius: Tokens.rounding.full
            color: btn.isActive ? Colours.palette.primary : (btn.isAllMin ? Colours.palette.outline : Colours.palette.onSurfaceVariant)
            opacity: btn.isActive ? 1.0 : (btn.isRunning ? (btn.isAllMin ? 0.5 : 0.8) : 0.0)

            Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            Behavior on height { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: 150 } }
        }

        Rectangle {
            id: bg
            x: MizenLayout.isHorizontal ? (parent.width - width) / 2 : parent.width - width
            y: MizenLayout.isHorizontal ? 0 : (parent.height - height) / 2
            width: root.btnSize
            height: root.btnSize
            radius: btn.isActive ? Tokens.rounding.medium : Tokens.rounding.small
            color: btn.isActive
                ? Colours.palette.primaryContainer
                : (hit.containsMouse ? Colours.tPalette.surfaceContainerHigh : "transparent")
            scale: hit.pressed ? 0.88 : (hit.containsMouse ? 1.06 : 1.0)
            opacity: btn.isRunning ? (btn.isAllMin ? 0.72 : 1.0) : (hit.containsMouse ? 0.92 : 0.58)

            Behavior on color { ColorAnimation { duration: 120 } }
            Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }
            Behavior on opacity { NumberAnimation { duration: 140 } }

            Image {
                id: appImg
                anchors.centerIn: parent
                width: 20
                height: 20
                sourceSize.width: 40
                sourceSize.height: 40
                source: btn.iconSource
                smooth: true
                mipmap: true
                visible: btn.iconSource.length > 0 && status === Image.Ready
            }

            MaterialIcon {
                anchors.centerIn: parent
                visible: !appImg.visible
                text: Icons.getAppCategoryIcon(btn.modelData.appClass, "desktop_windows")
                color: btn.isActive ? Colours.palette.onPrimaryContainer : Colours.palette.onSurface
                fontStyle: Tokens.font.icon.medium
            }

            // Multi-window count badge
            Rectangle {
                visible: MizenLayout.showWindowCountBadge && btn.winCount > 1
                width: Math.max(13, countText.implicitWidth + 4)
                height: 13
                radius: Tokens.rounding.full
                color: btn.isActive ? Colours.palette.primary : Colours.palette.secondaryContainer
                anchors.bottom: parent.bottom
                anchors.right: parent.right
                anchors.bottomMargin: 1
                anchors.rightMargin: 1

                StyledText {
                    id: countText
                    anchors.centerIn: parent
                    text: String(btn.winCount)
                    color: btn.isActive ? Colours.palette.onPrimary : Colours.palette.onSecondaryContainer
                    font.pointSize: 7
                    font.weight: Font.Bold
                }
            }

            // Tiny corner dot for pinned apps (no text)
            Rectangle {
                visible: MizenLayout.showPinnedDots && btn.isPinnedApp
                width: 5
                height: 5
                radius: Tokens.rounding.full
                color: btn.isActive ? Colours.palette.primary : Colours.palette.secondary
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.topMargin: 2
                anchors.rightMargin: 2
            }
        }

        MouseArea {
            id: hit
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor

            onClicked: mouse => {
                if (mouse.button === Qt.RightButton) {
                    root.openPopout(btn.modelData, btn, "menu");
                } else {
                    if (root.bar?.popouts && root.bar.popouts.currentName === "activewindow" && root.bar.popouts.appPopoutMode === "menu")
                        root.bar.popouts.hasCurrent = false;
                    root.focusOrLaunch(btn.modelData);
                }
            }
        }
    }
}

pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string configFile: "/home/admin/.local/state/mizen-shell/layout.json"

    // "left" | "right" | "bottom"
    property string barPosition: "left"
    property int dockIconSize: 32
    property int previewWidth: 240
    property bool showWindowCountBadge: true
    property bool showPinnedDots: true
    property bool liveWallpaperLoop: true
    property bool loaded: false

    readonly property bool isHorizontal: barPosition === "bottom"
    readonly property bool isRight: barPosition === "right"
    readonly property bool isBottom: barPosition === "bottom"
    readonly property bool isTop: false

    function setBarPosition(pos: string): void {
        const p = String(pos || "left").toLowerCase();
        if (["left", "right", "bottom"].indexOf(p) === -1)
            return;
        if (barPosition === p)
            return;
        barPosition = p;
        save();
    }

    function setDockIconSize(sz: int): void {
        const clamped = Math.max(24, Math.min(44, sz));
        if (dockIconSize === clamped)
            return;
        dockIconSize = clamped;
        save();
    }

    function setPreviewWidth(w: int): void {
        const clamped = Math.max(180, Math.min(360, w));
        if (previewWidth === clamped)
            return;
        previewWidth = clamped;
        save();
    }

    function setShowWindowCountBadge(v: bool): void {
        if (showWindowCountBadge === v)
            return;
        showWindowCountBadge = v;
        save();
    }

    function setShowPinnedDots(v: bool): void {
        if (showPinnedDots === v)
            return;
        showPinnedDots = v;
        save();
    }

    function save(): void {
        const payload = JSON.stringify({
            barPosition: root.barPosition,
            dockIconSize: root.dockIconSize,
            previewWidth: root.previewWidth,
            showWindowCountBadge: root.showWindowCountBadge,
            showPinnedDots: root.showPinnedDots,
            liveWallpaperLoop: root.liveWallpaperLoop
        });
        const b64 = Qt.btoa(payload);
        writer.command = [
            "sh", "-c",
            "mkdir -p \"$(dirname '" + root.configFile + "')\" && printf '%s' '" + b64 + "' | base64 -d > '" + root.configFile + "'"
        ];
        writer.running = true;
    }

    function loadFromJson(raw: string): void {
        root.loaded = true;
        const txt = String(raw || "").trim();
        if (!txt)
            return;
        try {
            const obj = JSON.parse(txt);
            if (obj && typeof obj === "object") {
                if (typeof obj.barPosition === "string" && ["left", "right", "bottom"].indexOf(obj.barPosition) !== -1)
                    root.barPosition = obj.barPosition;
                if (typeof obj.dockIconSize === "number")
                    root.dockIconSize = Math.max(24, Math.min(44, Math.round(obj.dockIconSize)));
                if (typeof obj.previewWidth === "number")
                    root.previewWidth = Math.max(180, Math.min(360, Math.round(obj.previewWidth)));
                if (typeof obj.showWindowCountBadge === "boolean")
                    root.showWindowCountBadge = obj.showWindowCountBadge;
                if (typeof obj.showPinnedDots === "boolean")
                    root.showPinnedDots = obj.showPinnedDots;
                if (typeof obj.liveWallpaperLoop === "boolean")
                    root.liveWallpaperLoop = obj.liveWallpaperLoop;
            }
        } catch (e) {}
    }

    Process {
        id: reader
        running: false
        property string collected: ""
        command: ["sh", "-c", "if [ -f '" + root.configFile + "' ]; then cat '" + root.configFile + "'; fi"]
        stdout: SplitParser {
            onRead: line => { reader.collected += line; }
        }
        onExited: (code, status) => {
            if (!root.loaded)
                root.loadFromJson(collected);
        }
        onRunningChanged: {
            if (!running && !root.loaded)
                root.loadFromJson(collected);
        }
    }

    Process {
        id: writer
    }

    Component.onCompleted: {
        reader.collected = "";
        reader.running = true;
    }
}

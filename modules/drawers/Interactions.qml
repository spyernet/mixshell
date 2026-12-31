import QtQuick
import QtQuick.Controls
import Quickshell
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.modules.bar as Bar
import qs.modules.bar.popouts as BarPopouts
import qs.services

CustomMouseArea {
    id: root

    required property ShellScreen screen
    required property BarPopouts.Wrapper popouts
    required property ScreenState screenState
    required property Panels panels
    required property Bar.BarWrapper bar
    required property real borderThickness
    required property bool fullscreen

    property point dragStart
    property bool dashboardShortcutActive
    property bool osdShortcutActive
    property bool utilitiesShortcutActive
    property bool sidebarShortcutActive

    readonly property bool onRight: MizenLayout.barPosition === "right"
    readonly property bool onBottom: MizenLayout.isHorizontal
    readonly property real panelsLeft: MizenLayout.barPosition === "left" ? bar.implicitWidth : borderThickness
    readonly property real rightInset: onRight ? bar.implicitWidth : 0

    function inBar(x: real, y: real): bool {
        if (onBottom)
            return y > height - bar.implicitHeight;
        return onRight ? x > width - bar.implicitWidth : x < bar.implicitWidth;
    }

    function nearBarEdge(x: real, y: real): bool {
        if (onBottom)
            return y > height - Math.max(Config.border.minThickness, bar.implicitHeight);
        return onRight ? x > width - bar.clampedWidth : x < bar.clampedWidth;
    }

    function inPopout(x: real, y: real): bool {
        const panel = panels.popoutsWrapper;
        if (onBottom)
            return y >= borderThickness + panel.y && withinPanelWidth(panel, x, y);
        if (onRight)
            return x >= panelsLeft + panel.x && withinPanelHeight(panel, x, y);
        return inLeftPanel(panel, x, y);
    }

    function inSidebarTrigger(x: real): bool {
        const edge = width - rightInset;
        return x > Math.min(edge - Config.border.minThickness, panelsLeft + panels.sidebar.x) && (!onRight || x <= edge);
    }

    function withinPanelHeight(panel: Item, x: real, y: real): bool {
        const panelY = root.borderThickness + panel.y;
        return y >= panelY - Config.border.rounding && y <= panelY + panel.height + Config.border.rounding;
    }

    function withinPanelWidth(panel: Item, x: real, y: real): bool {
        const panelX = panelsLeft + panel.x;
        return x >= panelX - Config.border.rounding && x <= panelX + panel.width + Config.border.rounding;
    }

    function inLeftPanel(panel: Item, x: real, y: real): bool {
        return x < panelsLeft + panel.x + panel.width && withinPanelHeight(panel, x, y);
    }

    function inRightPanel(panel: Item, x: real, y: real): bool {
        const edge = width - rightInset;
        // With the bar on the right, hovering the bar must not open closed (zero width) panels
        return x > Math.min(edge - Config.border.minThickness, panelsLeft + panel.x) && (!onRight || x <= edge || panel.width > 0) && withinPanelHeight(panel, x, y);
    }

    function inTopPanel(panel: Item, x: real, y: real): bool {
        const panelHeight = panel.height * (1 - (panel.offsetScale ?? 0)); // qmllint disable missing-property
        return y < Math.max(Config.border.minThickness, Config.border.thickness + panelHeight) && withinPanelWidth(panel, x, y);
    }

    function inBottomPanel(panel: Item, x: real, y: real, isCorner = false): bool {
        const panelHeight = panel.height * (1 - (panel.offsetScale ?? 0)); // qmllint disable missing-property
        // With a bottom bar, closed panels trigger from a strip just above it, not from the bar itself
        const closed = onBottom && panelHeight <= 0;
        if (closed && inBar(x, y))
            return false;
        const base = onBottom ? bar.implicitHeight + (closed ? Config.border.minThickness : 0) : Config.border.thickness;
        return y > height - Math.max(Config.border.minThickness, base + panelHeight) - (isCorner ? Config.border.rounding : 0) && withinPanelWidth(panel, x, y);
    }

    function onWheel(event: WheelEvent): void {
        if (fullscreen)
            return;
        if (inBar(event.x, event.y)) {
            bar.handleWheel(onBottom ? event.x : event.y, event.angleDelta);
        }
    }

    anchors.fill: parent
    acceptedButtons: fullscreen ? Qt.NoButton : Qt.AllButtons
    hoverEnabled: true

    onPressed: event => {
        dragStart = Qt.point(event.x, event.y);
        if (popouts.hasCurrent && popouts.currentName === "activewindow" && popouts.appPopoutMode === "menu" && !inBar(event.x, event.y) && !inPopout(event.x, event.y)) {
            popouts.hasCurrent = false;
            popouts.appPopoutMode = "preview";
        }
    }
    onContainsMouseChanged: {
        if (!containsMouse) {
            // Only hide if not activated by shortcut
            if (!osdShortcutActive) {
                screenState.osd = false;
                root.panels.osd.hovered = false;
            }

            if (!dashboardShortcutActive)
                screenState.dashboard = false;

            if (!utilitiesShortcutActive)
                screenState.utilities = false;

            if ((!popouts.currentName.startsWith("traymenu") || ((popouts.current as StackView)?.depth ?? 0) <= 1) && !(popouts.currentName === "activewindow" && popouts.appPopoutMode === "menu")) {
                popouts.hasCurrent = false;
                bar.closeTray();
            }

            if (Config.bar.showOnHover)
                bar.isHovered = false;

            if (Config.sidebar.showOnHover && !sidebarShortcutActive)
                screenState.sidebar = false;
        }
    }

    onPositionChanged: event => {
        if (popouts.isDetached)
            return;

        const x = event.x;
        const y = event.y;
        const dragX = x - dragStart.x;
        const dragY = y - dragStart.y;

        if (fullscreen) {
            root.panels.osd.hovered = inRightPanel(panels.osdWrapper, x, y);
            return;
        }

        // Show bar in non-exclusive mode on hover
        if (!screenState.bar && Config.bar.showOnHover && nearBarEdge(x, y))
            bar.isHovered = true;

        // Show/hide bar on drag
        if (pressed && nearBarEdge(dragStart.x, dragStart.y)) {
            const inward = onBottom ? -dragY : onRight ? -dragX : dragX;
            if (inward > Config.bar.dragThreshold)
                screenState.bar = true;
            else if (inward < -Config.bar.dragThreshold)
                screenState.bar = false;
        }

        if (panels.sidebar.offsetScale === 1) {
            // Show osd on hover
            const inOsdArea = inRightPanel(panels.osdWrapper, x, y);
            const showOsd = inOsdArea && (Config.osd.showOnHover || screenState.osd);

            // Always update visibility based on hover if not in shortcut mode
            if (!osdShortcutActive) {
                screenState.osd = showOsd;
                root.panels.osd.hovered = showOsd;
            } else if (inOsdArea) {
                // If hovering over OSD area while in shortcut mode, transition to hover control
                osdShortcutActive = false;
                root.panels.osd.hovered = true;
            }

            const showSidebar = pressed && inSidebarTrigger(dragStart.x);

            // Show sidebar on hover (top-right corner, disabled in bottom mode where quick settings icon triggers it)
            if (!onBottom && Config.sidebar.showOnHover && Config.sidebar.enabled) {
                const sidebarTriggerY = Math.max(Config.sidebar.minHoverThreshold, panels.notifications.y + panels.notifications.height + borderThickness);
                const showSidebarHover = inSidebarTrigger(x) && y <= sidebarTriggerY;
                if (showSidebarHover && !screenState.sidebar)
                    screenState.sidebar = true;
            }

            // Show/hide session on drag
            if (pressed && inRightPanel(panels.sessionWrapper, dragStart.x, dragStart.y) && withinPanelHeight(panels.sessionWrapper, x, y)) {
                if (dragX < -Config.session.dragThreshold)
                    screenState.session = true;
                else if (dragX > Config.session.dragThreshold)
                    screenState.session = false;

                // Show sidebar on drag if in session area and session is nearly fully visible
                if (showSidebar && panels.session.offsetScale <= 0 && dragX < -Config.sidebar.dragThreshold)
                    screenState.sidebar = true;
            } else if (showSidebar && dragX < -Config.sidebar.dragThreshold) {
                // Show sidebar on drag if not in session area
                screenState.sidebar = true;
            }
        } else {
            const outOfSidebar = x < width - rightInset - panels.sidebar.width * (1 - panels.sidebar.offsetScale);
            // Show osd on hover
            const inOsdArea = outOfSidebar && inRightPanel(panels.osdWrapper, x, y);
            const showOsd = inOsdArea && (Config.osd.showOnHover || screenState.osd);

            // Always update visibility based on hover if not in shortcut mode
            if (!osdShortcutActive) {
                screenState.osd = showOsd;
                root.panels.osd.hovered = showOsd;
            } else if (inOsdArea) {
                // If hovering over OSD area while in shortcut mode, transition to hover control
                osdShortcutActive = false;
                root.panels.osd.hovered = true;
            }

            // Show/hide session on drag
            if (pressed && outOfSidebar && inRightPanel(panels.sessionWrapper, dragStart.x, dragStart.y) && withinPanelHeight(panels.sessionWrapper, x, y)) {
                if (dragX < -Config.session.dragThreshold)
                    screenState.session = true;
                else if (dragX > Config.session.dragThreshold)
                    screenState.session = false;
            }

            // Show/hide sidebar on hover (in bottom mode, opening is restricted to quick settings icon)
            if (Config.sidebar.showOnHover && Config.sidebar.enabled && !pressed) {
                const sidebarTriggerY = Math.max(Config.sidebar.minHoverThreshold, panels.notifications.y + panels.notifications.height + borderThickness);
                const showSidebarHover = !onBottom && inSidebarTrigger(x) && y <= sidebarTriggerY;
                const inSidebarArea = inRightPanel(panels.sidebar, x, y) || inRightPanel(panels.sessionWrapper, x, y) || inRightPanel(panels.utilities, x, y);
                const inQuickSettingsBar = onBottom && inBar(x, y);
                if (showSidebarHover && !screenState.sidebar) {
                    screenState.sidebar = true;
                } else if (!sidebarShortcutActive) {
                    if (!inSidebarArea && !inQuickSettingsBar)
                        screenState.sidebar = false;
                } else if (showSidebarHover) {
                    // If hovering over sidebar area while in shortcut mode, transition to hover control
                    sidebarShortcutActive = false;
                }
            }

            // Hide sidebar on drag
            if (pressed && inRightPanel(panels.sidebar, dragStart.x, 0) && dragX > Config.sidebar.dragThreshold)
                screenState.sidebar = false;
        }

        // Show launcher on hover, or show/hide on drag if hover is disabled
        if (Config.launcher.showOnHover) {
            if (!screenState.launcher && inBottomPanel(panels.launcher, x, y))
                screenState.launcher = true;
        } else if (pressed && inBottomPanel(panels.launcher, dragStart.x, dragStart.y) && withinPanelWidth(panels.launcher, x, y)) {
            if (dragY < -Config.launcher.dragThreshold)
                screenState.launcher = true;
            else if (dragY > Config.launcher.dragThreshold)
                screenState.launcher = false;
        }

        // Show dashboard on hover
        const showDashboard = Config.dashboard.showOnHover && inTopPanel(panels.dashboard, x, y);

        // Always update visibility based on hover if not in shortcut mode
        if (!dashboardShortcutActive) {
            screenState.dashboard = showDashboard;
        } else if (showDashboard) {
            // If hovering over dashboard area while in shortcut mode, transition to hover control
            dashboardShortcutActive = false;
        }

        // Show/hide dashboard on drag (for touchscreen devices)
        if (pressed && inTopPanel(panels.dashboard, dragStart.x, dragStart.y) && withinPanelWidth(panels.dashboard, x, y)) {
            if (dragY > Config.dashboard.dragThreshold)
                screenState.dashboard = true;
            else if (dragY < -Config.dashboard.dragThreshold)
                screenState.dashboard = false;
        }

        // Show utilities on hover (disabled in bottom mode where quick settings icon triggers it)
        const showUtilities = !onBottom && Config.utilities.showOnHover && inBottomPanel(panels.utilities, x, y, true);

        // Always update visibility based on hover if not in shortcut mode
        if (!utilitiesShortcutActive) {
            screenState.utilities = showUtilities;
        } else if (showUtilities) {
            // If hovering over utilities area while in shortcut mode, transition to hover control
            utilitiesShortcutActive = false;
        }

        // Show popouts on hover
        if (inBar(x, y)) {
            bar.checkPopout(onBottom ? x : y);
        } else if ((!popouts.currentName.startsWith("traymenu") || ((popouts.current as StackView)?.depth ?? 0) <= 1) && !(popouts.currentName === "activewindow" && popouts.appPopoutMode === "menu") && !inPopout(x, y)) {
            popouts.hasCurrent = false;
            bar.closeTray();
        }
    }

    // Monitor individual visibility changes
    Connections {
        function onLauncherChanged() {
            // If launcher is hidden, clear shortcut flags for dashboard and OSD
            if (!root.screenState.launcher) {
                root.dashboardShortcutActive = false;
                root.osdShortcutActive = false;
                root.utilitiesShortcutActive = false;
                root.sidebarShortcutActive = false;

                // Also hide dashboard and OSD if they're not being hovered
                const inDashboardArea = root.inTopPanel(root.panels.dashboard, root.mouseX, root.mouseY);
                const inOsdArea = root.inRightPanel(root.panels.osdWrapper, root.mouseX, root.mouseY);

                if (!inDashboardArea) {
                    root.screenState.dashboard = false;
                }
                if (!inOsdArea) {
                    root.screenState.osd = false;
                    root.panels.osd.hovered = false;
                }
            }
        }

        function onDashboardChanged() {
            if (root.screenState.dashboard) {
                // Dashboard became visible, immediately check if this should be shortcut mode
                const inDashboardArea = root.inTopPanel(root.panels.dashboard, root.mouseX, root.mouseY);
                if (!inDashboardArea) {
                    root.dashboardShortcutActive = true;
                }
            } else {
                // Dashboard hidden, clear shortcut flag
                root.dashboardShortcutActive = false;
            }
        }

        function onOsdChanged() {
            if (root.screenState.osd) {
                // OSD became visible, immediately check if this should be shortcut mode
                // If showOnHover is disabled, the OSD was opened by a non-hover trigger
                if (!root.Config.osd.showOnHover) {
                    root.osdShortcutActive = true;
                } else {
                    const inOsdArea = root.inRightPanel(root.panels.osdWrapper, root.mouseX, root.mouseY);
                    if (!inOsdArea) {
                        root.osdShortcutActive = true;
                    }
                }
            } else {
                // OSD hidden, clear shortcut flag
                root.osdShortcutActive = false;
            }
        }

        function onUtilitiesChanged() {
            if (root.screenState.utilities) {
                // Utilities became visible, immediately check if this should be shortcut mode
                const inUtilitiesArea = root.inBottomPanel(root.panels.utilities, root.mouseX, root.mouseY, true);
                if (!root.Config.utilities.showOnHover || !inUtilitiesArea) {
                    root.utilitiesShortcutActive = true;
                }
            } else {
                // Utilities hidden, clear shortcut flag
                root.utilitiesShortcutActive = false;
            }
        }

        function onSidebarChanged() {
            if (root.screenState.sidebar) {
                // Sidebar became visible, immediately check if this should be shortcut mode
                // Hovering the quick settings icon in bottom mode opens in hover mode, not shortcut mode
                const inSidebarArea = root.inRightPanel(root.panels.sidebar, root.mouseX, root.mouseY)
                    || root.inRightPanel(root.panels.sessionWrapper, root.mouseX, root.mouseY)
                    || root.inRightPanel(root.panels.utilities, root.mouseX, root.mouseY)
                    || (root.onBottom && root.inBar(root.mouseX, root.mouseY));
                if (!inSidebarArea)
                    root.sidebarShortcutActive = true;
            } else {
                // Sidebar hidden, clear shortcut flag
                root.sidebarShortcutActive = false;
            }
        }

        target: root.screenState
    }
}

pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

// Single notification server shared by every screen's notification panel.
// Owning org.freedesktop.Notifications here means no external daemon is needed.
Singleton {
    id: root

    readonly property alias server: notifServer

    // Bumped whenever the tracked list or arrival metadata changes so the
    // items binding below is re-evaluated.
    property int revision: 0
    property var arrivalTimes: ({})
    property var readIds: ({})
    property var iconPaths: ({})
    property var iconQueue: []
    property var resolvingIcon: null

    // Newest first. Each entry keeps the Notification object plus arrival time.
    readonly property var items: {
        revision;
        const vals = notifServer.trackedNotifications.values;
        const out = [];
        for (let i = vals.length - 1; i >= 0; --i) {
            out.push({
                notification: vals[i],
                receivedAt: root.arrivalTimes[vals[i].id] || 0,
                read: !!root.readIds[vals[i].id]
            });
        }
        return out;
    }

    readonly property int count: items.length
    readonly property int unreadCount: {
        revision;
        let n = 0;
        for (let i = 0; i < items.length; ++i) {
            if (!items[i].read) ++n;
        }
        return n;
    }

    NotificationServer {
        id: notifServer

        keepOnReload: true
        persistenceSupported: true
        bodySupported: true
        bodyMarkupSupported: false
        actionsSupported: true
        actionIconsSupported: false
        imageSupported: false
        inlineReplySupported: false

        onNotification: function(notification) {
            root.arrivalTimes[notification.id] = Date.now();
            notification.tracked = true;
            root.queueIcon(notification);
            root.revision++;
        }
    }

    // Resolve icon names asynchronously; Qt's own theme lookup often misses
    // icons that live only in Adwaita/AdwaitaLegacy on this system.
    Process {
        id: iconProcess
        command: ["/home/oreo/.local/bin/resolve-theme-icon", ""]

        stdout: StdioCollector {
            id: iconOutput
            waitForEnd: true
        }

        onExited: function(exitCode) {
            const job = root.resolvingIcon;
            if (job) {
                const path = (iconOutput.text || "").trim();
                if (path !== "") {
                    root.iconPaths[job.id] = path;
                    root.revision++;
                }
            }
            root.resolvingIcon = null;
            root.startNextIcon();
        }
    }

    function iconName(notification) {
        if (!notification) return "";
        if (notification.appIcon) return notification.appIcon;
        const image = notification.image || "";
        if (image.startsWith("image://icon/")) {
            return image.substring("image://icon/".length);
        }
        return "";
    }

    function queueIcon(notification) {
        const name = root.iconName(notification);
        if (name === "") return;
        // Absolute paths are usable directly; iconSource() handles them.
        if (name.startsWith("/") || name.startsWith("file://")) return;
        root.iconQueue.push({ id: notification.id, name: name });
        if (!iconProcess.running) root.startNextIcon();
    }

    function startNextIcon() {
        if (root.iconQueue.length === 0) return;
        const job = root.iconQueue.shift();
        root.resolvingIcon = job;
        iconProcess.command = ["/home/oreo/.local/bin/resolve-theme-icon", job.name];
        iconProcess.running = true;
    }

    function clearAll() {
        const vals = notifServer.trackedNotifications.values.slice();
        for (let i = 0; i < vals.length; ++i) {
            vals[i].dismiss();
        }
        root.revision++;
    }

    function dismiss(notification) {
        if (notification) {
            notification.dismiss();
            root.revision++;
        }
    }

    function markRead(notification) {
        if (!notification) return;
        root.readIds[notification.id] = true;
        root.revision++;
    }

    function markAllRead() {
        const vals = notifServer.trackedNotifications.values;
        for (let i = 0; i < vals.length; ++i) {
            root.readIds[vals[i].id] = true;
        }
        root.revision++;
    }

    function iconSource(notification) {
        if (!notification) return "";
        // Depend on revision so the Image updates after async icon resolution.
        revision;

        const resolved = root.iconPaths[notification.id];
        if (resolved) return resolved;

        // Real apps normally set appIcon; libnotify's notify-send puts the
        // icon name in the image-path hint instead, exposed as `image`.
        const candidates = [notification.appIcon, notification.image];
        for (let i = 0; i < candidates.length; ++i) {
            const ic = candidates[i] || "";
            if (ic === "") continue;
            if (ic.startsWith("/")) return ic;
            if (Quickshell.hasThemeIcon(ic)) return Quickshell.iconPath(ic);
        }
        return "";
    }

    // Clicking a notification: mark it read, then invoke its default action or
    // open the owning application. The entry stays in the history until the
    // user dismisses it or presses "Clear all".
    function activate(notification) {
        if (!notification) return;

        markRead(notification);

        const actions = notification.actions || [];
        for (let i = 0; i < actions.length; ++i) {
            if (actions[i].identifier === "default") {
                actions[i].invoke();
                return;
            }
        }

        if (notification.desktopEntry && notification.desktopEntry.length > 0) {
            Quickshell.execDetached(["gtk-launch", notification.desktopEntry]);
        }
    }
}

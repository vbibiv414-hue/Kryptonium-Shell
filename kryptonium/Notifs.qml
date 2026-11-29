pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

Singleton {
    id: root

    readonly property var cfg: Config.notifCfg
    readonly property var tracked: server.trackedNotifications
    readonly property var toasts: toastModel
    readonly property bool dnd: cfg.dnd
    readonly property int count: tracked.values.length

    function find(id) {
        const l = tracked.values
        for (let i = 0; i < l.length; i++) if (l[i].id === id) return l[i]
        return null
    }

    function hideToast(id) {
        for (let i = 0; i < toastModel.count; i++) {
            if (toastModel.get(i).nid === id) { toastModel.remove(i); return }
        }
    }

    function dismiss(id) {
        const n = find(id)
        hideToast(id)
        if (n) n.dismiss()
    }

    function invoke(id, action) {
        const n = find(id)
        if (n) {
            for (let i = 0; i < n.actions.length; i++) {
                if (n.actions[i].identifier === action) { n.actions[i].invoke(); break }
            }
        }
        hideToast(id)
    }

    function clearAll() {
        toastModel.clear()
        const l = tracked.values.slice()
        for (let i = 0; i < l.length; i++) l[i].dismiss()
    }

    function setDnd(v) { Config.setNotif("dnd", v) }

    function addToast(n) {
        if (!cfg.toasts) return
        const muted = String(cfg.muted || "").toLowerCase().split(",").map(x => x.trim()).filter(x => x !== "")
        if (muted.indexOf(String(n.appName).toLowerCase()) >= 0) return
        if (dnd && n.urgency !== NotificationUrgency.Critical) return
        hideToast(n.id)
        const acts = []
        if (cfg.actions) {
            for (let i = 0; i < n.actions.length; i++) acts.push({ id: n.actions[i].identifier, text: n.actions[i].text })
        }
        const critical = n.urgency === NotificationUrgency.Critical
        const low = n.urgency === NotificationUrgency.Low
        const secs = n.expireTimeout > 0 ? n.expireTimeout : cfg.timeout
        toastModel.insert(0, {
            nid: n.id,
            app: n.appName,
            appIcon: n.appIcon,
            summary: n.summary,
            body: n.body,
            image: n.image,
            urg: critical ? 2 : (low ? 0 : 1),
            acts: JSON.stringify(acts),
            dur: critical ? 0 : secs * 1000
        })
        while (toastModel.count > cfg.max) toastModel.remove(toastModel.count - 1)
    }

    ListModel { id: toastModel }

    NotificationServer {
        id: server
        imageSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        actionsSupported: true
        persistenceSupported: true
        onNotification: n => {
            n.tracked = true
            root.addToast(n)
        }
    }
}

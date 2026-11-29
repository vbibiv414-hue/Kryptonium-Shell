import Quickshell
import Quickshell.Wayland
import QtQuick

Scope {
    WlSessionLock {
        locked: Lock.locked
        WlSessionLockSurface {
            color: "black"
            LockContent { anchors.fill: parent; screenName: screen ? screen.name : "" }
        }
    }
}

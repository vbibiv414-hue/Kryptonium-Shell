pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam
import QtQuick

Singleton {
    id: root
    property bool locked: false
    property bool testMode: false
    property int testLeft: 0
    property string buffer: ""
    property bool busy: false
    property string error: ""
    property bool unlocking: false

    property string shot: ""
    property bool pendingTest: false

    function lock(test) {
        buffer = ""; error = ""; busy = false
        pendingTest = !!test
        if (Config.lockCfg.layout === "floating" && Config.lockCfg.shotBg) {
            const base = (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/kryptonium-lock-" + Date.now() + "-"
            let cmd = ""
            for (const s of Quickshell.screens)
                cmd += "grim -o '" + s.name + "' '" + base + s.name + ".png' & "
            shotProc.target = base
            shotProc.command = ["sh", "-c", cmd + "wait"]
            shotProc.running = true
            shotGuard.restart()
        } else { shot = ""; doLock() }
    }
    function doLock() {
        shotGuard.stop()
        testMode = pendingTest
        testLeft = 15
        locked = true
    }
    Process {
        id: shotProc
        property string target: ""
        onExited: code => { root.shot = target; if (!root.locked) root.doLock() }
    }
    Timer { id: shotGuard; interval: 2500; onTriggered: { if (!root.locked) root.doLock() } }
    function unlock() {
        unlocking = false
        locked = false; testMode = false; buffer = ""; busy = false; error = ""
    }
    function succeed() {
        if (Config.lockCfg.unlockFx === "none") { unlock(); return }
        unlocking = true
        unlockTimer.restart()
    }
    Timer { id: unlockTimer; interval: 420; onTriggered: root.unlock() }
    function submit() {
        if (busy || buffer === "") return
        busy = true
        error = ""
        pam.start()
    }

    PamContext {
        id: pam
        configDirectory: Quickshell.shellPath("pam")
        config: "password.conf"
        onPamMessage: { if (responseRequired) respond(root.buffer) }
        onCompleted: result => {
            if (result === PamResult.Success) root.succeed()
            else { root.error = "Wrong password"; root.buffer = ""; root.busy = false }
        }
        onError: { root.error = "Authentication error"; root.busy = false }
    }

    Timer {
        interval: 1000
        running: root.locked && root.testMode
        repeat: true
        onTriggered: {
            root.testLeft -= 1
            if (root.testLeft <= 0) root.unlock()
        }
    }
}

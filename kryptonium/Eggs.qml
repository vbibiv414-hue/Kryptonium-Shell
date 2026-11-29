pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property var found: []
    readonly property int count: list.filter(x => found.indexOf(x.id) >= 0).length
    readonly property var list: [
        { id: "tux", title: "Hidden Tux", hint: "tux" },
        { id: "neo", title: "Matrix Mode", hint: "neo" },
        { id: "meow", title: "Cat Mode", hint: "meow" },
        { id: "tuxpong", title: "Tux Pong", hint: "tuxpong" },
        { id: "kryptodev", title: "Developer Mode", hint: "kryptodev" },
        { id: "rmrf", title: "TTY Prank", hint: "TTY" },
        { id: "trollme", title: "Super Troll", hint: "TTY" },
        { id: "sleep", title: "Tux Sleep Reminder", hint: "" },
        { id: "xyzzy", title: "Secret Command", hint: "xyzzy" },
        { id: "tuxroom", title: "The Hidden Room", hint: "tuxroom" }
    ]

    function has(n) { return found.indexOf(n) >= 0 }

    FileView {
        path: Quickshell.env("HOME") + "/.local/state/kryptonium/eggs.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try { root.found = JSON.parse(text()) } catch (e) { root.found = [] }
        }
    }
}

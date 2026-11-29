pragma Singleton
import QtQuick
import Quickshell

Singleton {

    property bool launcherOpen: false
    property string searchText: ""
    property var recentIds: []

    Settings {
        id: _settings
        property string recentIdsSerialized: "[]"
    }

    Component.onCompleted: {
        try {
            recentIds = JSON.parse(_settings.recentIdsSerialized)
        } catch (e) {
            recentIds = []
        }
    }

    function recordLaunch(id) {
        var list = recentIds.slice()
        var idx = list.indexOf(id)
        if (idx !== -1) list.splice(idx, 1)
        list.unshift(id)
        if (list.length > 12) list = list.slice(0, 12)
        recentIds = list
        _settings.recentIdsSerialized = JSON.stringify(list)
    }

    function open() {
        searchText = ""
        launcherOpen = true
    }

    function close() {
        launcherOpen = false
    }

    function toggle() {
        if (launcherOpen) close()
        else open()
    }
}

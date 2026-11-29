pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {

    FileView { id: osr; path: "/etc/os-release"; blockLoading: true; printErrors: false }

    readonly property string text: osr.text()
    function field(k) {
        const m = text.match(new RegExp("^" + k + "=\"?([^\"\\n]*)\"?", "m"))
        return m ? m[1] : ""
    }
    readonly property string id: field("ID").toLowerCase()
    readonly property string idLike: field("ID_LIKE").toLowerCase()
    readonly property string name: field("PRETTY_NAME") || field("NAME") || "Linux"

    readonly property var glyphs: ({
        "arch": "\uf303", "artix": "\uf31f", "debian": "\uf306", "ubuntu": "\uf31b", "fedora": "\uf30a",
        "manjaro": "\uf312", "endeavouros": "\uf322", "gentoo": "\uf30d", "nixos": "\uf313",
        "opensuse": "\uf314", "opensuse-tumbleweed": "\uf314", "opensuse-leap": "\uf314", "void": "\uf32e",
        "alpine": "\uf300", "linuxmint": "\uf30e", "pop": "\uf32a", "kali": "\uf327", "rocky": "\uf32b",
        "almalinux": "\uf31d", "centos": "\uf304", "raspbian": "\uf315", "zorin": "\uf32f", "garuda": "\uf337",
        "elementary": "\uf309", "slackware": "\uf318", "rhel": "\uf316", "mageia": "\uf310", "freebsd": "\uf30c"
    })
    readonly property string glyph: {
        if (glyphs[id]) return glyphs[id]
        const parts = idLike.split(/\s+/)
        for (let i = 0; i < parts.length; i++) if (glyphs[parts[i]]) return glyphs[parts[i]]
        return "\uf17c"
    }
}

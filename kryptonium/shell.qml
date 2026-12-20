import Quickshell
import Quickshell.Io
import QtQuick
import Quickshell.Wayland

ShellRoot {
    property bool powerMenuOpen: false
    property bool controlCenterOpen: false
    property bool wallpaperPanelOpen: false
    property bool settingsOpen: false
    property string controlPanelTab: ""
    readonly property bool fxLoaded: Effects.loaded

    LazyLoader { active: Compositor.name === "hyprland"; HyprBackend {} }
    LazyLoader { active: Compositor.name === "niri"; NiriBackend {} }
    LazyLoader { active: Compositor.name === "mango"; MangoBackend {} }

    EggIdle {}
    WallpaperLayer {}
    BackdropLayer {}

    Variants {
        model: Config.barVariant === "dynamic" ? [] : Quickshell.screens
        Bar {
            onWallpaperRequested: wallpaperPanelOpen = true
            onSettingsToggled: settingsOpen = !settingsOpen
            onPowerRequested: {
                controlPanelTab = ""
                controlCenterOpen = true
            }
        }
    }
    Variants {
        model: Config.barVariant === "dynamic" ? Quickshell.screens : []
        DynamicIsland {
            onLauncherRequested: AppLauncherState.toggle()
            onWallpaperRequested: wallpaperPanelOpen = true
            onSettingsRequested: settingsOpen = !settingsOpen
            onControlRequested: { controlPanelTab = ""; controlCenterOpen = true }
        }
    }
    AppLauncher {
    }

    DesktopWidgets {}
    Connections {
        target: ContextMenu
        function onTriggered(id) {
            if (id === "wallpaper") wallpaperPanelOpen = true
            else if (id === "settings") settingsOpen = true
            else if (id === "launcher") AppLauncherState.toggle()
            else if (id === "lock") Compositor.lock()
            else if (id === "clipboard") Tools.toggleClip(ContextMenu.mx, ContextMenu.my, ContextMenu.scr)
            else if (id === "nightlight") Tools.setNight(!Tools.nightOn)
        }
    }
    LockScreen {}
    OSD {}
    CornerDock {}
    ToolsLayer {}
    BatteryWatch {}
    HotCorners {}
    SwitcherLayer {}
    LockWarn {}
    PrivacyDot {}
    NotifToasts {}
    PolkitPrompt {}
    Welcome {
        id: welcome
        onSettingsRequested: settingsOpen = true
    }
    FrameLayer {}

    ControlPanel {
        ControlHotspot { panel: controlPanel }
        id: controlPanel
        panelOpen: controlCenterOpen
        requestedTab: controlPanelTab
        onCloseRequested: controlCenterOpen = false
        onOpenRequested: controlCenterOpen = true
        onSettingsRequested: { controlCenterOpen = false; settingsOpen = true }
    }
    WallpaperPanel {
        panelOpen: wallpaperPanelOpen
        onCloseRequested: wallpaperPanelOpen = false
    }
    LazyLoader {
        active: Config.dockEnabled
        Dock {}
    }
    LazyLoader {
        active: settingsOpen
        SettingsWindow {
            onVisibleChanged: if (!visible) settingsOpen = false
        }
    }

    IpcHandler {
        target: "settings"
        function toggle(): void { settingsOpen = !settingsOpen }
    }
    IpcHandler {
        target: "launcher"
        function toggle(): void { AppLauncherState.toggle() }
        function open(): void { AppLauncherState.open() }
        function close(): void { AppLauncherState.close() }
    }
    IpcHandler {
        target: "controlpanel"
        function toggle(): void {
            controlPanelTab = ""
            controlCenterOpen = !controlCenterOpen
        }
    }
    IdleMonitor {
        readonly property int secs: Number(Config.styleCfg.idleLock !== undefined ? Config.styleCfg.idleLock : 30)
        enabled: secs > 0 && !Lock.locked
        timeout: Math.max(secs, 1)
        onIsIdleChanged: if (isIdle) Lock.lock(false)
    }
    IdleMonitor {
        readonly property int mins: Number(Config.lockCfg.screenOff || 0)
        readonly property string offCmd: "if command -v wlopm >/dev/null; then wlopm --off '*'; elif [ \"$1\" = niri ]; then niri msg action power-off-monitors; elif [ \"$1\" = hyprland ]; then hyprctl dispatch dpms off; fi"
        readonly property string onCmd: "if command -v wlopm >/dev/null; then wlopm --on '*'; elif [ \"$1\" = niri ]; then niri msg action power-on-monitors; elif [ \"$1\" = hyprland ]; then hyprctl dispatch dpms on; fi"
        enabled: mins > 0
        timeout: Math.max(mins * 60, 1)
        onIsIdleChanged: Quickshell.execDetached(["sh", "-c", isIdle ? offCmd : onCmd, "sh", Compositor.name])
    }
    IpcHandler {
        target: "lock"
        function lock(): void { Lock.lock(false) }
        function test(): void { Lock.lock(true) }
    }
    IpcHandler {
        target: "wallpaper"
        function toggle(): void { wallpaperPanelOpen = !wallpaperPanelOpen }
        function next(): void { Wallpaper.step(0) }
        function prev(): void { Wallpaper.step(1) }
        function random(): void { Wallpaper.step(2) }
    }
    IpcHandler {
        target: "welcome"
        function open(): void { welcome.open() }
        function reset(): void { Config.setWelcomeDone(false); welcome.open() }
    }
}

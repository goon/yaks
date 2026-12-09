import QtQuick
//@ pragma UseQApplication
import Quickshell
import Quickshell.Io
import qs

ShellRoot {
    property var _display: Display
    property var _peripherals: Peripherals
    property var _notifications: Notifications
    property var _equalizer: Equalizer

    objectName: "shellRoot"

    FontLoader {
        source: Qt.resolvedUrl("assets/fonts/lucide.ttf")
    }

    IpcHandler {
        function toggle() { Modules.toggleModule("launcher"); }
        target: "launcher"
    }

    IpcHandler {
        function toggle() { Modules.toggleSettings(); }
        target: "settings"
    }

    IpcHandler {
        function toggle() { Modules.toggleModule("network"); }
        target: "network"
    }

    IpcHandler {
        function toggle() { Modules.toggleModule("bluetooth"); }
        target: "bluetooth"
    }

    IpcHandler {
        function toggle() { Modules.toggleModule("wallpaper"); }
        target: "wallpaper"
    }

    IpcHandler {
        function toggle() { Modules.toggleModule("equalizer"); }
        target: "equalizer"
    }

    IpcHandler {
        function reload(hard: bool): void { Quickshell.reload(hard); }
        target: "shell"
    }

    IpcHandler {
        function apply(path: string): void { Wallpaper.setWallpaper(path); }
        target: "transition"
    }

    WallpaperTransition {}

    Capture {
        id: capture
    }

    IpcHandler {
        function toggle() { capture.toggleShot(); }
        function window() { capture.begin(); }
        target: "screenshot"
    }

    IpcHandler {
        function toggle() { capture.toggleRecord(); }
        function stop() { capture.stopRecording(); }
        target: "recording"
    }

    Instantiator {
        model: Quickshell.screens

        WallpaperBackground {
            screen: modelData
        }
    }

    Instantiator {
        model: Quickshell.screens

        Capsule {
            screen: modelData
        }
    }
}

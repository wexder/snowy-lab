//@ pragma UseQApplication

import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick
import qs.config
import qs.services
import qs.modules.bar
import qs.modules.osd
import qs.modules.launcher
import qs.modules.clipboard
import qs.modules.otp
import qs.modules.controlcenter
import qs.modules.notifications

ShellRoot {
    id: root

    // Always present.
    Bar {}
    Osd {}
    NotificationPopups {}

    // Panels are built in the background once the shell is up, then kept:
    // each one hides itself while closed (OverlayPanel), so opening it is
    // instant and its close animation gets to play. Loading them on demand
    // meant compiling and building the whole panel on every open, and
    // destroying it on every close.
    LazyLoader {
        loading: true
        Launcher {}
    }

    LazyLoader {
        loading: true
        ClipboardPanel {}
    }

    LazyLoader {
        loading: true
        OtpPanel {}
    }

    LazyLoader {
        loading: true
        ControlCenter {}
    }

    LazyLoader {
        loading: true
        NotificationCenter {}
    }

    LazyLoader {
        loading: true
        CalendarPanel {}
    }

    // ── IPC ──
    // Drive the shell from Hyprland keybinds:
    //   qs ipc call panels toggle launcher
    //   qs ipc call audio raise
    IpcHandler {
        target: "panels"

        function toggle(name: string): void {
            Panels.toggle(name);
        }

        function open(name: string): void {
            Panels.open(name);
        }

        function close(): void {
            Panels.closeAll();
        }
    }

    IpcHandler {
        target: "audio"

        function raise(): void {
            Audio.addVolume(0.05);
        }

        function lower(): void {
            Audio.addVolume(-0.05);
        }

        function mute(): void {
            Audio.toggleMute();
        }

        function micMute(): void {
            Audio.toggleMicMute();
        }
    }

    IpcHandler {
        target: "brightness"

        function raise(): void {
            Brightness.addValue(0.05);
        }

        function lower(): void {
            Brightness.addValue(-0.05);
        }
    }

    // Media keys come through here rather than playerctl, so they control the
    // player the bar shows. playerctl without playerctld picks the first
    // player on the bus, which can be the headphones' mpris-proxy entry.
    IpcHandler {
        target: "media"

        function playPause(): void {
            Media.playPause();
        }

        function next(): void {
            Media.next();
        }

        function previous(): void {
            Media.previous();
        }
    }

    IpcHandler {
        target: "notifications"

        function clear(): void {
            Notifs.clear();
        }

        function dnd(): void {
            Notifs.toggleDnd();
        }
    }

    // Global shortcuts registered with the compositor, so the same actions work
    // without shelling out to `qs ipc`.
    GlobalShortcut {
        name: "launcher"
        description: "Toggle the application launcher"
        onPressed: Panels.toggle("launcher")
    }

    GlobalShortcut {
        name: "clipboard"
        description: "Toggle clipboard history"
        onPressed: Panels.toggle("clipboard")
    }

    GlobalShortcut {
        name: "controlCenter"
        description: "Toggle the control centre"
        onPressed: Panels.toggle("controlCenter")
    }

    GlobalShortcut {
        name: "notificationCenter"
        description: "Toggle the notification centre"
        onPressed: Panels.toggle("notificationCenter")
    }
}

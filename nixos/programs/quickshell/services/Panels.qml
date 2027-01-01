pragma Singleton

import Quickshell
import QtQuick

// Which overlay panels are open. Bar widgets and IPC both flip these flags, and
// each panel shows or hides itself off them. The panels are built once, in the
// background at startup (shell.qml), and kept.
Singleton {
    id: root

    property bool launcher: false
    property bool clipboard: false
    property bool otp: false
    property bool controlCenter: false
    property bool notificationCenter: false
    property bool calendar: false

    readonly property list<string> names: ["launcher", "clipboard", "otp", "controlCenter", "notificationCenter", "calendar"]
    readonly property bool anyOpen: launcher || clipboard || otp || controlCenter || notificationCenter || calendar

    // Only one panel is open at a time; opening one closes the rest.
    function open(name: string): void {
        for (const other of root.names)
            root[other] = other === name;
    }

    function close(name: string): void {
        root[name] = false;
    }

    function toggle(name: string): void {
        if (root[name])
            root.close(name);
        else
            root.open(name);
    }

    function closeAll(): void {
        for (const name of root.names)
            root[name] = false;
    }
}

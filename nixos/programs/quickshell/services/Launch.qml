pragma Singleton

import Quickshell
import QtQuick

// Starts applications so they outlive the shell.
//
// The shell runs as a systemd user service, and everything it starts lands in
// that service's cgroup, which systemd kills whole when the service stops or
// restarts. `systemd-run --scope` moves each app into a scope of its own
// first, the way a keybind launch already sits outside the shell.
//
// Short-lived helpers (hyprctl, systemctl, kanshictl) don't need this and can
// keep using Quickshell.execDetached.
Singleton {
    id: root

    // `workingDirectory` is optional, so it is left untyped: a typed string
    // parameter would turn a missing one into "undefined".
    function app(command, workingDirectory): void {
        const argv = Array.from(command ?? []);
        if (argv.length === 0)
            return;
        const context = {
            command: ["systemd-run", "--user", "--scope", "--collect", "--quiet", "--", ...argv]
        };
        if (workingDirectory)
            context.workingDirectory = workingDirectory;
        Quickshell.execDetached(context);
    }

    // A desktop entry, as DesktopEntry.execute() would run it.
    function entry(desktopEntry: var): void {
        app(desktopEntry.command, desktopEntry.workingDirectory);
    }
}

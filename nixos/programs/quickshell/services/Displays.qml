pragma Singleton

import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick
import qs.config

// kanshi display profiles that fit the monitors plugged in right now, and
// switching between them.
//
// The profiles come from nix (services.kanshi.settings, via generated.json),
// since kanshictl cannot list them. A profile is available when its outputs
// pair up one-to-one with the connected monitors, which is the same rule
// kanshi uses to pick one. Disabled monitors still count as connected.
Singleton {
    id: root

    // [{ name, outputs: [{ criteria, status }] }]
    readonly property var profiles: Config.data.displayProfiles ?? []

    // From `hyprctl monitors all -j`: every connected head, disabled or not.
    property var monitors: []

    readonly property var available: profiles.filter(profile => matchOutputs(profile.outputs) !== null)

    // kanshi has no way to report its current profile, so it is read off the
    // monitors: the available profile whose enabled/disabled outputs agree
    // with what is actually on.
    readonly property string current: {
        for (const profile of available) {
            const pairs = matchOutputs(profile.outputs);
            if (pairs.every(([output, monitor]) => (output.status === "disable") === !!monitor.disabled))
                return profile.name;
        }
        return "";
    }

    function apply(name: string): void {
        Quickshell.execDetached(["kanshictl", "switch", name]);
    }

    // kanshi's spelling of a monitor: "make model serial", with a missing
    // serial written as "Unknown".
    function descriptionOf(monitor: var): string {
        return `${monitor.make || "Unknown"} ${monitor.model || "Unknown"} ${monitor.serial || "Unknown"}`;
    }

    // kanshi criteria are a connector name, a description, or either as a
    // glob. Hyprland's own description is accepted too, since it drops the
    // "Unknown" serial.
    function matches(criteria: string, monitor: var): bool {
        const pattern = new RegExp("^" + criteria.replace(/[.+^${}()|[\]\\]/g, "\\$&").replace(/\*/g, ".*").replace(/\?/g, ".") + "$");
        return [monitor.name, descriptionOf(monitor), monitor.description].some(value => pattern.test(value ?? ""));
    }

    // Pairs each profile output with a distinct connected monitor, or returns
    // null when the profile does not fit. Backtracks, so a wildcard output
    // cannot steal the monitor a more specific one needed.
    function matchOutputs(outputs: var): var {
        if (!outputs || outputs.length !== monitors.length)
            return null;

        const used = new Set();
        const pairs = [];
        const assign = index => {
            if (index === outputs.length)
                return true;
            for (const monitor of monitors) {
                if (used.has(monitor.name) || !matches(outputs[index].criteria, monitor))
                    continue;
                used.add(monitor.name);
                pairs.push([outputs[index], monitor]);
                if (assign(index + 1))
                    return true;
                pairs.pop();
                used.delete(monitor.name);
            }
            return false;
        };
        return assign(0) ? pairs : null;
    }

    function refresh(): void {
        monitorsProc.running = true;
    }

    Component.onCompleted: refresh()

    // Plugging, unplugging and enabling or disabling a monitor all show up as
    // monitor events. A switch fires several in a row, so they are coalesced.
    Connections {
        target: Hyprland

        function onRawEvent(event: HyprlandEvent): void {
            if (event.name.startsWith("monitor"))
                refreshTimer.restart();
        }
    }

    Timer {
        id: refreshTimer
        interval: 300
        onTriggered: root.refresh()
    }

    Process {
        id: monitorsProc

        command: ["hyprctl", "monitors", "all", "-j"]

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.monitors = JSON.parse(text);
                } catch (e) {
                    console.warn("Displays: could not parse hyprctl output:", e);
                }
            }
        }
    }
}

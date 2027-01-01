pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// Night light, through hyprsunset's IPC (`hyprctl hyprsunset`).
//
// hyprsunset keeps running and follows the schedule in
// services.hyprsunset.settings; picking a level overrides it until the next
// profile starts. Off is 6500K at full gamma, the same as the day profile,
// rather than `identity`: identity leaves the reported temperature where it
// was, so it would still read as on. Hosts without hyprsunset running report
// unavailable, so the controls hide.
Singleton {
    id: root

    // "Evening" and "Night" match the scheduled profiles in
    // nixos/home/puffin.nix, so the scheduled level shows as selected.
    readonly property var levels: [
        { name: "off", label: "Off", icon: "󰖙", temperature: 6500, gamma: 100 },
        { name: "evening", label: "Evening", icon: "󰖛", temperature: 4800, gamma: 100 },
        { name: "night", label: "Night", icon: "󰖔", temperature: 3800, gamma: 90 },
        { name: "deep", label: "Deep", icon: "󰽥", temperature: 3000, gamma: 80 }
    ]

    property bool available: false
    property int temperature: 6500
    property int gamma: 100

    readonly property bool active: temperature < 6500 || gamma < 100
    // The level matching what is applied now, or "" for anything else.
    readonly property string current: {
        const level = levels.find(l => l.temperature === temperature && l.gamma === gamma);
        return level ? level.name : "";
    }

    function refresh(): void {
        if (!stateProc.running)
            stateProc.running = true;
    }

    function apply(name: string): void {
        const level = levels.find(l => l.name === name);
        if (!root.available || !level || setProc.running)
            return;
        // Set optimistically; the refresh after the commands settles it.
        root.temperature = level.temperature;
        root.gamma = level.gamma;
        setProc.command = ["sh", "-c", `hyprctl hyprsunset temperature ${level.temperature} && hyprctl hyprsunset gamma ${level.gamma}`];
        setProc.running = true;
    }

    // Off, or back to Night from any other level.
    function toggle(): void {
        apply(root.active ? "off" : "night");
    }

    Process {
        id: stateProc

        running: true
        // Prints the temperature and gamma, one per line; fails when
        // hyprsunset is not running.
        command: ["sh", "-c", "hyprctl hyprsunset temperature && echo && hyprctl hyprsunset gamma"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [temperature, gamma] = text.trim().split(/\s+/).map(Number);
                root.available = Number.isFinite(temperature) && Number.isFinite(gamma) && temperature > 0;
                if (root.available) {
                    root.temperature = temperature;
                    root.gamma = gamma;
                }
            }
        }
    }

    Process {
        id: setProc

        onExited: root.refresh()
    }
}

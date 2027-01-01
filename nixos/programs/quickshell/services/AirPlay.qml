pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// Screen mirroring to AirPlay receivers, through the doubletake daemon
// (`doubletake ctl`, which prints JSON).
//
// The daemon scans the network for as long as it runs, so it is not started
// at login: browsing receivers starts its user unit (nixos/programs/
// quickshell.nix), and it is stopped again once nobody is browsing and
// nothing is being mirrored. It lives outside the shell's service, so
// restarting the shell does not interrupt a stream.
Singleton {
    id: root

    // [{ ip, name, model, audioOnly }]
    property var devices: []
    // [{ ip, name, state, hasAudio, muted, credential }], where `state` is
    // "connecting", "pin_required" or "streaming", and `credential` is "pin"
    // or "password" while the receiver waits for one.
    property var streams: []

    // The daemon is answering.
    property bool running: false
    // The receiver list is on screen.
    property bool browsing: false
    property string error: ""

    readonly property bool streaming: streams.some(stream => stream.state === "streaming")
    readonly property bool busy: streams.length > 0
    // The receiver waiting for a PIN or password, if any.
    readonly property var pending: streams.find(stream => stream.credential !== "") ?? null
    readonly property string pendingIp: pending?.ip ?? ""

    readonly property string icon: streaming ? "󰄙" : "󰄘"
    readonly property string label: {
        if (pending)
            return pending.credential === "password" ? "Password required" : "PIN required";
        if (streaming) {
            const active = streams.filter(stream => stream.state === "streaming");
            return active.length === 1 ? active[0].name : `${active.length} receivers`;
        }
        if (busy)
            return `Connecting to ${streams[0].name}…`;
        if (browsing && devices.length === 0)
            return "Searching…";
        return "Not mirroring";
    }

    // Receivers with their stream, if any, attached: active ones first, then
    // by name. A receiver being mirrored to stays listed even if discovery
    // loses sight of it.
    readonly property var receivers: {
        const rows = devices.map(device => Object.assign({ stream: streams.find(stream => stream.ip === device.ip) ?? null }, device));
        for (const stream of streams) {
            if (!devices.some(device => device.ip === stream.ip))
                rows.push({ ip: stream.ip, name: stream.name, model: "", audioOnly: false, stream: stream });
        }
        return rows.sort((a, b) => (b.stream ? 1 : 0) - (a.stream ? 1 : 0) || a.name.localeCompare(b.name));
    }

    // A receiver started waiting for a PIN or password.
    signal credentialRequested

    // Keyed on the kind too: a receiver can want a PIN and then a password.
    readonly property string pendingKey: pending ? `${pending.ip} ${pending.credential}` : ""
    onPendingKeyChanged: if (pendingKey !== "")
        credentialRequested()

    function setBrowsing(value: bool): void {
        root.browsing = value;
        if (value && !root.running)
            startProc.running = true;
        else if (value)
            refresh();
    }

    // Returns once the daemon has accepted the request; pairing and the
    // portal's screen picker follow, and show up in `streams`.
    function connect(ip: string): void {
        root.error = "";
        ctl(["connect", ip]);
    }

    function submitCredential(value: string): void {
        if (root.pendingIp !== "" && value !== "")
            ctl(["connect", root.pendingIp, value]);
    }

    function disconnect(ip: string): void {
        ctl(["disconnect", ip]);
    }

    function disconnectAll(): void {
        ctl(["disconnect"]);
    }

    function setMuted(ip: string, muted: bool): void {
        ctl([muted ? "mute" : "unmute", ip]);
    }

    function refresh(): void {
        statusProc.running = true;
        if (root.browsing)
            devicesProc.running = true;
    }

    // ── Internals ──

    property var queue: []

    function ctl(args: var): void {
        root.queue = [...root.queue, args];
        next();
    }

    function next(): void {
        if (ctlProc.running || root.queue.length === 0)
            return;
        ctlProc.command = ["doubletake", "ctl", ...root.queue[0]];
        root.queue = root.queue.slice(1);
        ctlProc.running = true;
    }

    // Null when the daemon did not answer: ctl then prints nothing.
    function parse(text: string): var {
        try {
            return JSON.parse(text);
        } catch (e) {
            return null;
        }
    }

    // Reassigning an identical list would rebuild every row under the mouse.
    function update(property: string, value: var): void {
        if (JSON.stringify(root[property]) !== JSON.stringify(value))
            root[property] = value;
    }

    // The daemon starts its errors with the receiver's address.
    function named(message: string): string {
        const device = root.devices.find(device => message.startsWith(`${device.ip}: `));
        return device ? device.name + message.slice(device.ip.length) : message;
    }

    // Failures arrive seconds after the click, usually with the panel closed.
    function fail(message: string): void {
        if (message === root.error)
            return;
        root.error = message;
        if (message !== "" && !root.browsing)
            Quickshell.execDetached(["notify-send", "-a", "AirPlay", "-i", "video-display", "--", "Screen mirroring failed", message]);
    }

    Timer {
        interval: root.browsing || (root.busy && !root.streaming) ? 1000 : 3000
        repeat: true
        running: root.running || root.browsing
        onTriggered: root.refresh()
    }

    // Long enough for a connect request to show up as a stream.
    Timer {
        interval: 30000
        running: root.running && !root.browsing && !root.busy
        onTriggered: Quickshell.execDetached(["systemctl", "--user", "stop", "doubletake.service"])
    }

    Process {
        id: startProc

        command: ["systemctl", "--user", "start", "doubletake.service"]
        onExited: exitCode => {
            if (exitCode === 0)
                root.refresh();
            else
                root.fail("Could not start doubletake.service");
        }
    }

    // Also run once at startup, to pick up a stream that outlived the shell.
    Process {
        id: statusProc

        running: true
        command: ["doubletake", "ctl", "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                const response = root.parse(text);
                root.running = response !== null;
                root.update("streams", (response?.streams ?? []).map(stream => ({
                            ip: stream.device_ip,
                            name: stream.device || root.devices.find(device => device.ip === stream.device_ip)?.name || stream.device_ip,
                            state: stream.state,
                            hasAudio: stream.has_audio,
                            muted: stream.audio_muted,
                            credential: stream.credential_kind ?? ""
                        })));
                // The daemon repeats its last error until the next attempt.
                if (response?.error)
                    root.fail(root.named(response.error));
                else if (root.streaming)
                    root.error = "";
            }
        }
    }

    Process {
        id: devicesProc

        command: ["doubletake", "ctl", "devices"]
        stdout: StdioCollector {
            onStreamFinished: {
                const response = root.parse(text);
                if (!response)
                    return;
                root.update("devices", (response.devices ?? []).map(device => ({
                            ip: device.ip,
                            name: device.name || device.ip,
                            model: device.model ?? "",
                            audioOnly: device.audio_only ?? false
                        })));
            }
        }
    }

    Process {
        id: ctlProc

        stdout: StdioCollector {
            onStreamFinished: {
                const response = root.parse(text);
                if (!response)
                    root.fail("The doubletake daemon is not answering");
                else if (!response.ok && response.error)
                    root.fail(root.named(response.error));
            }
        }
        onExited: {
            root.refresh();
            root.next();
        }
    }
}

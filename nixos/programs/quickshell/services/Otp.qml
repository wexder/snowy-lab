pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// One-time codes from the YubiKey's OATH accounts, for the OTP panel.
// Backed by ykman.
//
// The key is found over USB first, then on any NFC reader pcscd knows about
// (ykman only looks at readers when told to, with --reader). The reader that
// answered is remembered so the code comes from the same place.
//
// The list is read when the panel opens, and with it the current code of
// every account the key computes without a touch. Picking one copies that
// code straight away while it still has a few seconds left in its 30 s
// window; otherwise (and for touch and HOTP accounts) the key is asked for a
// fresh one, which takes a second or so, longer over NFC. Codes are copied
// marked as sensitive, which keeps them out of cliphist.
//
// A password-protected key needs it remembered once, in a terminal:
// `ykman oath accounts list --remember` (add `--reader PICC` for NFC). ykman
// can't prompt from here.
Singleton {
    id: root

    // [{ id, issuer, account, touch, hotp, code }]. `id` is ykman's name for
    // the account, "Issuer:account" or just "account"; `code` is "" when the
    // key didn't compute one.
    property var accounts: []
    // When `accounts` was read, in ms since the epoch.
    property real readAt: 0
    property bool loading: false
    // "" | "nokey" | "locked" | "failed"
    property string error: ""
    // The NFC reader the key was found on, or "" for USB.
    property string reader: ""

    readonly property bool overNfc: reader !== ""
    readonly property string errorText: ({
            nokey: "Plug in your YubiKey or hold it on the reader",
            locked: "The key is password protected — run `ykman oath accounts list --remember` once",
            failed: "Couldn't read the YubiKey"
        })[error] ?? ""

    function refresh(): void {
        if (listProc.running)
            return;
        root.loading = true;
        listProc.running = true;
    }

    function search(query: string): var {
        const trimmed = query.trim().toLowerCase();
        if (!trimmed)
            return root.accounts;
        return root.accounts.filter(account => account.id.toLowerCase().includes(trimmed));
    }

    // TOTP codes roll over on 30 s boundaries (ykman lists every account at
    // the default period). A code read in the current window is reused if it
    // has at least `minLeft` seconds to go, so it isn't pasted just as it
    // expires.
    readonly property int period: 30
    readonly property int minLeft: 5

    function cachedCode(account: var): string {
        if (!account.code || account.touch || account.hotp)
            return "";
        const now = Date.now() / 1000;
        const window = Math.floor(now / root.period);
        if (Math.floor(root.readAt / 1000 / root.period) !== window)
            return "";
        if ((window + 1) * root.period - now < root.minLeft)
            return "";
        return account.code;
    }

    // The name and reader are passed as arguments rather than interpolated
    // into the script. Over USB a touch account blocks in ykman until it is
    // touched, so the prompt goes up first and is replaced once the code is
    // copied. Over NFC, holding the key to the reader already counts as the
    // touch.
    function copy(account: var): void {
        if (!account || copyProc.running)
            return;
        const cached = root.cachedCode(account);
        if (cached) {
            copyProc.command = ["sh", "-c", `
                printf %s "$1" | wl-copy --sensitive
                notify-send -a YubiKey -i dialog-password -t 3000 "Code copied" "$2"
            `, "_", cached, account.id];
            copyProc.running = true;
            return;
        }
        const script = `
            name="$1"; touch="$2"; reader="$3"
            if [ -n "$reader" ]; then
                set -- --reader "$reader"
                hint="Is it still on the reader?"
            else
                set --
                hint="$name"
                if [ "$touch" = 1 ]; then
                    id=$(notify-send -p -a YubiKey -i dialog-password "Touch your YubiKey" "for $name")
                fi
            fi
            if code=$(ykman "$@" oath accounts code --single -- "$name" </dev/null 2>/dev/null) && [ -n "$code" ]; then
                printf %s "$code" | wl-copy --sensitive
                notify-send \${id:+-r "$id"} -a YubiKey -i dialog-password -t 3000 "Code copied" "$name"
            else
                notify-send \${id:+-r "$id"} -a YubiKey -i dialog-error "Couldn't get a code" "$hint"
            fi
        `;
        copyProc.command = ["sh", "-c", script, "_", account.id, account.touch ? "1" : "0", root.reader];
        copyProc.running = true;
    }

    // ykman prints "<name><padding> <code>", where the code is digits (a
    // Steam code is five letters and digits), a bracketed note for accounts
    // it can't compute without touch or a counter bump, or nothing.
    function parse(text: string): var {
        const parsed = [];
        const pattern = /^(.*?)\s+(\[Requires Touch\]|\[HOTP Account\]|[0-9A-Z]{5,10})?\s*$/;
        for (const line of text.split("\n")) {
            if (!line.trim())
                continue;
            const match = line.match(pattern);
            const id = (match ? match[1] : line).trim();
            const note = match ? match[2] ?? "" : "";
            const colon = id.indexOf(":");
            parsed.push({
                id: id,
                issuer: colon > 0 ? id.slice(0, colon) : id,
                account: colon > 0 ? id.slice(colon + 1) : "",
                touch: note === "[Requires Touch]",
                hotp: note === "[HOTP Account]",
                code: note.startsWith("[") ? "" : note
            });
        }
        return parsed.sort((a, b) => a.id.localeCompare(b.id));
    }

    Process {
        id: listProc

        // stdin is /dev/null, so a password prompt fails rather than waiting.
        // The accounts come first; the reader used and the exit status ride
        // on the last two lines, and errors on lines marked "err: ", so a
        // single collector sees all of it once the stream ends (which isn't
        // ordered against the process exiting).
        command: ["sh", "-c", `
            out=$(mktemp); err=$(mktemp); errs=$(mktemp)
            trap 'rm -f "$out" "$err" "$errs"' EXIT
            try() {
                ykman "$@" oath accounts code </dev/null >"$out" 2>"$err"
                s=$?; cat "$err" >>"$errs"; return $s
            }
            reader=""; status=1
            if try; then
                status=0
            elif grep -q "No YubiKey" "$err"; then
                # One reader per line. Names hold "[...]", so no globbing.
                readers=$(ykman list --readers 2>/dev/null)
                nl=$(printf '\\nx'); IFS=\${nl%x}; set -f
                for r in $readers; do
                    if try --reader "$r"; then status=0; reader=$r; break; fi
                done
            fi
            if [ "$status" = 0 ]; then cat "$out"; else sed 's/^/err: /' "$errs"; fi
            echo "reader: $reader"
            echo "exit: $status"
        `]

        stdout: StdioCollector {
            onStreamFinished: {
                root.loading = false;
                // QML's JS engine has no String.trimEnd().
                const lines = text.replace(/\s+$/, "").split("\n");
                const status = (lines.pop() ?? "").replace(/^exit: /, "");
                const reader = (lines.pop() ?? "").replace(/^reader: /, "");
                if (status === "0") {
                    root.accounts = root.parse(lines.join("\n"));
                    root.readAt = Date.now();
                    root.reader = reader;
                    root.error = "";
                    return;
                }
                const message = lines.filter(line => line.startsWith("err: ")).join("\n");
                root.accounts = [];
                root.reader = "";
                if (/password|Aborted/i.test(message))
                    root.error = "locked";
                else if (/No YubiKey|reader|card/i.test(message) || message === "")
                    root.error = "nokey";
                else
                    root.error = "failed";
            }
        }
    }

    Process {
        id: copyProc
    }
}

pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// Launcher index. Uses DesktopEntries, which respects XDG_DATA_DIRS — the old
// launcher globbed /usr/share/applications, which is empty on NixOS.
Singleton {
    id: root

    readonly property list<DesktopEntry> all: [...DesktopEntries.applications.values]
        .filter(entry => !entry.noDisplay)
        .sort((a, b) => a.name.localeCompare(b.name))

    // Launch history, keyed by desktop entry id:
    //   { score, last, queries: { "<query>": count } }
    // `score` decays with a half-life, so what you use now outranks what you
    // used a lot months ago. `queries` remembers what you typed to pick the
    // app, so "t" can learn to mean tidal rather than thunar.
    property var usage: ({})

    readonly property real halfLifeMs: 14 * 24 * 3600 * 1000
    readonly property int maxQueriesPerApp: 10

    // Current decayed launch score of an entry; 0 when never launched.
    function frecency(id: string, now: real): real {
        const record = root.usage[id];
        if (!record)
            return 0;
        return record.score * Math.pow(2, -(now - record.last) / root.halfLifeMs);
    }

    function launch(entry: DesktopEntry, query: string): void {
        if (!entry)
            return;
        const now = Date.now();
        // A fresh object, so bindings that read `usage` re-evaluate.
        const next = Object.assign({}, root.usage);
        const queries = Object.assign({}, next[entry.id]?.queries ?? {});

        const q = (query ?? "").trim().toLowerCase();
        if (q) {
            queries[q] = (queries[q] ?? 0) + 1;
            // Keep the most used queries only.
            const kept = Object.entries(queries)
                .sort((a, b) => b[1] - a[1])
                .slice(0, root.maxQueriesPerApp);
            for (const key of Object.keys(queries))
                delete queries[key];
            for (const [key, count] of kept)
                queries[key] = count;
        }

        next[entry.id] = { score: root.frecency(entry.id, now) + 1, last: now, queries };

        // Forget apps whose history has decayed to nothing.
        for (const id of Object.keys(next)) {
            if (id !== entry.id && root.frecency(id, now) < 0.01)
                delete next[id];
        }

        root.usage = next;
        usageFile.setText(JSON.stringify(next));
        Launch.entry(entry);
    }

    function search(query: string): list<var> {
        const trimmed = query.trim();
        const now = Date.now();
        if (!trimmed) {
            // `all` is alphabetical and sort is stable, so unused apps stay
            // in name order below the used ones.
            return [...root.all]
                .sort((a, b) => root.frecency(b.id, now) - root.frecency(a.id, now))
                .slice(0, 40);
        }

        const scored = [];
        for (const entry of root.all) {
            const score = root.score(entry, trimmed, now);
            if (score > 0)
                scored.push({ entry, score });
        }
        return scored
            .sort((a, b) => b.score - a.score || a.entry.name.localeCompare(b.entry.name))
            .slice(0, 40)
            .map(hit => hit.entry);
    }

    // Bonus for having picked this entry with this query (or one it starts)
    // before.
    function learnedBoost(id: string, query: string): int {
        const queries = root.usage[id]?.queries;
        if (!queries)
            return 0;
        let best = 0;
        for (const [learned, count] of Object.entries(queries)) {
            if (learned === query)
                best = Math.max(best, 200 + Math.min(100, count * 20));
            else if (learned.startsWith(query))
                best = Math.max(best, 100 + Math.min(50, count * 10));
        }
        return best;
    }

    // Normalises a DesktopEntry field to a lowercase string.
    //
    // `keywords` and `categories` come back as list objects rather than
    // strings, so calling toLowerCase() on them directly throws — which took
    // out the whole scoring pass and left the launcher unfiltered.
    function fieldText(value: var): string {
        if (value === undefined || value === null)
            return "";
        if (typeof value === "string")
            return value.toLowerCase();
        // List-valued fields are iterable but are not real JS arrays.
        try {
            return Array.from(value).join(" ").toLowerCase();
        } catch (e) {
            return String(value).toLowerCase();
        }
    }

    // Higher is better; 0 means no match.
    //
    // Only short, identity-like fields (name, id) are matched loosely. Running
    // a subsequence match over comment and categories makes almost every query
    // match almost every app — "steam" pulled in Discord, "gimp" ranked
    // Moonlight first.
    function score(entry: DesktopEntry, query: string, now: real): int {
        const q = query.toLowerCase();
        const fields = [
            { text: root.fieldText(entry.name), weight: 100, loose: true },
            { text: root.fieldText(entry.genericName), weight: 60, loose: false },
            { text: root.fieldText(entry.id), weight: 50, loose: true },
            { text: root.fieldText(entry.keywords), weight: 40, loose: false },
            { text: root.fieldText(entry.comment), weight: 15, loose: false },
            { text: root.fieldText(entry.categories), weight: 5, loose: false }
        ];

        let best = 0;
        for (const field of fields) {
            if (!field.text)
                continue;

            const index = field.text.indexOf(q);
            if (index === 0) {
                best = Math.max(best, field.weight * 4);
            } else if (index > 0) {
                // Matching the start of a word beats matching mid-word.
                const boundary = " -_.".includes(field.text[index - 1]);
                best = Math.max(best, field.weight * (boundary ? 3 : 2));
            } else if (field.loose && root.subsequence(field.text, q)) {
                best = Math.max(best, Math.round(field.weight / 2));
            }
        }

        if (best === 0)
            return 0;

        // Usage reorders within a match tier and can lift an app one tier
        // (a name prefix is 400, a mid-name match 200), but not from a stray
        // subsequence hit to the top. log2 so the tenth launch counts for
        // less than the first.
        const usageBoost = Math.min(150, Math.round(40 * Math.log2(1 + root.frecency(entry.id, now))));
        return best + usageBoost + root.learnedBoost(entry.id, q);
    }

    // "gimp" matches "GNU Image Manipulation Program" style acronym typing.
    function subsequence(haystack: string, needle: string): bool {
        let index = 0;
        for (const char of haystack) {
            if (char === needle[index])
                index++;
            if (index === needle.length)
                return true;
        }
        return false;
    }

    // Not Quickshell.stateDir: that is keyed by a hash of the config's store
    // path, so every rebuild started the history from scratch.
    FileView {
        id: usageFile
        path: `${Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state"}/quickshell/launcher-usage.json`
        onLoaded: {
            try {
                const parsed = JSON.parse(text()) ?? {};
                // Plain launch counts from the old format become a score
                // as of now.
                const now = Date.now();
                for (const [id, value] of Object.entries(parsed)) {
                    if (typeof value === "number")
                        parsed[id] = { score: value, last: now, queries: {} };
                }
                root.usage = parsed;
            } catch (e) {
                root.usage = {};
            }
        }
        onLoadFailed: root.usage = ({})
    }
}

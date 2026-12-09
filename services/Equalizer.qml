pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs
import "../modules/equalizer/eq.js" as Eq

/**
 * Sound state plus the EQ engine. The EQ is a smart filter chain in front of
 * the default output, started as its own pipewire instance and driven live
 * through pw-cli, so every app hears the same settings. Profiles are keyed by
 * output node: switching sinks swaps the whole sound, AutoEQ selection included.
 */
Singleton {
    id: root

    readonly property var freqs: Eq.FREQS
    readonly property real range: 8
    readonly property var builtins: [
        { name: "Flat",   bands: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0], bass: 0, treble: 0, widen: 0 },
        { name: "Bass",   bands: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0], bass: 4, treble: 0, widen: 0 },
        { name: "Vocals", bands: [-2, -1, 0, -1, 1, 2, 2, 1, 0, -1], bass: -2, treble: -1, widen: 0 },
        { name: "Cinema", bands: [1, 0, 0, -1, 0, 1, 2, 1, 0, 0], bass: 0, treble: 0, widen: 10 },
        { name: "Gaming", bands: [-2, -2, -1, 0, 1, 2, 3, 2, 1, 0], bass: 0, treble: 0, widen: 0 }
    ]
    readonly property var fallback: ({ preset: "Flat", bands: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0], bass: 0, treble: 0, widen: 0, autoeq: null })

    readonly property string conf: Globals.rootDir + "/modules/equalizer/eq.conf"
    readonly property string runner: Globals.rootDir + "/modules/equalizer/eq.sh"
    readonly property string pidFile: Globals.cacheDir + "/eq.pid"
    readonly property string aeqCacheDir: Globals.cacheDir + "/autoeq"

    property bool enabled: false
    property var devices: ({})
    property var aeqIndex: []
    property bool aeqLoading: false
    property string aeqError: ""
    property var aeqPending: null

    readonly property var sink: Audio.audioSink
    readonly property var source: Audio.audioSource
    readonly property string deviceKey: root.sink ? (root.sink.name || "") : ""
    readonly property var current: root.devices[root.deviceKey] || root.fallback

    /** True when the device's values differ from the selected preset; the chip shows a dot. */
    readonly property bool overridden: {
        const c = root.current;
        const m = root.findBuiltin(c.preset);
        if (!m)
            return true;
        if ((c.bass || 0) !== m.bass || (c.treble || 0) !== m.treble || (c.widen || 0) !== m.widen)
            return true;
        const bands = c.bands || root.fallback.bands;
        for (let i = 0; i < 10; i++) {
            if ((bands[i] || 0) !== m.bands[i])
                return true;
        }
        return false;
    }

    /** Real output devices, never the per-app streams or the EQ filter node. */
    readonly property var outputSinks: {
        const out = [];
        const all = Pipewire.nodes.values;
        for (let i = 0; i < all.length; i++) {
            const n = all[i];
            if (n && n.isSink && !n.isStream && n.audio && n.name !== "yaks_eq")
                out.push(n);
        }
        out.sort((a, b) => root.label(a).localeCompare(root.label(b)));
        return out;
    }

    /** Real input devices; the sink monitors Pipewire exposes alongside mics are dropped by name. */
    readonly property var inputSources: {
        const out = [];
        const all = Pipewire.nodes.values;
        for (let i = 0; i < all.length; i++) {
            const n = all[i];
            if (n && !n.isSink && !n.isStream && n.audio && !/monitor/i.test(n.name || ""))
                out.push(n);
        }
        out.sort((a, b) => root.label(a).localeCompare(root.label(b)));
        return out;
    }

    function label(node) {
        return node ? (node.description || node.nickname || node.name || "") : "";
    }

    function setSink(node) {
        if (node)
            Pipewire.preferredDefaultAudioSink = node;
    }

    function setSource(node) {
        if (node)
            Pipewire.preferredDefaultAudioSource = node;
    }

    /** The running filter's capture node, null while the EQ is off or still starting. */
    readonly property var filterNode: {
        const all = Pipewire.nodes.values;
        for (let i = 0; i < all.length; i++) {
            if (all[i] && all[i].name === "yaks_eq")
                return all[i];
        }
        return null;
    }

    function findBuiltin(name) {
        for (let i = 0; i < root.builtins.length; i++) {
            if (root.builtins[i].name === name)
                return root.builtins[i];
        }
        return null;
    }

    /** Map names from older builds onto the current preset set. */
    function normalizePreset(name) {
        if (name === "Vocal")
            return "Vocals";
        if (name === "HD")
            return "Cinema";
        if (name === "Custom" || !name)
            return "Flat";
        return root.findBuiltin(name) ? name : "Flat";
    }

    function setCurrent(next) {
        if (!root.deviceKey)
            return;
        const d = Object.assign({}, root.devices);
        d[root.deviceKey] = next;
        root.devices = d;
        root.push();
        saveTimer.restart();
    }

    function setBand(i, db) {
        const c = root.current;
        const bands = (c.bands || root.fallback.bands).slice();
        const v = Math.max(-root.range, Math.min(root.range, Math.round(db * 2) / 2));
        if (bands[i] === v)
            return;
        bands[i] = v;
        root.setCurrent(Object.assign({}, c, { bands: bands }));
    }

    function setShelf(key, db) {
        const c = root.current;
        const v = Math.max(-root.range, Math.min(root.range, Math.round(db * 2) / 2));
        if (c[key] === v)
            return;
        const patch = {};
        patch[key] = v;
        root.setCurrent(Object.assign({}, c, patch));
    }

    function setPreset(name) {
        const m = root.findBuiltin(name);
        if (!m)
            return;
        root.setCurrent({
            preset: m.name,
            bands: m.bands.slice(),
            bass: m.bass,
            treble: m.treble,
            widen: m.widen || 0,
            autoeq: root.current.autoeq || null
        });
    }

    function setWiden(pct) {
        const c = root.current;
        const v = Math.max(0, Math.min(100, Math.round(pct)));
        if ((c.widen || 0) === v)
            return;
        root.setCurrent(Object.assign({}, c, { widen: v }));
    }

    function setEnabled(on) {
        if (root.enabled === on)
            return;
        root.enabled = on;
        saveTimer.restart();
    }

    function clearAeq() {
        if (!root.current.autoeq)
            return;
        const c = root.current;
        root.setCurrent(Object.assign({}, c, { autoeq: null }));
    }

    /** Live filter-chain params, with a preamp that pulls boosted bands back under 0 dBFS. */
    function params() {
        const c = root.current;
        const bands = c.bands || root.fallback.bands;
        let peak = Math.max(0, c.bass || 0, c.treble || 0);
        const p = [];
        for (let i = 0; i < 10; i++) {
            const g = bands[i] || 0;
            peak = Math.max(peak, g);
            p.push('"l' + i + ':Gain" ' + g, '"r' + i + ':Gain" ' + g);
        }
        p.push('"lb:Gain" ' + (c.bass || 0), '"rb:Gain" ' + (c.bass || 0),
               '"lt:Gain" ' + (c.treble || 0), '"rt:Gain" ' + (c.treble || 0));
        const aeq = c.autoeq;
        const keys = ["b0", "b1", "b2", "a0", "a1", "a2"];
        for (let i = 0; i < 10; i++) {
            const k = aeq && aeq.filters[i] ? Eq.biquad(aeq.filters[i]) : [1, 0, 0, 1, 0, 0];
            for (let j = 0; j < 6; j++)
                p.push('"la' + i + ":" + keys[j] + '" ' + k[j].toFixed(9),
                       '"ra' + i + ":" + keys[j] + '" ' + k[j].toFixed(9));
        }
        const w = (c.widen || 0) / 100;
        const pre = Math.pow(10, (((aeq ? aeq.preamp : 0) || 0) - peak) / 20) / (1 + w / 2);
        const own = ((1 + w / 2) * pre).toFixed(4);
        const cross = (-w / 2 * pre).toFixed(4);
        p.push('"wl:Gain 1" ' + own, '"wl:Gain 2" ' + cross,
               '"wr:Gain 1" ' + own, '"wr:Gain 2" ' + cross);
        return "{ params = [ " + p.join(" ") + " ] }";
    }

    /**
     * Load the AutoEQ index, downloading it only when the cached copy is missing
     * or older than 30 days. No timer: this runs only when the picker is opened.
     */
    function loadAeqIndex() {
        if (root.aeqIndex.length || root.aeqLoading)
            return;
        root.aeqLoading = true;
        root.aeqError = "";
        aeqIndexProc.running = true;
    }

    function searchAeq(q) {
        const words = (q || "").toLowerCase().split(/\s+/).filter(w => w.length);
        if (!words.length)
            return [];
        const out = [];
        for (let i = 0; i < root.aeqIndex.length && out.length < 40; i++) {
            const e = root.aeqIndex[i];
            const n = e.name.toLowerCase();
            if (words.every(w => n.indexOf(w) >= 0))
                out.push(e);
        }
        const rank = (e) => e.by === "oratory1990" ? 0 : (e.by === "crinacle" ? 1 : 2);
        return out.sort((a, b) => a.name.length - b.name.length || rank(a) - rank(b)).slice(0, 6);
    }

    function pickAeq(entry) {
        const seg = entry.path.split("/").pop();
        root.aeqPending = entry;
        root.aeqError = "";
        aeqFetch.command = ["sh", "-c",
            'u="$1"; if command -v curl >/dev/null 2>&1; then curl -fsSL --max-time 15 "$u"; '
            + 'else wget -q -T 15 -O - "$u"; fi',
            "sh",
            "https://raw.githubusercontent.com/jaakkopasanen/AutoEq/master/results/" + entry.path.slice(2) + "/" + seg + "%20ParametricEQ.txt"];
        aeqFetch.running = true;
    }

    property bool pushPending: false

    function push() {
        if (root.filterNode)
            pushDebounce.restart();
    }

    onFilterNodeChanged: root.push()
    onDeviceKeyChanged: root.push()

    Timer {
        id: pushDebounce
        interval: 20
        onTriggered: {
            if (paramProc.running) {
                root.pushPending = true;
                return;
            }
            if (!root.filterNode)
                return;
            paramProc.command = ["pw-cli", "set-param", String(root.filterNode.id), "Props", root.params()];
            paramProc.running = true;
        }
    }

    Process {
        id: paramProc
        onExited: {
            if (root.pushPending) {
                root.pushPending = false;
                pushDebounce.restart();
            }
        }
    }

    /**
     * Start or stop the chain. modules/equalizer/eq.sh owns it: `pipewire -c eq.conf` runs
     * detached (so a shell reload leaves it alone) and stops once this shell
     * process exits. Idempotent: a pidfile marks the live chain.
     */
    function engine() {
        engineProc.running = false;
        engineProc.command = ["sh", "-c",
            'conf="$1"; run="$2"; pid="$3"; '
            + 'if [ "$4" = 1 ]; then '
            + 'if [ -r "$pid" ] && kill -0 "$(cat "$pid")" 2>/dev/null; then exit 0; fi; '
            + 'setsid -f sh "$run" "$conf" "$PPID" "$pid" >/dev/null 2>&1; '
            + 'else '
            + 'if [ -r "$pid" ]; then kill "$(cat "$pid")" 2>/dev/null; rm -f "$pid"; fi; '
            + 'pkill -f "pipewire -c $conf" 2>/dev/null; '
            + 'fi',
            "sh", root.conf, root.runner, root.pidFile, root.enabled ? "1" : "0"];
        engineProc.running = true;
    }

    property int misses: 0

    onEnabledChanged: {
        root.misses = 0;
        root.engine();
    }

    /** Safety net for a reload or crash: bring the chain back while it is wanted but absent. */
    Timer {
        interval: 1000
        repeat: true
        running: true
        onTriggered: {
            if (!root.enabled || root.filterNode) {
                root.misses = 0;
            } else if (root.misses < 10) {
                root.misses++;
                root.engine();
            }
        }
    }

    Process {
        id: engineProc
    }

    function persist() {
        file.setText(JSON.stringify({ enabled: root.enabled, devices: root.devices }));
    }

    Timer {
        id: saveTimer
        interval: 600
        onTriggered: root.persist()
    }

    Component.onCompleted: {
        try {
            const s = JSON.parse(file.text());
            root.enabled = s.enabled === true;
            if (s.devices && typeof s.devices === "object") {
                const d = {};
                for (const k in s.devices) {
                    const e = s.devices[k] || {};
                    d[k] = Object.assign({}, e, { preset: root.normalizePreset(e.preset) });
                }
                root.devices = d;
            }
        } catch (e) {}
        // The chain outlives a shell reload; push the loaded state once.
        root.push();
        // Setting enabled from the file fires onEnabledChanged, the one place
        // that starts or stops the chain.
    }

    Process {
        command: ["mkdir", "-p", Globals.dataDir, Globals.cacheDir, root.aeqCacheDir]
        running: true
    }

    Process {
        id: aeqIndexProc
        command: ["sh", "-c",
            'd="$1"; f="$d/INDEX.md"; mkdir -p "$d"; '
            + 'if [ ! -s "$f" ] || [ -n "$(find "$f" -mtime +30 2>/dev/null)" ]; then '
            + 'if command -v curl >/dev/null 2>&1; then '
            + 'curl -fsSL --max-time 20 -o "$f.tmp" https://raw.githubusercontent.com/jaakkopasanen/AutoEq/master/results/INDEX.md; '
            + 'else wget -q -T 20 -O "$f.tmp" https://raw.githubusercontent.com/jaakkopasanen/AutoEq/master/results/INDEX.md; fi '
            + '&& mv "$f.tmp" "$f"; fi; '
            + 'cat "$f" 2>/dev/null', "_", root.aeqCacheDir]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = Eq.parseIndex(this.text);
                root.aeqIndex = out;
                root.aeqLoading = false;
                if (!out.length)
                    root.aeqError = "Could not load the headphone list";
            }
        }
    }

    Process {
        id: aeqFetch
        stdout: StdioCollector {
            onStreamFinished: {
                const profile = Eq.parseProfile(this.text);
                const e = root.aeqPending;
                root.aeqPending = null;
                if (!e || !profile) {
                    root.aeqError = "Could not load that profile";
                    return;
                }
                const c = root.current;
                root.setCurrent(Object.assign({}, c, {
                    autoeq: { name: e.name, by: e.by, preamp: profile.preamp, filters: profile.filters }
                }));
            }
        }
    }

    FileView {
        id: file
        path: Globals.dataDir + "/eq.json"
        blockLoading: true
        atomicWrites: true
        printErrors: false
    }
}

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "../../config"

// SUPER+R. Apps by default; a prefix (or Tab) switches mode:
//   v clipboard · w windows · s ssh · f files · p 1Password · e emoji · : system
//   = calculator · > run command · ? web search
// Lists/actions come from ~/.local/bin/qs-launcher (testable from a terminal).
PanelWindow {
    id: launcher

    readonly property string helper: Quickshell.env("HOME") + "/.local/bin/qs-launcher"
    readonly property var modes: [
        { key: "apps", prefix: "", label: "Apps", icon: "󰀻", hint: "Enter launch" },
        { key: "clip", prefix: "v ", label: "Clipboard", icon: "󰅌", hint: "Enter copy · Shift+Del delete" },
        { key: "win", prefix: "w ", label: "Windows", icon: "󱂬", hint: "Enter focus" },
        { key: "ssh", prefix: "s ", label: "SSH", icon: "󰣀", hint: "Enter connect in kitty" },
        { key: "files", prefix: "f ", label: "Files", icon: "󰈞", hint: "Enter open · Shift+Enter open folder", dynamic: true },
        { key: "pass", prefix: "p ", label: "1Password", icon: "󰟵", hint: "Enter copy password · Shift+Enter copy one-time code" },
        { key: "emoji", prefix: "e ", label: "Emoji", icon: "󰞅", hint: "Enter copy" },
        { key: "sys", prefix: ": ", label: "System", icon: "󰒓", hint: "Enter run" },
        { key: "calc", prefix: "=", label: "Calc", icon: "󰃬", hint: "Enter copy result", dynamic: true },
        { key: "run", prefix: ">", label: "Run", icon: "󰆍", hint: "Enter run in kitty · Shift+Enter run in background", dynamic: true },
        { key: "web", prefix: "?", label: "Web", icon: "󰖟", hint: "Enter search", dynamic: true }
    ]

    property bool open: false
    property string inputText: ""
    readonly property var mode: modes.slice(1).find(m => inputText.startsWith(m.prefix)) ?? modes[0]
    readonly property string query: inputText.slice(mode.prefix.length).trim()
    property var rawItems: []        // rows from the helper for the current mode
    property bool loading: false
    property int seq: 0              // newest helper request; older replies are dropped
    property var usage: ({})         // app id → launch count
    property point lastPointer: Qt.point(-1, -1)

    function pointerHover(index, pos) {
        const moved = lastPointer.x >= 0 && (Math.abs(pos.x - lastPointer.x) > 1 || Math.abs(pos.y - lastPointer.y) > 1);
        lastPointer = pos;
        if (moved)
            list.currentIndex = index;
    }

    // ── results ────────────────────────────────────────────────────────────
    function fuzzy(text, q) {
        if (!text)
            return -1;
        const t = text.toLowerCase();
        let ti = 0, s = 0, prev = -2;
        for (const ch of q) {
            const i = t.indexOf(ch, ti);
            if (i < 0)
                return -1;
            s += i === prev + 1 ? 3 : 1;
            if (i === 0 || " -_./".includes(t[i - 1]))
                s += 2;
            prev = i;
            ti = i + 1;
        }
        if (t.startsWith(q))
            s += 12;
        else if (t.includes(q))
            s += 6;
        return s - t.length * 0.01;
    }

    readonly property var results: {
        const q = query.toLowerCase();
        if (mode.key === "apps") {
            const apps = DesktopEntries.applications.values.filter(d => !d.noDisplay);
            const scored = apps.map(d => {
                const use = Math.log2(1 + (usage[d.id] ?? 0)) * 2;
                let s = 0;
                if (q !== "") {
                    s = Math.max(fuzzy(d.name, q) * 1.5, fuzzy(d.genericName, q), ...(d.keywords ?? []).map(k => fuzzy(k, q) * 0.8));
                    if (s < 0)
                        return null;
                }
                return { score: s + use, kind: "app", entry: d, id: d.id, title: d.name, subtitle: d.genericName || d.comment || "", icon: d.icon || "application-x-executable" };
            }).filter(x => x);
            scored.sort((a, b) => b.score - a.score || a.title.localeCompare(b.title));
            return scored.slice(0, 150);
        }
        if (mode.dynamic || q === "")
            return rawItems.slice(0, 300);
        return rawItems.map(it => ({ it, s: Math.max(fuzzy(it.title, q), fuzzy(it.subtitle, q) * 0.7) }))
            .filter(x => x.s >= 0)
            .sort((a, b) => b.s - a.s)
            .slice(0, 200)
            .map(x => x.it);
    }

    // ── helper processes ──────────────────────────────────────────────────────
    Component {
        id: procComponent
        Process {
            id: proc
            property int req
            property var done
            stdout: StdioCollector {
                onStreamFinished: {
                    proc.done(proc.req, text);
                    proc.destroy();
                }
            }
        }
    }

    function parseRows(text) {
        return text.split("\n").filter(l => l !== "").map(l => {
            const f = l.split("\t");
            return { id: f[0], title: f[1] ?? f[0], subtitle: f[2] ?? "", icon: f[3] ?? "" };
        });
    }

    function fetch() {
        if (!open || mode.key === "apps") {
            rawItems = [];
            loading = false;
            return;
        }
        const req = ++seq;
        loading = true;
        const p = procComponent.createObject(launcher, {
            req: req,
            command: [helper, "list", mode.key, mode.dynamic ? query : ""],
            done: (r, out) => {
                if (r !== launcher.seq)
                    return;
                launcher.rawItems = launcher.parseRows(out);
                launcher.loading = false;
                list.currentIndex = launcher.results.length > 0 ? 0 : -1;
            }
        });
        p.running = true;
    }

    // Static modes load once when entered; dynamic ones re-query as you type (debounced).
    onModeChanged: {
        rawItems = [];
        list.currentIndex = 0;
        fetch();
    }
    onQueryChanged: {
        if (mode.dynamic)
            debounce.restart();
        list.currentIndex = 0;
    }
    Timer {
        id: debounce
        interval: 140
        onTriggered: launcher.fetch()
    }

    // ── actions ──────────────────────────────────────────────────────────────
    function activate(alt) {
        const it = results[list.currentIndex];
        if (!it)
            return;
        if (it.kind === "app") {
            const u = Object.assign({}, usage);
            u[it.id] = (u[it.id] ?? 0) + 1;
            usage = u;
            usageFile.setText(JSON.stringify(u));
            it.entry.execute();
        } else {
            if (it.id === "__none")
                return;
            Quickshell.execDetached([helper, "run", mode.key, it.id, alt ? "alt" : ""]);
        }
        open = false;
    }

    function deleteCurrent() {
        const it = results[list.currentIndex];
        if (mode.key !== "clip" || !it)
            return;
        Quickshell.execDetached([helper, "delete", "clip", it.id]);
        rawItems = rawItems.filter(r => r !== it);
    }

    function cycleMode(step) {
        const i = modes.findIndex(m => m.key === mode.key);
        const next = modes[(i + step + modes.length) % modes.length];
        input.text = next.prefix + query;
        input.cursorPosition = input.text.length;
    }

    // ── preview (clipboard text / images) ─────────────────────────────────────
    property string previewText: ""
    readonly property var currentItem: results[list.currentIndex] ?? null
    readonly property bool showPreview: (mode.key === "clip" || mode.key === "files") && currentItem !== null && currentItem.id !== "__none"
    onCurrentItemChanged: previewTimer.restart()
    Timer {
        id: previewTimer
        interval: 60
        onTriggered: {
            launcher.previewText = "";
            const it = launcher.currentItem;
            if (launcher.mode.key !== "clip" || !it || it.icon.startsWith("img:") || it.icon === "glyph:󰌾")
                return;
            const p = procComponent.createObject(launcher, {
                req: 0,
                command: [launcher.helper, "preview", "clip", it.id],
                done: (r, out) => {
                    if (launcher.currentItem === it)
                        launcher.previewText = out;
                }
            });
            p.running = true;
        }
    }

    // ── window ───────────────────────────────────────────────────────────────
    FileView {
        id: usageFile
        path: Quickshell.statePath("launcher-usage.json")
        printErrors: false
        onLoaded: {
            try {
                launcher.usage = JSON.parse(text()) ?? {};
            } catch (e) {
                launcher.usage = {};
            }
        }
    }

    IpcHandler {
        target: "launcher"
        function toggle(): void {
            launcher.open = !launcher.open;
        }
        // e.g. `qs ipc call launcher openMode clip` (SUPER+CTRL+V)
        function openMode(key: string): void {
            const m = launcher.modes.find(x => x.key === key) ?? launcher.modes[0];
            launcher.open = true;
            input.text = m.prefix;
            input.cursorPosition = input.text.length;
        }
    }

    onOpenChanged: {
        if (open) {
            lastPointer = Qt.point(-1, -1);
            input.text = "";
            input.forceActiveFocus();
            fetch();
        }
    }

    visible: open || box.opacity > 0
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "qs-launcher"
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }

    MouseArea {
        anchors.fill: parent
        onClicked: launcher.open = false
    }

    Rectangle {
        id: box
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.18
        width: 780
        height: 520
        radius: Theme.radius + 4
        color: Qt.alpha(Theme.surfaceContainer, 0.94)
        border.width: 1
        border.color: Theme.outlineVariant
        clip: true

        opacity: launcher.open ? 1 : 0
        scale: launcher.open ? 1 : 0.96
        Behavior on opacity { NumberAnimation { duration: 140 } }
        Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

        MouseArea { anchors.fill: parent }   // swallow clicks inside the box

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 8

            // ── search row ──────────────────────────────────────────────
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    Layout.leftMargin: 6
                    implicitWidth: modeLabel.implicitWidth + 20
                    implicitHeight: 30
                    radius: 15
                    color: launcher.mode.key === "apps" ? "transparent" : Theme.primary
                    Text {
                        id: modeLabel
                        anchors.centerIn: parent
                        text: launcher.mode.key === "apps" ? launcher.mode.icon : launcher.mode.icon + "  " + launcher.mode.label
                        color: launcher.mode.key === "apps" ? Theme.primary : Theme.primaryText
                        font { family: Theme.fontFamily; pixelSize: Theme.fontSizeNormal + (launcher.mode.key === "apps" ? 6 : 0); bold: true }
                    }
                }

                TextField {
                    id: input
                    Layout.fillWidth: true
                    placeholderText: launcher.mode.key === "apps" ? "Search apps · Tab for modes · v ␣ clipboard · s ␣ ssh · = math" : "Filter…"
                    font { pixelSize: 18; family: Theme.fontFamily }
                    color: Theme.text
                    placeholderTextColor: Theme.textDim
                    selectionColor: Theme.primary
                    selectedTextColor: Theme.primaryText
                    padding: 12
                    focus: true
                    background: Item {}
                    onTextChanged: launcher.inputText = text

                    Keys.onPressed: event => {
                        const ctrl = event.modifiers & Qt.ControlModifier;
                        const shift = event.modifiers & Qt.ShiftModifier;
                        const k = event.key;
                        event.accepted = true;
                        if (k === Qt.Key_Escape) {
                            if (launcher.mode.key !== "apps" || input.text !== "")
                                input.text = "";
                            else
                                launcher.open = false;
                        } else if (k === Qt.Key_Up || (ctrl && (k === Qt.Key_P || k === Qt.Key_K))) {
                            list.decrementCurrentIndex();
                        } else if (k === Qt.Key_Down || (ctrl && (k === Qt.Key_N || k === Qt.Key_J))) {
                            list.incrementCurrentIndex();
                        } else if (k === Qt.Key_PageDown) {
                            list.currentIndex = Math.min(list.count - 1, list.currentIndex + 8);
                        } else if (k === Qt.Key_PageUp) {
                            list.currentIndex = Math.max(0, list.currentIndex - 8);
                        } else if (k === Qt.Key_Tab) {
                            launcher.cycleMode(1);
                        } else if (k === Qt.Key_Backtab) {
                            launcher.cycleMode(-1);
                        } else if (k === Qt.Key_Return || k === Qt.Key_Enter) {
                            launcher.activate(shift);
                        } else if (k === Qt.Key_Delete && shift) {
                            launcher.deleteCurrent();
                        } else if (k === Qt.Key_Backspace && input.text === launcher.mode.prefix && launcher.mode.key !== "apps") {
                            input.text = "";   // one backspace leaves the mode
                        } else if (ctrl && k === Qt.Key_C && input.selectedText === "") {
                            launcher.open = false;
                        } else {
                            event.accepted = false;
                        }
                    }
                }

                BusyIndicator {
                    running: launcher.loading
                    visible: running
                    implicitWidth: 24
                    implicitHeight: 24
                }
            }

            // ── mode chips ──────────────────────────────────────────────
            Flow {
                Layout.fillWidth: true
                Layout.leftMargin: 6
                spacing: 6
                Repeater {
                    model: launcher.modes
                    Rectangle {
                        required property var modelData
                        readonly property bool active: launcher.mode.key === modelData.key
                        implicitWidth: chipText.implicitWidth + 18
                        implicitHeight: 24
                        radius: 12
                        color: active ? Theme.selection : chipHover.hovered ? Theme.hover : "transparent"
                        border.width: 1
                        border.color: active ? Qt.alpha(Theme.primary, 0.6) : Qt.alpha(Theme.outlineVariant, 0.6)
                        Text {
                            id: chipText
                            anchors.centerIn: parent
                            text: modelData.icon + " " + modelData.label + (modelData.prefix.trim() ? "  " + modelData.prefix.trim() : "")
                            color: parent.active ? Theme.primary : Theme.textMuted
                            font { family: Theme.fontFamily; pixelSize: Theme.fontSizeSmall }
                        }
                        HoverHandler { id: chipHover }
                        TapHandler {
                            onTapped: {
                                input.text = modelData.prefix + launcher.query;
                                input.forceActiveFocus();
                            }
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                color: Theme.outlineVariant
                opacity: 0.5
            }

            // ── results + preview ────────────────────────────────────────
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 10

                ListView {
                    id: list
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    model: launcher.results
                    currentIndex: 0
                    highlightMoveDuration: 80
                    highlightResizeDuration: 0
                    boundsBehavior: Flickable.StopAtBounds
                    highlight: Rectangle {
                        radius: Theme.radiusSmall
                        color: Theme.selection
                        border.width: 1
                        border.color: Qt.alpha(Theme.primary, 0.5)
                    }
                    delegate: LauncherItem {
                        required property var modelData
                        required property int index
                        width: ListView.view.width
                        item: modelData
                        current: ListView.isCurrentItem
                        onHovered: pos => launcher.pointerHover(index, pos)
                        onActivated: {
                            list.currentIndex = index;
                            launcher.activate(false);
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: list.count === 0 && !launcher.loading
                        text: "No matches"
                        color: Theme.textDim
                        font { family: Theme.fontFamily; pixelSize: Theme.fontSizeNormal }
                    }
                }

                Rectangle {
                    visible: launcher.showPreview
                    Layout.preferredWidth: 300
                    Layout.fillHeight: true
                    radius: Theme.radiusSmall
                    color: Qt.alpha(Theme.surfaceContainerLow, 0.8)
                    clip: true

                    readonly property string img: launcher.currentItem?.icon?.startsWith("img:") ? "file://" + launcher.currentItem.icon.slice(4) : ""

                    Image {
                        visible: parent.img !== ""
                        anchors.fill: parent
                        anchors.margins: 10
                        source: parent.img
                        fillMode: Image.PreserveAspectFit
                        sourceSize: Qt.size(600, 600)
                        asynchronous: true
                    }
                    Text {
                        visible: parent.img === ""
                        anchors.fill: parent
                        anchors.margins: 12
                        text: launcher.mode.key === "clip" ? launcher.previewText : (launcher.currentItem?.subtitle ?? "")
                        color: Theme.textMuted
                        wrapMode: Text.WrapAnywhere
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                        font { family: Theme.fontFamily; pixelSize: Theme.fontSizeSmall }
                    }
                }
            }

            // ── footer ───────────────────────────────────────────────────
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 8
                Layout.rightMargin: 8
                Text {
                    text: launcher.mode.hint + "  ·  ↑↓ move  ·  Tab mode  ·  Esc back"
                    color: Theme.textDim
                    font { family: Theme.fontFamily; pixelSize: Theme.fontSizeSmall }
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }
                Text {
                    text: list.count > 0 ? (list.currentIndex + 1) + "/" + list.count : ""
                    color: Theme.textDim
                    font { family: Theme.fontFamily; pixelSize: Theme.fontSizeSmall }
                }
            }
        }
    }
}

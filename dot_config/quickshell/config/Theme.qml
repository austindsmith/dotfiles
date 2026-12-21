pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Colors come from ~/.config/quickshell/generated/colors.json, written by matugen via `theme`.
// The file is watched: changing the theme animates every color below to its new value.
// Defaults (used until the file exists) are the old Polycarbonate/Ayu palette.
Singleton {
    id: root

    // ── Typography & shape ─────────────────────────────────────────────────
    readonly property string fontFamily: "JetBrainsMono Nerd Font"
    readonly property int fontSizeSmall: 12
    readonly property int fontSizeNormal: 14
    readonly property int fontSizeLarge: 18
    readonly property int radius: 10
    readonly property int radiusSmall: 6
    readonly property real backgroundOpacity: 0.82
    readonly property int animMs: 600

    // ── Scheme (animated) ──────────────────────────────────────────────────
    readonly property bool dark: json.mode !== "light"
    readonly property string wallpaper: json.wallpaper

    property color primary: json.primary
    property color primaryText: json.primaryText
    property color primaryContainer: json.primaryContainer
    property color primaryContainerText: json.primaryContainerText
    property color secondary: json.secondary
    property color secondaryContainer: json.secondaryContainer
    property color secondaryContainerText: json.secondaryContainerText
    property color tertiary: json.tertiary
    property color tertiaryContainer: json.tertiaryContainer
    property color tertiaryContainerText: json.tertiaryContainerText
    property color error: json.error
    property color surface: json.surface
    property color surfaceContainerLow: json.surfaceContainerLow
    property color surfaceContainer: json.surfaceContainer
    property color surfaceContainerHigh: json.surfaceContainerHigh
    property color surfaceContainerHighest: json.surfaceContainerHighest
    property color surfaceText: json.surfaceText
    property color surfaceTextVariant: json.surfaceTextVariant
    property color outline: json.outline
    property color outlineVariant: json.outlineVariant
    property color red: json.red
    property color green: json.green
    property color yellow: json.yellow
    property color blue: json.blue
    property color magenta: json.magenta
    property color cyan: json.cyan

    Behavior on primary { ColorAnimation { duration: root.animMs; easing.type: Easing.OutCubic } }
    Behavior on primaryText { ColorAnimation { duration: root.animMs } }
    Behavior on primaryContainer { ColorAnimation { duration: root.animMs } }
    Behavior on primaryContainerText { ColorAnimation { duration: root.animMs } }
    Behavior on secondary { ColorAnimation { duration: root.animMs } }
    Behavior on secondaryContainer { ColorAnimation { duration: root.animMs } }
    Behavior on secondaryContainerText { ColorAnimation { duration: root.animMs } }
    Behavior on tertiary { ColorAnimation { duration: root.animMs; easing.type: Easing.OutCubic } }
    Behavior on tertiaryContainer { ColorAnimation { duration: root.animMs } }
    Behavior on tertiaryContainerText { ColorAnimation { duration: root.animMs } }
    Behavior on error { ColorAnimation { duration: root.animMs } }
    Behavior on surface { ColorAnimation { duration: root.animMs; easing.type: Easing.OutCubic } }
    Behavior on surfaceContainerLow { ColorAnimation { duration: root.animMs } }
    Behavior on surfaceContainer { ColorAnimation { duration: root.animMs } }
    Behavior on surfaceContainerHigh { ColorAnimation { duration: root.animMs } }
    Behavior on surfaceContainerHighest { ColorAnimation { duration: root.animMs } }
    Behavior on surfaceText { ColorAnimation { duration: root.animMs } }
    Behavior on surfaceTextVariant { ColorAnimation { duration: root.animMs } }
    Behavior on outline { ColorAnimation { duration: root.animMs } }
    Behavior on outlineVariant { ColorAnimation { duration: root.animMs } }
    Behavior on red { ColorAnimation { duration: root.animMs } }
    Behavior on green { ColorAnimation { duration: root.animMs } }
    Behavior on yellow { ColorAnimation { duration: root.animMs } }
    Behavior on blue { ColorAnimation { duration: root.animMs } }
    Behavior on magenta { ColorAnimation { duration: root.animMs } }
    Behavior on cyan { ColorAnimation { duration: root.animMs } }

    // ── Derived roles used by the widgets ──────────────────────────────────
    readonly property color background: Qt.alpha(surface, backgroundOpacity)
    readonly property color accent: primary
    readonly property color text: surfaceText
    readonly property color textMuted: surfaceTextVariant
    readonly property color textDim: outline
    readonly property color divider: outlineVariant
    readonly property color hover: Qt.alpha(surfaceText, 0.08)
    readonly property color selection: Qt.alpha(primary, 0.22)
    readonly property color selectionAlt: Qt.alpha(tertiary, 0.22)

    function withAlpha(c, a) {
        return Qt.alpha(c, a);
    }

    FileView {
        path: Quickshell.env("HOME") + "/.config/quickshell/generated/colors.json"
        watchChanges: true
        onFileChanged: reload()
        // A missing/half-written file just keeps the previous (or default) colors.
        printErrors: false

        adapter: JsonAdapter {
            id: json
            property string mode: "dark"
            property string wallpaper: ""
            property string primary: "#5ac1fe"
            property string primaryText: "#00344d"
            property string primaryContainer: "#1d4d68"
            property string primaryContainerText: "#c9e6ff"
            property string secondary: "#95e5cb"
            property string secondaryContainer: "#2b4a40"
            property string secondaryContainerText: "#c8f0e0"
            property string tertiary: "#d2a6fe"
            property string tertiaryContainer: "#4b3566"
            property string tertiaryContainerText: "#f0dbff"
            property string error: "#ef7177"
            property string surface: "#0b0e14"
            property string surfaceContainerLow: "#11151c"
            property string surfaceContainer: "#161b22"
            property string surfaceContainerHigh: "#1f252d"
            property string surfaceContainerHighest: "#2a3038"
            property string surfaceText: "#bfbdb6"
            property string surfaceTextVariant: "#a6a5a0"
            property string outline: "#8c8b88"
            property string outlineVariant: "#5a728b"
            property string red: "#ef7177"
            property string green: "#aad84c"
            property string yellow: "#feb454"
            property string blue: "#5ac1fe"
            property string magenta: "#d2a6fe"
            property string cyan: "#39bae5"
        }
    }
}

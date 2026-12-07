.pragma library

/**
 * Herdr: `~/.config/herdr-app/themes/yaks.json`.
 */

function generate(tokens, ctx) {
    var c = tokens || {};

    var theme = {
        "background": c.bg,
        "foreground": c.text,
        "selection": c.raised,
        "cursor": c.primary,
        "ansi": c.ansi,
        "colors": {
            "surface": c.bg,
            "canvas": c.well,
            "chrome": c.deep,
            "popover": c.surface,
            "raised": c.surface,
            "hover": c.hair,
            "selected": c.raised,
            "border": c.border,
            "input": c.well,
            "muted": c.muted,
            "dim": c.faint,
            "accent": c.primary,
            "accent_foreground": c.ink,
            "solid": c.primary,
            "solid_foreground": c.ink,
            "ring": c.primary,
            "terminal_foreground": c.text,
            "working": c.primary,
            "blocked": c.error,
            "done": c.tertiary,
            "idle": c.muted,
            "unknown": c.faint
        }
    };

    return {
        files: [
            { path: "~/.config/herdr-app/themes/yaks.json", content: JSON.stringify(theme, null, 2) }
        ]
    };
}

.pragma library

.import "color.js" as Color

function generate(tokens, ctx) {
    var c = tokens || {};
    var an = c.ansi || [];

    function a(name, alpha) {
        return Color.alpha(c[name], alpha);
    }

    var theme = {
        "name": "Yaks",
        "author": "Yaks",
        "version": 1,
        "theme": {
            "background": c.bg,
            "foreground": c.text,
            "border": a("border", 0.4),
            "muted": c.raised,
            "muted_foreground": c.muted,
            "overlay": a("deep", 0.55),
            "overlay_foreground": c.text,
            "secondary": c.surface,
            "secondary_hover": a("raised", 0.4),
            "secondary_active": a("hair", 0.4),
            "primary": c.primary,
            "primary_foreground": c.ink,
            "primary_hover": a("primary", 0.7),
            "danger": c.error,
            "danger_foreground": c.ink,
            "danger_hover": a("error", 0.7),
            "popover": c.raised,
            "popover_foreground": c.text,
            "progress_bar": c.primary,
            "selection": c.primary,
            "sidebar": c.well,
            "sidebar_accent": a("primary", 0.2),
            "sidebar_border": c.surface,
            "title_bar_border": c.surface,
            "table_head": a("surface", 0.8),
            "table_head_foreground": c.muted,
            "table_row_border": a("border", 0.7),
            "table_hover": a("raised", 0.2),
            "table_active": a("primary", 0.2),
            "table_active_border": c.primary,
            "status_error": c.error,
            "status_success": an[2] || c.tertiary,
            "status_warning": an[3] || c.secondary,
            "status_info": an[4] || c.primary
        }
    };

    return {
        files: [
            { path: "~/.config/sonora/themes/yaks.json", content: JSON.stringify(theme, null, 4) }
        ],
        postHook: ""
    };
}

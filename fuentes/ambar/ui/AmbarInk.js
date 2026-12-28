.pragma library

function palette(theme, variant) {
    return Object.assign({
        bg: "#191615", panel: "#312823", fg: "#ffedd5", soft: "#edcfaf",
        line: "#514039", dim: "#ae9380", amber: "#ffb460", ember: "#ff895c",
        peach: "#ffd79b", green: "#bdd296", coral: "#ff7862", muted: "#786053"
    }, theme || {}, variant || {});
}

function material(base, options) {
    const accent = Qt.color(options?.accent && options.accent !== "auto"
        ? options.accent : base.amber || "#e9bd87");
    const bg = mix("#101217", base.bg || "#191615", 0.76);
    const deep = mix("#080a0e", bg, 0.6);
    const panel = mix("#22252b", base.panel || "#312823", 0.73);
    const fg = mix("#f7f7f9", base.fg || "#ffedd5", 0.54);
    const soft = mix(fg, base.soft || "#d5cad1", 0.67);
    const dim = mix("#c2c6d1", base.dim || "#ae9380", 0.50);
    return Object.assign({}, base, {
        bg, panel, deep, fg, soft, dim,
        line: mix("#474c57", base.line || "#514039", 0.57),
        muted: mix(panel, dim, 0.72),
        control: mix(panel, deep, 0.34),
        hover: mix(panel, fg, 0.085),
        selected: mix(panel, accent, 0.17),
        focus: mix(accent, fg, 0.32),
        amber: accent,
        peach: mix("#fff5e6", accent, 0.34),
        ember: base.ember || "#91b9da",
        coral: "#faa798",
        ink: contrast(accent)
    });
}

function mix(background, color, amount) {
    return Qt.tint(background, Qt.alpha(color, amount));
}

function contrast(value) {
    const c = Qt.color(value);
    function linear(v) { return v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4); }
    return 0.2126 * linear(c.r) + 0.7152 * linear(c.g) + 0.0722 * linear(c.b) > 0.179
        ? "#171b24" : "#f5f7fc";
}

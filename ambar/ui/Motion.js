.pragma library

var curve = [0.22,0.07,0.19,1,1,1]

function edgeColor(left, palette, primary) {
    return left ? primary : (palette.ember || palette.soft || primary);
}

function edgeBackground(left, palette, accent) {
    return Qt.alpha(Qt.tint(palette.bg, Qt.alpha(accent, left ? 0.026 : 0.055)), 0.97);
}

function duration(options, base, limit) {
    const pace = options.motion ?? 360;
    if (!pace || !base) return 0;
    const factor = pace === 220 ? 0.48 : pace === 520 ? 0.80 : 0.63;
    return Math.min(limit, options.economy ? 170 : 320, Math.round(base * factor));
}

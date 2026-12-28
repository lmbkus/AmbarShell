.pragma library

var curve = [0.22,0.07,0.19,1,1,1]
var glide = [0.22,0.68,0.25,1,1,1]

function panelDuration(options, milliseconds) {
    return duration(options, milliseconds * 1.6, 340);
}

function workspaceDuration(options) {
    if (options.animations === false || options.motion === 0 || options.spaces === "off")
        return 0;
    return Math.round((options.spaces === "pan" ? 320 : 280) * (options.windowSpeed ?? 100) / 100);
}

function retarget(animation, position, goal, milliseconds) {
    animation.stop();
    const distance = Math.abs(goal - position);
    if (milliseconds <= 0 || distance < 0.002) {
        animation.target[animation.property] = goal;
        return;
    }
    animation.from = position;
    animation.to = goal;
    animation.duration = Math.max(1, Math.round(milliseconds * Math.sqrt(distance)));
    animation.start();
}

function wallDuration(options) {
    const base = options.wallMotion ?? 780;
    return duration(options, base, 640, options.economy ? 170 : 640);
}

function lockDuration(options) {
    return options.animations === false || options.motion === 0 ? 0 : options.lockMotion ?? 440;
}

function edgeScale(viewWidth, room, portion) {
    const maximum = Math.min(room / 416, (viewWidth - 20) / 422, 1.2);
    const medium = Math.max(0.82, Math.min(1, viewWidth * 0.41 / 442));
    const sizes = [medium - 0.08, medium, Math.min(1.2, medium + 0.16)];
    const index = portion === 35 ? 0 : portion === 50 ? 2 : 1;
    return Math.max(0.01, Math.min(sizes[index], maximum - (2 - index) * 0.045));
}

function duration(options, base, limit, ceiling = 320) {
    const pace = options.motion ?? 360;
    if (options.animations === false || !pace || !base) return 0;
    const factor = pace === 220 ? 0.48 : pace === 520 ? 0.80 : 0.63;
    return Math.min(limit, options.economy ? 170 : ceiling, Math.round(base * factor));
}

function fade(value, low, high) {
    const t = Math.max(0, Math.min(1, (value - low) / (high - low)));
    return t * t * (3 - 2 * t);
}

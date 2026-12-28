pragma ComponentBehavior: Bound
import QtQuick

Canvas {
    id: horizon
    required property var paletteData
    required property date now
    readonly property int minutes: now.getHours() * 60 + now.getMinutes()
    readonly property bool night: minutes < 360 || minutes >= 1080
    readonly property real phase: ((minutes + 360) % 720) / 720
    readonly property color sky: night ? "#1d203a" : Qt.tint("#281f32", Qt.alpha(paletteData.amber, 0.22))
    readonly property color light: night ? "#bfc9f7" : paletteData.peach
    readonly property color glow: night ? "#767cb2" : paletteData.amber
    readonly property color base: paletteData.deep
    readonly property string sceneKey: [width, height, minutes, sky, light, glow, base].join("|")
    property string paintedScene: ""
    onSceneKeyChanged: if (visible) requestPaint()
    onVisibleChanged: if (visible && paintedScene !== sceneKey) requestPaint()
    onAvailableChanged: if (available) requestPaint()

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        ctx.scale(width / 688, height / 132);
        ctx.beginPath();
        ctx.roundedRect(0, 0, 688, 132, 17, 17);
        ctx.clip();

        const cx = 316 + phase * 125;
        const cy = 78 - Math.sin(phase * Math.PI) * 36;
        const wash = ctx.createRadialGradient(cx, 88, 1, cx, 88, 238);
        wash.addColorStop(0, light);
        wash.addColorStop(0.33, glow);
        wash.addColorStop(0.92, sky);
        wash.addColorStop(1, sky);
        ctx.fillStyle = wash;
        ctx.fillRect(0, 0, 688, 132);

        let seed = 1553;
        function random() {
            seed = (seed * 16807) % 2147483647;
            return seed / 2147483647;
        }
        ctx.fillStyle = light;
        for (let i = 0; i < 105; ++i) {
            const x = random() * 688;
            const y = random() * 76;
            ctx.globalAlpha = (night ? 0.82 : 0.42) * random();
            ctx.fillRect(x, y, 1.3, 1.3);
        }
        ctx.globalAlpha = 1;
        ctx.beginPath();
        ctx.arc(cx, cy, 28, 0, Math.PI * 2);
        ctx.fillStyle = night ? "#f3f1ff" : "#fff0c7";
        ctx.fill();
        ctx.strokeStyle = Qt.alpha(light, 0.44);
        ctx.lineWidth = 0.75;
        for (const radius of [34, 40]) {
            ctx.beginPath();
            ctx.arc(cx, cy, radius, 0, Math.PI * 2);
            ctx.stroke();
        }

        function ridge(points, shade, texture) {
            ctx.fillStyle = shade;
            ctx.beginPath();
            ctx.moveTo(0, 132);
            for (let i = 1; i < points.length; ++i) {
                const start = points[i - 1];
                const end = points[i];
                for (let x = start[0]; x < end[0]; x += 1.5) {
                    const t = (x - start[0]) / (end[0] - start[0]);
                    const detail = Math.sin(x / 4) + Math.sin(x / 11) + 3 * (random() - 0.5);
                    ctx.lineTo(x, start[1] * (1 - t) + end[1] * t + texture * detail);
                }
            }
            ctx.lineTo(688, 132);
            ctx.closePath();
            ctx.fill();
        }
        ridge([[0,50],[180,45],[245,70],[281,52],[305,68],[321,63],[368,88],
            [394,79],[425,64],[444,68],[493,41],[540,79],[688,47]], Qt.tint(sky, Qt.alpha(glow, 0.38)), 0.85);
        ridge([[0,40],[154,23],[241,75],[261,68],[299,82],[312,80],[373,95],
            [448,76],[476,55],[509,66],[556,31],[688,50]], Qt.tint(sky, Qt.alpha(base, 0.48)), 0.93);
        const lake = ctx.createLinearGradient(0, 89, 0, 132);
        lake.addColorStop(0, Qt.tint(sky, Qt.alpha(glow, 0.70)));
        lake.addColorStop(1, base);
        ctx.fillStyle = lake;
        ctx.fillRect(0, 89, 688, 43);
        for (let i = 0; i < 112; ++i) {
            const depth = random();
            const span = 44 + depth * 96;
            ctx.fillStyle = Qt.alpha(light, (1 - depth) * random() * 0.8);
            ctx.fillRect(cx + (random() - 0.5) * span, 89 + depth * 41, 1 + random() * 16, 1);
        }
        ridge([[0,50],[146,53],[185,64],[227,58],[264,86],[305,98],[332,114],
            [380,132],[427,108],[466,93],[512,61],[556,77],[688,38]], base, 0.6);
        ctx.fillStyle = base;
        for (let i = 0; i < 140; ++i) {
            const left = i % 2 === 0;
            const t = random();
            const x = left ? 214 + t * 107 : 527 - t * 91;
            const bottom = 70 + 48 * t;
            const size = (9 + 35 * random()) * (1 - t * 0.82);
            ctx.beginPath();
            ctx.moveTo(x, bottom - size);
            for (let j = 1; j <= 4; ++j) {
                const w = size * (0.04 + j * 0.025);
                const y = bottom - size + j * size / 4;
                ctx.lineTo(x - w, y);
                ctx.lineTo(x + w, y);
                ctx.lineTo(x, y - size * 0.4);
            }
            ctx.fill();
        }
        const veil = ctx.createLinearGradient(0, 0, 688, 0);
        veil.addColorStop(0, Qt.alpha(base, 0.88));
        veil.addColorStop(0.26, Qt.alpha(base, 0.64));
        veil.addColorStop(0.44, Qt.alpha(base, 0));
        veil.addColorStop(0.65, Qt.alpha(base, 0));
        veil.addColorStop(0.83, Qt.alpha(base, 0.71));
        veil.addColorStop(1, Qt.alpha(base, 0.85));
        ctx.fillStyle = veil;
        ctx.fillRect(0, 0, 688, 132);
        paintedScene = sceneKey;
    }
}

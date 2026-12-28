.pragma library

const entries = [
    ["month","Calendar","calendar-days",1000,0,246,224],
    ["music","Now playing","music",0,1000,308,118],
    ["system","CPU & RAM","cpu",1000,1000,246,120],
    ["disk","Storage","hard-drive",1000,538,246,112],
    ["power","Battery","battery-medium",0,538,226,112],
    ["uptime","Uptime","timer",333,0,222,112],
    ["day","Day progress","sunrise",666,0,222,112],
    ["sound","Volume","volume-2",350,1000,220,112],
    ["network","Network","wifi",666,1000,220,112],
    ["world","UTC","globe",333,510,222,112],
    ["space","Workspace","panels-top-left",666,510,222,112],
    ["cava","CAVA","audio-lines",1000,1000,308,126],
    ["orbit","Orbit","orbit",1000,0,204,204],
    ["vinyl","Vinyl","disc-3",0,490,300,144],
    ["analog","Analog","clock",500,0,218,218],
    ["weather","Weather","cloud-sun",0,300,236,112],
    ["temp","CPU temp","thermometer",1000,320,220,112],
    ["brightness","Brightness","sun",350,770,220,112],
    ["memory","RAM","memory-stick",660,765,220,112],
    ["digital","Digital clock","clock",500,250,320,134],
    ["cpu","CPU","activity",660,315,220,112]
];

function spectrum(line) {
    const fields = line.trim().split(";");
    if (fields[fields.length-1] === "") fields.pop();
    if (fields.length !== 32 && fields.length !== 64 && fields.length !== 16) return null;
    const raw = [];
    for (const field of fields) {
        const value = Number(field);
        if (!field.trim() || !isFinite(value)) return null;
        raw.push(Math.max(0, Math.min(1, value/100)));
    }
    if (raw.length === 32) return raw;
    const next = [];
    for (let i = 0; i < 32; ++i)
        next.push(raw.length === 16 ? raw[i >> 1] : Math.max(raw[2*i], raw[2*i+1]));
    return next;
}

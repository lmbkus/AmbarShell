import QtQuick
import Quickshell.Io

Process {
    id: svc
    required property string base
    property var queue: []
    property var waiting: []
    property bool ready: false
    signal result(string op, var data)
    command: ["python3", "-B", "-u", base + "desktools.py"]
    stdinEnabled: true
    function request(op, data) {
        const line = JSON.stringify([op, data || {}]) + "\n";
        const tag = op === "day" ? {date: data.date, token: data.token, saved: "note" in data} : {};
        waiting.push({op, tag});
        if (ready && running) write(line);
        else {
            queue.push(line);
            if (!running) running = true;
        }
    }
    function receive(line) {
        const request = waiting.shift();
        if (!request) return;
        const {op, tag} = request;
        let reply;
        try {
            reply = JSON.parse(line);
            if (reply[0] !== op || !reply[1]) throw Error();
        } catch (error) {
            result(op, Object.assign(tag, {error: "Invalid reply. Try again."}));
            return;
        }
        result(op, reply[1]);
    }
    onStarted: {
        ready = true;
        for (const line of queue) write(line);
        queue = [];
    }
    onExited: {
        ready = false;
        const abandoned = waiting;
        queue = [];
        waiting = [];
        for (const item of abandoned) result(item.op, Object.assign(item.tag, {error: "Service stopped. Try again."}));
    }
    stdout: SplitParser { onRead: line => svc.receive(line) }
}

pragma ComponentBehavior: Bound
import QtQuick
import QtQml.Models
import Quickshell.Io

Image {
    id: frame
    readonly property string base: parent?.base || ""
    readonly property string video: parent?.video || ""
    onVideoChanged: source = ""
    fillMode: Image.PreserveAspectCrop
    cache: false
    mipmap: false
    Instantiator {
        model: frame.video && frame.base ? [frame.video] : []
        delegate: Process {
            id: decoder
            required property string modelData
            command: ["python3", "-Bu", frame.base + "liveframes.py", modelData]
            running: true
            stdout: SplitParser {
                onRead: line => {
                    if (line && decoder.modelData === frame.video)
                        frame.source = "data:image/jpeg;base64," + line;
                }
            }
            onExited: (code, status) => {
                if (frame.visible && frame.video === modelData && (code || status))
                    console.warn("Live wallpaper: FFmpeg stream stopped");
            }
        }
    }
}

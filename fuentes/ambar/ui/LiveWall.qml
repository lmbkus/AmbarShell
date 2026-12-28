import QtQuick
import QtMultimedia

Item {
    id: scene
    readonly property string video: parent?.video || ""
    property bool failed: false
    property bool started: false
    property double lastFrame: 0
    function fail(reason) {
        if (failed || !video) return;
        failed = true;
        const uri = video;
        console.warn("Live wallpaper", reason);
        Qt.callLater(() => {
            if (scene && scene.video === uri && scene.parent?.useFallback)
                scene.parent.useFallback();
        });
    }
    onVideoChanged: {
        failed = false;
        started = false;
        lastFrame = Date.now();
    }
    MediaPlayer {
        id: player
        source: scene.video
        loops: MediaPlayer.Infinite
        videoOutput: output
        onMediaStatusChanged: if (mediaStatus === MediaPlayer.LoadedMedia) play()
        onErrorOccurred: (error, message) => scene.fail(message)
    }
    Connections {
        target: output.videoSink
        function onVideoFrameChanged() {
            scene.started = true;
            scene.lastFrame = Date.now();
        }
    }
    Timer {
        interval: 1200
        repeat: true
        running: !!scene.video && scene.visible
        onTriggered: {
            if (Date.now() - scene.lastFrame >= 6000)
                scene.fail("No frames received, switching to FFmpeg");
        }
    }
    VideoOutput {
        id: output
        anchors.fill: parent
        fillMode: VideoOutput.PreserveAspectCrop
        opacity: scene.started && player.playbackState === MediaPlayer.PlayingState ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: scene.parent?.fadeTime ?? 0 } }
    }
}

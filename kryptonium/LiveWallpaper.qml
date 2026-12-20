import QtQuick
import QtMultimedia
import Quickshell

Item {
    id: lw
    property bool inLock: false
    readonly property string src: Config.liveCfg.path
    readonly property bool still: /\.(gif|webp|apng)$/i.test(src)
    readonly property bool fit: Config.liveCfg.fit === "fit"
    readonly property bool run: inLock ? !Config.liveBatPause : (!Lock.locked && !Config.liveBatPause)

    function snap() {
        if (inLock || !run || Config.liveFrameReady) return
        (lw.still ? ai : vo).grabToImage(r => { if (r.saveToFile(Config.liveFrame)) Config.liveFrameReady = true })
    }

    onSrcChanged: if (!inLock) Config.liveFrameReady = false
    onRunChanged: if (!still) { if (run) mp.play(); else mp.pause() }
    Component.onCompleted: if (!inLock) Quickshell.execDetached(["mkdir", "-p", Quickshell.env("HOME") + "/.cache/kryptonium"])

    Timer { id: snapT; interval: 1800; onTriggered: lw.snap() }

    AnimatedImage {
        id: ai
        anchors.fill: parent
        visible: lw.still
        source: lw.still && lw.src !== "" ? "file://" + lw.src : ""
        fillMode: lw.fit ? Image.PreserveAspectFit : Image.PreserveAspectCrop
        playing: lw.run
        onStatusChanged: if (status === Image.Ready && !lw.inLock) snapT.restart()
    }

    MediaPlayer {
        id: mp
        source: !lw.still && lw.src !== "" ? "file://" + lw.src : ""
        loops: MediaPlayer.Infinite
        playbackRate: Config.liveCfg.speed
        videoOutput: vo
        audioOutput: AudioOutput { muted: true }
        onMediaStatusChanged: if (mediaStatus === MediaPlayer.LoadedMedia) {
            if (lw.run) play()
            if (!lw.inLock) snapT.restart()
        }
    }
    VideoOutput {
        id: vo
        anchors.fill: parent
        visible: !lw.still
        fillMode: lw.fit ? VideoOutput.PreserveAspectFit : VideoOutput.PreserveAspectCrop
    }
}

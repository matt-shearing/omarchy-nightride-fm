import QtQuick
import Quickshell
import Quickshell.Io
import "Model.js" as Model

// Singleton player: one mpv process and one now-playing feed, shared by
// every per-monitor bar copy.
Item {
  id: root

  visible: false
  width: 0
  height: 0

  property var shell: null
  property var manifest: null
  property var pluginRegistry: null

  readonly property string pluginId: "contra.nightride"
  readonly property string pluginDir: {
    if (manifest && manifest.__sourceDir)
      return String(manifest.__sourceDir).replace(/\/$/, "")
    var u = Qt.resolvedUrl(".").toString()
    if (u.indexOf("file://") === 0) u = u.slice(7)
    return u.replace(/\/$/, "")
  }
  readonly property string playerBin: root.pluginDir + "/bin/nightride-player"
  readonly property string statePath: {
    var home = Quickshell.env("HOME") || ""
    var stateHome = Quickshell.env("XDG_STATE_HOME")
    var dir = (stateHome && stateHome !== "") ? stateHome : (home + "/.local/state")
    return dir + "/contra-nightride/state.json"
  }

  property var status: Model.emptyStatus()
  property var nowPlaying: ({})
  property var pending: []
  property string pendingTitle: ""

  readonly property bool running: status.running === true
  readonly property bool paused: status.paused === true
  readonly property bool playing: status.playing === true
  readonly property string stationId: status.station || ""
  readonly property real volume: Number(status.volume || 80)
  readonly property string format: status.format || "mp3"
  readonly property string error: status.error || ""
  readonly property var currentMeta: Model.metaFor(nowPlaying, stationId)
  readonly property string currentLine: Model.nowPlayingLine(currentMeta)
  readonly property var currentStation: Model.stationById(stationId)

  IpcHandler {
    target: "contra.nightride"
    function playPause(): string { root.toggle(); return "ok" }
    function play(): string { root.play(""); return "ok" }
    function pause(): string { root.pause(); return "ok" }
    function stop(): string { root.stop(); return "ok" }
    function station(id: string): string { root.play(id); return "ok" }
    function volume(value: string): string { root.setVolume(Number(value)); return "ok" }
    function status(): string {
      return JSON.stringify({
        ok: root.status.ok,
        running: root.running,
        paused: root.paused,
        playing: root.playing,
        station: root.stationId,
        volume: root.volume,
        format: root.format,
        error: root.error,
        nowPlaying: root.currentLine
      })
    }
  }

  function applyStatus(raw) {
    var next = Model.parseStatus(raw)
    if (!next.ok && !String(raw || "").trim()) return
    root.status = next
    if (root.playing && root.pendingTitle !== "") {
      var title = root.pendingTitle
      root.pendingTitle = ""
      root.run(["title", title])
    }
  }

  function run(args) {
    if (!args || args.length === 0) return
    if (args[0] === "status" && (playerProc.running || root.pending.length > 0))
      return
    if (playerProc.running) {
      root.pending.push(args)
      return
    }
    playerProc.command = [root.playerBin].concat(args)
    playerProc.running = true
  }

  function play(id, format) {
    var station = String(id || root.stationId || "nightride")
    var fmt = String(format || root.format || "mp3")
    root.run(["play", station, fmt])
  }

  function pause() { root.run(["pause"]) }
  function unpause() { root.run(["unpause"]) }
  function toggle() { root.run(["toggle"]) }
  function stop() { root.run(["stop"]) }

  function setVolume(value) {
    var n = Number(value)
    if (!isFinite(n)) return
    n = Math.max(0, Math.min(100, n))
    root.run(["volume", String(Math.round(n))])
  }

  function nudgeVolume(delta) {
    root.setVolume(root.volume + delta)
  }

  function setTitle(text) {
    var title = String(text || "").trim()
    if (title === "") title = "Nightride FM"
    if (playerProc.running) {
      root.pendingTitle = title
      return
    }
    root.run(["title", title])
  }

  function ingestMeta(line) {
    var row = Model.parseMetaLine(line)
    if (!row) return
    root.nowPlaying = Model.mergeMeta(root.nowPlaying, row)
    if (row.station === root.stationId && root.playing) {
      var label = Model.nowPlayingLine(row)
      if (label !== "") root.setTitle(label)
    }
  }

  function metaForStation(id) {
    return Model.metaFor(root.nowPlaying, id)
  }

  Process {
    id: playerProc
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.applyStatus(text)
    }
    onExited: {
      if (root.pending.length > 0) {
        var next = root.pending.shift()
        Qt.callLater(function() { root.run(next) })
      }
    }
  }

  Process {
    id: metaProc
    running: true
    command: [
      "curl", "-sN", "--no-buffer",
      "-H", "Accept: text/event-stream",
      "--max-time", "3600",
      Model.META_URL
    ]
    stdout: SplitParser {
      onRead: function(line) { root.ingestMeta(line) }
    }
    onExited: metaRestart.restart()
  }

  Timer {
    id: metaRestart
    interval: 1500
    repeat: false
    onTriggered: {
      if (!metaProc.running) metaProc.running = true
    }
  }

  FileView {
    id: stateFile
    path: root.statePath
    watchChanges: true
    printErrors: false
    onLoaded: root.applyStatus(text())
    onFileChanged: reload()
  }

  Timer {
    interval: 2500
    running: true
    repeat: true
    onTriggered: {
      if (!playerProc.running) root.run(["status"])
    }
  }

  Component.onCompleted: root.run(["status"])
}

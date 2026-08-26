import QtQuick
import qs.Commons

// Renders one of the shared spectrum styles. Levels come from the plugin
// service so every bar copy and the panel stay in step.
Item {
  id: root

  property string style: "off"
  property var levels: []
  property color foreground: Color.foreground
  property bool compact: false

  readonly property int barCount: compact ? 8 : 20
  readonly property var shown: subsample(levels, barCount)
  readonly property real energy: {
    var sum = 0
    var n = shown.length
    for (var i = 0; i < n; i++) sum += shown[i] * shown[i]
    return n > 0 ? Math.sqrt(sum / n) : 0
  }
  readonly property bool isOff: style === "off"
  readonly property bool isBars: style === "bars"
  readonly property bool isWave: style === "wave"
  readonly property bool isDots: style === "dots"
  readonly property bool isPulse: style === "pulse"

  visible: !isOff
  implicitWidth: compact ? Style.space(36) : Style.space(240)
  implicitHeight: compact ? Style.space(18) : Style.space(56)
  clip: true

  onShownChanged: Qt.callLater(paintNow)
  onEnergyChanged: if (isPulse) Qt.callLater(paintNow)
  onForegroundChanged: Qt.callLater(paintNow)
  onStyleChanged: Qt.callLater(paintNow)
  Component.onCompleted: paintNow()

  function paintNow() {
    if (isWave && wave) wave.requestPaint()
    if (isPulse && pulse) pulse.requestPaint()
  }

  function subsample(src, n) {
    var arr = src || []
    var out = []
    var i
    if (!n || n < 1) return out
    if (arr.length === 0) {
      for (i = 0; i < n; i++) out.push(0)
      return out
    }
    if (arr.length === n) {
      for (i = 0; i < n; i++)
        out.push(Math.max(0, Math.min(1, Number(arr[i]) || 0)))
      return out
    }
    for (i = 0; i < n; i++) {
      var idx = Math.floor(i * arr.length / n)
      out.push(Math.max(0, Math.min(1, Number(arr[idx]) || 0)))
    }
    return out
  }

  // --- bars ---------------------------------------------------------------
  Row {
    id: barsRow
    visible: root.isBars
    anchors.fill: parent
    spacing: root.compact ? 1 : Math.max(1, Style.space(2))

    Repeater {
      model: root.barCount
      Rectangle {
        required property int index
        width: {
          var gaps = barsRow.spacing * (root.barCount - 1)
          return Math.max(1, (barsRow.width - gaps) / root.barCount)
        }
        height: Math.max(root.compact ? 2 : 3, (root.shown[index] || 0) * barsRow.height)
        anchors.bottom: parent.bottom
        radius: width / 2
        color: root.foreground
        opacity: 0.35 + 0.65 * (root.shown[index] || 0)
      }
    }
  }

  // --- dots ---------------------------------------------------------------
  Item {
    visible: root.isDots
    anchors.fill: parent

    Repeater {
      model: root.barCount
      Rectangle {
        required property int index
        readonly property real level: root.shown[index] || 0
        width: root.compact ? 3 : 6
        height: width
        radius: width / 2
        color: root.foreground
        opacity: 0.25 + 0.75 * level
        x: (index + 0.5) * parent.width / root.barCount - width / 2
        y: (1 - level) * (parent.height - height)
      }
    }
  }

  // --- wave ---------------------------------------------------------------
  Canvas {
    id: wave
    visible: root.isWave
    anchors.fill: parent
    antialiasing: true
    onPaint: {
      var ctx = getContext("2d")
      var w = width
      var h = height
      var vals = root.shown
      ctx.clearRect(0, 0, w, h)
      if (!vals || vals.length < 2 || w < 2 || h < 2) return

      var mid = root.compact ? h * 0.92 : h * 0.52
      var amp = root.compact ? h * 0.85 : h * 0.46
      var n = vals.length
      ctx.strokeStyle = root.foreground
      ctx.lineWidth = root.compact ? 1.25 : 1.75
      ctx.lineJoin = "round"
      ctx.lineCap = "round"
      ctx.beginPath()
      for (var i = 0; i < n; i++) {
        var x = n === 1 ? 0 : i / (n - 1) * w
        var y = mid - vals[i] * amp
        if (i === 0) ctx.moveTo(x, y)
        else ctx.lineTo(x, y)
      }
      ctx.stroke()

      if (!root.compact) {
        ctx.globalAlpha = 0.22
        ctx.beginPath()
        for (var j = 0; j < n; j++) {
          var x2 = n === 1 ? 0 : j / (n - 1) * w
          var y2 = mid + vals[j] * amp * 0.85
          if (j === 0) ctx.moveTo(x2, y2)
          else ctx.lineTo(x2, y2)
        }
        ctx.stroke()
        ctx.globalAlpha = 1
      }
    }
  }

  // --- pulse --------------------------------------------------------------
  Canvas {
    id: pulse
    visible: root.isPulse
    anchors.fill: parent
    antialiasing: true
    onPaint: {
      var ctx = getContext("2d")
      var w = width
      var h = height
      ctx.clearRect(0, 0, w, h)
      if (w < 2 || h < 2) return
      var cx = w / 2
      var cy = h / 2
      var e = root.energy
      var rings = root.compact ? 3 : 4
      var maxR = Math.min(w, h) * (0.18 + 0.32 * e)
      ctx.strokeStyle = root.foreground
      ctx.fillStyle = root.foreground
      for (var i = rings; i >= 1; i--) {
        var t = i / rings
        var r = maxR * (0.35 + 0.65 * t) * (0.55 + 0.45 * e)
        ctx.globalAlpha = 0.12 + 0.28 * (1 - t) + 0.35 * e
        ctx.beginPath()
        ctx.arc(cx, cy, Math.max(1, r), 0, Math.PI * 2)
        ctx.stroke()
      }
      ctx.globalAlpha = 0.45 + 0.55 * e
      ctx.beginPath()
      ctx.arc(cx, cy, Math.max(1.2, maxR * 0.22), 0, Math.PI * 2)
      ctx.fill()
      ctx.globalAlpha = 1
    }
  }

}

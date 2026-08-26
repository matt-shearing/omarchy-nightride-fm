import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Ui
import "Model.js" as Model

Panel {
  id: root
  moduleName: "contra.nightride"
  ipcTarget: "contra.nightride"
  manageIpc: false

  readonly property var player: bar && bar.shell ? bar.shell.serviceFor("contra.nightride") : null
  readonly property bool showNowPlaying: setting("showNowPlaying", true) === true
  readonly property real maxLabelWidth: Number(setting("maxLabelWidth", 180))
  readonly property string defaultStation: String(setting("defaultStation", "nightride") || "nightride")
  readonly property string streamFormat: String(setting("format", "mp3")) === "ogg" ? "ogg" : "mp3"
  readonly property string visualizer: player ? player.visualizer : Model.normalizeVisualizer(setting("visualizer", "off"))

  readonly property bool playing: player ? player.playing : false
  readonly property bool running: player ? player.running : false
  readonly property string stationId: player ? player.stationId : ""
  readonly property var currentStation: Model.stationById(stationId) || Model.stationById(defaultStation)
  readonly property string currentLine: player ? player.currentLine : ""
  readonly property var allStations: Model.stations()
  readonly property var rows: Model.flatRows()

  property int focusIndex: 0
  property bool cursorActive: false

  readonly property color contentFg: bar ? bar.foreground : Color.foreground
  readonly property color dimFg: Qt.darker(contentFg, 1.45)
  readonly property color hoverFill: bar ? Style.hoverFillFor(bar.foreground, Color.accent) : "transparent"
  readonly property color selectedFill: bar ? Style.selectedFillFor(bar.foreground, Color.accent) : "transparent"
  readonly property string contentFont: bar ? bar.fontFamily : Style.font.family

  readonly property string glyphRadio: String.fromCodePoint(0xF0439)
  readonly property string glyphPlay: String.fromCodePoint(0xF040A)
  readonly property string glyphPause: String.fromCodePoint(0xF03E4)
  readonly property string glyphStop: String.fromCodePoint(0xF04DB)
  readonly property string glyphExternal: String.fromCodePoint(0xF03CC)
  readonly property string glyphWave: String.fromCodePoint(0xF147D)

  readonly property string chipLabel: {
    if (currentLine !== "") return currentLine
    return currentStation ? currentStation.name : "Nightride FM"
  }
  readonly property bool showChipLabel: {
    if (!showNowPlaying) return false
    if (!playing) return false
    if (bar && bar.vertical) return false
    return chipLabel !== ""
  }
  readonly property string tooltip: {
    var station = currentStation ? currentStation.name : "Nightride FM"
    if (currentLine !== "") {
      var state = playing ? "Playing" : (running ? "Paused" : "Stopped")
      return station + " · " + state + "\n" + currentLine
    }
    if (playing) return station + " · Playing"
    if (running) return station + " · Paused"
    return "Nightride FM"
  }

  implicitWidth: chip.implicitWidth
  implicitHeight: chip.implicitHeight

  function playStation(id) {
    if (!player) return
    var station = id || (allStations[focusIndex] ? allStations[focusIndex].id : defaultStation)
    player.play(station, streamFormat)
  }

  function playPause() {
    if (!player) return
    if (!running) player.play(stationId || defaultStation, streamFormat)
    else player.toggle()
  }

  function stop() {
    if (player) player.stop()
  }

  function openSite(id) {
    var url = Model.siteUrl(id || stationId || defaultStation)
    Qt.openUrlExternally(url)
  }

  function activateFocused() {
    var station = allStations[focusIndex]
    if (station) playStation(station.id)
  }

  function persistSettings(values) {
    var entry = { id: root.moduleName }
    for (var existing in root.settings)
      if (existing !== "id") entry[existing] = root.settings[existing]
    for (var key in values) entry[key] = values[key]
    root.settings = entry
    if (root.bar && root.bar.shell && typeof root.bar.shell.updateEntryInline === "function")
      root.bar.shell.updateEntryInline(root.moduleName, entry)
  }

  function cycleVisualizer() {
    if (!player) return
    player.cycleVisualizer()
    persistSettings({ visualizer: player.visualizer })
  }

  onStationIdChanged: {
    if (!cursorActive && stationId) focusIndex = Model.stationIndex(stationId)
  }

  Component.onCompleted: {
    var fromSettings = root.settings && root.settings.visualizer
    if (fromSettings && player)
      player.setVisualizer(fromSettings)
  }

  Row {
    id: chip
    spacing: Style.space(6)
    height: button.implicitHeight

    BarIconButton {
      id: button
      bar: root.bar
      text: root.glyphRadio
      useActiveColor: false
      foreground: root.playing ? root.contentFg : Qt.darker(root.contentFg, 1.9)
      tooltipText: root.tooltip
      onPressed: function(buttonCode) {
        if (buttonCode === Qt.MiddleButton) root.playPause()
        else if (buttonCode === Qt.RightButton) root.stop()
        else root.toggle()
      }
      onWheelMoved: function(delta) {
        if (!root.player) return
        root.player.nudgeVolume(delta > 0 ? 5 : -5)
      }
    }

    Visualizer {
      id: chipViz
      visible: root.visualizer !== "off" && root.playing && !(root.bar && root.bar.vertical)
      width: visible ? Style.space(36) : 0
      height: button.implicitHeight
      compact: true
      style: root.visualizer
      levels: root.player ? root.player.levels : []
      foreground: root.contentFg
      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        onClicked: function(mouse) {
          if (mouse.button === Qt.MiddleButton) root.playPause()
          else if (mouse.button === Qt.RightButton) root.stop()
          else root.toggle()
        }
        onWheel: function(wheel) {
          if (!root.player) return
          root.player.nudgeVolume(wheel.angleDelta.y > 0 ? 5 : -5)
          wheel.accepted = true
        }
      }
    }

    Text {
      visible: root.showChipLabel
      anchors.verticalCenter: parent.verticalCenter
      text: root.chipLabel
      textFormat: Text.PlainText
      color: root.contentFg
      font.family: root.contentFont
      font.pixelSize: Style.font.bodySmall
      elide: Text.ElideRight
      width: Math.min(implicitWidth, Math.max(40, root.maxLabelWidth))
      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        onClicked: function(mouse) {
          if (mouse.button === Qt.MiddleButton) root.playPause()
          else if (mouse.button === Qt.RightButton) root.stop()
          else root.toggle()
        }
        onWheel: function(wheel) {
          if (!root.player) return
          root.player.nudgeVolume(wheel.angleDelta.y > 0 ? 5 : -5)
          wheel.accepted = true
        }
      }
    }
  }

  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    centerOnBar: true
    focusTarget: keyCatcher
    contentWidth: panel.fittedContentWidth(Style.space(380))
    contentHeight: panel.fittedContentHeight(contentColumn.implicitHeight)

    PanelKeyCatcher {
      id: keyCatcher
      anchors.fill: parent

      onMoveRequested: function(dx, dy) {
        root.cursorActive = true
        var step = dy !== 0 ? dy : dx
        var count = root.allStations.length
        if (count === 0) return
        root.focusIndex = Math.max(0, Math.min(count - 1, root.focusIndex + step))
      }
      onActivateRequested: {
        if (root.cursorActive) root.activateFocused()
        else root.playPause()
      }
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }
      onTextKey: function(text) {
        if (text === "s" || text === "S") { root.stop(); return }
        if (text === "p" || text === "P") { root.playPause(); return }
        if (text === "o" || text === "O") { root.openSite(root.stationId); return }
        if (text === "v" || text === "V") { root.cycleVisualizer(); return }
        if (text >= "1" && text <= "9") {
          var slot = parseInt(text, 10) - 1
          if (slot < root.allStations.length) {
            root.cursorActive = true
            root.focusIndex = slot
            root.playStation(root.allStations[slot].id)
          }
        }
      }

      Column {
        id: contentColumn
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: Style.space(10)

        RowLayout {
          width: parent.width
          spacing: Style.space(8)

          Column {
            Layout.fillWidth: true
            spacing: Style.space(2)

            Text {
              text: "Nightride FM"
              color: root.contentFg
              font.family: root.contentFont
              font.pixelSize: Style.font.title
              font.bold: true
            }
            Text {
              width: parent.width
              text: root.currentLine !== ""
                ? root.currentLine
                : (root.currentStation ? root.currentStation.genre : "Synthwave radio")
              textFormat: Text.PlainText
              color: root.contentFg
              opacity: 0.6
              font.family: root.contentFont
              font.pixelSize: Style.font.bodySmall
              elide: Text.ElideRight
            }
          }

          Button {
            text: root.playing ? root.glyphPause : root.glyphPlay
            tooltipText: root.playing ? "Pause" : "Play"
            fontSize: Style.font.icon
            foreground: root.contentFg
            fontFamily: root.contentFont
            horizontalPadding: Style.spacing.controlPaddingX
            verticalPadding: Style.spacing.controlPaddingY
            bordered: true
            onClicked: root.playPause()
          }
          Button {
            text: root.glyphStop
            tooltipText: "Stop"
            fontSize: Style.font.icon
            foreground: root.contentFg
            fontFamily: root.contentFont
            horizontalPadding: Style.spacing.controlPaddingX
            verticalPadding: Style.spacing.controlPaddingY
            bordered: true
            onClicked: root.stop()
          }
          Button {
            text: root.glyphExternal
            tooltipText: "Open nightride.fm"
            fontSize: Style.font.icon
            foreground: root.contentFg
            fontFamily: root.contentFont
            horizontalPadding: Style.spacing.controlPaddingX
            verticalPadding: Style.spacing.controlPaddingY
            bordered: true
            onClicked: root.openSite(root.stationId)
          }
          Button {
            text: root.glyphWave
            tooltipText: "Visualizer · " + Model.visualizerName(root.visualizer)
              + " — click for " + Model.visualizerName(Model.nextVisualizer(root.visualizer))
            fontSize: Style.font.icon
            foreground: root.contentFg
            fontFamily: root.contentFont
            horizontalPadding: Style.spacing.controlPaddingX
            verticalPadding: Style.spacing.controlPaddingY
            bordered: true
            active: root.visualizer !== "off"
            onClicked: root.cycleVisualizer()
          }
        }

        RowLayout {
          width: parent.width
          spacing: Style.space(8)
          visible: root.player !== null

          Text {
            text: Math.round(root.player ? root.player.volume : 80) + "%"
            color: root.contentFg
            opacity: 0.6
            font.family: root.contentFont
            font.pixelSize: Style.font.caption
            Layout.preferredWidth: Style.space(36)
          }
          PanelSlider {
            Layout.fillWidth: true
            bar: root.bar
            minimum: 0
            maximum: 100
            step: 5
            integer: true
            value: root.player ? root.player.volume : 80
            onReleased: function(v) { if (root.player) root.player.setVolume(v) }
          }
        }

        Visualizer {
          width: parent.width
          height: root.visualizer === "off" ? 0 : Style.space(56)
          visible: root.visualizer !== "off"
          compact: false
          style: root.visualizer
          levels: root.player ? root.player.levels : []
          foreground: root.contentFg
        }

        Text {
          visible: root.player && root.player.error !== ""
          width: parent.width
          text: root.player ? root.player.error : ""
          color: root.contentFg
          wrapMode: Text.WordWrap
          font.family: root.contentFont
          font.pixelSize: Style.font.bodySmall
        }

        Repeater {
          model: root.rows
          delegate: Column {
            id: rowRoot
            required property var modelData
            required property int index
            width: parent.width
            spacing: Style.space(2)

            readonly property var station: rowRoot.modelData.station
            readonly property bool current: root.stationId === rowRoot.station.id
            readonly property bool selected: root.cursorActive && root.focusIndex === rowRoot.modelData.index
            readonly property var meta: root.player ? root.player.metaForStation(rowRoot.station.id) : null
            readonly property string line: Model.nowPlayingLine(rowRoot.meta)

            PanelSectionHeader {
              visible: rowRoot.modelData.showHeader
              text: rowRoot.modelData.groupName
              foreground: root.contentFg
              fontFamily: root.contentFont
              topPadding: rowRoot.modelData.index === 0 ? 0 : Style.space(8)
            }

            Item {
              width: parent.width
              height: rowCol.implicitHeight + Style.space(10)

              Rectangle {
                anchors.fill: parent
                radius: Style.space(6)
                color: rowRoot.selected ? root.hoverFill
                  : (rowRoot.current ? root.selectedFill : "transparent")
              }

              Column {
                id: rowCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: Style.space(10)
                anchors.rightMargin: Style.space(10)
                spacing: 0

                Text {
                  width: parent.width
                  text: rowRoot.station.name
                  textFormat: Text.PlainText
                  color: root.contentFg
                  font.family: root.contentFont
                  font.pixelSize: Style.font.bodySmall
                  font.bold: rowRoot.current
                  elide: Text.ElideRight
                }
                Text {
                  width: parent.width
                  text: rowRoot.line !== "" ? rowRoot.line : rowRoot.station.genre
                  textFormat: Text.PlainText
                  color: root.contentFg
                  opacity: 0.55
                  font.family: root.contentFont
                  font.pixelSize: Style.font.caption
                  elide: Text.ElideRight
                }
              }

              MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                onClicked: root.playStation(rowRoot.station.id)
                onEntered: {
                  root.cursorActive = true
                  root.focusIndex = rowRoot.modelData.index
                }
              }
            }
          }
        }
      }
    }
  }
}

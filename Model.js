.pragma library

var STREAM_BASE = "https://stream.nightride.fm"
var SITE_BASE = "https://nightride.fm"
var META_URL = "https://nightride.fm/meta"
var PATREON_URL = "https://www.patreon.com/nightridefm"

var GROUPS = [
  {
    id: "nightride",
    name: "Nightride FM",
    stations: [
      { id: "nightride", name: "Nightride FM", genre: "Synthwave / Retrowave / Outrun" },
      { id: "chillsynth", name: "Chillsynth FM", genre: "Chillsynth / Chillwave / Instrumental" },
      { id: "datawave", name: "Datawave FM", genre: "Glitchy synthwave / IDM / Retro computing" },
      { id: "spacesynth", name: "Spacesynth FM", genre: "Spacesynth / Space disco / Vocoder Italo" },
      { id: "darksynth", name: "Darksynth", genre: "Darksynth / Cyberpunk / Synthmetal" },
      { id: "horrorsynth", name: "Horrorsynth", genre: "Horrorsynth / Witch house" },
      { id: "ebsm", name: "EBSM", genre: "EBSM / Industrial / Clubbing" }
    ]
  },
  {
    id: "rekt",
    name: "Rekt Network",
    stations: [
      { id: "rekt", name: "Rekt", genre: "Drum & bass / Dubstep / Techno / Trance" },
      { id: "rektory", name: "Rektory", genre: "1930s jazz / Swing" },
      { id: "rektify", name: "Rektify", genre: "Lo-fi / Hip-hop / Chill" },
      { id: "d-notive", name: "D-Notive", genre: "Synthpop / Eighties" }
    ]
  }
]

function groups() {
  return GROUPS
}

function stations() {
  var out = []
  for (var g = 0; g < GROUPS.length; g++) {
    var list = GROUPS[g].stations
    for (var i = 0; i < list.length; i++) out.push(list[i])
  }
  return out
}

function flatRows() {
  var out = []
  for (var g = 0; g < GROUPS.length; g++) {
    var list = GROUPS[g].stations
    for (var i = 0; i < list.length; i++) {
      out.push({
        station: list[i],
        groupName: GROUPS[g].name,
        groupId: GROUPS[g].id,
        index: out.length,
        showHeader: i === 0
      })
    }
  }
  return out
}

function stationById(id) {
  var want = String(id || "")
  var list = stations()
  for (var i = 0; i < list.length; i++) {
    if (list[i].id === want) return list[i]
  }
  return null
}

function stationIndex(id) {
  var want = String(id || "")
  var list = stations()
  for (var i = 0; i < list.length; i++) {
    if (list[i].id === want) return i
  }
  return 0
}

function streamUrl(id, format) {
  var ext = String(format || "mp3") === "ogg" ? "ogg" : "mp3"
  return STREAM_BASE + "/" + encodeURIComponent(String(id || "nightride")) + "." + ext
}

function siteUrl(id) {
  var station = stationById(id)
  if (!station) return SITE_BASE
  return SITE_BASE + "/?station=" + encodeURIComponent(station.id)
}

function nowPlayingLine(meta) {
  if (!meta || typeof meta !== "object") return ""
  var artist = String(meta.artist || "").trim()
  var title = String(meta.title || "").trim()
  if (artist && title) return artist + " — " + title
  return title || artist
}

function emptyStatus() {
  return {
    ok: false,
    running: false,
    paused: false,
    playing: false,
    station: "",
    volume: 80,
    format: "mp3",
    error: ""
  }
}

function parseStatus(raw) {
  try {
    var data = JSON.parse(String(raw || "").trim())
    if (!data || typeof data !== "object") return emptyStatus()
    var running = data.running === true
    var paused = data.paused === true
    var volume = Number(data.volume)
    if (!isFinite(volume)) volume = 80
    volume = Math.max(0, Math.min(100, volume))
    var format = String(data.format || "mp3") === "ogg" ? "ogg" : "mp3"
    return {
      ok: data.ok === true,
      running: running,
      paused: paused,
      playing: running && !paused,
      station: String(data.station || ""),
      volume: volume,
      format: format,
      error: String(data.error || "")
    }
  } catch (e) {
    return emptyStatus()
  }
}

function parseMetaLine(line) {
  var s = String(line || "").replace(/^\uFEFF/, "").trim()
  if (s.indexOf("data:") !== 0) return null
  var payload = s.slice(5).trim()
  if (payload === "" || payload === "keepalive") return null
  try {
    var data = JSON.parse(payload)
    var row = Array.isArray(data) ? data[0] : data
    if (!row || typeof row !== "object") return null
    var station = String(row.station || "").trim()
    if (!station) return null
    return {
      station: station,
      artist: String(row.artist || "").trim(),
      title: String(row.title || "").trim(),
      trackId: String(row.track_id || "").trim()
    }
  } catch (e) {
    return null
  }
}

function mergeMeta(map, row) {
  var next = {}
  if (map && typeof map === "object") {
    for (var key in map) next[key] = map[key]
  }
  if (row && row.station)
    next[row.station] = { artist: row.artist, title: row.title, trackId: row.trackId }
  return next
}

function metaFor(map, stationId) {
  if (!map || typeof map !== "object") return null
  var row = map[String(stationId || "")]
  return row && typeof row === "object" ? row : null
}

var VISUALIZERS = [
  { id: "off", name: "Off" },
  { id: "bars", name: "Bars" },
  { id: "wave", name: "Wave" },
  { id: "dots", name: "Dots" },
  { id: "pulse", name: "Pulse" }
]

function normalizeVisualizer(id) {
  var s = String(id || "").toLowerCase()
  for (var i = 0; i < VISUALIZERS.length; i++) {
    if (VISUALIZERS[i].id === s) return s
  }
  return "off"
}

function visualizerName(id) {
  var want = normalizeVisualizer(id)
  for (var i = 0; i < VISUALIZERS.length; i++) {
    if (VISUALIZERS[i].id === want) return VISUALIZERS[i].name
  }
  return "Off"
}

function nextVisualizer(id) {
  var want = normalizeVisualizer(id)
  for (var i = 0; i < VISUALIZERS.length; i++) {
    if (VISUALIZERS[i].id === want)
      return VISUALIZERS[(i + 1) % VISUALIZERS.length].id
  }
  return "bars"
}

function parseLevels(line) {
  var parts = String(line || "").split(";")
  var next = []
  for (var i = 0; i < parts.length; i++) {
    if (parts[i] === "") continue
    var value = parseInt(parts[i], 10)
    next.push(isNaN(value) ? 0 : Math.max(0, Math.min(1, value / 100)))
  }
  return next
}

function parseVisualizerFile(raw) {
  try {
    var data = JSON.parse(String(raw || "").trim())
    if (!data || typeof data !== "object") return "off"
    return normalizeVisualizer(data.style || data.visualizer)
  } catch (e) {
    return "off"
  }
}

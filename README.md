# Nightride FM for Omarchy

![Nightride FM station list in the Omarchy bar](preview.png)

Play [Nightride FM](https://nightride.fm) from the Omarchy bar. No browser tab.

This plugin is unofficial and is not affiliated with Nightride FM. It talks to the same public streams and now-playing feed the website uses. Support the station on [Patreon](https://www.patreon.com/nightridefm) if you listen.

## Install

```sh
omarchy plugin add https://github.com/matt-shearing/omarchy-nightride-fm.git --enable
```

That clones the plugin and can place the chip in the centre of the bar. Move it with `omarchy bar move contra.nightride --section left`.

Needs `mpv`, `mpv-mpris`, `socat`, `jq`, `curl`, and `parec`. All of those ship with Omarchy.

## Use

- **Click** the chip — open the station list
- **Middle-click** — play or pause
- **Right-click** — stop
- **Scroll** — volume
- In the panel, click a station to play it. **1–9** jump to the first nine stations. **Space** or **Enter** plays the highlighted row. **P** play/pause, **S** stop, **O** opens the station on nightride.fm. **V** cycles the visualizer.
- Waveform button in the panel header: **Off → Bars → Wave → Dots → Pulse → Off**. Off draws nothing and does not capture audio. The same style appears on the bar chip while a station is playing.

While a station is playing, the chip shows the current artist and title (turn that off in the widget settings). The same now-playing line appears on every station row, so you can see what each channel is on before you switch.

Playback is a dedicated `mpv` process, so it keeps going if you restart the shell, and it shows up in the ordinary Media chip through MPRIS.

## Stations

**Nightride FM:** Nightride, Chillsynth, Datawave, Spacesynth, Darksynth, Horrorsynth, EBSM.

**Rekt Network** (same stream server and metadata feed; the website switches this set with the logo): Rekt, Rektory, Rektify, D-Notive.

Live DJ archives, chat, the equaliser, and Milkdrop stay on the website. **O** in the panel, or the arrow button in the header, opens the current station there.

## Settings

In **Setup > Bar**, on the Nightride FM widget:

- **Show now-playing on the bar** — artist and title next to the icon while playing
- **Bar label width** — how wide that title may run
- **Default station** — used the first time you press play
- **Stream format** — `mp3` is 320 kbps, matching the site; `ogg` is Opus. The player falls back to the other format if the first does not open.
- **Visualizer** — Off, Bars, Wave, Dots, or Pulse. Same control as the waveform button in the panel.

Last station and volume are remembered in `~/.local/state/contra-nightride/state.json`.

## Command line

```sh
omarchy-shell shell toggle contra.nightride
omarchy-shell contra.nightride playPause
omarchy-shell contra.nightride station chillsynth
omarchy-shell contra.nightride volume 70
omarchy-shell contra.nightride stop
omarchy-shell contra.nightride cycleVisualizer
omarchy-shell contra.nightride visualizer bars
omarchy-shell contra.nightride status
```

The player helper, for debugging:

```sh
~/.config/omarchy/plugins/contra.nightride/bin/nightride-player status
~/.config/omarchy/plugins/contra.nightride/bin/nightride-player play nightride
```

## Uninstall

```sh
omarchy plugin remove contra.nightride
```

That does not delete `~/.local/state/contra-nightride/`. Stop playback first if the chip is gone and the stream is still running: `pkill -f contra-nightride` or `nightride-player stop` from the plugin directory before you remove it.

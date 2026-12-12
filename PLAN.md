# Plan: XP-Pen tablet widget

Status: built with option 1 (kernel driver plus Hyprland) for the Star G640,
which has no express keys. The card under the calendar and per-app profiles
were left out; pressure curves and pen buttons would need option 2.

## What is there today

- The tablet shows up as `hanvon-ugee-6-inch-pentablet-pen`, driven by the
  kernel's `hid-uclogic` driver (XP-Pen is UGEE's brand). It was not plugged in
  when this was written, so the model and button count are still unknown.
- `blob-toggle-tablet` maps the pen to all monitors, one monitor, or whichever
  monitor has focus (`blob-tablet-follow` watches Hyprland for that), and the
  Control Centre's Tablet Lock tile toggles it.
- Hyprland can set per tablet: output, active area (`region_position`,
  `region_size`), rotation (`transform`), left handed, and relative mode. It
  has no pressure curve and cannot bind the pad's express keys.
- OpenTabletDriver is not installed. It is a user-space driver that adds
  pressure curves, express key and pen button bindings, and per-app profiles,
  with a daemon and an `otd` command line to read and change settings.

## Decision needed: which driver

1. Kernel driver plus Hyprland (no new packages). The widget can do: monitor
   mapping, active area, keep aspect ratio, rotation, left handed, relative
   mode. It cannot do pressure curves or express keys.
2. OpenTabletDriver (`opentabletdriver` from the AUR). Everything in 1, plus a
   pressure curve, pen button and express key bindings, and saved profiles. It
   takes the tablet over from the kernel driver, which may mean blacklisting
   `hid-uclogic` so the two do not both grab it, and it needs its user daemon
   running.

Recommended: 2 if you want express keys or a pressure curve, otherwise 1.

## The widget (both options)

Control Centre: the Tablet Lock tile becomes a Tablet tile that opens the
panel; right-click keeps the quick follow/all toggle. A small card under the
calendar appears only while the tablet is plugged in.

Panel `blob.tablet` (`shell/plugins/panels/tablet/`):

- Header: tablet name, connected or not, pen in range or not.
- Screen: buttons for All monitors, Follow focus, and each monitor by name.
- Active area: a drawing of the tablet surface with a draggable, resizable
  rectangle; Full area, Keep aspect ratio of the mapped screen, and presets
  (full, center 75%, center 50%).
- Orientation: 0, 90, 180, 270 and Left handed.
- Mode: Absolute or Relative (mouse-like), with relative speed.
- Live test: a small canvas you can draw on to check pressure and tilt.
- Option 2 only: pressure curve editor (draggable curve with min and max
  pressure), pen buttons (lower, upper: right click, middle click, eraser,
  key combo, off), express keys (each one a key combo or a Blob action such
  as undo, brush size, pan), and profiles per app (Krita, GIMP, Inkscape, Xournal++)
  switched automatically from the focused window class.

## Back end

- `bin/blob-tablet` (Python): `status` (device, mapping, area, rotation, pen
  in range), `set <key> <value>`, `profiles`, `apply`.
- Settings in `~/.local/state/blob/tablet.json`; applied at login and when the
  tablet is plugged in (a udev-triggered user unit, or `blob-tablet-follow`
  watching Hyprland's device events).
- Option 1 writes through `hyprctl eval hl.device(...)`, the same way
  `blob-toggle-tablet` already does, and folds the follow daemon into the new
  command so there is one place that maps the tablet.
- Option 2 drives OTD through `otd` (apply settings JSON, list tablets, set
  area, set bindings), and starts `opentabletdriver.service` as a user unit.
- Device name stops being hard coded: found from `hyprctl devices -j` by
  matching `ugee`, `xp-pen` or `hanvon` in the tablet list.

## Files

- `bin/blob-tablet`, `shell/plugins/panels/tablet/` (Tablet.qml, TabletStore,
  TabletContent, AreaEditor, ScreenPicker, PressureCurve and ButtonMap for
  option 2, TestCanvas), Control Centre tile and card, menu entries, docs in
  `docs/shell.md` and `docs/commands.md`.
- `blob-toggle-tablet` and `blob-tablet-follow` kept as thin wrappers so
  existing bindings keep working.

## Questions

1. Which model is it (for example Deco Mini7, Deco 01, Star G640)? How many
   express keys does it have?
2. Option 1 or 2?
3. Which drawing apps do you use, for per-app profiles?
4. Should the tablet follow the focused monitor by default when plugged in?

---

# Plan: Headphones, Voice Recorder, Keybinds

Status: all three built. Changes from this plan:

- Keybinds: the panel and `blob-keybinds` already existed with add, edit,
  disable and restore, so only conflict detection was added to them.
- Voice recorder: the clean input is the RNNoise "Noise Suppressed Microphone"
  this setup already ships, or HushMic's when it is installed.
- Headphones: the Bluetooth panel hook was left out; the panel opens from the
  quick settings card or `blob-shell shell toggle blob.headphones`.

Three new pieces. The WH-1000XM4 widget is planned in detail and waits for your
go-ahead. The recorder and the keybind manager are smaller and follow the same
patterns as the existing cards and overlays.

---

## 1. WH-1000XM4 widget

### Goal

A Headphones panel matching the mockup: noise cancelling mode, equalizer, DSEE
Extreme, Speak-to-Chat, pause when taken off, voice guidance, auto power off,
battery, codec, firmware, and a switch to hand the control session to a phone.

### How it talks to the headphones

Over Bluetooth, from Python, with no extra packages and no compile step.

- `/usr/bin/python3` on this machine has Bluetooth sockets and `python-dbus` +
  `python-gobject` installed. The `python3` from mise on your PATH does not, so
  the script pins `#!/usr/bin/python3` like the other Python commands in `bin/`.
- A Rust backend would work the same way but adds a cargo build to install and
  updates. Python keeps it a single file in `bin/` that you can read and edit.
- Connection goes through BlueZ over D-Bus: the daemon registers a client
  profile for Sony's control service UUID `96CC203E-5068-46AD-B32D-E316F5E069BA`
  and asks BlueZ to connect it. BlueZ does the service lookup and hands back the
  open RFCOMM socket. This avoids guessing channel numbers and the deprecated
  `sdptool`.

### Protocol (from Gadgetbridge's Sony implementation, which lists the XM4)

Framing:

- Frame: `3E` + escaped(`type`, `seq`, `length` 4 bytes big endian, `payload`)
  + escaped(`checksum`) + `3C`
- Checksum: sum of the unescaped bytes from `type` to the end of the payload,
  mod 256
- Escape: `3C`, `3D`, `3E` become `3D` followed by the byte AND `0xEF`. On
  read, `3D x` becomes `x OR 0x10`
- Types: `01` ACK, `0C` command, `0E` command (second table, used for voice
  guidance)
- Every command from the headphones is answered with an ACK whose seq is
  `1 - seq`. Requests go out one at a time, and the next one is sent when the
  ACK for the previous arrives. The host seq follows the seq of the ACKs it
  receives.
- Handshake: send `00 00`. A 4-byte reply means protocol v1. An 8-byte reply
  means v2, which is used by the XM5 and the WF earbuds. If the XM4 answers with
  8 bytes, the panel shows "unsupported protocol" rather than sending v1 bytes.

Controls (payload bytes, v1):

| Control | Read | Write | Reply / notify |
| --- | --- | --- | --- |
| Battery | `10 00` | - | `11`/`13`: level byte 2, charging byte 3 |
| Codec | `18 00` | - | `19`/`1B`: byte 2 = `01` SBC, `02` AAC, `10` LDAC, `20` aptX, `21` aptX HD |
| Firmware | `04 02` | - | `05 02 len ascii` |
| NC / Wind / Ambient / Off | `66 02` | `68 02 A 02 C 01 focus level` | `67`/`69` |
| Equalizer preset | `56 01` | `58 01 preset 00` | `57`/`59`: preset byte 2 |
| DSEE Extreme | `E6 02` | `E8 02 00 on` | `E7`/`E9` |
| Speak-to-Chat | `F6 05` | `F8 05 01 on` | `F7`/`F9` |
| Pause when taken off | `F6 03` | `F8 03 00 on` | `F7`/`F9` |
| Auto power off | `F6 04` | `F8 04 01 b1 b2` | `F7`/`F9` |
| Voice guidance (type `0E`) | `46 01 01` | `48 01 01 on` | `47`/`49` |

In the ambient write, `A` is `00` for Off and `11` otherwise, and `C` is `02`
for NC, `01` for Wind and `00` for Ambient or Off. `level` (0 to 20) and
`focus` (voice) only apply to Ambient.

- Equalizer presets: Off `00`, Bright `10`, Excited `11`, Mellow `12`, Relaxed
  `13`, Vocal `14`, Treble Boost `15`, Bass Boost `16`, Speech `17`, Manual
  `A0`, Custom 1 `A1`, Custom 2 `A2`
- Auto power off: Never `11 00`, 5 min `00 00`, 30 min `01 01`, 1 h `02 02`,
  3 h `03 03`, When taken off `10 00`

The headphones push the notify codes on their own when something changes on
the device (for example, pressing the NC button), so the panel stays in sync
without polling.

### Pieces

| File | Role |
| --- | --- |
| `bin/blob-headphones` | Python. `daemon` keeps the session. `status` prints state JSON. `set <control> <value>`, `hold` and `release` send commands to the daemon |
| `bin/blob-headphones` (internal) | Protocol class (framing, ACK, request queue), BlueZ profile glue, state store, unix socket in `$XDG_RUNTIME_DIR/blob/headphones.sock` |
| `shell/plugins/panels/headphones/HeadphonesStore.qml` | Reads `status`, listens for state pushes from the daemon, sends `set` |
| `shell/plugins/panels/headphones/Headphones.qml` | The panel from the mockup: header with battery and mode, Listening buttons, Sound, Speak-to-Chat, Headphones sections, footer with codec, firmware and log level |
| `shell/plugins/panels/headphones/HeadphonesCard.qml` | Compact quick settings card, shown only while the XM4 is connected: mode buttons and battery. Clicking it opens the panel |
| `shell/plugins/panels/headphones/manifest.json` | Overlay plugin `blob.headphones` |
| `default/hypr/autostart.lua` | Start `blob-headphones daemon` with the session |
| `docs/shell.md`, `docs/commands.md` | Usage, controls, troubleshooting |

### Behaviour

- The daemon watches BlueZ. When a device whose name matches `WH-1000XM4`
  connects, it opens the control session, runs the handshake, and reads every
  setting once. When the headphones disconnect, it clears the state.
- Session held (the mockup's last switch): on by default. Turning it off closes
  the control session so the Sony app on your phone can take over. Audio is not
  affected. Turning it back on reconnects.
- Log level (footer): errors only by default, or verbose to
  `~/.local/state/blob/headphones.log` for debugging the protocol.
- The panel also opens from the Bluetooth panel's row for the headphones, and
  through `blob-shell shell toggle blob.headphones`.

### Risks

- I can't test against real headphones from here. The first run may need a
  round of fixes from your `verbose` log.
- If the XM4 firmware answers the handshake with v2 (8 bytes), the v1 table
  above won't apply. The daemon logs the reply so the v2 path can be added.
- Only one control session at a time: while the panel holds it, the phone app
  can't connect. That is what the Session switch is for.

### Steps

1. `bin/blob-headphones`: framing and protocol class, then BlueZ connection,
   then the daemon socket and state JSON
2. `HeadphonesStore.qml` and the panel, section by section from the mockup
3. Quick settings card and the Bluetooth panel hook
4. Autostart, docs, checklist

---

## 2. Voice recorder

- `bin/blob-voice-recorder`: `start [source]` records with `pw-record` (48 kHz
  mono, FLAC) into `~/Music/Recordings/`, `stop`, `status` (JSON: recording,
  elapsed, source, latest file), `play <file>`. If HushMic is installed, also
  `clean on|off` and `status` reports its model, rate and attenuation.
- Quick settings card matching the mockup: header tile with the input source
  and format, state line with a timer, Start / Stop recording button, latest
  recording with Original and Cleaned playback and an open-folder button.
- The Clean microphone section shows only when HushMic is installed. Otherwise
  it shows a one-line hint to install it. Cleaned playback appears when the
  recording was made through the HushMic source.
- Card placement: right column under the SSH card.

## 3. Keybinds manager

- Overlay `blob.keybinds` (`Super + Shift + K` already opens "Manage
  keybindings", so it takes over that binding).
- Reads every `o.bind`, `o.bind_toggle` and `hl.unbind` from
  `default/hypr/bindings/*.lua` and `~/.config/hypr/bindings.lua`, plus the
  live list from `hyprctl binds` for anything bound elsewhere.
- List grouped by file with search. Each row: keys, description, command,
  source (default or yours).
- Edit or add: a form with a key recorder (press the combo), description and
  command. Changes are written only to `~/.config/hypr/bindings.lua`: editing a
  default adds `hl.unbind(...)` plus a new `o.bind(...)`, so defaults stay
  untouched. Then `hyprctl reload`.
- Conflicts: the same normalized key combo bound more than once after unbinds
  are applied. Conflicting rows show a warning and a filter for "conflicts
  only". The form warns before saving a combo that is already taken.
- `bin/blob-keybinds`: `list` (JSON with conflicts), `set`, `remove`. The
  panel calls it so the Lua editing lives in one place.

## Order

1. Keybinds manager and voice recorder (no hardware unknowns)
2. WH-1000XM4 widget, after you approve section 1

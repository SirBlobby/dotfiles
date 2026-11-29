# The shell

`blob-shell` is one long-running Quickshell process hosting the bar, panels,
notifications, lock screen, OSD, and both menus. Everything runs inside it as a
plugin, so summoning a panel is an IPC call into a process that is already up.

## Layout

```
shell/
  shell.qml            entry point
  Commons/             Style, Colors, Border, Util
  Ui/                  shared components
  services/            plugin registry, bar widget registry, app library
  plugins/
    bar/               the bar and its widgets
    menu/              both menus
    notifications/     daemon, popups, DND, history
    notification-center/
    agents/            Claude Code usage limits and token stats
    lock/  polkit/  osd/  background/  clipboard/  emojis/
    image-picker/  reminders/
    panels/            audio bluetooth clock disk-speedtest monitor network
                       power quick-settings sysmon weather wifiqr world-clock
                       world-weather traffic netbird
    services/          battery idle media nightlight
```

First-party plugins are discovered under `shell/plugins` at a depth of two or
three and are enabled without being listed anywhere. Third-party plugins live in
`~/.config/blob/plugins/<id>/` and are enabled through `shell.json`.

## Config

`shell.json` is the whole bar config. It hot-reloads on save, and dragging a bar
widget rewrites `~/.config/blob/shell.json` directly, so after rearranging by
hand copy it back:

```
cp ~/.config/blob/shell.json shell.json
```

`./install.sh --check` reports the drift.

Defaults live at `config/blob/shell.json`. A valid user file replaces them
entirely rather than merging.

## Bar layout

| Section | Widgets |
| --- | --- |
| left | `blob.menu`, `blob.workspaces` |
| center | `blob.clock` (anchored), `blob.system-update` |
| right | `blob.tray`, `blob.agents`, `blob.bluetooth`, `blob.network`, `blob.audio`, `blob.monitor`, `blob.power`, `blob.notifications` |

`blob.clock` and `blob.notifications` are `type: "command"` modules, which is how
they carry their own click actions: the clock opens quick settings on left click,
the shell's calendar on middle, and the timezone picker on right; the bell opens
the notification centre on left and toggles silencing on right. The bell runs
`blob-notification-bell` every 3 seconds and turns into a crossed-out bell while
notifications are silenced.

The centre module named by `centerAnchor` cannot be dragged out of the centre.
Every other widget still reorders.

## Clock and Weather

`blob.world-clock` (shown as Clock) is an overlay rather than a bar widget. Quick
settings shows a compact card to the right of the control centre with your city
and the next few
cities, each with a dot for whether it is a decent hour to call. Clicking the
card, or `Super + Ctrl + Alt + E`, opens the full view in the middle of the
focused screen: the globe, place search, the people in each city, and a 24-hour
call strip per city. Cities, people, the home city, 12/24 hours, and °F/°C are
kept in `~/.local/state/blob/settings/world-clock.json`, so reinstalling never
touches them. A world clock entry left in an older `shell.json` bar layout is
copied into that file the first time it is missing.

The Time shift slider under the home city moves every clock up to 12 hours
either way in 15-minute steps, so you can see what time it will be, or was,
everywhere at once. The call-hour dots, the call strips, and the day and
night on the globe follow it. `[` and `]` shift by an hour, `{` and `}` by 15
minutes, and `0` or Back to now returns to the present. Each time the view
opens it starts at now. Offsets stay the ones in force today, so a daylight
saving change inside the shifted window is not applied.

`blob.world-weather` (shown as Weather) reads the same cities and shows weather
only. Its card sits to the left of the control centre in quick settings, in place
of the old single-location weather card, with each city's conditions, current
temperature, and today's high and low. Clicking it opens the full view: a card per
city with the conditions, temperature, feels-like, high and low, wind, humidity,
chance of rain, sunrise and sunset, and the next three days. One Open-Meteo
request covers every city and is refreshed every 15 minutes. `Alt+T` and `t`
switch the same °F/°C and 12/24 hour settings the clock uses, `r` refreshes,
and `c` opens the clock to add or remove cities.

Click a city card, press its number (`1` to `9`), or click the city in the quick
settings card to open its details: current conditions with wind direction,
gusts, humidity, dew point, pressure, visibility, cloud cover, UV index, rain,
sunrise and sunset, then the next 24 hours with temperature and chance of rain
per hour, and a 7-day list with each day's range, rain chance, UV, wind, and
rainfall. `h` and `l` step to the previous or next city, and `Esc` or Backspace
returns to all cities. Details come from a separate Open-Meteo request per city,
kept for 15 minutes.

## NetBird card

Quick settings has a NetBird card under the Weather card. It shows whether
NetBird is connected, how many peers are online, your NetBird IP, and the
active profile, with a switch to connect or disconnect (or a Sign in button
when the session needs one). Up to four online peers are listed with their
latency; click one to copy its IP. Clicking anywhere else on the card opens the
full NetBird view.

## Game card

Quick settings has a Game card under the NetBird card. It shows whether you are
playing with a controller or with keyboard and mouse, lists each connected
controller with its type, battery, and whether it is on USB or Bluetooth, and
counts the keyboards and mice. Devices come from `/proc/bus/input/devices` and
battery levels from `/sys/class/power_supply`, refreshed every 3 seconds while
quick settings is open.

The switch turns game mode on: notifications are silenced, the screen stays
awake, the power profile goes to performance when it is available, and
Hyprland animations, blur, and shadows are switched off through the
`game-mode` toggle flag. Turning it off puts back the notification, stay awake,
and power profile settings you had before. `blob-games-mode on`, `off`, and
`toggle` do the same from a terminal or a binding.

## Headphones

`blob.headphones` (shown as Headphones) controls Sony WH-1000XM4 headphones.
`blob-headphones daemon` starts with the session, watches BlueZ, and opens the
headphones' control channel as soon as they connect. It speaks Sony's v1
protocol directly over Bluetooth from Python, with no extra packages. The
panel, opened from the Headphones card in quick settings or with
`blob-shell shell toggle blob.headphones`, shows:

- Listening: noise cancelling, wind reduction, ambient sound (with level and
  focus on voice), or off
- Sound: equalizer preset and DSEE Extreme
- Speak-to-Chat
- Headphones: pause when taken off, voice guidance, power off (never or when
  taken off; the XM4 ignores the timed options), and the control session
- Footer: codec, firmware, and the log level; click it to cycle errors only,
  verbose, and off

The headphones accept one control session at a time. Turning Session off
releases it so the Sony app on a phone can connect; turning it back on takes it
back. The choice and the log level are kept in
`~/.local/state/blob/headphones.json`, and the log is
`~/.local/state/blob/headphones.log`. Changes made on the headphones, such as
the NC button, show up in the panel straight away. The quick settings card
is always there: it offers to start the daemon when it is not running, and
shows the mode buttons once it is. The daemon sends Sony's handshake up to
three times; if the headphones never answer, the card and panel say so, which
usually means the Sony app on a phone holds the control session.

## Voice recorder

The Voice tile in quick settings opens the Voice Recorder panel
(`blob-shell shell toggle blob.voice-recorder`). The tile lights up while a
recording is running. Space or Enter starts and stops recording. It records the
chosen microphone with `pw-record` at 48 kHz mono into
`~/Music/Recordings/` (your XDG music folder), with a running timer. When a
noise suppressed input exists it records that at the same time, so the latest
recording has Original and Cleaned playback. The gear picks the microphone.
The Recordings list shows the last 30 recordings with their length, Original
and Cleaned playback, and delete (click twice; it removes both copies).

Clean microphone uses HushMic's DPDFNet input when HushMic is installed, and
otherwise the RNNoise "Noise Suppressed Microphone" this setup ships. Enable
makes it the default input, pinning the filter to your microphone first so it
never listens to itself; Disable puts your microphone back as the default.

## Syncthing

Quick settings has a Syncthing card under the SSH card. The switch starts
Syncthing and keeps it on at login (`systemctl --user enable --now
syncthing.service`); turning it off stops and disables it. The card shows
whether everything is up to date or how far a sync has got, each folder with
its state (click a folder to rescan it), and your devices, lit when connected.
Rescan all and Web UI sit at the bottom. `blob-syncthing` reads the API key
from Syncthing's `config.xml` and talks to the local API, refreshed every 3
seconds while quick settings is open.

## SSH

Quick settings has an SSH card under the Clock card. Pick SSH or NetBird at
the top, then click a host to open a terminal already connecting to it:

- SSH lists the `Host` entries in `~/.ssh/config` (and any files it
  `Include`s), skipping wildcard patterns, plus hosts typed by hand before.
  Clicking runs `ssh <host>`.
- NetBird lists your NetBird peers, online first, and runs
  `netbird ssh <user>@<peer IPv4>`, with the user from the card's User field
  (your login name until you change it; the last one used is remembered in
  `~/.local/state/blob/ssh-netbird-user`). It uses the peer's NetBird IP rather than its name,
  because NetBird checks host keys against the IP. When the peer's key is not
  known yet, the terminal shows its fingerprints and asks before saving it to
  `~/.ssh/known_hosts` and connecting again, the same way `ssh` asks on a first
  connection. The peer needs NetBird's SSH server turned on.

The field takes any `user@host` and connects on Enter. Right-clicking a host
puts `@host` in the field with the cursor in front, to type a user. Hosts you
use most recently come first; the list is kept in
`~/.local/state/blob/ssh-recent.json`. If the connection fails the terminal
stays open to show why.

### SSH profiles

`blob-ssh-profile`, under Setup > SSH in the Blob menu, saves SSH profiles so
the password is typed once. Add Profile asks for a name, host, user, port, and
key file (`~/.ssh/id_ed25519` by default, created if missing, with an optional
passphrase), writes a `Host` block to `~/.ssh/config.d/blob-profiles.conf`, and
runs `ssh-copy-id`, which asks for the server's password one last time. After
that `ssh <name>` logs in with the key, and a test login without a password
confirms it. `~/.ssh/config` gets an `Include config.d/*.conf` line at the top
the first time, after a backup next to it.

Setup > SSH > Connect lists the profiles and opens a terminal to the one picked.
Manage Profiles connects, adds, sends the key again (for a reinstalled server),
or removes a profile; removing leaves the key on the server. The profiles are
ordinary `Host` entries, so `ssh`, `scp`, `rsync`, and the SSH card all see them.

## Network actions

The network panel's actions sit in a grid of tiles under the connection stats:
Share Wi-Fi (QR code), Speed test, Traffic, and NetBird. The Wi-Fi switch stays
in the header. With the keyboard, the header row holds the switch and then each
tile in order.

## NetBird

The NetBird tile shows the connection state and peer count, refreshed every 10
seconds, and opens `blob.netbird` in the middle of the focused screen:

- Connect, Disconnect, or Sign in when the login has expired. Sign in opens
  `netbird up` in a terminal, which opens the browser to log in.
- Profiles: one pill per NetBird profile, with the active one highlighted.
  Clicking a profile, or pressing its number, switches to it: NetBird
  disconnects, selects the profile, and reconnects if it was connected. A
  profile that has never signed in shows Sign in instead. `+ Add`, or `p`,
  names a new profile, and hovering an inactive profile other than `default`
  shows a remove button.
- This device: its NetBird IP and name (click to copy), the management host,
  relays, and version, plus routed networks and recent events.
- Peers, online first, each with its connection type (P2P or relayed),
  latency, and data sent and received, or when it was last seen. Clicking a
  peer copies its IP. The filter button, or `o`, shows online peers only.

`c` connects or disconnects, `r` refreshes, and Esc closes. `blob-netbird`
wraps the CLI: `status` prints `netbird status --json`, `summary` the one-line
state the tile shows (with the profile when it is not `default`), and
`profiles`, `select`, `add`, and `remove` manage profiles.

## Traffic

The network panel's Traffic tile (`blob.traffic`) opens a
large view in the middle of the focused screen. It works whether or not the
firewall is on.

- Firewall: the ufw switch, and what happens to outgoing and incoming
  connections no rule matches (allow all or deny all). Changes go through
  `pkexec`, so the polkit prompt asks for your password.
- Where your apps connect: a flat world map across the top with a dot per
  place your apps reach, colored by app, and a line to each from your Clock
  home city. Places with live traffic glow, and hovering one names the place
  and the apps. Lookups run on the machine through `python-maxminddb`, against
  the free DB-IP Lite databases that `blob-traffic geo-update` downloads into
  `~/.cache/blob/geoip` the first time the view opens and refreshes monthly,
  so no connection address leaves the machine. System GeoLite2 databases in
  `/usr/share/GeoIP` are used instead when present.
- Live traffic: upload and download per app, from the byte counters `ss`
  reports for each TCP socket, sampled every two seconds.
- Connections: each app's remote host and port, its place and network owner,
  and its live rate. Hovering one offers Block, which adds a
  `ufw prepend deny out to <address>` rule; blocked addresses list under Your
  block rules with an Unblock button.
- Recently blocked: what ufw dropped in the last six hours, from the kernel
  log, grouped by address and port with a count.

ufw filters by address and port, not by program, so blocking is per address.
Asking before each new connection, as an application firewall such as
OpenSnitch does, is not part of this view. `blob-traffic snapshot` prints the
same data as JSON.

## Agents

`blob.agents` is Omarchy's agents panel (quattro branch), trimmed to Claude
Code. The panel shows the plan, a line per limit window (session, weekly, and
any model-scoped weekly allowance as a tick on the weekly meter) with the time
until it resets, and a rotating summary of local token stats: tokens this week
and today, the most used model, the busiest day, and today's prompts and
sessions. The exact percentage is on hover.

| Input | Action |
| --- | --- |
| left click | open the panel |
| right click, Enter, the hero button | start Claude Code in a terminal |
| middle click, `r` | refresh |
| Tab | move to the neighboring bar panel |

The icon turns urgent when a window reaches 90%. Records refresh every
`refreshIntervalSec` (900 by default) and the limits again whenever the panel
opens.

`blob-agent-usage-claude` builds the record. Limits come from Anthropic's OAuth
usage endpoint with the token in `~/.claude/.credentials.json`; token stats
come from the transcripts in `~/.claude/projects`, with `stats-cache.json` and
`history.jsonl` as fallbacks. Scans and probes are cached in
`~/.cache/blob/agent-usage`. When the access token has lapsed, starting Claude
Code refreshes it.

Several Claude accounts can be signed in at once. Each one is its own
`CLAUDE_CONFIG_DIR` (the first is `~/.claude`, the rest live in
`~/.local/share/claude-accounts/<id>` and share its settings, commands,
agents, skills, and plugins through symlinks). `blob-agent-accounts` keeps the
list in `~/.local/state/blob/agents/claude-accounts.json`. Clicking an account
in the panel, or pressing its number, switches to it: new terminals export its
`CLAUDE_CONFIG_DIR`, so `claude` runs as that account. `a` adds an account and
opens a terminal to sign in. Right-click or double-click an account, or press
`n` for the active one, to rename it. Hovering an account shows arrows that
move it left or right, and `<` and `>` move the active one; the order is the
order of the number keys. Each account keeps its own transcripts, so the
token stats, the 7-day chart, and the model breakdown are per account.

## Calendar

The clock's calendar popup and the Quick Settings card share one component,
`CalendarView` in `shell/Ui`, with its date math in `Ui/CalendarModel.js`.

- Today is filled with the accent color; days from the neighbouring months are
  dimmed.
- Clicking a day selects it, and the line under the grid gives its weekday,
  day of the year, and how far it is from today. Clicking a day from the
  previous or next month moves the view there.
- Clicking the month label opens a month picker; the chevrons then step whole
  years, and clicking a month jumps to it.
- The scroll wheel steps months, or years while the picker is open.

Keys in the clock popup:

| Key | Action |
| --- | --- |
| arrows / `hjkl` | move the selected day (a week up or down), or the month cursor in the picker |
| `[` `]` | previous or next month |
| `{` `}` | previous or next year |
| `m` | open or close the month picker |
| `t` | back to today |
| `w` | toggle the week start between Monday and Sunday |
| Enter | back to today, or pick the highlighted month |
| Esc | close the month picker, then the popup |

## Animated wallpapers

The background plugin draws a GIF wallpaper with `AnimatedImage`, so it moves
however it was set: the wallpaper picker, `blob wallpaper set`, `blob bg set`,
or a theme's own background. The transition into it shows the first frame, and
the animation starts once the transition finishes. Per-monitor wallpapers from
`blob bg monitor` animate the same way. `awww` is no longer needed;
`blob-wallpaper-set` and `blob-theme-menu` still stop a leftover `awww-daemon`
so it cannot paint over the shell.

## Differences from upstream

This shell was forked from Omarchy 4.0.4 and is not tracked against it. The
changes beyond renaming:

- `tailscale`, `dropbox`, and `dev-gallery` plugins removed. `agents` was
  removed too, then ported back from the quattro branch with only Claude Code.
- The `Dictation` bar indicator removed with voice typing.
- Persistent workspaces 1-9 instead of 1-5.
- Menu cards 440 wide instead of 300, with the Blob icon on the bar button.
- The lock screen carries `branding/screensaver.txt`, the time and date above
  the password field, and an AGS-style password field: square corners, a 2px
  border on the blue slot at half alpha going to solid accent once typing
  starts, and urgent on a failed attempt.
- `quick-settings`, `sysmon`, and `notification-center` are new, ported from the
  GTK widgets. See [widgets.md](widgets.md).

None of these are clones or overrides. They are edits to first-party source, so
there is no clone machinery and nothing to re-apply after an upstream release.
The fork base is recorded in [upstream.md](upstream.md).

## Debugging

```
journalctl --user -t blob-shell -f
blob-shell-restart
```

A QML error in a `service` plugin means that service never loads. For the lock
that leaves the machine unlockable rather than locked open, so test it with
`blob-shell lock lock` before trusting a change to it.

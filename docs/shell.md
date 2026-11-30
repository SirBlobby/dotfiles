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
    panels/            audio bluetooth cast claude-usage clock disk-speedtest
                       display-layout displays energy game headphones homelab
                       hotspot keybinds monitor netbird network power printer
                       quick-settings razer ssh syncthing sysmon tablet timers
                       traffic voice-recorder weather wifiqr world-clock
                       world-weather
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
they carry their own click actions: the clock opens the Control Centre on left click,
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
only. Its card sits to the left of the tiles in the Control Centre, in place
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


The Clock card and the clock panel show sunrise and sunset for your home
city, with a countdown to the next one and a strip marking daylight and where
now falls in the day. They are worked out from the city's coordinates, with no
network lookup, and follow the time shift slider.
## NetBird card

The Control Centre has a NetBird card under the Weather card. It shows whether
NetBird is connected, how many peers are online, your NetBird IP, and the
active profile, with a switch to connect or disconnect (or a Sign in button
when the session needs one). Up to four online peers are listed with their
latency; click one to copy its IP. Clicking anywhere else on the card opens the
full NetBird view.

## Game card

The Control Centre has a Game card under the NetBird card. It shows whether you are
playing with a controller or with keyboard and mouse, lists each connected
controller with its type, battery, and whether it is on USB or Bluetooth, and
counts the keyboards and mice. Devices come from `/proc/bus/input/devices` and
battery levels from `/sys/class/power_supply`, refreshed every 3 seconds while
the Control Centre is open.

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
panel, opened from the Headphones card in the Control Centre or with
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
the NC button, show up in the panel straight away. The Control Centre card
is always there: it offers to start the daemon when it is not running, and
shows the mode buttons once it is. The daemon sends Sony's handshake up to
three times; if the headphones never answer, the card and panel say so, which
usually means the Sony app on a phone holds the control session.

## Voice recorder

The Voice tile in the Control Centre opens the Voice Recorder panel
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

## Hotspot

The Hotspot tile in the network panel's actions opens the Hotspot panel
(`blob-shell shell toggle blob.hotspot`, or Hotspot in the menu). Set the
network name, a password of 8 to 63 characters, and the band (2.4 GHz, 5 GHz
or Auto), then Save; the switch starts and stops it. While it is on, the panel
lists connected devices from NetworkManager's DHCP leases and Show QR code
opens the Wi-Fi share card for it. The eye shows the saved password.

The name and password are kept in a NetworkManager connection called
`blob-hotspot`, set over D-Bus so the password never appears in a command
line; NetworkManager keeps it in its root-only connection file.

There are two modes:

- Keep Wi-Fi connected (the default) works like Windows' Mobile Hotspot. The
  card can run a Wi-Fi Direct group next to its normal connection, on a
  different channel, so `blob-hotspot-share` asks `wpa_supplicant` (through
  its root-only control socket) for a group with your name and password on
  2.4 GHz, gives it 192.168.79.1, hands out addresses with `dnsmasq`, and
  shares the internet with an nftables NAT table (`blob_hotspot`) and IP
  forwarding, plus a ufw route rule when ufw is on. Stopping undoes all of
  it and puts IP forwarding back. It runs as root through `pkexec`, so it
  asks for your password, and the installer copies it to
  `/usr/local/lib/blob/blob-hotspot-share`, owned by root, so it cannot be
  changed from your account. Its state is in `/run/blob-hotspot/`.
- Use the whole card is NetworkManager's own hotspot. It takes over the Wi-Fi
  card, so it only makes sense when you are online over Ethernet or USB
  tethering; the panel warns when you are on Wi-Fi.

Both need `dnsmasq`, which is in the package list.

## Homelab

The Homelab tile in the Control Centre opens one panel with Plex, Immich and
qBittorrent tabs (`blob-shell shell toggle blob.homelab`, or the Plex, Immich
and qBittorrent entries in the menu). Each tab opens setup the first time:
the server address and the token, API key, or password. The gear reopens
setup, and the arrow button opens the service's own web page.

- Plex: who is watching what, on which player, how far in, and whether it
  plays directly or is being transcoded, then each library with its item
  count and the last eight things added.
- Immich: photo and video counts, library size, the server disk, and any
  background job that is running, queued, paused, or has failures. Totals and
  jobs need an admin API key; a normal key shows your own counts.
- qBittorrent: download and upload speed, how many torrents are downloading,
  seeding, paused, or failing, the newest 30 with progress, speed and time
  left and a pause or resume button each, Pause all, Resume all, the slow
  speed limits switch, and a field to add a magnet link.

Addresses are kept in `~/.config/blob/homelab.json`. Tokens, keys and
passwords go into the GNOME keyring through `secret-tool` (service
`blob-homelab`); the panel hands them over on standard input, so they never
appear in a command line, and Forget key removes them. The Plex token is sent
as a header rather than in the address. qBittorrent's login cookie is kept in
`$XDG_RUNTIME_DIR/blob/qbittorrent-session`, readable only by you, so it does
not log in again on every refresh.

## Drawing tablet

The Tablet tile in the Control Centre opens the Drawing tablet panel
(`blob-shell shell toggle blob.tablet`), set up for the XPPen Star G640
(152 by 102 mm). The tile is lit while the tablet is locked to one screen.

- Screen: All screens, Follow focus (the tablet moves to whichever monitor
  has focus), or one monitor by name. This is `blob-toggle-tablet`.
- Active area: drag the box to move it and the dot to resize it, or pick
  Full, 75%, 50%, 35%, or Match screen, which trims the area to the mapped
  screen's shape so circles stay round. Keep the screen's shape holds that
  shape while resizing by hand.
- Orientation: Normal, Left handed (turned 180 degrees), 90 or 270.
- Mouse mode moves the pointer relative to where it is instead of jumping.
- Test: a pad to draw on that shows the pen pressure.

Settings are saved as plain values in `~/.local/state/blob/tablet.conf`
(never as code) and `default/hypr/tablet.lua` hands them to Hyprland on every
start and reload, so they apply as soon as the tablet is plugged in. The
tablet is found by name among Hyprland's tablets; `BLOB_TABLET_DEVICE`
still overrides it. Pressure curves and pen button remapping need
OpenTabletDriver and are not set here.

## Alarms and timers

The Timers tile in the Control Centre opens the Alarms and timers panel
(`blob-shell shell toggle blob.timers`), with Alarms, Timers and Stopwatch
tabs. The header shows the next alarm and how long until it rings.

Alarms take a time like 07:30, an optional label, and the days to repeat on;
with no days picked the alarm rings once and then switches itself off. Each
alarm has a switch and a delete button. Timers start from the quick buttons
(1 minute to 1 hour) or a typed duration like 90s, 5m, 1h 30m or 10:00, and
each one shows its countdown, progress, +1 min, pause and cancel. The
stopwatch has Start, Pause, Lap and Reset, with each lap's time and total.

Every alarm and timer is a systemd user timer (`blob-alarm-*`,
`blob-timer-*`), so they ring even after the shell restarts. Ringing plays the
alarm sound for up to five minutes and shows a notification with Stop and
Snooze (9 minutes) for alarms, or Stop and +1 min for timers; the panel shows
the same buttons. A bar item counts down the next timer, or shows the
stopwatch while it runs. State lives in `~/.local/state/blob/timers.json`.

## Energy meter

A bar item shows the power draw in watts; clicking it opens the Energy meter
panel (`blob-shell shell toggle blob.energy`). The panel shows the draw over
the last 10 seconds, how much of it is measured rather than estimated, the
energy and cost since boot, and a bar splitting CPU, GPU and the rest. Day,
Week, Month, Year and Custom switch the chart and the list below it: Day
charts the last 24 hours and lists the last 7 days, Week charts 7 days and
lists 8 weeks, Month charts 30 days and lists 12 months, Year charts 12 months
and lists years, and Custom takes two dates (up to 92 days).

The gear opens the settings: tariff, currency, symbol and decimals re-price
all history at once, and baseline and power supply efficiency tune the
estimate. Settings live in `~/.local/state/blob/energy.json`.

Reading the processor's energy counters needs root, so a small system service,
`blob-energy.service`, samples them every 10 seconds along with the NVIDIA
card (only while it is awake) and the battery, and writes averages to
`/run/blob-energy/now.json` and per minute and per hour totals to
`/var/lib/blob-energy/`. The installer copies its script to
`/usr/local/lib/blob/blob-energy-daemon`, owned by root, so it cannot be
changed from your user account, and the service runs with no network and no
extra privileges. Hourly history is kept for three years.

## Cast and share

The Cast tile in the Control Centre opens the Cast panel
(`blob-shell shell toggle blob.cast`). It has three parts.

Sharing your screen now lists every app capturing your screen through the
screen share portal (browser calls, Discord, OBS), read from PipeWire, plus a
screen recording when one is running. A bar icon shows while anything is
sharing, casting, or streaming, and its tooltip names who.

Cast to a Chromecast lists the Chromecasts and Google TVs on your network.
Mirror streams the chosen screen with sound: `gpu-screen-recorder` captures it,
`ffmpeg` cuts it into a live HLS stream served from this PC on port 8765, and
`catt` tells the TV to play it. It runs a few seconds behind, so it suits
slides and video rather than games. File casts a file you pick, and a pasted
link (YouTube and the like) is cast to the highlighted TV; click a TV to
highlight it. While casting you get volume, Pause, and Stop casting.

Stream to Moonlight starts or stops Sunshine. It has the lowest delay: open
the Moonlight app on the TV, pick this PC, and enter the PIN on the Sunshine
page that Pair a device opens. When ufw is on, Allow on home network opens
the casting port and Sunshine's ports to your local network only, with a
password prompt. `sunshine-bin` and `catt` are in the AUR package list.

## Printer and scanner

The Printer panel opens from the Printer tile in the Control Centre, Printer
or Scan a document in the menu, or `blob-shell shell toggle blob.printer`. A
bar icon, `blob.printer-status`, is available but not on the bar by default;
add it to `shell.json` to get one that shows when CUPS can see a printer,
lights up while something is printing or scanning, and opens the Scan tab on
right-click.

The Printer tab shows the printer's name, its state and any problem it reports
(out of paper, paper jam, toner low, cover open), the default paper size, a
bar for each toner, and your print queue with a cancel button on each job and
Cancel all my jobs. Pause, Test page, Web page (the printer's own web page),
and Settings (`system-config-printer`) sit at the bottom.

`blob-printer` asks the printer itself over IPP, found through Avahi when it
is a driverless printer CUPS has not added as a queue, and the job list comes
from CUPS. Toner levels are what the printer reports, which Canon rounds to
rough steps. Pause needs your user to be allowed to manage printers in CUPS
(the `wheel` group is by default).

The Scan tab scans with `scanimage` through `sane-airscan`, both in the package
list. Source is Auto (the feeder when it has paper, otherwise the glass),
Glass, Feeder, or Both sides when the scanner has a two sided feeder. Colour,
Quality, Page size, and PDF or JPEG are remembered in
`~/.local/state/blob/printer.json`. Scans are saved to `~/Documents/Scans/`;
feeder scans become one PDF, or one JPEG per page. Open the file after scanning
opens it when it is done, and Last scan has Open and Folder.

## Razer keyboard

The Control Centre has a Razer card under the calendar, next to the Syncthing
card, while OpenRazer
sees a Razer device. It has a lights switch, brightness, Static, Spectrum, Wave
and Breath, and colour swatches; All lighting settings opens the full panel
(`blob-shell shell toggle blob.razer`).

The panel adds Reactive, Starlight, Ripple, and Off, wave direction, speed for
Reactive and Starlight, random colours for Breath, Starlight and Ripple, your
theme's colours next to the presets, a hex colour field, and game mode, which
turns off the Windows key. The lights switch turns the lighting off and brings
back the last effect when turned on again.

`blob-razer` talks to `openrazer-daemon` through `python-openrazer`. The daemon
keeps the effect across reboots; the chosen speed, direction, and last effect
are kept in `~/.local/state/blob/razer.json`.

## Syncthing

The Control Centre has a Syncthing card under the calendar. The switch starts
Syncthing and keeps it on at login (`systemctl --user enable --now
syncthing.service`); turning it off stops and disables it. The card shows
whether everything is up to date or how far a sync has got, each folder with
its state (click a folder to rescan it), and your devices, lit when connected.
Rescan all and Web UI sit at the bottom. `blob-syncthing` reads the API key
from Syncthing's `config.xml` and talks to the local API, refreshed every 3
seconds while the Control Centre is open.

## SSH

The Control Centre has an SSH card under the Clock card. Pick SSH or NetBird at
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

The clock's calendar popup and the Control Centre card share one component,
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

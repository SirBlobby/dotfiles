from __future__ import annotations

import json
import os
import re
import socket
import time
from pathlib import Path
from typing import Any

import dbus
import dbus.mainloop.glib
import dbus.service
from gi.repository import GLib

import sony_protocol as protocol

BLUEZ = "org.bluez"
PROFILE_PATH = "/org/blob/headphones/profile"
NAME_PATTERN = re.compile(r"WH-1000XM4", re.IGNORECASE)
ACK_TIMEOUT_MS = 2000
BATTERY_POLL_SECONDS = 60
CONNECT_DELAY_MS = 2500
INIT_ATTEMPTS = 3
INIT_WAIT_MS = 2000
LOG_LIMIT_BYTES = 256 * 1024

RUNTIME_DIRECTORY = Path(os.environ.get("XDG_RUNTIME_DIR", "/tmp")) / "blob"
SOCKET_PATH = RUNTIME_DIRECTORY / "headphones.sock"
STATE_DIRECTORY = Path(os.environ.get("XDG_STATE_HOME", str(Path.home() / ".local" / "state"))) / "blob"
SETTINGS_FILE = STATE_DIRECTORY / "headphones.json"
LOG_FILE = STATE_DIRECTORY / "headphones.log"


def empty_state() -> dict[str, Any]:
  return {
    "daemon": True, "connected": False, "session": "disconnected", "name": "", "address": "",
    "protocol": "", "firmware": "", "codec": "", "battery": None, "charging": False,
    "mode": "", "ambientLevel": 10, "focusOnVoice": False, "equalizer": "", "dsee": None,
    "speakToChat": None, "pauseWhenTakenOff": None, "voiceGuidance": None, "autoPowerOff": "",
    "holdSession": True, "logging": "errors", "error": "",
  }


class Settings:
  def __init__(self) -> None:
    self.values = {"holdSession": True, "logging": "errors"}
    try:
      self.values.update(json.loads(SETTINGS_FILE.read_text(encoding="utf-8")))
    except (OSError, ValueError):
      pass

  def save(self) -> None:
    STATE_DIRECTORY.mkdir(parents=True, exist_ok=True)
    SETTINGS_FILE.write_text(json.dumps(self.values) + "\n", encoding="utf-8")


class Log:
  def __init__(self, settings: Settings) -> None:
    self.settings = settings

  def write(self, level: str, text: str) -> None:
    wanted = self.settings.values.get("logging", "errors")
    if wanted == "off" or (wanted == "errors" and level != "error"):
      return
    STATE_DIRECTORY.mkdir(parents=True, exist_ok=True)
    if LOG_FILE.exists() and LOG_FILE.stat().st_size > LOG_LIMIT_BYTES:
      LOG_FILE.replace(LOG_FILE.with_suffix(".log.old"))
    with LOG_FILE.open("a", encoding="utf-8") as handle:
      handle.write(time.strftime("%Y-%m-%d %H:%M:%S") + " " + level + " " + text + "\n")


class Profile(dbus.service.Object):
  def __init__(self, bus: dbus.SystemBus, daemon: "Daemon") -> None:
    super().__init__(bus, PROFILE_PATH)
    self.daemon = daemon

  @dbus.service.method("org.bluez.Profile1", in_signature="", out_signature="")
  def Release(self) -> None:
    pass

  @dbus.service.method("org.bluez.Profile1", in_signature="oha{sv}", out_signature="")
  def NewConnection(self, device_path: str, descriptor: Any, properties: Any) -> None:
    self.daemon.on_link_opened(str(device_path), descriptor.take())

  @dbus.service.method("org.bluez.Profile1", in_signature="o", out_signature="")
  def RequestDisconnection(self, device_path: str) -> None:
    self.daemon.close_link("disconnected")

  @dbus.service.method("org.bluez.Profile1", in_signature="", out_signature="")
  def Cancel(self) -> None:
    pass


class Link:
  def __init__(self, daemon: "Daemon", descriptor: int) -> None:
    self.daemon = daemon
    self.descriptor = descriptor
    self.reader = protocol.FrameReader()
    self.sequence = 0
    self.queue: list[tuple[int, bytes]] = []
    self.waiting = False
    self.timeout_id = 0
    os.set_blocking(descriptor, False)
    self.watch_id = GLib.io_add_watch(descriptor, GLib.IO_IN | GLib.IO_HUP | GLib.IO_ERR, self.on_readable)

  def send_raw(self, frame: bytes) -> None:
    self.daemon.log.write("trace", "tx " + frame.hex())
    try:
      os.write(self.descriptor, frame)
    except OSError as error:
      self.daemon.log.write("error", "write failed: " + str(error))
      self.daemon.close_link("disconnected")

  def send_unacknowledged(self, message_type: int, payload: bytes) -> None:
    self.send_raw(protocol.encode(message_type, self.sequence, payload))

  def request(self, message_type: int, payload: bytes) -> None:
    self.queue.append((message_type, payload))
    self.pump()

  def pump(self) -> None:
    if self.waiting or not self.queue:
      return
    message_type, payload = self.queue.pop(0)
    self.waiting = True
    self.send_raw(protocol.encode(message_type, self.sequence, payload))
    self.timeout_id = GLib.timeout_add(ACK_TIMEOUT_MS, self.on_ack_timeout)

  def on_ack_timeout(self) -> bool:
    self.daemon.log.write("error", "no acknowledgement from the headphones")
    self.timeout_id = 0
    self.waiting = False
    self.pump()
    return False

  def on_readable(self, descriptor: int, condition: int) -> bool:
    try:
      data = os.read(descriptor, 2048) if condition & GLib.IO_IN else b""
    except BlockingIOError:
      return True
    except OSError:
      data = b""
    if not data:
      self.daemon.close_link("disconnected")
      return False
    self.daemon.log.write("trace", "rx " + data.hex())
    for message_type, sequence, payload in self.reader.feed(data):
      self.on_message(message_type, sequence, payload)
    return True

  def on_message(self, message_type: int, sequence: int, payload: bytes) -> None:
    if message_type == protocol.TYPE_ACK:
      self.sequence = sequence
      if self.timeout_id:
        GLib.source_remove(self.timeout_id)
        self.timeout_id = 0
      self.waiting = False
      self.pump()
      return
    self.send_raw(protocol.encode(protocol.TYPE_ACK, 1 - sequence, b""))
    self.daemon.on_payload(message_type, payload)

  def close(self) -> None:
    if self.timeout_id:
      GLib.source_remove(self.timeout_id)
    GLib.source_remove(self.watch_id)
    try:
      os.close(self.descriptor)
    except OSError:
      pass


class Daemon:
  def __init__(self) -> None:
    dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
    self.bus = dbus.SystemBus()
    self.settings = Settings()
    self.log = Log(self.settings)
    self.state = empty_state()
    self.state.update(self.settings.values)
    self.link: Link | None = None
    self.device_path = ""
    self.init_attempts = 0
    self.subscribers: list[socket.socket] = []
    self.profile = Profile(self.bus, self)
    self.register_profile()
    self.bus.add_signal_receiver(
      self.on_properties_changed, dbus_interface="org.freedesktop.DBus.Properties",
      signal_name="PropertiesChanged", bus_name=BLUEZ, path_keyword="path",
    )
    self.open_socket()
    GLib.timeout_add_seconds(BATTERY_POLL_SECONDS, self.poll_battery)
    GLib.idle_add(self.find_headphones)

  def register_profile(self) -> None:
    manager = dbus.Interface(self.bus.get_object(BLUEZ, "/org/bluez"), "org.bluez.ProfileManager1")
    options = {"Name": "Blob headphones control", "Role": "client", "AutoConnect": dbus.Boolean(False)}
    try:
      manager.RegisterProfile(PROFILE_PATH, protocol.SERVICE_UUID, options)
    except dbus.DBusException as error:
      self.log.write("error", "could not register the control profile: " + str(error))

  def find_headphones(self) -> bool:
    manager = dbus.Interface(self.bus.get_object(BLUEZ, "/"), "org.freedesktop.DBus.ObjectManager")
    for path, interfaces in manager.GetManagedObjects().items():
      device = interfaces.get("org.bluez.Device1")
      if device and device.get("Connected") and NAME_PATTERN.search(str(device.get("Name", ""))):
        self.on_headphones_connected(str(path), device)
        break
    return False

  def on_properties_changed(self, interface: str, changed: Any, invalidated: Any, path: str = "") -> None:
    if interface != "org.bluez.Device1" or "Connected" not in changed:
      return
    device = self.bus.get_object(BLUEZ, path)
    properties = dbus.Interface(device, "org.freedesktop.DBus.Properties").GetAll("org.bluez.Device1")
    if not NAME_PATTERN.search(str(properties.get("Name", ""))):
      return
    if changed["Connected"]:
      self.on_headphones_connected(path, properties)
    elif path == self.device_path:
      self.close_link("disconnected")
      self.update({"connected": False, "name": "", "address": ""})

  def on_headphones_connected(self, path: str, properties: Any) -> None:
    self.device_path = path
    self.update({"name": str(properties.get("Name", "")), "address": str(properties.get("Address", ""))})
    if self.settings.values.get("holdSession", True):
      GLib.timeout_add(CONNECT_DELAY_MS, self.connect_profile)

  def connect_profile(self) -> bool:
    if not self.device_path or self.link is not None:
      return False
    self.update({"session": "connecting", "error": ""})
    device = dbus.Interface(self.bus.get_object(BLUEZ, self.device_path), "org.bluez.Device1")
    device.ConnectProfile(
      protocol.SERVICE_UUID, reply_handler=lambda: None,
      error_handler=lambda error: self.on_connect_failed(str(error)),
    )
    return False

  def on_connect_failed(self, message: str) -> None:
    self.log.write("error", "control session failed: " + message)
    busy = "busy" in message.lower() or "in use" in message.lower()
    self.update({"session": "disconnected", "error": "Another device holds the control session" if busy else "Could not open the control session"})

  def on_link_opened(self, device_path: str, descriptor: int) -> None:
    self.close_link("connecting")
    self.device_path = device_path
    self.link = Link(self, descriptor)
    self.init_attempts = 0
    self.update({"connected": True, "session": "held", "error": "", "protocol": ""})
    self.send_init()

  def send_init(self) -> bool:
    if self.link is None or self.state.get("protocol"):
      return False
    if self.init_attempts >= INIT_ATTEMPTS:
      self.log.write("error", "the headphones did not answer the handshake")
      self.update({"error": "The headphones did not answer. Close the Sony app on your phone and turn Session off and on again"})
      return False
    self.init_attempts += 1
    self.link.sequence = 0
    self.log.write("trace", "handshake attempt " + str(self.init_attempts))
    self.link.send_unacknowledged(protocol.TYPE_COMMAND, protocol.init_request())
    GLib.timeout_add(INIT_WAIT_MS, self.send_init)
    return False

  def close_link(self, session: str) -> None:
    if self.link is not None:
      self.link.close()
      self.link = None
    self.update({"connected": False, "session": session})

  def on_payload(self, message_type: int, payload: bytes) -> None:
    changes = protocol.parse(message_type, payload)
    if not changes:
      return
    if changes.get("protocol") == "v1" and self.link is not None:
      for message in protocol.read_requests():
        self.link.request(*message)
    if changes.get("protocol") == "v2":
      changes["error"] = "These headphones use protocol v2, which this widget does not speak yet"
      self.log.write("error", "init reply " + payload.hex() + " means protocol v2")
    self.update(changes)

  def poll_battery(self) -> bool:
    if self.link is not None:
      self.link.request(*protocol.battery_request())
    return True

  def apply(self, key: str, value: Any) -> str:
    if key == "hold":
      return self.set_hold(bool(value))
    if key == "logging" and value in ("off", "errors", "all"):
      self.settings.values["logging"] = value
      self.settings.save()
      self.update({"logging": value})
      return ""
    if self.link is None:
      return "The headphones are not connected"
    if key in ("mode", "ambientLevel", "focusOnVoice"):
      changes = {key: value}
      mode = value if key == "mode" else self.state["mode"] or "noise-cancelling"
      level = int(value) if key == "ambientLevel" else int(self.state["ambientLevel"] or 10)
      focus = bool(value) if key == "focusOnVoice" else bool(self.state["focusOnVoice"])
      if mode not in protocol.MODES:
        return "Unknown mode"
      self.link.request(*protocol.mode_request(mode, level, focus))
      self.update(changes)
      return ""
    request = protocol.setting_request(key, value)
    if request is None:
      return "Unknown setting " + key
    self.link.request(*request)
    self.update({{"speak-to-chat": "speakToChat", "pause-when-taken-off": "pauseWhenTakenOff",
                  "voice-guidance": "voiceGuidance", "auto-power-off": "autoPowerOff"}.get(key, key): value})
    return ""

  def set_hold(self, hold: bool) -> str:
    self.settings.values["holdSession"] = hold
    self.settings.save()
    self.update({"holdSession": hold})
    if hold:
      self.find_headphones()
    else:
      self.close_link("released")
      if self.device_path:
        device = dbus.Interface(self.bus.get_object(BLUEZ, self.device_path), "org.bluez.Device1")
        device.DisconnectProfile(protocol.SERVICE_UUID, reply_handler=lambda: None, error_handler=lambda error: None)
    return ""

  def update(self, changes: dict[str, Any]) -> None:
    self.state.update(changes)
    line = (json.dumps(self.state) + "\n").encode("utf-8")
    for client in list(self.subscribers):
      try:
        client.sendall(line)
      except OSError:
        self.subscribers.remove(client)
        client.close()

  def open_socket(self) -> None:
    RUNTIME_DIRECTORY.mkdir(parents=True, exist_ok=True, mode=0o700)
    if SOCKET_PATH.exists():
      SOCKET_PATH.unlink()
    self.server = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    self.server.bind(str(SOCKET_PATH))
    os.chmod(SOCKET_PATH, 0o600)
    self.server.listen(8)
    self.server.setblocking(False)
    GLib.io_add_watch(self.server.fileno(), GLib.IO_IN, self.on_client)

  def on_client(self, descriptor: int, condition: int) -> bool:
    try:
      client, _ = self.server.accept()
    except OSError:
      return True
    client.settimeout(2)
    try:
      line = client.makefile("r", encoding="utf-8").readline()
      request = json.loads(line or "{}")
    except (OSError, ValueError):
      client.close()
      return True
    command = request.get("command", "status")
    if command == "subscribe":
      client.settimeout(None)
      self.subscribers.append(client)
      client.sendall((json.dumps(self.state) + "\n").encode("utf-8"))
      return True
    error = self.apply(str(request.get("key", "")), request.get("value")) if command == "set" else ""
    if command == "refresh" and self.link is not None:
      for message in protocol.read_requests():
        self.link.request(*message)
    response = {"ok": not error, "error": error, "state": self.state}
    try:
      client.sendall((json.dumps(response) + "\n").encode("utf-8"))
    except OSError:
      pass
    client.close()
    return True

  def run(self) -> None:
    GLib.MainLoop().run()

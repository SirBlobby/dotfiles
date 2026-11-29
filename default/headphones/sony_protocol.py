from __future__ import annotations

from typing import Any

SERVICE_UUID = "96cc203e-5068-46ad-b32d-e316f5e069ba"

FRAME_START = 0x3E
FRAME_END = 0x3C
FRAME_ESCAPE = 0x3D
ESCAPE_MASK = 0xEF

TYPE_ACK = 0x01
TYPE_COMMAND = 0x0C
TYPE_COMMAND_2 = 0x0E

CODEC_NAMES = {0x01: "SBC", 0x02: "AAC", 0x10: "LDAC", 0x20: "aptX", 0x21: "aptX HD"}

EQUALIZER_PRESETS = {
  "off": 0x00, "bright": 0x10, "excited": 0x11, "mellow": 0x12, "relaxed": 0x13,
  "vocal": 0x14, "treble-boost": 0x15, "bass-boost": 0x16, "speech": 0x17,
  "manual": 0xA0, "custom-1": 0xA1, "custom-2": 0xA2,
}

AUTO_POWER_OFF = {"never": (0x11, 0x00), "when-taken-off": (0x10, 0x00)}

MODES = ("noise-cancelling", "wind", "ambient", "off")


def escape(data: bytes) -> bytes:
  escaped = bytearray()
  for value in data:
    if value in (FRAME_START, FRAME_END, FRAME_ESCAPE):
      escaped += bytes([FRAME_ESCAPE, value & ESCAPE_MASK])
    else:
      escaped.append(value)
  return bytes(escaped)


def unescape(data: bytes) -> bytes:
  plain = bytearray()
  index = 0
  while index < len(data):
    if data[index] == FRAME_ESCAPE and index + 1 < len(data):
      plain.append(data[index + 1] | (~ESCAPE_MASK & 0xFF))
      index += 2
    else:
      plain.append(data[index])
      index += 1
  return bytes(plain)


def encode(message_type: int, sequence: int, payload: bytes) -> bytes:
  body = bytes([message_type, sequence]) + len(payload).to_bytes(4, "big") + payload
  checksum = sum(body) & 0xFF
  return bytes([FRAME_START]) + escape(body + bytes([checksum])) + bytes([FRAME_END])


class FrameReader:
  def __init__(self) -> None:
    self.buffer = bytearray()

  def feed(self, data: bytes) -> list[tuple[int, int, bytes]]:
    self.buffer += data
    messages = []
    while True:
      start = self.buffer.find(bytes([FRAME_START]))
      if start < 0:
        self.buffer.clear()
        return messages
      end = self.buffer.find(bytes([FRAME_END]), start + 1)
      if end < 0:
        del self.buffer[:start]
        return messages
      frame = unescape(bytes(self.buffer[start + 1:end]))
      del self.buffer[:end + 1]
      message = decode_body(frame)
      if message is not None:
        messages.append(message)


def decode_body(frame: bytes) -> tuple[int, int, bytes] | None:
  if len(frame) < 7:
    return None
  body, checksum = frame[:-1], frame[-1]
  if sum(body) & 0xFF != checksum:
    return None
  length = int.from_bytes(body[2:6], "big")
  payload = body[6:]
  if len(payload) != length:
    return None
  return body[0], body[1], payload


def init_request() -> bytes:
  return bytes([0x00, 0x00])


def read_requests() -> list[tuple[int, bytes]]:
  return [
    (TYPE_COMMAND, bytes([0x04, 0x02])),
    (TYPE_COMMAND, bytes([0x18, 0x00])),
    (TYPE_COMMAND, bytes([0x10, 0x00])),
    (TYPE_COMMAND, bytes([0x66, 0x02])),
    (TYPE_COMMAND, bytes([0x56, 0x01])),
    (TYPE_COMMAND, bytes([0xE6, 0x02])),
    (TYPE_COMMAND, bytes([0xF6, 0x05])),
    (TYPE_COMMAND, bytes([0xF6, 0x03])),
    (TYPE_COMMAND, bytes([0xF6, 0x04])),
    (TYPE_COMMAND_2, bytes([0x46, 0x01, 0x01])),
  ]


def battery_request() -> tuple[int, bytes]:
  return TYPE_COMMAND, bytes([0x10, 0x00])


def mode_request(mode: str, ambient_level: int, focus_on_voice: bool) -> tuple[int, bytes]:
  mode_byte = {"noise-cancelling": 0x02, "wind": 0x01}.get(mode, 0x00)
  enabled = 0x00 if mode == "off" else 0x11
  level = max(0, min(20, ambient_level)) if mode in ("ambient", "off") else 0
  focus = 0x01 if focus_on_voice and mode == "ambient" else 0x00
  return TYPE_COMMAND, bytes([0x68, 0x02, enabled, 0x02, mode_byte, 0x01, focus, level])


def setting_request(key: str, value: Any) -> tuple[int, bytes] | None:
  flag = 0x01 if value else 0x00
  if key == "equalizer" and value in EQUALIZER_PRESETS:
    return TYPE_COMMAND, bytes([0x58, 0x01, EQUALIZER_PRESETS[value], 0x00])
  if key == "dsee":
    return TYPE_COMMAND, bytes([0xE8, 0x02, 0x00, flag])
  if key == "speak-to-chat":
    return TYPE_COMMAND, bytes([0xF8, 0x05, 0x01, flag])
  if key == "pause-when-taken-off":
    return TYPE_COMMAND, bytes([0xF8, 0x03, 0x00, flag])
  if key == "voice-guidance":
    return TYPE_COMMAND_2, bytes([0x48, 0x01, 0x01, flag])
  if key == "auto-power-off" and value in AUTO_POWER_OFF:
    first, second = AUTO_POWER_OFF[value]
    return TYPE_COMMAND, bytes([0xF8, 0x04, 0x01, first, second])
  return None


def preset_name(code: int) -> str:
  for name, preset_code in EQUALIZER_PRESETS.items():
    if preset_code == code:
      return name
  return "unknown"


def mode_from_reply(payload: bytes) -> str:
  if payload[2] == 0x00:
    return "off"
  if payload[3] == 0x02:
    return {0x00: "ambient", 0x01: "wind", 0x02: "noise-cancelling"}.get(payload[4], "ambient")
  return {0x00: "ambient", 0x01: "noise-cancelling"}.get(payload[4], "ambient")


def parse(message_type: int, payload: bytes) -> dict[str, Any]:
  if not payload:
    return {}
  opcode = payload[0]
  if message_type == TYPE_COMMAND_2:
    if opcode in (0x47, 0x49) and len(payload) >= 4 and payload[3] in (0, 1):
      return {"voiceGuidance": payload[3] == 1}
    return {}
  if opcode == 0x01:
    return {"protocol": "v1" if len(payload) == 4 else "v2"}
  if opcode == 0x05 and len(payload) > 3 and payload[1] == 0x02:
    return {"firmware": payload[3:3 + payload[2]].decode("ascii", "replace")}
  if opcode in (0x11, 0x13) and len(payload) >= 4:
    return {"battery": payload[2], "charging": payload[3] == 1}
  if opcode in (0x19, 0x1B) and len(payload) >= 3 and payload[1] == 0x00:
    return {"codec": CODEC_NAMES.get(payload[2], "Unknown")}
  if opcode in (0x67, 0x69) and len(payload) == 8:
    return {"mode": mode_from_reply(payload), "focusOnVoice": payload[6] == 1, "ambientLevel": payload[7]}
  if opcode in (0x57, 0x59) and len(payload) >= 3:
    return {"equalizer": preset_name(payload[2])}
  if opcode in (0xE7, 0xE9) and len(payload) >= 4 and payload[1] == 0x02:
    return {"dsee": payload[3] == 1}
  if opcode in (0xF7, 0xF9) and len(payload) >= 4:
    return parse_system(payload)
  return {}


def parse_system(payload: bytes) -> dict[str, Any]:
  subtype = payload[1]
  if subtype == 0x03 and payload[3] in (0, 1):
    return {"pauseWhenTakenOff": payload[3] == 1}
  if subtype == 0x05 and payload[2] == 0x01 and payload[3] in (0, 1):
    return {"speakToChat": payload[3] == 1}
  if subtype == 0x04 and len(payload) >= 5:
    return {"autoPowerOff": "never" if payload[3] == 0x11 else "when-taken-off"}
  return {}

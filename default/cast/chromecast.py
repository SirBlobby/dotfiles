from __future__ import annotations

import re
import shutil
import subprocess
from typing import Any


def run(command: list[str], timeout: float = 20) -> subprocess.CompletedProcess:
  try:
    return subprocess.run(command, capture_output=True, text=True, timeout=timeout)
  except (OSError, subprocess.TimeoutExpired) as error:
    return subprocess.CompletedProcess(command, 1, "", str(error))


def installed() -> bool:
  return shutil.which("catt") is not None


def unescape(text: str) -> str:
  raw = re.sub(r"\\(\d{3})", lambda match: chr(int(match.group(1))), text)
  try:
    return raw.encode("latin-1").decode("utf-8")
  except (UnicodeEncodeError, UnicodeDecodeError):
    return raw


def find_devices() -> list[dict[str, Any]]:
  devices: dict[str, dict[str, Any]] = {}
  for line in run(["avahi-browse", "-rpt", "_googlecast._tcp"], timeout=10).stdout.splitlines():
    fields = line.split(";")
    if len(fields) < 10 or fields[0] != "=" or fields[2] != "IPv4":
      continue
    records = dict(item.split("=", 1) for item in re.findall(r'"([^"]*)"', fields[9]) if "=" in item)
    device_id = records.get("id") or fields[3]
    devices[device_id] = {
      "id": device_id,
      "name": unescape(records.get("fn") or fields[3]),
      "model": unescape(records.get("md", "")),
      "address": fields[7],
    }
  return sorted(devices.values(), key=lambda device: device["name"].lower())


def catt(address: str, *arguments: str, timeout: float = 20) -> subprocess.CompletedProcess:
  return run(["catt", "-d", address, *arguments], timeout=timeout)


def cast_detached(address: str, target: str) -> subprocess.Popen:
  return subprocess.Popen(
    ["catt", "-d", address, "cast", "--block", target],
    stdout=subprocess.DEVNULL,
    stderr=subprocess.PIPE,
    start_new_session=True,
  )

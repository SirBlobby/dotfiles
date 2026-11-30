from __future__ import annotations

import shutil
import subprocess
from pathlib import Path
from typing import Any

UNIT_CANDIDATES = ("app-dev.lizardbyte.app.Sunshine.service", "sunshine.service")
LOG_FILES = (
  Path.home() / ".config" / "sunshine" / "sunshine.log",
  Path.home() / ".config" / "sunshine" / "logs" / "sunshine.log",
)
WEB_URL = "https://localhost:47990"
FIREWALL_TCP_PORTS = "47984,47989,47990,48010"
FIREWALL_UDP_PORTS = "47998:48000,48010"


def run(command: list[str]) -> subprocess.CompletedProcess:
  try:
    return subprocess.run(command, capture_output=True, text=True, timeout=10)
  except (OSError, subprocess.TimeoutExpired) as error:
    return subprocess.CompletedProcess(command, 1, "", str(error))


def installed() -> bool:
  return shutil.which("sunshine") is not None


def service_unit() -> str:
  listing = run(["systemctl", "--user", "list-unit-files", "--no-legend", *UNIT_CANDIDATES]).stdout
  for unit in UNIT_CANDIDATES:
    if unit in listing:
      return unit
  return ""


def running() -> bool:
  return run(["pgrep", "-x", "sunshine"]).returncode == 0


def streaming() -> bool:
  for log_file in LOG_FILES:
    try:
      lines = log_file.read_text(encoding="utf-8", errors="replace").splitlines()[-400:]
    except OSError:
      continue
    for line in reversed(lines):
      upper = line.upper()
      if "CLIENT DISCONNECTED" in upper:
        return False
      if "CLIENT CONNECTED" in upper:
        return True
    return False
  return False


def status() -> dict[str, Any]:
  is_running = running()
  return {
    "installed": installed(),
    "running": is_running,
    "streaming": is_running and streaming(),
    "webUrl": WEB_URL,
  }


def start() -> int:
  if not installed():
    raise RuntimeError("Install the sunshine package first")
  unit = service_unit()
  if unit:
    return run(["systemctl", "--user", "start", unit]).returncode
  subprocess.Popen(["sunshine"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
  return 0


def stop() -> int:
  unit = service_unit()
  if unit:
    run(["systemctl", "--user", "stop", unit])
  run(["pkill", "-x", "sunshine"])
  return 0

from __future__ import annotations

import re
import subprocess
from typing import Any

SERVICE_TYPES = ("_ipps._tcp", "_ipp._tcp")


def run(command: list[str], timeout: float = 8) -> str:
  try:
    result = subprocess.run(command, capture_output=True, text=True, timeout=timeout)
  except (OSError, subprocess.TimeoutExpired):
    return ""
  return result.stdout if result.returncode == 0 else ""


def printer_names() -> list[str]:
  return [line.strip() for line in run(["lpstat", "-e"]).splitlines() if line.strip()]


def default_printer() -> str:
  match = re.search(r"destination:\s*(\S+)", run(["lpstat", "-d"]))
  return match.group(1) if match else ""


def queue_uri(name: str) -> str:
  match = re.search(r"device for \S+:\s*(\S+)", run(["lpstat", "-v", name]))
  return match.group(1) if match else ""


def unescape_avahi(text: str) -> str:
  return re.sub(r"\\(\d{3})", lambda match: chr(int(match.group(1))), text)


def cups_name(service_name: str) -> str:
  return re.sub(r"_+", "_", re.sub(r"[^A-Za-z0-9]", "_", service_name)).strip("_")


def network_services() -> list[dict[str, Any]]:
  services = []
  for service_type in SERVICE_TYPES:
    for line in run(["avahi-browse", "-rpt", service_type]).splitlines():
      fields = line.split(";")
      if len(fields) < 10 or fields[0] != "=" or fields[2] != "IPv4":
        continue
      text_records = dict(
        item.strip('"').split("=", 1) for item in re.findall(r'"[^"]*"', fields[9]) if "=" in item
      )
      services.append({
        "name": unescape_avahi(fields[3]),
        "secure": service_type == "_ipps._tcp",
        "address": fields[7],
        "port": fields[8],
        "path": text_records.get("rp", "ipp/print"),
      })
  return services


def matching_service(printer: str, services: list[dict[str, Any]]) -> dict[str, Any] | None:
  for service in services:
    cleaned = cups_name(service["name"])
    if cleaned and (printer.startswith(cleaned) or cleaned.startswith(printer)):
      return service
  return None


def service_label(service: dict[str, Any]) -> str:
  return re.sub(r"\s*\([^)]*\)\s*$", "", service["name"])


def device_for(printer: str) -> dict[str, str]:
  uri = queue_uri(printer)
  host_match = re.match(r"ipps?://([^/:]+)", uri)
  service = matching_service(printer, network_services())
  name = service_label(service) if service else ""
  if host_match:
    return {"uri": uri, "address": host_match.group(1), "webUrl": f"http://{host_match.group(1)}/", "name": name}
  if service is None:
    return {"uri": "", "address": "", "webUrl": "", "name": ""}
  scheme = "ipps" if service["secure"] else "ipp"
  return {
    "uri": f"{scheme}://{service['address']}:{service['port']}/{service['path']}",
    "address": service["address"],
    "webUrl": f"http://{service['address']}/",
    "name": name,
  }

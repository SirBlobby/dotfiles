from __future__ import annotations

import re
import shutil
import subprocess
from pathlib import Path
from typing import Any

PAGE_SIZES_MM = {
  "a4": (210, 297),
  "letter": (215.9, 279.4),
  "legal": (215.9, 355.6),
}


class ScanError(Exception):
  pass


def available() -> bool:
  return shutil.which("scanimage") is not None


def find_devices() -> list[dict[str, str]]:
  try:
    output = subprocess.run(["scanimage", "-L"], capture_output=True, text=True, timeout=30).stdout
  except (OSError, subprocess.TimeoutExpired):
    return []
  devices = []
  for match in re.finditer(r"device `([^']+)' is an? (.+)", output):
    devices.append({"device": match.group(1), "description": match.group(2).strip()})
  return devices


def usable(device: str) -> bool:
  return device != "" and not device.startswith("v4l:")


def pick_device(devices: list[dict[str, str]], printer: str) -> dict[str, str] | None:
  scanners = [device for device in devices if usable(device["device"])]
  scanners.sort(key=lambda device: 0 if device["device"].startswith("airscan:") else 1)
  words = [word.lower() for word in re.findall(r"[A-Za-z]+\d+[A-Za-z]*", printer)]
  for device in scanners:
    text = (device["device"] + " " + device["description"]).lower()
    if any(word in text for word in words):
      return device
  airscan = [device for device in scanners if device["device"].startswith("airscan:")]
  return airscan[0] if airscan else None


def option_values(help_text: str, option: str) -> list[str]:
  match = re.search(rf"--{option} ([^\[\n]+)", help_text)
  if not match:
    return []
  return [value.strip() for value in match.group(1).strip().split("|") if value.strip()]


def device_options(device: str) -> dict[str, list[str]]:
  try:
    help_text = subprocess.run(["scanimage", "-d", device, "-A"], capture_output=True, text=True, timeout=30).stdout
  except (OSError, subprocess.TimeoutExpired):
    return {"sources": [], "modes": [], "resolutions": []}
  resolutions = []
  for value in option_values(help_text, "resolution"):
    number = re.match(r"\d+", value)
    if number:
      resolutions.append(number.group(0))
  return {
    "sources": option_values(help_text, "source"),
    "modes": option_values(help_text, "mode"),
    "resolutions": resolutions,
  }


def source_named(sources: list[str], kind: str) -> str:
  for source in sources:
    lowered = source.lower()
    if kind == "glass" and ("flatbed" in lowered or "platen" in lowered or "glass" in lowered):
      return source
    if kind == "feeder" and ("adf" in lowered or "feeder" in lowered) and "duplex" not in lowered:
      return source
    if kind == "duplex" and "duplex" in lowered:
      return source
  return ""


def mode_named(modes: list[str], colour: str) -> tuple[str, bool]:
  wanted = {"colour": ("color", "colour"), "grey": ("gray", "grey"), "bw": ("lineart", "binary", "black")}[colour]
  for mode in modes:
    if mode.lower().startswith(wanted):
      return mode, False
  if colour == "bw":
    grey, _ = mode_named(modes, "grey")
    return grey, True
  return "", False


def scan_pages(device: str, source: str, mode: str, dpi: str, size: str, work_directory: Path, batch: bool) -> list[Path]:
  command = ["scanimage", "-d", device, "--format=png", "--resolution", dpi]
  if source:
    command += ["--source", source]
  if mode:
    command += ["--mode", mode]
  if size in PAGE_SIZES_MM:
    width, height = PAGE_SIZES_MM[size]
    command += ["-x", str(width), "-y", str(height)]
  if batch:
    command += [f"--batch={work_directory}/page-%03d.png"]
  else:
    command += ["-o", str(work_directory / "page-001.png")]
  process = subprocess.run(command, capture_output=True, text=True)
  pages = sorted(work_directory.glob("page-*.png"))
  if not pages:
    message = (process.stderr or "").strip().splitlines()
    raise ScanError(message[-1] if message else "The scanner returned no pages")
  return pages


def save_pdf(pages: list[Path], destination: Path, dpi: str, threshold: bool) -> list[Path]:
  command = ["magick", "-density", dpi, "-units", "PixelsPerInch"] + [str(page) for page in pages]
  command += ["-threshold", "55%", "-monochrome", "-compress", "Group4"] if threshold else ["-compress", "JPEG", "-quality", "85"]
  run_magick(command + [str(destination)])
  return [destination]


def save_jpegs(pages: list[Path], destination: Path, threshold: bool) -> list[Path]:
  saved = []
  for index, page in enumerate(pages, start=1):
    target = destination if len(pages) == 1 else destination.with_name(f"{destination.stem} {index}.jpg")
    command = ["magick", str(page)] + (["-threshold", "55%"] if threshold else []) + ["-quality", "90", str(target)]
    run_magick(command)
    saved.append(target)
  return saved


def run_magick(command: list[str]) -> None:
  process = subprocess.run(command, capture_output=True, text=True)
  if process.returncode != 0:
    raise ScanError("Could not save the scan: " + (process.stderr.strip().splitlines() or ["magick failed"])[-1])


def scan(device: str, options: dict[str, list[str]], settings: dict[str, Any], work_directory: Path, destination: Path) -> list[Path]:
  mode, threshold = mode_named(options["modes"], settings["colour"])
  dpi = str(settings["dpi"])
  if settings["source"] == "auto":
    feeder = source_named(options["sources"], "feeder")
    glass = source_named(options["sources"], "glass")
    try:
      pages = scan_pages(device, feeder, mode, dpi, settings["size"], work_directory, True) if feeder else []
    except ScanError:
      pages = []
    if not pages:
      pages = scan_pages(device, glass, mode, dpi, settings["size"], work_directory, False)
  else:
    source = source_named(options["sources"], settings["source"])
    pages = scan_pages(device, source, mode, dpi, settings["size"], work_directory, settings["source"] != "glass")
  if settings["format"] == "pdf":
    return save_pdf(pages, destination.with_suffix(".pdf"), dpi, threshold)
  return save_jpegs(pages, destination.with_suffix(".jpg"), threshold)

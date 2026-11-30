from __future__ import annotations

import json
import os
import re
from pathlib import Path
from typing import Any

from web import ServiceError, request

SESSION_FILE = Path(os.environ.get("XDG_RUNTIME_DIR", "/tmp")) / "blob" / "qbittorrent-session"
TORRENT_LIMIT = 30
DOWNLOADING = ("downloading", "metaDL", "forcedDL", "stalledDL", "queuedDL", "checkingDL", "allocating")
SEEDING = ("uploading", "forcedUP", "stalledUP", "queuedUP", "checkingUP")
PAUSED = ("pausedDL", "pausedUP", "stoppedDL", "stoppedUP")


class Client:
  def __init__(self, url: str, username: str, password: str) -> None:
    self.login_failed = False
    self.url = url
    self.username = username
    self.password = password
    self.cookie = self.saved_cookie()

  def saved_cookie(self) -> str:
    try:
      saved = json.loads(SESSION_FILE.read_text(encoding="utf-8"))
    except (OSError, ValueError):
      return ""
    self.login_failed = saved.get("url") == self.url and saved.get("loginFailed") is True
    return saved.get("cookie", "") if saved.get("url") == self.url else ""

  def save_cookie(self, login_failed: bool = False) -> None:
    SESSION_FILE.parent.mkdir(parents=True, exist_ok=True)
    SESSION_FILE.touch(mode=0o600, exist_ok=True)
    os.chmod(SESSION_FILE, 0o600)
    SESSION_FILE.write_text(json.dumps({"url": self.url, "cookie": self.cookie, "loginFailed": login_failed}), encoding="utf-8")

  def login(self) -> None:
    if self.login_failed:
      raise ServiceError("qBittorrent refused the username or password. Fix them in setup to try again")
    try:
      body, headers = request(
        f"{self.url}/api/v2/auth/login",
        {"Referer": self.url, "Origin": self.url},
        {"username": self.username, "password": self.password},
      )
    except ServiceError as error:
      if "refused" in str(error):
        self.cookie = ""
        self.save_cookie(login_failed=True)
      raise
    match = re.search(r"((?:QBT_)?SID[A-Za-z0-9_]*)=([^;]+)", headers.get("Set-Cookie", ""))
    if body.strip() != b"Ok." or not match:
      self.cookie = ""
      self.save_cookie(login_failed=True)
      raise ServiceError("qBittorrent refused the username or password. Fix them in setup to try again")
    self.cookie = f"{match.group(1)}={match.group(2)}"
    self.save_cookie()

  def call(self, path: str, data: dict[str, str] | None = None) -> bytes:
    for attempt in range(2):
      headers = {"Referer": self.url, "Origin": self.url}
      if self.cookie:
        headers["Cookie"] = self.cookie
      try:
        body, _ = request(f"{self.url}/api/v2/{path}", headers, data, "POST" if data is not None else "GET")
        return body
      except ServiceError:
        if attempt == 1:
          raise
        self.login()
    return b""

  def json(self, path: str) -> Any:
    try:
      return json.loads(self.call(path) or b"null")
    except ValueError as error:
      raise ServiceError("qBittorrent sent something that is not JSON") from error

  def version_at_least_five(self) -> bool:
    version = self.call("app/version").decode(errors="replace").lstrip("v")
    return version[:1].isdigit() and int(version.split(".")[0]) >= 5


def torrent(item: dict[str, Any]) -> dict[str, Any]:
  state = item.get("state", "")
  return {
    "hash": item.get("hash", ""),
    "name": item.get("name", ""),
    "progress": round(float(item.get("progress", 0)), 4),
    "state": "downloading" if state in DOWNLOADING else "seeding" if state in SEEDING else "paused" if state in PAUSED else "error" if "error" in state.lower() or state == "missingFiles" else "other",
    "rawState": state,
    "downloadSpeed": item.get("dlspeed", 0),
    "uploadSpeed": item.get("upspeed", 0),
    "etaSeconds": item.get("eta", 0) if item.get("eta", 8640000) < 8640000 else -1,
    "size": item.get("size", 0),
    "seeds": item.get("num_seeds", 0),
  }


def status(client: Client) -> dict[str, Any]:
  if not client.url:
    raise ServiceError("Add your qBittorrent address in setup")
  transfer = client.json("transfer/info")
  alternative = client.call("transfer/speedLimitsMode").strip() == b"1"
  items = client.json("torrents/info?sort=added_on&reverse=true") or []
  torrents = [torrent(item) for item in items]
  counts = {"downloading": 0, "seeding": 0, "paused": 0, "error": 0}
  for entry in torrents:
    if entry["state"] in counts:
      counts[entry["state"]] += 1
  order = {"downloading": 0, "error": 1, "paused": 2, "seeding": 3, "other": 4}
  torrents.sort(key=lambda entry: order[entry["state"]])
  return {
    "downloadSpeed": transfer.get("dl_info_speed", 0),
    "uploadSpeed": transfer.get("up_info_speed", 0),
    "downloadedSession": transfer.get("dl_info_data", 0),
    "uploadedSession": transfer.get("up_info_data", 0),
    "connection": transfer.get("connection_status", ""),
    "alternativeSpeeds": alternative,
    "counts": counts,
    "total": len(torrents),
    "torrents": torrents[:TORRENT_LIMIT],
    "webUrl": client.url,
  }


def action(client: Client, name: str, value: str) -> None:
  newer = client.version_at_least_five()
  if name in ("pause", "resume"):
    endpoint = {"pause": "stop" if newer else "pause", "resume": "start" if newer else "resume"}[name]
    client.call(f"torrents/{endpoint}", {"hashes": value or "all"})
  elif name == "toggle-alternative":
    client.call("transfer/toggleSpeedLimitsMode", {})
  elif name == "add" and value.startswith(("magnet:", "http://", "https://")):
    client.call("torrents/add", {"urls": value})
  elif name == "remove" and re.fullmatch(r"[0-9a-fA-F]{40}|[0-9a-fA-F]{64}", value):
    client.call("torrents/delete", {"hashes": value, "deleteFiles": "false"})
  else:
    raise ServiceError(f"Unknown qBittorrent action {name}")

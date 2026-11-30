from __future__ import annotations

import json
import subprocess
import urllib.error
import urllib.parse
import urllib.request
from typing import Any

TIMEOUT = 5
USER_AGENT = "Mozilla/5.0 (X11; Linux x86_64) BlobShell/1.0"
KEYRING_SERVICE = "blob-homelab"


class ServiceError(Exception):
  pass


def request(url: str, headers: dict[str, str] | None = None, data: dict[str, str] | None = None, method: str | None = None) -> tuple[bytes, dict[str, str]]:
  body = urllib.parse.urlencode(data).encode() if data is not None else None
  prepared = urllib.request.Request(url, data=body, headers=dict({"User-Agent": USER_AGENT}, **(headers or {})), method=method)
  try:
    with urllib.request.urlopen(prepared, timeout=TIMEOUT) as response:
      cookies = response.headers.get_all("Set-Cookie") or []
      return response.read(), dict(response.headers, **{"Set-Cookie": "; ".join(cookies)})
  except urllib.error.HTTPError as error:
    if error.code in (401, 403):
      detail = error.read(200).decode(errors="replace")
      if "error code: 10" in detail:
        raise ServiceError("Cloudflare blocked the request before it reached the server") from error
      if "banned" in detail.lower():
        raise ServiceError("qBittorrent has banned this address after failed logins; wait for the ban to end") from error
      raise ServiceError("The server refused the key or password") from error
    raise ServiceError(f"The server answered {error.code}") from error
  except (urllib.error.URLError, OSError) as error:
    reason = getattr(error, "reason", error)
    raise ServiceError(f"Could not reach the server: {reason}") from error


def get_json(url: str, headers: dict[str, str] | None = None) -> Any:
  body, _ = request(url, dict(headers or {}, Accept="application/json"))
  try:
    return json.loads(body or b"null")
  except ValueError as error:
    raise ServiceError("The server sent something that is not JSON") from error


def lookup_secret(key: str) -> str:
  try:
    result = subprocess.run(
      ["secret-tool", "lookup", "service", KEYRING_SERVICE, "key", key],
      capture_output=True, text=True, timeout=10,
    )
  except (OSError, subprocess.TimeoutExpired):
    return ""
  return result.stdout.strip() if result.returncode == 0 else ""


def store_secret(key: str, label: str, secret: str) -> bool:
  try:
    result = subprocess.run(
      ["secret-tool", "store", f"--label={label}", "service", KEYRING_SERVICE, "key", key],
      input=secret, capture_output=True, text=True, timeout=30,
    )
  except (OSError, subprocess.TimeoutExpired):
    return False
  return result.returncode == 0


def clear_secret(key: str) -> None:
  subprocess.run(["secret-tool", "clear", "service", KEYRING_SERVICE, "key", key], capture_output=True)

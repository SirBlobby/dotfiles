from __future__ import annotations

from typing import Any

from web import ServiceError, get_json

RECENT_COUNT = 8


def headers(token: str) -> dict[str, str]:
  return {"X-Plex-Token": token, "X-Plex-Client-Identifier": "blob-shell", "X-Plex-Product": "Blob shell"}


def episode_label(item: dict[str, Any]) -> str:
  if item.get("type") == "episode":
    season = item.get("parentIndex")
    episode = item.get("index")
    code = f"S{int(season):02d}E{int(episode):02d}  ·  " if season is not None and episode is not None else ""
    return code + str(item.get("title", ""))
  if item.get("type") == "track":
    return str(item.get("grandparentTitle", ""))
  return str(item.get("year", "") or "")


def item_title(item: dict[str, Any]) -> str:
  if item.get("type") in ("episode", "track"):
    return str(item.get("grandparentTitle") if item.get("type") == "episode" else item.get("title", ""))
  if item.get("type") == "season":
    return f"{item.get('parentTitle', '')}  ·  {item.get('title', '')}"
  return str(item.get("title", ""))


def session(item: dict[str, Any]) -> dict[str, Any]:
  transcode = item.get("TranscodeSession")
  duration = int(item.get("duration") or 0)
  offset = int(item.get("viewOffset") or 0)
  return {
    "title": item_title(item),
    "detail": episode_label(item),
    "type": item.get("type", ""),
    "user": (item.get("User") or {}).get("title", ""),
    "player": (item.get("Player") or {}).get("title") or (item.get("Player") or {}).get("product", ""),
    "state": (item.get("Player") or {}).get("state", "playing"),
    "progress": round(offset / duration, 4) if duration else 0,
    "remainingMinutes": max(0, round((duration - offset) / 60000)) if duration else 0,
    "transcode": transcode is not None and (transcode.get("videoDecision") == "transcode" or transcode.get("audioDecision") == "transcode"),
    "bandwidthKbps": int((item.get("Session") or {}).get("bandwidth") or 0),
  }


def status(url: str, token: str) -> dict[str, Any]:
  if not token:
    raise ServiceError("Add your Plex token in setup")
  auth = headers(token)
  identity = get_json(f"{url}/", auth).get("MediaContainer", {})
  sessions = get_json(f"{url}/status/sessions", auth).get("MediaContainer", {}).get("Metadata", []) or []
  sections = get_json(f"{url}/library/sections", auth).get("MediaContainer", {}).get("Directory", []) or []
  libraries = []
  for section in sections:
    counted = get_json(
      f"{url}/library/sections/{section['key']}/all",
      dict(auth, **{"X-Plex-Container-Start": "0", "X-Plex-Container-Size": "0"}),
    ).get("MediaContainer", {})
    libraries.append({"title": section.get("title", ""), "type": section.get("type", ""), "count": counted.get("totalSize", counted.get("size", 0))})
  recent = get_json(
    f"{url}/library/recentlyAdded",
    dict(auth, **{"X-Plex-Container-Start": "0", "X-Plex-Container-Size": str(RECENT_COUNT)}),
  ).get("MediaContainer", {}).get("Metadata", []) or []
  return {
    "name": identity.get("friendlyName", "Plex"),
    "version": str(identity.get("version", "")).split("-")[0],
    "sessions": [session(item) for item in sessions],
    "libraries": libraries,
    "recent": [{"title": item_title(item), "detail": episode_label(item), "type": item.get("type", ""), "addedAt": int(item.get("addedAt") or 0)} for item in recent[:RECENT_COUNT]],
    "webUrl": f"{url}/web",
  }

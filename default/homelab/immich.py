from __future__ import annotations

from typing import Any

from web import ServiceError, get_json


def status(url: str, key: str) -> dict[str, Any]:
  if not key:
    raise ServiceError("Add your Immich API key in setup")
  auth = {"x-api-key": key}
  version = get_json(f"{url}/api/server/version", auth)
  storage = get_json(f"{url}/api/server/storage", auth)
  admin = True
  try:
    statistics = get_json(f"{url}/api/server/statistics", auth)
    photos, videos, usage = statistics.get("photos", 0), statistics.get("videos", 0), statistics.get("usage", 0)
    users = len(statistics.get("usageByUser", []))
  except ServiceError:
    admin = False
    own = get_json(f"{url}/api/assets/statistics", auth)
    photos, videos, usage, users = own.get("images", 0), own.get("videos", 0), None, 1
  jobs = []
  if admin:
    try:
      queues = get_json(f"{url}/api/jobs", auth)
    except ServiceError:
      queues = {}
    for name, queue in sorted(queues.items()):
      counts = queue.get("jobCounts", {})
      busy = counts.get("active", 0) + counts.get("waiting", 0) + counts.get("delayed", 0)
      if busy or counts.get("failed", 0) or queue.get("queueStatus", {}).get("isPaused"):
        jobs.append({
          "name": name,
          "active": counts.get("active", 0),
          "waiting": counts.get("waiting", 0) + counts.get("delayed", 0),
          "failed": counts.get("failed", 0),
          "paused": bool(queue.get("queueStatus", {}).get("isPaused")),
        })
  return {
    "version": f"{version.get('major', 0)}.{version.get('minor', 0)}.{version.get('patch', 0)}",
    "admin": admin,
    "photos": photos,
    "videos": videos,
    "usageBytes": usage,
    "users": users,
    "diskSizeBytes": storage.get("diskSizeRaw", 0),
    "diskUsedBytes": storage.get("diskUseRaw", 0),
    "diskPercent": storage.get("diskUsagePercentage", 0),
    "jobs": jobs,
    "webUrl": url,
  }

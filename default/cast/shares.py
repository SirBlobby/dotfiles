from __future__ import annotations

import json
import subprocess
from typing import Any

CAMERA_APIS = ("v4l2", "libcamera")
PORTAL_WORDS = ("xdph", "portal")


def pipewire_objects() -> list[dict[str, Any]]:
  try:
    output = subprocess.run(["pw-dump"], capture_output=True, text=True, timeout=5).stdout
    return json.loads(output or "[]")
  except (OSError, subprocess.TimeoutExpired, ValueError):
    return []


def props(entry: dict[str, Any]) -> dict[str, Any]:
  return (entry.get("info") or {}).get("props") or {}


def client_name(client: dict[str, Any] | None, node: dict[str, Any]) -> str:
  client_props = props(client) if client else {}
  node_props = props(node)
  for value in (
    node_props.get("application.name"),
    client_props.get("application.name"),
    client_props.get("application.process.binary"),
    node_props.get("node.description"),
    node_props.get("node.name"),
  ):
    if value:
      return str(value)
  return "Unknown app"


def is_screen_source(node: dict[str, Any], client: dict[str, Any] | None) -> bool:
  node_props = props(node)
  if node_props.get("media.class") != "Video/Source" or node_props.get("device.api") in CAMERA_APIS:
    return False
  text = " ".join(str(value) for value in (
    node_props.get("node.name", ""),
    props(client).get("application.process.binary", "") if client else "",
    props(client).get("application.name", "") if client else "",
  )).lower()
  return any(word in text for word in PORTAL_WORDS)


def screen_shares() -> list[dict[str, Any]]:
  objects = pipewire_objects()
  clients = {entry["id"]: entry for entry in objects if str(entry.get("type", "")).endswith("Client")}
  nodes = {entry["id"]: entry for entry in objects if str(entry.get("type", "")).endswith("Node")}
  links = [entry for entry in objects if str(entry.get("type", "")).endswith("Link")]
  sources = {
    node_id for node_id, node in nodes.items()
    if is_screen_source(node, clients.get(props(node).get("client.id")))
  }
  shares: dict[str, dict[str, Any]] = {}
  for link in links:
    info = link.get("info") or {}
    if info.get("output-node-id") not in sources:
      continue
    reader = nodes.get(info.get("input-node-id"))
    if reader is None:
      continue
    reader_client = clients.get(props(reader).get("client.id"))
    name = client_name(reader_client, reader)
    process_id = props(reader_client).get("application.process.id") if reader_client else None
    shares.setdefault(name, {"app": name, "pid": process_id, "kind": "screen"})
  return list(shares.values())


def recording_running() -> bool:
  return subprocess.run(["pgrep", "--quiet", "-f", "^gpu-screen-recorder"]).returncode == 0

from __future__ import annotations

import ssl
import struct
import urllib.error
import urllib.parse
import urllib.request
from typing import Any

GET_PRINTER_ATTRIBUTES = 0x000B
GET_JOBS = 0x000A

OPERATION_GROUP = 0x01
JOB_GROUP = 0x02
END_OF_ATTRIBUTES = 0x03
PRINTER_GROUP = 0x04

INTEGER_TAGS = (0x21, 0x23)
BOOLEAN_TAG = 0x22
KEYWORD_TAG = 0x44
URI_TAG = 0x45
CHARSET_TAG = 0x47
LANGUAGE_TAG = 0x48
NAME_TAG = 0x42
BEGIN_COLLECTION_TAG = 0x34
END_COLLECTION_TAG = 0x37
MEMBER_NAME_TAG = 0x4A

REQUEST_TIMEOUT = 4


class IppError(Exception):
  pass


def encode_attribute(tag: int, name: str, values: list[Any]) -> bytes:
  encoded = b""
  for index, value in enumerate(values):
    attribute_name = name.encode("utf-8") if index == 0 else b""
    if isinstance(value, bool):
      raw = b"\x01" if value else b"\x00"
    elif isinstance(value, int):
      raw = struct.pack(">i", value)
    else:
      raw = str(value).encode("utf-8")
    encoded += struct.pack(">BH", tag, len(attribute_name)) + attribute_name + struct.pack(">H", len(raw)) + raw
  return encoded


def build_request(operation: int, printer_uri: str, attributes: list[tuple[int, str, list[Any]]]) -> bytes:
  body = struct.pack(">BBHI", 2, 0, operation, 1)
  body += bytes([OPERATION_GROUP])
  body += encode_attribute(CHARSET_TAG, "attributes-charset", ["utf-8"])
  body += encode_attribute(LANGUAGE_TAG, "attributes-natural-language", ["en"])
  body += encode_attribute(URI_TAG, "printer-uri", [printer_uri])
  for tag, name, values in attributes:
    body += encode_attribute(tag, name, values)
  return body + bytes([END_OF_ATTRIBUTES])


def decode_value(tag: int, raw: bytes) -> Any:
  if tag in INTEGER_TAGS and len(raw) == 4:
    return struct.unpack(">i", raw)[0]
  if tag == BOOLEAN_TAG and len(raw) == 1:
    return raw != b"\x00"
  return raw.decode("utf-8", errors="replace")


def parse_response(body: bytes) -> tuple[int, list[tuple[int, dict[str, list[Any]]]]]:
  if len(body) < 8:
    raise IppError("Short IPP response")
  status = struct.unpack(">H", body[2:4])[0]
  groups: list[tuple[int, dict[str, list[Any]]]] = []
  current: dict[str, list[Any]] | None = None
  last_name = ""
  collection_depth = 0
  offset = 8
  while offset < len(body):
    tag = body[offset]
    offset += 1
    if tag == END_OF_ATTRIBUTES:
      break
    if tag < 0x10:
      current = {}
      groups.append((tag, current))
      continue
    name_length = struct.unpack(">H", body[offset:offset + 2])[0]
    offset += 2
    name = body[offset:offset + name_length].decode("utf-8", errors="replace")
    offset += name_length
    value_length = struct.unpack(">H", body[offset:offset + 2])[0]
    offset += 2
    raw = body[offset:offset + value_length]
    offset += value_length
    if tag == BEGIN_COLLECTION_TAG:
      collection_depth += 1
      if name:
        last_name = name
      continue
    if tag == END_COLLECTION_TAG:
      collection_depth = max(0, collection_depth - 1)
      continue
    if collection_depth > 0 or tag == MEMBER_NAME_TAG or current is None:
      continue
    if name:
      last_name = name
      current[name] = [decode_value(tag, raw)]
    elif last_name in current:
      current[last_name].append(decode_value(tag, raw))
  return status, groups


def http_url(printer_uri: str) -> str:
  parts = urllib.parse.urlsplit(printer_uri)
  scheme = {"ipps": "https", "ipp": "http"}.get(parts.scheme, parts.scheme)
  netloc = parts.netloc if parts.port or parts.scheme not in ("ipp", "ipps") else f"{parts.netloc}:631"
  return urllib.parse.urlunsplit((scheme, netloc, parts.path or "/", parts.query, ""))


def send(printer_uri: str, operation: int, attributes: list[tuple[int, str, list[Any]]]) -> list[tuple[int, dict[str, list[Any]]]]:
  request = urllib.request.Request(
    http_url(printer_uri),
    data=build_request(operation, printer_uri, attributes),
    headers={"Content-Type": "application/ipp"},
    method="POST",
  )
  context = ssl.create_default_context()
  context.check_hostname = False
  context.verify_mode = ssl.CERT_NONE
  try:
    with urllib.request.urlopen(request, timeout=REQUEST_TIMEOUT, context=context) as response:
      body = response.read()
  except (OSError, urllib.error.URLError) as error:
    raise IppError(str(error)) from error
  status, groups = parse_response(body)
  if status >= 0x0400:
    raise IppError(f"IPP status 0x{status:04x}")
  return groups


def printer_attributes(printer_uri: str, names: list[str]) -> dict[str, list[Any]]:
  groups = send(printer_uri, GET_PRINTER_ATTRIBUTES, [(KEYWORD_TAG, "requested-attributes", names)])
  for tag, attributes in groups:
    if tag == PRINTER_GROUP:
      return attributes
  return {}


def jobs(server_uri: str, user: str, names: list[str]) -> list[dict[str, list[Any]]]:
  groups = send(server_uri, GET_JOBS, [
    (NAME_TAG, "requesting-user-name", [user]),
    (KEYWORD_TAG, "which-jobs", ["not-completed"]),
    (KEYWORD_TAG, "requested-attributes", names),
  ])
  return [attributes for tag, attributes in groups if tag == JOB_GROUP]

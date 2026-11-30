from __future__ import annotations

import functools
import http.server
import shutil
import signal
import subprocess
import threading
import time
from pathlib import Path

import chromecast

PORT = 8765
PLAYLIST_NAME = "screen.m3u8"
PLAYLIST_WAIT_SECONDS = 15
RECORDER = "/usr/bin/gpu-screen-recorder"


class StreamHandler(http.server.SimpleHTTPRequestHandler):
  def end_headers(self) -> None:
    self.send_header("Access-Control-Allow-Origin", "*")
    self.send_header("Cache-Control", "no-cache")
    super().end_headers()

  def guess_type(self, path: str) -> str:
    if str(path).endswith(".m3u8"):
      return "application/vnd.apple.mpegurl"
    if str(path).endswith(".ts"):
      return "video/mp2t"
    return super().guess_type(path)

  def log_message(self, format: str, *arguments: object) -> None:
    pass


class Mirror:
  def __init__(self, address: str, monitor: str, local_address: str, work_directory: Path) -> None:
    self.address = address
    self.monitor = monitor
    self.local_address = local_address
    self.work_directory = work_directory
    self.processes: list[subprocess.Popen] = []
    self.server: http.server.ThreadingHTTPServer | None = None
    self.stopping = False

  def start_capture(self) -> None:
    if self.work_directory.exists():
      shutil.rmtree(self.work_directory)
    self.work_directory.mkdir(parents=True)
    recorder = subprocess.Popen(
      [RECORDER, "-w", self.monitor, "-c", "mpegts", "-k", "h264", "-f", "30", "-q", "high",
       "-a", "default_output", "-ac", "aac", "-keyint", "1", "-cursor", "yes"],
      stdout=subprocess.PIPE,
      stderr=subprocess.DEVNULL,
    )
    segmenter = subprocess.Popen(
      ["ffmpeg", "-loglevel", "error", "-i", "pipe:0", "-c", "copy", "-f", "hls",
       "-hls_time", "1", "-hls_list_size", "6", "-hls_flags", "delete_segments+omit_endlist",
       str(self.work_directory / PLAYLIST_NAME)],
      stdin=recorder.stdout,
      stdout=subprocess.DEVNULL,
      stderr=subprocess.DEVNULL,
    )
    recorder.stdout.close()
    self.processes = [recorder, segmenter]

  def start_server(self) -> None:
    handler = functools.partial(StreamHandler, directory=str(self.work_directory))
    self.server = http.server.ThreadingHTTPServer((self.local_address, PORT), handler)
    threading.Thread(target=self.server.serve_forever, daemon=True).start()

  def wait_for_playlist(self) -> bool:
    deadline = time.time() + PLAYLIST_WAIT_SECONDS
    while time.time() < deadline:
      if (self.work_directory / PLAYLIST_NAME).is_file() and len(list(self.work_directory.glob("*.ts"))) >= 2:
        return True
      if any(process.poll() is not None for process in self.processes):
        return False
      time.sleep(0.3)
    return False

  def stop(self, *_: object) -> None:
    if self.stopping:
      return
    self.stopping = True
    chromecast.catt(self.address, "stop", timeout=8)
    for process in self.processes:
      if process.poll() is None:
        process.send_signal(signal.SIGINT)
    for process in self.processes:
      try:
        process.wait(timeout=5)
      except subprocess.TimeoutExpired:
        process.kill()
    if self.server is not None:
      self.server.shutdown()
    shutil.rmtree(self.work_directory, ignore_errors=True)

  def run(self) -> str:
    signal.signal(signal.SIGTERM, self.stop)
    signal.signal(signal.SIGINT, self.stop)
    try:
      self.start_server()
    except OSError as error:
      return f"Could not open port {PORT}: {error}"
    self.start_capture()
    if not self.wait_for_playlist():
      self.stop()
      return "Screen capture did not start"
    url = f"http://{self.local_address}:{PORT}/{PLAYLIST_NAME}"
    result = chromecast.catt(self.address, "cast", "--force-default", url, timeout=30)
    if result.returncode != 0:
      self.stop()
      detail = (result.stderr or result.stdout).strip().splitlines()
      return "The TV did not start the stream" + (": " + detail[-1] if detail else "")
    while not self.stopping and all(process.poll() is None for process in self.processes):
      time.sleep(0.5)
    stopped_by_request = self.stopping
    self.stop()
    return "" if stopped_by_request else "Screen capture stopped"

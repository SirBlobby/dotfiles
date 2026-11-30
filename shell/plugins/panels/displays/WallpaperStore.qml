import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import "WallpaperModel.js" as WallpaperModel

Item {
  id: root
  visible: false

  property string directory: Quickshell.env("HOME") + "/wallpapers"
  property var outputs: []
  property var wallpapers: []
  property string globalPath: ""
  property var assignments: ({})

  function refresh() {
    if (!outputProcess.running) outputProcess.running = true
    if (!assignmentProcess.running) assignmentProcess.running = true
    if (!listProcess.running) listProcess.running = true
  }

  function apply(monitorName, path) {
    if (monitorName === "") {
      Quickshell.execDetached(["blob-bg-set", path])
      root.globalPath = path
      return
    }
    Quickshell.execDetached(["blob-bg-monitor", monitorName, path])
    var next = Object.assign({}, root.assignments)
    next[monitorName] = path
    root.assignments = next
  }

  function clear(monitorName) {
    if (monitorName === "") return
    Quickshell.execDetached(["blob-bg-monitor", monitorName, "--clear"])
    var next = Object.assign({}, root.assignments)
    delete next[monitorName]
    root.assignments = next
  }

  Process {
    id: outputProcess
    command: ["bash", "-c", "hyprctl monitors -j | jq -r '.[].name'"]
    stdout: StdioCollector { onStreamFinished: root.outputs = WallpaperModel.parseList(text) }
  }

  Process {
    id: assignmentProcess
    command: ["bash", "-c",
      'state="$HOME/.local/state/blob"; ' +
      'current=$(readlink -f "$state/current/background" 2>/dev/null) && printf "*global*\\t%s\\n" "$current"; ' +
      'dir="$state/backgrounds"; [[ -d $dir ]] || exit 0; ' +
      'for link in "$dir"/*; do [[ -e $link ]] || continue; ' +
      'printf "%s\\t%s\\n" "${link##*/}" "$(readlink -f "$link")"; done']
    stdout: StdioCollector {
      onStreamFinished: {
        var parsed = WallpaperModel.parseAssignments(text)
        root.globalPath = parsed.global
        root.assignments = parsed.monitors
      }
    }
  }

  Process {
    id: listProcess
    command: ["bash", "-c",
      'find -L "$1" -maxdepth 1 -type f \\( -iname "*.jpg" -o -iname "*.jpeg" ' +
      '-o -iname "*.png" -o -iname "*.webp" -o -iname "*.gif" \\) | sort',
      "--", root.directory]
    stdout: StdioCollector {
      onStreamFinished: {
        var found = WallpaperModel.parseList(text)
        found.sort(function(a, b) { return WallpaperModel.displayName(a).localeCompare(WallpaperModel.displayName(b)) })
        root.wallpapers = found
      }
    }
  }
}

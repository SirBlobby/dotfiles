import QtQuick
import Quickshell.Io
import "DetailModel.js" as DetailModel

Item {
  id: root
  visible: false

  property var city: null
  property var details: ({})
  property var fetchedTimes: ({})
  property bool failed: false

  readonly property int refreshMinutes: 15
  readonly property string cityId: city ? city.id : ""
  readonly property var detail: cityId && details[cityId] ? details[cityId] : null
  readonly property bool loading: detailProcess.running

  function refresh(force) {
    if (!root.city) return
    var fetchedAt = root.fetchedTimes[root.cityId] || 0
    if (force || Date.now() - fetchedAt > root.refreshMinutes * 60000) fetch()
  }

  function fetch() {
    if (!root.city || detailProcess.running) return
    root.failed = false
    detailProcess.requestedId = root.cityId
    detailProcess.command = ["curl", "-fsS", "--max-time", "10", DetailModel.detailUrl(root.city)]
    detailProcess.running = true
  }

  function store(cityId, parsed) {
    var nextDetails = Object.assign({}, root.details)
    var nextTimes = Object.assign({}, root.fetchedTimes)
    nextDetails[cityId] = parsed
    nextTimes[cityId] = Date.now()
    root.details = nextDetails
    root.fetchedTimes = nextTimes
  }

  onCityIdChanged: refresh(false)

  Process {
    id: detailProcess

    property string requestedId: ""

    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var parsed = DetailModel.parseDetail(text)
        if (parsed) root.store(detailProcess.requestedId, parsed)
        else root.failed = true
      }
    }

    onExited: function(exitCode) {
      if (exitCode !== 0) root.failed = true
      if (detailProcess.requestedId !== root.cityId) Qt.callLater(root.refresh, false)
    }
  }
}

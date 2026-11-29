import QtQuick
import Quickshell.Io
import "Model.js" as Model

Item {
  id: root
  visible: false

  property var settings: ({})
  property var accounts: []
  property string activeAccountId: ""
  property int dataRevision: 0
  property string pendingUpdateKind: ""

  readonly property var record: Model.findAccount(accounts, activeAccountId)
  readonly property int refreshIntervalSec: Math.max(30, Number(setting("refreshIntervalSec", 900)) || 900)

  function setting(name, fallback) {
    var value = settings ? settings[name] : undefined
    return value === undefined || value === null ? fallback : value
  }

  function refresh() { runUpdate("force") }
  function refreshLimits() { runUpdate("limits") }

  function updateCommand(kind) {
    var command = ["blob-agent-usage-claude", "--all-accounts"]
    if (kind === "force") command.push("--force")
    if (kind === "limits") command.push("--limits-only")
    return command
  }

  function runUpdate(kind) {
    if (collectorProcess.running) {
      if (kind === "force" || pendingUpdateKind === "") pendingUpdateKind = kind
      return
    }
    collectorProcess.command = updateCommand(kind)
    collectorProcess.running = true
  }

  function applyRecords(text) {
    try {
      var parsed = Model.parseAccounts(text)
      accounts = parsed.accounts
      activeAccountId = parsed.active
      dataRevision++
      var retry = accounts.some(function(account) { return account && account.retryAdvised === true })
      if (retry) limitsRetry.restart()
      else limitsRetry.stop()
    } catch (error) {
      console.warn("agents", "Ignoring bad usage record", error)
    }
  }

  function runAccountCommand(commandArguments) {
    accountProcess.command = ["blob-agent-accounts"].concat(commandArguments)
    if (!accountProcess.running) accountProcess.running = true
  }

  function switchAccount(accountId) {
    if (accountId === activeAccountId) return
    activeAccountId = accountId
    dataRevision++
    runAccountCommand(["switch", accountId])
  }

  function addAccount(label) {
    var trimmed = String(label || "").trim()
    if (trimmed !== "") runAccountCommand(["add", trimmed])
  }

  function signIn(accountId) {
    runAccountCommand(["login", accountId])
  }

  function renameAccount(accountId, label) {
    var trimmed = String(label || "").trim()
    if (trimmed === "") return
    accounts = accounts.map(function(account) {
      if (account.accountId !== accountId) return account
      var copy = {}
      for (var key in account) copy[key] = account[key]
      copy.accountLabel = trimmed
      return copy
    })
    dataRevision++
    runAccountCommand(["rename", accountId, trimmed])
  }

  function moveAccount(accountId, direction) {
    var from = -1
    for (var i = 0; i < accounts.length; i++) if (accounts[i].accountId === accountId) from = i
    var to = direction === "up" ? from - 1 : from + 1
    if (from < 0 || to < 0 || to >= accounts.length) return
    var reordered = accounts.slice()
    reordered[from] = accounts[to]
    reordered[to] = accounts[from]
    accounts = reordered
    dataRevision++
    runAccountCommand(["move", accountId, direction])
  }

  function removeAccount(accountId) {
    if (accountId !== "default") runAccountCommand(["remove", accountId])
  }

  Process {
    id: collectorProcess
    running: false

    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.applyRecords(text)
    }

    stderr: StdioCollector {
      waitForEnd: true
      onStreamFinished: if (text.trim() !== "") console.warn("agents", text.trim())
    }

    onExited: {
      if (root.pendingUpdateKind === "") return
      var kind = root.pendingUpdateKind
      root.pendingUpdateKind = ""
      root.runUpdate(kind)
    }
  }

  Component.onCompleted: runAccountCommand(["list"])

  Process {
    id: accountProcess
    onExited: root.runUpdate("limits")
  }

  Timer {
    interval: root.refreshIntervalSec * 1000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: root.runUpdate("normal")
  }

  Timer {
    id: limitsRetry
    interval: 30000
    repeat: false
    onTriggered: root.runUpdate("limits")
  }

  Timer {
    interval: 20000
    running: root.accounts.some(function(account) { return account && account.signedIn === false })
    repeat: true
    onTriggered: root.runUpdate("limits")
  }
}

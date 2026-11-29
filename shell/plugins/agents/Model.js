function numberValue(value) {
  var n = Number(value || 0)
  return isFinite(n) ? Math.round(n) : 0
}

function clamp(value, low, high) {
  return Math.max(low, Math.min(high, value))
}

function formatTokenCount(count) {
  if (count === undefined || count === null) return "0"
  if (count >= 1e9) return (count / 1e9).toFixed(1) + "B"
  if (count >= 1e6) return (count / 1e6).toFixed(1) + "M"
  if (count >= 1e3) return (count / 1e3).toFixed(1) + "K"
  return String(count)
}

function modelWordCase(word) {
  if (word === "gpt") return "GPT"
  return word.charAt(0).toUpperCase() + word.slice(1)
}

function friendlyModelName(modelId) {
  if (!modelId) return "Unknown"
  var name = String(modelId).replace(/^claude-/, "").replace(/-\d{8}$/, "")
  var parts = name.split("-")
  var words = []
  var version = []
  for (var i = 0; i < parts.length; i++) {
    var part = parts[i]
    if (part === "") continue
    if (/^\d/.test(part)) {
      version.push(part)
      continue
    }
    if (version.length > 0) {
      words.push(version.join("."))
      version = []
    }
    words.push(modelWordCase(part))
  }
  if (version.length > 0) words.push(version.join("."))
  return words.length > 0 ? words.join(" ") : "Unknown"
}

function dayName(date) {
  var parsed = new Date(String(date || "") + "T00:00:00")
  if (isNaN(parsed.getTime())) return String(date || "")
  return ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"][parsed.getDay()]
}

function formatDuration(milliseconds) {
  if (!(milliseconds > 0)) return "now"
  var minutes = Math.floor(milliseconds / 60000)
  var hours = Math.floor(minutes / 60)
  var days = Math.floor(hours / 24)
  if (days > 0) return days + "d " + (hours % 24) + "h"
  if (hours > 0) return hours + "h " + (minutes % 60) + "m"
  return Math.max(1, minutes) + "m"
}

function planLabel(record) {
  var tier = String(record && record.tierLabel || "")
  return tier === "" ? "" : tier.charAt(0).toUpperCase() + tier.slice(1)
}

function needsSignIn(record) {
  var status = String(record && record.usageStatusText || "")
  return status === "Sign-in expired" || status === "Waiting for sign-in"
}

function troubleText(record) {
  if (!record || String(record.usageStatusText || "") === "") return ""
  return String(record.authHelpText || record.usageStatusText)
}

function windowIsLong(text) {
  return text.indexOf("week") >= 0 || text.indexOf("7-day") >= 0 || text.indexOf("month") >= 0
}

function windowTitle(label) {
  var text = String(label || "").toLowerCase()
  if (text.indexOf("month") >= 0) return "Monthly"
  if (windowIsLong(text)) return "Weekly"
  if (text.indexOf("session") >= 0 || text.indexOf("hour") >= 0) return "Session"
  var plain = String(label || "").replace(/\s*\(.*\)\s*/, "").trim()
  return plain === "" ? "Limit" : plain
}

function limitWindows(record) {
  var windows = []
  var limits = record && record.limits ? record.limits : []
  for (var i = 0; i < limits.length; i++) {
    var entry = limits[i] || {}
    var percent = Number(entry.percent)
    if (!(percent >= 0)) continue
    windows.push({
      title: String(entry.title || "") !== "" ? String(entry.title) : windowTitle(entry.label),
      percent: percent,
      resetAt: String(entry.resetsAt || "")
    })
  }
  return windows
}

function scopedPart(title) {
  var match = String(title || "").match(/^(.+) (Session|Weekly|Monthly)$/)
  return match ? { model: match[1], window: match[2] } : null
}

function displayWindows(record) {
  var windows = limitWindows(record)
  var shown = []
  var byTitle = {}

  for (var i = 0; i < windows.length; i++) {
    if (scopedPart(windows[i].title)) continue
    windows[i].scoped = []
    shown.push(windows[i])
    byTitle[windows[i].title] = windows[i]
  }

  for (var j = 0; j < windows.length; j++) {
    var part = scopedPart(windows[j].title)
    if (!part) continue
    var base = byTitle[part.window]
    if (base) {
      base.scoped.push({ title: part.model, percent: windows[j].percent, resetAt: windows[j].resetAt })
    } else {
      windows[j].scoped = []
      shown.push(windows[j])
    }
  }
  return shown
}

function fullestWindow(record) {
  var windows = limitWindows(record)
  var fullest = null
  for (var i = 0; i < windows.length; i++) {
    if (!fullest || windows[i].percent > fullest.percent) fullest = windows[i]
  }
  return fullest
}

function resetMillisecondsFor(window, nowMs) {
  if (!window || window.resetAt === "") return -1
  var resetMs = new Date(window.resetAt).getTime()
  return isFinite(resetMs) ? resetMs - nowMs : -1
}

function limitTooltip(window, stale, fetchedAt, nowMs) {
  if (!window) return ""
  var lines = []
  var resetMs = resetMillisecondsFor(window, nowMs)
  lines.push(window.title + ": " + Math.round(window.percent * 100) + "% used"
    + (resetMs > 0 ? " · resets in " + formatDuration(resetMs) : ""))
  if (stale) {
    lines.push(fetchedAt > 0 && nowMs - fetchedAt > 60000
      ? "As of " + formatDuration(nowMs - fetchedAt) + " ago"
      : "Last known")
  }
  var scoped = window.scoped || []
  for (var i = 0; i < scoped.length; i++) {
    lines.push(scoped[i].title + ": " + Math.round(scoped[i].percent * 100) + "% of its "
      + window.title.toLowerCase() + " allowance")
  }
  return lines.join("\n")
}

function summaryPhrases(record) {
  if (!record) return []

  var weekTokens = 0
  var tokensByDay = {}
  var recentDays = record.recentDays || []
  for (var d = 0; d < recentDays.length; d++) {
    var dayTokens = Number(recentDays[d].messageCount || 0)
    weekTokens += dayTokens
    tokensByDay[recentDays[d].date] = (tokensByDay[recentDays[d].date] || 0) + dayTokens
  }

  var tokensByModel = {}
  var modelUsage = record.modelUsage || {}
  for (var modelId in modelUsage) {
    var bucket = modelUsage[modelId] || {}
    var total = Number(bucket.inputTokens || 0) + Number(bucket.outputTokens || 0)
      + Number(bucket.cacheReadInputTokens || 0) + Number(bucket.cacheCreationInputTokens || 0)
    var name = friendlyModelName(modelId)
    tokensByModel[name] = (tokensByModel[name] || 0) + total
  }

  var todayTokens = numberValue(record.todayTotalTokens)
  var todayPrompts = numberValue(record.todayPrompts)
  var todaySessions = numberValue(record.todaySessions)

  var phrases = []
  if (weekTokens > 0) phrases.push(formatTokenCount(weekTokens) + " tokens this week")
  if (todayTokens > 0) phrases.push(formatTokenCount(todayTokens) + " tokens today")

  var topModel = ""
  for (var model in tokensByModel) if (topModel === "" || tokensByModel[model] > tokensByModel[topModel]) topModel = model
  if (topModel !== "" && tokensByModel[topModel] > 0) phrases.push("Mostly " + topModel)

  var busiestDay = ""
  for (var date in tokensByDay) if (busiestDay === "" || tokensByDay[date] > tokensByDay[busiestDay]) busiestDay = date
  if (busiestDay !== "" && tokensByDay[busiestDay] > 0) phrases.push("Busiest day: " + dayName(busiestDay))

  if (todayPrompts > 0) phrases.push(todayPrompts + " prompt" + (todayPrompts === 1 ? "" : "s") + " today")
  if (todaySessions > 0) phrases.push(todaySessions + " session" + (todaySessions === 1 ? "" : "s") + " today")
  return phrases
}

function parseAccounts(text) {
  var parsed = JSON.parse(String(text || ""))
  if (parsed && Array.isArray(parsed.accounts)) {
    return { active: String(parsed.active || ""), accounts: parsed.accounts }
  }
  if (parsed && typeof parsed === "object") {
    parsed.accountId = parsed.accountId || "default"
    parsed.accountLabel = parsed.accountLabel || "Personal"
    return { active: parsed.accountId, accounts: [parsed] }
  }
  return { active: "", accounts: [] }
}

function findAccount(accounts, accountId) {
  for (var i = 0; i < (accounts || []).length; i++)
    if (accounts[i] && accounts[i].accountId === accountId) return accounts[i]
  return accounts && accounts.length > 0 ? accounts[0] : null
}

function accountSubtitle(record) {
  if (!record) return ""
  var account = record.account || {}
  var parts = []
  if (account.email) parts.push(account.email)
  if (account.organization && account.organization.indexOf(account.email) === -1) parts.push(account.organization)
  if (parts.length === 0) parts.push(record.signedIn === false ? "Not signed in" : "Signed in")
  return parts.join(" · ")
}

function sessionPercent(record) {
  var windows = limitWindows(record)
  for (var i = 0; i < windows.length; i++)
    if (windows[i].title === "Session") return windows[i].percent
  return windows.length > 0 ? windows[0].percent : -1
}

function tokenTotals(record) {
  var totals = { input: 0, output: 0, cacheRead: 0, cacheWrite: 0, total: 0 }
  var modelUsage = record && record.modelUsage ? record.modelUsage : {}
  for (var modelId in modelUsage) {
    var bucket = modelUsage[modelId] || {}
    totals.input += numberValue(bucket.inputTokens)
    totals.output += numberValue(bucket.outputTokens)
    totals.cacheRead += numberValue(bucket.cacheReadInputTokens)
    totals.cacheWrite += numberValue(bucket.cacheCreationInputTokens)
  }
  totals.total = totals.input + totals.output + totals.cacheRead + totals.cacheWrite
  return totals
}

function weekTotals(record) {
  var days = record && record.recentDays ? record.recentDays : []
  var tokens = 0
  var prompts = 0
  for (var i = 0; i < days.length; i++) {
    tokens += numberValue(days[i].messageCount)
    prompts += numberValue(days[i].prompts)
  }
  return { tokens: tokens, prompts: prompts }
}

function statTiles(record) {
  if (!record) return []
  var week = weekTotals(record)
  var totals = tokenTotals(record)
  var cacheBase = totals.input + totals.cacheRead + totals.cacheWrite
  var cacheRate = cacheBase > 0 ? Math.round(totals.cacheRead / cacheBase * 100) + "%" : "-"
  return [
    { label: "Today", value: formatTokenCount(numberValue(record.todayTotalTokens)), unit: "tokens" },
    { label: "Prompts today", value: String(numberValue(record.todayPrompts)), unit: "" },
    { label: "Sessions today", value: String(numberValue(record.todaySessions)), unit: "" },
    { label: "This week", value: formatTokenCount(week.tokens), unit: "tokens" },
    { label: "Output", value: formatTokenCount(totals.output), unit: "tokens" },
    { label: "Cache hits", value: cacheRate, unit: "" },
    { label: "Sessions", value: String(numberValue(record.totalSessions)), unit: "all time" },
    { label: "Active days", value: String(numberValue(record.activeDays)), unit: "" }
  ]
}

function weekChart(record) {
  var days = record && record.recentDays ? record.recentDays : []
  var highest = 0
  for (var i = 0; i < days.length; i++) highest = Math.max(highest, numberValue(days[i].messageCount))
  var todayKey = new Date().toISOString().slice(0, 10)
  return days.map(function(day, index) {
    var tokens = numberValue(day.messageCount)
    return {
      label: dayName(day.date).slice(0, 3),
      tokens: tokens,
      fraction: highest > 0 ? tokens / highest : 0,
      isToday: index === days.length - 1 || day.date === todayKey
    }
  })
}

function modelBreakdown(record) {
  var byName = {}
  var modelUsage = record && record.modelUsage ? record.modelUsage : {}
  var grandTotal = 0
  for (var modelId in modelUsage) {
    var bucket = modelUsage[modelId] || {}
    var total = numberValue(bucket.inputTokens) + numberValue(bucket.outputTokens)
      + numberValue(bucket.cacheReadInputTokens) + numberValue(bucket.cacheCreationInputTokens)
    var name = friendlyModelName(modelId)
    byName[name] = (byName[name] || 0) + total
    grandTotal += total
  }
  var rows = Object.keys(byName).map(function(name) {
    return { name: name, tokens: byName[name], share: grandTotal > 0 ? byName[name] / grandTotal : 0 }
  }).filter(function(row) { return row.tokens > 0 })
  rows.sort(function(first, second) { return second.tokens - first.tokens })
  return rows.slice(0, 5)
}

if (typeof module !== "undefined") {
  module.exports = {
    numberValue: numberValue,
    clamp: clamp,
    formatTokenCount: formatTokenCount,
    friendlyModelName: friendlyModelName,
    dayName: dayName,
    formatDuration: formatDuration,
    planLabel: planLabel,
    needsSignIn: needsSignIn,
    troubleText: troubleText,
    windowTitle: windowTitle,
    limitWindows: limitWindows,
    displayWindows: displayWindows,
    fullestWindow: fullestWindow,
    resetMillisecondsFor: resetMillisecondsFor,
    limitTooltip: limitTooltip,
    summaryPhrases: summaryPhrases,
    parseAccounts: parseAccounts,
    findAccount: findAccount,
    accountSubtitle: accountSubtitle,
    sessionPercent: sessionPercent,
    tokenTotals: tokenTotals,
    weekTotals: weekTotals,
    statTiles: statTiles,
    weekChart: weekChart,
    modelBreakdown: modelBreakdown
  }
}

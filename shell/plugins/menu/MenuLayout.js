.import "MenuModel.js" as MenuModel

var RECENT_LIMIT = 5
var TOGGLE_MENU = "trigger.toggle"
var HOME_ENTRY = { id: "root", icon: "󰋜", label: "Home" }

function topLevelOf(items, id) {
  var current = MenuModel.item(items, id)
  var guard = 0
  while (current && current.parent && current.parent !== "root" && guard < 32) {
    current = MenuModel.item(items, current.parent)
    guard += 1
  }
  return current && current.parent === "root" ? current.id : "root"
}

function sidebarEntries(items, itemOrder, whenResults) {
  var entries = [HOME_ENTRY]
  for (var i = 0; i < itemOrder.length; i++) {
    var entry = MenuModel.item(items, itemOrder[i])
    if (!entry || entry.parent !== "root") continue
    if (entry.kind !== "menu" && entry.kind !== "link") continue
    if (!MenuModel.isVisible(items, itemOrder, whenResults, entry)) continue
    entries.push({ id: entry.kind === "link" ? entry.target : entry.id, icon: entry.icon, label: entry.label })
  }
  return entries
}

function homeEntries(items, itemOrder, whenResults, recentIds) {
  var picked = []
  var recentCount = 0
  for (var i = 0; i < recentIds.length && recentCount < RECENT_LIMIT; i++) {
    var recent = MenuModel.item(items, recentIds[i])
    if (!recent || recent.id === "root") continue
    if (!MenuModel.isVisible(items, itemOrder, whenResults, recent)) continue
    picked.push({ entry: recent, section: "Recent" })
    recentCount += 1
  }

  for (var j = 0; j < itemOrder.length; j++) {
    var toggle = MenuModel.item(items, itemOrder[j])
    if (!toggle || toggle.parent !== TOGGLE_MENU || !toggle.checked) continue
    if (!MenuModel.isVisible(items, itemOrder, whenResults, toggle)) continue
    picked.push({ entry: toggle, section: "Toggles" })
  }

  for (var k = 0; k < itemOrder.length; k++) {
    var rootAction = MenuModel.item(items, itemOrder[k])
    if (!rootAction || rootAction.parent !== "root" || rootAction.kind !== "action") continue
    if (!MenuModel.isVisible(items, itemOrder, whenResults, rootAction)) continue
    picked.push({ entry: rootAction, section: "divider" })
  }

  return picked
}

function rememberRecent(recentIds, id) {
  var next = [id]
  for (var i = 0; i < recentIds.length && next.length < RECENT_LIMIT * 4; i++)
    if (recentIds[i] !== id) next.push(recentIds[i])
  return next
}

function formatKeys(keys) {
  return String(keys || "").split("+").map(function(part) {
    var token = part.trim()
    return token ? token.charAt(0).toUpperCase() + token.slice(1).toLowerCase() : ""
  }).filter(function(token) { return token !== "" }).join(" ")
}

function parseBindings(text) {
  var bindings = []
  var plainBind = /o\.bind\(\s*"([^"]+)"\s*,\s*(?:"[^"]*"|nil)\s*,\s*"((?:[^"\\]|\\.)*)"/
  var toggleBind = /o\.bind_toggle\(\s*"([^"]+)"\s*,\s*(?:"[^"]*"|nil)\s*,\s*"([^"]+)"/
  var lines = String(text || "").split("\n")
  for (var i = 0; i < lines.length; i++) {
    var line = lines[i].trim()
    if (line.indexOf("--") === 0) continue
    var toggleMatch = toggleBind.exec(line)
    if (toggleMatch) {
      bindings.push({ keys: toggleMatch[1], command: "blob-toggle-" + toggleMatch[2] })
      continue
    }
    var plainMatch = plainBind.exec(line)
    if (plainMatch) bindings.push({ keys: plainMatch[1], command: plainMatch[2].replace(/\\"/g, "\"") })
  }
  return bindings
}

function shortcutIndex(items, itemOrder, bindings) {
  var idByAction = {}
  for (var i = 0; i < itemOrder.length; i++) {
    var entry = MenuModel.item(items, itemOrder[i])
    if (entry && entry.action && !idByAction[entry.action]) idByAction[entry.action] = entry.id
  }

  var index = {}
  var menuRoute = /^blob-menu\s+(?:toggle|summon)\s+(\S+)\s*$/
  for (var j = 0; j < bindings.length; j++) {
    var routeMatch = menuRoute.exec(bindings[j].command)
    var id = routeMatch ? MenuModel.resolveRoute(items, itemOrder, routeMatch[1]) : idByAction[bindings[j].command]
    if (!id || id === "root" || !MenuModel.item(items, id) || index[id]) continue
    index[id] = formatKeys(bindings[j].keys)
  }
  return index
}

function badgeFor(items, entry, activeMenu) {
  if (!entry) return ""
  if (entry.kind === "app") return activeMenu === "apps" ? "" : "App"
  if (!entry.parent || entry.parent === "root" || entry.parent === activeMenu) return ""
  var parent = MenuModel.item(items, entry.parent)
  return parent ? parent.label : ""
}

function placeholderFor(items, activeMenu) {
  if (!activeMenu || activeMenu === "root") return "Search everything…"
  return MenuModel.pathFor(items, activeMenu) + "  ·  type to search everything"
}

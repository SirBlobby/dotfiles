.pragma library

function hostPart(target) {
  var text = String(target || "")
  return text.slice(text.indexOf("@") + 1)
}

function recentRank(recent, mode, target) {
  for (var i = 0; i < recent.length; i++)
    if (recent[i].mode === mode && hostPart(recent[i].target) === hostPart(target)) return i
  return recent.length + 1
}

function netbirdTarget(user, address) {
  var name = String(user || "").trim()
  return /^[A-Za-z0-9._-]+$/.test(name) ? name + "@" + address : address
}

function sshEntries(data) {
  var recent = data.recent || []
  var entries = (data.ssh || []).map(function(host) {
    var target = host.name
    return {
      title: host.name,
      subtitle: (host.user ? host.user + "@" : "") + (host.address || host.name),
      target: target,
      online: true,
      rank: recentRank(recent, "ssh", target)
    }
  })
  var known = {}
  entries.forEach(function(entry) { known[entry.target] = true })
  recent.forEach(function(item, index) {
    if (item.mode !== "ssh" || known[item.target]) return
    known[item.target] = true
    entries.push({ title: item.target, subtitle: "Recent", target: item.target, online: true, rank: index })
  })
  entries.sort(function(first, second) { return first.rank - second.rank || first.title.localeCompare(second.title) })
  return entries
}

function netbirdEntries(data) {
  var recent = data.recent || []
  var entries = (data.netbird || []).map(function(peer) {
    return {
      title: peer.name,
      subtitle: peer.online ? peer.address : peer.address + "  ·  offline",
      target: peer.address,
      online: peer.online,
      rank: recentRank(recent, "netbird", peer.address)
    }
  })
  entries.sort(function(first, second) {
    return (second.online - first.online) || first.rank - second.rank || first.title.localeCompare(second.title)
  })
  return entries
}

function isValidTarget(text) {
  return /^([A-Za-z0-9._-]+@)?[A-Za-z0-9.:_%-]+$/.test(String(text || ""))
}

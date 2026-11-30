local paths = require("default.hypr.paths")

local file = io.open(paths.home .. "/.local/state/blob/tablet.conf", "r")
if not file then
  return
end

local settings = {}
for line in file:lines() do
  local key, value = line:match("^(%w+)=(.*)$")
  if key then
    settings[key] = value
  end
end
file:close()

local name = settings.name or ""
if not name:match("^[a-z0-9:._-]+$") then
  return
end

local function number(text, fallback)
  local value = tonumber(text)
  if value == nil then
    return fallback
  end
  return value
end

local transform = math.floor(number(settings.transform, 0))
if transform < 0 or transform > 3 then
  transform = 0
end

hl.device({
  name = name,
  active_area_position = { number(settings.x, 0), number(settings.y, 0) },
  active_area_size = { number(settings.width, 152.4), number(settings.height, 101.6) },
  transform = transform,
  relative_input = settings.relative == "true",
})

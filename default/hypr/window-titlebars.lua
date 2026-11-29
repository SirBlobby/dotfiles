local HYPRBARS = "/usr/lib/libhyprbars.so"
local THEME_COLORS = os.getenv("HOME") .. "/.local/state/blob/current/theme/colors.toml"

local function file_exists(path)
  local file = io.open(path, "r")
  if not file then
    return false
  end
  file:close()
  return true
end

local function to_rgb(hex)
  local digits = hex and hex:match("^#?(%x%x%x%x%x%x)$")
  return digits and ("rgb(" .. digits .. ")") or nil
end

local function theme_colors()
  local palette = {}
  local file = io.open(THEME_COLORS, "r")
  if file then
    for line in file:lines() do
      local key, value = line:match('^%s*([%w_]+)%s*=%s*"([^"]+)"')
      if key then
        palette[key] = value
      end
    end
    file:close()
  end

  local background = to_rgb(palette.background) or "rgb(101315)"

  return {
    titlebar = to_rgb(palette.dark_background) or background,
    foreground = to_rgb(palette.foreground) or "rgb(cacccc)",
    muted = to_rgb(palette.muted) or "rgb(707880)",
    close = to_rgb(palette.red) or "rgb(a55555)",
  }
end

if not file_exists(HYPRBARS) then
  return
end

hl.plugin.load(HYPRBARS)

if not hl.plugin.hyprbars then
  return
end

local colors = theme_colors()

hl.config({
  plugin = {
    hyprbars = {
      enabled = true,
      bar_height = 28,
      bar_color = colors.titlebar,
      col = { text = colors.foreground },
      bar_text_font = "monospace",
      bar_text_size = 11,
      bar_text_weight = "bold",
      bar_text_align = "left",
      bar_buttons_alignment = "right",
      bar_part_of_window = true,
      bar_precedence_over_border = true,
      bar_padding = 10,
      bar_button_padding = 8,
      inactive_button_color = colors.titlebar,
      on_double_click = [[hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" })']],
    },
  },
})

o.window({ float = false }, { ["hyprbars:no_bar"] = true })
o.window({ pin = false }, { ["hyprbars:no_bar"] = true })
o.window({ tag = "pip" }, { ["hyprbars:no_bar"] = true })
o.window({ class = "^WebcamOverlay-(small|medium|large)$" }, { ["hyprbars:no_bar"] = true })
o.window({ tag = "chromium-based-browser", title = "^Meet - .+" }, { ["hyprbars:no_bar"] = true })

for _, button in ipairs({
  { icon = "\u{f00d}", color = colors.close, action = [[hyprctl dispatch 'hl.dsp.window.close()']] },
  { icon = "\u{f2d0}", color = colors.muted, action = [[hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" })']] },
  { icon = "\u{f009}", color = colors.muted, action = "blob-hypr-window-pop" },
}) do
  hl.plugin.hyprbars.add_button({
    bg_color = colors.titlebar,
    fg_color = button.color,
    size = 16,
    icon = button.icon,
    action = button.action,
  })
end

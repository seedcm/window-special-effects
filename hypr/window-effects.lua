-- window-special-effects · Hyprland Lua bridge (Omarchy / Hyprland 0.57+)
-- Writes the focused window's geometry to $XDG_RUNTIME_DIR for the Quickshell
-- overlay, and a tiny counter that lets the overlay pulse on key presses.
-- Loaded by ~/.config/hypr/hyprland.lua via require("hypr.window-effects").

local runtime = os.getenv("XDG_RUNTIME_DIR") or "/tmp"
local state_path = runtime .. "/window-effects-state.json"
local key_path = runtime .. "/window-effects-key.tick"

local function esc(value)
  local s = tostring(value or "")
  s = s:gsub("\\", "\\\\")
  s = s:gsub('"', '\\"')
  s = s:gsub("\n", "\\n")
  s = s:gsub("\r", "\\r")
  s = s:gsub("\t", "\\t")
  return s
end

local function num(value, fallback)
  local n = tonumber(value)
  if n == nil then return fallback end
  return n
end

local function write_state(w)
  local f = io.open(state_path, "w")
  if not f then return end

  if not w then
    f:write('{"active":false}')
    f:close()
    return
  end

  local at = w.at or {}
  local size = w.size or {}
  local mon = w.monitor
  local mon_name = mon and mon.name or ""
  local mon_scale = mon and mon.scale or 1.0
  local mon_x = mon and mon.x or 0
  local mon_y = mon and mon.y or 0
  local reserved = mon and mon.reserved or {}
  local res_left = reserved.left or 0
  local res_top = reserved.top or 0
  local res_right = reserved.right or 0
  local res_bottom = reserved.bottom or 0
  local border = hl.get_config("general.border_size") or 2
  local rounding = hl.get_config("decoration.rounding") or 8
  local workspace = w.workspace and w.workspace.id or 0

  f:write(string.format(
    '{"active":true,"address":"%s","x":%d,"y":%d,"w":%d,"h":%d,' ..
    '"monitor":"%s","monitorX":%d,"monitorY":%d,"scale":%.4f,' ..
    '"reserved":[%d,%d,%d,%d],' ..
    '"fullscreen":%d,"floating":%s,"border":%d,"rounding":%d,' ..
    '"workspace":%d,"class":"%s","title":"%s"}',
    esc(w.address), math.floor(num(at.x, 0)), math.floor(num(at.y, 0)),
    math.floor(num(size.x, 0)), math.floor(num(size.y, 0)),
    esc(mon_name), math.floor(num(mon_x, 0)), math.floor(num(mon_y, 0)), num(mon_scale, 1.0),
    math.floor(num(res_left, 0)), math.floor(num(res_top, 0)),
    math.floor(num(res_right, 0)), math.floor(num(res_bottom, 0)),
    math.floor(num(w.fullscreen, 0)),
    (w.floating == true) and "true" or "false",
    math.floor(num(border, 2)), math.floor(num(rounding, 8)),
    math.floor(num(workspace, 0)), esc(w.class), esc(w.title)))
  f:close()
end

-- Key pulse: one fixed-width counter in tmpfs.  The app watches the file with
-- inotify; no IPC connection or per-key process is needed.
local key_file = nil
local key_counter = 0
local function key_tick()
  if not key_file then key_file = io.open(key_path, "w") end
  if key_file then
    key_counter = key_counter + 1
    key_file:seek("set", 0)
    key_file:write(string.format("%012d", key_counter))
    key_file:flush()
  end
end

local function refresh_active()
  local w = hl.get_active_window()
  if w and w.at and w.size then write_state(w) end
end

hl.on("window.active", function(w)
  write_state(w)
  -- A freshly mapped window can arrive before its geometry exists.
  hl.timer(refresh_active, { timeout = 100, type = "oneshot" })
  hl.timer(refresh_active, { timeout = 350, type = "oneshot" })
end)
hl.on("window.update_state", function(w)
  if w and w.active then write_state(w) end
  hl.timer(refresh_active, { timeout = 80, type = "oneshot" })
end)
local function refresh()
  write_state(hl.get_active_window())
end
local function active_or_refresh(w)
  if w and w.active then write_state(w) else refresh() end
end
hl.on("window.fullscreen", active_or_refresh)
hl.on("window.move_to_workspace", active_or_refresh)
hl.on("window.pin", active_or_refresh)
hl.on("window.title", active_or_refresh)
hl.on("window.class", active_or_refresh)
hl.on("workspace.active", refresh)
hl.on("monitor.focused", refresh)
hl.on("monitor.layout_changed", refresh)
hl.on("input.keyboard.key", key_tick)

write_state(hl.get_active_window())
hl.timer(refresh, { timeout = 400, type = "oneshot" })

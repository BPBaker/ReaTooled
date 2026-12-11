-- @description Zoom Horizontally by Mousewheel (ReaTooled-Compatible)
-- @version 1.3
-- @author Brendan
-- @link https://brendanpatrickbaker.com/reatooled/
-- @changelog
--   + v1.3 Automatic direction (follows macOS natural scrolling as it changes: wheel up always zooms
--     in, as Pro Tools); one gesture, one action (see the wheel direction block)
--   + v1.2 Switched to Command ID 1012/1011 for proper zoom control
--   + Fully working with ReaTooled inversion toggle
-- @about
--   Zooms horizontally using the mousewheel.
--   Honors ReaTooled scroll inversion setting via ExtState.

-- ========== CONFIG ==========
local speed = 1 -- number of zoom steps per scroll

-- >>> ReaTooled wheel direction (the same block in each ReaTooled wheel script)
-- The wheel value as "up = more", or nil to do nothing. Automatic (the default): follows macOS
-- natural scrolling (read as it changes) and REAPER's "Reverse vertical scroll", so zooming,
-- gain and pitch always go up with wheel up or two fingers up, as in Pro Tools. "Standard" or
-- "Reversed" chosen in Scrolling and zooming (WheelMode "manual"): that choice instead.
-- One gesture, one action, where the two directions of a swipe do unrelated things (zoom up and
-- down, peaks gain sideways, with Option): the first of those scripts a gesture reaches keeps it,
-- and the other's events are ignored until a quarter second passes without them (a trackpad
-- swipe also sends a little movement the other way). Pass locked = true for those scripts only;
-- the others (Cmd: track height up and down, zoom sideways) can be used both ways at once
local function wheel_value(owner, locked)
  local _, _, _, _, _, _, val = reaper.get_action_context()
  if not val or val == 0 then return nil end
  local now = reaper.time_precise()
  if locked then
    local lo, lt = reaper.GetExtState("ReaTooled", "WheelLock"):match("^(.-)|([%d%.]+)$")
    if lo and lo ~= owner and now - (tonumber(lt) or 0) < 0.25 then return nil end
    reaper.SetExtState("ReaTooled", "WheelLock", owner .. "|" .. now, false)
  end
  local inv
  if reaper.GetExtState("ReaTooled", "WheelMode") == "manual" then
    inv = reaper.GetExtState("ReaTooled", "WheelInvert") == "1"
  else
    local natural = false
    local os_name = reaper.GetOS()
    if os_name:match("OSX") or os_name:match("mac") then
      local v, t = reaper.GetExtState("ReaTooled", "WheelNatural"):match("^(%d)|([%d%.]+)$")
      if v and now - (tonumber(t) or 0) < 2 then
        natural = (v == "1")
      else
        -- (com.apple.swipescrolldirection; missing = macOS default, on)
        local out = reaper.ExecProcess('/usr/bin/defaults read -g com.apple.swipescrolldirection', 3000) or ""
        local code, value = out:match("^(%-?%d+)\n(.*)$")
        natural = not (code == "0" and (value or ""):match("%d") == "0")
        reaper.SetExtState("ReaTooled", "WheelNatural", (natural and "1" or "0") .. "|" .. now, false)
      end
    end
    local ok, s = reaper.get_config_var_string("multitouch")
    local vrev = (math.floor(tonumber(ok and s or "") or 0) & 512) ~= 0
    inv = (natural ~= vrev)
  end
  if inv then val = -val end
  return val
end
-- <<< ReaTooled wheel direction

local val = wheel_value("zoom", true)
if not val then return end

-- ========== EXECUTE ZOOM ==========
local cmd = (val > 0) and 1012 or 1011 -- 1012 = Zoom in, 1011 = Zoom out

for i = 1, speed do
  reaper.Main_OnCommand(cmd, 0)
end

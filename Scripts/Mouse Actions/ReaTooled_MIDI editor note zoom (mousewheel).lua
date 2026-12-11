-- @description ReaTooled - MIDI editor: zoom notes (vertically) by mousewheel
-- @version 1.2
-- @date 2026.12.10
-- @author Brendan Baker
-- @link https://brendanpatrickbaker.com/reatooled/
-- @about
--   # Zoom the MIDI editor's notes with the mousewheel, as Pro Tools does
--   For a MIDI editor mousewheel shortcut (ReaTooled: Cmd+Option+Shift+wheel, Windows:
--   Ctrl+Alt+Shift+wheel). Wheel up zooms the notes out, down zooms them in, as in Pro Tools.
--   Its direction doesn't flip with natural scrolling (automatic, as ReaTooled's other wheel scripts).
-- @changelog
--   v1.2 Smoother: at most one zoom step every 60 ms (a trackpad sends many small wheel events,
--        each of which was a whole step)
--   v1.1 Automatic direction, as the other wheel scripts
--   v1.0 First version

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

local val = wheel_value("midi_note_zoom")
if not val then return end

-- (at most one step every 60 ms: a trackpad sends many small events)
local now = reaper.time_precise()
local last = tonumber(reaper.GetExtState("ReaTooled", "MidiNoteZoomLast")) or 0
if now - last < 0.06 then return end
reaper.SetExtState("ReaTooled", "MidiNoteZoomLast", tostring(now), false)

local editor = reaper.MIDIEditor_GetActive()
if not editor then return end

-- (up zooms out, down zooms in)
local cmd = (val > 0) and 40112 or 40111   -- View: Zoom out vertically / Zoom in vertically
reaper.MIDIEditor_OnCommand(editor, cmd)

reaper.defer(function() end)   -- (no undo point)

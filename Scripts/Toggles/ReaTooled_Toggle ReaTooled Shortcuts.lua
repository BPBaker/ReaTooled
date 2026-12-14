--[[
-- @description ReaTooled - Toggle ReaTooled Shortcuts
-- @version 1.6
-- @date 2026.12.14
-- @author Brendan Baker
-- @link http://brendanpatrickbaker.com/reatooled/
-- @about
    Toggles between the ReaTooled Keymap (alt 16) and Main Keymap.
    Off: the Main keymap and your own mouse modifiers (as they were before ReaTooled
    was set up, then as you left them the last time shortcuts were off), with no tool
    chosen. On: ReaTooled's keys and mouse modifiers exactly as they were when
    shortcuts went off, with the same tool. Changes made in one never reach the other.
    MIDI editor shortcuts and mouse modifiers stay ReaTooled's either way.
    Cmd+click or Option+click (Ctrl/Alt+click on Windows) the toolbar button for the
    option to switch only the shortcuts, and keep ReaTooled's mouse modifiers.
-- @changelog
    v1.6   Goes by REAPER's own key map state (the ReaTooled override actually active or not),
           not this button's: "on" never switches the override off, whatever REAPER restored or
           however often it runs. Recall Button States asks for "on" (ExtState ShortcutsRecall),
           which never turns them off. On a click the button and the tool buttons change at once
           and the switch follows right after (it took a moment on Windows): the keys first, then
           the mouse modifiers and tool; a second quick click is ignored
    v1.2.1 The note shown the first time shortcuts go off says they switch in REAPER's main
           window, and that the MIDI editor keeps ReaTooled's keys either way
    v1.2 Cmd/Option+click on the button: "Switch mouse modifiers too" (on by default).
         The first time shortcuts go off, a short note says what changed.
    v1.1 Mouse modifiers switch with the shortcuts (two setups side by side)
--]]

local NS = "ReaTooled"
local SWITCH_KEY = "ShortcutsSwitchMouse"    -- "0": only the shortcuts switch (kept)
local NOTICE_KEY = "ShortcutsOffNoticeShown" -- the note has been shown (kept)

local _, _, section, cmd_id = reaper.get_action_context()
local toggleState = reaper.GetToggleCommandStateEx(0, cmd_id)

-- REAPER's own state: is the ReaTooled key map override active? (24818 switches it; if REAPER
-- doesn't report a state for it, this button's state is used, as before 1.3)
local OVERRIDE_ON, OVERRIDE_CLEAR = 24818, 24800
local function override_state() return reaper.GetToggleCommandStateEx(0, OVERRIDE_ON) end
local function is_on()
  local s = override_state()
  if s == -1 then return toggleState == 1 end
  return s == 1
end
-- Asked by Recall Button States: on, never off
local recall = reaper.GetExtState(NS, "ShortcutsRecall") == "1"
if recall then reaper.DeleteExtState(NS, "ShortcutsRecall", false) end

local function tools_lib()
  local path = reaper.GetResourcePath():gsub("\\", "/") .. "/Scripts/ReaTooled/Tools/ReaTooled_Tools lib.lua"
  if not reaper.file_exists(path) then return nil end
  local ok, t = pcall(dofile, path)
  if ok and type(t) == "table" and t.mouse_setup_on then return t end
end

local tools = tools_lib()
local function switch_mouse() return reaper.GetExtState(NS, SWITCH_KEY) ~= "0" end

-- Cmd/Option+click on the button: the option, not a toggle
if not recall and tools and tools.options_click and tools.options_click() then
  local label = (switch_mouse() and "!" or "") ..
    "Switch mouse modifiers too (your own while shortcuts are off)"
  local title = "ReaTooled Shortcuts options"
  local x, y = reaper.GetMousePosition()
  gfx.init(title, 0, 0, 0, x, y)
  if reaper.JS_Window_Find and reaper.JS_Window_SetOpacity then
    local w = reaper.JS_Window_Find(title, true)
    if w then reaper.JS_Window_SetOpacity(w, "ALPHA", 0) end
  end
  gfx.x, gfx.y = gfx.mouse_x, gfx.mouse_y
  local choice = gfx.showmenu(label)
  gfx.quit()
  if choice == 1 then
    local on = not switch_mouse()
    reaper.SetExtState(NS, SWITCH_KEY, on and "1" or "0", true)
    if toggleState ~= 1 then   -- (shortcuts off now: the mouse follows the new choice)
      if on then tools.mouse_setup_off() else tools.mouse_setup_on() end
    end
  end
  reaper.defer(function() end)
  return
end

-- What this click asks for
local turn_on = recall or not is_on()

-- The switch, in two steps: the keys first (quick), then the mouse modifiers and tool (slow on
-- Windows, where REAPER writes reaper-mouse.ini for every modifier), so the keys answer at once
local function set_button(state)
  reaper.SetToggleCommandState(section, cmd_id, state)
  reaper.RefreshToolbar2(section, cmd_id)
end

local function switch_keys()
  if turn_on then
    reaper.SetExtState(NS, "ReaTooledKeymapOn", tonumber(1), true)
    if override_state() ~= 1 then reaper.Main_OnCommand(OVERRIDE_ON, 0) end  -- (only if not active yet)
  else
    reaper.Main_OnCommand(OVERRIDE_CLEAR, 0)  -- Clear Keymap Override
    reaper.SetExtState(NS, "ReaTooledKeymapOn", tonumber(0), true)
  end
  -- The button shows what REAPER ended up with (the switch may not have gone through)
  local s = override_state()
  set_button(s == -1 and (turn_on and 1 or 0) or s)
end

local function switch_mouse_setup()
  if turn_on then
    if tools then tools.mouse_setup_on() end   -- (nothing to do when already on, e.g. at startup)
  else
    local mouse = tools and switch_mouse() and tools.mouse_setup_off()
    if reaper.GetExtState(NS, NOTICE_KEY) ~= "1" then
      reaper.SetExtState(NS, NOTICE_KEY, "1", true)
      reaper.ShowMessageBox("ReaTooled Shortcuts are off: in REAPER's main window, your own keyboard shortcuts" ..
        (mouse and " and your own mouse modifiers (as you had them before ReaTooled), with no tool chosen." or ".") ..
        "\n\nThe MIDI editor keeps ReaTooled's keys either way." ..
        "\n\nTurn them back on and ReaTooled is exactly as you left it" ..
        (mouse and ", with the same tool." or ".") ..
        "\n\nTo choose whether the mouse modifiers switch too, Cmd+click or Option+click the button" ..
        " (Ctrl+click or Alt+click on Windows).\n\n(This note is shown once.)", "ReaTooled", 0)
    end
  end
  -- The tool buttons show the tool actually active (lit at the click for the one coming back)
  if not recall and tools and tools.light and switch_mouse() then
    tools.light(reaper.GetExtState(NS, "CurrentTool"))
  end
end

-- Whatever is still to do (both steps at startup; on the way out if a second click ends this run)
local stage = 0
local function finish()
  if stage < 1 then stage = 1; switch_keys() end
  if stage < 2 then stage = 2; switch_mouse_setup() end
end

if recall then
  -- At startup: switch right away (Recall Button States reopens the Actions list next,
  -- and it must find the ReaTooled key map already on)
  finish()
  reaper.defer(function() end) --this prevents undo
  return
end

-- A click: light the button first so it answers at once, then switch the keys on the next cycle
-- and the mouse modifiers on the one after.
-- A second click meanwhile ends this run (it doesn't start another), and the switch still
-- happens on the way out, so the button and REAPER never disagree.
set_button(turn_on and 1 or 0)
-- The tool buttons answer at once too: the tool that comes back, or none (the switch sets
-- them again when it's done)
if tools and tools.light and tools.mouse_setup_is_off and switch_mouse() then
  if turn_on and tools.mouse_setup_is_off() then
    tools.light(reaper.GetExtState(NS, "MouseSetupOnTool"))
  elseif not turn_on and not tools.mouse_setup_is_off() then
    tools.light("")
  end
end
if reaper.set_action_options then reaper.set_action_options(1) end
reaper.atexit(finish)
reaper.defer(function()
  if stage < 1 then stage = 1; switch_keys() end
  reaper.defer(finish)   -- (the mouse a moment later, once the keys are in)
end)

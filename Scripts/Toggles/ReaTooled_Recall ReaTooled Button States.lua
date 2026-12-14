--[[
-- @description ReaTooled - Recall ReaTooled Button States
-- @version 1.13
-- @date 2026.12.13
-- @author Brendan Baker
-- @link http://brendanpatrickbaker.com/reatooled/
-- @about
    # Recalls various ReaTooled Button States
-- CHANGELOG
-- v1.13 ReaTooled Shortcuts: asks the toggle for "on" (it checks REAPER's own key map state, so
--      it can't switch them off). Tab to Transient and Hover Edit Mode: started only if their
--      button isn't on already (a second recall can't switch them off)
-- v1.12 If the Actions list was open when REAPER started, it's closed and opened again once
--      ReaTooled Shortcuts are back on, so it shows "Main (ReaTooled)" instead of "Main"
-- v1.11 ReaTooled Shortcuts: turned on only if they aren't on already. (If the recall ran twice
--      at startup, e.g. also from an SWS startup action, the second run turned them off again)
-- v1.10 Layered Editing: REAPER keeps the option itself ("Trim content behind media items when
--      editing"), so the recall no longer changes it; it only starts the button's sync. (It
--      used to toggle the option when a check of its own disagreed, so after a restart the
--      button could take two clicks to match)
-- v1.9 Recalls "Ripple edit when editing media item left edges" (starts it if it was on)
-- v1.8 Recalls the pre-roll toggle (its marker) when REAPER's pre-roll is on, and puts back
--      drags the Shuffle move script left switched off over a razor area
-- v1.7 Recalls the Separation mode button
-- v1.6 Recalls Shuffle mode (if REAPER still has per-track ripple)
-- v1.5 Recalls the "Toggle swap left and right drag" button
-- v1.4 Scripts are found by file path instead of hard-coded command IDs, so
--      renames show up here as readable lines. Corrected section comments
--      (no behavior changes).
-- v1.3 Updated layered edit for more robust recall and removed Ripple All Marker button (now native preference)
-- v1.2 updated to new script IDS
-- v1.1 Add "Link Loop Point and Razor Areas," delete "PlayCursorLinkState"
--]]

------------------------------------------------------------
-- Find a ReaTooled script's command ID from its path
-- (relative to Scripts/ReaTooled/). Returns 0 if the file is missing.
------------------------------------------------------------
local BASE = reaper.GetResourcePath():gsub("\\", "/") .. "/Scripts/ReaTooled/"

local function cmd(rel_path)
  local path = BASE .. rel_path
  if not reaper.file_exists(path) then return 0 end
  return reaper.AddRemoveReaScript(true, 0, path, true) or 0
end

local function run(id)
  if id ~= 0 then reaper.Main_OnCommand(id, 0) end
end

local function set_button(id, on)
  if id ~= 0 then
    reaper.SetToggleCommandState(0, id, on and 1 or 0)
    reaper.RefreshToolbar2(0, id)
  end
end

------------------------------------------------------------
-- Scripts this recall depends on
------------------------------------------------------------
local TAB_TO_TRANSIENT     = cmd("Toggles/ReaTooled_Toggle Tab to Transient.lua")
local LINK_PLAY_EDIT_BTN   = cmd("Toggles/ReaTooled_Toggle Link Play Cursor to Edit Cursor.lua")
local LINK_PLAY_EDIT_BG    = cmd("Startup/ReaTooled_Enable Link Edit Cursor and Play Cursor.lua")
local LINK_TRACK_ITEM_BTN  = cmd("Toggles/ReaTooled_Toggle Link Track and Item and Razor Selection.lua")
local LINK_TRACK_ITEM_BG   = cmd("Toggles/ReaTooled_Link Track and Item and Razor Selection.lua")
local EDIT_FOLLOWS_PLAY    = cmd("Toggles/ReaTooled_Toggle Edit Cursor follows Playback on Stop.lua")
local HOVER_MODE           = cmd("Toggles/ReaTooled_Hover Edit Mode.lua")
local REATOOLED_SHORTCUTS  = cmd("Toggles/ReaTooled_Toggle ReaTooled Shortcuts.lua")
local LAYERED_EDITING      = cmd("Toggles/ReaTooled_Toggle Layered Editing.lua")
local SLIP_INDICATOR       = cmd("Toggles/ReaTooled - Ripple Off (Slip).lua")
local DRAG_SWAP            = cmd("Tools/ReaTooled_Toggle swap left and right drag.lua")
local SHUFFLE_MODE         = cmd("Tools/ReaTooled_Toggle Shuffle mode.lua")
local SEPARATION_MODE      = cmd("Tools/ReaTooled_Toggle Separation mode.lua")
local PREROLL_TOGGLE       = cmd("Toggles/ReaTooled_Toggle pre-roll (playback and recording).lua")
local RIPPLE_LEFT_EDGES    = cmd("Toggles/ReaTooled_Toggle Ripple edit when editing media item left edges.lua")


-- TAB TO TRANSIENT
if tonumber(reaper.GetExtState("ReaTooled", "TabToTransientState")) == 1
   and reaper.GetToggleCommandStateEx(0, TAB_TO_TRANSIENT) ~= 1 then
  run(TAB_TO_TRANSIENT)
end

-- LINK PLAY CURSOR TO EDIT CURSOR
-- (The ExtState key is still called "LinkLoopRazor" for historical reasons;
--  the toggle script reads and writes that key, so don't rename it here alone.)
if reaper.GetExtState("ReaTooled", "LinkLoopRazor") == "1" then
  -- Only visually turn ON the toggle button
  set_button(LINK_PLAY_EDIT_BTN, true)
  -- Then also silently start the background script, without flipping ExtState
  run(LINK_PLAY_EDIT_BG)
else
  -- Only visually turn OFF the toggle button
  set_button(LINK_PLAY_EDIT_BTN, false)
  -- No need to kill background script if extstate is off
end

-- LINK TRACK AND ITEM AND RAZOR SELECTION
if tonumber(reaper.GetExtState("ReaTooled", "LinkTrackItemState")) == 1 then
  reaper.SetExtState("ReaTooled", "LinkTrackItemState", "1", true)
  set_button(LINK_TRACK_ITEM_BTN, true)   -- toolbar button on
  run(LINK_TRACK_ITEM_BG)                 -- start the background script
end

-- EDIT CURSOR FOLLOWS PLAYBACK ON STOP (ensure desired state)
do
  local want_on = (tonumber(reaper.GetExtState("ReaTooled", "EditFollowsPlaybackState")) == 1)
  if EDIT_FOLLOWS_PLAY ~= 0 then
    local is_on = (reaper.GetToggleCommandStateEx(0, EDIT_FOLLOWS_PLAY) == 1)
    if is_on ~= want_on then
      run(EDIT_FOLLOWS_PLAY)  -- flip once to reach desired state
    end
    set_button(EDIT_FOLLOWS_PLAY, want_on)
  end
end

-- HOVER MODE
-- (its toggle, only if its button isn't on already: a second run would switch it off)
if tonumber(reaper.GetExtState("ReaTooled", "HoverModeState")) == 1
   and reaper.GetToggleCommandStateEx(0, HOVER_MODE) ~= 1 then
  run(HOVER_MODE)
end

-- REATOOLED SHORTCUTS (keymap on/off)
-- (asks the toggle for "on": it checks REAPER's own key map state, so it never switches them off)
if tonumber(reaper.GetExtState("ReaTooled", "ReaTooledKeymapOn")) == 1 and REATOOLED_SHORTCUTS ~= 0 then
  reaper.SetExtState("ReaTooled", "ShortcutsRecall", "1", false)
  run(REATOOLED_SHORTCUTS)
  -- The Actions list, if REAPER opened it at startup, opened before the shortcuts were back on, so
  -- it shows "Main". Opened again now, it shows "Main (ReaTooled)".
  local SHOW_ACTIONS = 40605   -- Show action list
  if reaper.GetToggleCommandState(SHOW_ACTIONS) == 1 then
    run(SHOW_ACTIONS)                                   -- close
    reaper.defer(function() run(SHOW_ACTIONS) end)      -- and open again
  end
end

-- LAYERED EDITING: REAPER saves the option itself (41117, "Trim content behind media items
-- when editing"; layered = off). Only the button's sync is started, the option is left alone.
if LAYERED_EDITING ~= 0 then
  reaper.SetExtState("ReaTooled", "LayeredEditingSyncOnly", "1", false)
  run(LAYERED_EDITING)
end

-- SWAP LEFT AND RIGHT DRAG (button only: the mouse settings are kept by REAPER)
set_button(DRAG_SWAP, reaper.GetExtState("ReaTooled", "DragSwap") == "1")

-- SEPARATION MODE (button only: REAPER keeps the razor area drag setting itself)
set_button(SEPARATION_MODE, reaper.GetExtState("ReaTooled", "SeparationMode") == "1")

-- PRE-ROLL (recalled without toggling: its marker comes back if REAPER's pre-roll is on)
if reaper.GetToggleCommandState(41818) == 1 or reaper.GetToggleCommandState(41819) == 1 then
  reaper.SetExtState("ReaTooled", "PrerollRecall", "1", false)
  run(PREROLL_TOGGLE)
else
  set_button(PREROLL_TOGGLE, false)
end

-- SHUFFLE MOVE: drags left switched off over a razor area (if it didn't stop cleanly)
do
  local ok, tools = pcall(dofile, BASE .. "Tools/ReaTooled_Tools lib.lua")
  if ok and type(tools) == "table" and tools.repair_hover then tools.repair_hover() end
end

-- RIPPLE EDIT WHEN EDITING MEDIA ITEM LEFT EDGES (background toggle: started if it was on)
if reaper.GetExtState("ReaTooled", "RippleLeftEdges") == "1" then
  run(RIPPLE_LEFT_EDGES)
else
  set_button(RIPPLE_LEFT_EDGES, false)
end

-- SLIP INDICATOR (Ripple Off)
run(SLIP_INDICATOR)

-- SHUFFLE MODE (recalled without toggling; stays off unless per-track ripple is on)
if reaper.GetExtState("ReaTooled", "ShuffleMode") == "1" then
  reaper.SetExtState("ReaTooled", "ShuffleRecall", "1", false)
  run(SHUFFLE_MODE)
else
  set_button(SHUFFLE_MODE, false)
end

-- === Force ripple option states on startup ===
local function ensure(command, want_on)
  local is_on = (reaper.GetToggleCommandStateEx(0, command) == 1)
  if is_on ~= want_on then reaper.Main_OnCommand(command, 0) end
end

reaper.defer(function()
  ensure(43475, true)   -- Ripple edit when editing media item edges
  ensure(43467, true)   -- Ripple per-track affects each track lane separately
end)

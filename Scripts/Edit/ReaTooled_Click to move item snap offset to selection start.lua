-- @description ReaTooled - Click to move item snap offset to selection start
-- @version 1.1
-- @author Brendan Baker
-- @link https://brendanpatrickbaker.com/reatooled/
-- @about
--   Like Pro Tools' Control-Shift-click (Windows: Start-Shift-click), Pro Tools' sync point with the Grabber. For a mouse modifier (Preferences >
--   Mouse modifiers > Media item > left click): its snap offset lands on the selection start.
--   The selection is the time selection (or the loop points: SELECTION below), as it was when
--   you clicked; none: the edit cursor. Selected
--   items go together, grouped items go along, locked items stay. See "Click to move item lib".
-- @changelog
--   v1.1 Uses the time selection by default; SELECTION = "loop" uses the loop points
--   v1.0 Initial version

-- Which selection to use: "time" (the time selection) or "loop" (the loop points)
local SELECTION = "time"

local dir = (select(2, reaper.get_action_context()) or ""):match("^(.*[/\\])") or ""
local ok, run = pcall(dofile, dir .. "ReaTooled_Click to move item lib.lua")
if not ok or type(run) ~= "function" then
  reaper.ShowMessageBox("ReaTooled_Click to move item lib.lua is missing from:\n" .. dir ..
    "\n\nInstall it again with ReaPack.", "ReaTooled", 0)
  return
end
run({ edge = "snap", copy = false, label = "Move item snap offset to selection start", selection = SELECTION })

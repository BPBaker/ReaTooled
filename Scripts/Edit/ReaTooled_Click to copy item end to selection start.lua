-- @description ReaTooled - Click to copy item end to selection start
-- @version 1.2
-- @author Brendan Baker
-- @link https://brendanpatrickbaker.com/reatooled/
-- @about
--   Like Pro Tools' Command-Control-Option-click (Windows: Control-Start-Alt-click) with the Grabber. For a mouse modifier (Preferences >
--   Mouse modifiers > Media item > left click): a copy's right edge (end) lands on the selection start (Pro Tools, as tested;
--   END_TO below: the selection end instead); the original stays.
--   The selection is the time selection (or the loop points: SELECTION below), as it was when
--   you clicked; none: the edit cursor. Selected
--   items go together, grouped items go along, locked items stay. See "Click to move item lib".
-- @changelog
--   v1.2 The item's end goes to the selection START, as Pro Tools does (END_TO = "end": the selection end)
--   v1.1 Uses the time selection by default; SELECTION = "loop" uses the loop points
--   v1.0 Initial version

-- Which selection to use: "time" (the time selection) or "loop" (the loop points)
local SELECTION = "time"
-- Where the item's end goes: "start" (the selection start, as Pro Tools does) or "end" (the selection end)
local END_TO = "start"

local dir = (select(2, reaper.get_action_context()) or ""):match("^(.*[/\\])") or ""
local ok, run = pcall(dofile, dir .. "ReaTooled_Click to move item lib.lua")
if not ok or type(run) ~= "function" then
  reaper.ShowMessageBox("ReaTooled_Click to move item lib.lua is missing from:\n" .. dir ..
    "\n\nInstall it again with ReaPack.", "ReaTooled", 0)
  return
end
run({ edge = "end", copy = true, label = "Copy item end to selection start", selection = SELECTION, end_to = END_TO })

-- @description ReaTooled - Play from the edit selection start
-- @version 1.0
-- @date 2026.12.12
-- @author Brendan Baker
-- @link https://brendanpatrickbaker.com/reatooled/
-- @about
--   Like Pro Tools' Keyboard Focus 7 key: Play from the edit selection start, then stop. How much plays is REAPER's pre-roll
--   length (1 bar if it isn't set). The edit selection is a razor area, else (with the Link toggle on)
--   the time selection, else the edit cursor. See "Play around edit selection lib".
-- @changelog
--   v1.0 Initial version

local dir = (select(2, reaper.get_action_context()) or ""):match("^(.*[/\\])") or ""
local ok, run = pcall(dofile, dir .. "ReaTooled_Play around edit selection lib.lua")
if not ok or type(run) ~= "function" then
  reaper.ShowMessageBox("ReaTooled_Play around edit selection lib.lua is missing from:\n" .. dir ..
    "\n\nInstall it again with ReaPack.", "ReaTooled", 0)
  return
end
run({ at = "start", dir = "from" })

-- @description ReaTooled - Hide and make selected tracks inactive
-- @version 1.0
-- @date 2026.12.07
-- @author Brendan Baker
-- @link https://brendanpatrickbaker.com/reatooled/
-- @about
--   # Hide and make tracks inactive, like Pro Tools' "Hide and Make Inactive"
--   Works on the selected tracks, or the track under the mouse if none are selected.
--   Makes them inactive (as "Make selected tracks inactive or active": FX offline, FX chain bypassed,
--   muted, record disarmed, grey), then hides them in the arrange view and the mixer and
--   deselects them. Tracks already inactive stay inactive (this never makes tracks active).
--   To bring them back: show them (Track Manager, or "Show all tracks"), then run "Make
--   selected tracks inactive or active" on them.
-- @changelog
--   v1.0 Initial version

local dir = (select(2, reaper.get_action_context()) or ""):match("^(.*[/\\])") or ""
local ok, lib = pcall(dofile, dir .. "ReaTooled_Track inactive lib.lua")
if not ok or type(lib) ~= "table" then
  reaper.ShowMessageBox("ReaTooled_Track inactive lib.lua is missing from:\n" .. dir ..
    "\n\nInstall it again with ReaPack.", "ReaTooled", 0)
  return
end

local tracks = lib.tracks("hide and make inactive")
if #tracks == 0 then return end

reaper.Undo_BeginBlock()
reaper.PreventUIRefresh(1)
for _, tr in ipairs(tracks) do
  lib.make_inactive(tr)   -- (does nothing to a track that's already inactive)
  lib.hide(tr, true)
end
reaper.PreventUIRefresh(-1)
reaper.TrackList_AdjustWindows(false)
reaper.UpdateArrange()
reaper.Undo_EndBlock("Hide and make tracks inactive", -1)

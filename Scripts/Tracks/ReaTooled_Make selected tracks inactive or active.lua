-- @description ReaTooled - Make selected tracks inactive or active (like Pro Tools "Make Inactive")
-- @version 1.2
-- @date 2026.12.15
-- @author Brendan Baker
-- @link https://brendanpatrickbaker.com/reatooled/
-- @about
--   # Make tracks inactive and active again, like Pro Tools
--   Works on the selected tracks, or the track under the mouse if none are selected.
--   Making a track inactive sets all its FX offline (track FX and input FX, which
--   frees their CPU and memory), bypasses its FX chain, mutes it (which silences its
--   sends too), disarms recording and turns the track grey. Running it again puts
--   everything back exactly as it was: FX that were already offline stay offline, and
--   the track's FX bypass, mute, record arm and color come back.
--   Only REAPER's own track settings are used, so the project stays a normal REAPER
--   project. Without ReaTooled, an inactive track simply looks muted and grey with
--   its FX bypassed and offline.
--   If some of the tracks are inactive and some aren't, all of them are made
--   active. The track stays visible; hide it as usual if you want.
-- @changelog
--   v1.2 New file name (was "Toggle selected tracks inactive"), so updates from before 3.08 can
--        install it: shortcuts, menus and toolbar buttons move to it on update
--   v1.1 Also bypasses the track's FX chain, and puts the bypass back when made active. The work is
--        now in "Track inactive lib", shared with "Hide and make selected tracks inactive"
--   v1.0 Initial version

local dir = (select(2, reaper.get_action_context()) or ""):match("^(.*[/\\])") or ""
local ok, lib = pcall(dofile, dir .. "ReaTooled_Track inactive lib.lua")
if not ok or type(lib) ~= "table" then
  reaper.ShowMessageBox("ReaTooled_Track inactive lib.lua is missing from:\n" .. dir ..
    "\n\nInstall it again with ReaPack.", "ReaTooled", 0)
  return
end

local tracks = lib.tracks("make inactive")
if #tracks == 0 then return end

-- If any track is inactive, make them all active
local any_inactive = false
for _, tr in ipairs(tracks) do
  if lib.is_inactive(tr) then any_inactive = true break end
end

reaper.Undo_BeginBlock()
reaper.PreventUIRefresh(1)
for _, tr in ipairs(tracks) do
  if any_inactive then lib.make_active(tr) else lib.make_inactive(tr) end
end
reaper.PreventUIRefresh(-1)
reaper.TrackList_AdjustWindows(false)
reaper.UpdateArrange()
reaper.Undo_EndBlock(any_inactive and "Make tracks active" or "Make tracks inactive", -1)

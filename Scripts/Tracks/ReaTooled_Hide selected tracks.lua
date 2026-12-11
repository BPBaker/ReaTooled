-- @description ReaTooled - Hide selected tracks
-- @version 1.0
-- @date 2026.12.07
-- @author Brendan Baker
-- @link https://brendanpatrickbaker.com/reatooled/
-- @about
--   # Hide tracks, like Pro Tools' "Hide"
--   Works on the selected tracks, or the track under the mouse if none are selected.
--   Hides them in the arrange view and the mixer, and deselects them so later edits don't
--   reach tracks you can't see. To show them again: Track Manager, or "Show all tracks".
-- @changelog
--   v1.0 Initial version

local tracks = {}
for i = 0, reaper.CountSelectedTracks(0) - 1 do tracks[#tracks + 1] = reaper.GetSelectedTrack(0, i) end
if #tracks == 0 then
  local x, y = reaper.GetMousePosition()
  local tr = reaper.GetTrackFromPoint(x, y)
  if tr and tr ~= reaper.GetMasterTrack(0) then tracks[1] = tr end
end
if #tracks == 0 then
  reaper.ShowMessageBox("Select the tracks to hide (or point the mouse at one).", "ReaTooled", 0)
  return
end

reaper.Undo_BeginBlock()
reaper.PreventUIRefresh(1)
for _, tr in ipairs(tracks) do
  reaper.SetMediaTrackInfo_Value(tr, "B_SHOWINTCP", 0)
  reaper.SetMediaTrackInfo_Value(tr, "B_SHOWINMIXER", 0)
  reaper.SetTrackSelected(tr, false)
end
reaper.PreventUIRefresh(-1)
reaper.TrackList_AdjustWindows(false)
reaper.UpdateArrange()
reaper.Undo_EndBlock("Hide tracks", -1)

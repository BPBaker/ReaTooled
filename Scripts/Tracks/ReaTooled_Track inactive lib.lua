-- @description ReaTooled - Track inactive library (shared by the inactive and hide scripts)
-- @version 1.0
-- @date 2026.12.07
-- @author Brendan Baker
-- @link https://brendanpatrickbaker.com/reatooled/
-- @noindex
-- @about
--   Loaded by "Toggle selected tracks inactive" and "Hide and make selected tracks inactive".
--   Returns: tracks(verb), is_inactive(tr), make_inactive(tr), make_active(tr), hide(tr)
-- @changelog
--   v1.0 From "Toggle selected tracks inactive" 1.1, plus hiding

local M = {}
local KEY = "P_EXT:ReaTooled_Inactive"
local GREY = reaper.ColorToNative(88, 88, 88) | 0x1000000
local REC_FX = 0x1000000

------------------------------------------------------------
-- Saved state: "mute=0;arm=1;color=16777216;fxen=1;fx=0,1;rfx=0"
------------------------------------------------------------

local function get_state(tr)
  local ok, s = reaper.GetSetMediaTrackInfo_String(tr, KEY, "", false)
  if not ok or s == "" then return nil end
  local st = {}
  for k, v in s:gmatch("(%w+)=([^;]*)") do st[k] = v end
  return st
end

local function set_state(tr, s)
  reaper.GetSetMediaTrackInfo_String(tr, KEY, s or "", true)
end

local function flags(tr, count, base)
  local t = {}
  for i = 0, count - 1 do t[#t + 1] = reaper.TrackFX_GetOffline(tr, base + i) and "1" or "0" end
  return table.concat(t, ",")
end

local function split(s)
  local t = {}
  for v in (s or ""):gmatch("[^,]+") do t[#t + 1] = (v == "1") end
  return t
end

------------------------------------------------------------
-- Make inactive / active
------------------------------------------------------------

local function make_inactive(tr)
  if get_state(tr) then return end   -- already inactive
  local nfx, nrfx = reaper.TrackFX_GetCount(tr), reaper.TrackFX_GetRecCount(tr)
  set_state(tr, string.format("mute=%d;arm=%d;color=%d;fxen=%d;fx=%s;rfx=%s",
    math.floor(reaper.GetMediaTrackInfo_Value(tr, "B_MUTE")),
    math.floor(reaper.GetMediaTrackInfo_Value(tr, "I_RECARM")),
    math.floor(reaper.GetMediaTrackInfo_Value(tr, "I_CUSTOMCOLOR")),
    math.floor(reaper.GetMediaTrackInfo_Value(tr, "I_FXEN")),
    flags(tr, nfx, 0), flags(tr, nrfx, REC_FX)))
  for i = 0, nfx - 1 do reaper.TrackFX_SetOffline(tr, i, true) end
  for i = 0, nrfx - 1 do reaper.TrackFX_SetOffline(tr, REC_FX + i, true) end
  reaper.SetMediaTrackInfo_Value(tr, "I_FXEN", 0)   -- FX chain bypassed
  reaper.SetMediaTrackInfo_Value(tr, "B_MUTE", 1)
  reaper.SetMediaTrackInfo_Value(tr, "I_RECARM", 0)
  reaper.SetMediaTrackInfo_Value(tr, "I_CUSTOMCOLOR", GREY)
end

local function make_active(tr)
  local st = get_state(tr)
  if not st then return end
  local fx, rfx = split(st.fx), split(st.rfx)
  -- FX added while inactive come back online
  for i = 0, reaper.TrackFX_GetCount(tr) - 1 do
    reaper.TrackFX_SetOffline(tr, i, fx[i + 1] == true)
  end
  for i = 0, reaper.TrackFX_GetRecCount(tr) - 1 do
    reaper.TrackFX_SetOffline(tr, REC_FX + i, rfx[i + 1] == true)
  end
  -- (a track made inactive by version 1.0 has no saved bypass: left as it is)
  if st.fxen then reaper.SetMediaTrackInfo_Value(tr, "I_FXEN", tonumber(st.fxen) or 1) end
  reaper.SetMediaTrackInfo_Value(tr, "B_MUTE", tonumber(st.mute) or 0)
  reaper.SetMediaTrackInfo_Value(tr, "I_RECARM", tonumber(st.arm) or 0)
  -- keep a color the user picked while the track was inactive
  if math.floor(reaper.GetMediaTrackInfo_Value(tr, "I_CUSTOMCOLOR")) == GREY then
    reaper.SetMediaTrackInfo_Value(tr, "I_CUSTOMCOLOR", tonumber(st.color) or 0)
  end
  set_state(tr, "")
end

------------------------------------------------------------
-- Which tracks: the selected ones, or the one under the mouse
------------------------------------------------------------

function M.tracks(verb)
  local t = {}
  for i = 0, reaper.CountSelectedTracks(0) - 1 do t[#t + 1] = reaper.GetSelectedTrack(0, i) end
  if #t == 0 then
    local x, y = reaper.GetMousePosition()
    local tr = reaper.GetTrackFromPoint(x, y)
    if tr and tr ~= reaper.GetMasterTrack(0) then t[1] = tr end
  end
  if #t == 0 then
    reaper.ShowMessageBox("Select the tracks to " .. verb .. " (or point the mouse at one).", "ReaTooled", 0)
  end
  return t
end

-- Hidden in the arrange view and the mixer; deselected, so later edits don't reach tracks you can't see
function M.hide(tr, deselect)
  reaper.SetMediaTrackInfo_Value(tr, "B_SHOWINTCP", 0)
  reaper.SetMediaTrackInfo_Value(tr, "B_SHOWINMIXER", 0)
  if deselect then reaper.SetTrackSelected(tr, false) end
end

M.is_inactive = function(tr) return get_state(tr) ~= nil end
M.make_inactive = make_inactive
M.make_active = make_active
return M

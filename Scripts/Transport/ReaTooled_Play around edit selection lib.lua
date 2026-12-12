-- @description ReaTooled - Play around edit selection library (shared by the "Play to/from Edit start/end" scripts)
-- @version 1.0
-- @date 2026.12.12
-- @author Brendan Baker
-- @link https://brendanpatrickbaker.com/reatooled/
-- @noindex
-- @about
--   Pro Tools' Keyboard Focus 6, 7, 8 and 9: play up to, or on from, the start or end of the edit
--   selection, then stop. Each script calls this with its mode:
--     at "start" or "end", dir "to" (play the stretch before it, stopping there) or "from" (play the
--     stretch after it)
--   The edit selection: a razor area (its earliest start / latest end, on any track), else, with the
--   Link toggle (Link Timeline and Edit Selection) on, the time selection, else the edit cursor.
--   How much plays: REAPER's pre-roll length (Preferences > Audio > Playback, in bars; ReaTooled's
--   pre-roll toggle uses the same setting), 1 bar if it isn't set. Meanwhile REAPER's repeat and
--   pre-roll are off; afterwards they, and the edit cursor, are as they were. Pressing it again while it plays starts
--   it again; Stop stops it.
-- @changelog
--   v1.0 Initial version

return function(mode)
  if reaper.set_action_options then reaper.set_action_options(1 | 2) end   -- (again while running: restart)

  -- The edit selection
  local function range(is_loop) return reaper.GetSet_LoopTimeRange2(0, false, is_loop, 0, 0, false) end
  local cur = reaper.GetCursorPosition()
  local rs, re
  local tracks = { reaper.GetMasterTrack(0) }
  for i = 0, reaper.CountTracks(0) - 1 do tracks[#tracks + 1] = reaper.GetTrack(0, i) end
  for _, tr in ipairs(tracks) do
    local _, areas = reaper.GetSetMediaTrackInfo_String(tr, "P_RAZOREDITS", "", false)
    for a, b in (areas or ""):gmatch("(%-?[%d%.]+) (%-?[%d%.]+)") do
      a, b = tonumber(a), tonumber(b)
      if a and b and b > a then
        if not rs or a < rs then rs = a end
        if not re or b > re then re = b end
      end
    end
  end
  local link_cmd = reaper.NamedCommandLookup("_RSed328eb507619b18c1154efa1b048d816cfc2d0c")   -- Link toggle
  local linked = link_cmd == 0 or reaper.GetToggleCommandState(link_cmd) == 1
  local ss, se = range(false)
  local sel_s, sel_e
  if rs then sel_s, sel_e = rs, re
  elseif linked and se > ss then sel_s, sel_e = ss, se
  else sel_s, sel_e = cur, cur end
  local point = (mode.at == "end") and sel_e or sel_s

  -- How long: REAPER's pre-roll length in bars (1 if not set), measured at the point
  local bars = 1
  local ok, v = reaper.get_config_var_string("prerollmeas")
  if ok and tonumber(v) and tonumber(v) > 0 then bars = tonumber(v) end
  local num, den = reaper.TimeMap_GetTimeSigAtTime(0, point)
  local qn = bars * num * 4 / den
  local qn_point = reaper.TimeMap2_timeToQN(0, point)
  local from_t, to_t
  if mode.dir == "to" then
    from_t, to_t = math.max(0, reaper.TimeMap2_QNToTime(0, qn_point - qn)), point
  else
    from_t, to_t = point, reaper.TimeMap2_QNToTime(0, qn_point + qn)
  end
  if to_t - from_t < 0.01 then return end

  -- Play it: REAPER's repeat and pre-roll off meanwhile (repeat would loop back at the loop end,
  -- pre-roll would start earlier), then everything back as it was
  local PREROLL_PLAY = 41818   -- Options: Pre-roll before playback
  local repeat_was = reaper.GetSetRepeat(-1)
  local preroll_was = reaper.GetToggleCommandState(PREROLL_PLAY) == 1
  if repeat_was == 1 then reaper.GetSetRepeat(0) end
  if preroll_was then reaper.Main_OnCommand(PREROLL_PLAY, 0) end
  reaper.OnStopButton()
  reaper.SetEditCurPos(from_t, false, false)
  reaper.OnPlayButton()

  local started = reaper.time_precise()
  local restored = false
  local function restore()
    if restored then return end
    restored = true
    if repeat_was == 1 then reaper.GetSetRepeat(1) end
    if preroll_was and reaper.GetToggleCommandState(PREROLL_PLAY) ~= 1 then reaper.Main_OnCommand(PREROLL_PLAY, 0) end
    reaper.SetEditCurPos(cur, false, false)
  end
  local function watch()
    local playing = (reaper.GetPlayState() & 1) == 1
    if not playing and reaper.time_precise() - started > 0.2 then restore() return end   -- (stopped by hand)
    if playing and reaper.GetPlayPosition() >= to_t then
      reaper.OnStopButton()
      restore()
      return
    end
    reaper.defer(watch)
  end
  reaper.atexit(restore)   -- (also when pressed again: this one ends, the new one starts)
  reaper.defer(watch)
end

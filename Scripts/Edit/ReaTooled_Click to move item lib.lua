-- @description ReaTooled - Click to move item library (shared by the "Click to move/copy item" scripts)
-- @version 1.14
-- @author Brendan Baker
-- @link https://brendanpatrickbaker.com/reatooled/
-- @noindex
-- @about
--   Pro Tools' Control-click family with the Grabber, for REAPER's mouse modifiers (Media item >
--   left click). Each "Click to ..." script calls this with its mode:
--     edge "start": the item's left edge to the selection start
--     edge "end":   the item's right edge to the selection start (Pro Tools), or its end (end_to "end")
--     edge "snap":  the clicked item's snap offset (Pro Tools' sync point) to the selection start
--     copy:         a copy goes there; the original stays
--   Where to: a razor area first (its earliest start, or latest end with end_to "end"; REAPER clears it
--   when the item is pressed, so it's found through REAPER's undo step "Clear razor area" when that
--   razor area starts at the edit cursor). Then, with the Link toggle (Link Timeline and Edit
--   Selection) on: the time selection (mode.selection = "time", the default) or the loop points
--   ("loop"), else the edit cursor. With it off: the edit cursor, as the timeline selection isn't the
--   edit selection then. The edit cursor is where you left it (the click moves it to the mouse first;
--   SWS's edit cursor undo/redo puts it back).
--   If the clicked item is selected, all the selected items go together (the earliest start,
--   the latest end, or the clicked item's snap offset lands on the target; the rest keep their
--   distance). Items grouped with them go along (with item grouping on). Locked items stay.
--   The move is REAPER's own nudge (razor areas set aside meanwhile), so REAPER's options apply
--   ("Move envelope points with media items", ripple editing). Afterwards, as a Move Tool click on
--   what moved: the moved items (or the copies) selected, the edit cursor at their start, the loop
--   points around them with the Link Timeline and Edit Selection toggle on, razor areas cleared.
--   Needs SWS. One undo step.
-- @changelog
--   v1.14 With the Link toggle off, the loop points and time selection are kept as they were
--   v1.13 With the Link toggle off, the edit cursor wins over the time selection (razor area, then
--         edit cursor); with it on, as before (razor area, time selection, edit cursor)
--   v1.12 Puts the edit cursor back first (when the click moved it to the mouse), then checks a cleared
--         razor area against it: a razor area now wins over the time selection with Link Loop Points off
--   v1.11 Works with REAPER and SWS alone: no longer reads selections kept by Link Loop Points (back to
--         its 3.07 version). Console report off
--   v1.10 A copy: the items now at the target are selected, found by track and position (REAPER's duplicate
--         nudge moves the originals and leaves the new items where they were, so "the new items" were the ones
--         left behind)
--   v1.9 Ends like a Move Tool click on what moved (Pro Tools sets the Edit selection to the clip): the
--        moved items, or the new copies, are selected, the edit cursor goes to their start, the loop points
--        go around them when the Link Timeline and Edit Selection toggle is on, and razor areas are cleared
--   v1.8 edge "end": the item's end goes to the selection START by default, as Pro Tools does when tested
--        (mode.end_to = "end": the selection end, as Avid's shortcut guide describes)
--   v1.7 The razor areas are set aside during the move and put back after it: with razor areas, REAPER's
--        nudge works on them or clears them instead of only moving the selected items
--   v1.6 A razor area the click cleared comes back through REAPER's undo ("Clear razor area"), only if it
--        starts at the edit cursor (where REAPER put it when the razor area was drawn): otherwise the undo is
--        redone at once. Then its end works too, without a time selection
--   v1.5 SWS records cursor moves on its own timer, after this runs, so its newest entry is still the
--        position before the click: "Undo edit cursor move" then "Redo" lands on it (undo alone went one
--        entry too far back)
--   v1.4 No selection: if the click moved the edit cursor to the mouse (REAPER does, before a click
--        action runs), SWS's "Undo edit cursor move" puts it back first, so the item goes to the edit
--        cursor where you left it (Pro Tools' insertion point) and the edit cursor stays there
--   v1.3 Razor areas the click cleared are put back as they were (Link Loop Points keeps them a moment
--        in ExtState RazorBeforeItemClick) and used
--   v1.2 A razor area comes first (Pro Tools' Edit selection): its earliest start, or its latest end for
--        the "end" clicks, across all tracks; then the time selection (or loop points); then the edit cursor
--   v1.1 The selection is the time selection by default (mode.selection "time"), or the loop points
--        ("loop"); both are put back as they were before the click
--   v1.0 Initial version (from "Move clicked item to loop start" 1.3)

local NS = "ReaTooled"

return function(mode)
  local edge = mode.edge or "start"

  -- DEBUG (temporary): one line per click in REAPER's console: what this script sees
  local DEBUG = false
  local dbg = {}
  if DEBUG then
    local now = reaper.time_precise()
    local cs, ce = reaper.GetSet_LoopTimeRange2(0, false, false, 0, 0, false)
    local ls0, le0 = reaper.GetSet_LoopTimeRange2(0, false, true, 0, 0, false)
    local mouse_t = reaper.BR_PositionAtMouseCursor and reaper.BR_PositionAtMouseCursor(false) or -1
    dbg[#dbg + 1] = string.format("[%s] mouse=%.3f cursor=%.3f time=%.3f-%.3f loop=%.3f-%.3f",
      mode.label or "?", mouse_t, reaper.GetCursorPosition(), cs, ce, ls0, le0)
  end

  -- Where to: a razor area, else the time selection (or loop points), else the edit cursor
  local function range(is_loop) return reaper.GetSet_LoopTimeRange2(0, false, is_loop, 0, 0, false) end
  -- As found, to put back at the end with the Link toggle off
  local keep_ts, keep_te = range(false)
  local keep_ls, keep_le = range(true)
  -- The edit cursor where you left it. The click itself may have moved it to the mouse before this
  -- runs; then SWS's "Undo edit cursor move" puts it back. (SWS records cursor moves on its own timer,
  -- after this runs: its newest entry is still the position before the click, so undo then redo lands on it)
  local cur = reaper.GetCursorPosition()
  do
    local mouse_t = reaper.BR_PositionAtMouseCursor and reaper.BR_PositionAtMouseCursor(false) or -1
    if mouse_t >= 0 then
      local tol = 4 / math.max(reaper.GetHZoomLevel(), 1e-6)   -- (4 pixels at this zoom)
      local snapped = reaper.SnapToGrid(0, mouse_t)
      if math.abs(cur - mouse_t) <= tol or math.abs(cur - snapped) <= tol then
        local undo = reaper.NamedCommandLookup("_SWS_EDITCURUNDO")
        local redo = reaper.NamedCommandLookup("_SWS_EDITCURREDO")
        if undo ~= 0 and redo ~= 0 then
          reaper.Main_OnCommand(undo, 0)
          local after_undo = reaper.GetCursorPosition()
          reaper.Main_OnCommand(redo, 0)
          if DEBUG then dbg[#dbg + 1] = string.format("edit cursor was at the mouse %.3f: SWS undo -> %.3f, redo -> %.3f",
            cur, after_undo, reaper.GetCursorPosition()) end
          cur = reaper.GetCursorPosition()
        end
      end
    end
  end

  -- 1. A razor area (Pro Tools' Edit selection): the earliest start / latest end on any track
  local rs, re
  local function razors(track)
    local _, areas = reaper.GetSetMediaTrackInfo_String(track, "P_RAZOREDITS", "", false)
    for a, b in (areas or ""):gmatch("(%-?[%d%.]+) (%-?[%d%.]+)") do
      a, b = tonumber(a), tonumber(b)
      if a and b and b > a then
        if not rs or a < rs then rs = a end
        if not re or b > re then re = b end
      end
    end
  end
  local tracks = { reaper.GetMasterTrack(0) }
  for i = 0, reaper.CountTracks(0) - 1 do tracks[#tracks + 1] = reaper.GetTrack(0, i) end
  for _, tr in ipairs(tracks) do razors(tr) end
  -- (still none: REAPER clears razor areas when an item is pressed, as an undo step "Clear razor
  -- area". Undone, if the razor area it brings back starts at the edit cursor, where REAPER put it
  -- when it was drawn ("Move edit cursor on razor edit change"); else redone at once: an older step)
  if not rs then
    local name = (reaper.Undo_CanUndo2(0) or ""):lower()
    if name:find("clear razor") then
      reaper.Undo_DoUndo2(0)
      for _, tr in ipairs(tracks) do razors(tr) end
      local tol = 4 / math.max(reaper.GetHZoomLevel(), 1e-6)
      local ok = false
      if rs then
        for _, tr in ipairs(tracks) do
          local _, a = reaper.GetSetMediaTrackInfo_String(tr, "P_RAZOREDITS", "", false)
          for st in (a or ""):gmatch("(%-?[%d%.]+) %-?[%d%.]+") do
            if math.abs((tonumber(st) or -1e9) - cur) <= tol then ok = true end
          end
        end
      end
      if DEBUG then dbg[#dbg + 1] = string.format("undo \"%s\": razor %s, cursor %.3f -> %s", name,
        rs and string.format("%.3f-%.3f", rs, re) or "none", cur, ok and "kept" or "redone") end
      if not ok then
        reaper.Undo_DoRedo2(0)
        rs, re = nil, nil
      end
    end
  end
  -- 2. The time selection ("time", the default) or the loop points ("loop"); 3. the edit cursor
  local ss, se = range(mode.selection == "loop")
  local target
  local to_end = edge == "end" and mode.end_to == "end"   -- (the item's end to the selection end)
  local link_cmd = reaper.NamedCommandLookup("_RSed328eb507619b18c1154efa1b048d816cfc2d0c")   -- Link toggle
  local linked = link_cmd == 0 or reaper.GetToggleCommandState(link_cmd) == 1
  if rs then target = to_end and re or rs
  elseif linked and se > ss then target = to_end and se or ss
  else
    -- The edit cursor where you left it (put back above): no selection, or the Link toggle off
    target = cur
  end
  if DEBUG then
    dbg[#dbg + 1] = string.format("razor=%s sel=%.3f-%.3f -> target=%.3f (%s)",
      rs and string.format("%.3f-%.3f", rs, re) or "none", ss, se, target,
      rs and "razor" or (se > ss and (mode.selection == "loop" and "loop" or "time")) or "edit cursor")
    reaper.ShowConsoleMsg(table.concat(dbg, "\n  ") .. "\n\n")
  end

  -- The clicked item
  local x, y = reaper.GetMousePosition()
  local item = reaper.GetItemFromPoint(x, y, true)
  if not item then return end
  local function locked(it) return (reaper.GetMediaItemInfo_Value(it, "C_LOCK") & 1) == 1 end
  if locked(item) then return end

  -- What goes: the clicked item, or all the selected items when it's one of them; then the
  -- items grouped with those (with item grouping on)
  local moving, seen = {}, {}
  local function add(it)
    if not seen[it] and not locked(it) then seen[it] = true; moving[#moving + 1] = it end
  end
  if reaper.IsMediaItemSelected(item) then
    for i = 0, reaper.CountSelectedMediaItems(0) - 1 do add(reaper.GetSelectedMediaItem(0, i)) end
  else
    add(item)
  end
  if reaper.GetToggleCommandState(1156) == 1 then   -- Options: item grouping
    local groups = {}
    for _, it in ipairs(moving) do
      local g = math.floor(reaper.GetMediaItemInfo_Value(it, "I_GROUPID"))
      if g ~= 0 then groups[g] = true end
    end
    if next(groups) then
      for i = 0, reaper.CountMediaItems(0) - 1 do
        local it = reaper.GetMediaItem(0, i)
        if groups[math.floor(reaper.GetMediaItemInfo_Value(it, "I_GROUPID"))] then add(it) end
      end
    end
  end
  if #moving == 0 then return end

  -- The point that lands on the target
  local anchor
  if edge == "snap" then
    anchor = reaper.GetMediaItemInfo_Value(item, "D_POSITION") + reaper.GetMediaItemInfo_Value(item, "D_SNAPOFFSET")
  else
    for _, it in ipairs(moving) do
      local p = reaper.GetMediaItemInfo_Value(it, "D_POSITION")
      local v = (edge == "end") and (p + reaper.GetMediaItemInfo_Value(it, "D_LENGTH")) or p
      if not anchor or (edge == "end" and v > anchor) or (edge ~= "end" and v < anchor) then anchor = v end
    end
  end
  local delta = target - anchor
  if math.abs(delta) < 1e-9 then return end

  -- REAPER's own nudge on exactly these items (a move, or a duplicate for a copy); then, as a Move
  -- Tool click on what moved
  -- (where each one ends up: its track and its new position)
  local want = {}
  for _, it in ipairs(moving) do
    want[#want + 1] = { tr = reaper.GetMediaItem_Track(it),
                        pos = reaper.GetMediaItemInfo_Value(it, "D_POSITION") + delta }
  end
  reaper.Undo_BeginBlock()
  reaper.PreventUIRefresh(1)
  -- (the razor areas aside: with them, REAPER's nudge works on them, or clears them)
  local aside = {}
  for _, tr in ipairs(tracks) do
    local _, a = reaper.GetSetMediaTrackInfo_String(tr, "P_RAZOREDITS", "", false)
    if a and a ~= "" then
      aside[#aside + 1] = { tr, a }
      reaper.GetSetMediaTrackInfo_String(tr, "P_RAZOREDITS", "", true)
    end
  end
  reaper.SelectAllMediaItems(0, false)
  for _, it in ipairs(moving) do reaper.SetMediaItemSelected(it, true) end
  -- (nudge by a value in seconds, backwards when the target is earlier: 0 = position,
  -- 5 = duplicate with 1 copy)
  if mode.copy then
    reaper.ApplyNudge(0, 0, 5, 1, math.abs(delta), delta < 0, 1)
  else
    reaper.ApplyNudge(0, 0, 0, 1, math.abs(delta), delta < 0, 0)
  end
  -- What's now at the target: for each one, the item on its track at its new position (a copy:
  -- REAPER's duplicate nudge moves the originals there and leaves the new items behind, so this
  -- finds them by place, not by which items are new)
  local result, taken = {}, {}
  for _, w in ipairs(want) do
    local best, bestd
    for i = 0, reaper.CountTrackMediaItems(w.tr) - 1 do
      local it = reaper.GetTrackMediaItem(w.tr, i)
      local d = math.abs(reaper.GetMediaItemInfo_Value(it, "D_POSITION") - w.pos)
      if not taken[it] and d < 1e-6 and (not bestd or d < bestd) then best, bestd = it, d end
    end
    if best then taken[best] = true; result[#result + 1] = best end
  end
  -- As a Move Tool click on it (Pro Tools sets the Edit selection to the clip): it selected, the
  -- edit cursor at its start, the loop points around it with the Link toggle on; razor areas
  -- stay cleared (they were set aside above)
  reaper.SelectAllMediaItems(0, false)
  local rs2, re2
  for _, it in ipairs(result) do
    if reaper.ValidatePtr2(0, it, "MediaItem*") then
      reaper.SetMediaItemSelected(it, true)
      local p = reaper.GetMediaItemInfo_Value(it, "D_POSITION")
      local e = p + reaper.GetMediaItemInfo_Value(it, "D_LENGTH")
      if not rs2 or p < rs2 then rs2 = p end
      if not re2 or e > re2 then re2 = e end
    end
  end
  if rs2 then
    reaper.SetEditCurPos(rs2, false, false)
    local link = reaper.NamedCommandLookup("_RSed328eb507619b18c1154efa1b048d816cfc2d0c")   -- Link Timeline and Edit Selection
    if link ~= 0 and reaper.GetToggleCommandState(link) == 1 and re2 > rs2 then
      reaper.GetSet_LoopTimeRange2(0, true, true, rs2, re2, false)
    end
  end
  -- Link toggle off: the loop points and time selection stay as they were (the timeline selection
  -- isn't the edit selection then)
  if not linked then
    local ts, te = range(false)
    if ts ~= keep_ts or te ~= keep_te then reaper.GetSet_LoopTimeRange2(0, true, false, keep_ts, keep_te, false) end
    local ls, le = range(true)
    if ls ~= keep_ls or le ~= keep_le then reaper.GetSet_LoopTimeRange2(0, true, true, keep_ls, keep_le, false) end
  end
  reaper.PreventUIRefresh(-1)
  reaper.UpdateArrange()
  reaper.Undo_EndBlock(mode.label or "Move item", -1)
end

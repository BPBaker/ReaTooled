-- @description ReaTooled - Ripple All Delete
-- @version 1.0
-- @date 2026.12.02
-- @author Brendan Baker
-- @link https://brendanpatrickbaker.com/reatooled/
-- @about
--   # Smart Remove with ripple editing on all tracks, then a crossfade at the edit point
--   One script for what the custom action "Temporary Ripple All Delete" did in five steps:
--   1. turns on ripple editing for all tracks (remembering the mode you were in),
--   2. runs Smart Remove (ReaTooled_Smart Remove.lua),
--   3. converts a butt joint at the edit cursor into a centered crossfade
--      (ReaTooled_Auto crossfade at edit cursor.lua),
--   4. puts your ripple mode back - even if something goes wrong.
--   All of it is one undo step. The two scripts it runs are found by path, so their
--   fixes and changes apply here too.
-- @changelog
--   1.0 (2026.12.02) - Initial version (replaces the custom action, Cmd+Backspace)

local RIPPLE_OFF, RIPPLE_PER_TRACK, RIPPLE_ALL = 40309, 40310, 40311

local DIR = reaper.GetResourcePath():gsub("\\", "/") .. "/Scripts/ReaTooled/Edit/"
local STEPS = {
  DIR .. "ReaTooled_Smart Remove.lua",
  DIR .. "ReaTooled_Auto crossfade at edit cursor.lua",
}

for _, path in ipairs(STEPS) do
  if not reaper.file_exists(path) then
    reaper.ShowMessageBox("Ripple All Delete needs this script, which isn't installed:\n" .. path ..
      "\n\nReinstall ReaTooled in ReaPack (Extensions > ReaPack > Synchronize packages).",
      "Ripple All Delete", 0)
    return
  end
end

-- The ripple mode now (to put back after)
local before = RIPPLE_OFF
if reaper.GetToggleCommandState(RIPPLE_ALL) == 1 then before = RIPPLE_ALL
elseif reaper.GetToggleCommandState(RIPPLE_PER_TRACK) == 1 then before = RIPPLE_PER_TRACK end

reaper.Undo_BeginBlock()
if before ~= RIPPLE_ALL then reaper.Main_OnCommand(RIPPLE_ALL, 0) end

local ok, err = true, nil
for _, path in ipairs(STEPS) do
  ok, err = pcall(dofile, path)
  if not ok then break end
end

if before ~= RIPPLE_ALL then reaper.Main_OnCommand(before, 0) end   -- (always back)
reaper.Undo_EndBlock("Ripple all delete", -1)
reaper.UpdateArrange()

if not ok then
  reaper.ShowConsoleMsg("ReaTooled - Ripple All Delete: " .. tostring(err) .. "\n")
end

-- @description ReaTooled - Nudge right by next larger setting
-- @version 1.1
-- @author Brendan Baker
-- @link https://brendanpatrickbaker.com/reatooled/
-- @about
--   Like Smart Nudge Right, but by the next larger of the Grid and Nudge Settings presets
--   than the current nudge value (in the same unit): with 10 ms set, it nudges by 100 ms.
--   At the largest preset (or in grid units, which have none) it nudges by twice the
--   current value. The nudge setting itself doesn't change.
-- @changelog
--   v1.1 Without ReaTooled Smart Nudge installed: says so (it needs its core) instead of an error
--   v1.0 First version
DIRECTION = 1
NUDGE_LARGER = true
local CORE = reaper.GetResourcePath() .. "/Scripts/ReaTooled/Edit/ReaTooled_SmartNudge_Core.lua"
if not reaper.file_exists(CORE) then
  reaper.ShowMessageBox("This needs ReaTooled Smart Nudge, which isn't installed.\n\n" ..
    "Install \"ReaTooled Smart Nudge\" with ReaPack (Extensions > ReaPack > Browse packages), then try again.",
    "Nudge by next larger setting", 0)
  return
end
dofile(CORE)

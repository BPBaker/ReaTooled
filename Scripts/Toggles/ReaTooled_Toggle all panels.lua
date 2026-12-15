-- @description ReaTooled - Toggle all panels (hide every docker for just the tracks, or bring them back)
-- @version 1.0
-- @date 2026.12.15
-- @author Brendan Baker
-- @link https://brendanpatrickbaker.com/reatooled/
-- @about
--   Hides the left, right, top and bottom dockers for a view of just the tracks, and remembers which were showing; press again to bring those back. The toolbar at the top stays. The button is lit while the panels are hidden. No background script: the button's lit state is set when you press it. See "Panels lib".
-- @changelog
--   v1.0 Initial version

local _, file, _, cmd = reaper.get_action_context()
local dir = (file or ""):match("^(.*[/\\])") or ""
local ok, panels = pcall(dofile, dir .. "ReaTooled_Panels lib.lua")
if not ok or type(panels) ~= "table" then
  reaper.ShowMessageBox("ReaTooled_Panels lib.lua is missing from:\n" .. dir ..
    "\n\nInstall it again with ReaPack.", "ReaTooled", 0)
  return
end
panels.toggle_all()
reaper.defer(function() end) -- (no undo point)

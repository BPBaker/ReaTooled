-- @description ReaTooled - Toggle right docker (show or hide the dockers on the right of the main window)
-- @version 1.0
-- @date 2026.12.15
-- @author Brendan Baker
-- @link https://brendanpatrickbaker.com/reatooled/
-- @about
--   Shows or hides everything docked on the right of the main window. The other sides stay as they are. No background script: the button's lit state is set when you press it. See "Panels lib".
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
panels.toggle_side("right")
reaper.defer(function() end) -- (no undo point)

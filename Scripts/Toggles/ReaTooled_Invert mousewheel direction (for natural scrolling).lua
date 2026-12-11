-- @description Toggle ReaTooled Mousewheel Inversion
-- @version 1.2
-- @changelog
--   v1.2 Switches the wheel scripts from Automatic to the chosen direction (Standard / Reversed)
--   v1.1 Message uses the same words as "Scrolling and zooming" (Standard / Reversed)
--   v1.0 Initial version
-- @author Wizard

local section, key = "ReaTooled", "WheelInvert"
local val = tonumber(reaper.GetExtState(section, key)) or 0
local new_val = (val == 1) and 0 or 1
reaper.SetExtState(section, key, tostring(new_val), true)
reaper.SetExtState(section, "WheelMode", "manual", true)   -- (no longer Automatic)

reaper.ShowMessageBox("ReaTooled wheel scripts are now " .. (new_val == 1 and "Reversed" or "Standard") ..
  ".\n\nTo see what that does, or to go back to Automatic, open Extensions > ReaTooled > Scrolling and zooming.", "ReaTooled", 0)

--[[
-- @description ReaTooled - Uninstall ReaTooled
-- @version 1.1
-- @author Brendan Baker
-- @link https://brendanpatrickbaker.com/reatooled/
-- @about
    # Removes ReaTooled from this copy of REAPER
    Two steps:
    1. Puts your REAPER settings back the way they were before ReaTooled (it runs
       "Restore settings from a backup" with the "Before ReaTooled" backup), and REAPER
       restarts.
    2. After the restart, ReaPack's Manage repositories window opens so you can
       uninstall the ReaTooled repository (its scripts and the ReaTooled extension).
    SWS, js_ReaScriptAPI, ReaImGui, ReaPack and your other repositories stay installed,
    since other scripts use them. Your backups stay in Data/ReaTooled/Backups.
    Also in the Extensions > ReaTooled menu.
-- CHANGELOG
-- v1.1 The question is the window's title. Clearer first question: says you'll choose whether to keep your own later changes; Yes/No
-- v1.0 Initial version
--]]

local TITLE        = "Uninstall ReaTooled"
local RES          = reaper.GetResourcePath():gsub("\\", "/")
local BACKUP_ROOT  = RES .. "/Data/ReaTooled/Backups"
local PENDING      = RES .. "/Data/ReaTooled/Pending"
local PENDING_FILE = RES .. "/Data/ReaTooled/uninstall_pending.txt"
local RESTORE      = RES .. "/Scripts/ReaTooled/Startup/ReaTooled_Restore settings from a backup.lua"

local function msg(text, buttons) return reaper.ShowMessageBox(text, TITLE, buttons or 0) end
-- A question window: the question is its title (bold on macOS, so not repeated in the text there;
-- on Windows and Linux the title is only in the title bar, so it's the text's first line too)
local IS_MAC_OS = reaper.GetOS():find("OSX") ~= nil or reaper.GetOS():find("mac") ~= nil
local function ask(question, body, buttons)
  return reaper.ShowMessageBox(IS_MAC_OS and body or (question .. "\n\n" .. body), question, buttons)
end
local function exists(path) return reaper.file_exists(path) end

local KEEPS = "SWS, js_ReaScriptAPI, ReaImGui, ReaPack and your other repositories stay " ..
  "installed, since other scripts use them."

-- Step 2: remove ReaTooled in ReaPack
local function last_step()
  -- (the restore isn't written yet: it's done when REAPER quits)
  if exists(PENDING .. "/copy.txt") or exists(PENDING .. "/merge.txt") or exists(PENDING .. "/remove.txt") then
    msg("Your settings haven't been put back yet: that happens when REAPER quits.\n\n" ..
        "Quit REAPER and open it again, and the uninstall carries on by itself.")
    return
  end
  os.remove(PENDING_FILE)
  local cmd = reaper.NamedCommandLookup("_REAPACK_MANAGE")
  local where = (cmd ~= 0) and "In the window that opens" or
    "Open Extensions > ReaPack > Manage repositories, and there"
  msg("Last step: remove ReaTooled's scripts.\n\n" .. where .. ", right-click \"ReaTooled\", " ..
      "choose \"Uninstall\", then click OK. ReaPack removes ReaTooled's scripts and the " ..
      "ReaTooled extension (it may ask you to restart REAPER).\n\n" .. KEEPS ..
      " Your backups stay in Data/ReaTooled/Backups.")
  if cmd ~= 0 then reaper.Main_OnCommand(cmd, 0) end
end

if exists(PENDING_FILE) then last_step() return end

-- Is there a backup to restore?
local has_backup = false
reaper.EnumerateSubdirectories(BACKUP_ROOT, -1)
do
  local i = 0
  while true do
    local name = reaper.EnumerateSubdirectories(BACKUP_ROOT, i)
    if not name then break end
    if exists(BACKUP_ROOT .. "/" .. name .. "/backup_info.txt") then has_backup = true; break end
    i = i + 1
  end
end

if not has_backup then
  if ask("Remove ReaTooled's scripts only?",
         "There's no ReaTooled backup of your settings, so they can't be put back automatically.", 4) == 6 then
    last_step()
  end
  return
end

if ask("Uninstall ReaTooled?",
       "This removes ReaTooled and restores REAPER's toolbars, menus, shortcuts, mouse behavior, " ..
       "preferences and theme to how they were before you installed it.\n\n" ..
       "After that, you'll be asked whether to keep the customizations you made yourself since installing " ..
       "ReaTooled, like shortcuts you added, toolbars you edited or preferences you changed.\n\n" ..
       "Then REAPER restarts, and ReaPack opens so you can remove ReaTooled's scripts.\n\n" ..
       "Your plugins, projects and other extensions (like SWS and ReaPack) aren't affected.", 4) ~= 6 then
  return
end

if not exists(RESTORE) then
  msg("Could not find \"Restore settings from a backup\":\n" .. RESTORE ..
      "\n\nReinstall ReaTooled in ReaPack and try again.")
  return
end

_G.REATOOLED_UNINSTALL = true
local ok, err = pcall(dofile, RESTORE)
_G.REATOOLED_UNINSTALL = nil
if not ok then
  msg("The uninstall couldn't be started (" .. tostring(err) .. ").\n\nNothing was changed.")
end

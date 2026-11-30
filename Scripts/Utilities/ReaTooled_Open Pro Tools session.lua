--[[
-- @description ReaTooled - Open Pro Tools session
-- @version 1.0
-- @author Brendan Baker
-- @link https://brendanpatrickbaker.com/reatooled/
-- @about
--   # Open a Pro Tools session (.ptx) in REAPER
--   Uses "Open Pro Tools session", an extension by Daniel Kharrat
--   (https://github.com/Daniel-Kharrat/Protools-Reaper). ReaTooled doesn't include it:
--   the first time, this offers to install it (with its plug-in placeholder JSFX) from
--   Daniel's own ReaPack repository, so ReaPack keeps it up to date. Nothing else of his
--   is installed. Once it's installed, this opens REAPER's "Open project" window, where
--   Pro Tools sessions can be chosen.
-- @changelog
--   v1.0 First version: Yes installs it, then Daniel's donation page opens
--]]

local TITLE = "Open Pro Tools Session"
local DONATE_URL = "https://paypal.me/danielkharrat"
local PROJECT_URL = "https://github.com/Daniel-Kharrat/Protools-Reaper"
local RES = reaper.GetResourcePath():gsub("\\", "/")
local LIB = RES .. "/Scripts/ReaTooled/Startup/ReaTooled_Dependencies lib.lua"
local NS = "ReaTooled"
local JUST_INSTALLED = "PTXOpenerInstalled"   -- (this session only: it loads when REAPER restarts)

-- Daniel's two packages: the extension, and the JSFX that keeps plug-in slots without a REAPER version
local LIST = {
  { url = "https://github.com/Daniel-Kharrat/Protools-Reaper/raw/master/index.xml#p=Extensions/Daniel_Open%20Pro%20Tools%20session",
    quick_file = "reaper_daniel_open_protools_session" },
  { url = "https://github.com/Daniel-Kharrat/Protools-Reaper/raw/master/index.xml#p=utility/Daniel_Pro%20Tools%20plug-in%20placeholder",
    quick_path = "Effects/Daniel Kharrat/utility/Daniel_Pro Tools plug-in placeholder" },
}

local function msg(text, buttons) return reaper.ShowMessageBox(text, TITLE, buttons or 0) end

local function open_url(url)
  if reaper.CF_ShellExecute then reaper.CF_ShellExecute(url); return end
  if reaper.GetOS():match("Win") then os.execute('start "" "' .. url .. '"')
  else os.execute('open "' .. url .. '"') end
end

local function has_file(prefix)
  local i = 0
  while true do
    local f = reaper.EnumerateFiles(RES .. "/UserPlugins", i)
    if not f then return false end
    if f:sub(1, #prefix) == prefix then return true end
    i = i + 1
  end
end

local installed = has_file("reaper_daniel_open_protools_session")
local just_installed = reaper.GetExtState(NS, JUST_INSTALLED) == "1"

-- Installed and loaded: straight to REAPER's "Open project" window
if installed and not just_installed then
  reaper.Main_OnCommand(40025, 0)   -- File: Open project
  return
end

if installed and just_installed then
  msg("Open Pro Tools Session is installed. Restart REAPER to start using it.")
  return
end

-- (Yes installs, then Daniel's donation page opens. No, or closing the window: nothing)
local a = reaper.ShowMessageBox("Open Pro Tools Session is a REAPER extension by Daniel Kharrat. It " ..
  "opens Pro Tools sessions (.ptx) and converts them into REAPER (.rpp) projects. The Pro Tools " ..
  "session file is never changed.\n\n" ..
  "You can install this automatically, below. Daniel's donation page will open in your browser once it's installed. " ..
  "Please consider supporting Daniel with a donation for his work!\n\n" ..
  "YES: Install it now.\n\n" ..
  "NO: Don't install it yet.", "Install the Open Pro Tools Session feature?", 4)
if a ~= 6 then return end

if not reaper.file_exists(LIB) then
  msg("Part of ReaTooled is missing, so Open Pro Tools Session can't be installed. Run \"Update ReaTooled\" and try again.")
  return
end
local ok, deps = pcall(dofile, LIB)
if not ok or type(deps) ~= "table" or not deps.install then
  msg("ReaTooled couldn't start the installation:\n\n" .. tostring(deps))
  return
end

deps.install({
  list = LIST,
  on_done = function(report)
    if has_file("reaper_daniel_open_protools_session") then
      reaper.SetExtState(NS, JUST_INSTALLED, "1", false)
      open_url(DONATE_URL)
      msg("Open Pro Tools Session is installed. Restart REAPER to start using it.")
    else
      msg("Open Pro Tools Session couldn't be installed. Check your internet connection and try again.")
    end
  end,
})

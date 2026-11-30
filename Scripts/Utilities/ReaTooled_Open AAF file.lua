--[[
-- @description ReaTooled - Open AAF file
-- @version 1.0
-- @author Brendan Baker
-- @link https://brendanpatrickbaker.com/reatooled/
-- @about
--   # Open an AAF file (.aaf) in REAPER
--   Uses reAAF, a free extension by smandrap (https://github.com/smandrap/reAAF). ReaTooled
--   doesn't include it: the first time, this offers to install it from smandrap's own ReaPack
--   repository, so ReaPack keeps it up to date. Once it's installed, this opens REAPER's
--   "Open project" window, where AAF files can be chosen (dragging an .aaf onto REAPER works too).
-- @changelog
--   v1.0 First version: Yes installs it, then smandrap's donation page opens
--]]

local TITLE = "Open AAF File"
local DONATE_URL = "https://www.paypal.com/paypalme/smandrap"
local RES = reaper.GetResourcePath():gsub("\\", "/")
local LIB = RES .. "/Scripts/ReaTooled/Startup/ReaTooled_Dependencies lib.lua"
local NS = "ReaTooled"
local JUST_INSTALLED = "AAFImporterInstalled"   -- (this session only: it loads when REAPER restarts)

local LIST = {
  { url = "https://raw.githubusercontent.com/smandrap/reAAF/refs/heads/main/index.xml#p=Extensions/reAAF.ext",
    quick_file = "reaper_reAAF" },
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

local installed = has_file("reaper_reAAF")
local just_installed = reaper.GetExtState(NS, JUST_INSTALLED) == "1"

-- Installed and loaded: straight to REAPER's "Open project" window
if installed and not just_installed then
  reaper.Main_OnCommand(40025, 0)   -- File: Open project
  return
end

if installed and just_installed then
  msg("reAAF is installed. Restart REAPER to start using it.")
  return
end

-- (Yes installs, then smandrap's donation page opens. No, or closing the window: nothing)
local a = reaper.ShowMessageBox("reAAF is a REAPER extension by smandrap. It opens AAF files (.aaf) " ..
  "from editors like Premiere, Media Composer and Pro Tools and converts them into REAPER (.rpp) " ..
  "projects. The AAF file is never changed.\n\n" ..
  "You can install this automatically, below. smandrap's donation page will open in your browser once it's installed. Please consider supporting smandrap with a " ..
  "donation for their work!\n\n" ..
  "YES: Install it now.\n\n" ..
  "NO: Don't install it now.", "Install the AAF Import feature?", 4)
if a ~= 6 then return end

if not reaper.file_exists(LIB) then
  msg("Part of ReaTooled is missing, so reAAF can't be installed. Run \"Update ReaTooled\" and try again.")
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
    if has_file("reaper_reAAF") then
      reaper.SetExtState(NS, JUST_INSTALLED, "1", false)
      open_url(DONATE_URL)
      msg("reAAF is installed. Restart REAPER to start using it.")
    else
      msg("reAAF couldn't be installed. Check your internet connection and try again.")
    end
  end,
})

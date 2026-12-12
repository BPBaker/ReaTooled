--[[
-- @description ReaTooled - Open AAF file
-- @version 1.1
-- @author Brendan Baker
-- @link https://brendanpatrickbaker.com/reatooled/
-- @about
--   # Open an AAF file (.aaf) in REAPER
--   Uses reAAF, a free extension by smandrap (https://github.com/smandrap/reAAF). ReaTooled
--   doesn't include it: the first time, this offers to install it from smandrap's own ReaPack
--   repository, so ReaPack keeps it up to date. Once it's installed, this opens REAPER's
--   "Open project" window, where AAF files can be chosen (dragging an .aaf onto REAPER works too).
-- @changelog
--   v1.1 Works without ReaTooled too (only ReaPack needed): it adds smandrap's repository and
--        opens ReaPack's package browser on it, to install from there
--   v1.1 After installing: "Restart REAPER now?" Yes quits REAPER (it asks about unsaved work
--        first) and opens it again; No: restart it yourself later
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

-- ReaTooled's installer (Dependencies lib): nil if it isn't installed (this script works without
-- ReaTooled: see install_with_reapack), nil and a message if it can't be loaded
local function load_deps()
  if not reaper.file_exists(LIB) then return nil end
  local ok, deps = pcall(dofile, LIB)
  if not ok or type(deps) ~= "table" or not deps.install then
    msg("ReaTooled couldn't start the installation:\n\n" .. tostring(deps))
    return false
  end
  return deps
end

-- Without ReaTooled: ReaPack's own package browser. ReaPack can only add a whole repository, so
-- it's added with "install new packages" off (nothing installs by itself), and the browser opens
-- on the package to install. (A repository you already have is left as it is)
local REPO_NAME = "reAAF"
local REPO_URL = "https://raw.githubusercontent.com/smandrap/reAAF/refs/heads/main/index.xml"
local function install_with_reapack()
  if not (reaper.ReaPack_AddSetRepository and reaper.ReaPack_BrowsePackages) then
    msg("reAAF is installed with ReaPack, which isn't installed in this REAPER. Get it at https://reapack.com, then try again.")
    return
  end
  local have = false
  local ini = io.open(RES .. "/reapack.ini", "r")
  if ini then
    local text = ini:read("*a"); ini:close()
    local key = REPO_URL:match("githubusercontent%.com/([^/]+/[^/]+)") or REPO_URL
    for line in text:gmatch("[^\r\n]+") do
      if line:match("^remote%d+=") and line:find(key, 1, true) then have = true end
    end
  end
  if not have then
    local ok, err = reaper.ReaPack_AddSetRepository(REPO_NAME, REPO_URL, true, 0)
    if not ok then
      msg("ReaPack couldn't add smandrap's repository:\n\n" .. tostring(err))
      return
    end
    reaper.ReaPack_ProcessQueue(true)
  end
  msg("ReaPack's package browser opens next, showing reAAF.\n\n" ..
    "Right-click reAAF, choose Install, then click Apply.\n\n" ..
    "Then restart REAPER to start using it. smandrap's donation page opens in your browser too: please consider supporting their work!")
  reaper.ReaPack_BrowsePackages("reAAF")
  open_url(DONATE_URL)
end

-- Restart now? Yes: REAPER quits (asking about unsaved work first) and opens again. No: later
local function offer_restart(deps)
  local a = reaper.ShowMessageBox("reAAF is installed. REAPER needs to restart to start using it.\n\n" ..
    "YES: Restart REAPER now (if you have unsaved work, REAPER asks first).\n\n" ..
    "NO: Restart REAPER yourself later.", "Restart REAPER now?", 4)
  if a ~= 6 then return end
  local started = deps and deps.restart_reaper and deps.restart_reaper(function()
    msg("REAPER didn't quit, so it wasn't restarted. Restart it yourself to start using reAAF.")
  end)
  if not started then
    msg("REAPER couldn't be restarted automatically. Quit REAPER and open it again to start using reAAF.")
  end
end

-- Installed and loaded: straight to REAPER's "Open project" window
if installed and not just_installed then
  reaper.Main_OnCommand(40025, 0)   -- File: Open project
  return
end

if installed and just_installed then
  -- (the installer has the restart; if it can't be loaded, Yes says to restart by hand)
  local ok, deps = pcall(dofile, LIB)
  offer_restart(ok and type(deps) == "table" and deps or nil)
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

local deps = load_deps()
if deps == false then return end
if not deps then install_with_reapack() return end

deps.install({
  list = LIST,
  on_done = function(report)
    if has_file("reaper_reAAF") then
      reaper.SetExtState(NS, JUST_INSTALLED, "1", false)
      open_url(DONATE_URL)
      offer_restart(deps)
    else
      msg("reAAF couldn't be installed. Check your internet connection and try again.")
    end
  end,
})

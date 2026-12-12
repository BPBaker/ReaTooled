--[[
-- @description ReaTooled - Open Pro Tools session
-- @version 1.2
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
--   v1.2 Without ReaTooled: ReaPack's package browser shows just Daniel's two packages (the
--        extension and its plug-in placeholder), not all of his repository
--   v1.1 Works without ReaTooled too (only ReaPack needed): it adds Daniel's repository and
--        opens ReaPack's package browser on it, to install from there
--   v1.1 After installing: "Restart REAPER now?" Yes quits REAPER (it asks about unsaved work
--        first) and opens it again; No: restart it yourself later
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
local REPO_NAME = "Daniel Kharrat"
local REPO_URL = "https://raw.githubusercontent.com/Daniel-Kharrat/Protools-Reaper/master/index.xml"
local function install_with_reapack()
  if not (reaper.ReaPack_AddSetRepository and reaper.ReaPack_BrowsePackages) then
    msg("Open Pro Tools Session is installed with ReaPack, which isn't installed in this REAPER. Get it at https://reapack.com, then try again.")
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
      msg("ReaPack couldn't add Daniel's repository:\n\n" .. tostring(err))
      return
    end
    reaper.ReaPack_ProcessQueue(true)
  end
  msg("ReaPack's package browser opens next, showing Open Pro Tools Session and its plug-in placeholder.\n\n" ..
    "Right-click \"Open Pro Tools session\" and \"Pro Tools plug-in placeholder\" (the JSFX that keeps plug-in slots), choose Install, then click Apply.\n\n" ..
    "Then restart REAPER to start using it. Daniel's donation page opens in your browser too: please consider supporting his work!")
  -- (ReaPack's filter: just these two of Daniel's packages)
  reaper.ReaPack_BrowsePackages("( Daniel_Open Pro Tools session ) OR ( Daniel_Pro Tools plug-in placeholder )")
  open_url(DONATE_URL)
end

-- Restart now? Yes: REAPER quits (asking about unsaved work first) and opens again. No: later
local function offer_restart(deps)
  local a = reaper.ShowMessageBox("Open Pro Tools Session is installed. REAPER needs to restart to start using it.\n\n" ..
    "YES: Restart REAPER now (if you have unsaved work, REAPER asks first).\n\n" ..
    "NO: Restart REAPER yourself later.", "Restart REAPER now?", 4)
  if a ~= 6 then return end
  local started = deps and deps.restart_reaper and deps.restart_reaper(function()
    msg("REAPER didn't quit, so it wasn't restarted. Restart it yourself to start using Open Pro Tools Session.")
  end)
  if not started then
    msg("REAPER couldn't be restarted automatically. Quit REAPER and open it again to start using Open Pro Tools Session.")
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

-- (Yes installs, then Daniel's donation page opens. No, or closing the window: nothing)
local a = reaper.ShowMessageBox("Open Pro Tools Session is a REAPER extension by Daniel Kharrat. It " ..
  "opens Pro Tools sessions (.ptx) and converts them into REAPER (.rpp) projects. The Pro Tools " ..
  "session file is never changed.\n\n" ..
  "You can install this automatically, below. Daniel's donation page will open in your browser once it's installed. " ..
  "Please consider supporting Daniel with a donation for his work!\n\n" ..
  "YES: Install it now.\n\n" ..
  "NO: Don't install it yet.", "Install the Open Pro Tools Session feature?", 4)
if a ~= 6 then return end

local deps = load_deps()
if deps == false then return end
if not deps then install_with_reapack() return end

deps.install({
  list = LIST,
  on_done = function(report)
    if has_file("reaper_daniel_open_protools_session") then
      reaper.SetExtState(NS, JUST_INSTALLED, "1", false)
      open_url(DONATE_URL)
      offer_restart(deps)
    else
      msg("Open Pro Tools Session couldn't be installed. Check your internet connection and try again.")
    end
  end,
})

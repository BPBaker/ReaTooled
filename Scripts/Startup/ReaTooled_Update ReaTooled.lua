--[[
-- @description ReaTooled - Update ReaTooled
-- @version 1.0.12
-- @author Brendan Baker
-- @link https://brendanpatrickbaker.com/reatooled/
-- @about
    # Updates ReaTooled in one step
    Checks GitHub for the newest ReaTooled release. If there is one, ReaPack downloads
    it, then "Set up ReaTooled" applies it in update mode: your own shortcuts, toolbar
    changes and settings are kept, shortcut clashes are asked about, your window layout
    and screensets are left alone, and everything is backed up first. REAPER restarts
    at the end.
    Also run by ReaTooled's startup once a day (quietly): if a newer release is out, it
    asks whether to update now.
    CHANGELOG
    v1.0.12 "Up to date" also names the release ("ReaTooled 3.08 is up to date (v3.2026...)"),
            from the ReaTooled Shortcuts button label in the installed configuration
    v1.0.11 ReaTooled not set up (never, or removed with Uninstall or a restore to "Before ReaTooled"):
            "Check for updates" opens Set up instead, which asks "Set up ReaTooled vX now?"; the
            background checks say nothing
    v1.0.10 The question is the window's title ("Update ReaTooled to v3.07?"), not repeated in the text
            on macOS. "Update now?" is a plain Yes/No. After No, it offers what's new (in the browser),
            then asks again
    v1.0.9 Windows: the update check works behind antivirus that scans secure web traffic
           (curl --ssl-no-revoke)
    v1.0.8 Windows: the daily check no longer flashes two black curl windows. REAPER's "don't
           wait" mode shows the command's window there, so both checks are started together by
           one hidden cmd ("start /B", waited for at most 2 seconds)
    v1.0.7 A test REAPER whose ReaTooled repository points at the dev branch checks and
           updates from dev (no GitHub Releases there); everyone else as before (main)
    v1.0.6 When an update is offered, Cancel opens what's new (whatsnew.txt on GitHub) in your
           browser first, then asks again
    v1.0.5 No longer asks you to close ReaPack's window: the update carries on by itself
    v1.0.4 Checks the newest release on GitHub's Releases page as well as the repository
           (whichever is newer counts). Each check adds one to that release's download
           count, which is how ReaTooled counts how many people use it; nothing about you
           is sent. Turn the daily check off with ExtState ReaTooled/UpdateCheck = "off"
    v1.0.3 ReaTooled's startup also runs it on every start without going online
           (REATOOLED_UPDATE_CHECK = "local"): if ReaPack has downloaded a newer ReaTooled
           that hasn't been applied, it asks whether to apply it. Answering No there isn't
           asked again for that version until the daily check. Applying a downloaded update
           also waits until ReaPack has finished
    v1.0.2 Waits until ReaPack has completely finished (its windows closed) before Set up
           applies the update. Starting it while ReaPack was still installing crashed
           REAPER on Windows.
    v1.0.1 curl is called by its full path, without quotes around the web address (on macOS
           REAPER passed the quotes on to curl, so the check always failed); the message
           says why when it fails
    v1.0 Initial version
--]]

local TITLE       = "Update ReaTooled"
local VERSION_URL = "https://raw.githubusercontent.com/BPBaker/ReaTooled/main/Data/ReaTooled/Config/version.txt"
-- (the newest GitHub Release's copy: each download is counted, so the release's download
-- count shows roughly how many installs check each day. No other information is sent)
local RELEASE_URL = "https://github.com/BPBaker/ReaTooled/releases/latest/download/version.txt"
local REPO_NAME   = "ReaTooled"
local REPO_URL    = "https://raw.githubusercontent.com/BPBaker/ReaTooled/main/index.xml"
-- A test REAPER pointed at the dev branch (ReaPack's "ReaTooled" repository at .../dev/index.xml)
-- checks and updates from dev. Dev builds make no GitHub Release, so both checks read dev's file
local ON_DEV = false
do
  local ok, url = false, nil
  if reaper.ReaPack_GetRepositoryInfo then ok, url = reaper.ReaPack_GetRepositoryInfo(REPO_NAME) end
  if ok and type(url) == "string" and url:find("/BPBaker/ReaTooled/dev/", 1, true) then
    ON_DEV      = true
    REPO_URL    = url
    VERSION_URL = (VERSION_URL:gsub("/main/", "/dev/"))
    RELEASE_URL = VERSION_URL
    TITLE       = TITLE .. " (dev)"
  end
end
local SYNC_WAIT   = 300   -- seconds to wait for ReaPack's download

local RES     = reaper.GetResourcePath():gsub("\\", "/")
local CONFIG  = RES .. "/Data/ReaTooled/Config"
local BACKUPS = RES .. "/Data/ReaTooled/Backups"
local SETUP   = RES .. "/Scripts/ReaTooled/Startup/ReaTooled_Set up ReaTooled.lua"
local IS_WIN  = reaper.GetOS():match("Win") ~= nil

-- Started by ReaTooled's startup (once a day): quiet unless there's an update
local LOCAL_ONLY = _G.REATOOLED_UPDATE_CHECK == "local"   -- (every start: no internet, only a downloaded update)
local QUIET = _G.REATOOLED_UPDATE_CHECK == true or LOCAL_ONLY
_G.REATOOLED_UPDATE_CHECK = nil

local function msg(text, buttons) return reaper.ShowMessageBox(text, TITLE, buttons or 0) end

-- The installed release's name ("3.08"), from the ReaTooled Shortcuts button label in the installed
-- configuration ("ReaTooled Shortcuts v3.08"); nil if it isn't there
local function release_name()
  local f = io.open(RES .. "/Data/ReaTooled/Config/menus.ini", "r")
  if not f then return nil end
  local text = f:read("*a"); f:close()
  return text:match("_RS7e9fb26fe2faa9088b9d1aadabdbdfc97d417337%s+ReaTooled Shortcuts v([%d%.]+)")
end
-- A question window: the question is its title (bold on macOS, so not repeated in the text there;
-- on Windows and Linux the title is only in the title bar, so it's the text's first line too)
local IS_MAC_OS = reaper.GetOS():find("OSX") ~= nil or reaper.GetOS():find("mac") ~= nil
local function ask(question, body, buttons)
  return reaper.ShowMessageBox(IS_MAC_OS and body or (question .. "\n\n" .. body), question, buttons)
end

local function read_file(path)
  local f = io.open(path, "rb")
  if not f then return nil end
  local d = f:read("*all")
  f:close()
  return d
end

local function parts(v)
  local t = {}
  for n in (v or ""):gmatch("%d+") do t[#t + 1] = tonumber(n) end
  return t
end
local function newer(a, b)   -- is version a newer than b?
  local x, y = parts(a), parts(b)
  for i = 1, math.max(#x, #y) do
    local p, q = x[i] or 0, y[i] or 0
    if p ~= q then return p > q end
  end
  return false
end

-- The release ReaPack has downloaded (the configuration package)
local function downloaded()
  return (read_file(CONFIG .. "/version.txt") or ""):match("[%d%.]+")
end

-- The release last applied (the newest setup/update record)
local function applied()
  local best_key, best_ver
  reaper.EnumerateSubdirectories(BACKUPS, -1)
  local i = 0
  while true do
    local d = reaper.EnumerateSubdirectories(BACKUPS, i)
    if not d then break end
    local rec = read_file(BACKUPS .. "/" .. d .. "/applied/record.txt")
    if rec then
      local key = (d == "Before ReaTooled") and "0000" or d
      if not best_key or key > best_key then best_key, best_ver = key, rec:match("\nConfig ([%d%.]+)") end
    end
    i = i + 1
  end
  return best_ver
end

-- curl ships with macOS and Windows 10/11 (and nearly every Linux)
-- (REAPER passes quotes on to the program on macOS/Linux, so nothing is quoted there:
-- the address has no spaces, and the temporary file's path is checked for them)
-- (Windows: --ssl-no-revoke - Windows' curl checks whether the site's certificate was revoked,
-- and that check fails behind antivirus that scans secure web traffic and on some networks)
local CURL = IS_WIN and "curl.exe --ssl-no-revoke" or (reaper.file_exists("/usr/bin/curl") and "/usr/bin/curl" or "curl")
local function q(s) return IS_WIN and ('"' .. s .. '"') or s end
local function curl_cmd(url)
  return CURL .. " -sfL -m 10 " .. q(url)
end
local function newest(a, b)
  if not a then return b end
  if not b then return a end
  return newer(b, a) and b or a
end
local last_error = nil
local function parse_remote(out)
  -- ExecProcess: the exit code, a newline, then the output
  local code, body = (out or ""):match("^(%-?%d+)\n(.*)$")
  if code ~= "0" then
    last_error = out and ("curl said: " .. (out:gsub("\n", " "):sub(1, 120))) or "curl couldn't be started"
    return nil
  end
  return (body or ""):match("^%s*(%d+%.[%d%.]+)%s*$")
end

------------------------------------------------------------
-- Applying: Set up ReaTooled in update mode
------------------------------------------------------------

local function apply_update()
  if not reaper.file_exists(SETUP) then
    msg("\"Set up ReaTooled\" is missing, so the update can't be applied.\n\n" .. SETUP)
    return
  end
  _G.REATOOLED_UPDATE = "confirmed"   -- (asked already: Set up skips its own first question)
  local ok, err = pcall(dofile, SETUP)
  _G.REATOOLED_UPDATE = nil
  if not ok then msg("The update couldn't be applied:\n\n" .. tostring(err)) end
end

-- Is a ReaPack window still open (its progress, or its report when it's done)?
local function reapack_busy()
  if not reaper.JS_Window_ListFind then return false end
  local main = reaper.GetMainHwnd()
  local n, list = reaper.JS_Window_ListFind("ReaPack", false)
  for addr in ((list or "") .. ","):gmatch("(.-),") do
    local h = addr ~= "" and reaper.JS_Window_HandleFromAddress(addr)
    if h and reaper.JS_Window_IsVisible(h) and (reaper.JS_Window_GetTitle(h) or ""):find("^ReaPack") then
      local c, i = h, 0
      while c and i < 50 do
        if c == main then return true end
        c = reaper.JS_Window_GetParent(c); i = i + 1
      end
    end
  end
  return false
end

-- Applies once ReaPack has completely finished (a synchronize at startup may still be
-- installing other files, and starting Set up while it was busy crashed REAPER on Windows)
local function apply_when_reapack_done()
  local t0, told = reaper.time_precise(), false
  local function wait()
    local busy = reapack_busy()
    if (busy or reaper.time_precise() - t0 < 2) and reaper.time_precise() - t0 < SYNC_WAIT then
      if busy and not told and reaper.time_precise() - t0 > 4 then
        told = true
        msg("ReaPack is still finishing. The update will be applied by itself as soon as it's done: " ..
            "if ReaPack shows a message, just click OK.")
      end
      reaper.defer(wait)
      return
    end
    apply_update()
  end
  reaper.defer(wait)
end

-- ReaPack downloads the new release; once its configuration has arrived, it's applied
local function download_then_apply(remote)
  if not reaper.APIExists("ReaPack_AddSetRepository") then
    msg("ReaPack isn't installed, so the update can't be downloaded.")
    return
  end
  -- (the ReaTooled repository on, installing everything in it)
  reaper.ReaPack_AddSetRepository(REPO_NAME, REPO_URL, true, 1, "")
  local sync = reaper.NamedCommandLookup("_REAPACK_SYNC")
  if sync == 0 then msg("ReaPack's \"Synchronize packages\" wasn't found.") return end
  reaper.Main_OnCommand(sync, 0)
  local start = reaper.time_precise()
  local arrived, told = nil, false
  local function wait()
    local have = downloaded()
    if have and not newer(remote, have) then
      -- downloaded: Set up starts once ReaPack has completely finished (it may still be
      -- installing other files, and Set up uses ReaPack too)
      arrived = arrived or reaper.time_precise()
      local settle = reaper.time_precise() - arrived > 2
      if settle and not reapack_busy() then
        reaper.defer(apply_update)
        return
      end
      if settle and not told and reaper.time_precise() - arrived > 4 then
        told = true
        msg("ReaTooled v" .. remote .. " has been downloaded.\n\n" ..
            "ReaPack is still finishing. The update will be applied by itself as soon as it's done: " ..
            "if ReaPack shows a message, just click OK.")
      end
      reaper.defer(wait)
      return
    end
    if reaper.time_precise() - start > SYNC_WAIT then
      msg("ReaPack hasn't finished downloading ReaTooled v" .. remote .. " yet.\n\n" ..
          "When it's done, run \"Update ReaTooled\" again to apply it.")
      return
    end
    reaper.defer(wait)
  end
  reaper.defer(wait)
end

------------------------------------------------------------
-- Deciding
------------------------------------------------------------

-- The release notes, in the browser
local WHATSNEW_URL = "https://github.com/BPBaker/ReaTooled/blob/" .. (ON_DEV and "dev" or "main") .. "/whatsnew.txt"
local function open_url(url)
  if reaper.CF_ShellExecute then reaper.CF_ShellExecute(url) return end
  if IS_WIN then os.execute('start "" "' .. url .. '"')
  elseif reaper.GetOS():find("OSX") or reaper.GetOS():find("mac") then os.execute('open "' .. url .. '"')
  else os.execute('xdg-open "' .. url .. '" >/dev/null 2>&1 &') end
end

-- Update now? Yes / No. After No: read what's new first? (then asked again)
local function ask_update(version, text)
  local q = "Update ReaTooled to v" .. version .. "?"
  if ask(q, text, 4) == 6 then return true end
  if ask("Read what's new in v" .. version .. " first?", "It opens in your browser.\n\n" ..
         "No: not now. ReaTooled asks again another day.", 4) ~= 6 then return false end
  open_url(WHATSNEW_URL)
  return ask(q, text, 4) == 6
end

local function decide(remote)
  local have, done = downloaded(), applied()
  -- Not set up (Restore and Uninstall clear SetupVersion): nothing to update; Set up asks instead
  if not (done and reaper.HasExtState("ReaTooled", "SetupVersion")) then
    if QUIET then return end
    if not reaper.file_exists(SETUP) then
      msg("ReaTooled isn't set up, and \"Set up ReaTooled\" is missing.\n\n" .. SETUP)
      return
    end
    local ok, err = pcall(dofile, SETUP)
    if not ok then msg("Set up ReaTooled couldn't start:\n\n" .. tostring(err)) end
    return
  end
  local current = done or have or "?"
  if remote and newer(remote, have or "0") then
    local yes = ask_update(remote, "ReaTooled v" .. remote .. " is available (you have v" .. current .. "). " ..
      "It's downloaded, your settings are backed up, your own changes and window layout are kept, " ..
      "and REAPER restarts at the end.")
    if yes then download_then_apply(remote) end
  elseif have and done and newer(have, done) then
    -- downloaded already (ReaPack synced) but not applied yet
    -- (at an ordinary start, a version the user said No to waits for the daily check)
    if LOCAL_ONLY and reaper.GetExtState("ReaTooled", "UpdateDeclined") == have then return end
    local yes = ask_update(have, "ReaTooled v" .. have .. " has been downloaded but isn't applied yet (you have v" .. done .. "). " ..
      "Your settings are backed up, your own changes and window layout are kept, and REAPER " ..
      "restarts at the end.")
    if yes then apply_when_reapack_done() else reaper.SetExtState("ReaTooled", "UpdateDeclined", have, true) end
  elseif not QUIET then
    if remote then
      local name = release_name()
      msg("ReaTooled " .. (name and (name .. " ") or "") .. "is up to date (v" .. current .. ").")
    else
      msg("Couldn't reach GitHub to check for a newer ReaTooled (no internet connection?).\n\n" ..
          "You have v" .. current .. "." .. (last_error and ("\n\n(" .. last_error .. ")") or ""))
    end
  end
end

if LOCAL_ONLY then
  decide(nil)
elseif QUIET then
  -- In the background: curl runs without REAPER waiting; its answers are read when they're done
  local dir = (os.getenv(IS_WIN and "TEMP" or "TMPDIR") or "/tmp"):gsub("\\", "/"):gsub("/$", "")
  if not IS_WIN and dir:find(" ") then dir = "/tmp" end
  local checks = {
    { url = RELEASE_URL, tmp = dir .. "/reatooled_latest_release.txt" },
    { url = VERSION_URL, tmp = dir .. "/reatooled_latest_version.txt" },
  }
  local win = {}
  for _, c in ipairs(checks) do
    os.remove(c.tmp)
    local cmd = CURL .. " -sfL -m 10 -o " .. q(c.tmp) .. " " .. q(c.url)
    if IS_WIN then win[#win + 1] = 'start "" /B ' .. cmd .. " >NUL 2>NUL"
    else reaper.ExecProcess(cmd, -1) end
  end
  -- (Windows: ExecProcess without waiting opens a visible window; waiting runs it hidden, and
  -- cmd returns as soon as it has started them)
  if #win > 0 then reaper.ExecProcess("cmd.exe /C " .. table.concat(win, " & "), 2000) end
  local start = reaper.time_precise()
  local function poll()
    local waiting, best, answered = false, nil, false
    for _, c in ipairs(checks) do
      if not c.done then
        local text = read_file(c.tmp)
        -- (the same twice in a row: curl has finished writing it)
        local v = text and text == c.last and text:match("^%s*(%d+%.[%d%.]+)%s*$")
        c.last = text
        if v then c.done, c.version = true, v; os.remove(c.tmp) end
      end
      if c.done then answered = true; best = newest(best, c.version) else waiting = true end
    end
    local t = reaper.time_precise() - start
    -- (both answered; or one has, and the other is slow or failed; or no answer at all)
    if not waiting or (answered and t > 8) or t > 20 then
      for _, c in ipairs(checks) do os.remove(c.tmp) end
      decide(best)   -- (nil: only a downloaded-but-not-applied update is mentioned)
    else
      reaper.defer(poll)
    end
  end
  reaper.defer(poll)
else
  local from_release = parse_remote(reaper.ExecProcess(curl_cmd(RELEASE_URL), 15000))
  local err = last_error
  local from_repo = parse_remote(reaper.ExecProcess(curl_cmd(VERSION_URL), 15000))
  if from_repo then last_error = nil elseif from_release then last_error = nil else last_error = last_error or err end
  decide(newest(from_release, from_repo))
end

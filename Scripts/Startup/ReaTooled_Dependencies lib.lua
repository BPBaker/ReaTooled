--[[
-- @description ReaTooled - Dependencies library
-- @version 1.8.9
-- @author Brendan Baker
-- @noindex
-- @changelog
--   v1.8.9 macOS: the restart helper runs in its own process group ("set -m"), so it isn't ended
--          along with REAPER on newer macOS
--   v1.8.8 M.restart_reaper(): quits REAPER (it asks about unsaved work first) and opens the same
--          copy again, with a small helper that waits for it to quit (found the way Set up's helper
--          finds it). If REAPER doesn't quit, the helper stops and nothing reopens
--   v1.8.7 Windows: downloads no longer fail as "no connection" behind antivirus that scans
--          secure web traffic (curl --ssl-no-revoke), and a secure-connection error isn't taken
--          for a missing internet connection: only "not found", "couldn't connect" and "timed
--          out" are
--   v1.8.6 Windows: the background downloads no longer open a black curl window each. REAPER's
--          "don't wait" mode shows the command's window there, so they're started together by
--          one hidden "cmd /C start /B ..." (waited for at most 2 seconds)
--   v1.8.5 Fixed: after an interrupted install, running again still didn't install ReaTooled until
--          you synchronized ReaPack by hand. ReaPack only synchronizes a repository whose address
--          changes (1.8.4's switching "install new packages" off and on wasn't enough), so an
--          already-added ReaTooled repository is now pointed at its own address with "?sync=..."
--          added for this run (GitHub ignores it), then put back. The log shows ReaPack's windows
--          without every percentage step
--   v1.8.4 Fixed: after an interrupted install, running again did nothing (and waited minutes):
--          the ReaTooled repository was already added with the same settings, so ReaPack had
--          nothing to do. Its "install new packages" setting is now switched off and on, so ReaPack
--          always synchronizes it. The wait no longer ends while ReaPack is still downloading: it
--          ends 2 seconds after ReaPack's report appears (it shows only at the end), or after 20 quiet seconds.
--          ReaPack's open windows are written to the log as they change
--   v1.8.3 No connection: says so within seconds instead of minutes. A download that can't reach
--          its site (or stalls for 10 seconds) stops the install before ReaPack is started
--          (report.offline, with the sites in report.offline_sites); M.unreachable_text(report)
--          then needs no second check. Once ReaPack has run and gone quiet for a few seconds, the
--          wait ends, instead of waiting out the full time limit for files that won't come
--   v1.8.2 The repositories' indexes download in the background, all at once, instead of one
--          after another while REAPER waits: REAPER no longer freezes (beach ball) while they
--          download, or for minutes when the connection drops. A download that fails stops
--          being waited for straight away; at most about 100 seconds in all
--   v1.8.1 Fixed: an install interrupted by a restart (or a lost connection) could leave
--          repositories pointing at ReaTooled's trimmed copies with "install new packages" on,
--          and a later run then took that copy for the repository's own address. ReaPack could
--          then install every package in those repositories. The list of repositories to put
--          back is now kept in a file (Data/ReaTooled/Install/pending.txt; REAPER kept only its
--          first line), a trimmed copy is never recorded as a repository's address (its real
--          address is used, with "install new packages" off), and anything left pointing at a
--          trimmed copy is put back the next time this runs
--   v1.8 Extensions already installed are left alone: SWS, js_ReaScriptAPI and ReaImGui that are
--        running and new enough (see min in LIST) aren't downloaded again. ReaPack only takes
--        over the exact copies the ReaTooled package brought (Data/ReaTooled/bundled_extensions.txt),
--        so it keeps them updated; a copy someone had already is theirs. One that's too old is
--        updated. If taking over a bundled copy fails (no connection), that's not a failure: the
--        copy keeps working (it's in the log only). M.unreachable(): which of GitHub and Codeberg
--        this computer can't reach, for a plain message when downloads fail
--   v1.7.2 reAAF isn't installed by default any more ("Open AAF session" offers it). Anyone who has
--          it keeps it, and ReaPack keeps it up to date
--   v1.7.1 Daniel Kharrat's extension isn't installed by default any more ("Open Pro Tools session"
--          offers it instead). An entry can still be found by quick_path
--   v1.7 (dev, 3.06 trial) Daniel Kharrat's "Open Pro Tools session" extension and its plug-in
--        placeholder JSFX, marked provisional. An entry can be found by quick_path (any file)
--   v1.6.1 Back to 1.5: ReaPack's transaction report isn't hidden any more (1.6, a test build, hid
--          it, which on macOS left REAPER stuck behind the invisible window)
--   v1.5 Installs fewer scripts by other developers: ReaTooled has its own scripts for these now
--   v1.4 Installs fewer scripts by other developers: ReaTooled has its own scripts for these now
-- @about
--   Installs the other developers' extensions and scripts ReaTooled uses (SWS, js_ReaScriptAPI,
--   ReaImGui and a few scripts), through ReaPack, so ReaPack records them and keeps them
--   up to date like anything else installed with it. Used by "ReaTooled_Install.lua" (the
--   ReaTooled package) and "Set up ReaTooled" (a ReaPack install).
--
--   ReaPack can't be asked to install one package; it installs everything new in a repository
--   when "install new packages" is on for it. So, for each repository that has something
--   missing, this:
--     1. writes a trimmed copy of the repository's real index: the missing packages, plus
--        everything already installed from that repository (so ReaPack doesn't call them
--        obsolete and offer to uninstall them)
--     2. points the repository at that copy with "install new packages" on (ReaPack then
--        synchronizes just that repository)
--     3. waits until ReaPack has recorded the new files
--     4. once ReaPack has finished, points the repository back at its real address with its own
--        settings (a repository it added: installs nothing new by itself), and puts the real
--        index in ReaPack's cache in place of the trimmed one (never deleted: ReaPack crashes
--        REAPER if its package browser refreshes from a cached index that isn't there)
--   Extensions already on disk that ReaPack doesn't record: the copies the ReaTooled package
--   brought are installed over by ReaPack, so it records and updates them (if that download
--   fails, the bundled copy keeps working). Anyone else's copy (SWS from its own installer, say)
--   is left alone when it's running and at least the version in LIST's min; an older one is
--   updated. A file another ReaPack package owns is left alone.
--   Its working files (the downloaded indexes, the trimmed copies) are deleted when it's done;
--   only Data/ReaTooled/Install/install_log.txt (the package installer's log) stays.
--   If REAPER quits or crashes in between, step 4 is done the next time this library runs.
--   ReaPack_ProcessQueue is called once, to start the install, and never right after one: ReaPack
--   crashes REAPER if it's called again while an install is winding down.
--   Needs ReaPack, and curl (part of macOS, Windows 10/11 and nearly every Linux).
--]]

local M = {}

-- What ReaTooled uses from other developers (the same as reaboot-recipe.json; the release build
-- stops if the two differ). quick: an API function the extension adds, to see it's loaded;
-- quick_file: the start of its file name in UserPlugins (an extension without an API);
-- quick_script: one of its script files, when none is named like the package.
-- quick_path: a file it installs (relative to the resource folder), e.g. for a JSFX.
-- min: the oldest version ReaTooled's scripts work with (an extension that's running and at
-- least this is left alone; see VERSION_OF for how each one's version is read).
-- provisional = true: being tried on dev only. A release build (main) won't run while any
-- entry is provisional: decide, then remove the mark or the entry.
M.LIST = {
  { url = "https://github.com/ReaTeam/Extensions/raw/master/index.xml#p=Extensions/reaper-oss_SWS.ext", quick = "CF_GetSWSVersion", quick_file = "reaper_sws", min = "2.13.0" },
  { url = "https://github.com/ReaTeam/Extensions/raw/master/index.xml#p=API/js_ReaScriptAPI.ext", quick = "JS_ReaScriptAPI_Version", quick_file = "reaper_js_ReaScriptAPI", min = "1.310" },
  { url = "https://github.com/ReaTeam/Extensions/raw/master/index.xml#p=API/reaper_imgui.ext", quick = "ImGui_GetBuiltinPath", quick_file = "reaper_imgui", min = "0.9" },
  { url = "https://github.com/ReaTeam/ReaScripts/raw/master/index.xml#p=Cursor/Place%20play%20cursor%20into%20view%20(when%20playing)%20or%20Center%20edit%20cursor%20(when%20stopped).eel" },
  { url = "https://github.com/ReaTeam/ReaScripts/raw/master/index.xml#p=Items%20Editing/az_Fade%20tool%20(work%20on%20context%20of%20mouse,%20razor%20or%20time%20selection).lua" },
  { url = "https://github.com/ReaTeam/ReaScripts/raw/master/index.xml#p=Items%20Editing/az_Open%20item%20copy%20in%20primary%20external%20editor%20with%20handles.lua" },
  { url = "https://github.com/ReaTeam/ReaScripts/raw/master/index.xml#p=Items%20Editing/rodilab_Duplicate%20items%20or%20tracks%20(depending%20on%20focus%20and%20time%20selection).lua" },
  { url = "https://github.com/ReaTeam/ReaScripts/raw/master/index.xml#p=Various/rodilab_Color%20palette.lua" },
  { url = "https://github.com/ReaTeam/ReaScripts/raw/master/index.xml#p=Items%20Editing/80icio_Perfect%20Timing!%20-%20Audio%20Quantizer.lua" },
  { url = "https://github.com/X-Raym/REAPER-ReaScripts/raw/master/index.xml#p=FX/X-Raym_Set%20selected%20tracks%20FX%20parameter%20value%20from%20last%20focused%20FX%20last%20touch%20parameter.lua" },
  { url = "https://github.com/X-Raym/REAPER-ReaScripts/raw/master/index.xml#p=Items%20Editing/X-Raym_Move%20selected%20items%20to%20end%20of%20previous%20items%20on%20all%20visible%20tracks.lua" },
  { url = "https://github.com/X-Raym/REAPER-ReaScripts/raw/master/index.xml#p=Items%20Editing/X-Raym_Move%20selected%20items%20to%20next%20item%20on%20all%20visible%20tracks.lua" },
  { url = "https://github.com/MichaelPilyavskiy/ReaScripts/raw/master/index.xml#p=FX/mpl_Adjust%20normalized%20last%20touched%20parameter.lua",
    quick_script = "mpl_Add 0.01 to normalized last touched parameter.lua" },   -- (its scripts have other names)
  { url = "https://github.com/MichaelPilyavskiy/ReaScripts/raw/master/index.xml#p=Various/mpl_ImportSessionData.lua" },
  { url = "https://github.com/Odedd/ReaScripts/raw/main/index.xml#p=Various/Project%20Archiver/Odedd_Project%20Archiver.lua" },
  { url = "https://github.com/smandrap/ReaScripts/raw/master/index.xml#p=Tracks/smandrap_Duplicate%20Tracks.lua" },
}

local SEC = "ReaTooled"
local PENDING = "DepsPending"         -- ExtState (1.8 and earlier; only its first line survived a restart)
local WAIT = 240                      -- seconds to wait for ReaPack to install (opts.timeout)
local SETTLE = 2                      -- then seconds for ReaPack to finish (its windows, its cache)
local RES = reaper.GetResourcePath():gsub("\\", "/")
local WORK = RES .. "/Data/ReaTooled/Install"
local PENDING_FILE = WORK .. "/pending.txt"   -- repositories still pointing at a trimmed copy
local IS_WIN = reaper.GetOS():match("Win") ~= nil

M.log = function() end   -- (set by the caller: M.log = function(s) ... end)

------------------------------------------------------------
-- Small helpers
------------------------------------------------------------
local function unurl(s) return (s:gsub("%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end)) end
local function unxml(s)
  return (s:gsub("&lt;", "<"):gsub("&gt;", ">"):gsub("&quot;", '"'):gsub("&apos;", "'"):gsub("&#(%d+);", function(n) return utf8.char(tonumber(n)) end):gsub("&amp;", "&"))
end
local function attr(tag, name)
  local v = tag:match("%s" .. name .. '="([^"]*)"')
  return v and unxml(v) or nil
end
local function read(path)
  local f = io.open(path, "rb"); if not f then return nil end
  local d = f:read("*a"); f:close(); return d
end
local function write(path, data)
  local f = io.open(path, "wb"); if not f then return false end
  f:write(data); f:close(); return true
end
-- A file: link ReaPack accepts (only the characters it allows: spaces and others as %xx)
local function file_url(path)
  local p = path:gsub("\\", "/")
  if not p:match("^/") then p = "/" .. p end   -- (Windows: /C:/...)
  return "file://" .. p:gsub("[^%w%-%._~/:]", function(c) return string.format("%%%02x", c:byte()) end)   -- (lowercase: ReaPack only accepts that)
end
-- The two ways GitHub links can be written for the same index count as the same repository
local function same_url(a, b)
  local function norm(u)
    u = u:lower():gsub("^https?://", ""):gsub("/+$", "")
    local o, r, br, rest = u:match("^github%.com/([^/]+)/([^/]+)/raw/([^/]+)/(.+)$")
    if o then return o .. "/" .. r .. "/" .. br .. "/" .. rest end
    o, r, rest = u:match("^raw%.githubusercontent%.com/([^/]+)/([^/]+)/(.+)$")
    if o then return o .. "/" .. r .. "/" .. rest:gsub("^refs/heads/", "") end
    return u
  end
  return norm(a) == norm(b)
end

------------------------------------------------------------
-- Platforms (as ReaPack names them)
------------------------------------------------------------
local function this_platform()
  local v = reaper.GetAppVersion():lower()
  local os_ = reaper.GetOS()
  if os_:match("^OSX") or os_:match("^macOS") then
    if v:match("arm64") or os_:match("arm64") then return "darwin-arm64", "darwin" end
    return (os_ == "OSX32") and "darwin32" or "darwin64", "darwin"
  elseif os_:match("^Win") then
    if v:match("arm64ec") then return "windows-arm64ec", "windows" end
    return (os_ == "Win32") and "win32" or "win64", "windows"
  else
    if v:match("aarch64") then return "linux-aarch64", "linux" end
    if v:match("armv7") then return "linux-armv7l", "linux" end
    if v:match("i686") then return "linux32", "linux" end
    return "linux64", "linux"
  end
end
M.PLATFORM, M.FAMILY = this_platform()
local function platform_ok(p)
  return p == nil or p == "" or p == "all" or p == M.PLATFORM or p == M.FAMILY
end

------------------------------------------------------------
-- Versions (as ReaPack compares them: numbers and letters in turn; letters = a pre-release)
------------------------------------------------------------
local function vparts(v)
  local t = {}
  for num, word in v:gmatch("(%d*)([^%d]*)") do
    if num ~= "" then t[#t + 1] = tonumber(num) end
    local w = word:gsub("[%.%-_%s]", "")
    if w ~= "" then t[#t + 1] = w:lower() end
  end
  return t
end
local function prerelease(v) return v:match("%a") ~= nil end
local function vcmp(a, b)
  if reaper.ReaPack_CompareVersions then
    local r = reaper.ReaPack_CompareVersions(a, b, "")
    if type(r) == "number" then return r end
  end
  local pa, pb = vparts(a), vparts(b)
  for i = 1, math.max(#pa, #pb) do
    local x, y = pa[i], pb[i]
    if x == nil then return (type(y) == "string") and 1 or -1 end
    if y == nil then return (type(x) == "string") and -1 or 1 end
    if type(x) ~= type(y) then return (type(x) == "number") and 1 or -1 end
    if x ~= y then return (x < y) and -1 or 1 end
  end
  return 0
end

------------------------------------------------------------
-- Extensions already running: their version, and the copies the ReaTooled package brought
------------------------------------------------------------
-- The running version of an extension (by its package name), or nil if it isn't running
local VERSION_OF = {
  ["reaper-oss_SWS.ext"] = function()
    if not reaper.CF_GetSWSVersion then return nil end
    local ok, v = pcall(reaper.CF_GetSWSVersion, "")
    return ok and type(v) == "string" and v:match("[%d%.]+") or nil
  end,
  ["js_ReaScriptAPI.ext"] = function()
    if not reaper.JS_ReaScriptAPI_Version then return nil end
    local ok, v = pcall(reaper.JS_ReaScriptAPI_Version)
    return ok and type(v) == "number" and string.format("%.3f", v) or nil
  end,
  ["reaper_imgui.ext"] = function()
    if not reaper.ImGui_GetVersion then return nil end
    local ok, _, _, v = pcall(reaper.ImGui_GetVersion)
    return ok and type(v) == "string" and v:match("[%d%.]+") or nil
  end,
}
M.VERSION_OF = VERSION_OF

-- { ["js_ReaScriptAPI.ext"] = "1.310", ... }: the versions the ReaTooled package brought
local function bundled()
  local t = {}
  local text = read(RES .. "/Data/ReaTooled/bundled_extensions.txt") or ""
  for name, v in text:gmatch("([^\r\n=#]+)=([^\r\n]+)") do t[name] = v end
  return t
end

------------------------------------------------------------
-- Index files
------------------------------------------------------------
-- { name, categories = { { name, open = '<category ...>', pkgs = { { name, type, xml, versions = {...} } } } } }
function M.parse_index(text)
  local idx = { name = attr(text:match("<index[^>]*>") or "", "name"), categories = {} }
  for ctag, cbody in text:gmatch("(<category[^>]*>)(.-)</category>") do
    local cat = { name = attr(ctag, "name") or "", open = ctag, pkgs = {} }
    for ptag, pbody in cbody:gmatch("(<reapack[^>]*>)(.-)</reapack>") do
      local pkg = { name = attr(ptag, "name") or "", type = attr(ptag, "type") or "", xml = ptag .. pbody .. "</reapack>", versions = {} }
      for vtag, vbody in pbody:gmatch("(<version[^>]*>)(.-)</version>") do
        local ver = { name = attr(vtag, "name") or "0", sources = {} }
        for stag in vbody:gmatch("<source[^>]*>") do
          ver.sources[#ver.sources + 1] = { platform = attr(stag, "platform"), type = attr(stag, "type"),
                                            file = attr(stag, "file"), main = attr(stag, "main") }
        end
        pkg.versions[#pkg.versions + 1] = ver
      end
      cat.pkgs[#cat.pkgs + 1] = pkg
    end
    idx.categories[#idx.categories + 1] = cat
  end
  return idx
end

-- The version ReaPack would install (newest, not a pre-release unless there are only those)
function M.latest(pkg)
  local best, best_pre
  for _, v in ipairs(pkg.versions) do
    if prerelease(v.name) then
      if not best_pre or vcmp(v.name, best_pre.name) > 0 then best_pre = v end
    elseif not best or vcmp(v.name, best.name) > 0 then best = v end
  end
  return best or best_pre
end

local DIRS = { script = "Scripts", effect = "Effects", data = "Data", extension = "UserPlugins", theme = "ColorThemes",
               langpack = "LangPack", webinterface = "reaper_www_root", projecttpl = "ProjectTemplates",
               tracktpl = "TrackTemplates", midinotenames = "MIDINoteNames", autoitem = "AutomationItems", keymap = "KeyMaps" }
local NESTED = { script = true, effect = true, autoitem = true, keymap = true }

-- Where ReaPack puts a source's file (relative to REAPER's resource folder), as ReaPack does it
function M.target(remote, category, pkg, src)
  local t = (src.type and src.type ~= "") and src.type or pkg.type
  local dir = DIRS[t]
  if not dir then return nil end
  local file = (src.file and src.file ~= "") and src.file or pkg.name
  if not NESTED[t] then return dir .. "/" .. file end
  -- (kept as ReaPack records it, ".." and all: "Scripts/ReaTeam Extensions/Extensions/../API/sws.py")
  return dir .. "/" .. remote .. "/" .. category .. "/" .. file
end

-- The files a package's version puts on this platform
function M.files(remote, category, pkg, ver)
  local out = {}
  for _, s in ipairs(ver and ver.sources or {}) do
    if platform_ok(s.platform) then
      local p = M.target(remote, category, pkg, s)
      if p then out[#out + 1] = p end
    end
  end
  return out
end

local function exists(rel) return reaper.file_exists(RES .. "/" .. rel) end

-- Does ReaPack record this file as belonging to this repository's package?
local function owned_by(rel, remote, package)
  local e = reaper.ReaPack_GetOwner(RES .. "/" .. rel, "")
  if not e then return false end
  local ok, repo, _, pkg = reaper.ReaPack_GetEntryInfo(e)
  reaper.ReaPack_FreeEntry(e)
  return ok and repo == remote and pkg == package
end

-- Is this package installed from this repository? (any version's files, so an older install
-- counts too; a file that's there but belongs to something else doesn't)
local function installed(remote, category, pkg)
  for _, v in ipairs(pkg.versions) do
    for _, p in ipairs(M.files(remote, category, pkg, v)) do
      if exists(p) and owned_by(p, remote, pkg.name) then return true end
    end
  end
  return false
end
-- A file of this package that another ReaPack package owns (installing it would be a conflict)
local function owned_elsewhere(remote, category, pkg)
  for _, p in ipairs(M.files(remote, category, pkg, M.latest(pkg))) do
    if exists(p) then
      local e = reaper.ReaPack_GetOwner(RES .. "/" .. p, "")
      if e then
        local ok, repo, _, name = reaper.ReaPack_GetEntryInfo(e)
        reaper.ReaPack_FreeEntry(e)
        if ok and not (repo == remote and name == pkg.name) then return repo .. " / " .. tostring(name) end
      end
    end
  end
end

------------------------------------------------------------
-- Repositories (ReaPack's settings)
------------------------------------------------------------
-- The name the user's ReaPack already uses for this index (nil: not added)
local function remote_named_for(url)
  local ini = read(RES .. "/reapack.ini") or ""
  local list = ini:match("%[remotes%](.-)\n%[") or ini:match("%[remotes%](.*)$") or ""
  for line in list:gmatch("[^\r\n]+") do
    local name, u = line:match("^remote%d+=([^|]+)|([^|]+)|")
    if name and same_url(u, url) and reaper.ReaPack_GetRepositoryInfo(name) then return name end
  end
end

local function repo_info(name)
  local ok, url, enabled, auto = reaper.ReaPack_GetRepositoryInfo(name)
  if not ok then return nil end
  return { url = url, enabled = enabled, auto = auto }
end

local download, start_download, start_downloads   -- (below)
local win_queue = {}

-- Repositories still pointing at a trimmed copy: put them back. real: { [name] = the real index's
-- text } when it's at hand (otherwise it's downloaded; if that fails, ReaPack's cache keeps the
-- trimmed copy until ReaPack next downloads the index: it still works, the browser just shows
-- fewer of that repository's packages until then)
-- A repository address that is one of this library's trimmed copies (not a real address)
local function is_trimmed(url)
  return url and url:match("^file:") and url:find("Data/ReaTooled/Install/", 1, true) ~= nil
end
-- Real addresses for the repositories in LIST, by the names ReaPack gives them (for a
-- repository found pointing at a trimmed copy with no record of where it belongs)
local function known_remotes()
  local t = {}
  for _, d in ipairs(M.LIST) do
    local u = d.url:match("^(.-)#p=")
    local owner, repo
    if u then owner, repo = u:match("github%.com/([^/]+)/([^/]+)/") end
    if owner then t[#t + 1] = { owner = owner:lower(), repo = repo:lower(), url = u } end
  end
  return t
end
local REMOTE_NAMES = {   -- (the names the repositories' indexes give themselves)
  ["ReaTeam Scripts"] = "reateam/reascripts", ["ReaTeam Extensions"] = "reateam/extensions",
  ["X-Raym Scripts"] = "x-raym/reaper-reascripts", ["MPL Scripts"] = "michaelpilyavskiy/reascripts",
  ["Odedd ReaScripts"] = "odedd/reascripts", ["smandrap ReaScripts"] = "smandrap/reascripts",
}

function M.repair(real, by_url)
  if not reaper.ReaPack_AddSetRepository then return end
  local lines = {}
  for line in (read(PENDING_FILE) or ""):gmatch("[^\r\n]+") do lines[#lines + 1] = line end
  for line in reaper.GetExtState(SEC, PENDING):gmatch("[^\n]+") do lines[#lines + 1] = line end   -- (1.8 and earlier)
  local done = {}
  local function put_back(name, url, enabled, auto)
    if done[name] then return end
    done[name] = true
    if is_trimmed(url) then   -- (an earlier run recorded a trimmed copy as the address)
      url, auto = nil, "0"
      local key = REMOTE_NAMES[name]
      for _, k in ipairs(known_remotes()) do
        if key == k.owner .. "/" .. k.repo then url = k.url end
      end
      if not url then M.log("couldn't put back " .. name .. ": its real address isn't known"); return end
    end
    local text = (real and real[name]) or (by_url and by_url[url]) or download(url, WORK .. "/real (repair).xml")
    if text then write(RES .. "/ReaPack/Cache/" .. name .. ".xml", text) end
    -- (two steps, so ReaPack never starts synchronizing here, even with "install new
    -- packages" on everywhere: the address with install-new off, then its own setting)
    reaper.ReaPack_AddSetRepository(name, url, enabled == "1", 0, "")
    reaper.ReaPack_AddSetRepository(name, url, enabled == "1", tonumber(auto), "")
    M.log("put back " .. name .. " (" .. url .. ")")
  end
  for _, line in ipairs(lines) do
    local name, url, enabled, auto = line:match("^(.-)\t(.-)\t(%d)\t(%d)$")
    if name then put_back(name, url, enabled, auto) end
  end
  -- anything still pointing at a trimmed copy with no record (a record that was lost)
  local ini = read(RES .. "/reapack.ini") or ""
  local list = ini:match("%[remotes%](.-)\n%[") or ini:match("%[remotes%](.*)$") or ""
  for line in list:gmatch("[^\r\n]+") do
    local name, u, enabled = line:match("^remote%d+=([^|]+)|([^|]+)|(%d)")
    if name and is_trimmed(unurl(u)) and not done[name] then put_back(name, unurl(u), enabled, "0") end
  end
  os.remove(PENDING_FILE)
  reaper.DeleteExtState(SEC, PENDING, true)
  -- (no ReaPack_ProcessQueue here: calling it while ReaPack is still winding down an install
  -- crashes REAPER. The change is in effect at once; ReaPack saves its settings when REAPER quits)
end

------------------------------------------------------------
-- Downloading the real indexes (curl)
------------------------------------------------------------
-- (Windows: --ssl-no-revoke - Windows' curl checks whether the site's certificate was revoked,
-- and that check fails behind antivirus that scans secure web traffic and on some networks)
local CURL = IS_WIN and "curl.exe --ssl-no-revoke" or (reaper.file_exists("/usr/bin/curl") and "/usr/bin/curl" or "curl")
local function q(s) return IS_WIN and ('"' .. s .. '"') or ("'" .. s:gsub("'", "'\\''") .. "'") end
-- Starts a download in the background (no waiting); curl's error, if any, goes to errpath
local DL_LIMIT = 100   -- seconds to wait for all the indexes
function start_download(url, path, errpath)
  os.remove(path); os.remove(errpath)
  local cmd = CURL .. " -fsSL --connect-timeout 10 --speed-limit 1000 --speed-time 10 -m 90 --stderr " .. q(errpath) ..
    " -o " .. q(path) .. " " .. (IS_WIN and ('"' .. url .. '"') or url)
  if IS_WIN then
    -- (ExecProcess without waiting opens a visible console window on Windows; waiting runs it
    -- hidden. So the downloads are gathered and started together by one hidden cmd: see
    -- start_downloads)
    win_queue[#win_queue + 1] = 'start "" /B ' .. cmd .. " >NUL 2>NUL"
  else
    reaper.ExecProcess(cmd, -1)
  end
end
-- Windows: starts the gathered downloads, all at once, from one hidden cmd (waits at most a
-- couple of seconds for it; the downloads carry on in the background)
function start_downloads()
  if IS_WIN and #win_queue > 0 then
    reaper.ExecProcess("cmd.exe /C " .. table.concat(win_queue, " & "), 2000)
    win_queue = {}
  end
end
function download(url, path)
  os.remove(path)
  reaper.ExecProcess(CURL .. " -sfL -m 90 -o " .. q(path) .. " " .. (IS_WIN and ('"' .. url .. '"') or url), 100000)
  local d = read(path)
  return d and d:find("<index", 1, true) and d or nil
end

-- Which of the sites the tools come from this computer can't reach right now: a list of names
-- ("GitHub", "Codeberg"), empty if both answer (or if curl itself can't run). Takes up to
-- about 10 seconds a site when one doesn't answer.
-- Only these mean no connection: proxy or site name not found, couldn't connect, timed out.
-- Secure-connection errors (35, 60 ...) don't count: antivirus that scans secure web traffic,
-- some VPNs and company networks cause them while the internet works, and ReaPack downloads
-- its own way (a Windows 11 buyer, Dec 1 2026)
local OFFLINE_CODES = { [5] = true, [6] = true, [7] = true, [28] = true }
local function site_of(url)
  if url:find("codeberg%.org") then return "Codeberg" end
  if url:find("github") then return "GitHub" end
  return url:match("^%a+://([^/]+)") or url
end

function M.unreachable()
  local out = {}
  for _, s in ipairs({ { "GitHub", "https://github.com" }, { "Codeberg", "https://codeberg.org" } }) do
    local r = reaper.ExecProcess(CURL .. " -s -L --connect-timeout 5 -m 8 -r 0-0 -o " ..
      (IS_WIN and "NUL" or "/dev/null") .. " " .. s[2], 12000) or ""
    local code = tonumber(r:match("^(%-?%d+)"))
    M.log("can reach " .. s[1] .. "? curl exit " .. tostring(code))
    if code and OFFLINE_CODES[code] then out[#out + 1] = s[1] end
  end
  return out
end

-- The plain message for downloads that failed because a site couldn't be reached (nil if
-- GitHub and Codeberg both answer)
function M.unreachable_text(report)
  local u = (report and report.offline_sites) or M.unreachable()
  if #u == 0 then return nil end
  return "Your computer couldn't reach " .. table.concat(u, " or ") .. ", where these tools are hosted. " ..
    "Check your connection, proxy or VPN, then choose Extensions > ReaTooled > Set up ReaTooled again."
end

------------------------------------------------------------
-- What's missing
------------------------------------------------------------
-- An extension's file in UserPlugins (by the start of its name), e.g. one installed by its own installer
function M.quick_has_file(prefix)
  if not prefix then return false end
  local i = 0
  while true do
    local f = reaper.EnumerateFiles(RES .. "/UserPlugins", i)
    if not f then return false end
    if f:sub(1, #prefix) == prefix then return true end
    i = i + 1
  end
end
-- Groups the list by index; quick = true: only the quick test (no internet), for "is anything missing?"
local function groups(list)
  local by, order = {}, {}
  for _, d in ipairs(list) do
    local index_url, path = d.url:match("^(.-)#p=(.+)$")
    local category, package = unurl(path):match("^(.*)/([^/]+)$")
    if not by[index_url] then by[index_url] = { url = index_url, deps = {} }; order[#order + 1] = by[index_url] end
    table.insert(by[index_url].deps, { category = category, package = package, quick = d.quick, quick_file = d.quick_file, min = d.min })
  end
  return order
end

-- Without the internet: extensions by their API, scripts by their file where ReaPack would put
-- them (under the repository's usual name). Returns the list of entries that look missing.
function M.quick_missing(list)
  list = list or M.LIST
  local out = {}
  for _, d in ipairs(list) do
    local index_url, path = d.url:match("^(.-)#p=(.+)$")
    local category, package = unurl(path):match("^(.*)/([^/]+)$")
    local present
    -- (an extension: loaded, or its file is there and loads at the next start)
    if d.quick and reaper.APIExists(d.quick) then present = true
    elseif d.quick_file then present = M.quick_has_file(d.quick_file)
    elseif d.quick_path then present = exists(d.quick_path)
    else
      local remote = remote_named_for(index_url)
      present = remote and exists("Scripts/" .. remote .. "/" .. category .. "/" .. (d.quick_script or package)) or false
    end
    if not present then out[#out + 1] = d end
  end
  return out
end

-- A list entry's package name, for people ("TJF Toggle Item Lock (matches first item)")
function M.name_of(d)
  local name = unurl(d.url:match("#p=.*/([^/]+)$") or d.url)
  return (name:gsub("%.ext$", ""):gsub("%.lua$", ""):gsub("%.eel$", ""):gsub("^reaper%-oss_", ""))
end

-- ReaPack's transaction report (shown once it has finished) closed by itself, so nobody has to
-- click OK on it as well as on ReaPack's restart notice: its OK, once it has been showing for
-- half a second (ReaPack has finished by then); if it's still open a second later, closed.
-- Each report window once. true when one was closed just now. Needs js_ReaScriptAPI.
local report_seen = {}
function M.close_report(now)
  if not (reaper.JS_Window_ListFind and reaper.JS_WindowMessage_Post) then return false end
  now = now or reaper.time_precise()
  local closed = false
  local _, l = reaper.JS_Window_ListFind("Transaction report", false)
  for addr in ((l or "") .. ","):gmatch("(.-),") do
    local h = addr ~= "" and reaper.JS_Window_HandleFromAddress(addr)
    local e = report_seen[addr]
    if h and reaper.JS_Window_IsVisible(h) and e ~= false then
      if not e then e = { t = now }; report_seen[addr] = e end
      if not e.ok and now - e.t >= 0.5 then
        reaper.JS_WindowMessage_Post(h, "WM_COMMAND", 1, 0, 0, 0)   -- (its OK)
        -- (never hide it: on macOS it's a blocking window, and REAPER stays stuck behind it hidden)
        e.ok = now; closed = true
        M.log("closed ReaPack's transaction report")
      elseif e.ok and now - e.ok >= 1 then
        reaper.JS_WindowMessage_Post(h, "WM_CLOSE", 0, 0, 0, 0)
        report_seen[addr] = false; closed = true
        M.log("closed ReaPack's transaction report (WM_CLOSE)")
      end
    end
  end
  return closed
end

-- Is ReaPack still busy (its progress or report window open)? Needs js_ReaScriptAPI: nil
-- without it. ReaPack must have completely finished before anything calls it again.
function M.reapack_busy()
  if not reaper.JS_Window_ListFind then return nil end
  for _, word in ipairs({ "ReaPack", "report", "Report", "Transaction", "transaction" }) do
    local _, l = reaper.JS_Window_ListFind(word, false)
    for addr in ((l or "") .. ","):gmatch("(.-),") do
      local h = addr ~= "" and reaper.JS_Window_HandleFromAddress(addr)
      local title = h and reaper.JS_Window_GetTitle(h) or ""
      if h and reaper.JS_Window_IsVisible(h) and not title:find("Manage repositories") and
          (title:find("ReaPack") or title:lower():find("report") or title:lower():find("transaction")) then
        return true
      end
    end
  end
  return false
end

-- The titles of ReaPack's open windows ("" if none, or without js_ReaScriptAPI), for the log
function M.reapack_titles()
  if not reaper.JS_Window_ListFind then return "" end
  local seen, out = {}, {}
  for _, word in ipairs({ "ReaPack", "report", "Report", "Transaction", "transaction" }) do
    local _, l = reaper.JS_Window_ListFind(word, false)
    for addr in ((l or "") .. ","):gmatch("(.-),") do
      local h = addr ~= "" and reaper.JS_Window_HandleFromAddress(addr)
      local title = h and reaper.JS_Window_IsVisible(h) and reaper.JS_Window_GetTitle(h) or ""
      if title ~= "" and not seen[addr] then seen[addr] = true; out[#out + 1] = title end
    end
  end
  table.sort(out)
  return table.concat(out, " | ")
end

------------------------------------------------------------
-- Installing
------------------------------------------------------------
-- opts.on_done(report): report.installed, report.failed, report.already (lists of package names),
-- report.error (a sentence, or nil)
-- opts.extra: { { name =, url = }, ... } repositories added (or kept) with "install new packages"
--   on, synchronized in the same ReaPack run (the ReaTooled repository, from the package)
-- opts.wait: files (relative to REAPER's folder) to wait for until ReaPack records them, with
--   opts.wait_ok(rel) -> true when it's the one wanted (default: owned by any package)
-- opts.timeout: seconds to wait (default WAIT)
-- opts.list: what to install (default M.LIST)
function M.install(opts)
  opts = opts or {}
  local report = { installed = {}, failed = {}, already = {} }
  local made = {}   -- (working files written here, deleted at the end)
  local function done(err)
    for _, f in ipairs(made) do os.remove(f) end
    os.remove(WORK .. "/real (repair).xml")
    report.error = err
    if opts.on_done then opts.on_done(report) end
  end
  if not (reaper.ReaPack_AddSetRepository and reaper.ReaPack_GetOwner and reaper.ReaPack_GetRepositoryInfo) then
    return done("ReaPack isn't installed.")
  end
  reaper.RecursiveCreateDirectory(WORK, 0)

  -- The real indexes, downloaded in the background (REAPER stays responsive), all at once
  local gs = groups(opts.list or M.LIST)
  local texts, t_dl, net_fail = {}, reaper.time_precise(), nil
  for gi, g in ipairs(gs) do
    made[#made + 1] = WORK .. "/real " .. gi .. ".xml"
    made[#made + 1] = WORK .. "/real " .. gi .. ".err"
    start_download(g.url, WORK .. "/real " .. gi .. ".xml", WORK .. "/real " .. gi .. ".err")
  end
  start_downloads()

  local function go()
  if net_fail then
    -- A site can't be reached: ReaPack couldn't download anything either, so stop here (before
    -- ReaPack starts) and say so now. What's already installed isn't counted as failed.
    report.offline = true
    report.offline_sites = {}
    for site in pairs(net_fail) do report.offline_sites[#report.offline_sites + 1] = site end
    table.sort(report.offline_sites)
    for _, g in ipairs(gs) do
      for _, d in ipairs(g.deps) do
        if d.quick and (reaper.APIExists(d.quick) or M.quick_has_file(d.quick_file)) then
          report.already[#report.already + 1] = d.package
        else report.failed[#report.failed + 1] = d.package end
      end
    end
    M.log("stopped: can't reach " .. table.concat(report.offline_sites, ", "))
    return done("Can't reach " .. table.concat(report.offline_sites, " or ") .. ".")
  end
  local by_url = {}
  for gi, g in ipairs(gs) do if texts[gi] then by_url[g.url] = texts[gi] end end
  M.repair(nil, by_url)   -- (anything an interrupted run left pointing at a trimmed copy)
  local plan, pending = {}, {}
  local bundle = bundled()
  for gi, g in ipairs(gs) do
    local text = texts[gi] or nil
    if not text then
      M.log("couldn't download " .. g.url)
      for _, d in ipairs(g.deps) do
        -- (an extension that's already there still works: not a failure)
        if d.quick and (reaper.APIExists(d.quick) or M.quick_has_file(d.quick_file)) then
          report.already[#report.already + 1] = d.package
        else report.failed[#report.failed + 1] = d.package end
      end
    else
      local idx = M.parse_index(text)
      g.text = text
      local remote = remote_named_for(g.url) or idx.name or ("ReaTooled dependency " .. gi)
      local want, missing = {}, {}
      for _, d in ipairs(g.deps) do want[d.category .. "\0" .. d.package] = d end
      local keep = {}   -- category name -> list of package xml
      for _, cat in ipairs(idx.categories) do
        for _, pkg in ipairs(cat.pkgs) do
          local d = want[cat.name .. "\0" .. pkg.name]
          local here = installed(remote, cat.name, pkg)
          if d then
            d.found = true
            local files = M.files(remote, cat.name, pkg, M.latest(pkg))
            if #files == 0 then
              M.log(pkg.name .. ": nothing for this platform (" .. M.PLATFORM .. ")")
            elseif here then
              report.already[#report.already + 1] = pkg.name
            elseif owned_elsewhere(remote, cat.name, pkg) then
              M.log(pkg.name .. ": installed from another repository (" .. owned_elsewhere(remote, cat.name, pkg) .. "), left as it is")
              report.already[#report.already + 1] = pkg.name
            else
              -- (an extension that's already running, not through ReaPack)
              local running = VERSION_OF[pkg.name] and VERSION_OF[pkg.name]()
              local present = running or (d.quick_file and M.quick_has_file(d.quick_file))
              if running and bundle[pkg.name] and vcmp(running, bundle[pkg.name]) == 0 then
                -- the ReaTooled package's copy: ReaPack takes it over (so it's updated); if
                -- that download fails, the copy keeps working
                M.log(pkg.name .. " " .. running .. ": the package's copy, ReaPack takes it over")
                missing[#missing + 1] = { package = pkg.name, file = files[1], soft = true }
              elseif running and d.min and vcmp(running, d.min) < 0 then
                M.log(pkg.name .. " " .. running .. ": older than " .. d.min .. ", updated")
                missing[#missing + 1] = { package = pkg.name, file = files[1] }
              elseif present then
                M.log(pkg.name .. " " .. (running or "(not running yet)") .. ": already installed, left as it is")
                report.already[#report.already + 1] = pkg.name
              else
                missing[#missing + 1] = { package = pkg.name, file = files[1] }
              end
            end
          end
          -- (wanted, or installed already: in the trimmed copy, so nothing installed looks obsolete)
          if d or here then
            keep[cat.name] = keep[cat.name] or { open = cat.open, list = {} }
            table.insert(keep[cat.name].list, pkg.xml)
          end
        end
      end
      for _, d in ipairs(g.deps) do
        if not d.found then M.log("not in its index any more: " .. d.category .. "/" .. d.package); report.failed[#report.failed + 1] = d.package end
      end
      if #missing > 0 then
        local out = { '<?xml version="1.0" encoding="utf-8"?>', '<index version="1" name="' .. (idx.name or remote):gsub("&", "&amp;"):gsub('"', "&quot;") .. '">' }
        for _, k in pairs(keep) do
          out[#out + 1] = "  " .. k.open
          for _, x in ipairs(k.list) do out[#out + 1] = "    " .. x end
          out[#out + 1] = "  </category>"
        end
        out[#out + 1] = "</index>"
        local path = WORK .. "/" .. remote:gsub('[\\/:*?"<>|]', "_") .. ".xml"
        write(path, table.concat(out, "\n"))
        made[#made + 1] = path
        local before = repo_info(remote)
        if before and is_trimmed(before.url) then   -- (left from an interrupted run: not its address)
          before = { url = g.url, enabled = before.enabled, auto = 0 }
        end
        plan[#plan + 1] = { remote = remote, url = g.url, before = before, local_url = file_url(path), missing = missing, real = text }
        -- (put back: its own address and settings; a repository added here installs nothing new by itself)
        pending[#pending + 1] = table.concat({ remote, before and before.url or g.url,
          (before == nil or before.enabled) and "1" or "0", tostring(before and before.auto or 0) }, "\t")
        M.log(remote .. ": " .. #missing .. " to install")
      end
    end
  end
  if #plan == 0 and not (opts.extra and #opts.extra > 0) then
    return done(#report.failed > 0 and "Some couldn't be checked (no internet?)." or nil)
  end

  -- Point each repository at its trimmed copy, install-new on: ReaPack synchronizes just those
  write(PENDING_FILE, table.concat(pending, "\n") .. "\n")
  for _, x in ipairs(opts.extra or {}) do
    -- ReaPack synchronizes a repository only when it's new or its address changes. Already added
    -- (an interrupted install): its address with "?sync=..." for this run, so ReaPack synchronizes
    -- it; put back afterwards (and by repair after a restart)
    local url = x.url
    if repo_info(x.name) then
      url = x.url .. (x.url:find("?", 1, true) and "&" or "?") .. "sync=" .. os.time()
      local rec = read(PENDING_FILE) or ""
      write(PENDING_FILE, rec .. table.concat({ x.name, x.url, "1", "1" }, "\t") .. "\n")
    end
    local ok, err = reaper.ReaPack_AddSetRepository(x.name, url, true, 1, "")
    M.log((ok and "added " or "ReaPack refused ") .. x.name .. (ok and "" or (": " .. tostring(err))))
  end
  for _, p in ipairs(plan) do
    local ok, err = reaper.ReaPack_AddSetRepository(p.remote, p.local_url, true, 1, "")
    if not ok then M.log("ReaPack refused " .. p.remote .. ": " .. tostring(err)) end
  end
  reaper.ReaPack_ProcessQueue(true)

  -- Wait until ReaPack has recorded every new file (or gives up), then a moment for it to finish
  local t0, settled = reaper.time_precise(), nil
  local function owned(rel)
    local e = reaper.ReaPack_GetOwner(RES .. "/" .. rel, "")
    if e then reaper.ReaPack_FreeEntry(e); return true end
    return false
  end
  local limit = opts.timeout or WAIT
  local waits = {}
  for _, rel in ipairs(opts.wait or {}) do waits[#waits + 1] = { rel = rel } end
  local seen_busy, quiet_since, report_at, last_titles, said = false, nil, nil, nil, false
  local function wait()
    local all = true
    for _, w in ipairs(waits) do
      if not w.done then
        w.done = (opts.wait_ok and opts.wait_ok(w.rel)) or (not opts.wait_ok and owned(w.rel))
        if not w.done then all = false end
      end
    end
    for _, p in ipairs(plan) do
      for _, m in ipairs(p.missing) do
        if not m.done then
          m.done = owned(m.file)
          if not m.done then all = false end
        end
      end
    end
    -- (ReaPack has run and is quiet: what hasn't arrived won't. Its report window counts as busy
    -- until it's closed; the package installer closes it)
    local now = reaper.time_precise()
    local busy = M.reapack_busy()
    if busy then seen_busy, quiet_since = true, nil
    elseif busy == false and seen_busy then quiet_since = quiet_since or now end
    local titles = M.reapack_titles():gsub(" %(%d+%%%)", "")   -- (not every percentage step)
    if titles ~= last_titles then
      last_titles = titles
      M.log("ReaPack windows: " .. (titles ~= "" and titles or "none"))
      if titles:lower():find("report", 1, true) then report_at = report_at or now end
    end
    -- (finished: ReaPack shows its report only at the end, so 2 seconds after it appears; or
    -- quiet for 20 seconds after it was busy)
    local gone_quiet = (report_at and now - report_at >= 2) or (quiet_since and now - quiet_since >= 20)
    if gone_quiet and not all and not said then said = true; M.log("ReaPack finished without everything") end
    if not all and not gone_quiet and now - t0 < limit then reaper.defer(wait); return end
    settled = settled or reaper.time_precise()
    if reaper.time_precise() - settled < SETTLE then reaper.defer(wait); return end
    for _, p in ipairs(plan) do
      for _, m in ipairs(p.missing) do
        if m.done then report.installed[#report.installed + 1] = m.package
        elseif m.soft then   -- (the package's copy is still there and working)
          M.log(m.package .. ": ReaPack couldn't take it over, the package's copy stays")
          report.already[#report.already + 1] = m.package
        else report.failed[#report.failed + 1] = m.package end
      end
    end
    for _, w in ipairs(waits) do
      if not w.done then report.failed[#report.failed + 1] = w.rel; M.log("never arrived: " .. w.rel) end
    end
    local real = {}
    for _, p in ipairs(plan) do real[p.remote] = p.real end
    M.repair(real)   -- (every repository back to its real address and settings)
    done(#report.failed > 0 and "Some couldn't be installed." or nil)
  end
  reaper.defer(wait)
  end   -- (go)

  -- Wait for the downloads: each is done when its index is complete, failed when curl reports
  -- an error; at most DL_LIMIT seconds in all
  local last = 0
  local function poll()
    local now = reaper.time_precise()
    if now - last < 0.25 then reaper.defer(poll); return end   -- (four looks a second)
    last = now
    local all = true
    for gi in ipairs(gs) do
      if texts[gi] == nil then
        local d = read(WORK .. "/real " .. gi .. ".xml")
        local e = read(WORK .. "/real " .. gi .. ".err")
        if d and d:find("</index>%s*$") then texts[gi] = d
        elseif e and e:find("%S") then
          texts[gi] = false
          M.log("download failed: " .. e:gsub("%s+$", ""))
          local code = tonumber(e:match("curl: %((%d+)%)"))
          if code and OFFLINE_CODES[code] then net_fail = net_fail or {}; net_fail[site_of(gs[gi].url)] = true end
        else all = false end
      end
    end
    if not all and reaper.time_precise() - t_dl < DL_LIMIT then reaper.defer(poll); return end
    for gi in ipairs(gs) do
      if texts[gi] == nil then
        texts[gi] = false; M.log("download timed out: " .. gs[gi].url)
        net_fail = net_fail or {}; net_fail[site_of(gs[gi].url)] = true
      end
    end
    go()
  end
  poll()
end

------------------------------------------------------------
-- Restart REAPER (M.restart_reaper): a small helper waits for this REAPER to quit, then opens the
-- same copy again. REAPER asks about unsaved work first; if it doesn't quit (Cancel), the helper
-- is told to stop (nothing reopens later) and on_stayed() runs. REAPER is found and reopened the
-- way Set up's helper does it
------------------------------------------------------------
local RESTART_SH = [==[
#!/bin/sh
# ReaTooled restart helper (macOS / Linux). Waits for REAPER to quit, then opens it again.
RES="$1"
PID="$2"
EXEDIR="$3"   # REAPER's own idea of where it is (GetExePath), as a fallback
STOP="$4"     # written by REAPER if it didn't quit after all: stop, don't reopen
LOG="$RES/Data/ReaTooled/restart_log.txt"

# Which REAPER is this exactly? (so a portable copy reopens as itself)
EXE=""
if [ -r "/proc/$PID/exe" ]; then
  EXE="$(readlink "/proc/$PID/exe")"
else
  EXE="$(ps -o comm= -p "$PID" 2>/dev/null)"
fi

# (a process that isn't REAPER - a shell in between - doesn't count)
case "$EXE" in *[Rr][Ee][Aa][Pp][Ee][Rr]*) ;; *) EXE="" ;; esac
# The process number isn't REAPER's (some Macs start os.execute's shell another way):
# REAPER is found by its path instead (REAPER's own exe folder)
if [ -z "$EXE" ]; then
  case "$EXEDIR" in
    *.app/Contents/MacOS*) EXE="${EXEDIR%/}/REAPER" ;;
    *.app) EXE="$EXEDIR/Contents/MacOS/REAPER" ;;
    /*) [ -x "$EXEDIR/reaper" ] && EXE="$EXEDIR/reaper" ;;
  esac
  PID=""
  if [ -n "$EXE" ]; then
    # (the process whose command line starts with REAPER's path)
    PID="$(ps -axo pid=,args= 2>/dev/null | awk -v e="$EXE" '{ p = $1; sub(/^ *[0-9]+ /, ""); if ($0 == e || index($0, e " ") == 1) { print p; exit } }')"
  fi
fi
{
  echo "=== restart helper started $(date): pid '$PID', process '$EXE', exe dir '$EXEDIR'"
  running() {
    if [ -n "$PID" ]; then kill -0 "$PID" 2>/dev/null
    else ps -axo args= 2>/dev/null | awk -v e="$EXE" '$0 == e || index($0, e " ") == 1 { f = 1 } END { exit !f }'
    fi
  }
  if [ -z "$PID" ] && [ -z "$EXE" ]; then echo "could not find REAPER's process: not reopening"; exit 0; fi
  while running; do
    if [ -f "$STOP" ]; then rm -f "$STOP"; echo "REAPER didn't quit: not reopening"; exit 0; fi
    sleep 1
  done
  sleep 2
    # (the process path didn't say which app: REAPER's own exe folder does)
    case "$EXE" in
      *.app/Contents/MacOS/*|/*) ;;
      *) case "$EXEDIR" in
           *.app/Contents/MacOS*) EXE="$EXEDIR/REAPER" ;;
           *.app) EXE="$EXEDIR/Contents/MacOS/REAPER" ;;
           /*) [ -x "$EXEDIR/reaper" ] && EXE="$EXEDIR/reaper" ;;
         esac ;;
    esac
    case "$EXE" in
      *.app/Contents/MacOS/*)
        APP="${EXE%%.app/Contents/MacOS/*}.app"
        echo "reopening $APP"
        open -n "$APP" || open "$APP" || echo "could not reopen $APP (open failed)" ;;
      /*)
        echo "reopening $EXE"
        nohup "$EXE" >/dev/null 2>&1 & ;;
      *)
        echo "could not tell which REAPER to reopen ($EXE) - please open it yourself" ;;
    esac
} >> "$LOG" 2>&1
]==]

local RESTART_PS1 = [==[
# ReaTooled restart helper (Windows). Waits for REAPER to quit, then opens it again.
param([string]$Exe, [string]$Stop, [string]$Log)
$lines = New-Object System.Collections.ArrayList
[void]$lines.Add("=== restart helper started " + (Get-Date) + ": $Exe")
while (Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $Exe }) {
  if (Test-Path -LiteralPath $Stop) {
    Remove-Item -LiteralPath $Stop
    [void]$lines.Add("REAPER didn't quit: not reopening")
    [IO.File]::AppendAllLines($Log, [string[]]$lines)
    exit
  }
  Start-Sleep -Seconds 1
}
Start-Sleep -Seconds 2
if (Test-Path -LiteralPath $Exe) {
  [void]$lines.Add("reopening $Exe")
  Start-Process -FilePath $Exe -WorkingDirectory (Split-Path $Exe)
}
[IO.File]::AppendAllLines($Log, [string[]]$lines)
]==]

-- Quits REAPER and opens it again. Returns false if the helper couldn't be written (nothing done)
function M.restart_reaper(on_stayed)
  local dir = RES .. "/Data/ReaTooled"
  reaper.RecursiveCreateDirectory(dir, 0)
  local stop = dir .. "/restart_stop.txt"
  os.remove(stop)
  if IS_WIN then
    local ps1 = dir .. "/restart_helper.ps1"
    if not write(ps1, RESTART_PS1) then return false end
    local exe = reaper.GetExePath():gsub("/", "\\") .. "\\reaper.exe"
    local cmd = 'powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "' ..
      ps1:gsub("/", "\\") .. '" -Exe "' .. exe .. '" -Stop "' .. stop:gsub("/", "\\") ..
      '" -Log "' .. (dir .. "/restart_log.txt"):gsub("/", "\\") .. '"'
    reaper.ExecProcess(cmd, -1)   -- (not waited for, so it outlives REAPER)
  else
    local sh = dir .. "/restart_helper.sh"
    if not write(sh, RESTART_SH) then return false end
    -- ($PPID is REAPER itself: the shell os.execute starts is REAPER's child. "set -m": its own
    -- process group, so newer macOS doesn't end it along with REAPER)
    local exedir = (reaper.GetExePath() or ""):gsub('"', '')
    os.execute('set -m 2>/dev/null; nohup /bin/sh "' .. sh .. '" "' .. RES .. '" "$PPID" "' .. exedir .. '" "' .. stop .. '" >/dev/null 2>&1 &')
  end
  reaper.Main_OnCommand(40004, 0)   -- File: Quit REAPER (asks about unsaved work first)
  -- (still running a moment later: the quit was cancelled, so the helper is told to stop)
  local t0 = reaper.time_precise()
  local function check()
    if reaper.time_precise() - t0 < 5 then reaper.defer(check) return end
    write(stop, "REAPER didn't quit\n")
    if on_stayed then on_stayed() end
  end
  reaper.defer(check)
  return true
end

return M

--[[
-- @description ReaTooled - Set up ReaTooled
-- @version 2.4.26
-- @author Brendan Baker
-- @link https://brendanpatrickbaker.com/reatooled/
-- @about
    # Sets up ReaTooled after its installer (or ReaPack) has installed it
    Run it once. Everything is backed up first, to Data/ReaTooled/Backups.
    While REAPER is open it:
      - checks the extensions and scripts ReaTooled needs, and offers to install any
        that are missing through ReaPack
      - merges the ReaTooled shortcuts into yours (a window shows any clashes)
      - applies saved script settings, cursors, menu sets, templates and FX chains
      - switches to the ReaTooled theme
      - adds ReaTooled to Scripts/__startup.lua and tells ReaPack to install
        every ReaTooled package
    Some files can only be changed while REAPER is closed (preferences, menus
    and toolbars, mouse modifiers, screensets, SWS settings). Those are
    prepared now, and a small helper writes them as soon as you quit REAPER.
    When you click OK at the end, REAPER quits, the helper writes those files,
    and the same copy of REAPER opens again by itself.
-- CHANGELOG
-- v2.4.26 macOS: the helper that finishes an update after REAPER quits now runs in its own process
--         group ("set -m"), so it isn't ended along with REAPER (newer macOS did that: the update
--         stayed in Pending and "setup isn't finished" came back at every start). Thanks to apovagos
-- v2.4.25 Versions are shown as the release and its date ("v3.08_2026.1214.1004", from the
--         configuration's release.txt), in its questions, messages, logs and setup records
-- v2.4.24 Script settings: the Windows key choices (WinKeyAll, WinKeyStartMenu) are never taken from
--         the configuration either (each person's own)
-- v2.4.23 Windows: the helper that finishes setup after REAPER quits now writes its log
--         (Data/ReaTooled/setup_log.txt). PowerShell names ignore letter case, so its list of log
--         lines ($log) replaced the log file's path ($Log; now $logLines), and writing the log failed with an
--         error at the very end: no Windows setup ever left a log. It also writes a first line
--         as soon as it starts
--         Script settings: the wheel scripts' Automatic/manual choice (WheelMode) is never taken from
--         the configuration (it's each person's own; missing = Automatic)
-- v2.4.22 Windows and Linux: ReaTooled's Mac shortcut Control+* (Screenset: Save track view #08) isn't
--         installed there. REAPER can't combine the Windows key with a typed "*", so it put it on
--         Shift+8 or NumPad *, where it replaced Jump to time window. Ones an earlier setup put in
--         are removed (in ReaTooled's own shortcut section). NumPad * stays Jump to time window.
--         Windows: the horizontal wheel and Shift+horizontal wheel use REAPER's own horizontal
--         scrolling (main window and MIDI editor), not "Scroll horizontally reversed", which is the
--         macOS direction; Shift+wheel keeps "Scroll horizontally reversed". The Mac is unchanged
-- v2.4.21 One clear question for each situation. Not set up (new, or after Uninstall or a restore
--         to "Before ReaTooled"): "Set up ReaTooled vX now?", a normal first setup (before, it said
--         ReaTooled was already set up, because the backups were still there). Set up with an older
--         version: "Update ReaTooled from vA to vB?". Set up and current: "Reset ReaTooled to its
--         original settings?". No always changes nothing; no hidden second question. ReaTooled
--         counts as set up only when a setup record exists and Restore/Uninstall hasn't removed
--         it since, so a setup after an uninstall never treats your own restored toolbars 1-4 as
--         ReaTooled's old ones
-- v2.4.20 Question windows: the question is the window's title (bold on macOS), not repeated as the
--         text's first line there (on Windows and Linux, where the title is only in the title bar,
--         it's both). The last window: no "ReaTooled is set up" under the title "ReaTooled is installed"; a
--         blank line after "Restart REAPER now to finish?"
-- v2.4.19 Clearer questions: every window asks one yes/no question that its buttons answer
--         (first setup: "Set up now?", then "Ask again next time?"; already set up: "Update?",
--         then "Set up again from scratch instead?"; update: Yes/No; the end: "Restart REAPER
--         now?"). Points to Extensions > ReaTooled
-- v2.4.18 Toolbars: ReaTooled's are 29-32 (they were 1-4), so your own toolbars 1-28 are never
--         replaced. Updating from 3.06 or earlier: ReaTooled's toolbars 1-4 move to 32/30/29/31
--         (your edits kept), the old one-button toolbar 32 goes, your own toolbars 1-4 from
--         before ReaTooled come back, and docked/open toolbars stay where they were. Your own
--         toolbars in 29-32 move to free numbers (with their windows and what opens them). A first
--         setup puts ReaTooled's toolbar windows where they don't take one of yours. Nothing
--         about this is shown; it's noted in Data/ReaTooled/setup_report.txt (for support)
-- v2.4.17 Clearer first message: says ReaTooled replaces REAPER's toolbars, menus, layout and
--         theme (it said "adds"), and how to go back. The last message says how to go back first
-- v2.4.16 Windows: the settings helper is started as before 2.4.15 again. Starting it through a
--         hidden cmd (2.4.15) made REAPER hang while quitting, and the helper didn't run, so the
--         settings weren't applied and REAPER didn't reopen
-- v2.4.15 Windows: the helper that applies settings after REAPER quits no longer shows a black
--         window while REAPER restarts (started through one hidden cmd "start /B")
-- v2.4.14 Tools that couldn't be installed: if GitHub or Codeberg can't be reached, says so
--         plainly (check your connection, proxy or VPN)
-- v2.4.13 A first setup also lists your own main-window shortcuts on keys ReaTooled uses.
--         They start on ReaTooled's (yours still work with the ReaTooled Shortcuts button
--         OFF); "Keep yours" makes your command work with the button ON too. Updates don't
--         ask about these; Shortcut choices lists them. The window groups the keys into
--         Main window and MIDI editor and says what the button changes ("Use ReaTooled's"
--         instead of "Update to ReaTooled's"). The first "Set up ReaTooled now?" is shorter and
--         plainer, the same as the package's Welcome window. The last message is shorter:
--         what's done, the restart, where the backup is and how to undo.
--         If the window can't be shown (ReaImGui not running yet), the last message points to
--         Shortcut choices. The window stays in front of ReaPack's windows
-- v2.4.12 ReaTooled scripts in the Actions list whose file no longer exists are taken out of
--         the list (earlier releases listed some that were never installed). Reports show
--         the right Set up version (it had said 2.3.10)
-- v2.4.11 Updates bring the ReaTooled Shortcuts button's label (the version) up to date even
--         in a toolbar you changed, or one from ReaTooled v2
-- v2.4.10 A test REAPER whose ReaTooled repository points at the dev branch stays on dev
--         (setup no longer switches it back to the release address)
-- v2.4.9 The first "Set up ReaTooled now?" is shorter, with a blank line between the Yes,
--        No and Cancel answers
-- v2.4.8 Clearer messages: the first "Set up ReaTooled now?" says what ReaTooled changes and
--        how to undo it; the "not installed yet" messages point to the ReaTooled installer
--        (ReaTooled.ReaperPkg) and say nothing was changed; if setup stops with an error after
--        the backup, it says where the backup is and how to restore it. The first "Set up
--        ReaTooled now?" has three answers: Yes (set up now), No (don't set up ReaTooled: the
--        ReaTooled Starter stops asking, Data/ReaTooled/starter_off.txt) and Cancel (not now:
--        asked again the next time REAPER opens; closing the window counts as this)
--        Fixed: a setting ReaTooled no longer sets in the mouse modifiers or theme settings is
--        now removed, instead of an "!delete" line being written into reaper-mouse.ini or
--        reaper-themeconfig.ini (lines left there by earlier updates are cleaned out)
--        reaper.ini sections (Data/ReaTooled/Config/reaper_sections_rules.txt says how each
--        setting is treated): window layout is set at a first setup and left alone by
--        updates; ReaTooled's settings (Dynamic Split, Big Clock) are set unless you have
--        your own (one that isn't what this or an earlier ReaTooled installed, see
--        Startup/ReaTooled_Earlier settings.lua), in updates too; list layouts only where
--        you have none. Without the rules file, as before
-- v2.4.7 Shortcuts, buttons, menus and mouse modifiers follow scripts that were replaced by
--        new ReaTooled scripts (listed in Startup/ReaTooled_Renamed scripts.lua)
-- v2.4.6 Window titles in sentence case ("ReaTooled is installed"); no message asks you to
--        close ReaPack's windows (the restart at the end closes them)
-- v2.4.5 Short messages about the tools by other developers: no long lists of names (the window
--        could get taller than the screen, hiding OK). "Set up ReaTooled now?" says ReaPack installs
--        more files first, to follow ReaPack's prompts, and that there's no need to restart REAPER
--        yourself. Names of anything that couldn't be installed go to Data/ReaTooled/setup_report.txt
-- v2.4.4 Installed through ReaPack by hand: the tools by other developers ReaTooled uses are no
--        longer a separate Yes/No warning before setup. "Set up ReaTooled now?" lists them, and after
--        OK, ReaPack installs them and setup carries on by itself (no second question). The package
--        installer's route is unchanged (it installs them itself)
-- v2.4.3 The last message no longer lists the ReaTooled actions left without a shortcut because
--        you kept your own keys (you chose that in the shortcut window; they're still listed in
--        Data/ReaTooled/setup_report.txt, without the blank "0" entries). Installation windows are
--        titled "ReaTooled Installation: ..." (updates "ReaTooled Update: ...")
-- v2.4.2 Each window's title says what it's for (ReaTooled Is Installed, ReaTooled Is Updated,
--        Installing Required Tools, Choose Your Shortcuts, Installation Problem, ...); the last
--        message reads "ReaTooled has been set up successfully". ReaPack's transaction report
--        closes by itself once ReaPack has finished installing the tools ReaTooled uses
-- v2.4.1 With ReaTooled Shortcuts off, turns them back on first, so the backup, the update and
--        the record are of ReaTooled's setup (your own mouse setup is kept for when they go off)
-- v2.4 Tools by other developers that are missing (SWS, js_ReaScriptAPI, ReaImGui, reAAF, the
--      scripts ReaTooled's shortcuts use) are offered first and installed through ReaPack, which
--      records and updates them (ReaTooled_Dependencies lib.lua); Set up then starts again by
--      itself. An extension that's installed but not loaded yet (it loads at the restart) no
--      longer counts as missing. ReaPack isn't called again at the end right after installing
--      (it crashes REAPER while it's finishing); the repository's own setting is enough
-- v2.3.14 Shortcut clashes are remembered (Data/ReaTooled/shortcut_choices.txt): a key you kept
--         as yours isn't asked about again at the next update, as long as it's still your
--         same action against ReaTooled's same action (if ReaTooled maps that key to
--         something new, or you changed it, it's asked again). Earlier choices are listed
--         in the report. "ReaTooled_Shortcut choices" (_G.REATOOLED_UPDATE = "choices")
--         opens the clash window with every remembered choice, both ways: give a kept key
--         to ReaTooled, or give a key you let ReaTooled have back to your own action. If
--         the restart's "Save changes?" is cancelled, it says the update finishes the next
--         time REAPER quits. Shortcut choices closed with nothing changed doesn't restart.
-- v2.3.13 Updates merge preferences more completely: a preference ReaTooled no longer sets is
--         removed (REAPER's default comes back) unless you changed it yourself; preferences
--         that hold several on/off options in one number (Config/update_rules.txt "bits")
--         are merged option by option, so ReaTooled's change to one option arrives even if
--         you changed another; and preferences listed as "always" are set whatever you
--         changed (each one named in the report)
-- v2.3.12 The restart at the end doesn't ask "Save changes?" for a project that's untitled
--         and empty (no tracks, items, markers or regions): there's nothing in it to keep
-- v2.3.11 Started by the package installer (beta), it skips its "Set up ReaTooled now?" question:
--         the installer's own message asked already. Scripts already in the Actions list
--         (ReaPack registers them as it installs them) get ReaTooled's options too, so
--         toggles that keep running end when run again instead of asking "Terminate
--         instances / New instance". After the package installer it leaves ReaPack alone
--         (no repository, no extra synchronize): calling ReaPack while it was finishing
--         crashed REAPER
-- v2.3.10 Toolbar merge: a button is matched by its action (command), not by its action
--         plus label, so a relabelled button stays ONE button: ReaTooled's new label is
--         applied unless the user relabelled it too (then the user's label stays). Before,
--         a button relabelled by both came out twice.
-- v2.3.9 An update doesn't call ReaPack (Update ReaTooled has just used it: calling it again
--        while it might still be busy crashed REAPER on Windows); a full setup still sets
--        up the ReaTooled repository.
-- v2.3.8 macOS: when the process number the helper is given isn't REAPER's (seen on an
--        Intel Mac with Sequoia: "could not tell which REAPER to reopen ()"), the helper
--        finds REAPER from its own path instead, and waits for THAT to quit before
--        writing anything (before, it didn't wait at all in that case).
-- v2.3.7 macOS/Linux restart: the helper is also told where REAPER is (REAPER's own
--        GetExePath), and uses that when it can't tell from the running process; it
--        logs what it found and how it reopened REAPER (Data/ReaTooled/setup_log.txt).
-- v2.3.6 ReaSmoothPlayhead is no longer part of ReaTooled: its ReaPack repository isn't added
--        any more (an existing install of it is left alone).
-- v2.3.5 Update: a toolbar or menu that matches ANY version a ReaTooled release has shipped
--        (Startup/ReaTooled_Earlier toolbars.lua, plus every setup record on this
--        computer) counts as untouched and gets the new version - even when an earlier
--        update didn't reach it (the last record said it was current, so 2.3.3 kept it).
-- v2.3.4 Toolbar merge: a button's own settings (icon_N, tbf_N display flags, any name_N)
--        go with the button (they were left at the old numbers, so after a merge they
--        could land on the wrong button), and ReaTooled's changes to them are applied
--        unless the user changed that setting.
-- v2.3.3 Renamed and removed scripts (Startup/ReaTooled_Renamed scripts.lua): a renamed
--        script keeps its shortcuts, toolbar and menu buttons and mouse modifiers (its
--        old command ID is replaced by the new one everywhere, and its old Actions-list
--        entry goes); a removed script's shortcuts go.
-- v2.3.2 Run by "Update ReaTooled" after the user said yes: goes straight to the update
--        (no second question).
-- v2.3.1 Update: toolbars and menus you changed get ReaTooled's changes merged in, button by
--        button: buttons the new release adds go in after the button they follow in
--        ReaTooled's version (or at the start), buttons it removed go (if you still have
--        them), changed icons follow (unless you changed that icon), and your own
--        buttons, order and removals stay. Listed in the report.
-- v2.3   Update mode. When ReaTooled is already set up, Set up asks whether to Update
--        (keep your own changes and your window layout) or set up again from scratch;
--        "Update ReaTooled" (_G.REATOOLED_UPDATE) goes straight to Update. An update
--        compares three versions of each setting: what ReaTooled installed last time
--        (the record of the last setup or update), what you have now, and the new
--        release. Still as ReaTooled installed it: updated. Changed by you: kept, and
--        listed in the report. Shortcuts as before (the clash window), plus shortcuts
--        the last setup installed count as ReaTooled's. Toolbars and menus: whole
--        toolbars, untouched ones replaced, ones you changed kept (and listed).
--        Preferences, mouse modifiers, theme settings, SWS settings: setting by setting.
--        Script settings: only new ones are added. Cursors and menu sets: replaced unless
--        you changed them. Never touched in an update: screensets, docked windows
--        (ReaImGui), floating toolbar windows, the mousewheel choice.
--        Every setup and update now keeps a full copy of the configuration it applied
--        with its record (applied/config), so the next update knows exactly what
--        ReaTooled installed.
-- v2.2.7 Shortcut clashes are shown together in one window instead of Yes/No/Cancel
--        boxes: each row says "Keep yours" or "Update to ReaTooled's" (Keep yours is
--        the default), any row can be changed until Continue, and the shortcut that loses
--        its key can be given another one there. The final message lists ReaTooled actions
--        left without a shortcut. Without ReaImGui every clashing key is kept as yours.
--        ReaSmoothPlayhead is no longer installed by ReaBoot: Set up adds its ReaPack
--        repository, so it's installed with the rest after the restart, once the ReaTooled
--        theme is in place (an earlier unsaved theme made it report "unsaved changes").
--        Font settings left in reaper.ini by an earlier theme are removed, so the ReaTooled
--        theme's own fonts apply (they're in the backup, and Restore puts them back)
-- v2.2.6 No mousewheel question during setup: the suggested direction for ReaTooled's
--        wheel scripts is saved (from natural scrolling and REAPER's vertical scroll
--        direction), and "Scrolling and zooming" opens once after REAPER restarts so
--        it can be tried and changed there. The theme is no longer switched while REAPER is
--        running (it's selected for the restart), so ReaSmoothPlayhead doesn't report
--        "unsaved changes" during setup. Upgrading from an earlier ReaTooled: shortcuts that
--        still match what that release installed are updated without asking, and old
--        ReaTooled-section shortcuts the current release doesn't use are removed (only if
--        unchanged); only clashes with the user's own shortcuts are asked about.
-- v2.2.5 Adds ReaTooled's MIDI editor shortcuts (clashes are asked about like the others,
--        with the real action names); reads the REAPER window size from [reaper] in any
--        case; clears anything left over from an unfinished
--        setup or restore before preparing its own files
--        Asks which mousewheel direction ReaTooled's wheel scripts should use (on a Mac
--        it checks whether natural scrolling is on and suggests that); keeps the
--        user's choice when Set up runs again
-- v2.2.4 On a brand-new REAPER the window size is added to the ReaTooled screenset
--        after REAPER quits, so the layout always loads (no more screenset note)
-- v2.2.3 Shorter first message
-- v2.2.2 Shorter final message (details in Data/ReaTooled/setup_report.txt); shows
--        "ReaTooled v3..."; preferences merge into [reaper] whatever its case
-- v2.2.1 Keeps the user's REAPER window size and position when the ReaTooled
--        screenset loads (worked out in the background, nothing is saved)
-- v2.2 Saves a record of exactly what it changed (with the backup), so
--      Restore can remove ReaTooled but keep the user's later changes
-- v2.1.2 The helper can also remove files (used by Restore settings from a backup)
-- v2.1.1 Also applies the floating toolbar window settings
-- v2.1 Quits REAPER and reopens the same copy when you click OK; the ReaPack
--      download moves to the first start after setup
-- v2.0.2 Selects the ReaTooled theme properly (lastthemefn5), and reports it
-- v2.0.1 Checks for the configuration by its keymap file
-- v2.0 Applies the whole ReaTooled configuration (no Import configuration needed)
-- v1.0.4 TJF's Coalesce scripts replaced by ReaTooled's own
-- v1.0.3 Checks for TJF's two Coalesce volume scripts too
-- v1.0.2 Checks for Odedd's Project Archiver too
-- v1.0.1 Fixed the call that turns on auto-install in ReaPack
-- v1.0 Initial version
--]]

------------------------------------------------------------
-- SETTINGS
------------------------------------------------------------

local REPO_NAME = "ReaTooled"   -- must match the index name, never change it
local REPO_URL  = "https://raw.githubusercontent.com/BPBaker/ReaTooled/main/index.xml"
-- (a test REAPER pointed at the dev branch, .../dev/index.xml, keeps that address)
do
  local ok, url = false, nil
  if reaper.ReaPack_GetRepositoryInfo then ok, url = reaper.ReaPack_GetRepositoryInfo(REPO_NAME) end
  if ok and type(url) == "string" and url:find("/BPBaker/ReaTooled/dev/", 1, true) then REPO_URL = url end
end

-- reaper.ini font settings that belong to the theme
local THEME_FONT_KEYS = { "lb_font", "lb_font2", "mi_font", "tl_font", "trans_font" }
for i = 0, 15 do THEME_FONT_KEYS[#THEME_FONT_KEYS + 1] = "user_font" .. i end

-- The ReaTooled keymap section (Main (alt-16) = 16)
local KEY_SECTION = 16

-- Extensions ReaTooled needs: { name, an API function that only exists when it's installed }
local EXTENSIONS = {   -- (name, an API function it adds, the start of its file name in UserPlugins)
  { "SWS/S&M extension", "CF_GetSWSVersion",        "reaper_sws" },
  { "js_ReaScriptAPI",   "JS_ReaScriptAPI_Version", "reaper_js_ReaScriptAPI" },
  { "ReaImGui",          "ImGui_CreateContext",     "reaper_imgui" },
}

-- Folders copied from the configuration into REAPER's folder.
-- overwrite = false: a file the user already has with the same name is kept.
local FOLDERS = {
  { name = "Cursors",          overwrite = true  },
  { name = "MenuSets",         overwrite = true  },
  { name = "FXChains",         overwrite = false },
  { name = "ProjectTemplates", overwrite = false },
  { name = "TrackTemplates",   overwrite = false },
}

------------------------------------------------------------
-- (No need to edit below this line)
------------------------------------------------------------

local TITLE        = "Set up ReaTooled"
local RES          = reaper.GetResourcePath():gsub("\\", "/")
-- (this script's own version, from its header, so reports and records can't go stale)
local SETUP_VER    = (function()
  local f = io.open(RES .. "/Scripts/ReaTooled/Startup/ReaTooled_Set up ReaTooled.lua", "rb")
  local head = f and f:read(400) or ""
  if f then f:close() end
  return head:match("@version%s+([%d%.]+)") or "2.4.12"
end)()
local CONFIG       = RES .. "/Data/ReaTooled/Config"
local PENDING      = RES .. "/Data/ReaTooled/Pending"
local BACKUP_ROOT  = RES .. "/Data/ReaTooled/Backups"
local FIRST_BACKUP = BACKUP_ROOT .. "/Before ReaTooled"
local HOOK_SCRIPT  = RES .. "/Scripts/ReaTooled/Startup/ReaTooled_Install startup hook.lua"
local IS_WIN       = reaper.GetOS():match("Win") ~= nil

------------------------------------------------------------
-- Files
------------------------------------------------------------

local function exists(path) return reaper.file_exists(path) end

local function read_file(path)
  local f = io.open(path, "rb")
  if not f then return nil end
  local d = f:read("*all")
  f:close()
  return d
end

local function write_file(path, data)
  local folder = path:match("^(.*)/[^/]+$")
  if folder then reaper.RecursiveCreateDirectory(folder, 0) end
  local f = io.open(path, "wb")
  if not f then return false end
  f:write(data)
  f:close()
  return true
end

-- Before the restart: an untitled project with nothing in it (no tracks, items, markers or
-- regions) is replaced by an empty one without asking, so quitting doesn't ask "Save
-- changes?" about it (startup scripts can mark it changed: grid, cursor...)
local function discard_empty_project()
  local _, path = reaper.EnumProjects(-1)
  if path and path ~= "" then return end
  if reaper.CountTracks(0) > 0 or reaper.CountMediaItems(0) > 0 then return end
  local _, nm, nr = reaper.CountProjectMarkers(0)
  if (nm or 0) + (nr or 0) > 0 then return end
  if reaper.IsProjectDirty and reaper.IsProjectDirty(0) == 0 then return end
  local blank = RES .. "/Data/ReaTooled/empty project.RPP"
  if not write_file(blank, "<REAPER_PROJECT 0.1 \"7.0\" 0\n>\n") then return end
  reaper.Main_openProject("noprompt:template:" .. blank)   -- (as a template: stays untitled)
end

local function copy_file(src, dst)
  local data = read_file(src)
  if not data then return false end
  return write_file(dst, data)
end

local function lines_of(text)
  local out = {}
  for line in ((text or "") .. "\n"):gmatch("(.-)\r?\n") do out[#out + 1] = line end
  if out[#out] == "" then out[#out] = nil end
  return out
end

-- Every file under a folder, as paths relative to that folder
local function list_files(root, rel, out)
  out = out or {}
  local dir = rel and (root .. "/" .. rel) or root
  reaper.EnumerateFiles(dir, -1)
  reaper.EnumerateSubdirectories(dir, -1)
  local i = 0
  while true do
    local name = reaper.EnumerateFiles(dir, i)
    if not name then break end
    if name ~= ".DS_Store" then out[#out + 1] = rel and (rel .. "/" .. name) or name end
    i = i + 1
  end
  i = 0
  while true do
    local sub = reaper.EnumerateSubdirectories(dir, i)
    if not sub then break end
    list_files(root, rel and (rel .. "/" .. sub) or sub, out)
    i = i + 1
  end
  return out
end

------------------------------------------------------------
-- INI files: { pre = {lines before the first section}, order = {names}, sec = {name = {lines}} }
------------------------------------------------------------

local function ini_parse(text)
  local ini = { pre = {}, order = {}, sec = {} }
  local cur
  for _, line in ipairs(lines_of(text)) do
    local name = line:match("^%[(.-)%]%s*$")
    if name then
      cur = name
      if not ini.sec[cur] then
        ini.sec[cur] = {}
        ini.order[#ini.order + 1] = cur
      end
    elseif not line:match("^;") then
      if cur then
        if line ~= "" then table.insert(ini.sec[cur], line) end
      elseif line ~= "" then
        table.insert(ini.pre, line)
      end
    end
  end
  return ini
end

local function ini_text(ini)
  local out = {}
  for _, l in ipairs(ini.pre) do out[#out + 1] = l end
  for _, name in ipairs(ini.order) do
    if #out > 0 then out[#out + 1] = "" end
    out[#out + 1] = "[" .. name .. "]"
    for _, l in ipairs(ini.sec[name]) do out[#out + 1] = l end
  end
  return table.concat(out, "\n") .. "\n"
end

-- Replace whole sections of 'target' with the ones in 'patch'
-- (sections listed in key_merge are merged key by key instead; a patch line "!delete key"
-- removes that key, and a section left empty goes). Stray "!delete" lines an earlier
-- version wrote into the file are cleaned out.
local function ini_merge(target_text, patch_text, key_merge)
  local t, p = ini_parse(target_text or ""), ini_parse(patch_text or "")
  key_merge = key_merge or {}
  local emptied = {}
  for _, name in ipairs(p.order) do
    if not t.sec[name] then
      t.sec[name] = {}
      t.order[#t.order + 1] = name
    end
    if key_merge[name] then
      local dels = {}
      for _, l in ipairs(p.sec[name]) do
        local d = l:match("^!delete (.+)$")
        if d then dels[d] = true end
      end
      local kept = {}
      for _, l in ipairs(t.sec[name]) do
        local k = l:match("^([^=]+)=")
        if not (k and dels[k]) then kept[#kept + 1] = l end
      end
      t.sec[name] = kept
      local idx = {}
      for i, l in ipairs(t.sec[name]) do
        local k = l:match("^([^=]+)=")
        if k then idx[k] = i end
      end
      for _, l in ipairs(p.sec[name]) do
        if not l:match("^!delete ") then
          local k = l:match("^([^=]+)=")
          if k and idx[k] then t.sec[name][idx[k]] = l else table.insert(t.sec[name], l) end
        end
      end
      if next(dels) and #t.sec[name] == 0 then emptied[name] = true end
    else
      local kept = {}
      for _, l in ipairs(p.sec[name]) do
        if not l:match("^!delete ") then kept[#kept + 1] = l end
      end
      t.sec[name] = kept
    end
  end
  for name, lines in pairs(t.sec) do
    local kept, stray = {}, false
    for _, l in ipairs(lines) do
      if l:match("^!delete ") then stray = true else kept[#kept + 1] = l end
    end
    if stray then
      t.sec[name] = kept
      if #kept == 0 then emptied[name] = true end
    end
  end
  if next(emptied) then
    local order = {}
    for _, name in ipairs(t.order) do
      if emptied[name] then t.sec[name] = nil else order[#order + 1] = name end
    end
    t.order = order
  end
  return ini_text(t)
end

------------------------------------------------------------
-- Native actions, found by exact name (command numbers are only a first guess)
------------------------------------------------------------

local function find_cmd(name, guess)
  if guess and reaper.kbd_getTextFromCmd(guess, 0) == name then return guess end
  for id = 1, 65535 do
    if reaper.kbd_getTextFromCmd(id, 0) == name then return id end
  end
  return nil
end

------------------------------------------------------------
-- The helper that finishes the job after REAPER quits
------------------------------------------------------------

local HELPER_SH = [=[
#!/bin/sh
# ReaTooled setup helper (macOS / Linux). Written by "Set up ReaTooled".
# Waits for REAPER to quit, then copies and merges the prepared files.
RES="$1"
PID="$2"
RELAUNCH="$3"
EXEDIR="$4"   # REAPER's own idea of where it is (GetExePath), as a fallback
P="$RES/Data/ReaTooled/Pending"
LOG="$RES/Data/ReaTooled/setup_log.txt"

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
echo "=== helper started $(date): pid '$PID', process '$EXE', exe dir '$EXEDIR'" >> "$LOG" 2>&1
if [ -n "$PID" ]; then
  while kill -0 "$PID" 2>/dev/null; do sleep 1; done
elif [ -n "$EXE" ]; then
  # (no process number at all: wait while anything runs from REAPER's path)
  while ps -axo args= 2>/dev/null | awk -v e="$EXE" '$0 == e || index($0, e " ") == 1 { f = 1 } END { exit !f }'; do sleep 1; done
else
  echo "could not find REAPER's process: waiting 20 seconds for it to quit" >> "$LOG" 2>&1
  sleep 20
fi
sleep 2

MERGE_AWK='
function addkeys(s,   i, k) {
  for (i = 1; i <= kc[s]; i++) {
    k = keys[s, i]
    if (!((s SUBSEP k) in done)) { print val[s SUBSEP k]; done[s SUBSEP k] = 1 }
  }
}
BEGIN {
  sec = ""
  while ((getline line < PATCH) > 0) {
    sub(/\r$/, "", line)
    if (line ~ /^;/ || line == "") continue
    if (line ~ /^\[.*\]$/) {
      name = substr(line, 2, length(line) - 2)
      sec = tolower(name)   # REAPER ignores case in section names ([reaper] = [REAPER])
      if (!(sec in seen)) { seen[sec] = 1; order[++n] = sec; shown[sec] = name }
      continue
    }
    if (substr(line, 1, 8) == "!delete ") { del[sec SUBSEP substr(line, 9)] = 1; continue }
    eq = index(line, "=")
    if (eq == 0) continue
    k = substr(line, 1, eq - 1)
    if (!((sec SUBSEP k) in val)) keys[sec, ++kc[sec]] = k
    val[sec SUBSEP k] = line
  }
  close(PATCH)
  cur = ""
}
{
  sub(/\r$/, "")
  if ($0 ~ /^\[.*\]$/) {
    if (cur != "" && (cur in seen)) addkeys(cur)
    cur = tolower(substr($0, 2, length($0) - 2))
    present[cur] = 1
    print
    next
  }
  eq = index($0, "=")
  if (eq > 0 && (cur in seen)) {
    k = substr($0, 1, eq - 1)
    if ((cur SUBSEP k) in del) next
    if ((cur SUBSEP k) in val) {
      if (!((cur SUBSEP k) in done)) { print val[cur SUBSEP k]; done[cur SUBSEP k] = 1 }
      next
    }
  }
  print
}
END {
  if (cur != "" && (cur in seen)) addkeys(cur)
  for (i = 1; i <= n; i++) {
    s = order[i]
    if (!(s in present)) { print ""; print "[" shown[s] "]"; addkeys(s) }
  }
}'

WINDOW_AWK='
BEGIN {
  insec = 0
  while ((getline l < INI) > 0) {
    sub(/\r$/, "", l)
    if (l ~ /^\[/) { insec = (tolower(l) ~ /^\[reaper\]/) }
    else if (insec) { eq = index(l, "="); if (eq > 0) v[substr(l, 1, eq - 1)] = substr(l, eq + 1) }
  }
  close(INI)
  ok = (v["wnd_w"] + 0 > 100 && v["wnd_h"] + 0 > 100)
  if (ok) {
    x = v["wnd_x"] + 0; y = v["wnd_y"] + 0
    n[1] = x; n[2] = y; n[3] = x + v["wnd_w"]; n[4] = y + v["wnd_h"]
    hex = ""; sum = 0
    for (i = 1; i <= 4; i++) {
      q = n[i]; if (q < 0) q += 4294967296
      for (j = 0; j < 4; j++) { b = q % 256; hex = hex sprintf("%02X", b); sum += b; q = int(q / 256) }
    }
    hex = hex sprintf("%02X", sum % 256)
    st = (v["wnd_state"] == "" ? 0 : v["wnd_state"])
  }
}
function add() { if (cur == "sset0" && ok && !has) { print "mainwnd_rect=" hex; print "mainwnd_status=" st; has = 1 } }
{ sub(/\r$/, "") }
/^\[/ { add(); cur = substr($0, 2, length($0) - 2); has = 0; print; next }
cur == "sset0" && /^mainwnd_rect=/ { has = 1 }
{ print }
END { add() }'

{
  echo "=== ReaTooled setup helper: $(date)"
  ok=1
  if [ -f "$P/remove.txt" ]; then
    while IFS= read -r rel || [ -n "$rel" ]; do
      [ -z "$rel" ] && continue
      if [ ! -e "$RES/$rel" ] || rm -f "$RES/$rel"; then echo "removed $rel"; else echo "FAILED  remove $rel"; ok=0; fi
    done < "$P/remove.txt"
  fi
  if [ -f "$P/copy.txt" ]; then
    while IFS= read -r rel || [ -n "$rel" ]; do
      [ -z "$rel" ] && continue
      mkdir -p "$(dirname "$RES/$rel")"
      if cp -f "$P/files/$rel" "$RES/$rel"; then echo "copied  $rel"; else echo "FAILED  copy $rel"; ok=0; fi
    done < "$P/copy.txt"
  fi
  if [ -f "$P/merge.txt" ]; then
    while IFS= read -r rel || [ -n "$rel" ]; do
      [ -z "$rel" ] && continue
      [ -f "$RES/$rel" ] || : > "$RES/$rel"
      if awk -v PATCH="$P/merge/$rel" "$MERGE_AWK" "$RES/$rel" > "$RES/$rel.rt_tmp" \
         && mv -f "$RES/$rel.rt_tmp" "$RES/$rel"; then
        echo "merged  $rel"
      else
        echo "FAILED  merge $rel"; ok=0; rm -f "$RES/$rel.rt_tmp"
      fi
    done < "$P/merge.txt"
  fi
  if [ -f "$P/screenset_window.txt" ]; then
    # REAPER has just saved its window size (wnd_x/y/w/h in reaper.ini): put
    # it into screenset #1, as left/top/right/bottom 4-byte numbers + check byte
    S="$RES/reaper-screensets.ini"
    if [ -f "$S" ] && awk -v INI="$RES/reaper.ini" "$WINDOW_AWK" "$S" > "$S.rt_tmp" && mv -f "$S.rt_tmp" "$S"; then
      echo "window size added to screenset #1"
    else
      rm -f "$S.rt_tmp"; echo "could not add the window size to screenset #1"
    fi
  fi
  if [ "$ok" = 1 ]; then
    mv "$P" "$RES/Data/ReaTooled/Applied $(date +%Y-%m-%d_%H%M%S)"
    echo "done"
  else
    echo "Some files failed. They will be tried again the next time REAPER starts and quits."
  fi
  if [ "$RELAUNCH" = 1 ]; then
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
  fi
} >> "$LOG" 2>&1
]=]

local HELPER_PS1 = [=[
# ReaTooled setup helper (Windows). Written by "Set up ReaTooled".
# Waits for REAPER to quit, then copies and merges the prepared files.
param([string]$Res, [string]$Exe, [string]$Relaunch = "0")
$P   = Join-Path $Res "Data\ReaTooled\Pending"
$Log = Join-Path $Res "Data\ReaTooled\setup_log.txt"
$Utf8 = New-Object System.Text.UTF8Encoding $false
# (a first line now, so a helper that started but never finished still leaves a trace)
try { [IO.File]::AppendAllLines($Log, [string[]]@("=== ReaTooled setup helper started " + (Get-Date) + ": waiting for $Exe to quit"), $Utf8) } catch { }

while (Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $Exe }) {
  Start-Sleep -Seconds 1
}
Start-Sleep -Seconds 2

function Merge-Ini([string]$target, [string]$patch) {
  $order = New-Object System.Collections.ArrayList
  $vals = @{}; $keyOrder = @{}; $dels = @{}
  $sec = ""
  foreach ($line in [IO.File]::ReadAllLines($patch, $Utf8)) {
    $line = $line.TrimEnd("`r")
    if ($line -eq "" -or $line.StartsWith(";")) { continue }
    if ($line -match '^\[(.*)\]$') {
      $sec = $Matches[1]
      if (-not $keyOrder.ContainsKey($sec)) { [void]$order.Add($sec); $keyOrder[$sec] = New-Object System.Collections.ArrayList }
      continue
    }
    if ($line.StartsWith("!delete ")) { $dels["$sec`0" + $line.Substring(8)] = 1; continue }
    $eq = $line.IndexOf("=")
    if ($eq -lt 1) { continue }
    $k = $line.Substring(0, $eq)
    if (-not $vals.ContainsKey("$sec`0$k")) { [void]$keyOrder[$sec].Add($k) }
    $vals["$sec`0$k"] = $line
  }
  $out = New-Object System.Collections.ArrayList
  $done = @{}; $present = @{}
  $cur = ""
  $lines = @()
  if (Test-Path -LiteralPath $target) { $lines = [IO.File]::ReadAllLines($target, $Utf8) }
  function Add-Keys($s) {
    foreach ($k in $keyOrder[$s]) {
      if (-not $done.ContainsKey("$s`0$k")) { [void]$out.Add($vals["$s`0$k"]); $done["$s`0$k"] = 1 }
    }
  }
  foreach ($line in $lines) {
    $line = $line.TrimEnd("`r")
    if ($line -match '^\[(.*)\]$') {
      if ($cur -ne "" -and $keyOrder.ContainsKey($cur)) { Add-Keys $cur }
      $cur = $Matches[1]; $present[$cur] = 1
      [void]$out.Add($line); continue
    }
    $eq = $line.IndexOf("=")
    if ($eq -gt 0 -and $keyOrder.ContainsKey($cur)) {
      $k = $line.Substring(0, $eq)
      if ($dels.ContainsKey("$cur`0$k")) { continue }
      if ($vals.ContainsKey("$cur`0$k")) {
        if (-not $done.ContainsKey("$cur`0$k")) { [void]$out.Add($vals["$cur`0$k"]); $done["$cur`0$k"] = 1 }
        continue
      }
    }
    [void]$out.Add($line)
  }
  if ($cur -ne "" -and $keyOrder.ContainsKey($cur)) { Add-Keys $cur }
  foreach ($s in $order) {
    if (-not $present.ContainsKey($s)) { [void]$out.Add(""); [void]$out.Add("[$s]"); Add-Keys $s }
  }
  [IO.File]::WriteAllLines($target, [string[]]$out, $Utf8)
}

$ok = $true
$logLines = New-Object System.Collections.ArrayList
[void]$logLines.Add("=== ReaTooled setup helper: " + (Get-Date))
$removeList = Join-Path $P "remove.txt"
if (Test-Path -LiteralPath $removeList) {
  foreach ($rel in [IO.File]::ReadAllLines($removeList, $Utf8)) {
    if ($rel -eq "") { continue }
    $dst = Join-Path $Res ($rel -replace '/', '\')
    try {
      if (Test-Path -LiteralPath $dst) { Remove-Item -LiteralPath $dst -Force -ErrorAction Stop }
      [void]$logLines.Add("removed $rel")
    } catch { [void]$logLines.Add("FAILED  remove $rel : $_"); $ok = $false }
  }
}
$copyList = Join-Path $P "copy.txt"
if (Test-Path -LiteralPath $copyList) {
  foreach ($rel in [IO.File]::ReadAllLines($copyList, $Utf8)) {
    if ($rel -eq "") { continue }
    $r = $rel -replace '/', '\'
    $dst = Join-Path $Res $r
    try {
      New-Item -ItemType Directory -Force -Path (Split-Path $dst) | Out-Null
      Copy-Item -LiteralPath (Join-Path (Join-Path $P "files") $r) -Destination $dst -Force -ErrorAction Stop
      [void]$logLines.Add("copied  $rel")
    } catch { [void]$logLines.Add("FAILED  copy $rel : $_"); $ok = $false }
  }
}
$mergeList = Join-Path $P "merge.txt"
if (Test-Path -LiteralPath $mergeList) {
  foreach ($rel in [IO.File]::ReadAllLines($mergeList, $Utf8)) {
    if ($rel -eq "") { continue }
    $r = $rel -replace '/', '\'
    try {
      Merge-Ini (Join-Path $Res $r) (Join-Path (Join-Path $P "merge") $r)
      [void]$logLines.Add("merged  $rel")
    } catch { [void]$logLines.Add("FAILED  merge $rel : $_"); $ok = $false }
  }
}
$winFlag = Join-Path $P "screenset_window.txt"
$ss = Join-Path $Res "reaper-screensets.ini"
if ((Test-Path -LiteralPath $winFlag) -and (Test-Path -LiteralPath $ss)) {
  # REAPER has just saved its window size: put it into screenset #1
  try {
    $v = @{}; $inSec = $false
    foreach ($l in [IO.File]::ReadAllLines((Join-Path $Res "reaper.ini"), $Utf8)) {
      if ($l -match '^\[(.*)\]') { $inSec = ($Matches[1] -eq "reaper") }
      elseif ($inSec -and $l.IndexOf("=") -gt 0) { $v[$l.Substring(0, $l.IndexOf("="))] = $l.Substring($l.IndexOf("=") + 1) }
    }
    if ([int]$v["wnd_w"] -gt 100 -and [int]$v["wnd_h"] -gt 100) {
      $x = [int]$v["wnd_x"]; $y = [int]$v["wnd_y"]
      $bytes = @()
      foreach ($n in @($x, $y, ($x + [int]$v["wnd_w"]), ($y + [int]$v["wnd_h"]))) { $bytes += [BitConverter]::GetBytes([int32]$n) }
      $sum = 0; foreach ($b in $bytes) { $sum += $b }
      $hex = (($bytes | ForEach-Object { $_.ToString("X2") }) -join "") + ($sum % 256).ToString("X2")
      $state = if ($v["wnd_state"]) { $v["wnd_state"] } else { "0" }
      $out = New-Object System.Collections.ArrayList
      $cur = ""; $has = $false
      $addRect = { if ($cur -eq "sset0" -and -not $has) { [void]$out.Add("mainwnd_rect=$hex"); [void]$out.Add("mainwnd_status=$state"); $script:has = $true } }
      foreach ($l in [IO.File]::ReadAllLines($ss, $Utf8)) {
        if ($l -match '^\[(.*)\]') { & $addRect; $cur = $Matches[1]; $has = $false; [void]$out.Add($l); continue }
        if ($cur -eq "sset0" -and $l.StartsWith("mainwnd_rect=")) { $has = $true }
        [void]$out.Add($l)
      }
      & $addRect
      [IO.File]::WriteAllLines($ss, [string[]]$out, $Utf8)
      [void]$logLines.Add("window size added to screenset #1")
    }
  } catch { [void]$logLines.Add("could not add the window size to screenset #1: $_") }
}
if ($ok) {
  Rename-Item -LiteralPath $P -NewName ("Applied " + (Get-Date -Format "yyyy-MM-dd_HHmmss"))
  [void]$logLines.Add("done")
} else {
  [void]$logLines.Add("Some files failed. They will be tried again the next time REAPER starts and quits.")
}
if ($Relaunch -eq "1" -and (Test-Path -LiteralPath $Exe)) {
  [void]$logLines.Add("reopening $Exe")
  Start-Process -FilePath $Exe -WorkingDirectory (Split-Path $Exe)
}
[IO.File]::AppendAllLines($Log, [string[]]$logLines, $Utf8)
]=]

-- Starts the helper in the background. It waits for THIS REAPER to quit.
local function launch_helper(relaunch)
  local r = relaunch and "1" or "0"
  if IS_WIN then
    local ps1 = PENDING .. "/helper.ps1"
    if not write_file(ps1, HELPER_PS1) then return false end
    local exe = reaper.GetExePath():gsub("/", "\\") .. "\\reaper.exe"
    local cmd = 'powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "' ..
                ps1:gsub("/", "\\") .. '" -Res "' .. RES:gsub("/", "\\") .. '" -Exe "' .. exe .. '" -Relaunch ' .. r
    -- (Started without waiting, so it outlives REAPER. Not through a hidden cmd: REAPER then hung
    -- while quitting and the helper didn't run, 2.4.15. PowerShell hides its own window)
    reaper.ExecProcess(cmd, -1)
  else
    local sh = PENDING .. "/helper.sh"
    if not write_file(sh, HELPER_SH) then return false end
    -- $PPID is REAPER itself (the shell os.execute starts is REAPER's child). "set -m" puts the
    -- helper in its own process group: newer macOS ends REAPER's whole group when it quits, and
    -- nohup only shields it from the hangup signal (where /bin/sh is dash, set -m does nothing)
    local exedir = (reaper.GetExePath() or ""):gsub('"', '')
    os.execute('set -m 2>/dev/null; nohup /bin/sh "' .. sh .. '" "' .. RES .. '" "$PPID" ' .. r .. ' "' .. exedir .. '" >/dev/null 2>&1 &')
  end
  return true
end

-- Other ReaTooled scripts use this to start the helper for files they prepared
-- in Pending: the startup script (a helper that never got to run) and
-- Restore settings from a backup ({ relaunch = true } reopens REAPER).
if _G.REATOOLED_RELAUNCH_HELPER then
  local opt = _G.REATOOLED_RELAUNCH_HELPER
  _G.REATOOLED_RELAUNCH_HELPER = nil
  if exists(PENDING .. "/copy.txt") or exists(PENDING .. "/merge.txt") or exists(PENDING .. "/remove.txt") then
    local started = launch_helper(type(opt) == "table" and opt.relaunch)
    if type(opt) == "table" then opt.started = started end
  end
  return
end

-- Window titles: each says what the window is for
local T_PROBLEM = "ReaTooled Installation: Problem"
local T_TOOLS   = "ReaTooled Installation: Required Tools"
local T_CHOICES = "ReaTooled: Shortcut Conflicts"
local T_UPDATE  = "Update ReaTooled"

local function msg(text, buttons, title)
  return reaper.ShowMessageBox(text, title or TITLE, buttons or 0)
end
-- A question window: the question is its title. macOS shows the title in bold above the text, so
-- the text starts with the explanation; Windows and Linux show it only in the title bar, so the
-- question is the text's first line there too.
local IS_MAC_OS = reaper.GetOS():find("OSX") ~= nil or reaper.GetOS():find("mac") ~= nil
local function ask(question, body, buttons)
  return reaper.ShowMessageBox(IS_MAC_OS and body or (question .. "\n\n" .. body), question, buttons)
end

------------------------------------------------------------
-- 1. Checks
------------------------------------------------------------

if not reaper.APIExists("ReaPack_AddSetRepository") then
  msg("ReaPack is not installed, so ReaTooled can't be set up. Nothing has been changed.\n\n" ..
      "To install ReaTooled, drag the ReaTooled.ReaperPkg file from your ReaTooled download onto " ..
      "REAPER (or double-click it). It installs ReaPack and everything else, then sets up ReaTooled.", 0, T_PROBLEM)
  return
end

if not exists(CONFIG .. "/keymap.ini") then
  msg("The ReaTooled configuration isn't installed yet, so ReaTooled can't be set up. " ..
      "Nothing has been changed.\n\n" ..
      "To install it, drag the ReaTooled.ReaperPkg file from your ReaTooled download onto REAPER " ..
      "(or double-click it).\n\n" ..
      "If you installed ReaTooled through ReaPack instead: in Extensions > ReaPack > Browse " ..
      "packages, install \"ReaTooled Config\" and \"ReaTooled Themes\", then run \"Set up " ..
      "ReaTooled\" again.", 0, T_PROBLEM)
  return
end
local CONFIG_VER = (read_file(CONFIG .. "/version.txt") or ""):match("[%d%.]+") or ""
-- What people see: "3.08_2026.1214.1004" (release.txt: the label, then the number it belongs to);
-- the number where there's no matching release.txt
local CONFIG_LABEL = CONFIG_VER
do
  local label, n = (read_file(CONFIG .. "/release.txt") or ""):match("^%s*(%S+)%s+(%d[%d%.]*)")
  if label and n == CONFIG_VER then CONFIG_LABEL = label end
end

local keymap_text = read_file(CONFIG .. "/keymap.ini") or ""

-- Windows and Linux differences: shortcuts of ReaTooled's (made on a Mac) that don't fit there
-- aren't installed. KEY_DROPPED: section -> command ID -> true, to remove what an earlier setup
-- put in (3a).
--  - Control+* (32, typed "*"): REAPER can't combine the Windows key with a typed "*", so it put it
--    on Shift+8 or NumPad *, where it replaced ReaTooled's Jump to time window
--  - Windows: the horizontal wheel (216) and Shift+horizontal wheel (220) "reversed" (977 main,
--    40660 MIDI editor) is the macOS direction; REAPER's own horizontal scrolling is used instead
local KEY_DROPPED, SCROLL_DROPPED = {}, {}
local WIN_HWHEEL = { ["216"] = true, ["220"] = true }
local WIN_HSCROLL_REV = { ["977"] = true, ["40660"] = true }
if not IS_MAC_OS then
  local keep = {}
  for line in (keymap_text .. "\n"):gmatch("(.-)\r?\n") do
    local flags, key, cmd, sec = line:match("^KEY (%d+) (%d+) (%S+) (%d+)")
    flags = tonumber(flags)
    if flags == 32 and key == "42" then
      KEY_DROPPED[sec] = KEY_DROPPED[sec] or {}
      KEY_DROPPED[sec][cmd:gsub("^_", "")] = true
    elseif IS_WIN and flags == 255 and WIN_HWHEEL[key] and WIN_HSCROLL_REV[cmd] then
      SCROLL_DROPPED[key .. "|" .. sec .. "|" .. cmd] = true
    else
      keep[#keep + 1] = line
    end
  end
  keymap_text = table.concat(keep, "\n") .. "\n"
end

------------------------------------------------------------
-- 1b. Tools by other developers that ReaTooled uses: any that are missing are installed through
-- ReaPack once you've clicked OK to set up (once per REAPER session; not right after the package
-- installer, which has just done it). When ReaPack has finished, Set up starts again by itself.
------------------------------------------------------------
local DEPS
do
  local ok_d, d = pcall(dofile, RES .. "/Scripts/ReaTooled/Startup/ReaTooled_Dependencies lib.lua")
  if ok_d and type(d) == "table" then DEPS = d end
end
-- (a manual ReaPack install: they're installed after you click OK at "Set up ReaTooled now?",
-- without a separate question; not in Shortcut choices, and not after the package installer)
local DEPS_NEED = {}
if DEPS and _G.REATOOLED_PACKAGE_CONFIRMED ~= true and _G.REATOOLED_UPDATE ~= "choices" and
    reaper.GetExtState("ReaTooled", "DepsAsked") ~= "1" then
  DEPS_NEED = DEPS.quick_missing()
end

-- Install them through ReaPack, then start Set up again, already confirmed (update: the update
-- goes on; setup: setup goes on)
local function install_deps_then_again(update)
  reaper.SetExtState("ReaTooled", "DepsAsked", "1", false)   -- (once a session: no loop if one fails)
  local SELF = (debug.getinfo(1, "S").source or ""):match("^@(.+)$")
  local function again()
    if update then _G.REATOOLED_UPDATE = "confirmed" else _G.REATOOLED_SETUP_CONFIRMED = true end
    local ok_s, err_s = pcall(dofile, SELF)
    _G.REATOOLED_SETUP_CONFIRMED = nil
    if not ok_s then msg("Set up ReaTooled couldn't start again:\n\n" .. tostring(err_s) ..
      "\n\nNothing in your settings has been changed yet. Restart REAPER and run \"Set up " ..
      "ReaTooled\" again.", 0, T_PROBLEM) end
  end
  DEPS.install({ list = DEPS_NEED, on_done = function(r)
    local failed = {}
    for _, n in ipairs(r.failed) do failed[#failed + 1] = "  " .. n end
    -- ReaPack must have completely finished (its report closed) before Set up goes on
    local quiet
    local function wait_reapack()
      -- (ReaPack's transaction report closes by itself: only its restart notice needs a click)
      if DEPS.close_report then DEPS.close_report() end
      local busy = DEPS.reapack_busy()
      if busy == nil then   -- (no js_ReaScriptAPI to see ReaPack's windows: ask)
        msg((#failed > 0 and (#failed .. " tool(s) couldn't be installed.\n\n") or "") ..
          "When ReaPack has finished, click OK to " ..
          "continue setting up ReaTooled.", 0, T_TOOLS)
        return again()
      end
      if busy then quiet = nil
      elseif not quiet then quiet = reaper.time_precise()
      elseif reaper.time_precise() - quiet >= 1 then
        if #failed > 0 then
          local reach = DEPS.unreachable_text and DEPS.unreachable_text(r)
          msg(#failed .. " tool(s) by other developers couldn't be installed, so the shortcuts that use " ..
            "them won't work yet. Setup carries on.\n\n" .. (reach or ("A site didn't answer. To try " ..
            "again later, restart REAPER and run \"Set up ReaTooled\" again.")), 0, T_PROBLEM)
        end
        return again()
      end
      reaper.defer(wait_reapack)
    end
    reaper.defer(wait_reapack)
  end })
end

local missing = {}
for _, ext in ipairs(#DEPS_NEED == 0 and EXTENSIONS or {}) do
  -- (installed but not loaded yet counts: it loads at the restart at the end)
  if not reaper.APIExists(ext[2]) and not (DEPS and DEPS.quick_has_file(ext[3])) then
    missing[#missing + 1] = "  " .. ext[1]
  end
end
-- Scripts by other developers that the shortcuts, menus and mouse modifiers use
for _, line in ipairs(#DEPS_NEED == 0 and lines_of(keymap_text) or {}) do
  if line:match("^SCR ") then
    local path = line:match('"([^"]+)"%s*$') or line:match("(%S+)%s*$")
    if path and not path:match("^ReaTooled/") and not exists(RES .. "/Scripts/" .. path) then
      missing[#missing + 1] = "  " .. path:match("([^/]+)$")
    end
  end
end

local first_run = not exists(FIRST_BACKUP .. "/backup_info.txt")

------------------------------------------------------------
-- 1a. Already set up? The record of the last setup or update is the baseline:
-- what ReaTooled installed then. Update mode compares against it.
------------------------------------------------------------

local function latest_record()
  local best_key, best_dir
  reaper.EnumerateSubdirectories(BACKUP_ROOT, -1)
  local i = 0
  while true do
    local d = reaper.EnumerateSubdirectories(BACKUP_ROOT, i)
    if not d then break end
    if exists(BACKUP_ROOT .. "/" .. d .. "/applied/record.txt") then
      local key = (d == "Before ReaTooled") and "0000" or d   -- (the others are dated)
      if not best_key or key > best_key then best_key, best_dir = key, BACKUP_ROOT .. "/" .. d .. "/applied" end
    end
    i = i + 1
  end
  return best_dir
end

local BASE_REC = latest_record()
-- Set up now? Only if Restore or Uninstall hasn't removed it since (they clear SetupVersion but
-- keep the backups and their records). Not set up: a first setup, with no baseline
if BASE_REC and not reaper.HasExtState("ReaTooled", "SetupVersion") then BASE_REC = nil end
local BASE_VER = BASE_REC and ((read_file(BASE_REC .. "/record.txt") or ""):match("\nConfig ([%d%.]+)") or "") or ""
local BASE_LABEL = BASE_REC and (read_file(BASE_REC .. "/record.txt") or ""):match("\nRelease (%S+)") or BASE_VER

local function ver_newer(a, b)   -- is version a newer than b?
  local x, y = {}, {}
  for n in (a or ""):gmatch("%d+") do x[#x + 1] = tonumber(n) end
  for n in (b or ""):gmatch("%d+") do y[#y + 1] = tonumber(n) end
  for i = 1, math.max(#x, #y) do
    if (x[i] or 0) ~= (y[i] or 0) then return (x[i] or 0) > (y[i] or 0) end
  end
  return false
end

-- A configuration file as the last setup/update applied it (nil if unknown). Records
-- from 2.3 on keep a full copy (config/); earlier ones kept the parts Restore needs.
local BASE_MAP = {
  ["menus.ini"] = "sections/reaper-menu.ini", ["themeconfig.ini"] = "sections/reaper-themeconfig.ini",
  ["mouse.ini"] = "keys/reaper-mouse.ini", ["extstate.ini"] = "keys/reaper-extstate.ini",
}
local function base_file(name)
  if not BASE_REC then return nil end
  local full = read_file(BASE_REC .. "/config/" .. name)
  if full then return full end
  if BASE_MAP[name] then return read_file(BASE_REC .. "/" .. BASE_MAP[name]) end
  local sws = name:match("^sws/(.+)$")
  if sws then return read_file(BASE_REC .. "/keys/" .. sws) end
  return nil
end
-- reaper.ini as applied: the record's merged preferences, with the full preference
-- files where the record has them (an update records only what it changed)
local function base_prefs()
  if not BASE_REC then return nil end
  local out = { read_file(BASE_REC .. "/keys/reaper.ini") or "" }
  for _, name in ipairs({ "prefs.ini", "prefs_offline.ini" }) do
    local t = read_file(BASE_REC .. "/config/" .. name)
    if t then out[#out + 1] = t end
  end
  return table.concat(out, "\n")
end
-- Shortcuts as applied: the full keymap, or the KEY lines the record says were added
local function base_keymap()
  if not BASE_REC then return nil end
  local full = read_file(BASE_REC .. "/config/keymap.ini")
  if full then return full end
  local out = {}
  for _, l in ipairs(lines_of(read_file(BASE_REC .. "/kb.txt") or "")) do
    local k = l:match("^[+=] (KEY .*)$")
    if k then out[#out + 1] = k end
  end
  return table.concat(out, "\n")
end

local UPDATE = false
-- (Shortcut choices: an update showing every remembered shortcut choice)
local CHOICES_MODE = _G.REATOOLED_UPDATE == "choices"
local CONFIRMED = _G.REATOOLED_UPDATE == "confirmed" or CHOICES_MODE   -- (Update ReaTooled asked already)
-- (started again after installing the tools above, from a setup you'd already said OK to)
local SETUP_CONFIRMED = _G.REATOOLED_SETUP_CONFIRMED == true
_G.REATOOLED_SETUP_CONFIRMED = nil
if CHOICES_MODE and not BASE_REC then
  _G.REATOOLED_UPDATE = nil
  msg("ReaTooled isn't set up yet, so there are no shortcut conflicts to change.\n\n" ..
      "Run \"Set up ReaTooled\" first.", 0, T_CHOICES)
  return
end
-- Set up already: a newer version is an update (asked below); the same version is a reset
local RESET_CONFIRMED = false
if BASE_REC then
  if _G.REATOOLED_UPDATE then
    UPDATE = true
  elseif SETUP_CONFIRMED then
    UPDATE = false   -- (you chose to reset, before the tools were installed)
  elseif BASE_VER == "" or ver_newer(CONFIG_VER, BASE_VER) then
    UPDATE = true    -- (the update question comes below)
  else
    local deps = #DEPS_NEED > 0 and ("\n\nReaTooled also needs a few more files (free tools by other " ..
      "developers). After you click Yes, ReaPack downloads and installs them, then the reset carries " ..
      "on by itself. If ReaPack shows any messages, just click OK.") or ""
    if ask("Reset ReaTooled to its original settings?",
      "ReaTooled" .. (CONFIG_VER ~= "" and (" v" .. CONFIG_LABEL) or "") .. " is already set up. This puts " ..
      "ReaTooled's toolbars, shortcuts, mouse behavior and layout back the way ReaTooled ships them, as " ..
      "on a first setup. If any of your own key commands use the same keys, you choose which to keep.\n\n" ..
      "Your current setup is backed up first, so you can undo this later. REAPER restarts at the end." ..
      deps, 4) ~= 6 then return end
    UPDATE = false
    RESET_CONFIRMED = true
  end
end
_G.REATOOLED_UPDATE = nil

-- The first question: its title (intro_q) and its text (intro)
local intro_q = "Set up ReaTooled" .. (CONFIG_VER ~= "" and (" v" .. CONFIG_LABEL) or "") .. " now?"
local intro = "ReaTooled replaces REAPER's toolbars, menus, layout and theme with its own, and adds " ..
  "Pro Tools-style key commands, mouse behavior and some preferences.\n\n" ..
  "Your current setup is backed up first. To go back at any time, choose " ..
  "Extensions > ReaTooled > Restore settings from a backup. If any of your own key commands use the same keys, you " ..
  "choose which to keep."

if #missing > 0 then
  intro = #missing .. " tool(s) by other developers that ReaTooled uses aren't installed, so the " ..
    "shortcuts that use them won't work yet. To try again, restart REAPER and run \"Set up ReaTooled\" " ..
    "again (they're listed in Data/ReaTooled/setup_report.txt once setup has finished).\n\n" .. intro
end

if UPDATE then
  intro = (#missing > 0 and (#missing .. " tool(s) by other developers that ReaTooled uses aren't installed, " ..
    "so the shortcuts that use them won't work yet (they're listed in Data/ReaTooled/setup_report.txt once setup has finished).\n\n") or "") ..
    "Your current settings are backed up first. Your own changes and your window layout are kept. " ..
    "If any new ReaTooled shortcuts clash with yours, you choose which to keep, then REAPER restarts."
end
if UPDATE then
  intro_q = "Update ReaTooled" .. (BASE_VER ~= "" and (" from v" .. BASE_LABEL) or "") .. " to v" .. CONFIG_LABEL .. "?"
end
-- The tools by other developers still to install: installed first, after this OK
if #DEPS_NEED > 0 then
  intro = intro .. "\n\nReaTooled also needs a few more files (free tools by other developers). After " ..
    "you click Yes, ReaPack downloads and installs them, then " .. (UPDATE and "the update" or "setup") ..
    " carries on by itself. If ReaPack shows any messages, just click OK. There's no need to " ..
    "restart REAPER yourself: " .. (UPDATE and "the update" or "setup") .. " restarts it for you at the end."
end
-- (the package installer asked already; or you did, before the tools were installed)
local FROM_PACKAGE = _G.REATOOLED_PACKAGE_CONFIRMED == true and not UPDATE
local STARTER_OFF = RES .. "/Data/ReaTooled/starter_off.txt"
if not ((UPDATE and CONFIRMED) or FROM_PACKAGE or SETUP_CONFIRMED or RESET_CONFIRMED) then
  if UPDATE then
    if ask(intro_q, intro, 4) ~= 6 then return end   -- Yes / No
  else
    -- Yes / No; after No: ask again next time? (closing a window counts as No, then the
    -- harmless "ask again")
    local a = ask(intro_q, intro .. "\n\nREAPER restarts at the end.", 4)
    local never = false
    if a ~= 6 then
      never = ask("Ask about setting up ReaTooled again next time?",
        "Yes: you'll be asked the next time REAPER opens.\n\n" ..
        "No: don't ask again. You can set it up any time from Extensions > ReaTooled > Set up ReaTooled.",
        4) == 7
    end
    if never then
      reaper.RecursiveCreateDirectory(RES .. "/Data/ReaTooled", 0)
      write_file(STARTER_OFF, "Written by Set up ReaTooled: you chose not to set up ReaTooled, so the " ..
        "ReaTooled Starter won't start it by itself. Choose Extensions > ReaTooled > Set up ReaTooled " ..
        "to set it up.\n")
      os.remove(RES .. "/Data/ReaTooled/package_installed.txt")   -- (installing the package again asks again)
      msg("ReaTooled won't ask again, and nothing was changed.\n\nTo set it up later, choose " ..
        "Extensions > ReaTooled > Set up ReaTooled.", 0, TITLE)
      return
    elseif a ~= 6 then
      os.remove(STARTER_OFF)   -- (not now: asked again at the next start, even after a restore)
      return
    end
  end
end
if #DEPS_NEED > 0 then install_deps_then_again(UPDATE); return end

------------------------------------------------------------
-- 1a. ReaTooled Shortcuts off (your own mouse modifiers in place): back on first, so
-- what's backed up, updated and recorded is ReaTooled's setup. Your own mouse setup
-- is kept, for the next time shortcuts go off.
------------------------------------------------------------
if reaper.GetExtState("ReaTooled", "MouseSetup") == "off" then
  local toggle = RES .. "/Scripts/ReaTooled/Toggles/ReaTooled_Toggle ReaTooled Shortcuts.lua"
  local cmd = exists(toggle) and reaper.AddRemoveReaScript(true, 0, toggle, true) or 0
  if cmd ~= 0 and reaper.GetToggleCommandState(cmd) ~= 1 then
    reaper.Main_OnCommand(cmd, 0)
  else
    local ok, tools = pcall(dofile, RES .. "/Scripts/ReaTooled/Tools/ReaTooled_Tools lib.lua")
    if ok and type(tools) == "table" and tools.mouse_setup_on then tools.mouse_setup_on() end
  end
end

------------------------------------------------------------
-- 1b. Mousewheel direction for ReaTooled's wheel scripts (zoom, pitch,
-- take volume, peaks gain). Nothing is asked here: the suggested direction is
-- saved, and "Scrolling and zooming" opens once after REAPER restarts so the
-- user can try it and change it. REAPER's own scroll settings are not changed.
-- Already chosen (Set up run before, or toggled) -> kept as it is.
------------------------------------------------------------

local wheel_invert = reaper.GetExtState("ReaTooled", "WheelInvert")
local wheel_note
if wheel_invert == "0" or wheel_invert == "1" then
  wheel_note = "kept as you had it"
else
  -- macOS natural scrolling is the global setting com.apple.swipescrolldirection
  -- (missing = macOS default, which is natural scrolling on)
  local natural = false
  if reaper.GetOS():match("^OSX") or reaper.GetOS():match("^macOS") then
    local out = reaper.ExecProcess('/usr/bin/defaults read -g com.apple.swipescrolldirection', 3000) or ""
    local code, value = out:match("^(%-?%d+)\n(.*)$")
    if code == "0" then natural = (value or ""):match("%d") ~= "0" else natural = true end
  end
  -- REAPER's "Reverse vertical scroll" (multitouch & 512) flips the wheel too
  local ok, mt = reaper.get_config_var_string("multitouch")
  local vrev = (math.floor(tonumber(ok and mt or "") or 0) & 512) ~= 0
  wheel_invert = (natural ~= vrev) and "1" or "0"
  wheel_note = "suggested from " .. (natural and "natural" or "standard") .. " scrolling" ..
    (vrev and " and REAPER's reversed vertical scroll" or "")
end

------------------------------------------------------------
-- 2. Backup
------------------------------------------------------------

local backup_dir = (first_run and not UPDATE) and FIRST_BACKUP or (BACKUP_ROOT .. "/" .. os.date("%Y-%m-%d_%H%M%S"))
local backup_failed = {}

local function backup_file(rel)
  local src = RES .. "/" .. rel
  if exists(src) and not copy_file(src, backup_dir .. "/" .. rel) then
    backup_failed[#backup_failed + 1] = rel
  end
end

-- Every file in the resource folder, the startup script, and the folders we write into
reaper.EnumerateFiles(RES, -1)
do
  local i = 0
  while true do
    local name = reaper.EnumerateFiles(RES, i)
    if not name then break end
    if not name:lower():match("%.log$") then backup_file(name) end
    i = i + 1
  end
end
backup_file("Scripts/__startup.lua")
for _, rel in ipairs(list_files(RES .. "/ReaImGui")) do backup_file("ReaImGui/" .. rel) end
for _, f in ipairs(FOLDERS) do
  for _, rel in ipairs(list_files(CONFIG .. "/files/" .. f.name)) do
    backup_file(f.name .. "/" .. rel)   -- only the files we might replace
  end
end

if #backup_failed == 0 then
  write_file(backup_dir .. "/backup_info.txt",
    "ReaTooled backup\nDate: " .. os.date("%Y-%m-%d %H:%M:%S") ..
    "\nREAPER: " .. reaper.GetAppVersion() .. "\nReaTooled config: " .. CONFIG_LABEL .. " (" .. CONFIG_VER .. ")\n")
end
if #backup_failed > 0 or not exists(backup_dir .. "/backup_info.txt") then
  msg("The backup did not finish, so nothing was changed.\n\nCould not copy:\n  " ..
      table.concat(backup_failed, "\n  ") .. "\n\nBackup folder:\n" .. backup_dir, 0,
      UPDATE and "ReaTooled Update: Problem" or T_PROBLEM)
  return
end

------------------------------------------------------------
-- 3. Keymap merge (asks about clashes)
------------------------------------------------------------

local function kb_fields(line)
  local out, i, n = {}, 1, #line
  while i <= n do
    local c = line:sub(i, i)
    if c == " " or c == "\t" then
      i = i + 1
    elseif c == "#" then
      break
    elseif c == '"' then
      local j = line:find('"', i + 1, true) or (n + 1)
      out[#out + 1] = line:sub(i + 1, j - 1)
      i = j + 1
    else
      local j = line:find("[ \t]", i) or (n + 1)
      out[#out + 1] = line:sub(i, j - 1)
      i = j
    end
  end
  return out
end

local function norm_id(id)
  if not id or id == "" then return id end
  if id:match("^%d+$") then return id end
  return (id:sub(1, 1) == "_") and id or ("_" .. id)
end

-- What the user sees for a shortcut ("Cmd+Opt+K"), taken from REAPER's own comment
local function key_label(line)
  local f = kb_fields(line)
  local midi = tonumber(f[5]) ~= KEY_SECTION and "MIDI editor: " or ""
  local keys = line:match("#%s*[^:]+:%s*(.-)%s*:")
  if keys and keys ~= "" then return midi .. keys end
  return midi .. "key " .. tostring(f[3]) .. " (modifiers " .. tostring(f[2]) .. ")"
end

local user_kb_text = read_file(RES .. "/reaper-kb.ini") or ""
local user_lines = lines_of(user_kb_text)

local our_names = {}   -- command ID -> name, for the clash prompts
local our_scr, our_act, our_key = {}, {}, {}
for _, line in ipairs(lines_of(keymap_text)) do
  if not line:match("^;") and line ~= "" then
    local f = kb_fields(line)
    if f[1] == "SCR" then
      our_scr[#our_scr + 1] = { id = norm_id(f[4]), line = line }
      our_names[norm_id(f[4])] = f[5]
    elseif f[1] == "ACT" then
      our_act[#our_act + 1] = { id = norm_id(f[4]), line = line }
      our_names[norm_id(f[4])] = f[5]
    elseif f[1] == "KEY" then
      our_key[#our_key + 1] = { k = f[2] .. "|" .. f[3] .. "|" .. f[5], cmd = f[4], line = line }
    end
  end
end

------------------------------------------------------------
-- 3a. Renamed and removed scripts. Startup/ReaTooled_Renamed scripts.lua lists them:
-- { ["Folder/Old name.lua"] = "Folder/New name.lua", ["Folder/Gone.lua"] = false }
-- (paths within Scripts/ReaTooled/). The old command ID (from the user's Actions list)
-- becomes the new one (from the configuration) in shortcuts, toolbars, menus and
-- mouse modifiers.
------------------------------------------------------------

local ID_MAP, ID_GONE = {}, {}   -- old command ID (no "_") -> new ID / true
do
  local RENAMES = {}
  local path = RES .. "/Scripts/ReaTooled/Startup/ReaTooled_Renamed scripts.lua"
  if exists(path) then
    local ok, t = pcall(dofile, path)
    if ok and type(t) == "table" then RENAMES = t end
  end
  if next(RENAMES) then
    local function script_path(f) return (f[#f] or ""):gsub("\\", "/") end
    local new_id = {}
    for _, s in ipairs(our_scr) do
      local f = kb_fields(s.line)
      new_id[script_path(f)] = (s.id or ""):gsub("^_", "")
    end
    local keep = {}
    for _, line in ipairs(user_lines) do
      local f = kb_fields(line)
      local drop = false
      if f[1] == "SCR" then
        local full = script_path(f)
        local rel = full:match("^ReaTooled/(.+)$")
        local to
        if rel then to = RENAMES[rel]
        else to = RENAMES["/" .. full]; if to == false then to = nil end end   -- (another developer's script, replaced by ours)
        local old = (f[4] or ""):gsub("^_", "")
        if to == false then
          ID_GONE[old] = true; drop = true
        elseif to and new_id["ReaTooled/" .. to] and new_id["ReaTooled/" .. to] ~= old then
          ID_MAP[old] = new_id["ReaTooled/" .. to]; drop = true   -- (the new script's line is added)
        end
      end
      if not drop then keep[#keep + 1] = line end
    end
    user_lines = keep
  end
end

-- Command IDs in a text (keymap, menus, mouse modifiers) with the renames applied
local function renamed(text)
  if not text or not next(ID_MAP) then return text end
  for old, new in pairs(ID_MAP) do
    text = text:gsub("_" .. old .. "%f[^%w]", "_" .. new)
  end
  return text
end
do  -- the user's shortcuts: renamed ones point at the new script, removed ones go
  local keep = {}
  for _, line in ipairs(user_lines) do
    local f = kb_fields(line)
    if not (f[1] == "KEY" and ID_GONE[(f[4] or ""):gsub("^_", "")]) then keep[#keep + 1] = renamed(line) end
  end
  user_lines = keep
end
-- ReaTooled scripts in the Actions list whose file is gone (earlier releases listed some that
-- were never installed): taken out of the list, so nothing points at a missing script
local dead_scripts = 0
do
  local keep = {}
  for _, line in ipairs(user_lines) do
    local f = kb_fields(line)
    local p = f[1] == "SCR" and (f[6] or ""):gsub("\\", "/") or ""
    if p:match("^ReaTooled/") and not reaper.file_exists(RES .. "/Scripts/" .. p) then
      dead_scripts = dead_scripts + 1
    else
      keep[#keep + 1] = line
    end
  end
  user_lines = keep
end

-- (Windows and Linux: what an earlier setup put in from the shortcuts above that aren't installed
-- there. Control+*: its action on any key ReaTooled doesn't give it, in ReaTooled's own section.
-- The reversed horizontal wheel: on those two wheels only.)
local our_key_cmd = {}   -- "modifiers|key|section|command" ReaTooled installs here
for _, k in ipairs(our_key) do our_key_cmd[k.k .. "|" .. norm_id(k.cmd)] = true end
local function dropped_leftover(f)
  if f[1] ~= "KEY" or not f[4] then return false end
  local cmd = norm_id(f[4]):gsub("^_", "")
  local d = KEY_DROPPED[f[5]]
  if d and d[cmd] and not our_key_cmd[f[2] .. "|" .. f[3] .. "|" .. f[5] .. "|" .. norm_id(f[4])] then
    return true
  end
  return f[2] == "255" and SCROLL_DROPPED[f[3] .. "|" .. f[5] .. "|" .. cmd] == true
end

local user_scr, user_act, user_key = {}, {}, {}
local win_removed = {}   -- user line -> true
for i, line in ipairs(user_lines) do
  local f = kb_fields(line)
  if f[1] == "SCR" then user_scr[norm_id(f[4])] = i
  elseif f[1] == "ACT" then user_act[norm_id(f[4])] = i
  elseif f[1] == "KEY" and dropped_leftover(f) then win_removed[i] = true
  elseif f[1] == "KEY" then user_key[f[2] .. "|" .. f[3] .. "|" .. f[5]] = { i = i, cmd = f[4] } end
end

local function command_name(cmd, line)
  if our_names[norm_id(cmd)] then return our_names[norm_id(cmd)] end
  -- REAPER writes the action's name at the end of each shortcut line
  -- ("# Section : Keys : [OVERRIDE DEFAULT : ]Name"; names use ": " without a space before)
  local comment = line and line:match("#%s*(.*)$")
  if comment then
    local parts = {}
    for part in (comment .. " : "):gmatch("(.-) : ") do parts[#parts + 1] = part end
    local i = 3
    if parts[i] == "OVERRIDE DEFAULT" then i = i + 1 end
    local named = parts[i] and table.concat(parts, " : ", i):match("^%s*(.-)%s*$")
    if named and named ~= "" and named ~= "DISABLED DEFAULT" then return named end
  end
  local f = line and kb_fields(line) or {}
  local section = 0
  if tonumber(f[5]) and tonumber(f[5]) ~= KEY_SECTION and reaper.SectionFromUniqueID then
    section = reaper.SectionFromUniqueID(tonumber(f[5])) or 0
  end
  local id = tonumber(cmd) or reaper.NamedCommandLookup(cmd)
  local name = (id and id ~= 0) and reaper.kbd_getTextFromCmd(id, section) or ""
  return name ~= "" and name or cmd
end

-- Shortcuts earlier ReaTooled releases installed ("modifiers|key|section" -> command IDs).
-- A user shortcut that still matches one of them wasn't the user's choice.
local LEGACY = {}
do
  local path = RES .. "/Scripts/ReaTooled/Startup/ReaTooled_Earlier shortcuts.lua"
  if exists(path) then
    local ok, t = pcall(dofile, path)
    if ok and type(t) == "table" then LEGACY = t end
  end
end
-- (and the ones the last setup or update installed)
do
  for _, line in ipairs(lines_of(renamed(base_keymap()) or "")) do
    local f = kb_fields(line)
    if f[1] == "KEY" and f[4] then
      local key = f[2] .. "|" .. f[3] .. "|" .. f[5]
      LEGACY[key] = LEGACY[key] or {}
      LEGACY[key][norm_id(f[4])] = true
    end
  end
end
local function from_earlier_release(key, cmd)
  return LEGACY[key] ~= nil and LEGACY[key][norm_id(cmd)] == true
end

local replace_line, add_scr, add_act, add_key, conflicts = {}, {}, {}, {}, {}
local remove_line, legacy_updated, legacy_removed = {}, 0, 0
local platform_removed = 0
for i in pairs(win_removed) do remove_line[i] = true; platform_removed = platform_removed + 1 end
for _, s in ipairs(our_scr) do
  if not user_scr[s.id] then
    add_scr[#add_scr + 1] = s.line
  else
    -- Already in the Actions list (ReaPack or a package registers scripts as it installs
    -- them), but without ReaTooled's options, e.g. "end the script when run again" for
    -- toggles that keep running: use ReaTooled's line
    local mine = kb_fields(user_lines[user_scr[s.id]])[2]
    local ours = kb_fields(s.line)[2]
    if ours ~= mine and tonumber(ours) and tonumber(ours) ~= 4 then replace_line[user_scr[s.id]] = s.line end
  end
end
for _, a in ipairs(our_act) do
  if user_act[a.id] then replace_line[user_act[a.id]] = a.line else add_act[#add_act + 1] = a.line end
end
local midi_conflicts = 0
for _, k in ipairs(our_key) do
  local u = user_key[k.k]
  if not u then
    add_key[#add_key + 1] = k.line
  elseif norm_id(u.cmd) ~= norm_id(k.cmd) then
    if from_earlier_release(k.k, u.cmd) then
      -- an earlier ReaTooled's shortcut, unchanged by the user: update it
      replace_line[u.i] = k.line
      legacy_updated = legacy_updated + 1
    else
      conflicts[#conflicts + 1] = { k = k, u = u }
      if tonumber(k.k:match("([^|]+)$")) ~= KEY_SECTION then midi_conflicts = midi_conflicts + 1 end
    end
  end
end

-- Old ReaTooled-section shortcuts the current release doesn't use (scripts it
-- replaced, keys it unmapped): removed, but only if the user hasn't changed them.
-- REAPER's main section and global hotkeys are left alone.
do
  local ours_keys = {}
  for _, k in ipairs(our_key) do ours_keys[k.k] = true end
  for key, u in pairs(user_key) do
    if not ours_keys[key] and tonumber(key:match("([^|]+)$")) == KEY_SECTION
       and from_earlier_release(key, u.cmd) then
      remove_line[u.i] = true
      legacy_removed = legacy_removed + 1
    end
  end
end

------------------------------------------------------------
-- 3a+. Remembered shortcut choices (Data/ReaTooled/shortcut_choices.txt, one line per
-- clash: "kept" or "ours", the key, the user's action, ReaTooled's action).
--   kept: the user kept their own action on the key. The same clash (same key, same two
--         actions) isn't asked about again in an update.
--   ours: the user gave the key to ReaTooled. Not a clash any more, but listed in
--         Shortcut choices so the key can be given back.
-- A choice that no longer matches (ReaTooled maps the key to something else now, or the
-- user changed it) is forgotten, so that clash is asked about as new.
------------------------------------------------------------

local CHOICES_FILE = RES .. "/Data/ReaTooled/shortcut_choices.txt"
local remembered_kept, remembered_ours = 0, 0
do
  local remembered = { kept = {}, ours = {} }
  for _, l in ipairs(lines_of(read_file(CHOICES_FILE) or "")) do
    local kind, k, u, o = l:match("^(%a+)\t([^\t]+)\t([^\t]+)\t([^\t]+)$")
    if kind and remembered[kind] then
      remembered[kind][k] = { u = renamed(norm_id(u)), o = renamed(norm_id(o)) }
    end
  end
  for _, c in ipairs(conflicts) do
    local r = remembered.kept[c.k.k]
    if r and r.u == norm_id(c.u.cmd) and r.o == norm_id(c.k.cmd) then
      c.remembered = "kept"
      remembered_kept = remembered_kept + 1
    end
  end
  -- (in key order, so the window lists them the same way each time)
  local keys = {}
  for k in pairs(remembered.ours) do keys[#keys + 1] = k end
  table.sort(keys)
  for _, k in ipairs(keys) do
    local r = remembered.ours[k]
    local u = user_key[k]
    if u and not remove_line[u.i] and not replace_line[u.i] and norm_id(u.cmd) == r.o then
      for _, ok in ipairs(our_key) do
        if ok.k == k and norm_id(ok.cmd) == r.o then
          local mods, key, section = k:match("^([^|]+)|([^|]+)|([^|]+)$")
          conflicts[#conflicts + 1] = { k = ok, remembered = "ours",
            u = { i = u.i, cmd = r.u, line = string.format("KEY %s %s %s %s", mods, key, r.u, section) } }
          remembered_ours = remembered_ours + 1
          break
        end
      end
    end
  end
end

-- 3a++. Your main-window shortcuts on keys ReaTooled uses. ReaTooled's shortcuts live in
-- their own keymap (alt-16), which the ReaTooled Shortcuts button turns on and off, so these
-- aren't lost: yours still work with the button OFF. Listed (starting on ReaTooled's) so you
-- can choose to have yours with the button ON too. Only at a first setup and in Shortcut
-- choices: updates don't ask about them. Keeping yours puts your command on that key in
-- ReaTooled's keymap; after that it's an ordinary choice (remembered as "kept"). Giving it to
-- ReaTooled is remembered as "ours", so Shortcut choices can give it back.
local main_clashes = 0
if not UPDATE or CHOICES_MODE then
  local listed = {}
  for _, c in ipairs(conflicts) do listed[c.k.k] = true end
  for _, k in ipairs(our_key) do
    local mods, key, section = k.k:match("^([^|]+)|([^|]+)|([^|]+)$")
    if tonumber(section) == KEY_SECTION and not listed[k.k] then
      local mk = mods .. "|" .. key .. "|0"
      local u = user_key[mk]
      local here = user_key[k.k]   -- (ReaTooled's line already in your keymap: Shortcut choices)
      if u and norm_id(u.cmd) ~= "0" and norm_id(u.cmd) ~= norm_id(k.cmd)
         and not from_earlier_release(mk, u.cmd)
         and (not here or norm_id(here.cmd) == norm_id(k.cmd)) then
        conflicts[#conflicts + 1] = { k = k, main = true, ours_i = here and here.i,
          u = { cmd = u.cmd, line = user_lines[u.i] } }
        listed[k.k] = true
        main_clashes = main_clashes + 1
      end
    end
  end
end

-- Saved once the setup goes ahead (not without ReaImGui, where nothing was asked)
local function save_choices()
  local out = { "# ReaTooled shortcut choices (written by Set up ReaTooled; change them with",
                "# \"ReaTooled_Shortcut choices\"). kept/ours <tab> key <tab> your action <tab> ReaTooled's" }
  for _, c in ipairs(conflicts) do
    out[#out + 1] = table.concat({ c.update and "ours" or "kept", c.k.k, norm_id(c.u.cmd), norm_id(c.k.cmd) }, "\t")
  end
  write_file(CHOICES_FILE, table.concat(out, "\n") .. "\n")
end

------------------------------------------------------------
-- 3b. Clashes: one window lists them all. Each starts on "Keep yours";
-- any row can be changed until Continue, and the shortcut that loses its key
-- can be given another one.
------------------------------------------------------------

local use_ours, kept, rekeyed = 0, 0, 0
local left_without = {}    -- ReaTooled actions left without a shortcut (names)
local gave_away = {}       -- the user's actions whose key went to ReaTooled (names)

local function short_name(name)
  return ((name or ""):gsub("^Script: ", ""):gsub("%.lua$", ""))
end

for _, c in ipairs(conflicts) do
  c.key_text   = key_label(c.k.line)
  -- (a key given to ReaTooled earlier: its line names ReaTooled's action, not the user's)
  c.yours_name = short_name(command_name(c.u.cmd, c.u.line or user_lines[c.u.i]))
  c.ours_name  = short_name(command_name(c.k.cmd, c.k.line))
  if norm_id(c.k.cmd) == "0" then c.ours_name = "Nothing (ReaTooled turns this key off)" end
  -- default: keep yours (or what was chosen before). Your main-window shortcuts start on
  -- ReaTooled's: yours still work with the ReaTooled Shortcuts button OFF
  c.update     = (c.remembered == "ours") or (c.main == true)
  c.was_update = c.update
  -- An update doesn't ask again about a choice already made; Shortcut choices and a
  -- setup from scratch show them all
  c.hidden     = (c.remembered ~= nil) and UPDATE and not CHOICES_MODE
  c.section    = c.k.k:match("([^|]+)$")
  -- Another key can only be given to keyboard shortcuts (not mousewheel or MIDI)
  c.keyboard   = (tonumber(c.k.k:match("^([^|]+)")) or 255) < 128
end

-- Keys a new shortcut can't use: everything in the merged shortcut list
local function owner_of(kstr, except_row, except_side)
  for _, c in ipairs(conflicts) do
    if c.k.k == kstr then return c.update and c.ours_name or c.yours_name end
  end
  for _, k in ipairs(our_key) do
    if k.k == kstr then return short_name(command_name(k.cmd, k.line)) end
  end
  local u = user_key[kstr]
  if u and not remove_line[u.i] then return short_name(command_name(u.cmd, user_lines[u.i])) end
  for _, c in ipairs(conflicts) do
    for _, side in ipairs({ "alt_ours", "alt_yours" }) do
      local a = c[side]
      if a and a.k == kstr and not (c == except_row and side == except_side) then
        -- only the side that is in use counts
        if (side == "alt_ours" and not c.update) or (side == "alt_yours" and c.update) then
          return side == "alt_ours" and c.ours_name or c.yours_name
        end
      end
    end
  end
end

local given_back = 0   -- keys given back to the user's own action (Shortcut choices)
local function apply_choices()
  for _, c in ipairs(conflicts) do
    local alt
    if c.main then
      -- (your main-window shortcut stays as it is either way)
      if c.update then
        use_ours = use_ours + 1
        alt = c.alt_yours
        if alt then
          add_key[#add_key + 1] = string.format("KEY %d %d %s %s", alt.flags, alt.key, c.u.cmd, c.section)
        end
      else
        kept = kept + 1
        local mods, key = c.k.k:match("^([^|]+)|([^|]+)|")
        local mine = string.format("KEY %s %s %s %s", mods, key, c.u.cmd, c.section)
        if c.ours_i then
          replace_line[c.ours_i] = mine
        else
          for i, l in ipairs(add_key) do if l == c.k.line then add_key[i] = mine; break end end
        end
        alt = c.alt_ours
        if alt then
          add_key[#add_key + 1] = string.format("KEY %d %d %s %s", alt.flags, alt.key, c.k.cmd, c.section)
        else
          left_without[#left_without + 1] = c.ours_name
        end
      end
    elseif c.remembered == "ours" then
      -- the key is ReaTooled's already
      if c.update then
        alt = c.alt_yours
        if alt then
          add_key[#add_key + 1] = string.format("KEY %d %d %s %s", alt.flags, alt.key, c.u.cmd, c.section)
        end
      else
        replace_line[c.u.i] = c.u.line   -- (back to the user's action)
        given_back = given_back + 1
        alt = c.alt_ours
        if alt then
          add_key[#add_key + 1] = string.format("KEY %d %d %s %s", alt.flags, alt.key, c.k.cmd, c.section)
        else
          left_without[#left_without + 1] = c.ours_name
        end
      end
    elseif c.update then
      replace_line[c.u.i] = c.k.line
      use_ours = use_ours + 1
      alt = c.alt_yours
      if alt then
        add_key[#add_key + 1] = string.format("KEY %d %d %s %s", alt.flags, alt.key, c.u.cmd, c.section)
      else
        gave_away[#gave_away + 1] = c.yours_name
      end
    else
      kept = kept + 1
      alt = c.alt_ours
      if alt then
        add_key[#add_key + 1] = string.format("KEY %d %d %s %s", alt.flags, alt.key, c.k.cmd, c.section)
      else
        left_without[#left_without + 1] = c.ours_name
      end
    end
    if alt then rekeyed = rekeyed + 1 end
  end
end

------------------------------------------------------------
-- Update mode: three-way merges (last applied / yours now / new release)
------------------------------------------------------------

local upd = { menus_updated = {}, menus_kept = {}, menus_merged = {}, keys_updated = 0, keys_kept = 0, kept_names = {},
              files_kept = 0, ext_added = 0, keys_removed = 0, forced_names = {} }

-- How updates merge preferences (Config/update_rules.txt, written by the export):
--   bits <key>    several on/off options in one number: merged option by option
--   always <key>  ReaTooled's value is set even if the user changed it
local function update_rules()
  local r = { bits = {}, always = {} }
  for _, l in ipairs(lines_of(read_file(CONFIG .. "/update_rules.txt") or "")) do
    local kind, k = l:match("^%s*(%a+)%s+(%S+)")
    if kind and r[kind] then r[kind][k] = true end
  end
  return r
end

-- Three-way merge of a bit-flag number: the options ReaTooled changed since the
-- baseline are applied, except the ones the user changed themselves
local function bits_merge(user, base, new)
  user, base, new = math.tointeger(tonumber(user)), math.tointeger(tonumber(base)), math.tointeger(tonumber(new))
  if not (user and base and new) then return nil end
  local apply = (base ~ new) & ~(user ~ base)
  return (user & ~apply) | (new & apply)
end

local function same_value(a, b)
  if a == b then return true end
  if a == nil or b == nil then return false end
  local na, nb = tonumber(a), tonumber(b)
  if na and nb then return math.abs(na - nb) < 1e-9 * math.max(1, math.abs(na)) end
  return false
end

local function sorted_lines(lines)
  local t = {}
  for _, l in ipairs(lines or {}) do t[#t + 1] = l end
  table.sort(t)
  return table.concat(t, "\n")
end

-- key=value lines of an ini section, as a table
local function kv(lines)
  local t = {}
  for _, l in ipairs(lines or {}) do
    local k, v = l:match("^([^=]+)=(.*)$")
    if k then t[k] = v end
  end
  return t
end

-- The patch to merge (key by key) into the user's file: a key is set where the user
-- still has what ReaTooled installed last time (or doesn't have it); kept where the
-- user changed it. 'label' names the file in the report.
local function three_way_patch(user_text, new_text, base_text, label)
  local u, n, b = ini_parse(user_text or ""), ini_parse(new_text or ""), ini_parse(base_text or "")
  local out = { pre = {}, order = {}, sec = {} }
  for _, name in ipairs(n.order) do
    local uk, bk = kv(u.sec[name]), kv(b.sec[name])
    local lines = {}
    for _, l in ipairs(n.sec[name]) do
      local k, v = l:match("^([^=]+)=(.*)$")
      if k then
        local cur = uk[k]
        if same_value(cur, v) then
          -- already so
        elseif cur == nil or (bk[k] ~= nil and same_value(cur, bk[k])) then
          lines[#lines + 1] = l
          upd.keys_updated = upd.keys_updated + 1
        else
          upd.keys_kept = upd.keys_kept + 1
          if #upd.kept_names < 40 then upd.kept_names[#upd.kept_names + 1] = label .. " [" .. name .. "] " .. k end
        end
      end
    end
    if #lines > 0 then out.sec[name] = lines; out.order[#out.order + 1] = name end
  end
  -- Keys ReaTooled set last time but no longer does: removed (back to the default),
  -- unless the user changed them
  for _, name in ipairs(b.order) do
    local uk, nk = kv(u.sec[name]), kv(n.sec[name])
    local dels = {}
    for _, l in ipairs(b.sec[name]) do
      local k, bv = l:match("^([^=]+)=(.*)$")
      if k and nk[k] == nil and uk[k] ~= nil and same_value(uk[k], bv) then
        dels[#dels + 1] = "!delete " .. k
        upd.keys_removed = upd.keys_removed + 1
      end
    end
    if #dels > 0 then
      if not out.sec[name] then out.sec[name] = {}; out.order[#out.order + 1] = name end
      for _, d in ipairs(dels) do table.insert(out.sec[name], d) end
    end
  end
  if #out.order == 0 then return nil end
  return ini_text(out)
end

-- A toolbar or menu section: its buttons in order ({ v = "command label", attr = {
-- icon = ..., tbf = ... }, id }), and its other keys (title, default ...). Per-button
-- keys (icon_N, tbf_N - a button's display flags - and any other name_N) travel with
-- their button. id = the button plus which occurrence of it (separators repeat).
local function parse_menu(lines)
  local items, attrs, other, max = {}, {}, {}, -1
  for _, l in ipairs(lines or {}) do
    local n, v = l:match("^item_(%d+)=(.*)$")
    if n then
      items[tonumber(n)] = v; max = math.max(max, tonumber(n))
    else
      local a, m, av = l:match("^(%a+)_(%d+)=(.*)$")
      if a then
        m = tonumber(m)
        attrs[m] = attrs[m] or {}
        attrs[m][a] = av
      else
        local k, ov = l:match("^([^=]+)=(.*)$")
        if k then other[#other + 1] = { k = k, v = ov } end
      end
    end
  end
  -- (a button is its action; its label is one of its settings, like its icon)
  local list, seen = {}, {}
  for i = 0, max do
    if items[i] then
      local v = items[i]
      local cmd, label = v:match("^(%S+)%s?(.*)$")
      cmd = cmd or v
      seen[cmd] = (seen[cmd] or 0) + 1
      local attr = attrs[i] or {}
      attr["\0label"] = label or ""
      list[#list + 1] = { cmd = cmd, attr = attr, id = cmd .. "#" .. seen[cmd] }
    end
  end
  return list, other
end

local function copy_attr(t) local c = {} for k, v in pairs(t or {}) do c[k] = v end return c end

-- The user's version with ReaTooled's changes since the baseline merged in
local function menu_merge(ul, nl, bl)
  local U, uo = parse_menu(ul)
  local N, no = parse_menu(nl)
  local B, bo = parse_menu(bl)
  local inN, inB = {}, {}
  for _, e in ipairs(N) do inN[e.id] = e end
  for _, e in ipairs(B) do inB[e.id] = e end
  local res, added, removed = {}, 0, 0
  for _, e in ipairs(U) do
    if inB[e.id] and not inN[e.id] then
      removed = removed + 1                        -- ReaTooled took it out
    else
      local c = { cmd = e.cmd, attr = copy_attr(e.attr), id = e.id }
      local b, n = inB[e.id], inN[e.id]
      if b and n then
        -- a button setting (icon, display flags) ReaTooled changed, that the user hadn't
        local names = {}
        for k in pairs(n.attr) do names[k] = true end
        for k in pairs(b.attr) do names[k] = true end
        for k in pairs(names) do
          if n.attr[k] ~= b.attr[k] and e.attr[k] == b.attr[k] then c.attr[k] = n.attr[k] end
        end
      end
      res[#res + 1] = c
    end
  end
  local pos
  local function reindex() pos = {}; for i, e in ipairs(res) do pos[e.id] = i end end
  reindex()
  for i, e in ipairs(N) do
    if not inB[e.id] and not pos[e.id] then        -- new in this release
      local at = 0
      for j = i - 1, 1, -1 do
        if pos[N[j].id] then at = pos[N[j].id]; break end
      end
      table.insert(res, at + 1, { cmd = e.cmd, attr = copy_attr(e.attr), id = e.id })
      added = added + 1
      reindex()
    end
  end
  -- other keys: ReaTooled's where the user still has the baseline's
  local bk, out, done = {}, {}, {}
  for _, o in ipairs(bo) do bk[o.k] = o.v end
  for _, o in ipairs(uo) do
    local v = o.v
    for _, n in ipairs(no) do
      if n.k == o.k and v == bk[o.k] then v = n.v end
    end
    out[#out + 1] = o.k .. "=" .. v; done[o.k] = true
  end
  for _, n in ipairs(no) do
    if not done[n.k] and bk[n.k] == nil then out[#out + 1] = n.k .. "=" .. n.v end
  end
  for i, e in ipairs(res) do
    local names = {}
    for k in pairs(e.attr) do if k ~= "\0label" then names[#names + 1] = k end end
    table.sort(names)
    for _, k in ipairs(names) do out[#out + 1] = k .. "_" .. (i - 1) .. "=" .. e.attr[k] end
  end
  for i, e in ipairs(res) do
    local label = e.attr["\0label"] or ""
    out[#out + 1] = "item_" .. (i - 1) .. "=" .. e.cmd .. (label ~= "" and (" " .. label) or "")
  end
  return out, added, removed
end

-- Fingerprint of a section: its lines sorted (FNV-1a, as the build script makes them)
local function section_hash(lines)
  local t = {}
  for _, l in ipairs(lines or {}) do t[#t + 1] = l end
  table.sort(t)
  local str, h = table.concat(t, "\n"), 2166136261
  for i = 1, #str do h = ((h ~ str:byte(i)) * 16777619) & 0xFFFFFFFF end
  return string.format("%08x", h)
end

-- ReaTooled's toolbars until 3.06 (1-4) and where 3.07 moved them
local TB_OLD = { [1] = 32, [2] = 30, [3] = 29, [4] = 31 }

-- Every version of each toolbar/menu a ReaTooled release has shipped: the list that
-- comes with ReaTooled, and what every setup or update on this computer applied
local SHIPPED
local function shipped()
  if SHIPPED then return SHIPPED end
  SHIPPED = {}
  local path = RES .. "/Scripts/ReaTooled/Startup/ReaTooled_Earlier toolbars.lua"
  if exists(path) then
    local ok, t = pcall(dofile, path)
    if ok and type(t) == "table" then
      for name, list in pairs(t) do
        SHIPPED[name] = SHIPPED[name] or {}
        for _, h in ipairs(list) do SHIPPED[name][h] = true end
      end
    end
  end
  reaper.EnumerateSubdirectories(BACKUP_ROOT, -1)
  local i = 0
  while true do
    local d = reaper.EnumerateSubdirectories(BACKUP_ROOT, i)
    if not d then break end
    local rec = BACKUP_ROOT .. "/" .. d .. "/applied/"
    local text = read_file(rec .. "config/menus.ini") or read_file(rec .. "sections/reaper-menu.ini")
    if text then
      local ini = ini_parse(text)
      for _, name in ipairs(ini.order) do
        SHIPPED[name] = SHIPPED[name] or {}
        SHIPPED[name][section_hash(ini.sec[name])] = true
      end
    end
    i = i + 1
  end
  -- (3.07 moved ReaTooled's toolbars 1-4 to 29-32: what was shipped as toolbar 1 counts as a
  -- version of toolbar 32, and so on)
  for old, new in pairs(TB_OLD) do
    for h in pairs(SHIPPED["Floating toolbar " .. old] or {}) do
      SHIPPED["Floating toolbar " .. new] = SHIPPED["Floating toolbar " .. new] or {}
      SHIPPED["Floating toolbar " .. new][h] = true
    end
  end
  return SHIPPED
end

-- Toolbars and menus: replaced where the user hasn't changed them; merged where both
-- the user and ReaTooled changed them
local function menus_patch(user_text, new_text, base_text)
  local u, n, b = ini_parse(user_text or ""), ini_parse(new_text or ""), ini_parse(base_text or "")
  local out = { pre = {}, order = {}, sec = {} }
  for _, name in ipairs(n.order) do
    local nu, nn, nb = u.sec[name], n.sec[name], b.sec[name]
    if nu and sorted_lines(nu) == sorted_lines(nn) then
      -- already the new version
    elseif not nu or (nb and sorted_lines(nu) == sorted_lines(nb))
        or (shipped()[name] and shipped()[name][section_hash(nu)]) then   -- (a version ReaTooled shipped)
      out.sec[name] = nn; out.order[#out.order + 1] = name
      upd.menus_updated[#upd.menus_updated + 1] = name
    elseif nb and sorted_lines(nn) == sorted_lines(nb) then
      -- ReaTooled didn't change it: the user's own version stays
    elseif nb then
      local merged, a, r = menu_merge(nu, nn, nb)
      out.sec[name] = merged; out.order[#out.order + 1] = name
      upd.menus_merged[#upd.menus_merged + 1] = name .. " (" .. a .. " added, " .. r .. " removed)"
    else
      upd.menus_kept[#upd.menus_kept + 1] = name   -- (no record of what ReaTooled installed: left alone)
    end
  end
  -- The ReaTooled Shortcuts button's label is the version ("ReaTooled Shortcuts v3.05"), not
  -- a choice of the user's: it's brought up to date even in a toolbar the user changed or
  -- one ReaTooled has no record of (v2's said "... [ReaTooled v2.6.1]")
  local SHORTCUTS_CMD = "_RS7e9fb26fe2faa9088b9d1aadabdbdfc97d417337"
  for _, name in ipairs(u.order) do
    local want
    for _, l in ipairs(n.sec[name] or {}) do
      local c, lab = l:match("^item_%d+=(%S+)%s?(.*)$")
      if c == SHORTCUTS_CMD and lab and lab ~= "" then want = lab end
    end
    if want then
      local lines, changed = {}, false
      for _, l in ipairs(out.sec[name] or u.sec[name]) do
        local k, c, lab = l:match("^(item_%d+)=(%S+)%s?(.*)$")
        if c == SHORTCUTS_CMD and lab ~= want and (lab:find("^ReaTooled Shortcuts v") or lab:find("%[ReaTooled v")) then
          l = k .. "=" .. c .. " " .. want
          changed = true
        end
        lines[#lines + 1] = l
      end
      if changed then
        if not out.sec[name] then out.order[#out.order + 1] = name end
        out.sec[name] = lines
        upd.menus_merged[#upd.menus_merged + 1] = name .. " (ReaTooled Shortcuts button label)"
      end
    end
  end
  return ini_text(out)
end

-- reaper.ini's [REAPER] keys: the user's current value (live where REAPER has it)
local user_ini_cache
local function user_pref(k)
  local ok, v = reaper.get_config_var_string(k)
  if ok then return v end
  if not user_ini_cache then
    user_ini_cache = {}
    local ini = ini_parse(read_file(RES .. "/reaper.ini") or "")
    for name, lines in pairs(ini.sec) do
      if name:lower() == "reaper" then user_ini_cache = kv(lines) end
    end
  end
  return user_ini_cache[k]
end

-- The rest of the setup (defined below), run after the clashes are settled
local finish_setup
local clash_fallback = false   -- true when ReaImGui is missing (every clashing key stays yours)

local function clash_window()
  if not reaper.ImGui_GetBuiltinPath then return false end
  package.path = reaper.ImGui_GetBuiltinPath() .. "/?.lua"
  local ok, ImGui = pcall(function() return require "imgui" "0.9" end)
  if not ok or not ImGui then return false end

  -- ReaImGui raises an error for a name it doesn't have, so optional names are looked up safely
  local function const(name)
    local ok, v = pcall(function() return ImGui[name] end)
    if ok then return v end
  end

  local IS_MAC = not IS_WIN and (reaper.GetOS():match("^OSX") or reaper.GetOS():match("^macOS")) ~= nil

  -- Keys that can be chosen, with REAPER's own codes (as in reaper-kb.ini)
  local KEYS = {}
  local function add(name, code, label) local k = const("Key_" .. name); if k then KEYS[#KEYS + 1] = { k, code, label } end end
  for i = 0, 25 do local ch = string.char(65 + i); add(ch, 65 + i, ch) end
  for i = 0, 9 do add(tostring(i), 48 + i, tostring(i)) end
  for i = 1, 24 do add("F" .. i, 111 + i, "F" .. i) end
  for i = 0, 9 do add("Keypad" .. i, 96 + i, "NumPad " .. i) end
  add("KeypadDecimal", 110, "NumPad ."); add("KeypadDivide", 111, "NumPad /")
  add("KeypadMultiply", 106, "NumPad *"); add("KeypadSubtract", 109, "NumPad -")
  add("KeypadAdd", 107, "NumPad +"); add("KeypadEnter", 32781, "NumPad Enter")
  add("Space", 32, "Space"); add("Enter", 13, "Return"); add("Tab", 9, "Tab")
  add("Backspace", 8, "Backspace"); add("Delete", 32814, "Delete"); add("Insert", 32813, "Insert")
  add("Home", 32804, "Home"); add("End", 32803, "End")
  add("PageUp", 32801, "Page Up"); add("PageDown", 32802, "Page Down")
  add("LeftArrow", 32805, "Left"); add("UpArrow", 32806, "Up")
  add("RightArrow", 32807, "Right"); add("DownArrow", 32808, "Down")
  -- REAPER saves these by the character they type, which depends on the keyboard
  -- layout, so they can't be chosen here (they can in the Actions list)
  local CHAR_KEYS = {}
  for _, n in ipairs({ "Apostrophe", "Comma", "Minus", "Period", "Slash", "Semicolon", "Equal",
                       "LeftBracket", "Backslash", "RightBracket", "GraveAccent" }) do
    local k = const("Key_" .. n); if k then CHAR_KEYS[#CHAR_KEYS + 1] = k end
  end

  -- REAPER's modifier bits: 4 Shift, 8 Cmd (Ctrl on Windows), 16 Opt (Alt), 32 Control (Win)
  local function down(ctx, a, b) return ImGui.IsKeyDown(ctx, a) or ImGui.IsKeyDown(ctx, b) end
  local function mods_now(ctx)
    local m = 0
    if down(ctx, ImGui.Key_LeftShift, ImGui.Key_RightShift) then m = m | 4 end
    if down(ctx, ImGui.Key_LeftAlt, ImGui.Key_RightAlt) then m = m | 16 end
    local ctrl  = down(ctx, ImGui.Key_LeftCtrl, ImGui.Key_RightCtrl)     -- Control key
    local super = down(ctx, ImGui.Key_LeftSuper, ImGui.Key_RightSuper)   -- Cmd / Windows key
    if IS_MAC then
      if super then m = m | 8 end
      if ctrl then m = m | 32 end
    else
      if ctrl then m = m | 8 end
      if super then m = m | 32 end
    end
    return m
  end
  local function mods_label(m)
    local parts = {}
    if IS_MAC then
      if m & 8 ~= 0 then parts[#parts + 1] = "Cmd" end
      if m & 16 ~= 0 then parts[#parts + 1] = "Opt" end
      if m & 4 ~= 0 then parts[#parts + 1] = "Shift" end
      if m & 32 ~= 0 then parts[#parts + 1] = "Control" end
    else
      if m & 8 ~= 0 then parts[#parts + 1] = "Ctrl" end
      if m & 16 ~= 0 then parts[#parts + 1] = "Alt" end
      if m & 4 ~= 0 then parts[#parts + 1] = "Shift" end
      if m & 32 ~= 0 then parts[#parts + 1] = "Win" end
    end
    return #parts > 0 and (table.concat(parts, "+") .. "+") or ""
  end

  local ctx = ImGui.CreateContext(TITLE)
  local font = ImGui.CreateFont("sans-serif", 14)
  local font_b = ImGui.CreateFont("sans-serif", 15, ImGui.FontFlags_Bold)
  ImGui.Attach(ctx, font); ImGui.Attach(ctx, font_b)

  local C_ACCENT, C_ACCENT_H, C_ACCENT_A = 0x2F7FD6FF, 0x3A8FE8FF, 0x2669B3FF
  local C_RESULT, C_NOTE, C_WARN = 0x8FC3FFFF, 0x8A8A8AFF, 0xE8A33AFF
  local W = 600
  local LABEL_X = 110
  local CHILD_BORDER = const("ChildFlags_Border") or const("ChildFlags_Borders") or 1

  local capture        -- { row = c, side = "alt_ours"/"alt_yours", start = time }
  local capture_msg    -- text under the row being recorded
  local first_frame, outcome = true, nil   -- outcome: "continue" / "cancel"

  local function note(text, col)
    ImGui.PushStyleColor(ctx, ImGui.Col_Text, col or C_NOTE)
    ImGui.PushTextWrapPos(ctx, W); ImGui.TextWrapped(ctx, text); ImGui.PopTextWrapPos(ctx)
    ImGui.PopStyleColor(ctx)
  end
  local function labeled(label, text)
    ImGui.TextDisabled(ctx, label); ImGui.SameLine(ctx, LABEL_X)
    ImGui.PushTextWrapPos(ctx, W - 16); ImGui.TextWrapped(ctx, text); ImGui.PopTextWrapPos(ctx)
  end
  local function accent_button(label, w)
    ImGui.PushStyleColor(ctx, ImGui.Col_Button, C_ACCENT)
    ImGui.PushStyleColor(ctx, ImGui.Col_ButtonHovered, C_ACCENT_H)
    ImGui.PushStyleColor(ctx, ImGui.Col_ButtonActive, C_ACCENT_A)
    ImGui.PushStyleColor(ctx, ImGui.Col_Text, 0xFFFFFFFF)
    local pressed = ImGui.Button(ctx, label, w, 0)
    ImGui.PopStyleColor(ctx, 4)
    return pressed
  end

  -- While recording: the next key pressed (with its modifiers) becomes the shortcut
  local function record()
    ImGui.SetNextFrameWantCaptureKeyboard(ctx, true)   -- keys don't reach REAPER meanwhile
    if ImGui.IsKeyPressed(ctx, ImGui.Key_Escape, false) then capture, capture_msg = nil, nil; return end
    local m = mods_now(ctx)
    for _, k in ipairs(CHAR_KEYS) do
      if ImGui.IsKeyPressed(ctx, k, false) then
        capture_msg = "Keys like , . / ; [ ] can't be chosen here. Press another key, or give it one in the Actions list after setup."
        return
      end
    end
    for _, k in ipairs(KEYS) do
      if ImGui.IsKeyPressed(ctx, k[1], false) then
        if (m & 4) ~= 0 and k[2] >= 48 and k[2] <= 57 then
          capture_msg = "Shift with a number key can't be chosen here. Press another key, or give it one in the Actions list after setup."
          return
        end
        local flags = 1 | m
        local kstr = flags .. "|" .. k[2] .. "|" .. capture.row.section
        local label = mods_label(m) .. k[3]
        local who = owner_of(kstr, capture.row, capture.side)
        if who then
          capture_msg = label .. " is already used by \"" .. who .. "\". Press another key."
          return
        end
        capture.row[capture.side] = { flags = flags, key = k[2], k = kstr, label = label }
        capture, capture_msg = nil, nil
        return
      end
    end
  end

  local function row(n, c)
    ImGui.PushID(ctx, n)
    -- (the group heading already says MIDI editor)
    ImGui.PushFont(ctx, font_b); ImGui.Text(ctx, (c.key_text:gsub("^MIDI editor: ", ""))); ImGui.PopFont(ctx)
    labeled("Yours", c.yours_name)
    labeled("ReaTooled's", c.ours_name)
    if ImGui.RadioButton(ctx, "Keep yours", not c.update) then c.update = false end
    ImGui.SameLine(ctx, 0, 18)
    if ImGui.RadioButton(ctx, "Use ReaTooled's", c.update) then c.update = true end

    if c.keyboard then
      local side = c.update and "alt_yours" or "alt_ours"
      local who = c.update and "yours" or "ReaTooled's"
      local recording = capture and capture.row == c and capture.side == side
      ImGui.SameLine(ctx, 0, 18)
      if recording then
        ImGui.PushStyleColor(ctx, ImGui.Col_Text, C_WARN)
        ImGui.Text(ctx, "Press the new key now (Esc to stop)")
        ImGui.PopStyleColor(ctx)
      elseif c[side] then
        ImGui.PushStyleColor(ctx, ImGui.Col_Text, C_RESULT)
        ImGui.Text(ctx, (c.update and "Yours" or "ReaTooled's") .. " moves to " .. c[side].label)
        ImGui.PopStyleColor(ctx)
        ImGui.SameLine(ctx)
        if ImGui.SmallButton(ctx, "Change") then capture, capture_msg = { row = c, side = side }, nil end
        ImGui.SameLine(ctx)
        if ImGui.SmallButton(ctx, "Remove") then c[side] = nil end
      else
        if ImGui.SmallButton(ctx, "Give " .. who .. " another key...") then capture, capture_msg = { row = c, side = side }, nil end
      end
      if recording and capture_msg then note(capture_msg, C_WARN) end
    end
    ImGui.PopID(ctx)
  end

  local function counts()
    local keep, upd, moved = 0, 0, 0
    for _, c in ipairs(conflicts) do
      if c.hidden then goto continue end
      if c.update then upd = upd + 1 else keep = keep + 1 end
      if (c.update and c.alt_yours) or (not c.update and c.alt_ours) then moved = moved + 1 end
      ::continue::
    end
    return keep, upd, moved
  end

  local function frame()
    ImGui.PushFont(ctx, font)
    ImGui.PushStyleVar(ctx, ImGui.StyleVar_WindowPadding, 16, 14)
    ImGui.PushStyleVar(ctx, ImGui.StyleVar_FramePadding, 8, 5)
    ImGui.PushStyleVar(ctx, ImGui.StyleVar_ItemSpacing, 8, 7)
    ImGui.PushStyleVar(ctx, ImGui.StyleVar_FrameRounding, 4)
    ImGui.PushStyleVar(ctx, ImGui.StyleVar_WindowRounding, 6)
    if first_frame then
      local cx, cy = ImGui.Viewport_GetCenter(ImGui.GetMainViewport(ctx))
      ImGui.SetNextWindowPos(ctx, cx, cy, ImGui.Cond_Appearing, 0.5, 0.5)
      ImGui.SetNextWindowFocus(ctx)
    end

    -- (TopMost: in front of ReaPack's windows, which a first install from the package leaves open)
    local flags = ImGui.WindowFlags_NoCollapse | ImGui.WindowFlags_AlwaysAutoResize | ImGui.WindowFlags_NoDocking |
      (const("WindowFlags_TopMost") or 0)
    local visible, open = ImGui.Begin(ctx, CHOICES_MODE and T_CHOICES or (UPDATE and "ReaTooled Update: Choose Your Shortcuts" or "ReaTooled Installation: Choose Your Shortcuts"), true, flags)
    if visible then
      if capture then record() end
      ImGui.PushFont(ctx, font_b); ImGui.Text(ctx, CHOICES_MODE and "Shortcut conflicts" or "Your key commands"); ImGui.PopFont(ctx)
      ImGui.SameLine(ctx)
      ImGui.SetCursorPosX(ctx, W + 16 - ImGui.CalcTextSize(ctx, "ReaTooled"))
      ImGui.TextDisabled(ctx, "ReaTooled")
      ImGui.Separator(ctx)
      local shown, new_rows = 0, 0
      local groups = { main = { n = 0, new = 0 }, midi = { n = 0, new = 0 } }
      for _, c in ipairs(conflicts) do
        if not c.hidden then
          shown = shown + 1
          if not c.remembered then new_rows = new_rows + 1 end
          local g = groups[tonumber(c.section) == KEY_SECTION and "main" or "midi"]
          g.n = g.n + 1
          if not c.remembered then g.new = g.new + 1 end
        end
      end
      local BUTTON_TEXT = "ReaTooled gives you Pro Tools-style key commands when the ReaTooled Shortcuts " ..
        "button is ON, and it's ON by default. When the button is OFF, the keys in REAPER's main window " ..
        "work just as they did before you installed ReaTooled. (The MIDI editor keeps ReaTooled's keys either way.)"
      if CHOICES_MODE then
        note(BUTTON_TEXT, 0xD0D0D0FF)
        note("If you want to use any of your own key commands while the button is ON, choose \"Keep yours\" " ..
          "below. Note: Your choices won't take effect until you press \"Continue\" and restart REAPER.", 0xD0D0D0FF)
      elseif not UPDATE then
        note(BUTTON_TEXT, 0xD0D0D0FF)
        note("If you want to use any of your own key commands while the button is ON, choose \"Keep yours\" " ..
          "below. Note: Your choices won't take effect until you press \"Continue\" and restart REAPER.", 0xD0D0D0FF)
      else
        note((shown == 1 and "1 ReaTooled key command uses a key" or (shown .. " ReaTooled key commands use keys")) ..
          " you already use for something else. Choose what each key should do. Nothing changes until you press Continue.", 0xD0D0D0FF)
      end
      if remembered_kept > 0 and not CHOICES_MODE and UPDATE then
        note("Keys you chose to keep before (" .. remembered_kept .. ") stay yours and aren't asked about again.")
      end
      if legacy_updated > 0 then
        note("Shortcuts from your earlier ReaTooled (" .. legacy_updated .. ") were updated automatically.")
      end
      ImGui.Dummy(ctx, 0, 2)

      local extra = 0
      for _, g in pairs(groups) do
        if g.n > 0 then extra = extra + 34 end
        if g.new > 0 and g.new < g.n then extra = extra + 30 end
      end
      if groups.midi.n > 0 then extra = extra + 40 end
      local h = math.min(shown * 118 + extra, 460)
      if ImGui.BeginChild(ctx, "rows", W, h, CHILD_BORDER) then
        -- Main window first, then the MIDI editor; in each, new clashes first, then the
        -- choices made before
        local first_group = true
        for _, gname in ipairs({ "main", "midi" }) do
          local g = groups[gname]
          if g.n > 0 then
            if not first_group then ImGui.Separator(ctx) end
            first_group = false
            ImGui.PushFont(ctx, font_b)
            ImGui.Text(ctx, gname == "main" and "Main window" or "MIDI editor")
            ImGui.PopFont(ctx)
            if gname == "midi" then
              note("The ReaTooled Shortcuts button doesn't change these keys. Choose which command each one does.")
            end
            local first, heading = true, false
            for pass = 1, 2 do
              for n, c in ipairs(conflicts) do
                local in_group = (tonumber(c.section) == KEY_SECTION) == (gname == "main")
                if in_group and not c.hidden and ((pass == 1) == (c.remembered == nil)) then
                  if pass == 2 and not heading and g.new > 0 then
                    heading = true
                    ImGui.Separator(ctx)
                    ImGui.TextDisabled(ctx, "Your earlier choices")
                  end
                  if not first then ImGui.Separator(ctx) end
                  first = false
                  row(n, c)
                end
              end
            end
          end
        end
        ImGui.EndChild(ctx)
      end

      if ImGui.Button(ctx, "Keep all of yours") then
        for _, c in ipairs(conflicts) do if not c.hidden then c.update = false end end
      end
      ImGui.SameLine(ctx)
      if ImGui.Button(ctx, "Use all of ReaTooled's") then
        for _, c in ipairs(conflicts) do if not c.hidden then c.update = true end end
      end
      local keep, upd, moved = counts()
      ImGui.SameLine(ctx)
      local count_text = string.format("Keeping %d of yours, using %d of ReaTooled's%s", keep, upd,
        moved > 0 and (", another key " .. moved) or "")
      ImGui.SetCursorPosX(ctx, math.max(ImGui.GetCursorPosX(ctx), W + 16 - ImGui.CalcTextSize(ctx, count_text)))
      ImGui.TextDisabled(ctx, count_text)
      ImGui.Dummy(ctx, 0, 2)
      note("To change these later, choose Extensions > ReaTooled > Shortcut conflicts.")
      ImGui.Separator(ctx)

      local w1, w2 = 110, 110
      ImGui.SetCursorPosX(ctx, ImGui.GetCursorPosX(ctx) + math.max(0, W - w1 - w2 - 8))
      if ImGui.Button(ctx, CHOICES_MODE and "Cancel" or "Cancel setup", w1, 0) then outcome = "cancel" end
      ImGui.SameLine(ctx)
      if accent_button("Continue", w2) then outcome = "continue" end
      ImGui.End(ctx)
    end
    ImGui.PopStyleVar(ctx, 5)
    ImGui.PopFont(ctx)
    first_frame = false
    if not open then outcome = "cancel" end
  end

  local function loop()
    frame()
    if outcome == "continue" and CHOICES_MODE then
      -- (Shortcut choices with nothing changed: no update, no restart)
      local changed = false
      for _, c in ipairs(conflicts) do
        if c.update ~= c.was_update or c.alt_ours or c.alt_yours then changed = true end
      end
      if not changed then
        reaper.defer(function() msg("Nothing was changed.", 0, CHOICES_MODE and T_CHOICES or nil) end)
        return
      end
    end
    if outcome == "continue" then
      apply_choices()
      reaper.defer(finish_setup)   -- after the window has closed
      return
    elseif outcome == "cancel" then
      reaper.defer(function()
        msg(CHOICES_MODE and "Nothing was changed." or ("Setup canceled. Nothing was changed.\n\n" ..
            "Run \"Set up ReaTooled\" again whenever you're ready."), 0, CHOICES_MODE and T_CHOICES or (UPDATE and T_UPDATE or nil))
      end)
      return
    end
    reaper.defer(loop)
  end
  reaper.defer(loop)
  return true
end

local finish_setup_body
-- (an unexpected error after the backup: say where the backup is and how to put it back)
finish_setup = function()
  local ok, err = pcall(finish_setup_body)
  if not ok then
    msg((UPDATE and "Update ReaTooled" or "Set up ReaTooled") .. " stopped because of an unexpected " ..
      "problem:\n\n" .. tostring(err) ..
      "\n\nYour settings from before were backed up first, to:\n" .. backup_dir ..
      "\n\nSome changes may already have been made. To put everything back, choose " ..
      "Extensions > ReaTooled > Restore settings from a backup, and pick that backup. Please send a " ..
      "screenshot of this message to support.", 0, UPDATE and "ReaTooled Update: Problem" or T_PROBLEM)
  end
end
finish_setup_body = function()
  -- Build the new reaper-kb.ini: user's lines (with replacements), then new
  -- script and custom action lines before the first shortcut, then new shortcuts
  local kb_out, inserted = {}, false
  local function insert_defs()
    for _, l in ipairs(add_scr) do kb_out[#kb_out + 1] = l end
    for _, l in ipairs(add_act) do kb_out[#kb_out + 1] = l end
    inserted = true
  end
  for i, line in ipairs(user_lines) do
    if not inserted and line:match("^KEY ") then insert_defs() end
    if not remove_line[i] then kb_out[#kb_out + 1] = replace_line[i] or line end
  end
  if not inserted then insert_defs() end
  for _, l in ipairs(add_key) do kb_out[#kb_out + 1] = l end

  ------------------------------------------------------------
  -- 3c. Toolbars. ReaTooled's toolbars are 29-32 since 3.07 (they were 1-4), so a user's
  -- own toolbars 1-28 are never replaced.
  --   - An earlier ReaTooled (3.06 and before): its toolbars 1-4 move to 32/30/29/31 (an
  --     edited one keeps its edits: the usual merge follows), the old one-button toolbar 32
  --     goes, and the user's own toolbars 1-4 from before ReaTooled come back (or REAPER's
  --     default). The windows that showed them show the new numbers, where they were.
  --   - A user's own toolbar in 29-32 moves to a free number (28 down to 5), with its window
  --     and the shortcuts / menu items / buttons that open it.
  --   - A first setup: if a toolbar window ReaTooled's layout uses is the user's (it shows
  --     their own toolbar), ReaTooled's goes in a free window instead.
  -- REAPER keeps numbered toolbar WINDOWS; [REAPER] toolbar:W=ID says which toolbar window W
  -- shows (toolbar:header=ID: the top toolbar area). IDs: toolbars 1-16 are 0-15, 17-32 are
  -- 28-43. A window with no ID setting shows the toolbar with its own number.
  ------------------------------------------------------------
  local TB = { notes = {}, pref = {}, win_rename = {}, changed = false, migrate = false }
  do
    local function tb_id(n) return n <= 16 and n - 1 or n + 11 end
    local function id_tb(id)
      id = tonumber(id)
      if not id then return nil end
      if id >= 0 and id <= 15 then return id + 1 end
      if id >= 28 and id <= 43 then return id - 11 end
    end
    local function tbname(n) return "Floating toolbar " .. n end
    local function has_buttons(lines)
      for _, l in ipairs(lines or {}) do if l:match("^item_%d+=") then return true end end
      return false
    end
    local function sec_drop(ini, name)
      if not ini.sec[name] then return nil end
      local lines = ini.sec[name]
      ini.sec[name] = nil
      for i, nm in ipairs(ini.order) do if nm == name then table.remove(ini.order, i) break end end
      return lines
    end
    local function sec_put(ini, name, lines)
      if not ini.sec[name] then ini.order[#ini.order + 1] = name end
      ini.sec[name] = lines
    end

    local new_menu = ini_parse(read_file(CONFIG .. "/menus.ini") or "")
    local base_menu = ini_parse(renamed(base_file("menus.ini")) or "")
    -- (an earlier ReaTooled applied toolbar 1; this configuration has 29)
    TB.migrate = new_menu.sec[tbname(29)] ~= nil and base_menu.sec[tbname(1)] ~= nil and base_menu.sec[tbname(29)] == nil
    local u = ini_parse(renamed(read_file(RES .. "/reaper-menu.ini") or ""))

    -- a version of toolbar n that ReaTooled shipped (under n, or its 3.06 number)
    local function ours(n, lines)
      local h = section_hash(lines)
      if (shipped()[tbname(n)] or {})[h] then return true end
      local nl = new_menu.sec[tbname(n)]
      return nl ~= nil and sorted_lines(nl) == sorted_lines(lines)
    end

    -- toolbars that have buttons (not free)
    local taken = {}
    for _, name in ipairs(u.order) do
      local n = tonumber(name:match("^Floating toolbar (%d+)$"))
      if n and has_buttons(u.sec[name]) then taken[n] = true end
    end
    local function free_number()
      for n = 28, 5, -1 do
        if not taken[n] then taken[n] = true return n end
      end
    end

    -- the old one-button toolbar 32 (shipped by mistake): gone, never kept as the user's
    if TB.migrate then
      if sec_drop(u, tbname(32)) then TB.changed = true end
      sec_drop(base_menu, tbname(32))
    end

    -- the user's own toolbars in 29-32: to free numbers
    local moved = {}   -- toolbar number -> its new number
    for n = 29, 32 do
      local lines = u.sec[tbname(n)]
      if lines and has_buttons(lines) and not ours(n, lines) then
        local f = free_number()
        sec_drop(u, tbname(n))
        TB.changed = true
        if f then
          sec_put(u, tbname(f), lines)
          moved[n] = f
          TB.notes[#TB.notes + 1] = "Your toolbar " .. n .. " is now toolbar " .. f .. " (ReaTooled's toolbars are 29-32)."
        else
          TB.notes[#TB.notes + 1] = "Your toolbar " .. n .. " was replaced by ReaTooled's (no free toolbar number to move it to). It's in the backup."
        end
      end
    end

    -- an earlier ReaTooled's toolbars 1-4: to 29-32, and the user's own 1-4 back
    if TB.migrate then
      for old, new in pairs(TB_OLD) do
        local lines = sec_drop(u, tbname(old))
        if lines then sec_put(u, tbname(new), lines) TB.changed = true end
        local bl = sec_drop(base_menu, tbname(old))
        if bl then sec_put(base_menu, tbname(new), bl) end
      end
      local before = ini_parse(read_file(FIRST_BACKUP .. "/reaper-menu.ini") or "")
      local back = {}
      for old = 1, 4 do
        local lines = before.sec[tbname(old)]
        -- (not one an even earlier ReaTooled had put there)
        if lines and has_buttons(lines) and not (shipped()[tbname(old)] or {})[section_hash(lines)] then
          sec_put(u, tbname(old), lines)
          back[#back + 1] = tostring(old)
        end
      end
      TB.notes[#TB.notes + 1] = "ReaTooled's toolbars moved to 29-32 (1 -> 32, 2 -> 30, 3 -> 29, 4 -> 31), so they no longer use your toolbars 1-4. " ..
        (#back > 0 and ("Your own toolbars from before ReaTooled are back: " .. table.concat(back, ", ") .. ".")
                    or "Toolbars 1-4 are REAPER's defaults again (you had none of your own before ReaTooled).")
      TB.changed = true
    end
    TB.base_text = ini_text(base_menu)

    -- the toolbar windows
    local ui = ini_parse(read_file(RES .. "/reaper.ini") or "")
    local rsec, dock = {}, {}
    for name, lines in pairs(ui.sec) do
      if name:lower() == "reaper" then rsec = kv(lines) end
      if name == "REAPERdockpref" then dock = kv(lines) end
    end
    local windows = {}
    for name in pairs(ui.sec) do local w = name:match("^toolbar:(%d+)$") if w then windows[w] = true end end
    for k in pairs(dock) do local w = k:match("^toolbar:(%d+)$") if w then windows[w] = true end end
    for k in pairs(rsec) do local w = k:match("^toolbar:(%d+)$") if w then windows[w] = true end end
    local function shows(w)
      local id = rsec["toolbar:" .. w]
      if id then return id_tb(id) end
      local n = tonumber(w)
      return (n and n <= 16) and n or nil
    end
    local function follow(n) return n and (moved[n] or (TB.migrate and TB_OLD[n])) or nil end
    local shows_after = {}
    for w in pairs(windows) do
      local n = shows(w)
      local to = follow(n)
      if to then TB.pref[#TB.pref + 1] = "toolbar:" .. w .. "=" .. tb_id(to) end
      shows_after[w] = to or n
    end
    local hn = rsec["toolbar:header"] and id_tb(rsec["toolbar:header"])
    if follow(hn) then TB.pref[#TB.pref + 1] = "toolbar:header=" .. tb_id(follow(hn)) end

    -- a first setup: ReaTooled's toolbar windows go where they don't take one of the user's
    if not UPDATE then
      local cfg_windows, used = {}, {}
      for w in pairs(windows) do used[w] = true end
      for _, name in ipairs({ "prefs.ini", "prefs_offline.ini" }) do
        for _, l in ipairs(lines_of(read_file(CONFIG .. "/" .. name))) do
          local w, id = l:match("^toolbar:(%d+)=(%d+)$")
          if w and id_tb(id) and id_tb(id) >= 29 then cfg_windows[#cfg_windows + 1] = w; used[w] = true end
        end
      end
      for _, w in ipairs(cfg_windows) do
        local mine = shows_after[w]
        if windows[w] and not (mine and mine >= 29) then
          for v = 1, 64 do
            if not used[tostring(v)] then
              TB.win_rename[w] = tostring(v); used[tostring(v)] = true
              break
            end
          end
        end
      end
    end

    -- shortcuts, menu items and toolbar buttons that open a moved toolbar: they follow it
    if next(moved) then
      local want = {}
      for n, f in pairs(moved) do want["Toolbar: Open/close toolbar " .. n] = n; want["Toolbar: Open/close toolbar " .. f] = f end
      local open = {}
      for id = 1, 65535 do
        local n = want[reaper.kbd_getTextFromCmd(id, 0)]
        if n then open[n] = tostring(id) end
      end
      local remap = {}
      for n, f in pairs(moved) do if open[n] and open[f] then remap[open[n]] = open[f] end end
      if next(remap) then
        for i, l in ipairs(kb_out) do
          local a, cmd, b = l:match("^(KEY %S+ %S+ )(%S+)( .*)$")
          if cmd and remap[cmd] then kb_out[i] = a .. remap[cmd] .. b end
        end
        for _, name in ipairs(u.order) do
          for i, l in ipairs(u.sec[name]) do
            local k, cmd, rest = l:match("^(item_%d+=)(%S+)(.*)$")
            if cmd and remap[cmd] then u.sec[name][i] = k .. remap[cmd] .. rest end
          end
        end
      end
    end

    TB.user_text = ini_text(u)
  end

  ------------------------------------------------------------
  -- 4. Prepare the files that are written after REAPER quits
  ------------------------------------------------------------

  -- Anything left over from an earlier setup or restore that didn't finish
  for _, f in ipairs({ "copy.txt", "merge.txt", "remove.txt", "restore.txt", "info.txt", "screenset_window.txt" }) do
    os.remove(PENDING .. "/" .. f)
  end

  local copies, merges = {}, {}
  local function stage_copy(rel, data)
    if write_file(PENDING .. "/files/" .. rel, data) then copies[#copies + 1] = rel end
  end
  local function stage_merge(rel, data)
    if write_file(PENDING .. "/merge/" .. rel, data) then merges[#merges + 1] = rel end
  end

  stage_copy("reaper-kb.ini", table.concat(kb_out, "\n") .. "\n")

  local function staged_section_merge(target, config_file, key_merge)
    local patch = read_file(CONFIG .. "/" .. config_file)
    if patch then
      stage_copy(target, ini_merge(renamed(read_file(RES .. "/" .. target) or ""), patch, key_merge))
    end
  end
  if UPDATE then
    local user_menu = TB.user_text   -- (with the toolbar moves of 3c)
    local mp = menus_patch(user_menu, read_file(CONFIG .. "/menus.ini"), TB.base_text)
    if #upd.menus_updated > 0 or #upd.menus_merged > 0 or next(ID_MAP) or TB.changed then stage_copy("reaper-menu.ini", ini_merge(user_menu, mp)) end
    local user_mouse_raw = read_file(RES .. "/reaper-mouse.ini") or ""
    local user_mouse = renamed(user_mouse_raw)
    local mo = three_way_patch(user_mouse, read_file(CONFIG .. "/mouse.ini"), renamed(base_file("mouse.ini")), "Mouse modifiers")
    if mo or user_mouse ~= user_mouse_raw then
      local all = {}
      for _, name in ipairs(ini_parse(mo or "").order) do all[name] = true end
      stage_copy("reaper-mouse.ini", ini_merge(user_mouse, mo or "", all))
    end
  else
  stage_copy("reaper-menu.ini", ini_merge(TB.user_text, read_file(CONFIG .. "/menus.ini") or ""))   -- (with 3c's moves)
  staged_section_merge("reaper-mouse.ini",       "mouse.ini", { hasimported = true })
  end
  -- Screensets. The ReaTooled screenset ships without a main window size and
  -- position (they'd be the developer's screen). REAPER needs one, so this
  -- writes the user's own, from REAPER's own record of its window (wnd_x,
  -- wnd_y, wnd_w, wnd_h in reaper.ini), in the screenset's format: left, top,
  -- right, bottom as 4-byte numbers, then a check byte (the sum of the others).
  local screensets_patch = (not UPDATE) and read_file(CONFIG .. "/screensets.ini") or nil   -- (an update keeps the user's)
  local screenset_needs_window = false
  do
    local function cfg(key)
      local ok, v = reaper.get_config_var_string(key)
      if ok and tonumber(v) then return math.floor(tonumber(v)) end
      local ini = ini_parse(read_file(RES .. "/reaper.ini") or "")
      for name, lines in pairs(ini.sec) do
        if name:lower() == "reaper" then   -- [REAPER] or [reaper] (macOS)
          for _, l in ipairs(lines) do
            local k, val = l:match("^([^=]+)=(.*)$")
            if k == key and tonumber(val) then return math.floor(tonumber(val)) end
          end
        end
      end
    end
    local x, y, w, h = cfg("wnd_x"), cfg("wnd_y"), cfg("wnd_w"), cfg("wnd_h")
    local rect, status
    if x and y and w and h and w > 100 and h > 100 then
      local bytes, sum = {}, 0
      for _, n in ipairs({ x, y, x + w, y + h }) do
        if n < 0 then n = n + 4294967296 end
        for _ = 1, 4 do
          local byte = n % 256
          bytes[#bytes + 1] = string.format("%02X", byte)
          sum = sum + byte
          n = (n - byte) // 256
        end
      end
      rect = table.concat(bytes) .. string.format("%02X", sum % 256)
      status = tostring(cfg("wnd_state") or 0)
    end
    if screensets_patch and rect then
      local p = ini_parse(screensets_patch)
      for _, name in ipairs(p.order) do
        if name:match("^sset%d+$") then
          local lines = {}
          for _, l in ipairs(p.sec[name]) do
            if not l:match("^mainwnd_rect=") and not l:match("^mainwnd_status=") then lines[#lines + 1] = l end
          end
          table.insert(lines, 1, "mainwnd_rect=" .. rect)
          table.insert(lines, 2, "mainwnd_status=" .. (status or "0"))
          p.sec[name] = lines
        end
      end
      screensets_patch = ini_text(p)
    elseif screensets_patch then
      -- A brand-new REAPER hasn't saved its window size yet (it does that when
      -- it quits). The helper adds it to the screenset right after REAPER quits.
      screenset_needs_window = true
    end
  end
  if screensets_patch then
    stage_copy("reaper-screensets.ini", ini_merge(read_file(RES .. "/reaper-screensets.ini") or "", screensets_patch))
  end
  if UPDATE then
    local user_tc = read_file(RES .. "/reaper-themeconfig.ini") or ""
    local tc = three_way_patch(user_tc, read_file(CONFIG .. "/themeconfig.ini"), base_file("themeconfig.ini"), "Theme settings")
    if tc then
      local all = {}
      for _, name in ipairs(ini_parse(tc).order) do all[name] = true end
      stage_copy("reaper-themeconfig.ini", ini_merge(user_tc, tc, all))
    end
  else
  staged_section_merge("reaper-themeconfig.ini", "themeconfig.ini")
  end

  -- ReaImGui window settings (docked script windows): not in an update (the user's layout)
  for _, rel in ipairs(UPDATE and {} or list_files(CONFIG .. "/files/ReaImGui")) do
    local data = read_file(CONFIG .. "/files/ReaImGui/" .. rel)
    if data then stage_copy("ReaImGui/" .. rel, data) end
  end

  -- Other reaper.ini sections (Data/ReaTooled/Config/reaper_sections.ini), as lines for the
  -- reaper.ini patch. reaper_sections_rules.txt ("section<tab>key<tab>policy") says how:
  --   layout   window layout: set at a setup; an update leaves it alone (it's where the
  --            user's windows are now)
  --   setting  ReaTooled's choice: set unless the user has their own value, one that isn't
  --            what the last setup/update installed nor what an earlier ReaTooled installed
  --            (Startup/ReaTooled_Earlier settings.lua); in updates too
  --   fill     only where the user has no value
  -- Without the rules file (an older configuration): all layout, as before.
  local function section_patch_lines()
    local cfg = read_file(CONFIG .. "/reaper_sections.ini")
    if not cfg then return {} end
    local rules_text = read_file(CONFIG .. "/reaper_sections_rules.txt")
    local rule = {}
    for _, l in ipairs(lines_of(rules_text or "")) do
      local sec, key, pol = l:match("^([^\t]+)\t([^\t]+)\t(%a+)$")
      if sec then rule[sec] = rule[sec] or {}; rule[sec][key] = pol end
    end
    local earlier = {}
    do
      local path = RES .. "/Scripts/ReaTooled/Startup/ReaTooled_Earlier settings.lua"
      if exists(path) then
        local ok, t = pcall(dofile, path)
        if ok and type(t) == "table" then earlier = t end
      end
    end
    local n = ini_parse(cfg)
    local u = ini_parse(read_file(RES .. "/reaper.ini") or "")
    local b = ini_parse(base_file("reaper_sections.ini") or "")
    local out = {}
    for _, name in ipairs(n.order) do
      local uk, bk = kv(u.sec[name]), kv(b.sec[name])
      local lines = {}
      for _, l in ipairs(n.sec[name]) do
        local k, v = l:match("^([^=]+)=(.*)$")
        if k then
          local pol = rules_text and ((rule[name] or {})[k] or "layout") or "layout"
          local cur = uk[k]
          local take = false
          if same_value(cur, v) then
            take = false
          elseif pol == "fill" then
            take = (cur == nil)
          elseif pol == "setting" then
            local ours = cur == nil or (bk[k] ~= nil and same_value(cur, bk[k]))
            for _, ev in ipairs(not ours and (earlier[name] or {})[k] or {}) do
              if same_value(cur, ev) then ours = true end
            end
            take = ours
            if not ours then
              upd.keys_kept = upd.keys_kept + 1
              if #upd.kept_names < 40 then upd.kept_names[#upd.kept_names + 1] = "Settings [" .. name .. "] " .. k end
            end
          else   -- layout
            take = not UPDATE
          end
          if take then
            lines[#lines + 1] = l
            if UPDATE then upd.keys_updated = upd.keys_updated + 1 end
          end
        end
      end
      if #lines > 0 then
        out[#out + 1] = "[" .. name .. "]"
        for _, l in ipairs(lines) do out[#out + 1] = l end
      end
    end
    return out
  end

  -- Preferences (reaper.ini), merged key by key, plus the theme
  local prefs_patch
  local theme = (read_file(CONFIG .. "/theme.txt") or ""):match("^%s*(.-)%s*$")
  do
    local prefs = { "[REAPER]" }
    for _, name in ipairs({ "prefs.ini", "prefs_offline.ini" }) do
      for _, l in ipairs(lines_of(read_file(CONFIG .. "/" .. name))) do
        if l:match("^[^;].*=") then prefs[#prefs + 1] = l end
      end
    end
    if theme ~= "" and exists(RES .. "/ColorThemes/" .. theme) then
      -- lastthemefn5 is the theme REAPER loads at startup (full path);
      -- ui_img is the image set that goes with it
      local full = RES .. "/ColorThemes/" .. theme
      if IS_WIN then full = full:gsub("/", "\\") end
      prefs[#prefs + 1] = "lastthemefn5=" .. full
      prefs[#prefs + 1] = "ui_img=" .. theme
      -- Fonts belong to the theme. Font lines left in reaper.ini by an earlier theme
      -- (e.g. ReaTooled v2.6.1's, which was never saved as a theme file) would override
      -- the new theme's fonts, so they go (the backup keeps them for Restore).
      for _, k in ipairs(THEME_FONT_KEYS) do prefs[#prefs + 1] = "!delete " .. k end
    end
    if UPDATE then
      -- setting by setting: only where the user still has what ReaTooled set last time
      local base = kv(lines_of(base_prefs() or ""))
      local rules = update_rules()
      local keep, theme_kept = { "[REAPER]" }, false
      local listed = {}
      for i = 2, #prefs do
        local l = prefs[i]
        local k, v = l:match("^([^=!]+)=(.*)$")
        if k and TB.migrate and (k:match("^toolbar:%d+$") or k == "toolbar:header") then
          listed[k] = true   -- (the user's toolbar windows: they follow their toolbars, see 3c)
          k = nil
        end
        if k then
          listed[k] = true
          local cur = user_pref(k)
          local merged = (rules.bits[k] and cur ~= nil and base[k] ~= nil) and bits_merge(cur, base[k], v) or nil
          if same_value(cur, v) then
            if k == "lastthemefn5" then theme_kept = true end
          elseif rules.always[k] then
            keep[#keep + 1] = l
            upd.keys_updated = upd.keys_updated + 1
            upd.forced_names[#upd.forced_names + 1] = k
          elseif merged then
            -- option by option: ReaTooled's changed options in, the user's own kept
            if not same_value(cur, merged) then
              keep[#keep + 1] = k .. "=" .. merged
              upd.keys_updated = upd.keys_updated + 1
            end
            if not same_value(merged, v) then
              upd.keys_kept = upd.keys_kept + 1
              if #upd.kept_names < 40 then upd.kept_names[#upd.kept_names + 1] = "Preferences " .. k .. " (some options)" end
            end
          elseif cur == nil or (base[k] ~= nil and same_value(cur, base[k])) then
            keep[#keep + 1] = l
            upd.keys_updated = upd.keys_updated + 1
            if k == "lastthemefn5" then theme_kept = true end
          else
            upd.keys_kept = upd.keys_kept + 1
            if #upd.kept_names < 40 then upd.kept_names[#upd.kept_names + 1] = "Preferences " .. k end
          end
        end
      end
      -- (the theme's fonts only go if the theme is ReaTooled's)
      if theme_kept then
        for i = 2, #prefs do if prefs[i]:match("^!delete ") then keep[#keep + 1] = prefs[i] end end
      end
      -- Preferences ReaTooled set last time but no longer does: removed (REAPER's default
      -- comes back), unless the user changed them
      if BASE_REC then
        for _, name in ipairs({ "prefs.ini", "prefs_offline.ini" }) do
          for _, l in ipairs(lines_of(read_file(BASE_REC .. "/config/" .. name) or "")) do
            local k, bv = l:match("^([^;=!][^=]*)=(.*)$")
            if k and not listed[k] and k ~= "lastthemefn5" and k ~= "ui_img" then
              listed[k] = true
              local cur = user_pref(k)
              if cur ~= nil and same_value(cur, bv) then
                keep[#keep + 1] = "!delete " .. k
                upd.keys_removed = upd.keys_removed + 1
              end
            end
          end
        end
      end
      prefs = keep
    end
    -- Other reaper.ini sections, merged key by key too (see section_patch_lines)
    for _, l in ipairs(section_patch_lines()) do prefs[#prefs + 1] = l end
    -- Toolbar windows (3c): ReaTooled's moved off the user's own; then the user's windows
    -- following their toolbars to their new numbers
    if next(TB.win_rename) then
      for i, l in ipairs(prefs) do
        local w = l:match("^%[toolbar:(%d+)%]$")
        if w and TB.win_rename[w] then prefs[i] = "[toolbar:" .. TB.win_rename[w] .. "]" end
        local kw, rest = l:match("^toolbar:(%d+)(=.*)$")
        if kw and TB.win_rename[kw] then prefs[i] = "toolbar:" .. TB.win_rename[kw] .. rest end
        local dk, dw = l:match("^(dockersel%d*=toolbar:)(%d+)$")
        if dk and TB.win_rename[dw] then prefs[i] = dk .. TB.win_rename[dw] end
      end
    end
    for i, l in ipairs(TB.pref) do table.insert(prefs, 1 + i, l) end   -- (in [REAPER], first line)
    prefs_patch = table.concat(prefs, "\n") .. "\n"
    if #prefs > 1 then stage_merge("reaper.ini", prefs_patch) end
  end

  -- Extension settings (SWS etc.), merged key by key
  local sws_patches = {}
  for _, rel in ipairs(list_files(CONFIG .. "/sws")) do
    local data = read_file(CONFIG .. "/sws/" .. rel)
    if data and UPDATE then
      data = three_way_patch(read_file(RES .. "/" .. rel) or "", data, base_file("sws/" .. rel), rel)
    end
    if data then
      stage_merge(rel, data)
      sws_patches[rel] = data
    end
  end

  write_file(PENDING .. "/copy.txt", table.concat(copies, "\n") .. "\n")
  write_file(PENDING .. "/merge.txt", table.concat(merges, "\n") .. "\n")
  if screenset_needs_window then
    write_file(PENDING .. "/screenset_window.txt", "Add the REAPER window size to screenset #1 after REAPER quits\n")
  end
  write_file(PENDING .. "/info.txt", "Prepared by Set up ReaTooled " .. SETUP_VER .. " on " ..
    os.date("%Y-%m-%d %H:%M:%S") .. " (config " .. CONFIG_LABEL .. ")\n")

  ------------------------------------------------------------
  -- 5. Applied now, while REAPER runs
  ------------------------------------------------------------

  -- Saved script settings
  local ext_count = 0
  do
    local ext = ini_parse(read_file(CONFIG .. "/extstate.ini") or "")
    for _, section in ipairs(ext.order) do
      for _, l in ipairs(ext.sec[section]) do
        local k, v = l:match("^([^=]+)=(.*)$")
        if k then
          if section == "ReaTooled" and k == "WheelInvert" then v = wheel_invert end
          -- (the wheel scripts' Automatic/manual choice is each person's own: never the config's)
          if section == "ReaTooled" and (k == "WheelMode" or k == "WinKeyAll" or k == "WinKeyStartMenu") then
            -- (not applied)
          elseif not UPDATE or not reaper.HasExtState(section, k) then   -- (an update only adds new ones)
            reaper.SetExtState(section, k, v, true)
            ext_count = ext_count + 1
          end
        end
      end
    end
    reaper.SetExtState("ReaTooled", "WheelInvert", wheel_invert, true)   -- even if the config has none
  end

  -- Cursors, menu sets, templates, FX chains
  local copied, kept_files, folder_copied = 0, 0, {}
  for _, f in ipairs(FOLDERS) do
    for _, rel in ipairs(list_files(CONFIG .. "/files/" .. f.name)) do
      local dst = RES .. "/" .. f.name .. "/" .. rel
      local changed_by_user = false
      if UPDATE and exists(dst) then
        local mine, was = read_file(dst), BASE_REC and read_file(BASE_REC .. "/files/" .. f.name .. "/" .. rel)
        local new = read_file(CONFIG .. "/files/" .. f.name .. "/" .. rel)
        changed_by_user = mine ~= new and mine ~= was
      end
      if changed_by_user then
        kept_files = kept_files + 1
        upd.files_kept = upd.files_kept + 1
      elseif exists(dst) and not f.overwrite then
        kept_files = kept_files + 1
      elseif copy_file(CONFIG .. "/files/" .. f.name .. "/" .. rel, dst) then
        copied = copied + 1
        folder_copied[#folder_copied + 1] = f.name .. "/" .. rel
      end
    end
  end

  -- Theme: selected through reaper.ini (lastthemefn5 above), so it appears when REAPER
  -- restarts. Not switched while REAPER is running: ReaSmoothPlayhead would see a theme
  -- change in the middle of setup and turn itself off ("your theme has unsaved changes").
  local theme_note
  if theme == "" then
    theme_note = "Theme: none in the configuration."
  elseif not exists(RES .. "/ColorThemes/" .. theme) then
    theme_note = "Theme NOT applied: " .. theme .. " isn't in ColorThemes/. Install the " ..
      "\"ReaTooled Themes\" package in ReaPack, then run Set up again."
  else
    theme_note = "Theme: " .. theme:gsub("%.ReaperThemeZip$", ""):gsub("%.ReaperTheme$", "") ..
      " (selected when REAPER restarts)"
  end

  -- Startup block in Scripts/__startup.lua
  local hook_note
  if exists(HOOK_SCRIPT) then
    _G.REATOOLED_SETUP = {}
    local ran, err = pcall(dofile, HOOK_SCRIPT)
    local result = _G.REATOOLED_SETUP
    _G.REATOOLED_SETUP = nil
    if ran and result.ok then
      hook_note = "ReaTooled was added to REAPER's startup."
    else
      hook_note = "ReaTooled could NOT be added to REAPER's startup: " ..
        tostring(ran and result.result or err) ..
        "\nRun 'Script: ReaTooled_Install startup hook.lua' from the Actions list to try again."
    end
  else
    hook_note = "ReaTooled could NOT be added to REAPER's startup (missing " .. HOOK_SCRIPT .. ")."
  end

  -- ReaPack: install every ReaTooled package, now and when new ones are added
  -- (not after the package installer: it added the repository and ReaPack has just
  -- installed everything; calling ReaPack again while it's finishing crashed REAPER)
  -- (an existing repository needs no ReaPack run, and right after the tools above were
  -- installed one would crash REAPER: ReaPack may still be finishing)
  local repo_ok = false
  if not UPDATE and not FROM_PACKAGE then
    local existed = reaper.ReaPack_GetRepositoryInfo(REPO_NAME)
    repo_ok = reaper.ReaPack_AddSetRepository(REPO_NAME, REPO_URL, true, 1, "")
    if repo_ok and not existed and reaper.GetExtState("ReaTooled", "DepsAsked") ~= "1" then
      reaper.ReaPack_ProcessQueue(true)
    end
  end

  reaper.SetExtState("ReaTooled", "SetupVersion", SETUP_VER, true)
  os.remove(RES .. "/Data/ReaTooled/starter_off.txt")   -- the ReaTooled Starter may start Set up again after a restore
  if screensets_patch then reaper.SetExtState("ReaTooled", "LoadScreensetOnce", "1", true) end
  if repo_ok then reaper.SetExtState("ReaTooled", "SyncOnce", "1", true) end
  if not UPDATE then reaper.SetExtState("ReaTooled", "ScrollingWindowOnce", "1", true) end   -- "Scrolling and zooming" on the first start

  ------------------------------------------------------------
  -- 5b. The record of exactly what this setup changed, kept with the backup.
  -- "Restore settings from a backup" uses it to remove ReaTooled but keep
  -- what the user changed afterwards.
  ------------------------------------------------------------

  do
    local REC = backup_dir .. "/applied"
    -- Settings merged one by one (key=value)
    write_file(REC .. "/keys/reaper.ini", prefs_patch or "")
    for rel, data in pairs(sws_patches) do write_file(REC .. "/keys/" .. rel, data) end
    do  -- what was really applied: the config's script settings with the mousewheel choice
      local ext_text = read_file(CONFIG .. "/extstate.ini") or ""
      local found
      ext_text = ext_text:gsub("\nWheelInvert=[^\n]*", function() found = true; return "\nWheelInvert=" .. wheel_invert end)
      if not found then
        if ext_text:find("%[ReaTooled%]") then
          ext_text = ext_text:gsub("%[ReaTooled%]\n", "[ReaTooled]\nWheelInvert=" .. wheel_invert .. "\n", 1)
        else
          ext_text = ext_text .. "\n[ReaTooled]\nWheelInvert=" .. wheel_invert .. "\n"
        end
      end
      write_file(REC .. "/keys/reaper-extstate.ini", ext_text)
    end
    -- Whole sections replaced (menus/toolbars, screensets, theme settings);
    -- mouse modifier contexts are restored one modifier at a time, so they
    -- go with the key-by-key settings
    for target, name in pairs({ ["reaper-menu.ini"] = "menus.ini", ["reaper-themeconfig.ini"] = "themeconfig.ini" }) do
      local data = read_file(CONFIG .. "/" .. name)
      if data then write_file(REC .. "/sections/" .. target, data) end
    end
    if screensets_patch then write_file(REC .. "/sections/reaper-screensets.ini", screensets_patch) end
    local mouse = read_file(CONFIG .. "/mouse.ini")
    if mouse then write_file(REC .. "/keys/reaper-mouse.ini", mouse) end
    -- Shortcuts: "+ line" = added, "- old" then "= new" = replaced
    local kb = {}
    for _, l in ipairs(add_key) do kb[#kb + 1] = "+ " .. l end
    for i, l in pairs(replace_line) do
      kb[#kb + 1] = "- " .. user_lines[i]
      kb[#kb + 1] = "= " .. l
    end
    -- "x line" = an earlier ReaTooled shortcut that was removed
    for i in pairs(remove_line) do kb[#kb + 1] = "x " .. user_lines[i] end
    write_file(REC .. "/kb.txt", table.concat(kb, "\n") .. "\n")
    -- Whole files written (ReaImGui windows, cursors, templates ...)
    local files = {}
    for _, rel in ipairs(list_files(CONFIG .. "/files/ReaImGui")) do files[#files + 1] = "ReaImGui/" .. rel end
    for _, rel in ipairs(folder_copied) do files[#files + 1] = rel end
    for _, rel in ipairs(files) do
      local src = (rel:match("^ReaImGui/") and (CONFIG .. "/files/" .. rel)) or (RES .. "/" .. rel)
      copy_file(src, REC .. "/files/" .. rel)
    end
    write_file(REC .. "/files.txt", table.concat(files, "\n") .. "\n")
    -- The whole configuration as applied: the next update's baseline
    for _, rel in ipairs(list_files(CONFIG)) do
      if not rel:match("^files/") and not rel:match("report") and not rel:match("_found%.txt$") then
        copy_file(CONFIG .. "/" .. rel, REC .. "/config/" .. rel)
      end
    end
    write_file(REC .. "/record.txt", "ReaTooled setup record 1\nSet up " .. SETUP_VER ..
      "\nConfig " .. CONFIG_VER .. "\nRelease " .. CONFIG_LABEL .. "\nDate: " .. os.date("%Y-%m-%d %H:%M:%S") ..
      "\nMode: " .. (UPDATE and ("update from " .. (BASE_VER ~= "" and BASE_VER or "?")) or "setup") .. "\n")
  end

  ------------------------------------------------------------
  -- 6. Start the helper, then tell the user what's left
  ------------------------------------------------------------

  -- The details go in a report file; the message only says what matters
  local details = {
    "ReaTooled setup, " .. os.date("%Y-%m-%d %H:%M:%S") .. " (Set up " .. SETUP_VER .. ", config " .. CONFIG_LABEL .. ")",
    "Backup of your settings: " .. backup_dir,
    "Shortcuts: " .. #add_key .. " added" ..
      (legacy_updated > 0 and (", " .. legacy_updated .. " from an earlier ReaTooled updated") or "") ..
      (legacy_removed > 0 and (", " .. legacy_removed .. " old ReaTooled shortcut(s) removed") or "") ..
      (platform_removed > 0 and (", " .. platform_removed .. " ReaTooled shortcut(s) that don't work on this system removed") or "") ..
      (#conflicts > 0 and (", " .. use_ours .. " clash(es) set to ReaTooled's, " .. kept .. " kept as yours") or "") ..
      (main_clashes > 0 and (" (" .. main_clashes .. " of them your main-window shortcuts, which work with the button OFF either way)") or "") ..
      (remembered_kept > 0 and (" (" .. remembered_kept .. " of them as you chose before)") or "") ..
      (given_back > 0 and (", " .. given_back .. " given back to your own action") or "") ..
      (rekeyed > 0 and (", " .. rekeyed .. " given another key") or "") ..
      (midi_conflicts > 0 and (" (" .. midi_conflicts .. " of the clashes in the MIDI editor)") or "") .. ".",
    "Script settings: " .. ext_count .. ". Files: " .. copied .. " copied" ..
      (kept_files > 0 and (", " .. kept_files .. " of your own templates/FX chains kept") or "") .. ".",
    theme_note,
    UPDATE and "Screensets, docked windows and floating toolbar windows: kept as you have them (update)." or
    ("Screenset: the ReaTooled layout opens on the first start (your REAPER window keeps its size and place)" ..
      (screenset_needs_window and "; the window size is added when REAPER quits." or ".")),
    hook_note,
    "Mousewheel: ReaTooled's wheel scripts set to " .. (wheel_invert == "1" and "Reversed" or "Standard") .. " (" .. wheel_note .. ")" ..
      (UPDATE and "." or "; \"Scrolling and zooming\" opens on the first start."),
  }
  for _, n in ipairs(TB.notes) do details[#details + 1] = "Toolbars: " .. n end
  if next(TB.win_rename) then
    local t = {}
    for w, v in pairs(TB.win_rename) do t[#t + 1] = w .. " -> " .. v end
    details[#details + 1] = "Toolbars: ReaTooled's toolbar windows moved off yours (window " .. table.concat(t, ", ") .. ")."
  end
  if next(ID_MAP) or next(ID_GONE) then
    local n1, n2 = 0, 0
    for _ in pairs(ID_MAP) do n1 = n1 + 1 end
    for _ in pairs(ID_GONE) do n2 = n2 + 1 end
    details[#details + 1] = "Renamed scripts: " .. n1 .. " (their shortcuts, buttons and mouse modifiers follow); removed scripts: " .. n2 .. " (their shortcuts removed)."
  end
  if UPDATE then
    table.insert(details, 2, "Update from v" .. (BASE_VER ~= "" and BASE_LABEL or "?") .. " to v" .. CONFIG_LABEL ..
      " (baseline: " .. BASE_REC .. ")")
    details[#details + 1] = "Toolbars and menus updated: " .. (#upd.menus_updated > 0 and table.concat(upd.menus_updated, "; ") or "none")
    if #upd.menus_merged > 0 then
      details[#details + 1] = "Toolbars and menus you changed, with ReaTooled's changes merged in: " ..
        table.concat(upd.menus_merged, "; ")
    end
    if #upd.menus_kept > 0 then
      details[#details + 1] = "Toolbars and menus you changed, kept as yours (no record of ReaTooled's earlier version): " ..
        table.concat(upd.menus_kept, "; ")
    end
    details[#details + 1] = "Settings updated: " .. upd.keys_updated .. ", kept as you changed them: " .. upd.keys_kept ..
      (#upd.kept_names > 0 and (" (" .. table.concat(upd.kept_names, "; ") .. (upd.keys_kept > #upd.kept_names and "; ..." or "") .. ")") or "")
    if upd.keys_removed > 0 then
      details[#details + 1] = "Settings ReaTooled no longer sets, back to REAPER's default: " .. upd.keys_removed
    end
    if #upd.forced_names > 0 then
      details[#details + 1] = "Set by ReaTooled even though you'd changed them (fixes everyone needs): " ..
        table.concat(upd.forced_names, ", ")
    end
    details[#details + 1] = "Script settings: only new ones added (" .. ext_count .. ")." ..
      (upd.files_kept > 0 and (" Your changed cursors/menu sets kept: " .. upd.files_kept .. ".") or "")
  end
  local named = {}
  for _, n in ipairs(left_without) do
    if n and n ~= "" and not tostring(n):match("^%d+$") then named[#named + 1] = n end   -- (no blank "0" entries)
  end
  if #named > 0 then
    details[#details + 1] = "ReaTooled actions without a shortcut (you kept your own key): " .. table.concat(named, "; ")
  end
  if #gave_away > 0 then
    details[#details + 1] = "Your actions now without a shortcut (their key went to ReaTooled): " .. table.concat(gave_away, "; ")
  end
  if clash_fallback then
    details[#details + 1] = "ReaImGui isn't running yet (an extension loads when REAPER starts), so the shortcut clashes weren't shown: every clashing key was kept as yours" ..
      (main_clashes > 0 and " (your main-window shortcuts on ReaTooled's keys work with the ReaTooled Shortcuts button OFF)." or ".")
  end
  if #missing > 0 then
    local names = {}
    for _, m in ipairs(missing) do names[#names + 1] = (m:gsub("^%s+", "")) end
    details[#details + 1] = "Tools by other developers not installed (install them from Extensions > ReaPack > Browse packages): " ..
      table.concat(names, "; ")
  end
  write_file(RES .. "/Data/ReaTooled/setup_report.txt", table.concat(details, "\n") .. "\n")

  -- Only problems are shown
  local problems = {}
  if theme_note:find("NOT", 1, true) then problems[#problems + 1] = theme_note end
  if hook_note:find("NOT", 1, true) then problems[#problems + 1] = hook_note end
  if clash_fallback and #conflicts > 0 then
    problems[#problems + 1] = "Some of your own key commands use the same keys as ReaTooled's. To pick which " ..
      "to keep while the ReaTooled Shortcuts button is ON, choose Extensions > ReaTooled > Shortcut conflicts " ..
      "after REAPER restarts."
  end
  local problem_text = #problems > 0 and ("\n\nPlease note:\n" .. table.concat(problems, "\n")) or ""

  -- (ReaTooled actions left without a key aren't listed here: the shortcut window already showed
  -- them, and keeping your own keys there was the choice. They're in setup_report.txt)
  local skipped_text = ""

  local quit_cmd = find_cmd("File: Quit REAPER", 40004)
  local restart_now = false
  -- The last message: its title says what's done, and that REAPER restarts to finish
  local done_title = CHOICES_MODE and T_CHOICES or (UPDATE and "ReaTooled is updated" or "ReaTooled is installed")
  local done_text = (CHOICES_MODE and "Your choices for the shortcut conflicts are saved.")
    or (UPDATE and ("ReaTooled is updated to v" .. CONFIG_LABEL .. "."))
    or ""   -- (a first setup: the title says "ReaTooled is installed" already)
  local lead = done_text ~= "" and (done_text .. "\n\n") or ""
  -- (kept short: what's done, the restart, where the backup is and how to undo)
  local backup_text = "\n\nTo go back to your previous setup at any time, choose " ..
    "Extensions > ReaTooled > Restore settings from a backup.\n\nYour previous settings are backed up to: " .. backup_dir
  if quit_cmd then
    local kept_text = ""
    if UPDATE and #upd.menus_merged > 0 then
      kept_text = "\n\nToolbars you changed got ReaTooled's new buttons merged in; your own buttons were kept."
    end
    if UPDATE and #upd.menus_kept > 0 then
      kept_text = kept_text .. "\n\nToolbars you changed were kept as yours (" .. table.concat(upd.menus_kept, ", ") ..
        "): ReaTooled's new versions of them weren't applied."
    end
    if kept_text ~= "" then kept_text = kept_text .. " Details in Data/ReaTooled/setup_report.txt." end
    restart_now = (msg(lead .. "Restart REAPER now to finish?\n\nREAPER asks first if you have " ..
      "unsaved work. (No: it finishes the next time you quit REAPER.)" .. kept_text .. problem_text ..
      skipped_text .. backup_text, 4, done_title) == 6)
  else
    msg(lead .. "Quit REAPER and open it again to finish." .. problem_text .. skipped_text ..
      backup_text, 0, done_title)
  end

  if not clash_fallback then save_choices() end

  if not launch_helper(restart_now) then
    msg("The finishing step couldn't be prepared (no permission to write in\n" .. PENDING ..
        ").\n\nYour settings from before were backed up to:\n" .. backup_dir ..
        "\n\nSome changes may already have been made. To put everything back, choose " ..
        "Extensions > ReaTooled > Restore settings from a backup, and pick that backup. Please contact " ..
        "support.", 0, UPDATE and "ReaTooled Update: Problem" or T_PROBLEM)
    return
  end

  if restart_now then
    discard_empty_project()
    reaper.Main_OnCommand(quit_cmd, 0)
    -- (still running a few seconds later: "Save changes?" was cancelled, so REAPER stayed open)
    local t0 = reaper.time_precise()
    local function still_open()
      if reaper.time_precise() - t0 < 5 then reaper.defer(still_open) return end
      msg("REAPER didn't quit, so " .. (UPDATE and "the update" or "the setup") .. " isn't finished yet.\n\n" ..
          "It finishes by itself the next time you quit REAPER (File > Quit), and REAPER then opens again.",
          0, UPDATE and "ReaTooled Update: Restart REAPER to Finish" or "ReaTooled Installation: Restart REAPER to Finish")
    end
    reaper.defer(still_open)
  end
end

local shown_rows = 0
for _, c in ipairs(conflicts) do if not c.hidden then shown_rows = shown_rows + 1 end end
if CHOICES_MODE and shown_rows == 0 then
  msg("None of ReaTooled's shortcuts use keys you use for something else, so there are no choices to change.", 0, T_CHOICES)
  return
end
if shown_rows > 0 then
  if not clash_window() then
    -- No ReaImGui: nothing is asked, every clashing key stays yours
    clash_fallback = true
    apply_choices()
    finish_setup()
  end
else
  apply_choices()   -- (choices remembered from before, if any)
  finish_setup()
end

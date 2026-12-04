--[[
-- @description ReaTooled - Restore settings from a backup
-- @version 1.1.9
-- @author Brendan Baker
-- @link https://brendanpatrickbaker.com/reatooled/
-- @about
    # Puts your REAPER settings back the way they were in a ReaTooled backup
    "Set up ReaTooled" backs up your settings before it changes anything
    (the first time to Data/ReaTooled/Backups/Before ReaTooled). This script
    lets you pick one of those backups and puts back everything Set up
    changes: shortcuts, menus and toolbars, mouse modifiers, preferences and
    theme, screensets, script settings, SWS settings, the startup script, and
    the cursors, menu sets, templates and FX chains ReaTooled added.
    Your plugins and plugin lists, projects, ReaPack and the installed
    scripts are never touched.
    For a backup made by Set up 2.2 or later you can also choose to remove
    only ReaTooled's changes and keep everything you changed after setup.
    Your current settings are backed up first, so a restore can be undone by
    restoring that backup. REAPER quits, the files are put back, and the same
    copy of REAPER opens again.
-- CHANGELOG
-- v1.1.9 Questions are the window's title. Same steps as Uninstall: first "Restore your settings from ...?" (Yes/No, saying what comes
--        next), then "Keep your own customizations?"; no confirmation at the end (its summary goes in
--        restore_report.txt). Clearer question: "Keep your own customizations?" (what they are, Yes keeps them, No removes
--        them too). Run by Uninstall ReaTooled: its own title, "Cancel: don't uninstall", and no second
--        confirmation
-- v1.1.8 The restore question is a yes/no question its buttons answer ("Keep the changes you made
--        yourself?")
-- v1.1.7 Used by "Uninstall ReaTooled": picks the "Before ReaTooled" backup by itself and marks
--        the uninstall's last step for after the restart (Data/ReaTooled/uninstall_pending.txt)
-- v1.1.6 Installing the ReaTooled package again after a restore starts setup again (asking first)
-- v1.1.5 With ReaTooled Shortcuts off (your own mouse modifiers in place), turns them back on
--        first (and off again if you cancel). "Put everything back exactly" puts back the
--        backup's mouse modifiers exactly; "Keep my later changes" also keeps what you changed
--        in your own mouse setup (shortcuts off) since setup. Removing ReaTooled also removes
--        the two saved mouse setups
-- v1.1.4 "Keep my later changes" also puts back earlier ReaTooled shortcuts that Set up
--        removed when upgrading (if their key is still free), and settings Set up removed
--        (such as an earlier theme's font lines), unless you've set them again since.
--        Finds your backed-up preferences whatever the case of the section name ([reaper]
--        on macOS), so they're put back instead of removed
-- v1.1.3 "Keep my later changes" now also puts back your window layout (docked
--        windows, dockers, toolbars) and your screensets as they were before ReaTooled;
--        fixed settings in [reaper] (lowercase, as on macOS) counting as "you changed it";
--        also restores reaper-wndpos.ini; puts your own theme back whenever a ReaTooled
--        theme is still selected (even if REAPER wrote its path differently)
-- v1.1.2 Ignores the REAPER window size when checking whether you changed the screenset
-- v1.1.1 Stops the ReaTooled Starter extension from starting Set up again after a restore
-- v1.1 New choice: remove ReaTooled but keep the changes you made after setup
-- v1.0 Initial version
--]]

------------------------------------------------------------
-- SETTINGS
------------------------------------------------------------

-- Files in REAPER's folder that "Set up ReaTooled" changes. Only these are
-- restored (plugin lists, reapack.ini and everything else are left alone).
local RESTORE_FILES = {
  "reaper.ini", "reaper-kb.ini", "reaper-menu.ini", "reaper-mouse.ini",
  "reaper-screensets.ini", "reaper-themeconfig.ini", "reaper-extstate.ini", "reaper-wndpos.ini",
  "S&M.ini", "sws-autocoloricon.ini", "Xenakios_Commands.ini", "BR.ini",
  "S&M_Cyclactions.ini",
  "Scripts/__startup.lua",
}

-- Folders ReaTooled copies files into. Only the files the ReaTooled
-- configuration has are restored or removed; the user's others are left alone.
local RESTORE_FOLDERS = {
  "ReaImGui", "Cursors", "MenuSets", "FXChains", "ProjectTemplates", "TrackTemplates",
}

------------------------------------------------------------

local TITLE       = _G.REATOOLED_UNINSTALL and "Uninstall ReaTooled" or "Restore ReaTooled backup"
local RES         = reaper.GetResourcePath():gsub("\\", "/")
local CONFIG      = RES .. "/Data/ReaTooled/Config"
local PENDING     = RES .. "/Data/ReaTooled/Pending"
local BACKUP_ROOT = RES .. "/Data/ReaTooled/Backups"
local SETUP       = RES .. "/Scripts/ReaTooled/Startup/ReaTooled_Set up ReaTooled.lua"
local EEL_STARTUP = "Scripts/__startup.eel"
local EEL_MARK    = "ReaTooled first run"   -- in the __startup.eel the config zip adds

local function msg(text, buttons) return reaper.ShowMessageBox(text, TITLE, buttons or 0) end
-- A question window: the question is its title (bold on macOS, so not repeated in the text there;
-- on Windows and Linux the title is only in the title bar, so it's the text's first line too)
local IS_MAC_OS = reaper.GetOS():find("OSX") ~= nil or reaper.GetOS():find("mac") ~= nil
local function ask(question, body, buttons)
  return reaper.ShowMessageBox(IS_MAC_OS and body or (question .. "\n\n" .. body), question, buttons)
end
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

local function copy_file(src, dst)
  local data = read_file(src)
  if not data then return false end
  return write_file(dst, data)
end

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

local function find_cmd(name, guess)
  if guess and reaper.kbd_getTextFromCmd(guess, 0) == name then return guess end
  for id = 1, 65535 do
    if reaper.kbd_getTextFromCmd(id, 0) == name then return id end
  end
  return nil
end

------------------------------------------------------------
-- Checks
------------------------------------------------------------

if not exists(SETUP) then
  msg("Could not find \"Set up ReaTooled\", which this needs to finish the restore:\n" .. SETUP ..
      "\n\nReinstall ReaTooled in ReaPack and try again.")
  return
end

if exists(PENDING .. "/copy.txt") or exists(PENDING .. "/merge.txt") or exists(PENDING .. "/remove.txt") then
  msg("ReaTooled still has unfinished changes waiting for REAPER to restart.\n\n" ..
      "Quit REAPER and open it again first, then run this again.")
  return
end

------------------------------------------------------------
-- Pick a backup
------------------------------------------------------------

local backups = {}
reaper.EnumerateSubdirectories(BACKUP_ROOT, -1)
do
  local i = 0
  while true do
    local name = reaper.EnumerateSubdirectories(BACKUP_ROOT, i)
    if not name then break end
    local info = read_file(BACKUP_ROOT .. "/" .. name .. "/backup_info.txt")
    if info then
      backups[#backups + 1] = { name = name, date = info:match("Date:%s*([^\r\n]+)") or "" }
    end
    i = i + 1
  end
end

if #backups == 0 then
  msg("There are no ReaTooled backups in:\n" .. BACKUP_ROOT ..
      "\n\n(\"Set up ReaTooled\" makes one before it changes anything.)")
  return
end

-- "Before ReaTooled" first, then the newest first
table.sort(backups, function(a, b)
  if a.name == "Before ReaTooled" then return b.name ~= "Before ReaTooled" end
  if b.name == "Before ReaTooled" then return false end
  return a.date > b.date
end)

local chosen
local UNINSTALL = _G.REATOOLED_UNINSTALL   -- (run by "Uninstall ReaTooled")
if UNINSTALL and backups[1].name == "Before ReaTooled" then
  chosen = backups[1]
elseif #backups == 1 then
  chosen = backups[1]
else
  local items = {}
  for i, b in ipairs(backups) do
    local label = b.name .. ((b.date ~= "" and not b.name:find(b.date:sub(1, 10), 1, true))
      and ("  (" .. b.date .. ")") or "")
    items[i] = label:gsub("[|!#<>]", " ")
  end
  local x, y = reaper.GetMousePosition()
  gfx.init(TITLE, 0, 0, 0, x, y)
  gfx.x, gfx.y = gfx.screentoclient(x, y)
  local pick = gfx.showmenu("#Restore which backup?|" .. table.concat(items, "|"))
  gfx.quit()
  if pick < 2 then return end
  chosen = backups[pick - 1]
end

local SRC = BACKUP_ROOT .. "/" .. chosen.name

------------------------------------------------------------
-- INI files: { pre = {...}, order = {names}, sec = {name = {lines}} }
------------------------------------------------------------

local function lines_of(text)
  local out = {}
  for line in ((text or "") .. "\n"):gmatch("(.-)\r?\n") do out[#out + 1] = line end
  if out[#out] == "" then out[#out] = nil end
  return out
end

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
    if ini.sec[name] then
      if #out > 0 then out[#out + 1] = "" end
      out[#out + 1] = "[" .. name .. "]"
      for _, l in ipairs(ini.sec[name]) do out[#out + 1] = l end
    end
  end
  return table.concat(out, "\n") .. "\n"
end

-- { section = { key = value } } (later lines win)
local function ini_values(text)
  local ini, out = ini_parse(text), {}
  for _, name in ipairs(ini.order) do
    out[name] = out[name] or {}
    for _, l in ipairs(ini.sec[name]) do
      local k, v = l:match("^([^=]+)=(.*)$")
      if k then out[name][k] = v end
    end
  end
  return out
end

local cache = {}
local function values_of(path)
  if cache[path] == nil then cache[path] = ini_values(read_file(path) or "") end
  return cache[path]
end

local function same_value(a, b)
  if a == b then return true end
  if a == nil or b == nil then return false end
  local na, nb = tonumber(a), tonumber(b)
  if na and nb then return math.abs(na - nb) <= 1e-9 * math.max(1, math.abs(na), math.abs(nb)) end
  return (a:match("^%s*(.-)%s*$")) == (b:match("^%s*(.-)%s*$"))
end

local function same_lines(a, b)
  if not a or not b then return a == b end
  if #a ~= #b then return false end
  for i = 1, #a do
    if (a[i]:match("^%s*(.-)%s*$")) ~= (b[i]:match("^%s*(.-)%s*$")) then return false end
  end
  return true
end

------------------------------------------------------------
-- The plan: files to write, files to remove, settings to merge
------------------------------------------------------------

local plan = {
  copies  = {},   -- { rel, data }   written whole after REAPER quits
  remove  = {},   -- rel             removed after REAPER quits
  merges  = {},   -- rel -> patch    merged key by key after REAPER quits
  ext     = {},   -- { section, key, value or nil }  script settings, applied now
  touched = {},   -- rel -> true     backed up before anything changes
  report  = {},
}
local function touch(rel) plan.touched[rel] = true end
local function plan_copy(rel, data) plan.copies[#plan.copies + 1] = { rel, data }; touch(rel) end
local function plan_remove(rel) plan.remove[#plan.remove + 1] = rel; touch(rel) end
local function report(line) plan.report[#plan.report + 1] = line end

local function startup_eel()
  if exists(SRC .. "/" .. EEL_STARTUP) then
    plan_copy(EEL_STARTUP, read_file(SRC .. "/" .. EEL_STARTUP))
  elseif (read_file(RES .. "/" .. EEL_STARTUP) or ""):find(EEL_MARK, 1, true) then
    plan_remove(EEL_STARTUP)
  end
end

------------------------------------------------------------
-- A. Put everything back exactly as it was in the backup
------------------------------------------------------------

local function plan_full()
  local function consider(rel)
    if exists(SRC .. "/" .. rel) then
      plan_copy(rel, read_file(SRC .. "/" .. rel))
    elseif exists(RES .. "/" .. rel) then
      plan_remove(rel)
    end
  end
  for _, rel in ipairs(RESTORE_FILES) do consider(rel) end
  -- In the folders, only the files that come with the ReaTooled configuration
  -- (the user's other script windows, templates etc. stay as they are). A
  -- backup made by a restore holds exactly the files that restore changed, so
  -- all of its files count too.
  local made_by_restore = (read_file(SRC .. "/backup_info.txt") or ""):find("before restoring", 1, true)
  local seen = {}
  for _, folder in ipairs(RESTORE_FOLDERS) do
    local roots = { CONFIG .. "/files/" .. folder }
    if made_by_restore then roots[2] = SRC .. "/" .. folder end
    for _, root in ipairs(roots) do
      for _, rel in ipairs(list_files(root)) do
        local full = folder .. "/" .. rel
        if not seen[full] then
          seen[full] = true
          consider(full)
        end
      end
    end
  end
  startup_eel()
end

------------------------------------------------------------
-- B. Remove ReaTooled, keep the user's later changes
--
-- Each setup saved a record (Backups/<name>/applied) of what it set. For
-- every setting ReaTooled set:
--   still ReaTooled's value  -> back to the value before that setup
--   changed since            -> the user's change, kept
-- Settings ReaTooled never touched are left alone.
------------------------------------------------------------

local function record_of(b) return BACKUP_ROOT .. "/" .. b.name .. "/applied" end
local function has_record(b) return exists(record_of(b) .. "/record.txt") end

-- The setups from the chosen backup on, oldest first
local records = {}
for _, b in ipairs(backups) do
  if has_record(b) and (b == chosen or b.date >= chosen.date) then records[#records + 1] = b end
end
table.sort(records, function(a, b) return a.date < b.date end)

-- The window layout (which windows are open, docked and where, the dockers,
-- toolbars) lives in reaper.ini. Loading the ReaTooled screenset changes it, and
-- REAPER rewrites it all the time, so it is never "your change": removing
-- ReaTooled always puts back the layout from before that setup.
local LAYOUT_MAIN = { "^dock", "_dock$", "_dock_pos$", "_vis$", "^toppane", "^leftpanewid", "^fsautohidedock$", "^wnd_state$" }
local LAYOUT_WINDOW_KEYS = { dock = true, wnd_vis = true, docked = true, visible = true }
local function layout_section(sec)
  local l = sec:lower()
  return l == "reaperdockpref" or l:match("^toolbar:%d+$") ~= nil
end
local function is_layout(sec, key)
  if sec:lower() == "reaper" then
    for _, p in ipairs(LAYOUT_MAIN) do if key:match(p) then return true end end
    return false
  end
  return layout_section(sec) or LAYOUT_WINDOW_KEYS[key] == true
end

-- Patch lines that make reaper.ini's layout exactly the backup's
local function layout_patch(backup_ini_path)
  local base = values_of(backup_ini_path)
  local cur = values_of(RES .. "/reaper.ini")
  local function lower_map(t) local m = {} for name, kv in pairs(t) do m[name:lower()] = { name = name, kv = kv } end return m end
  local b, c = lower_map(base), lower_map(cur)
  local names = {}
  for l in pairs(b) do names[l] = true end
  for l in pairs(c) do names[l] = true end
  local sorted = {}
  for l in pairs(names) do sorted[#sorted + 1] = l end
  table.sort(sorted)
  local out, n = {}, 0
  for _, l in ipairs(sorted) do
    local bk = b[l] and b[l].kv or {}
    local ck = c[l] and c[l].kv or {}
    local name = (c[l] or b[l]).name
    local lines, keys = {}, {}
    for k in pairs(bk) do keys[k] = true end
    for k in pairs(ck) do keys[k] = true end
    local klist = {}
    for k in pairs(keys) do klist[#klist + 1] = k end
    table.sort(klist)
    for _, k in ipairs(klist) do
      if is_layout(name, k) and not same_value(ck[k], bk[k]) then
        lines[#lines + 1] = bk[k] and (k .. "=" .. bk[k]) or ("!delete " .. k)
      end
    end
    if #lines > 0 then
      out[#out + 1] = "[" .. name .. "]"
      for _, x in ipairs(lines) do out[#out + 1] = x end
      n = n + #lines
    end
  end
  return table.concat(out, "\n"), n
end

local function plan_keep()
  local kept, reverted = 0, 0
  local kept_names = {}

  -- 1. Settings merged key by key: preferences, SWS settings, mouse modifiers,
  --    script settings. item[target][section][key] = { rt = value, base = value }
  local items, order = {}, {}
  for _, b in ipairs(records) do
    for _, rel in ipairs(list_files(record_of(b) .. "/keys")) do
      if not items[rel] then items[rel] = {}; order[#order + 1] = rel end
      local rt = values_of(record_of(b) .. "/keys/" .. rel)
      local base_raw = values_of(BACKUP_ROOT .. "/" .. b.name .. "/" .. rel)
      -- section names in any case: the backup may say [reaper] where the record says [REAPER]
      local base = setmetatable({}, { __index = function(_, sec)
        if base_raw[sec] then return base_raw[sec] end
        local want = tostring(sec):lower()
        for name, kv in pairs(base_raw) do if name:lower() == want then return kv end end
      end })
      for sec, kv in pairs(rt) do
        local t = items[rel][sec]
        if not t then
          t = {}
          items[rel][sec] = t
          -- Mouse modifier contexts were replaced whole: modifiers that were
          -- there before and that ReaTooled's context doesn't have count too
          if rel == "reaper-mouse.ini" and sec ~= "hasimported" then
            for k, v in pairs(base[sec] or {}) do t[k] = { base = v } end
          end
        end
        if rel == "reaper-mouse.ini" and sec ~= "hasimported" then
          for _, it in pairs(t) do it.rt = nil end   -- this setup replaced the whole context again
        end
        for k, v in pairs(kv) do
          if not t[k] then t[k] = { base = (base[sec] or {})[k] } end
          t[k].rt = v
        end
      end
      -- "!delete key" lines: settings this setup removed (rt = false)
      local raw = ini_parse(read_file(record_of(b) .. "/keys/" .. rel) or "")
      for _, sec in ipairs(raw.order) do
        for _, l in ipairs(raw.sec[sec]) do
          local k = l:match("^!delete%s+(.-)%s*$")
          if k then
            items[rel][sec] = items[rel][sec] or {}
            local t = items[rel][sec]
            if not t[k] then t[k] = { base = (base[sec] or {})[k] } end
            t[k].rt = false
          end
        end
      end
    end
  end

  local current_file = {}
  local function current_in_file(rel, sec, key)
    if not current_file[rel] then
      -- section names in any case ([reaper] on macOS = [REAPER])
      current_file[rel] = {}
      for name, kv in pairs(values_of(RES .. "/" .. rel)) do
        local t = current_file[rel][name:lower()] or {}
        for k, v in pairs(kv) do t[k] = v end
        current_file[rel][name:lower()] = t
      end
    end
    return (current_file[rel][sec:lower()] or {})[key]
  end
  local function current(rel, sec, key)
    if rel == "reaper-extstate.ini" then
      if reaper.HasExtState(sec, key) then return reaper.GetExtState(sec, key) end
      return nil
    end
    if rel == "reaper.ini" and sec:lower() == "reaper" then
      local ok, v = reaper.get_config_var_string(key)
      if ok then return v end
    end
    return current_in_file(rel, sec, key)
  end

  for _, rel in ipairs(order) do
    local patch = {}
    local secs = {}
    for sec in pairs(items[rel]) do secs[#secs + 1] = sec end
    table.sort(secs)
    for _, sec in ipairs(secs) do
      local lines = {}
      local keys = {}
      for k in pairs(items[rel][sec]) do keys[#keys + 1] = k end
      table.sort(keys)
      for _, k in ipairs(keys) do
        local it = items[rel][sec][k]
        -- a setting this setup removed is judged by the file: still absent = put it back
        local removed = (it.rt == false)
        local rtv = (not removed) and it.rt or nil
        local cur_v
        if removed then cur_v = current_in_file(rel, sec, k) else cur_v = current(rel, sec, k) end
        -- The theme: still ReaTooled's whenever a ReaTooled theme is selected
        -- (REAPER may write the path differently from Set up)
        local theme_key = rel == "reaper.ini" and sec:lower() == "reaper" and (k == "lastthemefn5" or k == "ui_img")
        if theme_key then
          if k == "lastthemefn5" and reaper.GetLastColorThemeFile then
            cur_v = reaper.GetLastColorThemeFile() or cur_v
          end
          if cur_v and cur_v:find("ReaTooled", 1, true) then cur_v = rtv end
        end
        if rel == "reaper.ini" and is_layout(sec, k) then
          -- the window layout is put back below
        elseif same_value(cur_v, rtv) then
          if not same_value(rtv, it.base) then
            reverted = reverted + 1
            if rel == "reaper-extstate.ini" then
              plan.ext[#plan.ext + 1] = { sec, k, it.base }
            elseif it.base then
              lines[#lines + 1] = k .. "=" .. it.base
            else
              lines[#lines + 1] = "!delete " .. k
            end
          end
        else
          kept = kept + 1
          report("kept (you changed it)   " .. rel .. "  [" .. sec .. "] " .. k)
        end
      end
      if #lines > 0 then
        patch[#patch + 1] = "[" .. sec .. "]"
        for _, l in ipairs(lines) do patch[#patch + 1] = l end
      end
    end
    if #patch > 0 and rel ~= "reaper-extstate.ini" then
      plan.merges[rel] = table.concat(patch, "\n") .. "\n"
      touch(rel)
    end
  end

  -- 1b. The window layout from before ReaTooled (see LAYOUT_MAIN)
  do
    local backup_ini = BACKUP_ROOT .. "/" .. records[1].name .. "/reaper.ini"
    if exists(backup_ini) then
      local patch, n = layout_patch(backup_ini)
      if n > 0 then
        plan.merges["reaper.ini"] = (plan.merges["reaper.ini"] or "") .. patch .. "\n"
        touch("reaper.ini")
        reverted = reverted + 1
        report("put back   your window layout (" .. n .. " setting(s) in reaper.ini)")
      end
    end
  end
  if exists(RES .. "/reaper-extstate.ini") then touch("reaper-extstate.ini") end

  -- 2. Whole sections: menus and toolbars, screensets, theme settings
  local sec_items, sec_order = {}, {}
  for _, b in ipairs(records) do
    for _, rel in ipairs(list_files(record_of(b) .. "/sections")) do
      if not sec_items[rel] then sec_items[rel] = {}; sec_order[#sec_order + 1] = rel end
      local rt = ini_parse(read_file(record_of(b) .. "/sections/" .. rel) or "")
      local base = ini_parse(read_file(BACKUP_ROOT .. "/" .. b.name .. "/" .. rel) or "")
      for _, sec in ipairs(rt.order) do
        local it = sec_items[rel][sec]
        if not it then
          it = { base = base.sec[sec] }
          sec_items[rel][sec] = it
        end
        it.rt = rt.sec[sec]
      end
    end
  end
  for _, rel in ipairs(sec_order) do
    local cur = ini_parse(read_file(RES .. "/" .. rel) or "")
    local changed = false
    local names = {}
    for sec in pairs(sec_items[rel]) do names[#names + 1] = sec end
    table.sort(names)
    for _, sec in ipairs(names) do
      local it = sec_items[rel][sec]
      -- The REAPER window size in a screenset is added after setup (and changes
      -- with the window), so it doesn't count as a change
      local function plain(lines)
        if not lines or rel ~= "reaper-screensets.ini" then return lines end
        local out = {}
        for _, l in ipairs(lines) do if not l:match("^mainwnd_") then out[#out + 1] = l end end
        return out
      end
      -- ReaTooled's screenset slots always go back to yours: the layout they
      -- hold is ReaTooled's, and REAPER rewrites them when they're loaded
      if rel == "reaper-screensets.ini" or same_lines(plain(cur.sec[sec]), plain(it.rt)) then
        if not same_lines(it.rt, it.base) then
          if it.base then
            if not cur.sec[sec] then cur.order[#cur.order + 1] = sec end
            cur.sec[sec] = it.base
          else
            cur.sec[sec] = nil
          end
          changed = true
          reverted = reverted + 1
        end
      else
        kept = kept + 1
        report("kept (you changed it)   " .. rel .. "  [" .. sec .. "]")
        if rel == "reaper-menu.ini" then kept_names[#kept_names + 1] = sec end
      end
    end
    if changed then plan_copy(rel, ini_text(cur)) end
  end

  -- 3. Shortcuts
  do
    local kb = lines_of(read_file(RES .. "/reaper-kb.ini") or "")
    local function norm(l) return (l:gsub("%s+", " "):match("^%s*(.-)%s*$")) end
    local function find(l)
      local n = norm(l)
      for i, x in ipairs(kb) do if norm(x) == n then return i end end
    end
    local changed = false
    for r = #records, 1, -1 do
      local lines = lines_of(read_file(record_of(records[r]) .. "/kb.txt") or "")
      local i = 1
      while i <= #lines do
        local l = lines[i]
        if l:sub(1, 2) == "+ " then
          local at = find(l:sub(3))
          if at then table.remove(kb, at); changed = true; reverted = reverted + 1
          else kept = kept + 1; report("kept (you changed it)   shortcut " .. l:sub(3)) end
          i = i + 1
        elseif l:sub(1, 2) == "x " then
          -- an earlier ReaTooled shortcut Set up removed: back, unless that key is taken now
          local old = l:sub(3)
          local f = {}
          for w in old:gmatch("%S+") do f[#f + 1] = w; if #f == 5 then break end end
          local taken = false
          if f[1] == "KEY" then
            for _, x in ipairs(kb) do
              local g = {}
              for w in x:gmatch("%S+") do g[#g + 1] = w; if #g == 5 then break end end
              if g[1] == "KEY" and g[2] == f[2] and g[3] == f[3] and g[5] == f[5] then taken = true; break end
            end
          end
          if not taken and not find(old) then
            kb[#kb + 1] = old; changed = true; reverted = reverted + 1
          elseif taken then
            kept = kept + 1; report("kept (key now used)     shortcut " .. old)
          end
          i = i + 1
        elseif l:sub(1, 2) == "- " and lines[i + 1] and lines[i + 1]:sub(1, 2) == "= " then
          local at = find(lines[i + 1]:sub(3))
          if at then kb[at] = l:sub(3); changed = true; reverted = reverted + 1
          else kept = kept + 1; report("kept (you changed it)   shortcut " .. lines[i + 1]:sub(3)) end
          i = i + 2
        else
          i = i + 1
        end
      end
    end
    if changed then plan_copy("reaper-kb.ini", table.concat(kb, "\n") .. "\n") end
  end

  -- 4. Whole files (ReaImGui windows, cursors, menu sets, templates, FX chains)
  do
    local f_items, f_order = {}, {}
    for _, b in ipairs(records) do
      for _, rel in ipairs(lines_of(read_file(record_of(b) .. "/files.txt") or "")) do
        if rel ~= "" then
          if not f_items[rel] then
            f_items[rel] = { base = BACKUP_ROOT .. "/" .. b.name .. "/" .. rel }
            f_order[#f_order + 1] = rel
          end
          f_items[rel].rt = read_file(record_of(b) .. "/files/" .. rel)
        end
      end
    end
    for _, rel in ipairs(f_order) do
      local it = f_items[rel]
      local cur = read_file(RES .. "/" .. rel)
      if cur ~= nil and cur == it.rt then
        local base = read_file(it.base)
        if base then
          if base ~= cur then plan_copy(rel, base); reverted = reverted + 1 end
        else
          plan_remove(rel); reverted = reverted + 1
        end
      elseif cur ~= nil then
        kept = kept + 1
        report("kept (you changed it)   " .. rel)
      end
    end
  end

  -- 5. The ReaTooled block in Scripts/__startup.lua (the rest is the user's)
  do
    local rel = "Scripts/__startup.lua"
    local text = read_file(RES .. "/" .. rel)
    if text then
      local out, inside, found, after = {}, false, false, false
      for _, line in ipairs(lines_of(text)) do
        if not inside and line:find("-- >>> ReaTooled startup", 1, true) then
          inside, found = true, true
        elseif inside then
          if line:find("-- <<< ReaTooled startup <<<", 1, true) then inside, after = false, true end
        elseif after and line == "" then
          after = false   -- the blank line the installer put after the block
        else
          after = false
          out[#out + 1] = line
        end
      end
      if found then
        local rest = table.concat(out, "\n")
        local had = exists(BACKUP_ROOT .. "/" .. records[1].name .. "/" .. rel)
        if rest:match("^%s*$") and not had then plan_remove(rel) else plan_copy(rel, rest .. "\n") end
        reverted = reverted + 1
      end
    end
  end

  startup_eel()

  -- ReaTooled's own setup markers
  for _, k in ipairs({ "SetupVersion", "LoadScreensetOnce", "SyncOnce" }) do
    plan.ext[#plan.ext + 1] = { "ReaTooled", k, nil }
  end

  return reverted, kept, kept_names
end

------------------------------------------------------------
-- Choose how, then confirm
------------------------------------------------------------

------------------------------------------------------------
-- ReaTooled Shortcuts off: your own mouse modifiers are in place, and ReaTooled's are
-- kept aside. Turned back on first, so what's restored (and backed up) is judged
-- against ReaTooled's setup; off again if nothing is restored.
------------------------------------------------------------
local SHORTCUTS_TOGGLE = RES .. "/Scripts/ReaTooled/Toggles/ReaTooled_Toggle ReaTooled Shortcuts.lua"
local TOOLS_LIB = RES .. "/Scripts/ReaTooled/Tools/ReaTooled_Tools lib.lua"
local SETUPS = "Data/ReaTooled/Mouse setups"
local turned_on = false
local function shortcuts_cmd()
  return exists(SHORTCUTS_TOGGLE) and reaper.AddRemoveReaScript(true, 0, SHORTCUTS_TOGGLE, true) or 0
end
if reaper.GetExtState("ReaTooled", "MouseSetup") == "off" then
  local cmd = shortcuts_cmd()
  if cmd ~= 0 and reaper.GetToggleCommandState(cmd) ~= 1 then
    reaper.Main_OnCommand(cmd, 0)
    turned_on = reaper.GetExtState("ReaTooled", "MouseSetup") ~= "off"
  end
end
local function back_off()   -- (nothing restored after all)
  if not turned_on then return end
  local cmd = shortcuts_cmd()
  if cmd ~= 0 and reaper.GetToggleCommandState(cmd) == 1 then reaper.Main_OnCommand(cmd, 0) end
end

-- The saved mouse setups go with ReaTooled
local function plan_remove_setups()
  for _, f in ipairs({ "on.txt", "off.txt" }) do
    if exists(RES .. "/" .. SETUPS .. "/" .. f) then plan_remove(SETUPS .. "/" .. f) end
  end
end

-- "Keep my later changes": what you changed in your own mouse setup (shortcuts off)
-- is kept too, over the same modifier in ReaTooled's
local function plan_keep_own_mouse()
  local ok, tools = pcall(dofile, TOOLS_LIB)
  local own = ok and type(tools) == "table" and tools.mouse_setup_own_changes and tools.mouse_setup_own_changes()
  if not own then return 0 end
  local rel = "reaper-mouse.ini"
  local ini = ini_parse(plan.merges[rel] or "")
  local n = 0
  local ctxs = {}
  for c in pairs(own) do ctxs[#ctxs + 1] = c end
  table.sort(ctxs)
  for _, c in ipairs(ctxs) do
    if not ini.sec[c] then ini.sec[c] = {}; ini.order[#ini.order + 1] = c end
    for flag = 0, 15 do
      local v = own[c][flag]
      if v then
        local key = "mm_" .. flag
        local keep = {}
        for _, l in ipairs(ini.sec[c]) do
          if l ~= "!delete " .. key and not l:match("^" .. key .. "=") then keep[#keep + 1] = l end
        end
        keep[#keep + 1] = (v == "-1") and ("!delete " .. key) or (key .. "=" .. v)
        ini.sec[c] = keep
        n = n + 1
        report("kept (you changed it)   reaper-mouse.ini  [" .. c .. "] " .. key .. " (your own setup, shortcuts off)")
      end
    end
  end
  if n > 0 then
    plan.merges[rel] = ini_text(ini)
    touch(rel)
  end
  return n
end

local keep_mode = false
-- The first question (Uninstall ReaTooled asked its own): restore, yes or no, and what comes next
local asks_keep = records[1] ~= nil and records[1] == chosen
if not UNINSTALL then
  local when = chosen.name == "Before ReaTooled" and "before you installed ReaTooled"
    or ("when the backup \"" .. chosen.name .. "\" was made" ..
        ((chosen.date ~= "" and not chosen.name:find(chosen.date:sub(1, 10), 1, true)) and (" (" .. chosen.date .. ")") or ""))
  if ask("Restore your settings from \"" .. chosen.name .. "\"?",
      "This restores REAPER's toolbars, menus, shortcuts, mouse behavior, preferences and theme " ..
      "to how they were " .. when .. ".\n\n" ..
      (asks_keep and ("After that, you'll be asked whether to keep the customizations you made yourself " ..
        "since then, like shortcuts you added, toolbars you edited or preferences you changed.\n\n") or "") ..
      "Then REAPER restarts (it asks first if you have unsaved work). Your current settings are " ..
      "backed up first, so you can undo this later.\n\n" ..
      "Your plugins, projects and extensions aren't affected, and ReaTooled's scripts stay installed.",
      4) ~= 6 then
    back_off()
    return
  end
end

if asks_keep then
  -- (the same question for Uninstall and a restore; only Cancel's meaning differs)
  local before = chosen.name == "Before ReaTooled"
  local since = before and "installing ReaTooled" or "this backup was made"
  local how = ask("Keep your own customizations?",
    "These are changes you made yourself after " .. since .. ", like shortcuts you added, " ..
    "toolbars you edited or preferences you changed.\n\n" ..
    "Not affected either way: your plugins, projects, the track templates and FX chains you " ..
    "saved yourself, and your other extensions.\n\n" ..
    "Yes (recommended): keep your customizations. Only ReaTooled's changes are removed.\n\n" ..
    "No: remove your customizations too. REAPER goes back exactly as it was " ..
    (before and "before ReaTooled." or ("in the backup \"" .. chosen.name .. "\".")) .. "\n\n" ..
    (UNINSTALL and "Cancel: don't uninstall." or "Cancel: don't restore."), 3)
  if how == 6 then keep_mode = true elseif how ~= 7 then back_off(); return end
end

local confirm
if keep_mode then
  local reverted, kept, kept_names = plan_keep()
  kept = kept + plan_keep_own_mouse()
  plan_remove_setups()
  for _, k in ipairs({ "MouseSetup", "MouseSetupOnTool", "MouseSetupOnModeOverrides", "MouseSetupToolWhileOff" }) do
    plan.ext[#plan.ext + 1] = { "ReaTooled", k, nil }
  end
  if reverted == 0 then
    msg("Nothing to remove: every setting ReaTooled set has been changed since, or is already back.")
    back_off()
    return
  end
  confirm = "Remove ReaTooled, keeping your later changes?\n\n" ..
    reverted .. " ReaTooled change(s) will be put back to how they were before." ..
    (kept > 0 and ("\n" .. kept .. " setting(s) you changed since will be kept.") or "") ..
    (#kept_names > 0 and ("\n\nThese toolbars/menus you edited stay as you have them " ..
      "(reset them yourself if you want):\n  " .. table.concat(kept_names, "\n  ", 1, math.min(#kept_names, 12)) ..
      (#kept_names > 12 and "\n  ..." or "")) or "") ..
    "\n\nThe full list goes in Data/ReaTooled/restore_report.txt."
else
  plan_full()
  if chosen.name == "Before ReaTooled" then plan_remove_setups() end   -- (ReaTooled's gone)
  if #plan.copies == 0 then
    msg("The backup \"" .. chosen.name .. "\" doesn't have any of the files ReaTooled changes, " ..
        "so there's nothing to restore.")
    back_off()
    return
  end
  confirm = "Restore \"" .. chosen.name .. "\"" ..
    (chosen.date ~= "" and (" from " .. chosen.date) or "") .. "?\n\n" ..
    "This puts back your shortcuts, menus and toolbars, mouse modifiers, preferences " ..
    "and theme, screensets, script settings, SWS settings and startup script as they " ..
    "were then. Anything changed in them since that backup is undone, not only ReaTooled's changes."
end

-- (asked already, at the start: no confirmation at the end. What's restored and kept goes in
-- restore_report.txt)
plan.report[#plan.report + 1] = confirm

------------------------------------------------------------
-- Back up the current files first
------------------------------------------------------------

local safety_name = os.date("%Y-%m-%d_%H%M%S") .. " before restore"
local SAFETY = BACKUP_ROOT .. "/" .. safety_name
local failed = {}
for rel in pairs(plan.touched) do
  if exists(RES .. "/" .. rel) and not copy_file(RES .. "/" .. rel, SAFETY .. "/" .. rel) then
    failed[#failed + 1] = rel
  end
end
if #failed == 0 then
  write_file(SAFETY .. "/backup_info.txt",
    "ReaTooled backup (made before restoring \"" .. chosen.name .. "\"" ..
    (keep_mode and ", keeping later changes" or "") .. ")\nDate: " ..
    os.date("%Y-%m-%d %H:%M:%S") .. "\nREAPER: " .. reaper.GetAppVersion() .. "\n")
end
if #failed > 0 or not exists(SAFETY .. "/backup_info.txt") then
  msg("Your current settings couldn't be backed up, so nothing was changed.\n\nCould not copy:\n  " ..
      table.concat(failed, "\n  ") .. "\n\nBackup folder:\n" .. SAFETY)
  return
end

------------------------------------------------------------
-- Prepare the files; the helper writes them after REAPER quits
------------------------------------------------------------

local function unstage()
  for _, f in ipairs({ "copy.txt", "merge.txt", "remove.txt", "restore.txt", "info.txt", "screenset_window.txt" }) do
    os.remove(PENDING .. "/" .. f)
  end
end

unstage()   -- anything left over from a setup or restore that didn't finish
local copies, merges = {}, {}
for _, c in ipairs(plan.copies) do
  if c[2] and write_file(PENDING .. "/files/" .. c[1], c[2]) then
    copies[#copies + 1] = c[1]
  else
    failed[#failed + 1] = c[1]
  end
end
for rel, data in pairs(plan.merges) do
  if write_file(PENDING .. "/merge/" .. rel, data) then merges[#merges + 1] = rel else failed[#failed + 1] = rel end
end
if #failed > 0 then
  unstage()
  msg("Some files couldn't be prepared, so nothing was changed:\n  " .. table.concat(failed, "\n  "))
  return
end
write_file(PENDING .. "/copy.txt", table.concat(copies, "\n") .. "\n")
if #merges > 0 then write_file(PENDING .. "/merge.txt", table.concat(merges, "\n") .. "\n") end
if #plan.remove > 0 then write_file(PENDING .. "/remove.txt", table.concat(plan.remove, "\n") .. "\n") end
write_file(PENDING .. "/restore.txt", chosen.name .. "\n")
write_file(PENDING .. "/info.txt", "Prepared by Restore settings from a backup 1.1.3 on " ..
  os.date("%Y-%m-%d %H:%M:%S") .. ": restoring \"" .. chosen.name .. "\"" ..
  (keep_mode and " (keeping later changes)" or "") .. "\n")

local quit_cmd = find_cmd("File: Quit REAPER", 40004)
local opt = { relaunch = quit_cmd ~= nil }
_G.REATOOLED_RELAUNCH_HELPER = opt
local ran, err = pcall(dofile, SETUP)
_G.REATOOLED_RELAUNCH_HELPER = nil

if not (ran and opt.started) then
  unstage()
  msg("The restore couldn't be started" .. (ran and "" or (" (" .. tostring(err) .. ")")) ..
      ".\n\nNothing was changed. Please contact support.")
  return
end

-- Keep the ReaTooled Starter extension from starting Set up again by itself
-- (running Set up yourself turns it back on)
write_file(RES .. "/Data/ReaTooled/starter_off.txt",
  "Written by Restore settings from a backup: the ReaTooled Starter won't start Set up by itself.\n")
os.remove(RES .. "/Data/ReaTooled/package_installed.txt")   -- (installing the package again asks again)
-- "Uninstall ReaTooled": its last step (removing ReaTooled in ReaPack) comes after the restart
if UNINSTALL then
  write_file(RES .. "/Data/ReaTooled/uninstall_pending.txt",
    "Written by Uninstall ReaTooled: after the restart, the ReaTooled Starter runs its last step.\n")
end

-- Script settings are changed now (REAPER saves them when it quits)
for _, e in ipairs(plan.ext) do
  if e[3] then reaper.SetExtState(e[1], e[2], e[3], true)
  else reaper.DeleteExtState(e[1], e[2], true) end
end

write_file(RES .. "/Data/ReaTooled/restore_report.txt",
  "ReaTooled restore, " .. os.date("%Y-%m-%d %H:%M:%S") .. ": \"" .. chosen.name .. "\"" ..
  (keep_mode and " (keeping later changes)" or " (everything)") .. "\n" ..
  "Your settings before this restore: " .. SAFETY .. "\n\n" ..
  "Put back: " .. #copies .. " file(s), " .. #merges .. " merged, " .. #plan.remove .. " removed, " ..
  #plan.ext .. " script setting(s)\n" ..
  (#plan.report > 0 and ("\n" .. table.concat(plan.report, "\n") .. "\n") or ""))

if quit_cmd then
  reaper.Main_OnCommand(quit_cmd, 0)
else
  msg("Now quit REAPER and open it again to finish the restore.")
end

-- @description ReaTooled - Panels library (shared by the "Toggle ... docker", "Toggle all panels" and "Toggle top toolbar" scripts)
-- @version 1.0
-- @date 2026.12.15
-- @author Brendan Baker
-- @link https://brendanpatrickbaker.com/reatooled/
-- @noindex
-- @about
--   Shows or hides REAPER's dockers by side of the main window (left, right, top, bottom), the
--   toolbar at the top of the main window, or all four dockers at once. Nothing runs in the
--   background: a button's lit state is set when you press it (a docker you close by hand leaves
--   its button lit until the next press).
--   The docker method (hide every docker with REAPER's "View: Show docker", then show again the
--   ones that stay) follows FeedTheCat's (Ilias-Timon Poulakis) MIT-licensed "Toggle show ... docker"
--   scripts. Needs js_ReaScriptAPI.
-- @changelog
--   v1.0 Initial version

local M = {}
local NS = "ReaTooled"
local SHOW_DOCKER = 40279                      -- View: Show docker (all dockers)
local POS = { bottom = 0, left = 1, top = 2, right = 3 }
local SIDES = { "left", "right", "top", "bottom" }
local ALL_KEY = "PanelsHiddenSides"            -- the sides "Toggle all panels" hid (kept)
local DIR = (select(2, reaper.get_action_context()) or ""):match("^(.*[/\\])") or ""

local function need_js()
  if reaper.JS_Window_ListAllChild then return true end
  reaper.ShowMessageBox("This needs the js_ReaScriptAPI extension (install it with ReaPack).", "ReaTooled", 0)
  return false
end

-- Direct child windows of 'parent' (the tab bars left out), whose title matches 'filter'
local function children(parent, filter)
  local list = {}
  local n, addrs = reaper.JS_Window_ListAllChild(parent)
  if n and n ~= 0 and addrs then
    for addr in (addrs .. ","):gmatch("(.-),") do
      local h = reaper.JS_Window_HandleFromAddress(addr)
      if h and reaper.JS_Window_GetClassName(h) ~= "WDLTabCtrl" and reaper.JS_Window_GetParent(h) == parent
         and (not filter or (reaper.JS_Window_GetTitle(h) or ""):match(filter)) then
        list[#list + 1] = h
      end
    end
  end
  return list
end

-- Every docker: { id, pos (0 bottom, 1 left, 2 top, 3 right, 4 floating), visible, kids }
local function dockers()
  local out = {}
  for _, h in ipairs(children(reaper.GetMainHwnd(), "REAPER_dock")) do
    local id = reaper.DockIsChildOfDock(h)
    local kids = children(h, ".")
    out[#out + 1] = { id = id, pos = reaper.DockGetPosition(id), visible = reaper.JS_Window_IsVisible(h),
                      kids = kids }
  end
  return out
end

-- Show one docker without changing its tab
local function show(d)
  if #d.kids == 1 then
    reaper.DockWindowActivate(d.kids[1])
  else
    local title = "ReaTooled_Panels"
    local tmp = reaper.JS_Window_Create(title, "", 0, 0, 0, 0)
    reaper.Dock_UpdateDockID(title, d.id)
    reaper.DockWindowAddEx(tmp, title, title, true)
    reaper.DockWindowRemove(tmp)
    reaper.JS_Window_Destroy(tmp)
  end
end

-- Which sides have a visible docker with something in it
local function shown_sides(list)
  local s = {}
  for _, d in ipairs(list) do if d.visible and #d.kids > 0 then s[d.pos] = true end end
  return s
end

-- Make exactly these positions visible (floating dockers keep what they had)
local function apply(list, want)
  if reaper.GetToggleCommandState(SHOW_DOCKER) == 1 then reaper.Main_OnCommand(SHOW_DOCKER, 0) end
  for _, d in ipairs(list) do
    local keep = (d.pos == 4) and d.visible or want[d.pos]
    if keep and #d.kids > 0 then show(d) end
  end
end

-- The other panel buttons show the new state too
local function cmd_of(file)
  local path = DIR .. file
  if not reaper.file_exists(path) then return 0 end
  return reaper.AddRemoveReaScript(true, 0, path, false)
end
local function refresh(list)
  local s = shown_sides(list or dockers())
  for _, side in ipairs(SIDES) do
    local c = cmd_of("ReaTooled_Toggle " .. side .. " docker.lua")
    if c ~= 0 then reaper.SetToggleCommandState(0, c, s[POS[side]] and 1 or 0); reaper.RefreshToolbar2(0, c) end
  end
  local c = cmd_of("ReaTooled_Toggle all panels.lua")
  if c ~= 0 then
    local any = false
    for _, side in ipairs(SIDES) do any = any or s[POS[side]] == true end
    reaper.SetToggleCommandState(0, c, any and 0 or 1)   -- (lit = panels hidden)
    reaper.RefreshToolbar2(0, c)
  end
end

-- Left, right, top or bottom: show the dockers on that side, or hide them
function M.toggle_side(side)
  if not need_js() then return end
  local list = dockers()
  local pos = POS[side]
  local has = false
  for _, d in ipairs(list) do if d.pos == pos and #d.kids > 0 then has = true end end
  if not has then refresh(list) return end   -- (nothing docked there)
  local want = shown_sides(list)
  want[4] = nil
  want[pos] = not want[pos] or nil
  apply(list, want)
  refresh()
  reaper.DeleteExtState(NS, ALL_KEY, true)   -- (a side changed by hand: "all" starts over)
end

-- All four sides: hide them (remembering which were showing), or bring those back
function M.toggle_all()
  if not need_js() then return end
  local list = dockers()
  local now = shown_sides(list)
  now[4] = nil
  if next(now) then
    local saved = {}
    for p in pairs(now) do saved[#saved + 1] = tostring(p) end
    reaper.SetExtState(NS, ALL_KEY, table.concat(saved, ","), true)
    apply(list, {})
  else
    local want = {}
    local saved = reaper.GetExtState(NS, ALL_KEY)
    for p in saved:gmatch("%d+") do want[tonumber(p)] = true end
    if not next(want) then for p = 0, 3 do want[p] = true end end   -- (nothing remembered: all of them)
    apply(list, want)
    reaper.DeleteExtState(NS, ALL_KEY, true)
  end
  refresh()
end

-- REAPER's own action for the toolbar at the top of the main window, found by its name
-- (the ID is kept, and checked again each time)
local TOP_KEY = "PanelsTopToolbarAction"
local function top_toolbar_action()
  local function fits(id)
    local name = (reaper.kbd_getTextFromCmd(id, 0) or ""):lower()
    return name:find("toolbar", 1, true) and name:find("top of main window", 1, true)
       and (name:find("show", 1, true) or name:find("toggle", 1, true)) and not name:find("dock", 1, true)
  end
  local kept = tonumber(reaper.GetExtState(NS, TOP_KEY))
  if kept and fits(kept) then return kept end
  for id = 40000, 43999 do
    if fits(id) then reaper.SetExtState(NS, TOP_KEY, tostring(id), true) return id end
  end
end

function M.toggle_top_toolbar(cmd)
  local id = top_toolbar_action()
  if not id then
    reaper.ShowMessageBox("REAPER's action for showing the toolbar at the top of the main window wasn't found " ..
      "in this version of REAPER (" .. reaper.GetAppVersion() .. ").", "ReaTooled", 0)
    return
  end
  reaper.Main_OnCommand(id, 0)
  local s = reaper.GetToggleCommandState(id)
  if cmd and s >= 0 then reaper.SetToggleCommandState(0, cmd, s); reaper.RefreshToolbar2(0, cmd) end
end

return M

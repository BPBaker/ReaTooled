--[[
-- @description ReaTooled - Shortcut conflicts
-- @version 1.2
-- @date 2026.12.12
-- @author Brendan Baker
-- @link https://brendanpatrickbaker.com/reatooled/
-- @about
    # Change your answers in the shortcut clash window
    When ReaTooled's shortcuts use keys you already use for something else, Set up asks which
    to keep, and updates remember what you chose (so you aren't asked again). This opens the
    same window with every key you were asked about, so you can change your mind either way:
    give a key you kept to ReaTooled, or give a key ReaTooled has back to your own action.
    Your settings are backed up first and REAPER restarts to finish, like an update.
    On Windows, a small window comes first with the Windows key choice (what the ReaTooled
    extension does with Windows key combinations while REAPER is in front), which takes effect
    right away, and a button for the shortcut clash window.
-- CHANGELOG
-- v1.2 Windows: the Windows key choice: only REAPER's own Windows key shortcuts reach REAPER
--      instead of Windows (suggested), or every Windows key combination
-- v1.1 Called "Shortcut conflicts" (also in Extensions > ReaTooled)
-- v1.0 First version
--]]

local TITLE = "ReaTooled: Shortcut Conflicts"
local RES = reaper.GetResourcePath():gsub("\\", "/")
local SETUP = RES .. "/Scripts/ReaTooled/Startup/ReaTooled_Set up ReaTooled.lua"
local IS_WIN = reaper.GetOS():match("^Win") ~= nil

local function open_conflicts()
  if not reaper.file_exists(SETUP) then
    reaper.ShowMessageBox("\"Set up ReaTooled\" is missing, so the shortcut conflicts can't be opened.\n\n" .. SETUP,
      "Shortcut conflicts", 0)
    return
  end
  _G.REATOOLED_UPDATE = "choices"
  local ok, err = pcall(dofile, SETUP)
  _G.REATOOLED_UPDATE = nil
  if not ok then reaper.ShowMessageBox("Shortcut conflicts couldn't open:\n\n" .. tostring(err), "Shortcut conflicts", 0) end
end

-- Mac and Linux (or no ReaImGui): straight to the shortcut clash window
if not IS_WIN or not reaper.ImGui_GetBuiltinPath then
  open_conflicts()
  return
end

------------------------------------------------------------
-- Windows: the Windows key choice first (same look as the other ReaTooled windows)
------------------------------------------------------------

package.path = reaper.ImGui_GetBuiltinPath() .. "/?.lua"
local ImGui = require "imgui" "0.9"

local function get_all() return reaper.GetExtState("ReaTooled", "WinKeyAll") == "1" end
local function set_all(on) reaper.SetExtState("ReaTooled", "WinKeyAll", on and "1" or "0", true) end
local ext_off = reaper.GetExtState("ReaTooled", "WinKeyStartMenu") == "on"

local orig = get_all()
local cur = orig

local ctx = ImGui.CreateContext(TITLE)
local font = ImGui.CreateFont("sans-serif", 14)
local font_b = ImGui.CreateFont("sans-serif", 15, ImGui.FontFlags_Bold)
ImGui.Attach(ctx, font); ImGui.Attach(ctx, font_b)

local C_ACCENT, C_ACCENT_H, C_ACCENT_A = 0x2F7FD6FF, 0x3A8FE8FF, 0x2669B3FF
local C_RESULT, C_NOTE = 0x8FC3FFFF, 0x8A8A8AFF
local WRAP = 470
local first_frame, done, then_conflicts = true, false, false

local function bold(text) ImGui.PushFont(ctx, font_b); ImGui.Text(ctx, text); ImGui.PopFont(ctx) end
local function wrapped(text, color)
  ImGui.PushStyleColor(ctx, ImGui.Col_Text, color)
  ImGui.PushTextWrapPos(ctx, WRAP); ImGui.TextWrapped(ctx, text); ImGui.PopTextWrapPos(ctx)
  ImGui.PopStyleColor(ctx)
end
local function note(text) wrapped(text, C_NOTE) end
local function result(text) wrapped(text, C_RESULT) end
local function accent_button(label, w)
  ImGui.PushStyleColor(ctx, ImGui.Col_Button, C_ACCENT)
  ImGui.PushStyleColor(ctx, ImGui.Col_ButtonHovered, C_ACCENT_H)
  ImGui.PushStyleColor(ctx, ImGui.Col_ButtonActive, C_ACCENT_A)
  ImGui.PushStyleColor(ctx, ImGui.Col_Text, 0xFFFFFFFF)
  local pressed = ImGui.Button(ctx, label, w, 0)
  ImGui.PopStyleColor(ctx, 4)
  return pressed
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
  local flags = ImGui.WindowFlags_NoCollapse | ImGui.WindowFlags_AlwaysAutoResize | ImGui.WindowFlags_NoDocking
  local visible, open = ImGui.Begin(ctx, TITLE, true, flags)
  if visible then
    ImGui.PushFont(ctx, font_b); ImGui.Text(ctx, "Shortcut conflicts"); ImGui.PopFont(ctx)
    ImGui.SameLine(ctx)
    ImGui.SetCursorPosX(ctx, WRAP + 16 - ImGui.CalcTextSize(ctx, "ReaTooled"))
    ImGui.TextDisabled(ctx, "ReaTooled")
    ImGui.Separator(ctx)

    -- Windows key
    bold("Windows key")
    local before = cur
    ImGui.BeginDisabled(ctx, ext_off)
    if ImGui.RadioButton(ctx, "Only REAPER's shortcuts (suggested)##wk0", not cur) then cur = false end
    ImGui.SameLine(ctx, 0, 18)
    if ImGui.RadioButton(ctx, "Every combination##wk1", cur) then cur = true end
    ImGui.EndDisabled(ctx)
    if cur ~= before then set_all(cur) end
    if cur then
      result("While REAPER is in front, it gets every Windows key combination. Windows' own Windows key " ..
        "shortcuts (screenshot, clipboard history, snapping windows ...) don't work in REAPER.")
    else
      result("While REAPER is in front, its own Windows key shortcuts (such as the zoom presets) reach REAPER " ..
        "instead of Windows. Windows' other Windows key shortcuts still work.")
    end
    note("Takes effect right away. Either way: to make your own Windows key shortcut, or to find one, press it " ..
      "in REAPER's shortcut windows (Add... or Find shortcut in the Actions list). Windows key + L always locks the computer.")
    if ext_off then
      note("The ReaTooled extension's Windows key handling is turned off (ExtState ReaTooled/WinKeyStartMenu = on).")
    end
    ImGui.Dummy(ctx, 0, 4)

    -- Shortcut clashes
    bold("Keys you use for something else")
    note("Choose which of your own key commands to keep where ReaTooled's shortcuts use the same keys.")
    if ImGui.Button(ctx, "Choose shortcuts...") then then_conflicts = true; done = true end
    ImGui.Separator(ctx)

    local w1, w2 = 150, 86
    ImGui.SetCursorPosX(ctx, ImGui.GetCursorPosX(ctx) + math.max(0, WRAP - w1 - w2 - 8))
    ImGui.BeginDisabled(ctx, cur == orig)
    if ImGui.Button(ctx, "Undo changes", w1, 0) then cur = orig; set_all(cur) end
    ImGui.EndDisabled(ctx)
    ImGui.SameLine(ctx)
    if accent_button("Done", w2) then done = true end
    if ImGui.IsKeyPressed(ctx, ImGui.Key_Escape) or ImGui.IsKeyPressed(ctx, ImGui.Key_Enter) then done = true end
    ImGui.End(ctx)
  end
  ImGui.PopStyleVar(ctx, 5)
  ImGui.PopFont(ctx)
  first_frame = false
  if not open then done = true end
end

local function loop()
  frame()
  if done then
    if then_conflicts then reaper.defer(open_conflicts) end
    return
  end
  reaper.defer(loop)
end
reaper.defer(loop)

# ReaTooled extension

(Called "ReaTooled Starter" before 2.1. The file and package names stay `reaper_reatooled`, so
ReaPack updates it in place.)

A tiny REAPER extension, installed by ReaBoot/ReaPack like SWS or ReaImGui.
On the first start after installing, it starts **Set up ReaTooled** by itself,
so buyers don't need to import anything. After setup it does nothing.

- Waits about 1.5 seconds after REAPER starts, and while another REAPER window
  is in front (so it doesn't jump in front of REAPER's audio device or plug-in
  scan questions), but never more than about 8 seconds.
- Does nothing if ReaTooled is already set up (`ReaTooled/SetupVersion`), if the
  Install ReaTooled file already started Set up this session
  (`ReaTooled/SetupStarted`), after "Restore settings from a backup"
  (`Data/ReaTooled/starter_off.txt`, also written by answering No to setup), or if Set up
  isn't installed. Installing the ReaTooled package again (it brings
  `Data/ReaTooled/package_installed.txt`, which No and Restore delete) starts setup again,
  straight away if REAPER is still open (it checks about once a second until
  ReaTooled is set up).
- Since 1.3 (working on macOS since 1.5), adds an **Extensions > ReaTooled** menu (Check for updates, What's new, Shortcut conflicts, Scrolling and zooming,
  Set up ReaTooled, Restore settings from a backup, Uninstall ReaTooled, ReaTooled website, Donate) when REAPER builds the menu, like SWS and ReaPack do, so nothing
  is written to the user's menu file. And after "Uninstall ReaTooled" has restored the
  settings and REAPER restarted (`Data/ReaTooled/uninstall_pending.txt`), it starts the
  Uninstall script again for its last step (removing ReaTooled in ReaPack).

- Since 2.0, on Windows: Win+click (Win+drag, Win+wheel) in REAPER no longer opens the
  Start menu when the Windows key is let go. While REAPER is in front, it sends one press of an
  unused key code (0xE8) just before the Windows key is let go (a low-level keyboard hook on its own thread), the way AutoHotkey does it. REAPER
  still gets the Windows key. Off with the ExtState `ReaTooled/WinKeyStartMenu` = `on`.

- Since 2.1, on Windows: REAPER's own Windows-key shortcuts that Windows would take first
  (Win+1-5, Ctrl+Win+arrows ...) reach REAPER. While REAPER is in front, a key pressed with the
  Windows key held that is a shortcut in `reaper-kb.ini` (read again when it changes) is kept
  from Windows and handed to REAPER. Other Windows-key combinations still go to Windows. Off
  (with the Start menu fix) with `ReaTooled/WinKeyStartMenu` = `on`.

- Since 2.2: while one of REAPER's shortcut windows ("Keyboard/MIDI/OSC input", or the
  find-a-shortcut window, since 2.2.1) is in front, every
  Windows key combination goes to it, so new Windows key shortcuts can be made the usual way.
  `ReaTooled/WinKeyAll` = `1`: REAPER gets every Windows key combination while it's in front
  (off by default).

## Changing it

1. Edit `reatooled_starter.cpp` and raise the number in `VERSION`.
2. Commit and push in GitHub Desktop. GitHub builds Mac, Windows and Linux
   files (Actions tab, "Build ReaTooled Starter", about 3 minutes) and commits
   them to `UserPlugins/`.
3. In GitHub Desktop, click **Pull origin** to get the built files.
4. Run `ReaTooled_Build_release.lua`, then commit and push as usual.

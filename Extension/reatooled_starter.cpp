// ReaTooled extension (called "ReaTooled Starter" before 2.1) - a small REAPER extension that
// ReaBoot / ReaPack installs. (File and package names stay reaper_reatooled.)
//
// When REAPER starts and ReaTooled hasn't been set up yet, it starts
// "Set up ReaTooled" (Scripts/ReaTooled/Startup/ReaTooled_Set up ReaTooled.lua),
// so buyers don't have to import anything. Once Set up has finished (it saves
// the ExtState ReaTooled/SetupVersion), this does nothing at all.
//
// It waits until REAPER has finished starting (about 1.5 seconds) and while another REAPER
// window is in front (the audio device or plug-in scan questions, the evaluation notice), but
// never more than about 8 seconds, then starts Set up once. Until ReaTooled is set up it keeps
// checking about once a second, so installing the package again after a No starts it again
// in the same session.
// If the "Install ReaTooled" first-run file already started Set up in this
// session (ExtState ReaTooled/SetupStarted), it does nothing. After
// "Restore settings from a backup", or answering No to "Set up ReaTooled now?" (both write
// Data/ReaTooled/starter_off.txt and delete Data/ReaTooled/package_installed.txt) it stays
// quiet too; running Set up again removes that file. Installing the ReaTooled package again
// puts package_installed.txt back: that means the user wants ReaTooled after all, so the
// "stay quiet" file is removed and Set up starts (it asks again).
//
// Since 1.3 it also adds an Extensions > ReaTooled menu (updates, what's new, shortcut conflicts,
// scrolling and zooming, set up, restore, uninstall, website, donate), the way SWS and ReaPack add theirs: the items are added when REAPER
// builds the menu, so nothing is written to the user's reaper-menu.ini and other extensions'
// items keep updating. And it finishes an uninstall: after "Uninstall ReaTooled" restored the
// settings and REAPER restarted (Data/ReaTooled/uninstall_pending.txt), it starts the Uninstall
// script again for its last step (removing ReaTooled in ReaPack).
//
// Since 2.0, on Windows: Win+click (and Win+drag, Win+wheel) in REAPER no longer opens the
// Start menu when the Windows key is let go. ReaTooled's mouse modifiers use the Windows key
// for the Mac's Control key, and Windows opens the Start menu after a Windows key press that
// had no other key with it (a mouse click doesn't count). As AutoHotkey does it: a low-level
// keyboard hook, on its own thread (so a busy REAPER never slows the keyboard), holds back the
// Windows key's release while a REAPER window is in front, sends one press of an unused key
// code (0xE8, AutoHotkey's "menu mask key") and then the release, so Windows sees a combination
// and leaves the Start menu closed. REAPER still gets the Windows key as a modifier; the extra
// key is dropped before REAPER's shortcuts see it (REAPER's accelerator hook). Outside REAPER
// nothing changes.
// Since 2.1, the same hook also gets REAPER its Windows-key shortcuts that Windows would take
// first (Win+1-5 for the taskbar, Ctrl+Win+arrows for virtual desktops ...): while a REAPER
// window is in front, a key pressed with the Windows key held that is a shortcut in REAPER's
// key map (reaper-kb.ini, read again whenever it changes) is kept from Windows and handed to
// the REAPER window that has the keyboard, which runs its shortcut as usual. Windows key
// combinations that aren't REAPER shortcuts still go to Windows. (Win+L and Ctrl+Alt+Del can't
// be caught by any program.) While one of REAPER's shortcut windows ("Keyboard/MIDI/OSC input"
// from Add... in the Actions list, or its find-a-shortcut window) is in front, every Windows key combination goes to it, so new
// Windows key shortcuts can be made the usual way. ExtState ReaTooled/WinKeyAll = "1": REAPER
// gets every Windows key combination while it's in front (off by default). Turn all of this
// off with the ExtState ReaTooled/WinKeyStartMenu = "on" (read when REAPER starts).
//
// No REAPER SDK needed: the few declarations it uses are below.

#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>
#include <cwctype>
#ifdef __APPLE__
  #include <dlfcn.h>
#endif
#ifdef _WIN32
  #include <windows.h>
  #pragma comment(lib, "user32.lib")   // the menu functions (Extensions > ReaTooled)
  #pragma comment(lib, "shell32.lib")  // opening web pages
#endif

#ifdef _WIN32
  #define RT_EXPORT extern "C" __declspec(dllexport)
#else
  #define RT_EXPORT extern "C" __attribute__((visibility("default")))
#endif

#define REAPER_PLUGIN_VERSION 0x20E

typedef void *HWND_t;

struct reaper_plugin_info_t {
  int caller_version;
  HWND_t hwnd_main;
  int (*Register)(const char *name, void *infostruct);
  void *(*GetFunc)(const char *name);
};

static const char *SECTION = "ReaTooled";
static const char *SETUP_REL = "/Scripts/ReaTooled/Startup/ReaTooled_Set up ReaTooled.lua";
static const char *OFF_REL   = "/Data/ReaTooled/starter_off.txt";
static const char *MARK_REL  = "/Data/ReaTooled/package_installed.txt";   // installed by the package
static const char *UNINSTALL_REL = "/Scripts/ReaTooled/Startup/ReaTooled_Uninstall ReaTooled.lua";
static const char *UNINSTALL_PENDING_REL = "/Data/ReaTooled/uninstall_pending.txt";
static const int MIN_TICKS = 45;     // about 1.5 seconds after REAPER starts (timer runs ~30x a second)
static const int STABLE_TICKS = 9;   // no other REAPER window in front for about a third of a second
static const int MAX_TICKS = 240;    // but never wait more than about 8 seconds
// (1.0 waited for the main window itself to be in front, up to 30 seconds. On macOS the window
// js_ReaScriptAPI reports in front isn't always the same handle as the main window, so it often
// waited the whole 30 seconds before the Welcome window.)

static reaper_plugin_info_t *g_rec = nullptr;
static int g_ticks = 0, g_stable = 0;
static bool g_done = false;

static const char *(*GetResourcePath)();
static bool (*HasExtState)(const char *section, const char *key);
static const char *(*GetExtState)(const char *section, const char *key);
static void (*SetExtState)(const char *section, const char *key, const char *value, bool persist);
static int (*AddRemoveReaScript)(bool add, int sectionID, const char *scriptfn, bool commit);
static void (*Main_OnCommand)(int command, int flag);
static HWND_t (*GetMainHwnd)();
static bool (*file_exists)(const char *path);
static void *(*JS_Window_GetForeground)();   // from js_ReaScriptAPI, if installed
static void *(*JS_Window_GetParent)(void *hwnd);
static bool (*JS_Window_IsChild)(void *parent, void *child);
static void (*JS_Window_GetTitle)(void *hwnd, char *buf, int buf_sz);

static void on_timer();
static void on_uninstall_timer();

// ---- Extensions > ReaTooled menu ----
// Windows has the menu functions itself; on macOS and Linux they come from REAPER's SWELL,
// which REAPER hands to SWELL_dllMain (below) before ReaperPluginEntry.
#ifdef _WIN32
  typedef HMENU MENU_t;
#else
  typedef void *MENU_t;
  static MENU_t (*CreatePopupMenu)();
  static int (*GetMenuItemCount)(MENU_t menu);
  static void (*InsertMenu)(MENU_t menu, int pos, unsigned int flag, size_t idx, const char *str);
  #define MF_STRING     0x0000
  #define MF_POPUP      0x0010
  #define MF_SEPARATOR  0x0800
  #define MF_BYPOSITION 0x0400
  static void load_swell(void *(*gf)(const char *)) {
    if (!gf) return;
    *(void **)&CreatePopupMenu = gf("CreatePopupMenu");
    *(void **)&GetMenuItemCount = gf("GetMenuItemCount");
    *(void **)&InsertMenu = gf("SWELL_InsertMenu");   // (SWELL's name for InsertMenu)
    if (!InsertMenu) *(void **)&InsertMenu = gf("InsertMenu");
  }
  // Linux: REAPER hands the SWELL functions to SWELL_dllMain
  RT_EXPORT int SWELL_dllMain(void *hInst, unsigned int callMode, void *getFunc) {
    (void)hInst;
    if (callMode == 1 && getFunc && !CreatePopupMenu)   // DLL_PROCESS_ATTACH
      load_swell((void *(*)(const char *))getFunc);
    return 1;
  }
#endif

#ifdef __APPLE__
// macOS: REAPER doesn't call SWELL_dllMain; its application delegate hands out the SWELL
// functions instead ([[NSApp delegate] swellGetAPPAPIFunc], as WDL's swell-modstub.mm does).
// Done through the Objective-C runtime's C functions, found with dlsym (no extra linking).
static void load_swell_mac() {
  typedef void *objc_id;
  typedef void *objc_sel;
  objc_id (*get_class)(const char *) = (objc_id (*)(const char *))dlsym(RTLD_DEFAULT, "objc_getClass");
  objc_sel (*sel)(const char *) = (objc_sel (*)(const char *))dlsym(RTLD_DEFAULT, "sel_registerName");
  void *msg = dlsym(RTLD_DEFAULT, "objc_msgSend");
  objc_id (*class_of)(objc_id) = (objc_id (*)(objc_id))dlsym(RTLD_DEFAULT, "object_getClass");
  unsigned char (*responds)(objc_id, objc_sel) =
    (unsigned char (*)(objc_id, objc_sel))dlsym(RTLD_DEFAULT, "class_respondsToSelector");
  if (!get_class || !sel || !msg || !class_of || !responds) return;
  objc_id (*send)(objc_id, objc_sel) = (objc_id (*)(objc_id, objc_sel))msg;
  objc_id app_class = get_class("NSApplication");
  if (!app_class) return;
  objc_id app = send(app_class, sel("sharedApplication"));
  if (!app) return;
  objc_id del = send(app, sel("delegate"));
  if (!del) return;
  objc_sel getter = sel("swellGetAPPAPIFunc");
  if (!responds(class_of(del), getter)) return;
  load_swell((void *(*)(const char *))send(del, getter));
}
#endif

// Extensions > ReaTooled: its items, in order (nullptr label: a separator). A script item runs a
// ReaTooled script (path from REAPER's resource folder); a web item opens the page.
struct MenuItem { const char *id, *label, *script, *url; int cmd; };
static MenuItem g_items[] = {
  { "ReaTooled_MenuUpdate",    "Check for updates...", "/Scripts/ReaTooled/Startup/ReaTooled_Update ReaTooled.lua", nullptr, 0 },
  { "ReaTooled_MenuWhatsNew",  "What's new", nullptr, "https://github.com/BPBaker/ReaTooled/blob/main/whatsnew.txt", 0 },
  { nullptr, nullptr, nullptr, nullptr, 0 },
  { "ReaTooled_MenuConflicts", "Shortcut conflicts...", "/Scripts/ReaTooled/Utilities/ReaTooled_Shortcut choices.lua", nullptr, 0 },
  { "ReaTooled_MenuScrolling", "Scrolling and zooming...", "/Scripts/ReaTooled/Utilities/ReaTooled_Scrolling settings.lua", nullptr, 0 },
  { nullptr, nullptr, nullptr, nullptr, 0 },
  { "ReaTooled_MenuSetup",     "Set up ReaTooled...", "/Scripts/ReaTooled/Startup/ReaTooled_Set up ReaTooled.lua", nullptr, 0 },
  { "ReaTooled_MenuRestore",   "Restore settings from a backup...", "/Scripts/ReaTooled/Startup/ReaTooled_Restore settings from a backup.lua", nullptr, 0 },
  { "ReaTooled_MenuUninstall", "Uninstall ReaTooled...", "/Scripts/ReaTooled/Startup/ReaTooled_Uninstall ReaTooled.lua", nullptr, 0 },
  { nullptr, nullptr, nullptr, nullptr, 0 },
  { "ReaTooled_MenuWebsite",   "ReaTooled website", nullptr, "https://brendanpatrickbaker.com/reatooled/", 0 },
  { "ReaTooled_MenuDonate",    "Donate \xE2\x9D\xA4\xEF\xB8\x8F", nullptr,   // "Donate" and a red heart (UTF-8)
    "https://brendanpatrickbaker.com/reatooled/#:~:text=ReaTooled%20is%20a%20labor%20of%20love", 0 },
};
static const int N_ITEMS = (int)(sizeof g_items / sizeof g_items[0]);
static bool (*AddExtensionsMainMenu)();

static void append(MENU_t menu, unsigned int flag, size_t idx, const char *str) {
#ifdef _WIN32
  // (the labels are UTF-8, like the heart after "Donate": Windows menus need them as wide text)
  int n = MultiByteToWideChar(CP_UTF8, 0, str, -1, nullptr, 0);
  std::wstring w(n > 0 ? n : 1, L'\0');
  if (n > 0) MultiByteToWideChar(CP_UTF8, 0, str, -1, &w[0], n);
  AppendMenuW(menu, flag, (UINT_PTR)idx, w.c_str());
#else
  InsertMenu(menu, GetMenuItemCount(menu), flag | MF_BYPOSITION, idx, str);
#endif
}

static void on_menu(const char *menuidstr, void *menu, int flag) {
  if (flag != 0 || !menu || !menuidstr || strcmp(menuidstr, "Main extensions")) return;
#ifdef __APPLE__
  if (!CreatePopupMenu) load_swell_mac();
#endif
#ifndef _WIN32
  if (!CreatePopupMenu || !GetMenuItemCount || !InsertMenu) {
    // (for a DEV probe: which of REAPER's menu functions weren't found)
    std::string miss = std::string(CreatePopupMenu ? "" : "CreatePopupMenu ") +
      (GetMenuItemCount ? "" : "GetMenuItemCount ") + (InsertMenu ? "" : "SWELL_InsertMenu");
    SetExtState(SECTION, "MenuMissing", miss.c_str(), false);
    return;
  }
#endif
  SetExtState(SECTION, "MenuAdded", "1", false);
  MENU_t sub = CreatePopupMenu();
  if (!sub) return;
  for (int i = 0; i < N_ITEMS; ++i) {
    if (!g_items[i].label) append(sub, MF_SEPARATOR, 0, "");
    else append(sub, MF_STRING, (size_t)g_items[i].cmd, g_items[i].label);
  }
  append((MENU_t)menu, MF_POPUP, (size_t)sub, "ReaTooled");
}

// Delete a file (UTF-8 path)
static void remove_file(const std::string &path) {
#ifdef _WIN32
  int n = MultiByteToWideChar(CP_UTF8, 0, path.c_str(), -1, nullptr, 0);
  if (n <= 0) return;
  std::wstring w(n, L'\0');
  MultiByteToWideChar(CP_UTF8, 0, path.c_str(), -1, &w[0], n);
  _wremove(w.c_str());
#else
  std::remove(path.c_str());
#endif
}

// Is a REAPER window other than the main one (a dialog, a question) in front?
// The main window, anything inside it (a docker, the arrange view), or nothing in front
// (another app) doesn't count.
static bool other_window_in_front() {
  void *fg = JS_Window_GetForeground();
  if (!fg) return false;
  void *main_w = (void *)GetMainHwnd();
  if (!main_w || fg == main_w) return false;
  if (JS_Window_IsChild && JS_Window_IsChild(main_w, fg)) return false;
  if (JS_Window_GetParent) {
    void *p = fg;
    for (int i = 0; i < 16 && p; ++i) { p = JS_Window_GetParent(p); if (p == main_w) return false; }
  }
  if (JS_Window_GetTitle) {                    // the same window under another handle (macOS)
    char a[512] = "", b[512] = "";
    JS_Window_GetTitle(fg, a, (int)sizeof a);
    JS_Window_GetTitle(main_w, b, (int)sizeof b);
    if (a[0] && !strcmp(a, b)) return false;
  }
  return true;
}

static void finish() {
  if (g_done) return;
  g_done = true;
  if (g_rec) g_rec->Register("-timer", (void *)on_timer);
}

static std::string res_path(const char *rel) {
  std::string p = std::string(GetResourcePath()) + rel;
#ifdef _WIN32
  for (auto &c : p) if (c == '/') c = '\\';
#endif
  return p;
}

// Run a ReaTooled script (added to the Actions list if it isn't there yet)
static bool run_script(const std::string &path) {
  if (!file_exists(path.c_str())) return false;
  int id = AddRemoveReaScript(true, 0, path.c_str(), true);
  if (id > 0) Main_OnCommand(id, 0);
  return id > 0;
}

// Launch Set up (or, from the package, the installer that leads to it)
static void launch(const std::string &path) {
  SetExtState(SECTION, "SetupStarted", "1", false);
  run_script(path);
}

// A web page in the browser. Windows: its own ShellExecuteW, a moment after the menu has closed
// (opening it from inside the menu click made REAPER quit on Windows). macOS/Linux: through SWS
// (installed with ReaTooled), else open / xdg-open.
#ifdef _WIN32
static std::string g_pending_url;
static void on_url_timer();
static void open_url(const char *url) {
  g_pending_url = url;
  if (g_rec) g_rec->Register("timer", (void *)on_url_timer);
}
static void on_url_timer() {
  if (g_rec) g_rec->Register("-timer", (void *)on_url_timer);   // (once)
  if (g_pending_url.empty()) return;
  std::string url;
  url.swap(g_pending_url);
  int n = MultiByteToWideChar(CP_UTF8, 0, url.c_str(), -1, nullptr, 0);
  if (n <= 0) return;
  std::wstring w(n, L'\0');
  MultiByteToWideChar(CP_UTF8, 0, url.c_str(), -1, &w[0], n);
  ShellExecuteW(nullptr, L"open", w.c_str(), nullptr, nullptr, SW_SHOWNORMAL);
}
#else
static bool (*CF_ShellExecute)(const char *file);
static void open_url(const char *url) {
  if (!CF_ShellExecute && g_rec) *(void **)&CF_ShellExecute = g_rec->GetFunc("CF_ShellExecute");
  if (CF_ShellExecute) { CF_ShellExecute(url); return; }
  #ifdef __APPLE__
  std::string cmd = std::string("open '") + url + "' >/dev/null 2>&1 &";
  #else
  std::string cmd = std::string("xdg-open '") + url + "' >/dev/null 2>&1 &";
  #endif
  int r = system(cmd.c_str());
  (void)r;
}
#endif

// ---- Windows: keep the Start menu closed after Win+click in REAPER (see the top) ----
#ifdef _WIN32
struct accelerator_register_t {
  int (*translateAccel)(MSG *msg, accelerator_register_t *ctx);
  bool isLocal;
  void *user;
};
static const WORD MASK_VK = 0xE8;                    // unassigned virtual-key code
static const ULONG_PTR RT_MARK = 0x52544B31;         // ("RTK1") marks the keys we send ourselves
static HANDLE g_hook_thread = nullptr;
static DWORD g_hook_tid = 0;
static HINSTANCE g_hinst = nullptr;

static bool reaper_in_front() {
  HWND w = GetForegroundWindow();
  if (!w) return false;
  DWORD pid = 0;
  GetWindowThreadProcessId(w, &pid);
  return pid == GetCurrentProcessId();
}

// REAPER's Windows-key shortcuts: [modifiers][virtual key], modifiers = Shift 1, Ctrl 2, Alt 4
// (the Windows key itself is always part of it). Filled on REAPER's thread from reaper-kb.ini.
static volatile unsigned char g_win_short[8][256];
static bool g_passed[256];             // keys handed to REAPER whose release goes there too

static bool is_modifier(DWORD vk) {
  switch (vk) {
    case VK_SHIFT: case VK_LSHIFT: case VK_RSHIFT: case VK_CONTROL: case VK_LCONTROL:
    case VK_RCONTROL: case VK_MENU: case VK_LMENU: case VK_RMENU: case VK_LWIN: case VK_RWIN:
      return true;
  }
  return false;
}
static bool held(int vk) { return (GetAsyncKeyState(vk) & 0x8000) != 0; }

// hand a key to the REAPER window that has the keyboard (REAPER still sees the Windows key
// and the other modifiers held, so its key map finds the shortcut)
static void pass_to_reaper(const KBDLLHOOKSTRUCT *k, bool up, bool alt) {
  HWND fg = GetForegroundWindow();
  if (!fg) return;
  GUITHREADINFO gti = {};
  gti.cbSize = sizeof gti;
  HWND target = fg;
  if (GetGUIThreadInfo(GetWindowThreadProcessId(fg, nullptr), &gti)) {
    if (gti.hwndFocus) target = gti.hwndFocus;
    else if (gti.hwndActive) target = gti.hwndActive;
  }
  LPARAM lp = 1 | ((LPARAM)(k->scanCode & 0xFF) << 16);
  if (k->flags & LLKHF_EXTENDED) lp |= (LPARAM)1 << 24;
  if (alt) lp |= (LPARAM)1 << 29;
  if (up) lp |= ((LPARAM)1 << 30) | ((LPARAM)1 << 31);
  UINT msg = up ? (alt ? WM_SYSKEYUP : WM_KEYUP) : (alt ? WM_SYSKEYDOWN : WM_KEYDOWN);
  PostMessageW(target, msg, (WPARAM)k->vkCode, lp);
}

static volatile bool g_win_all = false;   // ExtState ReaTooled/WinKeyAll = "1"

// REAPER's shortcut window in front? (read without sending it a message, so a busy REAPER
// can't hold up the keyboard)
static bool shortcut_window_in_front() {
  typedef int (WINAPI *IGWT)(HWND, LPWSTR, int);
  static IGWT igwt = (IGWT)GetProcAddress(GetModuleHandleW(L"user32.dll"), "InternalGetWindowText");
  HWND w = GetForegroundWindow();
  if (!w || !igwt) return false;
  wchar_t t[128] = L"";
  igwt(w, t, 128);
  for (wchar_t *c = t; *c; ++c) *c = (wchar_t)towlower(*c);
  // the Add... window ("Keyboard/MIDI/OSC input") and the find-a-shortcut window
  return wcsstr(t, L"keyboard/midi") || wcsstr(t, L"find shortcut") || wcsstr(t, L"find key");
}

static LRESULT CALLBACK win_key_hook(int code, WPARAM wp, LPARAM lp) {
  if (code == HC_ACTION) {
    const KBDLLHOOKSTRUCT *k = (const KBDLLHOOKSTRUCT *)lp;
    bool up = (wp == WM_KEYUP || wp == WM_SYSKEYUP);
    DWORD vk = k->vkCode;
    if (k->dwExtraInfo != RT_MARK && vk < 256) {
      // a key handed to REAPER: its release goes there too
      if (up && g_passed[vk]) {
        g_passed[vk] = false;
        pass_to_reaper(k, true, held(VK_MENU));
        return 1;
      }
      // Windows key + a REAPER shortcut key, with REAPER in front: to REAPER, not Windows
      if (!up && !is_modifier(vk) && (held(VK_LWIN) || held(VK_RWIN))) {
        bool alt = held(VK_MENU);
        int mods = (held(VK_SHIFT) ? 1 : 0) | (held(VK_CONTROL) ? 2 : 0) | (alt ? 4 : 0);
        if ((g_win_short[mods][vk] || g_win_all || shortcut_window_in_front()) && reaper_in_front()) {
          g_passed[vk] = true;
          pass_to_reaper(k, false, alt);
          return 1;
        }
      }
      // the Windows key let go with REAPER in front: no Start menu
      if (up && (vk == VK_LWIN || vk == VK_RWIN) && reaper_in_front()) {
        // hold back this release: the unused key, then the release itself
        INPUT in[3] = {};
        for (int i = 0; i < 3; ++i) { in[i].type = INPUT_KEYBOARD; in[i].ki.dwExtraInfo = RT_MARK; }
        in[0].ki.wVk = MASK_VK;
        in[1].ki.wVk = MASK_VK; in[1].ki.dwFlags = KEYEVENTF_KEYUP;
        in[2].ki.wVk = (WORD)vk; in[2].ki.dwFlags = KEYEVENTF_KEYUP | KEYEVENTF_EXTENDEDKEY;
        if (SendInput(3, in, sizeof(INPUT)) == 3) return 1;
      }
    }
  }
  return CallNextHookEx(nullptr, code, wp, lp);
}

// Read REAPER's Windows-key shortcuts from reaper-kb.ini (on REAPER's thread, about once a
// second, only when the file has changed). KEY lines: KEY <flags> <key> <command> <section>;
// flags: 1 virtual key, 4 Shift, 8 Ctrl, 16 Alt, 32 Windows key (255 = mousewheel). A
// command of 0 is a shortcut switched off.
static FILETIME g_kb_time = {};
static int g_kb_ticks = 0;
static void read_win_shortcuts() {
  if (!GetResourcePath) return;
  std::string path = std::string(GetResourcePath()) + "\\reaper-kb.ini";
  int n = MultiByteToWideChar(CP_UTF8, 0, path.c_str(), -1, nullptr, 0);
  if (n <= 0) return;
  std::wstring w(n, L'\0');
  MultiByteToWideChar(CP_UTF8, 0, path.c_str(), -1, &w[0], n);
  WIN32_FILE_ATTRIBUTE_DATA fa;
  if (!GetFileAttributesExW(w.c_str(), GetFileExInfoStandard, &fa)) return;
  if (CompareFileTime(&fa.ftLastWriteTime, &g_kb_time) == 0) return;
  FILE *f = _wfopen(w.c_str(), L"rb");
  if (!f) return;
  g_kb_time = fa.ftLastWriteTime;
  static unsigned char table[8][256];
  memset(table, 0, sizeof table);
  char line[1024];
  while (fgets(line, sizeof line, f)) {
    if (strncmp(line, "KEY ", 4)) continue;
    int flags = 0, key = 0;
    char cmd[256] = "";
    if (sscanf(line + 4, "%d %d %255s", &flags, &key, cmd) != 3) continue;
    if (flags == 255 || !(flags & 1) || !(flags & 32) || key <= 0 || key > 255) continue;
    if (!strcmp(cmd, "0")) continue;
    int mods = ((flags & 4) ? 1 : 0) | ((flags & 8) ? 2 : 0) | ((flags & 16) ? 4 : 0);
    table[mods][key] = 1;
  }
  fclose(f);
  for (int m = 0; m < 8; ++m)
    for (int v = 0; v < 256; ++v) g_win_short[m][v] = table[m][v];
}
static void win_key_timer() {
  if (g_kb_ticks++ % 30) return;
  read_win_shortcuts();
  const char *all = GetExtState ? GetExtState(SECTION, "WinKeyAll") : nullptr;
  g_win_all = (all && !strcmp(all, "1"));
}

static DWORD WINAPI win_key_thread(LPVOID) {
  HHOOK h = SetWindowsHookExW(WH_KEYBOARD_LL, win_key_hook, g_hinst, 0);
  MSG m;
  while (GetMessageW(&m, nullptr, 0, 0) > 0) {}      // (the hook runs on this thread's messages)
  if (h) UnhookWindowsHookEx(h);
  return 0;
}

// the unused key never reaches REAPER's shortcuts
static int win_key_accel(MSG *msg, accelerator_register_t *ctx) {
  (void)ctx;
  if (msg && msg->wParam == MASK_VK &&
      (msg->message == WM_KEYDOWN || msg->message == WM_KEYUP ||
       msg->message == WM_SYSKEYDOWN || msg->message == WM_SYSKEYUP)) return 1;
  return 0;
}
static accelerator_register_t g_win_accel = { win_key_accel, true, nullptr };

static void win_key_start(reaper_plugin_info_t *rec, void *hinst) {
  const char *opt = GetExtState ? GetExtState(SECTION, "WinKeyStartMenu") : nullptr;
  if (opt && !strcmp(opt, "on")) return;
  g_hinst = (HINSTANCE)hinst;
  if (!rec->Register("<accelerator", (void *)&g_win_accel)) rec->Register("accelerator", (void *)&g_win_accel);
  read_win_shortcuts();
  rec->Register("timer", (void *)win_key_timer);
  g_hook_thread = CreateThread(nullptr, 0, win_key_thread, nullptr, 0, &g_hook_tid);
}

static void win_key_stop() {
  if (!g_hook_thread) return;
  PostThreadMessageW(g_hook_tid, WM_QUIT, 0, 0);
  WaitForSingleObject(g_hook_thread, 1000);
  CloseHandle(g_hook_thread);
  g_hook_thread = nullptr;
}
#endif

// The menu's items
static bool on_command(int command, int flag) {
  (void)flag;
  if (command <= 0) return false;
  for (int i = 0; i < N_ITEMS; ++i) {
    if (!g_items[i].label || g_items[i].cmd != command) continue;
    if (g_items[i].script) run_script(res_path(g_items[i].script));
    else if (g_items[i].url) open_url(g_items[i].url);
    return true;
  }
  return false;
}

// After "Uninstall ReaTooled" restored the settings and REAPER restarted: its last step,
// once REAPER has finished starting (about 2 seconds)
static int g_uticks = 0;
static void on_uninstall_timer() {
  if (++g_uticks < 60) return;
  if (g_rec) g_rec->Register("-timer", (void *)on_uninstall_timer);
  run_script(res_path(UNINSTALL_REL));
}

// After the first check it keeps an eye out (about once a second) until ReaTooled is set up:
// if package_installed.txt goes (No, or a restore) and then comes back (the package was
// installed again in this session), it asks again straight away instead of at the next start.
static bool g_watching = false, g_armed = false, g_relaunch = false;

static void on_timer() {
  if (g_done) return;
  ++g_ticks;

  if (g_watching) {
    if (g_ticks % 30) return;
    if (HasExtState(SECTION, "SetupVersion")) { finish(); return; }   // set up: nothing more to do
    std::string res = GetResourcePath(), mark = res + MARK_REL;
#ifdef _WIN32
    for (auto &c : mark) if (c == '/') c = '\\';
#endif
    bool there = file_exists(mark.c_str());
    if (!there) { g_armed = true; return; }
    if (!g_armed) return;
    g_armed = false;                         // the package was installed again: wait as at a start
    g_watching = false; g_relaunch = true; g_ticks = 0; g_stable = 0;
    return;
  }

  if (g_ticks < MIN_TICKS) return;

  // Wait while another REAPER window (audio device, plug-in scan ...) is in front
  if (!JS_Window_GetForeground && g_rec) {
    *(void **)&JS_Window_GetForeground = g_rec->GetFunc("JS_Window_GetForeground");
    *(void **)&JS_Window_GetParent = g_rec->GetFunc("JS_Window_GetParent");
    *(void **)&JS_Window_IsChild = g_rec->GetFunc("JS_Window_IsChild");
    *(void **)&JS_Window_GetTitle = g_rec->GetFunc("JS_Window_GetTitle");
  }
  if (JS_Window_GetForeground && GetMainHwnd && g_ticks < MAX_TICKS) {
    if (other_window_in_front()) { g_stable = 0; return; }
    if (++g_stable < STABLE_TICKS) return;
  }

  if (HasExtState(SECTION, "SetupVersion")) { finish(); return; }   // already set up
  g_watching = true;                                               // from here on: keep an eye out
  g_armed = false;

  std::string res = GetResourcePath(), path = res + SETUP_REL, off = res + OFF_REL, mark = res + MARK_REL;
#ifdef _WIN32
  for (auto &c : path) if (c == '/') c = '\\';
  for (auto &c : off) if (c == '/') c = '\\';
  for (auto &c : mark) if (c == '/') c = '\\';
#endif
  bool relaunch = g_relaunch;
  g_relaunch = false;
  if (!relaunch) {
    const char *started = GetExtState(SECTION, "SetupStarted");  // started this session already
    if (started && !strcmp(started, "1")) return;
  }
  if (file_exists(off.c_str())) {
    if (!file_exists(mark.c_str())) { g_armed = true; return; }  // turned off (a restore, or "No")
    remove_file(off);                                            // the package was installed again: ask again
  }
  if (!file_exists(path.c_str())) return;                        // ReaTooled not installed (yet)
  launch(path);
}

template <typename T> static bool get(T &fn, const char *name) {
  *(void **)&fn = g_rec->GetFunc(name);
  return fn != nullptr;
}

RT_EXPORT int ReaperPluginEntry(void *hInstance, reaper_plugin_info_t *rec) {
  (void)hInstance;
  if (!rec) {                       // REAPER is unloading the extension
#ifdef _WIN32
    win_key_stop();
#endif
    finish();
    return 0;
  }
  if (rec->caller_version != REAPER_PLUGIN_VERSION || !rec->GetFunc) return 0;
  g_rec = rec;

  bool ok = get(GetResourcePath, "GetResourcePath") && get(HasExtState, "HasExtState") &&
            get(GetExtState, "GetExtState") && get(SetExtState, "SetExtState") &&
            get(AddRemoveReaScript, "AddRemoveReaScript") && get(Main_OnCommand, "Main_OnCommand") &&
            get(file_exists, "file_exists");
  get(GetMainHwnd, "GetMainHwnd");
  if (!ok) return 0;

  // Extensions > ReaTooled
#ifdef __APPLE__
  if (!CreatePopupMenu) load_swell_mac();
#endif
  bool all = true;
  for (int i = 0; i < N_ITEMS; ++i) {
    if (!g_items[i].label) continue;
    g_items[i].cmd = rec->Register("command_id", (void *)g_items[i].id);
    if (g_items[i].cmd <= 0) all = false;
  }
  if (all) {
    rec->Register("hookcommand", (void *)on_command);
    rec->Register("hookcustommenu", (void *)on_menu);
    if (get(AddExtensionsMainMenu, "AddExtensionsMainMenu")) AddExtensionsMainMenu();
  }

#ifdef _WIN32
  win_key_start(rec, hInstance);   // Win+click without the Start menu
#endif

  // An uninstall waiting for its last step: that, and nothing else
  if (file_exists(res_path(UNINSTALL_PENDING_REL).c_str())) {
    rec->Register("timer", (void *)on_uninstall_timer);
    return 1;
  }

  // Nothing more to do on an installation that is already set up
  if (HasExtState(SECTION, "SetupVersion")) return 1;

  rec->Register("timer", (void *)on_timer);
  return 1;
}

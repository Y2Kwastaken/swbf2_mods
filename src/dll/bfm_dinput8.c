/*
 * Modern Shell UI settings helper: dinput8.dll for Star Wars Battlefront II
 * (2005, Steam "Classic" BattlefrontII.exe).
 *
 * The game's menu scripts (Lua 5.0) cannot open files. This DLL gives them
 * exactly two functions, both limited to one file next to the game's exe
 * (GameData\Modern_Shell_UI.cfg):
 *
 *     bfm_LoadSettings()      -> the file's text ("" if there is none)
 *     bfm_SaveSettings(text)  -> "ok" when written, "" otherwise
 *
 * It is loaded because the game imports DINPUT8.dll; DirectInput8Create is
 * passed straight on to the real one. Under Proton/Wine the game needs the
 * launch option WINEDLLOVERRIDES="dinput8=n,b".
 *
 * How the functions get in: the engine registers its ScriptCB_* functions
 * in one loop, then tail-jumps on to the rest of its script setup. That
 * jump is pointed at a small stub that registers ours first. Everything is
 * found by byte pattern and cross-checked; if anything does not match, the
 * game is left untouched and the reason is written to
 * GameData\Modern_Shell_UI_dll.log.
 */
#include <windows.h>

typedef struct lua_State lua_State;
typedef int (__cdecl *lua_CFunction)(lua_State *);

static struct {
	lua_State **pL;
	void (__cdecl *pushcclosure)(lua_State *, lua_CFunction, int);
	void (__cdecl *pushstring)(lua_State *, const char *);
	void (__cdecl *settable)(lua_State *, int);
	const char *(__cdecl *tostring)(lua_State *, int);
	int (__cdecl *gettop)(lua_State *);
} api;

/* Script log: if GameData\Modern_Shell_UI_lua.log exists when the game
 * starts, Lua's print (and _ALERT, used for script errors) also write to it.
 * Create the file to turn this on; delete it to turn it off. */
static int g_luaLog;

#define LUA_GLOBALSINDEX (-10001)
#define MAX_SETTINGS (64 * 1024)

/* -------------------------------------------------------------- files -- */

static void path_next_to_exe(char *out, const char *name)
{
	DWORD n = GetModuleFileNameA(NULL, out, MAX_PATH);
	char *slash = out;
	DWORD i;
	if (n == 0 || n >= MAX_PATH) { out[0] = 0; return; }
	for (i = 0; i < n; i++)
		if (out[i] == '\\' || out[i] == '/') slash = out + i + 1;
	if ((slash - out) + lstrlenA(name) >= MAX_PATH) { out[0] = 0; return; }
	lstrcpyA(slash, name);
}

static void log_line(const char *msg)
{
	char path[MAX_PATH];
	HANDLE h;
	DWORD w;
	path_next_to_exe(path, "Modern_Shell_UI_dll.log");
	if (!path[0]) return;
	h = CreateFileA(path, FILE_APPEND_DATA, FILE_SHARE_READ, NULL, OPEN_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL);
	if (h == INVALID_HANDLE_VALUE) return;
	WriteFile(h, msg, lstrlenA(msg), &w, NULL);
	WriteFile(h, "\r\n", 2, &w, NULL);
	CloseHandle(h);
}

static int __cdecl l_print(lua_State *L)
{
	char path[MAX_PATH];
	HANDLE h;
	DWORD w;
	int i, n = api.gettop(L);
	path_next_to_exe(path, "Modern_Shell_UI_lua.log");
	if (!path[0]) return 0;
	h = CreateFileA(path, FILE_APPEND_DATA, FILE_SHARE_READ, NULL, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, NULL);
	if (h == INVALID_HANDLE_VALUE) return 0;
	if (GetFileSize(h, NULL) < 8 * 1024 * 1024) {
		for (i = 1; i <= n; i++) {
			const char *s = api.tostring(L, i);
			if (!s) s = "(?)";
			if (i > 1) WriteFile(h, "\t", 1, &w, NULL);
			WriteFile(h, s, lstrlenA(s), &w, NULL);
		}
		WriteFile(h, "\r\n", 2, &w, NULL);
	}
	CloseHandle(h);
	return 0;
}

static int __cdecl l_load(lua_State *L)
{
	static char buf[MAX_SETTINGS + 1];
	char path[MAX_PATH];
	DWORD got = 0;
	HANDLE h;
	buf[0] = 0;
	path_next_to_exe(path, "Modern_Shell_UI.cfg");
	if (path[0]) {
		h = CreateFileA(path, GENERIC_READ, FILE_SHARE_READ, NULL, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, NULL);
		if (h != INVALID_HANDLE_VALUE) {
			if (!ReadFile(h, buf, MAX_SETTINGS, &got, NULL)) got = 0;
			CloseHandle(h);
		}
	}
	buf[got] = 0;
	api.pushstring(L, buf);
	return 1;
}

static int __cdecl l_save(lua_State *L)
{
	char path[MAX_PATH], tmp[MAX_PATH];
	const char *s = api.tostring(L, 1);
	DWORD len, w = 0;
	HANDLE h;
	int ok = 0;
	path_next_to_exe(path, "Modern_Shell_UI.cfg");
	path_next_to_exe(tmp, "Modern_Shell_UI.cfg.tmp");
	if (s && path[0] && tmp[0]) {
		len = (DWORD)lstrlenA(s);
		if (len > MAX_SETTINGS) len = MAX_SETTINGS;
		h = CreateFileA(tmp, GENERIC_WRITE, 0, NULL, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL);
		if (h != INVALID_HANDLE_VALUE) {
			ok = WriteFile(h, s, len, &w, NULL) && w == len;
			CloseHandle(h);
			/* replace in one step, so a crash never leaves half a file */
			ok = ok && MoveFileExA(tmp, path, MOVEFILE_REPLACE_EXISTING | MOVEFILE_WRITE_THROUGH);
			if (!ok) DeleteFileA(tmp);
		}
	}
	api.pushstring(L, ok ? "ok" : "");
	return 1;
}

/* ----------------------------------------------------- the hook point -- */

void *bfm_orig_tail __asm__("bfm_orig_tail") __attribute__((used)) = 0;

void __cdecl bfm_register(void) __asm__("bfm_register_c") __attribute__((used));
void __cdecl bfm_register(void)
{
	lua_State *L = *api.pL;
	if (!L) return;
	api.pushstring(L, "bfm_LoadSettings");
	api.pushcclosure(L, l_load, 0);
	api.settable(L, LUA_GLOBALSINDEX);
	api.pushstring(L, "bfm_SaveSettings");
	api.pushcclosure(L, l_save, 0);
	api.settable(L, LUA_GLOBALSINDEX);
	if (g_luaLog) {
		api.pushstring(L, "print");
		api.pushcclosure(L, l_print, 0);
		api.settable(L, LUA_GLOBALSINDEX);
		api.pushstring(L, "_ALERT");
		api.pushcclosure(L, l_print, 0);
		api.settable(L, LUA_GLOBALSINDEX);
	}
}

/* Runs in place of the engine's tail jump: keep every register and flag. */
__attribute__((naked)) static void tail_stub(void)
{
	__asm__ volatile(
		"pushal\n\t"
		"pushfl\n\t"
		"call bfm_register_c\n\t"
		"popfl\n\t"
		"popal\n\t"
		"jmp *bfm_orig_tail\n\t");
}

/* ------------------------------------------------------- finding code -- */

static BYTE *g_text;
static DWORD g_textSize;

/* pattern: bytes, with mask 'x' = must match, '?' = any */
static BYTE *find(const BYTE *pat, const char *mask, BYTE *from)
{
	DWORD n = (DWORD)lstrlenA(mask), i;
	BYTE *p = from ? from : g_text, *end = g_text + g_textSize - n;
	for (; p <= end; p++) {
		for (i = 0; i < n; i++)
			if (mask[i] == 'x' && p[i] != pat[i]) break;
		if (i == n) return p;
	}
	return NULL;
}

static int in_text(const BYTE *p) { return p >= g_text && p < g_text + g_textSize; }

/* target of the E8/E9 rel32 at p, or NULL */
static BYTE *rel_target(BYTE *p, BYTE op)
{
	BYTE *t;
	if (!in_text(p) || p[0] != op) return NULL;
	t = p + 5 + *(INT32 *)(p + 1);
	return in_text(t) ? t : NULL;
}

static const char *install(void)
{
	BYTE *exe = (BYTE *)GetModuleHandleA(NULL);
	IMAGE_NT_HEADERS *nt = (IMAGE_NT_HEADERS *)(exe + ((IMAGE_DOS_HEADER *)exe)->e_lfanew);
	IMAGE_SECTION_HEADER *sec = IMAGE_FIRST_SECTION(nt);
	WORD i;
	BYTE *loop, *helper, *print, *tail = NULL, *p;
	DWORD old;
	for (i = 0; i < nt->FileHeader.NumberOfSections; i++) {
		if (!memcmp(sec[i].Name, ".text", 6)) {
			g_text = exe + sec[i].VirtualAddress;
			g_textSize = sec[i].Misc.VirtualSize;
		}
	}
	if (!g_text) return "no .text section";

	/* the ScriptCB_* loop:
	 *   mov edx,[esi+tbl+4] / mov ecx,[esi+tbl] / push 0 / call helper /
	 *   add esi,8 / add esp,4 / cmp esi,N / jb loop                       */
	{
		static const BYTE pat[] = { 0x8B,0x96,0,0,0,0, 0x8B,0x8E,0,0,0,0, 0x6A,0x00, 0xE8,0,0,0,0,
			0x83,0xC6,0x08, 0x83,0xC4,0x04, 0x81,0xFE,0,0,0,0, 0x72 };
		/* the engine has several such loops; ours is the one whose table
		 * starts with "ScriptCB_DoFile" */
		BYTE *hit = NULL, *imgEnd = exe + nt->OptionalHeader.SizeOfImage;
		int hits = 0;
		for (p = find(pat, "xx????xx????xxx????xxxxxxxx????x", NULL); p;
		     p = find(pat, "xx????xx????xxx????xxxxxxxx????x", p + 1)) {
			BYTE *tbl = *(BYTE **)(p + 8), *name;
			if (tbl < exe || tbl + 4 > imgEnd) continue;
			name = *(BYTE **)tbl;
			if (name < exe || name + 16 > imgEnd) continue;
			if (!memcmp(name, "ScriptCB_DoFile", 16)) { hit = p; hits++; }
		}
		if (hits != 1) return hits ? "ScriptCB loop found twice" : "ScriptCB loop not found";
		loop = hit;
	}
	helper = rel_target(loop + 14, 0xE8);
	if (!helper) return "register helper not found";

	/* helper: push ebp / mov ebp,esp / push esi / push [ebp+8] / mov esi,ecx /
	 * push edx / push [L] / call pushcclosure / push esi / push [L] /
	 * call pushstring / push -2 / push [L] / call insert / push GLOBALSINDEX /
	 * push [L] / call settable                                              */
	{
		static const BYTE pat[] = { 0x55, 0x8B,0xEC, 0x56, 0xFF,0x75,0x08, 0x8B,0xF1, 0x52, 0xFF,0x35,0,0,0,0, 0xE8,0,0,0,0,
			0x56, 0xFF,0x35,0,0,0,0, 0xE8,0,0,0,0, 0x6A,0xFE, 0xFF,0x35,0,0,0,0, 0xE8,0,0,0,0,
			0x68,0xEF,0xD8,0xFF,0xFF, 0xFF,0x35,0,0,0,0, 0xE8 };
		if (find(pat, "xxxxxxxxxxxx????x????xxx????x????xxxx????x????xxxxxxx????x", helper) != helper)
			return "register helper does not look as expected";
	}
	api.pL = *(lua_State ***)(helper + 12);
	api.pushcclosure = (void *)rel_target(helper + 16, 0xE8);
	api.pushstring = (void *)rel_target(helper + 28, 0xE8);
	api.settable = (void *)rel_target(helper + 57, 0xE8);
	if (!api.pushcclosure || !api.pushstring || !api.settable) return "Lua calls in helper not found";

	/* Lua's print (luaB_print): its 7th call is lua_tostring, and its 2nd is
	 * lua_pushstring (checked against the helper's)                        */
	{
		static const BYTE pat[] = { 0x55, 0x8B,0xEC, 0x51, 0x53, 0x56, 0x8B,0x75,0x08, 0x57, 0x56, 0xE8,0,0,0,0,
			0x8B,0xD8, 0x68,0,0,0,0, 0x56, 0x89,0x5D,0xFC, 0xE8 };
		print = find(pat, "xxxxxxxxxxxx????xxx????xxxxx", NULL);
		if (!print) return "Lua print not found";
	}
	if ((void *)rel_target(print + 27, 0xE8) != (void *)api.pushstring) return "Lua print: pushstring mismatch";
	if (memcmp(print + 0x50, "\x6A\xFF\x56\xE8", 4)) return "Lua print: tostring call not where expected";
	api.tostring = (void *)rel_target(print + 0x53, 0xE8);
	if (!api.tostring) return "lua_tostring not found";
	api.gettop = (void *)rel_target(print + 11, 0xE8);
	if (!api.gettop) return "lua_gettop not found";

	/* after the loop (and a few more setup calls): pop esi / jmp next */
	for (p = loop + 32; p < loop + 0x80; p++) {
		if (p[0] == 0x5E && p[1] == 0xE9 && rel_target(p + 1, 0xE9)) { tail = p + 1; break; }
	}
	if (!tail) return "tail jump after the loop not found";
	bfm_orig_tail = rel_target(tail, 0xE9);

	if (!VirtualProtect(tail, 5, PAGE_EXECUTE_READWRITE, &old)) return "VirtualProtect failed";
	*(INT32 *)(tail + 1) = (INT32)((BYTE *)tail_stub - (tail + 5));
	VirtualProtect(tail, 5, old, &old);
	FlushInstructionCache(GetCurrentProcess(), tail, 5);
	return NULL;
}

/* ------------------------------------------------------------ dinput8 -- */

typedef HRESULT (WINAPI *DI8Create)(HINSTANCE, DWORD, const IID *, void **, void *);

__declspec(dllexport) HRESULT WINAPI DirectInput8Create(HINSTANCE inst, DWORD ver, const IID *riid, void **out, void *outer)
{
	static DI8Create real;
	if (!real) {
		char path[MAX_PATH];
		UINT n = GetSystemDirectoryA(path, MAX_PATH - 16);
		HMODULE m;
		if (n == 0 || n >= MAX_PATH - 16) return E_FAIL;
		lstrcatA(path, "\\dinput8.dll");
		m = LoadLibraryA(path);
		if (m) real = (DI8Create)(void *)GetProcAddress(m, "DirectInput8Create");
		if (!real) return E_FAIL;
	}
	return real(inst, ver, riid, out, outer);
}

BOOL WINAPI DllMain(HINSTANCE inst, DWORD reason, LPVOID reserved)
{
	(void)inst; (void)reserved;
	if (reason == DLL_PROCESS_ATTACH) {
		const char *err;
		char path[MAX_PATH];
		HANDLE h;
		path_next_to_exe(path, "Modern_Shell_UI_lua.log");
		if (path[0]) { /* start each run with an empty script log */
			h = CreateFileA(path, GENERIC_WRITE, FILE_SHARE_READ, NULL, TRUNCATE_EXISTING, FILE_ATTRIBUTE_NORMAL, NULL);
			if (h != INVALID_HANDLE_VALUE) { g_luaLog = 1; CloseHandle(h); }
		}
		err = install();
		log_line(err ? err : "ok: bfm_LoadSettings / bfm_SaveSettings will be registered");
	}
	return TRUE;
}

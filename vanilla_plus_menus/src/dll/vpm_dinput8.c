/*
 * Vanilla Plus Menus settings helper: dinput8.dll for Star Wars Battlefront II
 * (2005, Steam "Classic" BattlefrontII.exe).
 *
 * The game's menu scripts (Lua 5.0) cannot open files. This DLL gives them
 * exactly three functions. Two are limited to one file next to the game's exe
 * (GameData\Vanilla_Plus_Menus.cfg), the third only reads what the pack's
 * installer wrote there (GameData\modpack_manifest.json):
 *
 *     vpm_LoadSettings()      -> the file's text ("" if there is none)
 *     vpm_SaveSettings(text)  -> "ok" when written, "" otherwise
 *     vpm_PackVersion()       -> the installed pack's version ("" if none)
 *
 * It is loaded because the game imports DINPUT8.dll; DirectInput8Create is
 * passed straight on to the real one. Under Proton it normally loads by
 * itself; if not, the launch option WINEDLLOVERRIDES="dinput8=n,b" does it.
 *
 * How the functions get in: the engine registers its ScriptCB_* functions
 * in one loop, then tail-jumps on to the rest of its script setup. That
 * jump is pointed at a small stub that registers ours first. Everything is
 * found by byte pattern and cross-checked; if anything does not match, the
 * game is left untouched and the reason is written to
 * GameData\Vanilla_Plus_Menus_dll.log.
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

/* Script log: if GameData\Vanilla_Plus_Menus_lua.log exists when the game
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
	path_next_to_exe(path, "Vanilla_Plus_Menus_dll.log");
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
	path_next_to_exe(path, "Vanilla_Plus_Menus_lua.log");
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
	path_next_to_exe(path, "Vanilla_Plus_Menus.cfg");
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
	path_next_to_exe(path, "Vanilla_Plus_Menus.cfg");
	path_next_to_exe(tmp, "Vanilla_Plus_Menus.cfg.tmp");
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

/* The "version" at the top of the manifest, before the first component's. */
static int __cdecl l_pack(lua_State *L)
{
	static const char key[] = "\"version\": \"";
	char path[MAX_PATH], buf[513 + 16], version[24];
	DWORD got = 0, i, n = 0;
	HANDLE h;
	version[0] = 0;
	memset(buf, 0, sizeof buf);
	path_next_to_exe(path, "modpack_manifest.json");
	if (path[0]) {
		h = CreateFileA(path, GENERIC_READ, FILE_SHARE_READ, NULL, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, NULL);
		if (h != INVALID_HANDLE_VALUE) {
			if (!ReadFile(h, buf, 512, &got, NULL)) got = 0;
			CloseHandle(h);
		}
	}
	for (i = 0; buf[i] && memcmp(buf + i, "\"components\"", 12); i++) {
		if (i + sizeof key > got || memcmp(buf + i, key, sizeof key - 1)) continue;
		for (i += sizeof key - 1; n < sizeof version - 1 && (buf[i] == '.' || (buf[i] >= '0' && buf[i] <= '9')); i++) version[n++] = buf[i];
		version[n] = 0;
		break;
	}
	api.pushstring(L, version);
	return 1;
}

/* ----------------------------------------------------- the hook point -- */

void *vpm_orig_tail __asm__("vpm_orig_tail") __attribute__((used)) = 0;

void __cdecl vpm_register(void) __asm__("vpm_register_c") __attribute__((used));
void __cdecl vpm_register(void)
{
	lua_State *L = *api.pL;
	if (!L) return;
	api.pushstring(L, "vpm_LoadSettings");
	api.pushcclosure(L, l_load, 0);
	api.settable(L, LUA_GLOBALSINDEX);
	api.pushstring(L, "vpm_SaveSettings");
	api.pushcclosure(L, l_save, 0);
	api.settable(L, LUA_GLOBALSINDEX);
	api.pushstring(L, "vpm_PackVersion");
	api.pushcclosure(L, l_pack, 0);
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
		"call vpm_register_c\n\t"
		"popfl\n\t"
		"popal\n\t"
		"jmp *vpm_orig_tail\n\t");
}

/* ------------------------------------------------------------ HUD size -- */
/* Options > Vanilla Plus > HUD Size. When the game reads the one-player HUD
 * ("1playerhud", a hud_ chunk of ingame.lvl), it is given a smaller copy
 * instead: data\_lvl_pc\vanilla_plus_menus_hud<N>.lvl, made by
 * bf2/internal/hud. The game reads chunks through a stream object that can
 * also read from memory, so the copy is handed over as a memory stream.
 * Loading a second HUD from Lua does not work: both get drawn.
 *
 *   chunk reader: +0 tag, +4 size, +8 end, +0xC position, +0x10 stream
 *   stream:       +0 data, +4 size, +8 position, +0x10 "in memory" flag */

typedef void (__fastcall *hud_load_fn)(void *reader, int unused);
static hud_load_fn g_hudLoad;
static void (__fastcall *s_seek)(void *stream, int unused, DWORD pos, int mode);
static void (__fastcall *s_read)(void *stream, int unused, void *dst, DWORD n);
static DWORD (__fastcall *s_tell)(void *stream, int unused);

static DWORD read_file(const char *name, char *buf, DWORD max)
{
	char path[MAX_PATH];
	DWORD got = 0;
	HANDLE h;
	path_next_to_exe(path, name);
	if (!path[0]) return 0;
	h = CreateFileA(path, GENERIC_READ, FILE_SHARE_READ, NULL, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, NULL);
	if (h == INVALID_HANDLE_VALUE) return 0;
	if (!ReadFile(h, buf, max, &got, NULL)) got = 0;
	CloseHandle(h);
	return got;
}

/* the value of key= in the settings file (a line "key=value"), or NULL */
static const char *setting(const char *text, const char *key)
{
	DWORD i, n = (DWORD)lstrlenA(key);
	for (i = 0; text[i]; i++)
		if (text[i] == '\n' && !memcmp(text + i + 1, key, n) && text[i + 1 + n] == '=')
			return text + i + 2 + n;
	return NULL;
}

/* hud= 100 (the default), 85 or 70; hudbg= on (the default) or off */
static void hud_settings(int *size, int *bg)
{
	static char buf[MAX_SETTINGS + 2];
	DWORD n = read_file("Vanilla_Plus_Menus.cfg", buf + 1, MAX_SETTINGS);
	const char *v;
	buf[0] = '\n';
	buf[n + 1] = 0;
	v = setting(buf, "hud");
	*size = !v ? 100 : !memcmp(v, "85", 2) ? 85 : !memcmp(v, "70", 2) ? 70 : 100;
	v = setting(buf, "hudbg");
	*bg = !v || memcmp(v, "off", 3);
}

/* the HUD copy's chunk body (each read once, kept) */
static BYTE *hud_body(int size, int bg, DWORD *len)
{
	static BYTE *cache[6];
	static DWORD clen[6];
	int k = (size == 100 ? 0 : size == 85 ? 2 : 4) + (bg ? 0 : 1);
	if (!cache[k]) {
		char name[64];
		DWORD max = 1024 * 1024, n, body;
		BYTE *buf = HeapAlloc(GetProcessHeap(), 0, max);
		if (!buf) return NULL;
		wsprintfA(name, "data\\_lvl_pc\\vanilla_plus_menus_hud%d%s.lvl", size, bg ? "" : "_nobg");
		n = read_file(name, (char *)buf, max);
		body = n >= 16 ? *(DWORD *)(buf + 12) : 0;
		if (n < 16 || memcmp(buf, "ucfb", 4) || memcmp(buf + 8, "hud_", 4) || body + 16 > n) {
			HeapFree(GetProcessHeap(), 0, buf);
			return NULL;
		}
		cache[k] = buf + 16;
		clen[k] = body;
	}
	*len = clen[k];
	return cache[k];
}

static void __fastcall hud_hook(void *reader, int unused)
{
	DWORD *r = reader;
	(void)unused;
	if (r[0] == 0x5f647568 /* hud_ */ && r[1] >= 64) {
		int size, bg;
		hud_settings(&size, &bg);
		if (size != 100 || !bg) { /* (as the game has it: nothing to swap) */
			void *st = (void *)r[4];
			char head[64];
			DWORD here = s_tell(st, 0), i, len;
			BYTE *body;
			int is1p = 0;
			s_seek(st, 0, r[3], 1);
			s_read(st, 0, head, sizeof head);
			s_seek(st, 0, here, 1);
			for (i = 0; i + 11 <= sizeof head; i++)
				if (!memcmp(head + i, "1playerhud", 11)) is1p = 1;
			if (is1p && (body = hud_body(size, bg, &len)) != NULL) {
				BYTE mem[0x40];
				DWORD sub[8];
				static int logged;
				memset(mem, 0, sizeof mem);
				memset(sub, 0, sizeof sub);
				*(BYTE **)mem = body;
				*(DWORD *)(mem + 4) = len;
				mem[0x10] = 1;
				sub[0] = r[0];
				sub[1] = len;
				sub[2] = len;
				sub[3] = 0;
				sub[4] = (DWORD)mem;
				if (!logged) { logged = 1; log_line("HUD: using Vanilla Plus Menus' one-player HUD"); }
				g_hudLoad(sub, 0);
				return;
			}
		}
	}
	g_hudLoad(reader, 0);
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
	vpm_orig_tail = rel_target(tail, 0xE9);

	if (!VirtualProtect(tail, 5, PAGE_EXECUTE_READWRITE, &old)) return "VirtualProtect failed";
	*(INT32 *)(tail + 1) = (INT32)((BYTE *)tail_stub - (tail + 5));
	VirtualProtect(tail, 5, old, &old);
	FlushInstructionCache(GetCurrentProcess(), tail, 5);
	return NULL;
}

/* HUD size: the call that loads a hud_ chunk, and the stream calls */
static const char *install_hud(void)
{
	static const BYTE call[] = { 0x3D,0x68,0x75,0x64,0x5F, 0x0F,0x85,0,0,0,0, 0x8D,0x4C,0x24,0x0C, 0xE8 };
	static const BYTE load[] = { 0x55,0x8B,0xEC,0x81,0xEC,0x9C,0x02,0x00,0x00,0x53,0x56,0x57,0x51 };
	static const BYTE seek[] = { 0x55,0x8B,0xEC,0x8B,0x45,0x0C,0x56,0x8B,0xF1,0x80,0x7E,0x10,0x00,0x74 };
	static const BYTE tell[] = { 0x80,0x79,0x10,0x00,0x74,0x04,0x8B,0x41,0x08,0xC3 };
	static const BYTE rd32[] = { 0x55,0x8B,0xEC,0x51,0x6A,0x04,0x8D,0x45,0xFC,0x50,0xE8 };
	const char *mcall = "xxxxxxx????xxxxx";
	BYTE *site, *target, *p, *rd = NULL;
	DWORD old;
	site = find(call, mcall, NULL);
	if (!site || find(call, mcall, site + 1)) return "HUD: chunk load call not found (or found twice)";
	site += 15;
	target = rel_target(site, 0xE8);
	if (!target || memcmp(target, load, sizeof load)) return "HUD: chunk loader does not look as expected";
	p = find(seek, "xxxxxxxxxxxxxx", NULL);
	if (!p || find(seek, "xxxxxxxxxxxxxx", p + 1)) return "HUD: stream seek not found";
	s_seek = (void *)p;
	p = find(tell, "xxxxxxxxxx", NULL);
	if (!p || find(tell, "xxxxxxxxxx", p + 1)) return "HUD: stream position not found";
	s_tell = (void *)p;
	/* stream read: what the 4-byte readers call (all must agree) */
	for (p = find(rd32, "xxxxxxxxxxx", NULL); p; p = find(rd32, "xxxxxxxxxxx", p + 1)) {
		BYTE *t = rel_target(p + 10, 0xE8);
		if (!t || (rd && t != rd)) return "HUD: stream read not found";
		rd = t;
	}
	if (!rd) return "HUD: stream read not found";
	s_read = (void *)rd;
	g_hudLoad = (hud_load_fn)(void *)target;
	if (!VirtualProtect(site, 5, PAGE_EXECUTE_READWRITE, &old)) return "HUD: VirtualProtect failed";
	*(INT32 *)(site + 1) = (INT32)((BYTE *)hud_hook - (site + 5));
	VirtualProtect(site, 5, old, &old);
	FlushInstructionCache(GetCurrentProcess(), site, 5);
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
		path_next_to_exe(path, "Vanilla_Plus_Menus_lua.log");
		if (path[0]) { /* start each run with an empty script log */
			h = CreateFileA(path, GENERIC_WRITE, FILE_SHARE_READ, NULL, TRUNCATE_EXISTING, FILE_ATTRIBUTE_NORMAL, NULL);
			if (h != INVALID_HANDLE_VALUE) { g_luaLog = 1; CloseHandle(h); }
		}
		err = install();
		log_line(err ? err : "ok: vpm_LoadSettings / vpm_SaveSettings will be registered");
		if (!err) {
			err = install_hud();
			log_line(err ? err : "ok: HUD size hook in place");
		}
	}
	return TRUE;
}

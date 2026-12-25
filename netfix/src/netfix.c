/*
 * swbf2_netfix: dsound.dll proxy for Star Wars Battlefront II (2005, Steam/GOG build)
 *
 * Loaded by the game because it uses DirectSound; every
 * DirectSound call goes straight to the system dsound.dll.
 *
 * What it changes (each piece only if the game's bytes are exactly as expected):
 *  1. Packet fix. Each frame the game reads at most 79 network packets and throws
 *     away the rest of the queue unread (online: GOG Galaxy PopP2PPacket; LAN: a
 *     drain loop). After any hitch that turns a delay into lost packets. The limits
 *     are lifted so everything queued is read.
 * What it logs, to GameData\swbf2_netfix.log (the previous run is kept as .old):
 *  2. Every Lua script error, with its message (hook on luaG_errormsg).
 *  3. Every time the host drops a player, and which code path did it.
 *  4. Once a second while online: packets and bytes out / in per peer, and how
 *     long since anything arrived from each.
 *  6. (1.1) Lobby fix. The game sends nothing online unless it is in a GOG
 *     Galaxy lobby (the match listing). If Galaxy reports the lobby left or its
 *     owner changed, even for a moment, the game leaves the lobby and from then
 *     on silently skips every packet, while still receiving: everyone else
 *     times out 15 s later. Sends now go out whether or not there is a lobby.
 *     Both lobby events are logged.
 *  5. (1.1) The host's player masks whenever they change, every connection the
 *     game closes (and which code closed it), and, when traffic stops (the
 *     game stops sending to someone it still hears, or nothing arrives from
 *     anyone for 1.5 s), the last 160 packets: time, direction, size, the
 *     game code that sent it, and its first 16 bytes.
 *  7. (1.2) Network clock. The game's network code runs on its own clock. If
 *     Windows' timer ever steps back, that clock stands still until the timer
 *     has caught up, and a clock that isn't a number stays that way. While it
 *     stands still nobody times out, and the host stops sending once its send
 *     budget (which only empties as the clock moves) is full. Both are put
 *     right at once and logged. Seen in a real match 2026-12-17.
 *  8. (1.2) Once a second while online: that clock and the other values the
 *     host's sending and timeouts depend on, overall and per player.
 *  9. (1.3) The game's built-in HUD editor pauses the match when it opens,
 *     online too. On the host that stops all sending, and everyone else drops
 *     15 s later. Online, the editor can no longer pause the match. Every
 *     pause during an online match is logged.
 * 10. (1.4) Freezes and crashes. Everything above runs on the game's own thread, so
 *     when that hangs the log just ends. A thread of our own now watches it: if an
 *     online match stands still for 8 s, it writes down five times, a second apart,
 *     where the game is (registers and the calls on its stack). Access violations
 *     are logged with their address.
 * 11. (1.5) Water crash, online or not. Each frame the game lists the pieces of water
 *     in view, up to 1024 for the far scenery and up to 1024 for the near, in one
 *     list with room for 1024 altogether. With a lot of sea in view (Mon Calamari
 *     from the air) it writes past the end and crashes. The list now has room for
 *     both. Seen in the lab 2026-12-25: a crash at 1057, none up to 1016.
 *
 * Addresses are for BattlefrontII.exe as shipped on Steam (PE32, base 0x400000).
 * See NOTES.md.
 */
#include <windows.h>
#include <stdio.h>
#include <stdint.h>
#include <string.h>
#include <intrin.h>

#ifndef VERSION
#define VERSION "dev" /* the build gives the one in mod.json */
#endif

/* ---------- log ---------- */

static HANDLE g_log = INVALID_HANDLE_VALUE;
static CRITICAL_SECTION g_logcs;

static void log_line(const char *fmt, ...)
{
	char buf[1024];
	SYSTEMTIME t;
	int n;
	va_list ap;
	DWORD w;
	if (g_log == INVALID_HANDLE_VALUE) return;
	GetLocalTime(&t);
	n = snprintf(buf, sizeof buf, "%02d:%02d:%02d.%03d  ", t.wHour, t.wMinute, t.wSecond, t.wMilliseconds);
	va_start(ap, fmt);
	n += vsnprintf(buf + n, sizeof buf - n - 2, fmt, ap);
	va_end(ap);
	if (n > (int)sizeof buf - 3) n = sizeof buf - 3;
	buf[n++] = '\r';
	buf[n++] = '\n';
	EnterCriticalSection(&g_logcs);
	WriteFile(g_log, buf, n, &w, NULL);
	LeaveCriticalSection(&g_logcs);
}

static void open_log(HMODULE self)
{
	char path[MAX_PATH], old[MAX_PATH + 8];
	char *slash;
	GetModuleFileNameA(self, path, MAX_PATH - 32);
	slash = strrchr(path, '\\');
	if (!slash) return;
	strcpy(slash + 1, "swbf2_netfix.log");
	snprintf(old, sizeof old, "%s.old", path);
	MoveFileExA(path, old, MOVEFILE_REPLACE_EXISTING);
	g_log = CreateFileA(path, GENERIC_WRITE, FILE_SHARE_READ, NULL, CREATE_ALWAYS,
		FILE_ATTRIBUTE_NORMAL, NULL);
}

/* ---------- patching ---------- */

static int bytes_are(uintptr_t at, const char *want, size_t n)
{
	return !IsBadReadPtr((void *)at, n) && !memcmp((void *)at, want, n);
}

static void write_code(uintptr_t at, const void *src, size_t n)
{
	DWORD old;
	VirtualProtect((void *)at, n, PAGE_EXECUTE_READWRITE, &old);
	memcpy((void *)at, src, n);
	VirtualProtect((void *)at, n, old, &old);
	FlushInstructionCache(GetCurrentProcess(), (void *)at, n);
}

static void write_jmp(uintptr_t at, void *to, size_t len)
{
	unsigned char b[16];
	size_t i;
	b[0] = 0xE9;
	*(int32_t *)(b + 1) = (int32_t)((uintptr_t)to - (at + 5));
	for (i = 5; i < len; i++) b[i] = 0x90;
	write_code(at, b, len);
}

/* ---------- 1. packet fix ---------- */

static void patch_packets(void)
{
	/* Galaxy, Networking: cmp edi,0x50 / jl read -> always read */
	if (bytes_are(0x6182a1, "\x83\xFF\x50\x7C\x13", 5)) {
		write_code(0x6182a4, "\xEB", 1);
		log_line("packet fix: online receive limit lifted");
	} else log_line("packet fix: online receive code not as expected, left alone");
	/* Galaxy, second interface: cmp edi,0x40 / jl read -> always read */
	if (bytes_are(0x618431, "\x83\xFF\x40\x7C\x13", 5)) {
		write_code(0x618434, "\xEB", 1);
		log_line("packet fix: second online receive limit lifted");
	} else log_line("packet fix: second online receive code not as expected, left alone");
	/* UDP (LAN): mov eax,0x50 (packets per frame before the drain) -> 0x7fffffff */
	if (bytes_are(0x617f7c, "\xB8\x50\x00\x00\x00\x48", 6)) {
		write_code(0x617f7c, "\xB8\xFF\xFF\xFF\x7F", 5);
		log_line("packet fix: LAN receive limit lifted");
	} else log_line("packet fix: LAN receive code not as expected, left alone");
}

/* ---------- 11. water crash ---------- */

static void patch_water(void)
{
	/* the size of the list in bytes (1024 entries of 12): where it is made (push, twice), cleaned up and reset (cmp esi) */
	static const struct { uintptr_t at; const char *want; size_t n, number; } places[] = {
		{0x71f8a8, "\x68\x00\x30\x00\x00", 5, 1},
		{0x71f8b2, "\x68\x00\x30\x00\x00", 5, 1},
		{0x71f2a6, "\x81\xFE\x00\x30\x00\x00", 6, 2},
		{0x721f38, "\x81\xFE\x00\x30\x00\x00", 6, 2},
	};
	static const uint32_t size = 4 * 1024 * 12;
	size_t i;
	for (i = 0; i < 4; i++)
		if (!bytes_are(places[i].at, places[i].want, places[i].n)) {
			log_line("water fix: code not as expected, left alone");
			return;
		}
	for (i = 0; i < 4; i++) write_code(places[i].at + places[i].number, &size, 4);
	log_line("water fix: room for all the water in view");
}

/* ---------- 2. Lua errors ---------- */

typedef const char *(__cdecl *lua_tostring_t)(void *L, int idx);
static lua_tostring_t p_lua_tostring = (lua_tostring_t)0x69c5b0;
static int g_luaErrors;

__attribute__((used)) static void __cdecl on_lua_error(void *L)
{
	const char *msg = p_lua_tostring(L, -1);
	g_luaErrors++;
	if (g_luaErrors <= 2000)
		log_line("lua error: %s", msg ? msg : "(not a string)");
	else if (g_luaErrors == 2001)
		log_line("lua error: (more than 2000, no longer logged)");
}

/* entry of luaG_errormsg(L): 55 8B EC 56 8B 75 08 */
__asm__(
	".globl _lua_err_stub\n"
	"_lua_err_stub:\n\t"
	"pushal\n\t"
	"pushfl\n\t"
	"pushl 40(%esp)\n\t"      /* L: 4 ret + 32 pushal + 4 pushfl */
	"call _on_lua_error\n\t"
	"addl $4, %esp\n\t"
	"popfl\n\t"
	"popal\n\t"
	"pushl %ebp\n\t"
	"movl %esp, %ebp\n\t"
	"pushl %esi\n\t"
	"movl 8(%ebp), %esi\n\t"
	"pushl $0x6a1c57\n\t"
	"ret\n\t");
void lua_err_stub(void);

static void dump(const char *why);
static void lobby_watch(const char *when);
static void patch_lobby(void);
static void net_state(void);

/* ---------- 3. player drops ---------- */

static const char *drop_reason(uintptr_t ret)
{
	switch (ret) {
	case 0x5b958e: return "timeout: no packets from them for 15 s (5 s while leaving)";
	case 0x5d0e65: return "booted";
	case 0x5e26f6: return "they sent a new join while still in the game (old entry removed)";
	case 0x5e2122: return "not ready 60 s after the map started loading";
	case 0x5c4f32: return "rejected while joining";
	default: return "other";
	}
}

__attribute__((used)) static void __cdecl on_drop(uintptr_t ret, int player)
{
	log_line("host dropped player %d: %s (from 0x%x)", player + 1, drop_reason(ret), (unsigned)ret);
	dump("player dropped");
}

/* ---------- 5. connections closed ---------- */

static const char *close_reason(uintptr_t ret)
{
	switch (ret) {
	case 0x5b91ca: return "joiner: nothing from the host for 15 s";
	default: return "";
	}
}

__attribute__((used)) static void __cdecl on_close(uintptr_t ret, uint32_t conn)
{
	log_line("connection 0x%x closed (from 0x%x) %s", conn, (unsigned)ret, close_reason(ret));
	dump("connection closed");
}

/* entry of 0x5b2af0 (close connection, ecx = connection): 55 8B EC 83 E4 F8 */
__asm__(
	".globl _close_stub\n"
	"_close_stub:\n\t"
	"pushal\n\t"
	"pushfl\n\t"
	"pushl %ecx\n\t"
	"pushl 40(%esp)\n\t"      /* return address (moved up 4 by the push) */
	"call _on_close\n\t"
	"addl $8, %esp\n\t"
	"popfl\n\t"
	"popal\n\t"
	"pushl %ebp\n\t"
	"movl %esp, %ebp\n\t"
	"andl $0xfffffff8, %esp\n\t"
	"pushl $0x5b2af6\n\t"
	"ret\n\t");
void close_stub(void);

/* entry of 0x5b8490 (drop player): 55 8B EC 83 EC 08 */
__asm__(
	".globl _drop_stub\n"
	"_drop_stub:\n\t"
	"pushal\n\t"
	"pushfl\n\t"
	"pushl 40(%esp)\n\t"      /* player (arg 1) */
	"pushl 40(%esp)\n\t"      /* return address (moved up 4 by the push) */
	"call _on_drop\n\t"
	"addl $8, %esp\n\t"
	"popfl\n\t"
	"popal\n\t"
	"pushl %ebp\n\t"
	"movl %esp, %ebp\n\t"
	"subl $8, %esp\n\t"
	"pushl $0x5b8496\n\t"
	"ret\n\t");
void drop_stub(void);

/* ---------- 4. packet log (GOG Galaxy networking) ---------- */

/* The game calls these through the networking object's vtable (thiscall). fastcall
   with a dummy second argument has the same layout: this in ecx, callee pops. */
typedef unsigned char (__fastcall *send_t)(void *self, void *edx, uint32_t idlo, uint32_t idhi,
	const void *data, uint32_t size, uint32_t type, uint32_t channel);
typedef unsigned char (__fastcall *avail_t)(void *self, void *edx, uint32_t *size, uint32_t channel);
typedef unsigned char (__fastcall *read_t)(void *self, void *edx, void *dest, uint32_t destSize,
	uint32_t *outSize, uint32_t *outId, uint32_t channel);
typedef void (__fastcall *pop_t)(void *self, void *edx, uint32_t channel);
typedef void *(__fastcall *getter_t)(void *self, void *edx);

struct vt { void **vtable; send_t send; avail_t avail; read_t read; pop_t pop; };
static struct vt g_vt[2];
static int g_nvt;

static struct vt *vt_of(void *self)
{
	void **v = *(void ***)self;
	int i;
	for (i = 0; i < g_nvt; i++) if (g_vt[i].vtable == v) return &g_vt[i];
	return NULL;
}

#define MAXPEERS 16
struct peer {
	uint64_t id;
	uint32_t outPk, outB, inPk, inB, popped;
	uint32_t prevOutPk;
	DWORD lastIn, lastOut;
	int silentLogged, stopLogged;
};

/* ---------- 5. packet history ---------- */

#define HIST 160
struct hist {
	DWORD t;
	unsigned char out, peer, n;
	uint32_t size, ret[3];
	unsigned char head[16];
};
static struct hist g_hist[HIST];
static unsigned g_nhist;
static int g_dumps;
static DWORD g_lastInAny, g_lastOutAny;
static int g_quietDumped;

/* Return addresses of the game code above us (frame pointers; checked against
   this thread's stack so a frame without one can't make us read garbage). */
__attribute__((noinline)) static void callers(uint32_t *ret, int n)
{
	uintptr_t lo = __readfsdword(8), hi = __readfsdword(4);
	uintptr_t *fp = __builtin_frame_address(0);
	int i;
	for (i = 0; i < n; i++) ret[i] = 0;
	for (i = 0; i < n + 1; i++) {
		if ((uintptr_t)fp < lo || (uintptr_t)fp + 8 > hi) return;
		if (i > 0) ret[i - 1] = (uint32_t)fp[1];
		fp = (uintptr_t *)fp[0];
	}
}

static void remember(int out, int peer, const void *data, uint32_t size, const uint32_t *ret)
{
	struct hist *h = &g_hist[g_nhist++ % HIST];
	h->t = GetTickCount();
	h->out = (unsigned char)out;
	h->peer = (unsigned char)peer;
	h->size = size;
	h->n = (unsigned char)(size < 16 ? size : 16);
	if (data) memcpy(h->head, data, h->n); else h->n = 0;
	if (ret) memcpy(h->ret, ret, sizeof h->ret); else memset(h->ret, 0, sizeof h->ret);
}

/* (quiet spells also happen at every map load, so they get their own limit
   and can't use up the dumps for drops) */
static void dump(const char *why)
{
	static int quietDumps;
	DWORD now = GetTickCount();
	unsigned i, start = g_nhist > HIST ? g_nhist - HIST : 0;
	int *count = strcmp(why, "quiet") ? &g_dumps : &quietDumps;
	if (*count >= 15) {
		if ((*count)++ == 15) log_line("history: (15 %s dumps written, no more of those this run)", why);
		return;
	}
	(*count)++;
	log_line("history (%s): last %u packets, oldest first; peer numbers as listed by 'new peer'",
		why, g_nhist - start);
	for (i = start; i < g_nhist; i++) {
		struct hist *h = &g_hist[i % HIST];
		char hex[16 * 3 + 1];
		unsigned j;
		for (j = 0; j < h->n; j++) snprintf(hex + 3 * j, 4, "%02x ", h->head[j]);
		hex[3 * h->n] = 0;
		if (h->out)
			log_line("  %7.3f s  OUT peer %u  %4u B  from %06x %06x %06x  %s", -(double)(now - h->t) / 1000.0,
				h->peer + 1, h->size, h->ret[0], h->ret[1], h->ret[2], hex);
		else
			log_line("  %7.3f s  in  peer %u  %4u B  %s", -(double)(now - h->t) / 1000.0, h->peer + 1, h->size, hex);
	}
	log_line("history end");
}

/* the host's player masks (64-bit): pending 0x1fa88a8, current 0x1fa6598,
   active-check 0x1fa87a8 */
static void masks(void)
{
	static uint64_t last[3];
	static int have;
	uint64_t m[3];
	m[0] = *(volatile uint64_t *)0x1fa88a8;
	m[1] = *(volatile uint64_t *)0x1fa6598;
	m[2] = *(volatile uint64_t *)0x1fa87a8;
	if (have && !memcmp(m, last, sizeof m)) return;
	have = 1;
	memcpy(last, m, sizeof m);
	log_line("players: pending %08x%08x  current %08x%08x  active %08x%08x",
		(unsigned)(m[0] >> 32), (unsigned)m[0], (unsigned)(m[1] >> 32), (unsigned)m[1],
		(unsigned)(m[2] >> 32), (unsigned)m[2]);
}
static struct peer g_peers[MAXPEERS];
static int g_npeers;
static DWORD g_lastReport;

static struct peer *peer_of(uint64_t id)
{
	int i;
	for (i = 0; i < g_npeers; i++) if (g_peers[i].id == id) return &g_peers[i];
	if (g_npeers == MAXPEERS) return &g_peers[MAXPEERS - 1];
	memset(&g_peers[g_npeers], 0, sizeof g_peers[0]);
	g_peers[g_npeers].id = id;
	g_peers[g_npeers].lastIn = GetTickCount();
	log_line("new peer %08x%08x", (unsigned)(id >> 32), (unsigned)id);
	return &g_peers[g_npeers++];
}

static void report(void)
{
	DWORD now = GetTickCount();
	int i;
	masks();
	lobby_watch("changed");
	/* nothing from anyone for 1.5 s while we keep sending (the joiner's view of
	   a drop; also every map load, which is fine) */
	if (now - g_lastInAny > 1500 && now - g_lastOutAny < 500 && g_lastInAny) {
		if (!g_quietDumped) {
			g_quietDumped = 1;
			log_line("QUIET: nothing from anyone for %.1f s, still sending", (now - g_lastInAny) / 1000.0);
			dump("quiet");
		}
	} else if (now - g_lastInAny < 500) g_quietDumped = 0;
	if (now - g_lastReport < 1000) return;
	g_lastReport = now;
	net_state();
	for (i = 0; i < g_npeers; i++) {
		struct peer *p = &g_peers[i];
		DWORD quiet = now - p->lastIn;
		if (p->outPk || p->inPk || p->popped)
			log_line("peer %08x%08x  out %u pk %u B  in %u pk %u B  thrown away %u  last in %.1f s ago",
				(unsigned)(p->id >> 32), (unsigned)p->id, p->outPk, p->outB, p->inPk, p->inB,
				p->popped, quiet / 1000.0);
		if (quiet > 3000 && now - p->lastOut < 3000 && !p->silentLogged) {
			log_line("peer %08x%08x  SILENT: still sending to them, nothing from them for %.1f s",
				(unsigned)(p->id >> 32), (unsigned)p->id, quiet / 1000.0);
			p->silentLogged = 1;
		}
		if (quiet <= 3000) p->silentLogged = 0;
		/* we were sending to them steadily, sent nothing this second, and still
		   hear them: the host's view of the drop */
		if (p->prevOutPk >= 5 && p->outPk == 0 && p->inPk > 0 && !p->stopLogged) {
			log_line("peer %08x%08x  STOPPED: the game stopped sending to them, still hearing them",
				(unsigned)(p->id >> 32), (unsigned)p->id);
			dump("stopped sending");
			p->stopLogged = 1;
		}
		if (p->outPk) p->stopLogged = 0;
		p->prevOutPk = p->outPk;
		p->outPk = p->outB = p->inPk = p->inB = p->popped = 0;
	}
}

static unsigned char __fastcall my_send(void *self, void *edx, uint32_t idlo, uint32_t idhi,
	const void *data, uint32_t size, uint32_t type, uint32_t channel)
{
	struct vt *v = vt_of(self);
	unsigned char ok = v ? v->send(self, edx, idlo, idhi, data, size, type, channel) : 0;
	struct peer *p = peer_of(((uint64_t)idhi << 32) | idlo);
	uint32_t ret[3];
	callers(ret, 3);
	remember(1, (int)(p - g_peers), data, size, ret);
	p->outPk++;
	p->outB += size;
	p->lastOut = g_lastOutAny = GetTickCount();
	if (!ok) log_line("send to %08x%08x failed (%u bytes)", (unsigned)idhi, (unsigned)idlo, size);
	report();
	return ok;
}

static unsigned char __fastcall my_avail(void *self, void *edx, uint32_t *size, uint32_t channel)
{
	struct vt *v = vt_of(self);
	report();
	return v ? v->avail(self, edx, size, channel) : 0;
}

static unsigned char __fastcall my_read(void *self, void *edx, void *dest, uint32_t destSize,
	uint32_t *outSize, uint32_t *outId, uint32_t channel)
{
	struct vt *v = vt_of(self);
	unsigned char ok = v ? v->read(self, edx, dest, destSize, outSize, outId, channel) : 0;
	if (ok && outId) {
		struct peer *p = peer_of(((uint64_t)outId[1] << 32) | outId[0]);
		p->inPk++;
		p->inB += outSize ? *outSize : 0;
		p->lastIn = g_lastInAny = GetTickCount();
		remember(0, (int)(p - g_peers), dest, outSize ? *outSize : 0, NULL);
	}
	/* A packet that cannot be read stays in the queue. The game's limit threw it away in the end; without the limit (1.) the loop
	   would ask for it forever, so it goes now. */
	if (!ok && v) {
		static int told;
		if (told++ < 20) log_line("packet of %u bytes could not be read, thrown away", outSize ? (unsigned)*outSize : 0);
		v->pop(self, edx, channel);
	}
	return ok;
}

static void __fastcall my_pop(void *self, void *edx, uint32_t channel)
{
	struct vt *v = vt_of(self);
	if (g_npeers) g_peers[0].popped++; /* (sender unknown: counted on the first peer) */
	if (v) v->pop(self, edx, channel);
}

static int in_module(void *addr, HMODULE a, HMODULE b)
{
	HMODULE m = NULL;
	if (!GetModuleHandleExA(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS |
		GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT, (LPCSTR)addr, &m)) return 0;
	return m && (m == a || m == b);
}

static void hook_vtable(void *obj, const char *what)
{
	HMODULE g = GetModuleHandleA("Galaxy.dll"), gp = GetModuleHandleA("GalaxyPeer.dll");
	void **v;
	DWORD old;
	int i;
	if (!obj) return;
	v = *(void ***)obj;
	if (vt_of(obj)) return;
	if (g_nvt == 2) return;
	for (i = 1; i <= 5; i++)
		if (!in_module(v[i], g, gp)) {
			log_line("packet log: %s interface not as expected (entry %d), not logging it", what, i);
			g_vt[g_nvt].vtable = v; /* remember, so this isn't retried every frame */
			g_vt[g_nvt].send = NULL;
			g_nvt++;
			return;
		}
	g_vt[g_nvt].vtable = v;
	g_vt[g_nvt].send = (send_t)v[1];
	g_vt[g_nvt].avail = (avail_t)v[3];
	g_vt[g_nvt].read = (read_t)v[4];
	g_vt[g_nvt].pop = (pop_t)v[5];
	g_nvt++;
	VirtualProtect(&v[1], 5 * sizeof(void *), PAGE_READWRITE, &old);
	v[1] = (void *)my_send;
	v[3] = (void *)my_avail;
	v[4] = (void *)my_read;
	v[5] = (void *)my_pop;
	VirtualProtect(&v[1], 5 * sizeof(void *), old, &old);
	log_line("packet log: watching %s", what);
}

/* Called on the game's thread at the start of its online receive function
   (0x618250), each frame while online. */
__attribute__((used)) static void __cdecl on_receive(void)
{
	static int done;
	void *(*getInstance)(void);
	void *galaxy, **gv;
	if (done) return;
	getInstance = *(void *(**)(void))0x76b090; /* GalaxyFactory::GetInstance (IAT) */
	galaxy = getInstance ? getInstance() : NULL;
	if (!galaxy) return;
	gv = *(void ***)galaxy;
	hook_vtable(((getter_t)gv[9])(galaxy, NULL), "online (Networking)");
	hook_vtable(((getter_t)gv[10])(galaxy, NULL), "online (second interface)");
	done = 1;
}

/* entry of 0x618250: 55 8B EC 83 E4 F8 */
__asm__(
	".globl _recv_stub\n"
	"_recv_stub:\n\t"
	"pushal\n\t"
	"pushfl\n\t"
	"call _on_receive\n\t"
	"popfl\n\t"
	"popal\n\t"
	"pushl %ebp\n\t"
	"movl %esp, %ebp\n\t"
	"andl $0xfffffff8, %esp\n\t"
	"pushl $0x618256\n\t"
	"ret\n\t");
void recv_stub(void);

/* ---------- 7. network clock ---------- */

/* 0x5b2750 moves the clock on: it adds the time since its last call (from
   QueryPerformanceCounter) to a running total, and once the total is 10 ms past
   the clock's last step, adds the difference to the clock. */
#define CLOCK_BITS (*(volatile uint32_t *)0x1fa3d60) /* float, seconds */
#define CLOCK_STEP (*(volatile uint64_t *)0x7ec248)  /* total at the last step */
#define CLOCK_TOTAL (*(volatile uint64_t *)0x1ecd9e0)
#define CLOCK_TOTAL_PTR (*(volatile uint32_t *)0x7ec250)

static unsigned g_clockCalls, g_clockFixes;

static float as_float(uint32_t bits)
{
	float f;
	memcpy(&f, &bits, 4);
	return f;
}

static int is_number(uint32_t bits) { return (bits & 0x7f800000) != 0x7f800000; }

static void clock_fixed(const char *what)
{
	g_clockFixes++;
	if (g_clockFixes <= 50) log_line("CLOCK: %s", what);
	else if (g_clockFixes == 51) log_line("CLOCK: (more than 50 fixes, no longer logged)");
}

/* Called at the start of 0x5b2750, on the game's thread. */
static void alive(void);
__attribute__((used)) static void __cdecl on_clock(void)
{
	static uint32_t good, seen;
	static uint64_t seenStep;
	static DWORD movedAt;
	static int stuckLogged;
	DWORD now = GetTickCount();
	uint64_t total = CLOCK_TOTAL, step = CLOCK_STEP;
	uint32_t bits = CLOCK_BITS;
	char what[160];

	alive();
	g_clockCalls++;
	/* The total can only be behind the last step if the timer stepped back. */
	if (total < step) {
		LARGE_INTEGER f;
		QueryPerformanceFrequency(&f);
		CLOCK_STEP = total;
		snprintf(what, sizeof what, "the timer stepped back %.3f ms, network clock restarted at %.2f s",
			(double)(int64_t)(step - total) * 1000.0 / (double)f.QuadPart, as_float(bits));
		clock_fixed(what);
	}
	if (is_number(bits)) good = bits;
	else {
		CLOCK_BITS = good;
		snprintf(what, sizeof what, "the network clock was not a number (%08x), put back to %.2f s",
			(unsigned)bits, as_float(good));
		clock_fixed(what);
		bits = good;
	}
	/* Standing still for any other reason: only logged. */
	if (bits != seen || !movedAt) {
		if (stuckLogged) log_line("CLOCK: moving again, at %.2f s", as_float(bits));
		if (movedAt && as_float(bits) < as_float(seen))
			log_line("clock: went from %.2f s to %.2f s (normal when a map loads)", as_float(seen), as_float(bits));
		seen = bits;
		seenStep = step;
		movedAt = now;
		stuckLogged = 0;
	} else if (now - movedAt > 1000 && !stuckLogged) {
		log_line("CLOCK: STUCK at %.2f s for %.1f s (timer steps %s)", as_float(bits),
			(now - movedAt) / 1000.0, step != seenStep ? "continue" : "stopped too");
		stuckLogged = 1;
	}
}

/* entry of 0x5b2750: 55 8B EC 83 E4 F8 (the caller may keep values in the xmm
   registers, so they are saved too) */
__asm__(
	".globl _clock_stub\n"
	"_clock_stub:\n\t"
	"pushal\n\t"
	"pushfl\n\t"
	"subl $128, %esp\n\t"
	"movups %xmm0, (%esp)\n\t"
	"movups %xmm1, 16(%esp)\n\t"
	"movups %xmm2, 32(%esp)\n\t"
	"movups %xmm3, 48(%esp)\n\t"
	"movups %xmm4, 64(%esp)\n\t"
	"movups %xmm5, 80(%esp)\n\t"
	"movups %xmm6, 96(%esp)\n\t"
	"movups %xmm7, 112(%esp)\n\t"
	"call _on_clock\n\t"
	"movups (%esp), %xmm0\n\t"
	"movups 16(%esp), %xmm1\n\t"
	"movups 32(%esp), %xmm2\n\t"
	"movups 48(%esp), %xmm3\n\t"
	"movups 64(%esp), %xmm4\n\t"
	"movups 80(%esp), %xmm5\n\t"
	"movups 96(%esp), %xmm6\n\t"
	"movups 112(%esp), %xmm7\n\t"
	"addl $128, %esp\n\t"
	"popfl\n\t"
	"popal\n\t"
	"pushl %ebp\n\t"
	"movl %esp, %ebp\n\t"
	"andl $0xfffffff8, %esp\n\t"
	"pushl $0x5b2756\n\t"
	"ret\n\t");
void clock_stub(void);

static void patch_clock(void)
{
	if (bytes_are(0x5b2750, "\x55\x8B\xEC\x83\xE4\xF8\x83\xEC\x0C\x53\x56\x57", 12) &&
		bytes_are(0x4199e0, "\x55\x8B\xEC\x51\x8B\x41\x08", 7) && CLOCK_TOTAL_PTR == 0x1ecd9e0) {
		write_jmp(0x5b2750, (void *)clock_stub, 6);
		log_line("clock fix: on");
	} else log_line("clock fix: code not as expected, off");
}

/* ---------- 8. what sending and timeouts depend on ---------- */

#define U8(a) (*(volatile uint8_t *)(a))
#define U32(a) (*(volatile uint32_t *)(a))
#define F32(a) ((double)*(volatile float *)(a))

static void net_state(void)
{
	static unsigned lastCalls;
	LARGE_INTEGER q;
	uint64_t mask = *(volatile uint64_t *)0x1fa6598;
	int i, shown = 0;
	if (!U8(0x1e62ea9)) return; /* not in a network game */
	QueryPerformanceCounter(&q);
	log_line("net: clock %.2f (%u calls)  budget used %.0f of %u  tick %u  host no. %d  local %u  loading %x  match over %u  movie %u  paused %u  timer %llu",
		F32(0x1fa3d60), g_clockCalls - lastCalls, F32(0x1e62e90), (unsigned)(U32(0x7e8024) / 20),
		(unsigned)U32(0x1fa8798), (int)U32(0x1e62f0c), U8(0x1e57a0d), (unsigned)U32(0x1eaed34),
		U8(0x1e5600a), (unsigned)U32(0x1e5616c), U8(0x1e5605e), (unsigned long long)q.QuadPart);
	lastCalls = g_clockCalls;
	for (i = 0; i < 0x40 && shown < 8; i++) {
		uintptr_t c = 0x1ecc0c0 + i * 0x60, p = 0x1ecdaa0 + i * 0x208;
		if (!U8(c)) continue;
		shown++;
		log_line("net:   player %d%s  last heard %.2f  next send tick %u  owner %d  in flight %u %u of %u  ping %.3f+%.3f  leaving %u",
			i + 1, mask >> i & 1 ? "" : " (not in match)", F32(c + 0x3c), (unsigned)U32(p + 0x24),
			(int)U32(p + 0x12c), (unsigned)U32(p + 0x1b4), (unsigned)U32(p + 0x1b8), (unsigned)U32(p + 0x1b0),
			F32(p + 0x1c4), F32(p + 0x1c8), U8(p + 0x14d));
	}
}

/* ---------- 9. pause ---------- */

/* 0x5334d0 is the game's "pause": it only sets 0x1e5605e to 1. The HUD editor
   calls it from 0x546d30. */
__attribute__((used)) static void __cdecl on_pause(uintptr_t ret)
{
	int editor = ret >= 0x546d30 && ret < 0x546f60;
	if (U8(0x1e62ea9)) { /* in a network game */
		static uintptr_t lastRet;
		static DWORD lastAt;
		DWORD now = GetTickCount();
		if (ret != lastRet || now - lastAt > 5000)
			log_line("PAUSE: %s (from 0x%x)", editor ? "the HUD editor tried to pause the match, blocked" :
				"the game paused the match", (unsigned)ret);
		lastRet = ret;
		lastAt = now;
		if (editor) return;
	}
	U8(0x1e5605e) = 1;
}

__asm__(
	".globl _pause_stub\n"
	"_pause_stub:\n\t"
	"pushal\n\t"
	"pushfl\n\t"
	"pushl 36(%esp)\n\t"      /* return address */
	"call _on_pause\n\t"
	"addl $4, %esp\n\t"
	"popfl\n\t"
	"popal\n\t"
	"ret\n\t");
void pause_stub(void);

static void patch_pause(void)
{
	if (bytes_are(0x5334d0, "\xC6\x05\x5E\x60\xE5\x01\x01\xC3", 8)) {
		write_jmp(0x5334d0, (void *)pause_stub, 8);
		log_line("pause fix: on");
	} else log_line("pause fix: code not as expected, off");
}

/* ---------- 10. freezes and crashes ---------- */

#ifndef IN_NET_GAME                       /* (tests/freeze.c has no game to ask) */
#define IN_NET_GAME() U8(0x1e62ea9)
#define LOADING() U32(0x1eaed34)
#endif
#define STUCK_MS 8000
#define STACK_WORDS 1024

static volatile LONG g_beats;
static HANDLE g_gameThread;
static DWORD g_gameThreadId;

/* The game's thread calls this many times a second (from the network clock). */
static void alive(void)
{
	if (!g_gameThread) {
		g_gameThreadId = GetCurrentThreadId();
		DuplicateHandle(GetCurrentProcess(), GetCurrentThread(), GetCurrentProcess(), &g_gameThread,
			0, FALSE, DUPLICATE_SAME_ACCESS);
	}
	InterlockedIncrement(&g_beats);
}

/* An address as "name+offset"; 0 if it is in no module's code. Not to be called while the game's thread is suspended. */
static int where(uint32_t a, char *out, size_t size)
{
	MEMORY_BASIC_INFORMATION m;
	char path[MAX_PATH];
	const char *name;
	if (!VirtualQuery((void *)a, &m, sizeof m) || m.State != MEM_COMMIT || m.Type != MEM_IMAGE ||
		!(m.Protect & (PAGE_EXECUTE | PAGE_EXECUTE_READ | PAGE_EXECUTE_READWRITE | PAGE_EXECUTE_WRITECOPY))) return 0;
	if ((uintptr_t)m.AllocationBase == 0x400000) { snprintf(out, size, "%x", (unsigned)a); return 1; }
	if (!GetModuleFileNameA((HMODULE)m.AllocationBase, path, sizeof path)) return 0;
	name = strrchr(path, '\\');
	snprintf(out, size, "%s+%x", name ? name + 1 : path, (unsigned)(a - (uintptr_t)m.AllocationBase));
	return 1;
}

static void log_place(const char *what, const CONTEXT *c, const uint32_t *stack, int n)
{
	char line[900], one[MAX_PATH + 16];
	int i, len = 0, found = 0;
	if (!where(c->Eip, one, sizeof one)) snprintf(one, sizeof one, "?%x", (unsigned)c->Eip);
	log_line("%s at %s  eax %x ebx %x ecx %x edx %x esi %x edi %x ebp %x esp %x", what, one, (unsigned)c->Eax, (unsigned)c->Ebx,
		(unsigned)c->Ecx, (unsigned)c->Edx, (unsigned)c->Esi, (unsigned)c->Edi, (unsigned)c->Ebp, (unsigned)c->Esp);
	line[0] = 0;
	/* (every word of the stack that points into code: the callers, and some leftovers) */
	for (i = 0; i < n && found < 48; i++) {
		if (stack[i] < 0x10000 || !where(stack[i], one, sizeof one)) continue;
		if (len + strlen(one) + 2 > 180) { log_line("  stack:%s", line); len = 0; }
		len += snprintf(line + len, sizeof line - len, " %s", one);
		found++;
	}
	if (len) log_line("  stack:%s", line);
}

static int copy_stack(uint32_t esp, uint32_t *to)
{
	SIZE_T got = 0;
	int n = STACK_WORDS;
	while (n > 16 && !ReadProcessMemory(GetCurrentProcess(), (void *)esp, to, n * 4, &got)) n /= 2;
	return got / 4;
}

static DWORD WINAPI watch_thread(LPVOID unused)
{
	static uint32_t stack[STACK_WORDS];
	LONG last = 0;
	DWORD since = GetTickCount(), told = 0;
	int samples = 0;
	(void)unused;
	for (;;) {
		LONG now;
		Sleep(500);
		now = g_beats;
		if (now != last || !g_gameThread || !IN_NET_GAME()) {
			if (samples && now != last) log_line("FREEZE: over, the game goes on after %.1f s", (GetTickCount() - since) / 1000.0);
			last = now;
			since = GetTickCount();
			samples = 0;
			continue;
		}
		if (GetTickCount() - since < STUCK_MS || samples >= 5 || (samples && GetTickCount() - told < 1000)) continue;
		if (!samples) log_line("FREEZE: the game has stood still for %.1f s, loading %x", (GetTickCount() - since) / 1000.0, (unsigned)LOADING());
		{
			CONTEXT c;
			int ok, n = 0;
			memset(&c, 0, sizeof c);
			c.ContextFlags = CONTEXT_INTEGER | CONTEXT_CONTROL;
			if (SuspendThread(g_gameThread) == (DWORD)-1) { samples = 5; log_line("FREEZE: cannot look at the game's thread"); continue; }
			/* nothing here may take a lock that thread can hold: no log, no memory from the heap */
			ok = GetThreadContext(g_gameThread, &c);
			if (ok) n = copy_stack(c.Esp, stack);
			ResumeThread(g_gameThread);
			samples++;
			told = GetTickCount();
			if (ok) log_place("FREEZE: it is", &c, stack, n);
			else log_line("FREEZE: no context");
		}
	}
	return 0;
}

static LONG CALLBACK on_exception(EXCEPTION_POINTERS *e)
{
	static LONG count;
	static int inside; /* (only the game's thread gets past the check; __thread would need libwinpthread-1.dll) */
	static uint32_t stack[STACK_WORDS];
	EXCEPTION_RECORD *r = e->ExceptionRecord;
	/* (some are caught and harmless, so only the first ones) */
	if (r->ExceptionCode != EXCEPTION_ACCESS_VIOLATION || inside || GetCurrentThreadId() != g_gameThreadId ||
		InterlockedIncrement(&count) > 20) return EXCEPTION_CONTINUE_SEARCH;
	inside = 1;
	log_line("CRASH? access violation, %s %x", r->ExceptionInformation[0] ? "writing" : "reading", (unsigned)r->ExceptionInformation[1]);
	log_place("CRASH?", e->ContextRecord, stack, copy_stack(e->ContextRecord->Esp, stack));
	inside = 0;
	return EXCEPTION_CONTINUE_SEARCH;
}

static void start_watch(void)
{
	HANDLE t = CreateThread(NULL, 0, watch_thread, NULL, 0, NULL);
	AddVectoredExceptionHandler(0, on_exception);
	log_line("freeze and crash log: %s", t ? "on" : "off, no thread");
	if (t) CloseHandle(t);
}

static void install(void)
{
	if (!bytes_are(0x400000, "MZ", 2) || !bytes_are(0x617bb0, "\xFF\x15\x90\xB0\x76\x00\x85\xC0", 8)) {
		log_line("not the expected BattlefrontII.exe: nothing changed");
		return;
	}
	patch_packets();
	patch_water();
	patch_lobby();
	if (bytes_are(0x6a1c50, "\x55\x8B\xEC\x56\x8B\x75\x08", 7) &&
		bytes_are(0x69c5b0, "\x55\x8B\xEC\x56\x57\xFF\x75\x0C", 8)) {
		write_jmp(0x6a1c50, (void *)lua_err_stub, 7);
		log_line("lua error log: on");
	} else log_line("lua error log: code not as expected, off");
	if (bytes_are(0x5b8490, "\x55\x8B\xEC\x83\xEC\x08", 6)) {
		write_jmp(0x5b8490, (void *)drop_stub, 6);
		log_line("drop log: on");
	} else log_line("drop log: code not as expected, off");
	if (bytes_are(0x5b2af0, "\x55\x8B\xEC\x83\xE4\xF8\x51\x53\x8B\xD9", 10)) {
		write_jmp(0x5b2af0, (void *)close_stub, 6);
		log_line("connection-close log: on");
	} else log_line("connection-close log: code not as expected, off");
	patch_clock();
	patch_pause();
	start_watch();
	if (bytes_are(0x618250, "\x55\x8B\xEC\x83\xE4\xF8", 6)) {
		write_jmp(0x618250, (void *)recv_stub, 6);
		log_line("packet log: on (starts with the first online match)");
	} else log_line("packet log: code not as expected, off");
}

/* ---------- 6. lobby fix and lobby log ---------- */

typedef void (__fastcall *lobby_left_t)(void *self, void *edx, const uint32_t *lobby, int reason);
typedef void (__fastcall *owner_t)(void *self, void *edx, const uint32_t *lobby, const uint32_t *owner);
static lobby_left_t o_lobbyLeft;
static owner_t o_ownerChanged;

static void lobby_watch(const char *when)
{
	static uint64_t last;
	uint64_t id = *(volatile uint64_t *)0x1ee7d40;
	if (id == last) return;
	log_line("lobby %s: %08x%08x -> %08x%08x", when, (unsigned)(last >> 32), (unsigned)last,
		(unsigned)(id >> 32), (unsigned)id);
	last = id;
}

static void __fastcall my_lobby_left(void *self, void *edx, const uint32_t *lobby, int reason)
{
	static const char *names[] = { "undefined", "we left", "lobby closed", "connection to GOG lost" };
	log_line("GOG says: left lobby %08x%08x, reason %d (%s)", lobby ? lobby[1] : 0, lobby ? lobby[0] : 0,
		reason, reason >= 0 && reason < 4 ? names[reason] : "?");
	o_lobbyLeft(self, edx, lobby, reason);
	lobby_watch("after 'left'");
}

static void __fastcall my_owner_changed(void *self, void *edx, const uint32_t *lobby, const uint32_t *owner)
{
	log_line("GOG says: lobby %08x%08x has a new owner %08x%08x", lobby ? lobby[1] : 0, lobby ? lobby[0] : 0,
		owner ? owner[1] : 0, owner ? owner[0] : 0);
	o_ownerChanged(self, edx, lobby, owner);
	lobby_watch("after 'new owner'");
}

static void hook_slot(uintptr_t slot, uintptr_t expect, void *to, void **orig)
{
	DWORD old;
	if (IsBadReadPtr((void *)slot, 4) || *(uintptr_t *)slot != expect) return;
	*orig = (void *)expect;
	VirtualProtect((void *)slot, 4, PAGE_READWRITE, &old);
	*(void **)slot = to;
	VirtualProtect((void *)slot, 4, old, &old);
}

static void patch_lobby(void)
{
	/* send wrapper 0x617e50: mov ecx,[eax] / or ecx,[eax+4] / je fail (no lobby) */
	if (bytes_are(0x617e87, "\x8B\x08\x0B\x48\x04\x74\x39", 7)) {
		write_code(0x617e8c, "\x90\x90", 2);
		log_line("lobby fix: online packets keep going if the lobby is lost");
	} else log_line("lobby fix: code not as expected, left alone");
	/* GalaxyLobbyLeftListener / GalaxyLobbyOwnerChangeListener vtables */
	if (bytes_are(0x5d4d10, "\x55\x8B\xEC\x83\xE4\xF8", 6))
		hook_slot(0x7ab920, 0x5d4d10, (void *)my_lobby_left, (void **)&o_lobbyLeft);
	if (bytes_are(0x5d5a00, "\x55\x8B\xEC\x56\x8B\x75\x08", 7))
		hook_slot(0x7ab9bc, 0x5d5a00, (void *)my_owner_changed, (void **)&o_ownerChanged);
	log_line("lobby log: %s", o_lobbyLeft && o_ownerChanged ? "on" : "code not as expected, off");
}

/* ---------- dsound.dll forwarding ---------- */

static HMODULE g_dsound;
static FARPROC ds(const char *name)
{
	if (!g_dsound) {
		char path[MAX_PATH];
		UINT n = GetSystemDirectoryA(path, MAX_PATH - 16);
		strcpy(path + n, "\\dsound.dll");
		g_dsound = LoadLibraryA(path);
	}
	return g_dsound ? GetProcAddress(g_dsound, name) : NULL;
}

#define FWD(ret, name, params, args) \
	ret WINAPI name params { \
		static ret (WINAPI *f) params; \
		if (!f) f = (ret (WINAPI *) params)(void (*)(void))ds(#name); \
		return f ? f args : (ret)E_FAIL; \
	}

FWD(HRESULT, DirectSoundCreate, (const GUID *g, void **p, void *u), (g, p, u))
FWD(HRESULT, DirectSoundCreate8, (const GUID *g, void **p, void *u), (g, p, u))
FWD(HRESULT, DirectSoundCaptureCreate, (const GUID *g, void **p, void *u), (g, p, u))
FWD(HRESULT, DirectSoundCaptureCreate8, (const GUID *g, void **p, void *u), (g, p, u))
FWD(HRESULT, DirectSoundEnumerateA, (void *cb, void *c), (cb, c))
FWD(HRESULT, DirectSoundEnumerateW, (void *cb, void *c), (cb, c))
FWD(HRESULT, DirectSoundCaptureEnumerateA, (void *cb, void *c), (cb, c))
FWD(HRESULT, DirectSoundCaptureEnumerateW, (void *cb, void *c), (cb, c))
FWD(HRESULT, GetDeviceID, (const GUID *s, GUID *d), (s, d))
FWD(HRESULT, DirectSoundFullDuplexCreate, (const GUID *a, const GUID *b, const void *c,
	const void *d, HWND e, DWORD f2, void **g, void **h, void **i, void *j),
	(a, b, c, d, e, f2, g, h, i, j))
FWD(HRESULT, DllCanUnloadNow, (void), ())
FWD(HRESULT, DllGetClassObject, (const GUID *c, const GUID *i, void **p), (c, i, p))

BOOL WINAPI DllMain(HINSTANCE inst, DWORD reason, LPVOID reserved)
{
	(void)reserved;
	if (reason == DLL_PROCESS_ATTACH) {
		DisableThreadLibraryCalls(inst);
		InitializeCriticalSection(&g_logcs);
		open_log(inst);
		log_line("swbf2_netfix " VERSION " loaded");
		install();
	} else if (reason == DLL_PROCESS_DETACH) log_line("game closed");
	return TRUE;
}

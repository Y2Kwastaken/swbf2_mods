/* player.c: the player of a copy of the game, moved by a list of steps instead of a person.
 *
 * The script of the match calls lab_do(character, steps) and waits while lab_busy(). Steps are separated by ";":
 *   H ms code...    hold these keys (a DirectInput scan code; 256 + n is button n of the mouse)
 *   U ms code...    press them again and again, as fast as the main weapon shoots, until its clip is empty or it is too hot, at most this long
 *   R ms            wait until every weapon that has rounds left can be used, at most this long
 *   T right up      turn by so many degrees
 *   C round up far  look at the player from outside: so many degrees round from the front, at this height, from so many meters; far 0 ends it
 *   K x y z x y z   look from the first place to the second; the same place twice ends it
 *   P               take a picture
 *   D meters        lab_busy() gives this number from now on: how far away try.lua keeps the target; 0 for none
 *   A               aim at the target
 * A list that begins with "-" is done without being written down.
 * lab_trace.txt gets a line for each picture shown while there are steps: what the player and each weapon do. The game's memory is only read.
 *
 * The addresses are those of the Steam program. player_start checks it, and does nothing with another one.
 */
#define COBJMACROS
#include "lab.h"
#include <math.h>

typedef struct lua_State lua_State;
#define LUA (*(lua_State **)0x1e579a0)
static int(__cdecl *lua_pushcclosure)(lua_State *, int(__cdecl *)(lua_State *), int) = (void *)0x69bf30;
static void(__cdecl *lua_pushstring)(lua_State *, const char *) = (void *)0x69c080;
static void(__cdecl *lua_settable)(lua_State *, int) = (void *)0x69c3d0;
static void(__cdecl *lua_pushnumber)(lua_State *, float) = (void *)0x69c060;
static void(__cdecl *lua_pushnil)(lua_State *) = (void *)0x69c040;
static double(__cdecl *lua_checknumber)(lua_State *, int) = (void *)0x69ae10;
static const char *(__cdecl *lua_checkstring)(lua_State *, int, void *) = (void *)0x69adc0;
static const char *(__fastcall *name_of)(DWORD id) = (void *)0x652030;

#define AT(type, p, o) (*(type *)((BYTE *)(p) + (o)))

static struct step {
	char kind;
	double ms, x, y, away;
	float from[3], to[3];
	int codes[8], n;
} steps[8192];
static int count, now = -1, who = -1, unit_no, quiet;
static double t, begun, next_picture; /* milliseconds */
static double picture_ms;
static int picture_w, picture_h, picture_no;
static FILE *trace;
static double turned, last_yaw, begun_pitch;
static float full; /* rounds when a U began */
static int let_go; /* pictures left without the key */

/* ---- what the player is and has */
static BYTE *character(int i)
{
	BYTE *all = *(BYTE **)0x1e30334;
	return all && i >= 0 && i < *(int *)0x1e30330 ? all + i * 0x1b0 : NULL;
}
static BYTE *body(void) { BYTE *c = character(who); return c ? AT(BYTE *, c, 0x148) : NULL; } /* the part that weapons belong to */
static BYTE *entity(BYTE *b)
{
	BYTE *part = b + 0x18;
	return ((BYTE *(__thiscall *)(void *))AT(void *, AT(void *, part, 0), 0x20))(part);
}
static float *matrix(BYTE *e)
{
	BYTE *all = AT(BYTE *, e, 0x10);
	return all ? (float *)(all + (AT(int, e, 0x14) + 1) * 16) : NULL;
}
BYTE *body_of(int i) { BYTE *c = character(i); return c ? AT(BYTE *, c, 0x148) : NULL; }
BYTE *body_entity(BYTE *b) { return entity(b); }
/* where a body aims, in degrees: right and up are more */
static double yaw(BYTE *b) { return -atan2(AT(float, b, 0xe8), AT(float, b, 0xf0)) * 180 / 3.14159265; }
static double pitch(BYTE *b) { return asin(AT(float, b, 0xec) > 1 ? 1 : AT(float, b, 0xec) < -1 ? -1 : AT(float, b, 0xec)) * 180 / 3.14159265; }
static double around(double a) { while (a > 180) a -= 360; while (a < -180) a += 360; return a; }

struct gun { BYTE *w; const char *name; int state, chosen; float time, length, rounds, clips, energy; int size, hot, melee; };
static int is_gun(BYTE *w, BYTE *owner)
{
	return w && !((DWORD)w & 3) && !IsBadReadPtr(w, 0x138) && AT(DWORD, w, 0) > 0x76b000 && AT(DWORD, w, 0) < 0x7de000 && AT(BYTE *, w, 0x6c) == owner;
}
/* where the list of weapons begins: at 0x4e0 for soldiers, elsewhere for a droideka or a vehicle */
static int guns_at(BYTE *b)
{
	static BYTE *of;
	static int at;
	if (b == of && at && is_gun(AT(BYTE *, b, at), b)) return at;
	of = b;
	at = 0x4e0;
	if (!is_gun(AT(BYTE *, b, at), b))
		for (int o = 0x200; o < 0xc00; o += 4)
			if (!IsBadReadPtr(b + o, 4) && is_gun(AT(BYTE *, b, o), b)) { at = o; break; }
	return at;
}
static int gun(BYTE *b, int i, struct gun *g)
{
	int at = guns_at(b);
	BYTE *w = AT(BYTE *, b, at + 4 * i), *c, *a, *e;
	if (!is_gun(w, b) || !(c = AT(BYTE *, w, 0x64))) return 0;
	a = AT(BYTE *, w, 0x88);
	e = AT(BYTE *, w, 0x8c);
	g->w = w;
	g->name = name_of(AT(DWORD, c, 0x18));
	g->state = AT(int, w, 0xb0);
	g->time = AT(float, w, 0xb4);
	g->length = AT(float, w, 0xb8);
	g->size = a && AT(BYTE *, a, 0) ? AT(int, AT(BYTE *, a, 0), 0) : 0;
	g->clips = a ? AT(float, a, 0xc) : 0;
	g->rounds = a ? AT(float, a, 0x10) : 0;
	g->energy = e ? AT(float, e, 4) : 0;
	g->hot = e ? AT(BYTE, e, 8) & 1 : 0;
	g->melee = AT(DWORD, AT(BYTE *, w, 0), 0x54) == 0x687c40;
	g->chosen = AT(BYTE, b, at + 0x20) == i || AT(BYTE, b, at + 0x21) == i;
	return 1;
}

static void write_state(void)
{
	BYTE *b = body(), *e = b ? entity(b) : NULL;
	fprintf(trace, "F\t%.1f\t%d\t%d", t, unit_no, now);
	if (!e) { fprintf(trace, "\tdead\n"); return; }
	float *m = matrix(e), *p = m ? m + 12 : &AT(float, e, 0x18);
	fprintf(trace, "\t%.3f\t%.3f\t%.3f\t%.1f\t%.1f", p[0], p[1], p[2], yaw(b), AT(float, e, 0x144));
	for (int i = 0; i < 8; i++) {
		struct gun g;
		if (gun(b, i, &g))
			fprintf(trace, "\t%d,%s,%d,%d,%.3f,%.3f,%.4f,%.4f,%d,%.2f,%d,%d", i, g.name ? g.name : "?", g.chosen, g.state, g.time, g.length, g.rounds, g.clips, g.size, g.energy, g.hot, g.melee);
	}
	fprintf(trace, "\n");
}

static int ready(void)
{
	BYTE *b = body();
	for (int i = 0; b && i < 8; i++) {
		struct gun g;
		if (gun(b, i, &g) && ((g.state != 0 && g.state != 6) || g.hot)) return 0;
	}
	return 1;
}
/* the main weapon in the player's hands */
static int main_gun(struct gun *g)
{
	BYTE *b = body();
	int i = b ? AT(BYTE, b, guns_at(b) + 0x20) : 8;
	return i < 8 && gun(b, i, g);
}

/* ---- the target: a bot of the other team that stands still. try.lua makes it, and says when something hits it. */
static int target = -1;
static double wanted; /* its distance */
static BYTE *target_body(void) { BYTE *c = character(target); return c ? AT(BYTE *, c, 0x148) : NULL; }
/* from here on no bot thinks: UnitController::UpdateHighLevel and UpdateLowLevel return at once */
static void stop_bots(void)
{
	DWORD was;
	BYTE *at[] = { (BYTE *)0x663970, (BYTE *)0x663af0 };
	for (int i = 0; i < 2; i++) {
		VirtualProtect(at[i], 1, PAGE_EXECUTE_READWRITE, &was);
		*at[i] = 0xc3;
		VirtualProtect(at[i], 1, was, &was);
	}
}
static int __cdecl lab_target(lua_State *L)
{
	target = (int)lua_checknumber(L, 1);
	stop_bots();
	return 0;
}
static int __cdecl lab_hit(lua_State *L)
{
	const char *weapon = lua_checkstring(L, 1, NULL);
	BYTE *b = target_body(), *e = b ? entity(b) : NULL;
	if (e && trace && !quiet && now >= 0) fprintf(trace, "H\t%.1f\t%d\t%d\t%s\t%.3f\n", t, unit_no, now, weapon ? weapon : "?", AT(float, e, 0x144));
	return 0;
}
/* how far to turn, right and up, to look at it */
static int to_target(double *right, double *up)
{
	BYTE *b = body(), *o = target_body(), *e = b ? entity(b) : NULL, *f = o ? entity(o) : NULL;
	if (!e || !f) return 0;
	float *m = matrix(e), *n = matrix(f), *p = m ? m + 12 : &AT(float, e, 0x18), *q = n ? n + 12 : &AT(float, f, 0x18);
	double x = q[0] - p[0], y = q[1] - p[1] - 1.0, z = q[2] - p[2]; /* (the eyes are above the middle) */
	*right = around(-atan2(x, z) * 180 / 3.14159265 - yaw(b));
	*up = atan2(y, sqrt(x * x + z * z)) * 180 / 3.14159265 - pitch(b);
	return 1;
}

/* ---- the keys */
typedef HRESULT(WINAPI *state_t)(void *, DWORD, BYTE *);
typedef HRESULT(WINAPI *data_t)(void *, DWORD, DWORD *, DWORD *, DWORD);
typedef HRESULT(WINAPI *make_t)(void *, const GUID *, void **, void *);
typedef HRESULT(WINAPI *input_t)(HINSTANCE, DWORD, const IID *, void **, void *);
static state_t real_state;
static data_t real_data;
static make_t real_make;
static input_t real_input;
static void *mouse;
static BYTE down[256 + 8], told[256 + 8]; /* what is held, and what the game was told of by events */
static LONG move_x, move_y, wheel, told_x, told_y, told_wheel;
static DWORD sequence = 1000000;

static HRESULT WINAPI my_state(void *d, DWORD size, BYTE *out)
{
	HRESULT h = real_state(d, size, out);
	if (h) ZeroMemory(out, size);
	if (d == mouse && (size == 16 || size == 20)) {
		((LONG *)out)[0] += move_x;
		((LONG *)out)[1] += move_y;
		((LONG *)out)[2] += wheel;
		move_x = move_y = wheel = 0;
		for (DWORD i = 0; i < size - 12; i++) if (down[256 + i]) out[12 + i] = 0x80;
	} else if (size == 256) {
		for (int i = 0; i < 256; i++) if (down[i]) out[i] = 0x80;
	}
	return 0;
}
static HRESULT WINAPI my_data(void *d, DWORD size, DWORD *out, DWORD *n, DWORD flags)
{
	DWORD room = n ? *n : 0;
	HRESULT h = real_data(d, size, out, n, flags);
	int from = d == mouse ? 256 : 0, to = d == mouse ? 264 : 256;
	if (!out || !n || size < 16) return h;
	if (h < 0) { h = 0; *n = 0; }
#define EVENT(offset, value) { DWORD *e = (DWORD *)((BYTE *)out + *n * size); ZeroMemory(e, size); e[0] = offset; e[1] = value; e[2] = GetTickCount(); e[3] = sequence++; ++*n; }
	for (int i = from; i < to && *n < room; i++)
		if (down[i] != told[i]) { told[i] = down[i]; EVENT(from ? 12 + i - 256 : i, down[i] ? 0x80 : 0) }
	if (d == mouse) {
		if (told_x && *n < room) { EVENT(0, told_x) told_x = 0; }
		if (told_y && *n < room) { EVENT(4, told_y) told_y = 0; }
		if (told_wheel && *n < room) { EVENT(8, told_wheel) told_wheel = 0; }
	}
	return h;
}
static HRESULT WINAPI my_make(void *di, const GUID *g, void **out, void *outer)
{
	HRESULT h = real_make(di, g, out, outer);
	if (h >= 0) {
		void **v = *(void ***)*out;
		if (g->Data1 == 0x6F1D2B60) mouse = *out;
		if (v[9] != (void *)my_state) { real_state = (state_t)swap(&v[9], my_state); real_data = (data_t)swap(&v[10], my_data); }
	}
	return h;
}
static HRESULT WINAPI my_input(HINSTANCE i, DWORD version, const IID *id, void **out, void *outer)
{
	HRESULT h = real_input(i, version, id, out, outer);
	if (h >= 0) {
		void **v = *(void ***)*out;
		if (v[3] != (void *)my_make) real_make = (make_t)swap(&v[3], my_make);
	}
	return h;
}
static void nudge(int x, int y, int w) { move_x += x; move_y += y; wheel += w; told_x += x; told_y += y; told_wheel += w; }
/* the mouse's way for an angle: slower at the end, so that it does not swing past it */
static int counts(double degrees) { return fabs(degrees) < 0.5 ? 0 : (int)(degrees > 20 ? 50 : degrees < -20 ? -50 : degrees * 1.5 + (degrees > 0 ? 1 : -1)); }
static void hold(struct step *s)
{
	ZeroMemory(down, sizeof down);
	for (int i = 0; s && i < s->n; i++) down[s->codes[i]] = 1;
}

/* ---- the camera: ChaseCamera::SetupCamera (slot 2 of the table at 0x797178) has the last word about where it is */
static struct { double round, up, away; } seen_from;
static struct { int on; float at[16]; } fixed;
static void(__thiscall *real_setup)(BYTE *, BYTE *, float);
static void(__thiscall *set_matrix)(BYTE *, const float *) = (void *)0x6cbef0; /* RedCamera::SetMatrix */
static void __thiscall my_setup(BYTE *self, BYTE *camera, float dt)
{
	BYTE *b = body(), *e = b ? entity(b) : NULL;
	real_setup(self, camera, dt);
	if (fixed.on) { set_matrix(camera, fixed.at); return; }
	if (seen_from.away <= 0 || !e) return;
	float *m = matrix(e), *p = m ? m + 12 : &AT(float, e, 0x18);
	double a = (seen_from.round - yaw(b)) * 3.14159265 / 180;
	float x = (float)sin(a), z = (float)cos(a), away = (float)seen_from.away;
	float to[16] = { z, 0, -x, 0, 0, 1, 0, 0, x, 0, z, 0, p[0] + x * away, p[1] + (float)seen_from.up, p[2] + z * away, 1 };
	set_matrix(camera, to);
}

static void look(const float *from, const float *to)
{
	float b[3], flat, size, *m = fixed.at;
	for (int i = 0; i < 3; i++) b[i] = from[i] - to[i];
	flat = sqrtf(b[0] * b[0] + b[2] * b[2]);
	size = sqrtf(flat * flat + b[1] * b[1]);
	fixed.on = size > 0;
	if (!fixed.on) return;
	float x = flat > 0 ? b[0] / flat : 0, z = flat > 0 ? b[2] / flat : 1, c = flat / size, s = b[1] / size;
	float to_world[16] = { z, 0, -x, 0, -s * x, c, -s * z, 0, c * x, s, c * z, 0, from[0], from[1], from[2], 1 };
	memcpy(m, to_world, sizeof to_world);
}

/* ---- the steps */
static void begin(int i)
{
	struct step *s = &steps[i];
	BYTE *b = body();
	now = i < count ? i : -1;
	begun = t;
	if (!quiet) fprintf(trace, "R\t%.1f\t%d\t%d\t%.0f\n", t, unit_no, i, real_us()); /* (how long the pictures really took) */
	{ struct gun g; full = main_gun(&g) ? g.rounds + g.clips : 0; let_go = 0; }
	hold(now >= 0 && (s->kind == 'H' || s->kind == 'U') ? s : NULL);
	if (now < 0) { fflush(trace); sound_flush(); missing_report(); return; }
	if (s->kind == 'D') wanted = s->ms;
	if (s->kind == 'K') look(s->from, s->to);
	if (s->kind == 'C') { seen_from.round = s->x; seen_from.up = s->y; seen_from.away = s->away; }
	if (s->kind == 'T' && b) { last_yaw = yaw(b); begun_pitch = pitch(b); turned = 0; }
}
static int over(void)
{
	struct step *s = &steps[now];
	double gone = t - begun;
	BYTE *b = body();
	if (!b || s->kind == 'C' || s->kind == 'P' || s->kind == 'D' || s->kind == 'K') return 1;
	switch (s->kind) {
	case 'U': {
		struct gun g;
		if (gone >= s->ms) return 1;
		if (!main_gun(&g)) return 0;
		if (gone > 100 && (g.hot || g.state == 6 || (g.state == 4 && g.rounds + g.clips < full))) return 1;
		if (g.state == 3 && g.time >= g.length * 0.99 && !let_go) { hold(NULL); let_go = 3; } /* (one that charges shoots when the key is let go) */
		if (let_go) { if (!--let_go) hold(s); }
		else if (gone > 100 && g.state == 0 && g.time > 0.1) { hold(NULL); let_go = 2; }
		return 0;
	}
	case 'A': {
		double right, up;
		if (gone > 3000 || !to_target(&right, &up) || (fabs(right) < 0.5 && fabs(up) < 0.5)) return 1;
		nudge(counts(right), -counts(up), 0);
		return 0;
	}
	case 'R': return gone >= s->ms || (gone > 100 && ready());
	case 'T': {
		double y = yaw(b), left, up = begun_pitch + s->y - pitch(b);
		turned += around(y - last_yaw);
		last_yaw = y;
		left = s->x - turned;
		if ((fabs(left) < 0.5 && fabs(up) < 0.5) || gone > 4000) return 1;
		nudge(counts(left), -counts(up), 0);
		return 0;
	}
	}
	return gone >= s->ms;
}

static int __cdecl lab_do(lua_State *L)
{
	const char *p;
	who = (int)lua_checknumber(L, 1);
	p = lua_checkstring(L, 2, NULL);
	count = 0;
	quiet = p && *p == '-';
	if (quiet) p++;
	else if (!unit_no++) fprintf(trace, "S\t%.1f\n", t);
	while (p && *p && count < 8192) {
		struct step *s = &steps[count];
		char *end;
		ZeroMemory(s, sizeof *s);
		while (*p == ' ' || *p == ';') p++;
		if (!*p) break;
		s->kind = *p++;
		if (s->kind == 'T') { s->x = strtod(p, &end); s->y = strtod(end, &end); }
		else if (s->kind == 'K') { for (int i = 0; i < 6; i++) { (i < 3 ? s->from : s->to)[i % 3] = (float)strtod(p, &end); p = end; } }
		else if (s->kind == 'C') { s->x = strtod(p, &end); s->y = strtod(end, &end); s->away = strtod(end, &end); }
		else {
			s->ms = strtod(p, &end);
			while (s->n < 8) {
				char *after;
				long code = strtol(end, &after, 10);
				if (after == end) break;
				end = after;
				if (code > 0 && code < 264) s->codes[s->n++] = code;
			}
		}
		p = end;
		count++;
		while (*p && *p != ';') p++;
	}
	next_picture = t;
	seen_from.away = 0;
	fixed.on = 0;
	wanted = 0;
	begin(0);
	return 0;
}
static int __cdecl lab_walk(lua_State *L)
{
	stop_bots();
	walk_start((float)lua_checknumber(L, 1), (int)lua_checknumber(L, 2));
	return 0;
}
static int __cdecl lab_seed(lua_State *L)
{
	walk_seed((float)lua_checknumber(L, 1), (float)lua_checknumber(L, 2), (float)lua_checknumber(L, 3), (int)lua_checknumber(L, 4));
	return 0;
}
static int __cdecl lab_busy(lua_State *L)
{
	if (walk_busy()) { lua_pushnumber(L, 0); return 1; }
	if (now >= 0) lua_pushnumber(L, (float)wanted);
	else lua_pushnil(L);
	return 1;
}

/* ---- pictures, made smaller by the graphics card */
#include <d3d9.h>
static void picture(IDirect3DDevice9 *d)
{
	IDirect3DSurface9 *back = NULL, *small = NULL, *memory = NULL;
	D3DLOCKED_RECT r;
	if (IDirect3DDevice9_GetBackBuffer(d, 0, 0, D3DBACKBUFFER_TYPE_MONO, &back) >= 0
		&& IDirect3DDevice9_CreateRenderTarget(d, picture_w, picture_h, D3DFMT_X8R8G8B8, D3DMULTISAMPLE_NONE, 0, FALSE, &small, NULL) >= 0
		&& IDirect3DDevice9_StretchRect(d, back, NULL, small, NULL, D3DTEXF_LINEAR) >= 0
		&& IDirect3DDevice9_CreateOffscreenPlainSurface(d, picture_w, picture_h, D3DFMT_X8R8G8B8, D3DPOOL_SYSTEMMEM, &memory, NULL) >= 0
		&& IDirect3DDevice9_GetRenderTargetData(d, small, memory) >= 0 && IDirect3DSurface9_LockRect(memory, &r, NULL, D3DLOCK_READONLY) >= 0) {
		char name[64];
		FILE *f;
		sprintf(name, "lab_pictures\\%05d.raw", ++picture_no);
		if ((f = fopen(name, "wb"))) {
			for (int y = 0; y < picture_h; y++) fwrite((BYTE *)r.pBits + y * r.Pitch, 4, picture_w, f);
			fclose(f);
			fprintf(trace, "P\t%.1f\t%d\t%d\t%d\n", t, unit_no, now, picture_no);
		}
		IDirect3DSurface9_UnlockRect(memory);
	}
	if (memory) IDirect3DSurface9_Release(memory);
	if (small) IDirect3DSurface9_Release(small);
	if (back) IDirect3DSurface9_Release(back);
}

void player_frame(void *device, double step_ms)
{
	static DWORD thread;
	lua_State *L = LUA;
	if (!thread) thread = GetCurrentThreadId();
	if (!trace || !L || GetCurrentThreadId() != thread) return;
	/* (each match has a new state for its scripts, so they get the functions again and again) */
	lua_pushstring(L, "lab_do");
	lua_pushcclosure(L, lab_do, 0);
	lua_settable(L, -10001);
	lua_pushstring(L, "lab_target");
	lua_pushcclosure(L, lab_target, 0);
	lua_settable(L, -10001);
	lua_pushstring(L, "lab_hit");
	lua_pushcclosure(L, lab_hit, 0);
	lua_settable(L, -10001);
	lua_pushstring(L, "lab_busy");
	lua_pushcclosure(L, lab_busy, 0);
	lua_settable(L, -10001);
	lua_pushstring(L, "lab_walk");
	lua_pushcclosure(L, lab_walk, 0);
	lua_settable(L, -10001);
	lua_pushstring(L, "lab_seed");
	lua_pushcclosure(L, lab_seed, 0);
	lua_settable(L, -10001);
	t += step_ms;
	walk_frame(trace);
	if (now < 0) return;
	if (!quiet) write_state();
	if (!quiet && picture_ms > 0 && t >= next_picture) { picture(device); next_picture += picture_ms; }
	if (steps[now].kind == 'P') picture(device);
	while (now >= 0 && over()) { begin(now + 1); if (now >= 0 && steps[now].kind == 'P') break; }
}

int player_records(void) { return unit_no > 0; }

void player_start(void)
{
	/* the start of lua_pushstring and of the function that names things, as this program has them */
	if (IsBadReadPtr((void *)0x69c080, 16) || memcmp((void *)0x69c080, "\x55\x8b\xec\x8b\x55\x0c\x85\xd2", 8) || memcmp((void *)0x652030, "\x51\x68\x00\x20\x00\x00\x68\x0c\xdf\xf6\x01", 11)) {
		FILE *f = fopen("lab_trace.txt", "w");
		if (f) { fprintf(f, "E\tthis is not the Steam program that player.c knows\n"); fclose(f); }
		return;
	}
	picture_ms = setting("BF2_LAB_PICTURE_MS", 0);
	picture_w = (int)setting("BF2_LAB_PICTURE_W", 640);
	picture_h = (int)setting("BF2_LAB_PICTURE_H", 360);
	CreateDirectoryA("lab_pictures", NULL);
	trace = fopen("lab_trace.txt", "w");
	real_setup = swap((void **)(0x797178 + 8), my_setup);
	real_input = (input_t)import("DINPUT8.dll", "DirectInput8Create", my_input);
}

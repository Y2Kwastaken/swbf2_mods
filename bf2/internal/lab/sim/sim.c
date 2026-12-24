/* sim.c: the dsound.dll of a copy of the game that plays matches faster than real time (bf2 lab sim). Never for the installed game.
 *
 * The program (BattlefrontII.exe) keeps time with QueryPerformanceCounter, GetTickCount, timeGetTime and Sleep. Those four are replaced in its import
 * table by a clock that moves one step per picture shown, so a match runs as fast as the processor can work it out, while every step of the
 * match is as long as always. Nothing is drawn, and there is no sound.
 *
 * BF2_SIM_STEP   milliseconds of the game's time per picture (33.3)
 * BF2_SIM_SPEED  at most this many times as fast as real time (0: no limit)
 * BF2_SIM_DRAW   1: draw all the same
 */
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <stdlib.h>

static LONGLONG real_hz, real_start;
static volatile LONGLONG now_us;          /* the game's clock */
static double step_us = 33333, speed;
static int drawing;
static DWORD main_thread;
static volatile LONGLONG last_frame_real; /* microseconds */
static CRITICAL_SECTION lock;

static LONGLONG real_us(void)
{
	LARGE_INTEGER n;
	QueryPerformanceCounter(&n);
	return (LONGLONG)((double)(n.QuadPart - real_start) * 1e6 / (double)real_hz);
}

/* Each question moves the clock a little, so that a loop that waits for a time ends. When no picture came for a quarter of a second (loading), it
 * goes on with real time. */
static LONGLONG clock_us(void)
{
	LONGLONG r = real_us(), v;
	EnterCriticalSection(&lock);
	now_us += 2;
	if (r - last_frame_real > 250000) { now_us += r - last_frame_real - 250000; last_frame_real = r - 250000; }
	v = now_us;
	LeaveCriticalSection(&lock);
	return v + 100000000;
}

static BOOL WINAPI sim_counter(LARGE_INTEGER *n) { n->QuadPart = clock_us() * 10; return TRUE; }
static BOOL WINAPI sim_frequency(LARGE_INTEGER *n) { n->QuadPart = 10000000; return TRUE; }
static DWORD WINAPI sim_ticks(void) { return (DWORD)(clock_us() / 1000); }
static void WINAPI sim_sleep(DWORD ms)
{
	if (GetCurrentThreadId() != main_thread || ms == INFINITE) { Sleep(ms); return; }
	EnterCriticalSection(&lock);
	now_us += (LONGLONG)ms * 1000;
	LeaveCriticalSection(&lock);
	SwitchToThread();
}

static void frame(void)
{
	static LONGLONG began = -1, sim;
	LONGLONG r = real_us();
	EnterCriticalSection(&lock);
	now_us += (LONGLONG)step_us;
	last_frame_real = r;
	LeaveCriticalSection(&lock);
	if (speed > 0) {
		if (began < 0) began = r;
		sim += (LONGLONG)step_us;
		LONGLONG ahead = (LONGLONG)((double)sim / speed) - (r - began);
		if (ahead > 2000) Sleep((DWORD)(ahead / 1000));
		else if (ahead < -1000000) { began = r; sim = 0; } /* (it was loading: do not catch up) */
	}
}

/* ---- Direct3D: the methods that draw do nothing */
typedef HRESULT (WINAPI *present_t)(void *, const void *, const void *, void *, const void *);
static present_t real_present;
static HRESULT WINAPI no_draw3(void *d, DWORD a, UINT b, UINT c) { return 0; }
static HRESULT WINAPI no_draw4(void *d, DWORD a, UINT b, const void *c, UINT e) { return 0; }
static HRESULT WINAPI no_indexed(void *d, DWORD a, INT b, UINT c, UINT e, UINT f, UINT g) { return 0; }
static HRESULT WINAPI no_indexed_up(void *d, DWORD a, UINT b, UINT c, UINT e, const void *f, DWORD g, const void *h, UINT i) { return 0; }
static HRESULT WINAPI no_clear(void *d, DWORD a, const void *b, DWORD c, DWORD e, float f, DWORD g) { return 0; }
static HRESULT WINAPI sim_present(void *d, const void *a, const void *b, void *c, const void *e)
{
	static unsigned n;
	HRESULT h = 0;
	if (drawing || n++ % 60 == 0) h = real_present(d, a, b, c, e); /* (now and then, so that the driver lets go of old buffers) */
	frame();
	return h;
}

static void *swap(void **where, void *with)
{
	DWORD was;
	void *old = *where;
	VirtualProtect(where, sizeof *where, PAGE_EXECUTE_READWRITE, &was);
	*where = with;
	VirtualProtect(where, sizeof *where, was, &was);
	return old;
}

typedef HRESULT (WINAPI *device_t)(void *, UINT, DWORD, HWND, DWORD, DWORD *, void **);
static device_t real_device;
static HRESULT WINAPI sim_device(void *d3d, UINT a, DWORD t, HWND w, DWORD f, DWORD *p, void **out)
{
	p[13] = 0x80000000; /* PresentationInterval: do not wait for the screen */
	HRESULT h = real_device(d3d, a, t, w, f, p, out);
	if (h >= 0 && !real_present) {
		void **v = *(void ***)*out;
		real_present = (present_t)swap(&v[17], sim_present);
		if (!drawing) {
			swap(&v[43], no_clear);
			swap(&v[81], no_draw3);
			swap(&v[82], no_indexed);
			swap(&v[83], no_draw4);
			swap(&v[84], no_indexed_up);
		}
	}
	return h;
}

static void *(WINAPI *real_create9)(UINT);
static void *WINAPI sim_create9(UINT version)
{
	void *d = real_create9(version);
	if (d && !real_device) real_device = (device_t)swap(&(*(void ***)d)[16], sim_device);
	return d;
}

/* ---- the import table of the program */
static void *import(const char *dll, const char *name, void *with)
{
	BYTE *base = (BYTE *)GetModuleHandleA(NULL);
	IMAGE_NT_HEADERS *nt = (IMAGE_NT_HEADERS *)(base + ((IMAGE_DOS_HEADER *)base)->e_lfanew);
	IMAGE_IMPORT_DESCRIPTOR *d = (void *)(base + nt->OptionalHeader.DataDirectory[1].VirtualAddress);
	for (; d->Name; d++) {
		if (lstrcmpiA((char *)base + d->Name, dll)) continue;
		IMAGE_THUNK_DATA *n = (void *)(base + d->OriginalFirstThunk), *f = (void *)(base + d->FirstThunk);
		for (; n->u1.AddressOfData; n++, f++)
			if (!(n->u1.Ordinal & IMAGE_ORDINAL_FLAG) && !lstrcmpA((char *)((IMAGE_IMPORT_BY_NAME *)(base + n->u1.AddressOfData))->Name, name))
				return swap((void **)&f->u1.Function, with);
	}
	return NULL;
}

/* ---- dsound: there is no sound card */
#define NODRIVER ((HRESULT)0x88780078)
HRESULT WINAPI DirectSoundCreate(const GUID *g, void **p, void *u) { return NODRIVER; }
HRESULT WINAPI DirectSoundCreate8(const GUID *g, void **p, void *u) { return NODRIVER; }
HRESULT WINAPI DirectSoundCaptureCreate(const GUID *g, void **p, void *u) { return NODRIVER; }
HRESULT WINAPI DirectSoundCaptureCreate8(const GUID *g, void **p, void *u) { return NODRIVER; }
HRESULT WINAPI DirectSoundEnumerateA(void *cb, void *c) { return 0; }
HRESULT WINAPI DirectSoundEnumerateW(void *cb, void *c) { return 0; }
HRESULT WINAPI DirectSoundCaptureEnumerateA(void *cb, void *c) { return 0; }
HRESULT WINAPI DirectSoundCaptureEnumerateW(void *cb, void *c) { return 0; }
HRESULT WINAPI GetDeviceID(const GUID *s, GUID *d) { return NODRIVER; }

static double setting(const char *name, double otherwise)
{
	char b[32];
	DWORD n = GetEnvironmentVariableA(name, b, sizeof b);
	return n && n < sizeof b ? atof(b) : otherwise;
}

BOOL WINAPI DllMain(HINSTANCE inst, DWORD reason, LPVOID reserved)
{
	LARGE_INTEGER n;
	if (reason != DLL_PROCESS_ATTACH) return TRUE;
	DisableThreadLibraryCalls(inst);
	InitializeCriticalSection(&lock);
	main_thread = GetCurrentThreadId();
	QueryPerformanceFrequency(&n); real_hz = n.QuadPart;
	QueryPerformanceCounter(&n); real_start = n.QuadPart;
	step_us = setting("BF2_SIM_STEP", 33.333) * 1000;
	speed = setting("BF2_SIM_SPEED", 0);
	drawing = setting("BF2_SIM_DRAW", 0) != 0;
	import("KERNEL32.dll", "QueryPerformanceCounter", sim_counter);
	import("KERNEL32.dll", "QueryPerformanceFrequency", sim_frequency);
	import("KERNEL32.dll", "GetTickCount", sim_ticks);
	import("KERNEL32.dll", "Sleep", sim_sleep);
	import("WINMM.dll", "timeGetTime", sim_ticks);
	real_create9 = import("d3d9.dll", "Direct3DCreate9", sim_create9);
	return TRUE;
}

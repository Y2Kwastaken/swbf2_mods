/* sound.c: a sound card without a card. It plays on the game's clock, and writes what would be heard to a file. (BF2_LAB_SOUND=1; else the game finds
 * no sound card, which is faster.)
 *
 * The game mixes its effects itself. It keeps about eight 16 bit buffers that play round and round: all effects are in the one of 48000 Hz, music, ambience and
 * voices have their own. A thread of the game looks how far each has played, about every 25 ms, and fills just that part again, for one whole round
 * later. Here that thread gets its turn once for each picture, and the part it filled is written down at once instead of a round later, so
 * the file has each sound at the picture where it began.
 *
 * lab_sound.raw: 48000 Hz, 16 bit, four channels: effects left and right, everything left and right.
 */
#define COBJMACROS
#define INITGUID
#include "lab.h"
#include <mmsystem.h>
#define DirectSoundCreate other1
#define DirectSoundCreate8 other2
#define DirectSoundCaptureCreate other3
#define DirectSoundCaptureCreate8 other4
#define DirectSoundEnumerateA other5
#define DirectSoundEnumerateW other6
#define DirectSoundCaptureEnumerateA other7
#define DirectSoundCaptureEnumerateW other8
#define GetDeviceID other9
#include <dsound.h>
#undef DirectSoundCreate
#undef DirectSoundCreate8
#undef DirectSoundCaptureCreate
#undef DirectSoundCaptureCreate8
#undef DirectSoundEnumerateA
#undef DirectSoundEnumerateW
#undef DirectSoundCaptureEnumerateA
#undef DirectSoundCaptureEnumerateW
#undef GetDeviceID
#include <math.h>

#define RATE 48000
#define NODRIVER ((HRESULT)0x88780078)

static int on;
static FILE *file;
static CRITICAL_SECTION lock;
static HANDLE go, done;
static volatile DWORD thread; /* the game's thread for sound */

/* One buffer, with its three interfaces: a pointer to one is a pointer to its place in here. */
typedef struct buffer {
	const void *sound, *space, *listener;
	LONG ref, volume;
	DWORD flags, bytes, rate, playing, loops;
	double at;       /* the frame that plays now */
	double heard;    /* up to here it is in the file */
	WAVEFORMATEX format;
	BYTE *memory;
	struct buffer *next;
} buffer;
#define OF(p, n) ((buffer *)((char *)(p) - sizeof(void *) * (n)))
static buffer *all;

static double frames(buffer *b) { return b->bytes / b->format.nBlockAlign; }
static DWORD position(buffer *b) { return (DWORD)b->at * b->format.nBlockAlign; }

/* ---- IUnknown of all three */
static HRESULT query(buffer *b, const GUID *g, void **out)
{
	int n = IsEqualGUID(g, &IID_IDirectSoundBuffer) || IsEqualGUID(g, &IID_IDirectSoundBuffer8) || IsEqualGUID(g, &IID_IUnknown) ? 0
		: IsEqualGUID(g, &IID_IDirectSound3DBuffer) ? 1 : IsEqualGUID(g, &IID_IDirectSound3DListener) ? 2 : -1;
	*out = NULL;
	if (n < 0) return E_NOINTERFACE;
	InterlockedIncrement(&b->ref);
	*out = (char *)b + sizeof(void *) * n;
	return 0;
}
static ULONG release(buffer *b)
{
	LONG left = InterlockedDecrement(&b->ref);
	if (left) return left;
	EnterCriticalSection(&lock);
	for (buffer **p = &all; *p; p = &(*p)->next) if (*p == b) { *p = b->next; break; }
	LeaveCriticalSection(&lock);
	free(b->memory);
	free(b);
	return 0;
}
#define UNKNOWN(name, n) \
	static HRESULT WINAPI name##_query(void *p, const GUID *g, void **out) { return query(OF(p, n), g, out); } \
	static ULONG WINAPI name##_add(void *p) { return InterlockedIncrement(&OF(p, n)->ref); } \
	static ULONG WINAPI name##_release(void *p) { return release(OF(p, n)); }
UNKNOWN(sound, 0)
UNKNOWN(space, 1)
UNKNOWN(listener, 2)

/* ---- methods that do nothing, by the number of their arguments */
static HRESULT WINAPI nothing1(void *p) { return 0; }
static HRESULT WINAPI nothing2(void *p, DWORD a) { return 0; }
static HRESULT WINAPI nothing3(void *p, DWORD a, DWORD b) { return 0; }
static HRESULT WINAPI nothing4(void *p, DWORD a, DWORD b, DWORD c) { return 0; }
static HRESULT WINAPI nothing5(void *p, DWORD a, DWORD b, DWORD c, DWORD d) { return 0; }
static HRESULT WINAPI nothing8(void *p, DWORD a, DWORD b, DWORD c, DWORD d, DWORD e, DWORD f, DWORD g) { return 0; }

/* ---- IDirectSoundBuffer8 */
#define B ((buffer *)p)
static HRESULT WINAPI get_caps(void *p, DSBCAPS *c)
{
	c->dwFlags = B->flags | DSBCAPS_LOCSOFTWARE;
	c->dwBufferBytes = B->bytes;
	c->dwUnlockTransferRate = c->dwPlayCpuOverhead = 0;
	return 0;
}
static HRESULT WINAPI get_position(void *p, DWORD *play, DWORD *write)
{
	if (GetCurrentThreadId() != thread && GetCurrentThreadId() != main_thread) thread = GetCurrentThreadId();
	EnterCriticalSection(&lock);
	if (play) *play = position(B);
	if (write) *write = position(B);
	LeaveCriticalSection(&lock);
	return 0;
}
static HRESULT WINAPI get_format(void *p, WAVEFORMATEX *f, DWORD n, DWORD *size)
{
	if (f) memcpy(f, &B->format, n < sizeof B->format ? n : sizeof B->format);
	if (size) *size = sizeof B->format;
	return 0;
}
static HRESULT WINAPI get_volume(void *p, LONG *v) { *v = B->volume; return 0; }
static HRESULT WINAPI get_pan(void *p, LONG *v) { *v = 0; return 0; }
static HRESULT WINAPI get_rate(void *p, DWORD *v) { *v = B->rate; return 0; }
static HRESULT WINAPI get_status(void *p, DWORD *s) { *s = B->playing ? DSBSTATUS_PLAYING | (B->loops ? DSBSTATUS_LOOPING : 0) : 0; return 0; }
static HRESULT WINAPI lock_part(void *p, DWORD from, DWORD n, void **a, DWORD *an, void **b, DWORD *bn, DWORD flags)
{
	if (flags & DSBLOCK_ENTIREBUFFER) n = B->bytes;
	if (flags & DSBLOCK_FROMWRITECURSOR) from = position(B);
	if (from >= B->bytes || n > B->bytes) return DSERR_INVALIDPARAM;
	DWORD first = n < B->bytes - from ? n : B->bytes - from;
	*a = B->memory + from;
	*an = first;
	if (b) *b = n > first ? B->memory : NULL;
	if (bn) *bn = n - first;
	return 0;
}
static HRESULT WINAPI play(void *p, DWORD a, DWORD priority, DWORD flags) { B->loops = flags & 1; B->playing = 1; return 0; }
static HRESULT WINAPI stop(void *p) { B->playing = 0; return 0; }
static HRESULT WINAPI set_position(void *p, DWORD v)
{
	EnterCriticalSection(&lock);
	B->at = B->heard = v % B->bytes / B->format.nBlockAlign;
	LeaveCriticalSection(&lock);
	return 0;
}
static HRESULT WINAPI set_format(void *p, const WAVEFORMATEX *f) { B->format = *f; return 0; }
static HRESULT WINAPI set_volume(void *p, LONG v) { B->volume = v; return 0; }
static HRESULT WINAPI set_rate(void *p, DWORD v) { B->rate = v ? v : B->format.nSamplesPerSec; return 0; }
#undef B
static const void *sound_methods[] = { sound_query, sound_add, sound_release, get_caps, get_position, get_format, get_volume, get_pan, get_rate, get_status, nothing3, lock_part,
	play, set_position, set_format, set_volume, nothing2, set_rate, stop, nothing5, nothing1, nothing4, nothing4, nothing5 };
/* IDirectSound3DBuffer: the game only uses SetAllParameters, for a voice right in front of the player */
static HRESULT WINAPI get_space(void *p, DS3DBUFFER *q) { DWORD n = q->dwSize; ZeroMemory(q, n < sizeof *q ? n : sizeof *q); q->dwSize = n; q->flMinDistance = 1; q->flMaxDistance = 1e9f; return 0; }
static const void *space_methods[] = { space_query, space_add, space_release, get_space, nothing3, nothing2, nothing2, nothing2, nothing2, nothing2, nothing2, nothing2, nothing3, nothing4,
	nothing5, nothing3, nothing3, nothing3, nothing3, nothing5, nothing5 };
static HRESULT WINAPI get_listener(void *p, DS3DLISTENER *q)
{
	DWORD n = q->dwSize;
	ZeroMemory(q, n < sizeof *q ? n : sizeof *q);
	q->dwSize = n;
	q->vOrientFront.z = q->vOrientTop.y = q->flDistanceFactor = q->flRolloffFactor = q->flDopplerFactor = 1;
	return 0;
}
static HRESULT WINAPI get_factor(void *p, float *v) { *v = 1; return 0; }
static const void *listener_methods[] = { listener_query, listener_add, listener_release, get_listener, get_factor, get_factor, nothing3, nothing2, get_factor, nothing2, nothing3,
	nothing3, nothing3, nothing8, nothing5, nothing3, nothing5, nothing1 };

/* ---- IDirectSound8 */
static buffer *make(const DSBUFFERDESC *q)
{
	static const WAVEFORMATEX plain = { 1, 2, 44100, 176400, 4, 16, 0 };
	buffer *b = calloc(1, sizeof *b);
	b->sound = sound_methods;
	b->space = space_methods;
	b->listener = listener_methods;
	b->ref = 1;
	b->flags = q->dwFlags;
	b->bytes = q->dwBufferBytes ? q->dwBufferBytes : 35280;
	b->format = q->lpwfxFormat ? *q->lpwfxFormat : plain;
	b->rate = b->format.nSamplesPerSec;
	b->memory = calloc(1, b->bytes + 64);
	EnterCriticalSection(&lock);
	b->next = all;
	all = b;
	LeaveCriticalSection(&lock);
	return b;
}
static HRESULT WINAPI card_query(void *p, const GUID *g, void **out)
{
	*out = IsEqualGUID(g, &IID_IDirectSound) || IsEqualGUID(g, &IID_IDirectSound8) || IsEqualGUID(g, &IID_IUnknown) ? p : NULL;
	return *out ? 0 : E_NOINTERFACE;
}
static ULONG WINAPI card_ref(void *p) { return 1; }
static HRESULT WINAPI card_make(void *p, const DSBUFFERDESC *q, void **out, void *outer) { *out = make(q); return 0; }
static HRESULT WINAPI card_caps(void *p, DSCAPS *c)
{
	DWORD n = c->dwSize;
	ZeroMemory(c, n);
	c->dwSize = n;
	c->dwFlags = DSCAPS_PRIMARYSTEREO | DSCAPS_PRIMARY16BIT | DSCAPS_PRIMARYMONO | DSCAPS_PRIMARY8BIT | DSCAPS_SECONDARYSTEREO | DSCAPS_SECONDARYMONO | DSCAPS_SECONDARY16BIT | DSCAPS_SECONDARY8BIT
		| DSCAPS_CONTINUOUSRATE;
	c->dwMinSecondarySampleRate = 100;
	c->dwMaxSecondarySampleRate = 200000;
	c->dwPrimaryBuffers = 1;
	c->dwMaxHwMixingAllBuffers = 1; /* (0 makes the game's buffers five times as long) */
	return 0;
}
static HRESULT WINAPI card_copy(void *p, buffer *from, void **out)
{
	DSBUFFERDESC q = { sizeof q, from->flags, from->bytes, 0, &from->format };
	buffer *b = make(&q);
	memcpy(b->memory, from->memory, b->bytes);
	*out = b;
	return 0;
}
static HRESULT WINAPI card_speakers(void *p, DWORD *v) { *v = DSSPEAKER_STEREO; return 0; }
static HRESULT WINAPI card_certified(void *p, DWORD *v) { *v = 0; return 0; }
static const void *card_methods[] = { card_query, card_ref, card_ref, card_make, card_caps, card_copy, nothing3, nothing1, card_speakers, nothing2, nothing2, card_certified };
static const void **card = card_methods;
static const GUID card_name = { 0x6c616221, 1, 2, { 1, 2, 3, 4, 5, 6, 7, 8 } };

HRESULT WINAPI DirectSoundCreate(const GUID *g, void **p, void *u) { if (!on) return NODRIVER; *p = &card; return 0; }
HRESULT WINAPI DirectSoundCreate8(const GUID *g, void **p, void *u) { return DirectSoundCreate(g, p, u); }
HRESULT WINAPI DirectSoundCaptureCreate(const GUID *g, void **p, void *u) { return NODRIVER; }
HRESULT WINAPI DirectSoundCaptureCreate8(const GUID *g, void **p, void *u) { return NODRIVER; }
HRESULT WINAPI DirectSoundEnumerateA(LPDSENUMCALLBACKA f, void *c) { if (on && f(NULL, "Primary", "", c)) f((GUID *)&card_name, "Lab", "lab", c); return 0; }
HRESULT WINAPI DirectSoundEnumerateW(LPDSENUMCALLBACKW f, void *c) { if (on && f(NULL, L"Primary", L"", c)) f((GUID *)&card_name, L"Lab", L"lab", c); return 0; }
HRESULT WINAPI DirectSoundCaptureEnumerateA(void *f, void *c) { return 0; }
HRESULT WINAPI DirectSoundCaptureEnumerateW(void *f, void *c) { return 0; }
HRESULT WINAPI GetDeviceID(const GUID *s, GUID *d) { if (!on) return NODRIVER; *d = card_name; return 0; }

/* ---- the clock's side */
static short clip(double v) { return (short)(v > 32767 ? 32767 : v < -32768 ? -32768 : v); }

/* writes down what the game put in since the last picture, and moves on by one picture */
void sound_frame(double ms, int record)
{
	static double rest;
	static float effects[2 * RATE], others[2 * RATE];
	static short out[4 * RATE];
	int n;
	if (!on) return;
	rest += ms * RATE / 1000;
	n = (int)rest;
	rest -= n;
	if (n > RATE) n = RATE;
	EnterCriticalSection(&lock);
	ZeroMemory(effects, 2 * n * sizeof *effects);
	ZeroMemory(others, 2 * n * sizeof *others);
	for (buffer *b = all; b; b = b->next) {
		double length = frames(b), part = b->at - b->heard;
		int two = b->format.nChannels == 2;
		if (!b->playing || (b->flags & DSBCAPS_PRIMARYBUFFER) || b->format.wBitsPerSample != 16 || length < 1) continue;
		if (part < 0) part += length;
		if (record && part > 0 && b->volume > -10000) {
			double loud = pow(10, b->volume / 2000.0);
			float *to = b->format.nSamplesPerSec == RATE && two ? effects : others;
			for (int i = 0; i < n; i++) {
				short *s = (short *)b->memory + (DWORD)fmod(b->heard + part * i / n, length) * b->format.nChannels;
				to[2 * i] += (float)(s[0] * loud);
				to[2 * i + 1] += (float)(s[two] * loud);
			}
		}
		b->heard = b->at;
		b->at += ms * b->rate / 1000;
		if (b->at >= length) {
			if (b->loops) b->at = fmod(b->at, length);
			else { b->at = b->heard = 0; b->playing = 0; }
		}
	}
	LeaveCriticalSection(&lock);
	if (record) {
		if (!file) file = fopen("lab_sound.raw", "wb");
		for (int i = 0; i < 2 * n; i += 2) {
			out[2 * i] = clip(effects[i]);
			out[2 * i + 1] = clip(effects[i + 1]);
			out[2 * i + 2] = clip(effects[i] + others[i]);
			out[2 * i + 3] = clip(effects[i + 1] + others[i + 1]);
		}
		if (file) fwrite(out, 8, n, file);
	}
	if (thread) { ResetEvent(done); SetEvent(go); WaitForSingleObject(done, 200); }
}
void sound_flush(void) { if (file) fflush(file); }

/* The game's sound thread wants to sleep: until the next picture then. */
int sound_sleep(void)
{
	if (!on || GetCurrentThreadId() != thread) return 0;
	SetEvent(done);
	WaitForSingleObject(go, 100);
	return 1;
}

void sound_start(void)
{
	on = setting("BF2_LAB_SOUND", 0) != 0;
	InitializeCriticalSection(&lock);
	go = CreateEventA(NULL, FALSE, FALSE, NULL);
	done = CreateEventA(NULL, FALSE, FALSE, NULL);
}

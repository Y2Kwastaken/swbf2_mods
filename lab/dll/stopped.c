/* Where the game is when it hangs or crashes: lab_stopped.txt, in the words of netfix's log, so that `lab where` reads both.
 * A freeze is written after 8 seconds without a picture, 4 times: the same address each time is a wait, others are a loop. */
#include "lab.h"

#define WORDS 2048
static HANDLE thread;
static volatile LONG frames;
static CRITICAL_SECTION one;

void stopped_frame(void) { frames++; }

static void say(const char *what, const CONTEXT *c, const DWORD *stack, SIZE_T n)
{
	EnterCriticalSection(&one);
	FILE *f = fopen("lab_stopped.txt", "a");
	if (f) {
		fprintf(f, "%s at %x  eax %x ebx %x ecx %x edx %x esi %x edi %x\n  stack:", what, (unsigned)c->Eip, (unsigned)c->Eax, (unsigned)c->Ebx,
			(unsigned)c->Ecx, (unsigned)c->Edx, (unsigned)c->Esi, (unsigned)c->Edi);
		/* a caller is an address right after a call: e8 and four bytes, or ff and one to five */
		for (SIZE_T i = 0, found = 0; i < n && found < 40; i++) {
			DWORD a = stack[i];
			if (a < 0x401010 || a >= 0x76b000) continue;
			const BYTE *p = (const BYTE *)a;
			if (p[-5] != 0xe8 && p[-6] != 0xff && p[-3] != 0xff && p[-2] != 0xff) continue;
			fprintf(f, " %x", (unsigned)a);
			found++;
		}
		fprintf(f, "\n");
		fclose(f);
	}
	LeaveCriticalSection(&one);
}

static SIZE_T copy(DWORD esp, DWORD *to)
{
	SIZE_T got = 0;
	for (int n = WORDS; n > 16 && !ReadProcessMemory(GetCurrentProcess(), (void *)esp, to, n * 4, &got); n /= 2) {}
	return got / 4;
}

static DWORD WINAPI watch(void *unused)
{
	static DWORD stack[WORDS];
	LONG last = 0;
	int still = 0;
	for (;;) {
		Sleep(500);
		if (frames != last || !frames) {
			if (still >= 16) DeleteFileA("lab_stopped.txt"); /* (it was only loading) */
			last = frames;
			still = 0;
			continue;
		}
		if (++still < 16 || still > 19) continue;
		CONTEXT c = { .ContextFlags = CONTEXT_INTEGER | CONTEXT_CONTROL };
		SIZE_T n = 0;
		if (SuspendThread(thread) == (DWORD)-1) continue;
		BOOL ok = GetThreadContext(thread, &c);
		if (ok) n = copy(c.Esp, stack);
		ResumeThread(thread);
		if (ok) say("FREEZE: it is", &c, stack, n);
	}
}

static LONG CALLBACK crashed(EXCEPTION_POINTERS *e)
{
	static DWORD stack[WORDS];
	static LONG count;
	if (e->ExceptionRecord->ExceptionCode != EXCEPTION_ACCESS_VIOLATION || GetCurrentThreadId() != main_thread || ++count > 5) return EXCEPTION_CONTINUE_SEARCH;
	say("CRASH?", e->ContextRecord, stack, copy(e->ContextRecord->Esp, stack));
	return EXCEPTION_CONTINUE_SEARCH;
}

void stopped_start(void)
{
	InitializeCriticalSection(&one);
	DeleteFileA("lab_stopped.txt");
	DuplicateHandle(GetCurrentProcess(), GetCurrentThread(), GetCurrentProcess(), &thread, 0, FALSE, DUPLICATE_SAME_ACCESS);
	AddVectoredExceptionHandler(0, crashed);
	CloseHandle(CreateThread(NULL, 0, watch, NULL, 0, NULL));
}

/* Checks the freeze and crash log without the game: this "game" beats, hangs in a loop, goes on, and crashes. See freeze.sh. */
#define IN_NET_GAME() 1
#define LOADING() 0
#define DllMain unused_main
#include "../src/netfix.c"
__attribute__((noinline)) static void hang(DWORD ms) { DWORD t = GetTickCount(); while (GetTickCount() - t < ms) ; }
int main(void)
{
	int i;
	InitializeCriticalSection(&g_logcs);
	open_log(GetModuleHandleA(NULL));
	start_watch();
	for (i = 0; i < 20; i++) { alive(); Sleep(50); }
	log_line("test: hang is at %x", (unsigned)(uintptr_t)hang);
	hang(14500);
	for (i = 0; i < 30; i++) { alive(); Sleep(50); }
	log_line("test: crash");
	*(volatile int *)0x44 = 1;
	return 0;
}

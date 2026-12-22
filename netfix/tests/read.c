/* Checks the read loop without the game: five packets are queued and the third cannot be read. The loop is the game's without its limit
   (as this DLL makes it). See read.sh. */
#define DllMain unused_main
#include "../src/netfix.c"
static int queue[] = { 10, 20, 30, 40, 50 }, first, reads;
static unsigned char __fastcall f_avail(void *s, void *e, uint32_t *size, uint32_t ch) { *size = first < 5 ? queue[first] : 0; return first < 5; }
static unsigned char __fastcall f_read(void *s, void *e, void *d, uint32_t n, uint32_t *size, uint32_t *id, uint32_t ch)
{
	reads++;
	if (queue[first] == 30) return 0;
	*size = queue[first++]; id[0] = 7; id[1] = 0;
	return 1;
}
static void __fastcall f_pop(void *s, void *e, uint32_t ch) { first++; }
int main(void)
{
	static void *table[8]; void *self = table; void **object = &self;
	char data[2048]; uint32_t size, id[2]; int good = 0, turns = 0;
	InitializeCriticalSection(&g_logcs);
	open_log(GetModuleHandleA(NULL));
	g_vt[0].vtable = table; g_vt[0].avail = f_avail; g_vt[0].read = f_read; g_vt[0].pop = f_pop; g_nvt = 1;
	while (f_avail(object, NULL, &size, 0) && turns++ < 1000) good += my_read(object, NULL, data, sizeof data, &size, id, 0);
	log_line("test: %d turns, %d read, %d left", turns, good, 5 - first);
	return !(turns == 5 && good == 4 && first == 5);
}

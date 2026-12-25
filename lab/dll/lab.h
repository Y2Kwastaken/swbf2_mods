#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

double setting(const char *name, double otherwise);
void *swap(void **where, void *with);
void *import(const char *dll, const char *name, void *with);
LONGLONG game_us(void); /* the game's clock, without moving it */

extern DWORD main_thread;

void player_start(void);                         /* player.c: hooks the keys and the mouse */
void player_frame(void *device, double step_ms); /* after each picture */
int player_records(void);                        /* from the first step on */

void sound_start(void); /* sound.c */
void sound_frame(double ms, int record);
int sound_sleep(void);
void sound_flush(void);

void stopped_start(void); /* stopped.c: where the game is when it hangs or crashes */
void stopped_frame(void);

void missing_report(void);
void missing_start(void); /* missing.c: names that are not found */

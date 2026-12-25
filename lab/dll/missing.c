/* missing.c: which names the game looks for and does not find. BF2_LAB_MISSING=1.
 *
 * Textures, models, effects, classes and more are found by the number of their name, all with one function (0x726e00, PblHashTableCode::_Find in the public
 * decomp), each kind in a table of its own. Another one (0x726e50, PblHash) makes the numbers from names. Both are replaced by the same thing in C, which
 * also remembers. Sounds have a lookup of their own (GameSound::SetID, 0x5382a0); one that is not found stays silent without a word.
 *
 * The game also asks for a thing right before it loads it, so what counts is what is still not there at the end: missing_report writes that to
 * lab_missing.txt: the kind, who asked (an address in the program), the number, the name if it is known.
 */
#include "lab.h"

#define NAMES (1 << 18)
static struct { DWORD id; const char *name; } *names;
static struct { int kind; DWORD id, from; } *seen;
static CRITICAL_SECTION writing;

static void learn(DWORD id, const char *s)
{
	DWORD i = id & (NAMES - 1);
	if (!id || !s[0]) return;
	while (names[i].id && names[i].id != id) i = (i + 1) & (NAMES - 1);
	if (names[i].id) return;
	EnterCriticalSection(&writing);
	if (!names[i].id) { names[i].name = _strdup(s); names[i].id = id; }
	LeaveCriticalSection(&writing);
}
static const char *name(DWORD id)
{
	DWORD i = id & (NAMES - 1);
	while (names[i].id && names[i].id != id) i = (i + 1) & (NAMES - 1);
	return names[i].id ? names[i].name : "?";
}
/* the kinds that matter, and their tables */
static const struct { DWORD table; const char *kind; } kinds[] = {
	{ 0x8eed8c, "texture" }, { 0x1ec1234, "model" }, { 0x93ebdc, "mesh" }, { 0x1ebd144, "effect" }, { 0x1eb9454, "combo" },
	{ 0x1ebbccc, "hologram" }, { 0x1ebbe8c, "light" }, { 0, "sound" },
};
#define KINDS (sizeof kinds / sizeof *kinds)
#define SOUND ((int)KINDS - 1)
static int sizes[KINDS];

static void missing(int kind, DWORD id, DWORD from)
{
	static void *match;
	DWORD i = (kind * 31 ^ id) & (NAMES - 1);
	EnterCriticalSection(&writing);
	if (match != *(void **)0x1e579a0) { match = *(void **)0x1e579a0; ZeroMemory(seen, NAMES * sizeof *seen); } /* (a new match, or the menus) */
	while (seen[i].id && (seen[i].id != id || seen[i].kind != kind)) i = (i + 1) & (NAMES - 1);
	seen[i].id = id; seen[i].kind = kind; seen[i].from = from;
	LeaveCriticalSection(&writing);
}

static void *look(DWORD *table, int size, DWORD id)
{
	int half = size >> 1;
	DWORD *p = table + ((half - 1) & id);
	if (id) {
		while (*p != id && *p) {
			if (p <= table) p += half;
			p--;
		}
		if (*p) return (void *)p[half];
	}
	return NULL;
}
static void *__cdecl find(DWORD *table, int size, DWORD id)
{
	void *found = look(table, size, id);
	if (!found && id)
		for (int k = 0; k < SOUND; k++)
			if (kinds[k].table == (DWORD)table) { missing(k, id, (DWORD)__builtin_return_address(0)); sizes[k] = size; break; }
	return found;
}

static const void *(__cdecl *sound)(DWORD) = (void *)0x739d90, *(__cdecl *layered)(DWORD) = (void *)0x738da0, *(__cdecl *stream)(DWORD) = (void *)0x736a90;
struct game_sound { const void *properties; BYTE type; };
static const void *find_sound(DWORD id, BYTE *type)
{
	const void *p;
	if ((p = sound(id))) *type = 1;
	else if ((p = layered(id))) *type = 2;
	else if ((p = stream(id))) *type = 3;
	else *type = 0;
	return p;
}
static void __thiscall set_sound(struct game_sound *self, DWORD id, DWORD a, DWORD b)
{
	self->properties = NULL;
	if (!id) return;
	self->properties = find_sound(id, &self->type);
	if (!self->type) missing(SOUND, id, (DWORD)__builtin_return_address(0));
}

void missing_report(void)
{
	FILE *out;
	if (!seen || !(out = fopen("lab_missing.txt", "w"))) return;
	EnterCriticalSection(&writing);
	for (int i = 0; i < NAMES; i++) {
		BYTE type;
		int k = seen[i].kind;
		if (!seen[i].id || (k == SOUND ? find_sound(seen[i].id, &type) : look((DWORD *)kinds[k].table, sizes[k], seen[i].id))) continue;
		fprintf(out, "%s\t%lx\t%08lx\t%s\n", kinds[k].kind, seen[i].from, seen[i].id, name(seen[i].id));
	}
	LeaveCriticalSection(&writing);
	fclose(out);
}
static DWORD __cdecl number(const char *s)
{
	DWORD h = 0x811c9dc5;
	if (!s || !*s) return 0;
	for (const char *p = s; *p; p++) h = (h ^ (DWORD)((signed char)*p | 0x20)) * 0x01000193;
	learn(h, s);
	return h;
}

static void jump(BYTE *at, void *to)
{
	DWORD was;
	VirtualProtect(at, 5, PAGE_EXECUTE_READWRITE, &was);
	at[0] = 0xe9;
	*(DWORD *)(at + 1) = (BYTE *)to - at - 5;
	VirtualProtect(at, 5, was, &was);
}

void missing_start(void)
{
	if (IsBadReadPtr((void *)0x726e00, 16) || memcmp((void *)0x726e00, "\x55\x8b\xec\x8b\x55\x0c\xd1\xfa", 8)) return; /* (not the Steam program) */
	names = calloc(NAMES, sizeof *names);
	seen = calloc(NAMES, sizeof *seen);
	if (!names || !seen) return;
	InitializeCriticalSection(&writing);
	jump((BYTE *)0x726e00, find);
	jump((BYTE *)0x726e50, number);
	jump((BYTE *)0x5382a0, set_sound);
}

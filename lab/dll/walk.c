/* walk.c: every bot is a walker, and together they feel out where a soldier can go on a map.
 *
 * lab_seed(x, y, z, kind) gives a place to begin at, then lab_walk(size, most) starts, lab_busy() says when it is over. A walker is put on a known place, runs to the
 * middle of the next square (size meters away) and is looked at where it comes to stand: a new place, from which others go on. Who gets stuck tries again
 * with a jump. The movement is the game's own, only the thinking is replaced.
 *
 * lab_walk.txt: "C id x y z kind" for each place (kind: 0 found, 1 a spawn, 2 a command post, 3 a node of the bots' paths; +8: outside of the map's edge),
 * "E from to how x y z" for each try, how: w walked, j jumped, b blocked, d died, f fell forever (x y z: where it got to), "K id kind" when a place found before is a spawn too,
 * "N id x y z radius" and
"S size" of a step,
 * "A node node types flags" for the bots' paths, "X n" when it is complete.
 */
#include "lab.h"
#include <math.h>

#define AT(type, p, o) (*(type *)((BYTE *)(p) + (o)))
#define CELLS 150000
#define WALKERS 128
#define BUCKETS 65536

static struct cell { float x, y, z; int next; BYTE kind, open, tried; } cells[CELLS];
static int bucket[BUCKETS], n_cells, most, from_here; /* (the cells before this one are finished) */
static float size;
#define HEALTH 100000.f /* (every frame again) */
static struct walker { BYTE *body; int job, dir, state, frames, still, jump; float fx, fy, fz, dx, dz, way, best, last_y, lost; } walkers[WALKERS];
static struct { float x, y, z; int kind; } seeds[1024];
static int n_seeds;
static int dropped; /* (of the seeds) */
static int on, frames, busy;
static FILE *out;
enum { FREE, WALKS, LANDS, RESTS };

static int bucket_of(int x, int z) { return ((unsigned)(x * 73856093) ^ (unsigned)(z * 19349663)) % BUCKETS; }
static int square(float v) { return (int)floorf(v / size); }

static int outside(const float *p)
{
	void *all = *(void **)0x1e30320;
	return all && ((BYTE(__thiscall *)(void *, const float *))0x44e110)(all, p);
}

/* the place at these coordinates, a new one when there is none within a man's height */
static int cell(float x, float y, float z, int kind)
{
	int b = bucket_of(square(x), square(z));
	for (int i = bucket[b]; i >= 0; i = cells[i].next)
		if (square(cells[i].x) == square(x) && square(cells[i].z) == square(z) && fabsf(cells[i].y - y) < 0.9f) return i;
	if (n_cells >= most || n_cells >= CELLS) return -1;
	struct cell *c = &cells[n_cells];
	float p[3] = { x, y, z };
	c->x = x; c->y = y; c->z = z;
	c->kind = kind | (outside(p) ? 8 : 0);
	c->next = bucket[b];
	c->tried = 0;
	c->open = c->kind & 8 ? 0 : 0xf; /* (straight on first; the corners only where something was in the way) */
	bucket[b] = n_cells;
	fprintf(out, "C\t%d\t%.2f\t%.2f\t%.2f\t%d\n", n_cells, x, y, z, c->kind);
	return n_cells++;
}

static const int way_x[8] = { 0, 1, 0, -1, 1, 1, -1, -1 }, way_z[8] = { 1, 0, -1, 0, 1, -1, -1, 1 };

static float *place(BYTE *e) { return &AT(float, e, 0xf0 + 48); }

static void put(BYTE *e, float x, float y, float z, float dx, float dz, float speed)
{
	float m[16] = { dz, 0, -dx, 0, 0, 1, 0, 0, dx, 0, dz, 0, x, y, z, 1 }, v[3] = { dx * speed, 0, dz * speed };
	((BYTE(__thiscall *)(BYTE *, int))0x4ee2c0)(e, 0);                         /* EntitySoldier::SetState: stands */
	((void(__thiscall *)(BYTE *, const float *, const float *))0x4f2e70)(e, m, v); /* EntitySoldier::Move */
	memcpy(&AT(float, e, 0x7c), m + 12, 12);                                    /* CollisionObject::mLastPosition: it did not go there on foot */
}

/* what the bots' own thinking would have set: EntitySoldier::UpdateIndirect */
static BYTE __thiscall my_indirect(BYTE *body, float dt)
{
	struct walker *w = NULL;
	for (int i = 0; i < WALKERS; i++) if (walkers[i].body == body) w = &walkers[i];
	AT(float, body, 0x80) = w && w->state == WALKS ? 1.0f : 0.0f; /* forward */
	AT(float, body, 0x84) = AT(float, body, 0x88) = AT(float, body, 0x8c) = 0;
	return 1;
}

static int left(void)
{
	while (from_here < n_cells && !cells[from_here].open) from_here++;
	return dropped < n_seeds || from_here < n_cells;
}
static int next_job(int *dir)
{
	while (from_here < n_cells && !cells[from_here].open) from_here++;
	for (int i = from_here; i < n_cells; i++)
		if (cells[i].open)
			for (int d = 0; d < 8; d++)
				if (cells[i].open & 1 << d) {
					cells[i].open &= ~(1 << d);
					cells[i].tried |= 1 << d;
					*dir = d;
					return i;
				}
	return -1;
}

static void begin(struct walker *w, BYTE *e, int job, int dir, int jump)
{
	struct cell *c = &cells[job];
	float x = (square(c->x) + way_x[dir] + 0.5f) * size - c->x, z = (square(c->z) + way_z[dir] + 0.5f) * size - c->z, way = sqrtf(x * x + z * z);
	w->job = job; w->dir = dir; w->jump = jump;
	w->state = WALKS; w->frames = w->still = 0; w->lost = 0;
	w->fx = c->x; w->fy = w->last_y = c->y; w->fz = c->z;
	w->dx = x / way; w->dz = z / way; w->way = way; w->best = 0;
	put(e, c->x, c->y + 0.03f, c->z, w->dx, w->dz, 3);
}

/* where it lands from a seed is where others begin; w->dir is the kind of the place */
static void drop(struct walker *w, BYTE *e, int i)
{
	w->job = -1; w->dir = seeds[i].kind; w->jump = 0;
	w->state = LANDS; w->frames = w->still = 0; w->lost = 0;
	w->fx = seeds[i].x; w->fy = seeds[i].y; w->fz = seeds[i].z;
	w->last_y = 1e9f;
	put(e, w->fx, w->fy, w->fz, 0, 1, 0);
}

/* what killed it goes on for a moment after it was put elsewhere: the next step would get the blame */
static void rest(struct walker *w, BYTE *e)
{
	w->state = RESTS;
	w->frames = 0;
	put(e, seeds[0].x, seeds[0].y, seeds[0].z, 0, 1, 0);
}

static void tell(struct walker *w, int to, char how, const float *p)
{
	fprintf(out, "E\t%d\t%d\t%c\t%.2f\t%.2f\t%.2f\t%d\n", w->job, to, how, p[0], p[1], p[2], w->dir);
}

/* it did not get there on foot: once more with a jump, and round the corner */
static void blocked(struct walker *w, BYTE *e, const float *p)
{
	struct cell *c = &cells[w->job];
	if (w->dir < 4) {
		BYTE corners = 0;
		for (int d = 4; d < 8; d++) if (way_x[d] == way_x[w->dir] || way_z[d] == way_z[w->dir]) if (way_x[w->dir] ? way_x[d] == way_x[w->dir] : way_z[d] == way_z[w->dir]) corners |= 1 << d;
		c->open |= corners & ~c->tried;
		if (w->job < from_here) from_here = w->job;
	}
	if (!w->jump) {
		tell(w, -1, 'b', p);
		begin(w, e, w->job, w->dir, 1);
		return;
	}
	w->state = FREE;
}

static void step(struct walker *w, BYTE *e)
{
	float *p = place(e), x = p[0] - w->fx, z = p[2] - w->fz, along = x * w->dx + z * w->dz, side = fabsf(x * w->dz - z * w->dx);
	w->frames++;
	if (w->state == WALKS) {
		if (w->jump && w->frames == 2) ((BYTE(__thiscall *)(BYTE *))0x4ed5d0)(w->body); /* EntitySoldier::Jump */
		if (along > w->best + 0.02f) { w->best = along; w->still = 0; } else w->still++;
		if (along >= w->way) {
			AT(float, e, 0x4dc) = AT(float, e, 0x4e4) = 0; /* (it stops here, not a step further) */
			w->state = LANDS;
			w->still = 0;
		} else if (w->still > (w->jump ? 30 : 9) || side > size || w->frames > 60) { blocked(w, e, p); return; }
	} else if (w->state == LANDS) {
		w->still = fabsf(p[1] - w->last_y) < 0.01f ? w->still + 1 : 0;
		if (w->frames > 300 && p[1] > w->fy - 20) w->still = 3; /* (it trembles, but it stands) */
		if (w->still >= 3 && w->job < 0) {
			int n = n_cells, i = cell(p[0], p[1], p[2], w->dir);
			if (i >= 0 && i < n && !(cells[i].kind & 7)) fprintf(out, "K\t%d\t%d\n", i, cells[i].kind |= w->dir);
			w->state = FREE;
		} else if (w->still >= 3) {
			int to = cell(p[0], p[1], p[2], 0);
			if (to == w->job) { blocked(w, e, p); return; }
			tell(w, to, w->jump ? 'j' : 'w', p);
			/* (who can go one way on the level can go back) */
			if (to >= 0 && !w->jump && w->dir < 4 && fabsf(p[1] - w->fy) < 0.08f && !(cells[to].tried & 1 << (w->dir ^ 2)) && square(cells[to].x) == square(w->fx) + way_x[w->dir] && square(cells[to].z) == square(w->fz) + way_z[w->dir]) {
				cells[to].open &= ~(1 << (w->dir ^ 2));
				cells[to].tried |= 1 << (w->dir ^ 2);
				fprintf(out, "E\t%d\t%d\tw\t%.2f\t%.2f\t%.2f\t%d\n", to, w->job, w->fx, w->fy, w->fz, w->dir ^ 2);
			}
			w->state = FREE;
		} else if (w->frames > 300 || p[1] < w->fy - 200) {
			if (w->job >= 0) tell(w, -1, 'f', p);
			rest(w, e);
		}
	}
	w->last_y = p[1];
}

/* a step that lets the limit last for the whole map: all between the spawns, the posts and the bots' paths, and a little around it */
static float fitting(void)
{
	BYTE *g = *(BYTE **)0x1e3089c;
	float lo[2] = { 1e9f, 1e9f }, hi[2] = { -1e9f, -1e9f };
	int n = g ? AT(int, g, 4) : 0;
	for (int i = -n_seeds; i < n; i++) {
		float *p = i < 0 ? &seeds[i + n_seeds].x : (float *)(AT(BYTE *, g, 0) + i * 0x6c);
		for (int k = 0; k < 2; k++) { if (p[2 * k] < lo[k]) lo[k] = p[2 * k]; if (p[2 * k] > hi[k]) hi[k] = p[2 * k]; }
	}
	float s = sqrtf((hi[0] - lo[0] + 40) * (hi[1] - lo[1] + 40) / most * 1.2f);
	return s < 1.2f ? 1.2f : s > 2.4f ? 2.4f : s;
}

static void paths(void)
{
	BYTE *g = *(BYTE **)0x1e3089c;
	if (!g) return;
	BYTE *nodes = AT(BYTE *, g, 0), *arcs = AT(BYTE *, g, 8);
	int n = AT(int, g, 4), a = AT(int, g, 12);
	for (int i = 0; i < n; i++) { float *p = (float *)(nodes + i * 0x6c); fprintf(out, "N\t%d\t%.2f\t%.2f\t%.2f\t%.2f\n", i, p[0], p[1], p[2], p[3]); }
	for (int i = 0; i < a; i++) {
		BYTE *arc = arcs + i * 0x20;
		fprintf(out, "A\t%d\t%d\t%lu\t%lu\n", (int)(AT(BYTE *, arc, 0) - nodes) / 0x6c, (int)(AT(BYTE *, arc, 4) - nodes) / 0x6c, AT(DWORD, arc, 8), AT(DWORD, arc, 12));
	}
}

static void patch(BYTE *at, const void *with, int n)
{
	DWORD was;
	VirtualProtect(at, n, PAGE_EXECUTE_READWRITE, &was);
	memcpy(at, with, n);
	VirtualProtect(at, n, was, &was);
}

void walk_seed(float x, float y, float z, int kind)
{
	if (n_seeds >= 1024) return;
	seeds[n_seeds].x = x; seeds[n_seeds].y = y; seeds[n_seeds].z = z; seeds[n_seeds++].kind = kind;
}

void walk_start(float meters, int limit)
{
	BYTE jump[5] = { 0xe9 };
	*(DWORD *)(jump + 1) = (DWORD)my_indirect - (0x4f0110 + 5);
	patch((BYTE *)0x4f0110, jump, 5);
	patch((BYTE *)0x45f4e1, "\x21", 1); /* (soldiers do not stand in each other's way) */
	patch((BYTE *)0x00458920, "\xb0\x01\xc2\x04\x00", 5); /* ChunkClusterManager::Update (no parts of bodies: they crash the game when they fly off the terrain) */
	patch((BYTE *)0x49893d, "\xb2\x01\x90", 3); /* EntityDoor::Update: every door is open that is not locked, as if somebody stood there */
	most = limit;
	size = meters > 0 ? meters : fitting();
	n_cells = from_here = frames = 0;
	memset(bucket, -1, sizeof bucket);
	memset(walkers, 0, sizeof walkers);
	if (!(out = fopen("lab_walk.txt", "w"))) return;
	fprintf(out, "S\t%.2f\n", size);
	paths();
	dropped = 0;
	on = busy = 1;
}
int walk_busy(void) { return busy; }

void walk_frame(FILE *trace)
{
	int working = 0, alive = 0;
	BYTE *all = *(BYTE **)0x1e3036c; /* CollisionManager: every wall counts, however far from the camera */
	if (!on || !out) return;
	if (all) AT(float, all, 0xd8) = 1e12f;
	for (int i = 0; i < WALKERS; i++) {
		struct walker *w = &walkers[i];
		BYTE *b = body_of(i), *e = b && AT(int, b, 0xd4) < 0 && AT(DWORD, b, 0) == 0x79cf2c ? body_entity(b) : NULL; /* (a soldier, no droideka) */
		if (e && AT(int, e, 0x744) == 15) e = NULL;            /* (dead) */
		if (!e || b != w->body) {
			if ((w->state == WALKS || w->state == LANDS) && w->job >= 0) { float p[3] = { w->fx + w->dx * w->best, w->last_y, w->fz + w->dz * w->best }; tell(w, -1, 'd', p); }
			w->state = FREE;
			w->body = e ? b : NULL;
			if (!e) continue;
		}
		alive++;
		w->lost += HEALTH - AT(float, e, 0x144);
		AT(float, e, 0x144) = HEALTH;
		if ((w->state == WALKS || w->state == LANDS) && w->job >= 0 && w->frames > 2 && w->lost > 250) { /* lava, or a long fall: a real soldier would not survive that */
			tell(w, -1, 'd', place(e));
			rest(w, e);
		}
		if (w->state == RESTS) {
			if (++w->frames > 20) w->state = FREE;
		} else if (w->state != FREE) step(w, e);
		if (w->state == FREE) {
			int dir, job;
			if (dropped < n_seeds) drop(w, e, dropped++);
			else if (frames > 120 && (job = next_job(&dir)) >= 0) begin(w, e, job, dir, 0);
		}
		if (w->state != FREE) working++;
	}
	if (++frames % 150 == 0) { fprintf(trace, "W\t%d\t%d\t%d\t%d\n", frames, n_cells, working, alive); fflush(trace); }
	if (!working && frames > 150 && !left()) {
		on = busy = 0;
		fprintf(out, "X\t%d\t%d\n", n_cells, frames);
		fclose(out);
		out = NULL;
	}
}

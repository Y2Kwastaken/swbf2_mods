# Compatibility with other mods

How Modern Shell UI v1.1 works alongside the mods in the reference install, and what to watch for.
Checked on 2026-12-13 against these mods:

| Mod | What it adds | Conflicts |
| --- | --- | --- |
| Unofficial v1.3 patch r129 | Replaced `common` / `shell` / `ingame.lvl`, the `custom_gc` and `user_script` loaders | Required. No conflict |
| BFX (Battlefront Extreme) 2.2 | `addon/BFX`: eras and sides | None found |
| Marvel4 Conversion Pack 1.1 | 13 map folders in `addon/` | None found |
| BFX_BF1 | BFX eras for the Marvel4 maps | None found |
| Dark Times II: Rising Son | `addon/BDT`, and `custom_gc_11.lvl` (its Galactic Conquest campaign) | Shares slot numbers: the installer handles it (see below) |

**Observed** means seen in game. **Unverified** means it follows from how the files work but hasn't
been tested yet.

## How these mods meet

Modern Shell UI is loaded through two v1.3 patch slots, by small loader files that load its
fixed-name files (`modern_shell_ui.lvl`, `modern_shell_ui_ingame.lvl`):

- `custom_gc_N.lvl` for the main menus. The patch loads slots 0–10, then 11, 12, 13 and up in
  order. It stops at the first missing number.
- `user_script_N.lvl` for the in-game menus. The patch loads user scripts the same way, and its own
  file uses slot 10.

The installer puts each loader in the first number from 11 that is free or already holds the mod.

The map and era packs (BFX, Marvel4, BFX_BF1, and Dark Times' maps) only call
`AddDownloadableContent` from their `addme.script` and read their own data files. None of them
replaces a menu script, uses a `custom_gc` or `user_script` slot, or wraps the interface functions
this mod wraps.

## Dark Times II: Rising Son

### Shared slot numbers (observed, handled by the installer)

Dark Times II ships `data/_lvl_pc/custom_gc_11.lvl`: the script that adds "Dark Times: The Rising Son"
to the Galactic Conquest list. Up to v1.1, Modern Shell UI was itself `custom_gc_11.lvl`, so
whichever was copied last replaced the other.

Now the installer sees that 11 is taken and puts the main-menu loader in `custom_gc_12.lvl`:

- Dark Times II's script loads first, and Modern Shell UI loads right after it.
- Both were seen working together: Dark Times' maps, its era and its Campaign / Wave / Hero CTF modes
  show up in the restyled Instant Action screen.
- **If you uninstall Dark Times II, run the Modern Shell UI installer again.** Otherwise
  `custom_gc_12.lvl` follows a gap and the patch never loads it.

Its installer (`RisingSon.exe`) writes `custom_gc_11.lvl` directly. If Modern Shell UI was
installed first (in slot 11), that replaces its loader: run the Modern Shell UI installer again
afterwards and it moves to 12.

### Dark Times' `ingame.lvl` (not installed)

Dark Times' installer also installs the v1.3 patch's `ingame.lvl` with the "1.2 HUD" option. The
reference install keeps the patch's own `ingame.lvl` instead.

- Both are r129 builds that load `user_script_N`, so the in-game half should still load with either
  (unverified with the 1.2 HUD file).
- The `addon/BDT/data/_LVL_PC/ingame.lvl` inside Dark Times' folder holds only effects and sounds
  for its maps. It does not replace the in-game interface.

### Galactic Conquest list entry (unverified)

Dark Times adds its campaign through the patch's `custom_GetGCButtonList`. Modern Shell UI restyles
that list (title, left-aligned text, grouped buttons), so the entry should get the same style, but
it hasn't been opened yet. Neither script hooks the other's functions.

### In-game menus on Dark Times maps (unverified)

The patch loads `user_script_11.lvl` on every map, so the restyled pause menu, class select and end
screen should also appear on Dark Times maps. That hasn't been checked in a match yet. Dark Times
classes with more weapons or longer names than stock may fit the class select screen differently.

### "Official Star Wars Battlefront II Map" badge (observed, cosmetic)

With full-screen menus on, this small badge sits at the far left of the Instant Action screen,
outside the centred layout. It shows up when a stock map is selected. It is probably the v1.3
patch's map info, created after the screen is built, so compatibility mode doesn't move it with
the rest of the layout.

## BFX, Marvel4, BFX_BF1

- **Observed:** BFX eras ("BFX Clone Wars", "BFX Galactic Civil War") and their icons show
  correctly in Instant Action's Era list, in both 4:3 and full-screen.
- **Observed:** Marvel4 maps appear in the Map list, colour-coded by the patch.
- These mods load nothing in the main menus beyond map and era registration, and nothing in game
  that touches the interface.
- **Era list space:** Instant Action's Era box shows five eras with this set of mods. More era packs
  may need scrolling or get cut off. That's the patch's 4:3 layout, which full-screen mode keeps as
  is.

## Full-screen menus and other mods

The optional full-screen mode (`/resolution 1920 1080`) scales the menu screens. Screens not listed
in `bfmenu_WIDE_NATIVE` (`src/scripts/custom_gc_11.lua`), which includes every screen another mod
adds, keep their 4:3 layout centred at full size. So a mod's own menu screens should look as they
would at 4:3. Things one of them adds after its screen is built may sit outside the centred area,
like the badge above.

## Checklist when adding another mod

1. Look for `custom_gc_*.lvl` or `user_script_*.lvl` in its `data/_lvl_pc` files.
   - Install it, then run this mod's installer again: it moves to the next free number.
   - Keep the numbers from 11 upward without gaps.
2. If it replaces `shell.lvl`, `ingame.lvl` or `common.lvl`, check that it is a v1.3 patch r129+
   build. Older or other builds may not load `custom_gc` / `user_script` files at all.
3. Unpack Inno installers with `innoextract` and copy only what's new. Their paths are upper-case
   (`DATA/_LVL_PC`), so map them onto the game's lower-case folders.

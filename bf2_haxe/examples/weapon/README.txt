Weapon test
===========

Test mod, not for release. Gives the clone rifleman a gun that kills with one hit and holds 5
shots, in the stock Republic and in Battlefront Extreme's. The CIS fixes in
research/bfx-cis-overhaul-plan.md use the same thing.

Needs the unofficial 1.3 patch. BFX 2.2 is only needed for the BFX half.

Build and try (in bf2_haxe):
  ./build.py examples/weapon --check      compile, make the guns, play simulated matches against the script
  ./build.py examples/weapon --install    build, then copy into GameData (close the game first)
  ./build.py examples/weapon --uninstall

What it puts in GameData/data/_lvl_pc:
  user_script_N.lvl           the loader the patch runs in every match; N is the first free number from 11
  weapon_test.lvl             the script (written in Haxe, src/WeaponTest.hx)
  weapon_test_bfxrifle.lvl    the gun made from BFX's DC-15 carbine
  weapon_test_rifle.lvl       the gun made from the stock clone rifle
No game file is changed.

What to look for
  1. Start an Instant Action match as the Republic with a clone rifleman, on a stock map in the
     stock Clone Wars era, then on any map in a BFX Clone Wars era.
  2. The ammo counter should show 5 and a bot or player should fall to one hit.
  3. If it does nothing, GameData/Vanilla_Plus_Menus_lua.log (the file has to exist, empty, with
     dinput8.dll of Vanilla Plus Menus installed) has the lines of "weapon_test:".
     - "now has ..." but no change: the gun was read but the unit did not take it.
     - the game closes while loading: the gun's parent was not loaded. Report which map.
Only soldiers that spawn after the match starts have the gun, and only the class
rep_inf_ep3_rifleman: the regiments of BFX (501st, 212th...) are classes of their own.

Changing the gun: edit src/WeaponTest.hx. `damage`, `clip`, `reloadTime` and `shotDelay` are there; any other
value of the game's ODF files goes in `weapon: [...]` or `ordnance: [...]`. Show a gun's values with
  python3 -I ../bf2_tools/weapons.py show "<GameData>/data/_lvl_pc/side/BFX/rep.lvl" rep_weap_DC-15_Blaster_Carbine

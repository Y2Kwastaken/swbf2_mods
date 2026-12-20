Unit test
=========

Test mod, not for release. Changes soldier classes with SetClassProperty, no new files but the script:
  - the clone rifleman (stock Republic and BFX): 2000 health, run speed 12 (stock 7), jump height 5 (stock 1.78)
  - BFX's basic battle droid: 450 health (was 350), the fix suggested in research/bfx-cis-overhaul-plan.md
See research/unit-attributes.md.

Needs the unofficial 1.3 patch. BFX 2.2 is only needed for the BFX parts.

Build and try (in bf2_haxe):
  ./build.py examples/unit --check      compile, play simulated matches against the script
  ./build.py examples/unit --install    build, then copy into GameData (close the game first)
  ./build.py examples/unit --uninstall

What to look for
  1. Instant Action as the Republic, clone rifleman, on a stock Clone Wars map and on a BFX one: you run
     much faster and jump about three times as high; it takes many hits to die.
  2. Droids take 5 hits instead of 4 from a clone rifle (BFX).
  3. If nothing changes, GameData/Vanilla_Plus_Menus_lua.log has the lines "unit_test: <class> <property> = <value>".
     Lines but no effect: the game ignored SetClassProperty for that property. Then try the other
     properties one at a time, and report which ones worked.
Only soldiers that spawn after the match starts are changed. BFX regiments (501st...) are classes of their own.

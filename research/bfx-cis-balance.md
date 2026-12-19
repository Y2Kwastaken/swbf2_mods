# Why the CIS feels weak in Battlefront Extreme

December 18, 2026. Based on the files of Battlefront Extreme (BFX) 2.2, not on test matches.

## Summary

**The CIS is weaker on paper, mainly against clones.** A basic battle droid has 350 health and a clone has 520, while
their rifles do the same damage at the same rate.

**Suggested fix:** a small separate mod that raises basic droids to 450 health and the CIS commander to 600.
Nothing has been built yet.

## Basic soldiers

| Army    | Health  | Hits to kill, close | Hits to kill, far | Run speed | Sprint        |
| ------- | ------- | ------------------- | ----------------- | --------- | ------------- |
| Clones  | 520     | 6                   | 7                 | 7.0       | 1.5x          |
| Empire  | 420     | 5                   | 6                 | 7.0       | 1.5x          |
| Rebels  | 370     | 4                   | 5                 | 7.5       | 1.5x          |
| **CIS** | **350** | **4**               | **5**             | **8.5**   | **no faster** |

Hits are body shots from the standard rifle: 100 damage up close, 80 far away.

- Droids run faster than anyone else, but the others are faster when sprinting (10.5 to 11.3). Sprinting costs droids
  no energy.
- Droids jump about half as high as the others (0.7 against 1.38).
- Rebels have nearly the same health as droids. They feel stronger because they fight the Empire, while droids fight
  the toughest basic soldiers in the mod.

## Clones and CIS, class by class

| Class     | Clone health     | CIS health                       |
| --------- | ---------------- | -------------------------------- |
| Rifleman  | 520              | 350                              |
| Rocket    | 550              | 350                              |
| Engineer  | 520              | 350                              |
| Sniper    | 520              | 350                              |
| Officer   | 520              | 600 (super battle droid)         |
| Special   | 520 (jet trooper) | 550 + 2,000 shield (droideka)    |
| Spy       | 520              | 350                              |
| Elite     | 800 + 400 shield | 1,200 (MagnaGuard)               |
| Commander | 650              | 350                              |

Clone values are for the Episode III clones. Some regiments have a tougher spy.

## Other gaps

- **Snipers.** The other armies do 650 damage per shot, enough to kill any basic soldier. The CIS sniper fires three
  shots of 150. Even if all three hit, that is 450, and a clone survives.
- **Commanders.** The clone commander halves the damage that nearby allies take, for 60 seconds. The CIS commander gives
  +50% damage for 45 seconds, but dies much faster.
- **Elites.** The MagnaGuard fights mainly up close. The clone commando has a rifle, a sniper rifle and an anti-armor
  weapon.
- **Anti-droid weapons.** The jet trooper's arc caster does 1.5 times its damage to droids.
- **Walkers.** The AT-TE has 35,000 health and a 5,000 shield. The spider walker has 15,000 health.

## Droidekas: BFX against the stock game

BFX droidekas hit harder, but are much easier to stop.

| | Stock | BFX |
| --- | --- | --- |
| Damage per shot, close / far | 80 / 50 | **220 / 195** |
| Shots per second | 8 | **10** |
| Spread of the shots | none | yes, 1.75 and growing |
| Health | 550 | 550 |
| Shield | **3,000** | 2,000 |
| Shield while it is on | loses 100 a second | **loses nothing by itself** |
| Full shield recharge, while off | **10 seconds** | 25 seconds |
| Clone rifle hits to break the shield | **40** | 20 |
| The same in time, every shot hitting | **about 6 seconds** | about 3.5 seconds |
| Rolling | **6.0, with a sprint and a jump** | 8.0, no sprint, no jump |
| Speed while firing | **full** | 10% |

BFX clones also bring weapons against shields. By the files, one hit from the jet trooper's arc caster (at least 500
damage, 4 to 10 times that against shields) or one haywire grenade (600, 5 times that against shields) takes away a full
shield. Officers and jet troopers both carry haywire grenades. The stock jet trooper's launcher has no such bonus.

**To bring the fear back:** shield from 2,000 to 3,000, recharge from 80 to 200 a second, and speed while firing from
10% to 50%. Leave the gun alone, it is already far stronger. The shield and the gun are weapons, so whether a script can
change them has to be tested first.

## What is fine

- Super battle droids.
- Heroes: most have 1,500 health on both sides. Grievous and Durge have 2,500.
- Tanks: 8,000 health on both sides.
- Reinforcements: equal on all 18 BFX Clone Wars Conquest maps. The CIS gets nothing extra for its weaker soldiers.
  Team sizes are equal too, except on Dagobah (28 droids against 32 clones).

## Suggested changes

1. **Basic droids from 350 to 450 health:** rifleman, rocket, engineer, sniper and spy. They then take 5 close hits
   instead of 4, still fewer than a clone.
2. **CIS commander from 350 to 600**, so that it lasts long enough to use its boost.
3. **Only if that is not enough: 10 to 15% more CIS reinforcements.** This keeps the feel of endless droids.

Leave the sniper for later, see *Not known yet*.

## Where the change could go

| Option                   | Covers                                                   | Drawback                           |
| ------------------------ | -------------------------------------------------------- | ---------------------------------- |
| **Small separate mod**   | BFX's own maps, Conversion Lite and BFX for Dark Times   | One more thing to install          |
| Inside our own addons    | Conversion Lite and BFX for Dark Times                   | BFX's own maps stay as they are    |

The separate mod is the better choice. The 1.3 patch runs `user_script_N.lvl` at the start of every match, so no BFX
file has to change. Online, everyone in the match should have the same version.

## Not known yet

- **How it plays.** Bots' aim and choices matter as much as health. Play a few matches before and after.
- **Headshots** were not looked at.
- **Weapon damage from a script.** The game's own missions change unit health with `SetClassProperty`, for Grievous for
  example. Whether that works for weapons is not tested, so the sniper may need another way.
- **The separate mod's timing.** Health has to be set after BFX's units are loaded.

## Where the numbers come from

- Units and weapons: `GameData/data/_lvl_pc/side/BFX/` (`cis.lvl`, `rep.lvl`, `all.lvl`, `imp.lvl`). Property names were
  matched with those in the Mod Tools.
- Reinforcements and team sizes: the 18 Clone Wars Conquest missions in `GameData/addon/BFX/data/_LVL_PC/mission.lvl`.

## Change plan

A small separate mod, in Haxe. No BFX file changes.

**1. Test what a script can change**
- Run from the 1.3 patch's `user_script_N.lvl`, after BFX's units are loaded.
- Set one unit's health, the droideka's shield and its speed while firing to extreme values, then look in a match.
- Health is expected to work. The shield and the gun are weapons, so they may not.

**2. Basic droids**
- Rifleman, rocket, engineer, sniper, spy: health 350 to 450.
- Include the repainted and alternate versions that other maps use.
- Commander: health 350 to 600.

**3. Droideka, if step 1 works for weapons**
- Shield: 2,000 to 3,000.
- Recharge while off: 80 to 200 a second.
- Speed while firing: 10% to 50%.
- Gun: unchanged.
- If weapons can't be changed: raise its health from 550 instead, amount to be decided.

**4. Play and compare**
- Same map and settings with and without the mod, a few matches each.
- Try a BFX map, Conversion Lite and BFX for Dark Times.
- Note the reinforcements left, and how long droidekas last.

**5. Only if the CIS still loses most matches**
- 10 to 15% more CIS reinforcements.

**Not changed:** clones, Empire, Rebels, heroes, vehicles, the CIS sniper rifle.

**Online:** everyone in the match needs the same version.

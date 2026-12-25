# Cloud SK reach: foes that cast (magic part "foes")

Design: `docs/cloud/sk/MAGIC.md`, "Foes by the same rules". Code: `game/magic/foe_caster.gd` (Will, choice, wind-up,
landing, the valley's fighter), `game/magic/boss_caster.gd` (a dungeon boss). Numbers: `data/magic/walked.json` `foes`;
words: `data/themes/fantasy/magic/walked.json` `foes`; who meets him: `data/surfacing/wild_encounters.json`
(`fighters.caster`, `fighter_kits.outlaw_caster`); his brain row: `data/ai/combat_enemies.json` `outlaw_caster`; which
boss casts: `data/dungeons/db/boss_casts.json`. Tests: `game/tests/sk/test_sk_magic_foes_keys.gd` (seconds, no valley),
`game/tests/sk/test_sk_magic_foes.gd` (live). Nothing here has been seen on a GPU.

## How a player meets it

**The hedge-caster.** New Journey, out of Belorgard on any road, toll-takers (or looters, or hooded figures) ahead, E,
"Fight them". From the player's second road fight on, the one with the staff may be a hedge-caster (chance 0.4 / 0.3 /
0.5 times the prevalence knob: rare x0.35, everywhere x2). `systems.magic` off, `magic.prevalence` none and
`magic.npc_casters` none or law_abiding leave none; schools struck from `magic.schools` leave his spells.

| | |
| --- | --- |
| Spells | two, unlike in school and shape: a bolt for far (5-16 m) and a fan for near (under 2.8 m) |
| Wind-up | 1.1-1.5 s, never under 1.0 s or the telegraph floor: staff stance, light and a climbing sound at the hand, lock-on row `windup` with its fraction, the telegraph ring |
| Step aside | bolts fly straight at 9-11 m/s to where the hero stood when they left the hand and strike within 0.55 m of him. A walker (2.8 m/s) who starts as it leaves is 1.9-2.4 m aside at 10 m, 1.05-1.56 m if he loses 0.3 s, 0.62-0.84 m at 5 m, the nearest he casts it |
| Guard | a raised guard in front takes it for the block's stamina and pass-through; a parry turns it; dodge frames let it through and it flies on |
| Ward | `SpellField.ward_turns(point, school, damage)` is asked before it lands, when that class is there (looked up by its path; its optional fourth argument, where it came from, is given) |
| Interrupt | a stagger, or one blow of 9 health, breaks it; the Will is spent; he is open 1.4 s |
| Friends, walls | he steps aside until nobody of his own and no wall is in the line; one who steps in takes it; a wall stops it |
| Will | 32, bolts 10-12, fans 8, 0.9 a second back; dry until 40% is back: he keeps away, and strikes with the staff if cornered |
| Touch | heat: 3 health over 2 s, never the last; cold: slowed (x0.8) 1.8 s; charge: 10 stamina |
| Leaves | his staff, by the existing loot path (he leaves what he fought with) |

**The bone lich.** One spell, a cold bolt, every 9 s or so between his blows, never while another of the room is at one.
1.9 s of tell (his line, the cue `cast_cold`, the lock-on row, the light at the hand), 8 m/s, 26 damage before armour. He
commits to its line 0.5 s before it flies, so it is stepped out of even at arm's length. A blow of 34 or a broken poise breaks
it and he reels 1.8 s; a ward turns it; stone stops it. Every other boss is untouched.

## Not here

No scrap of his knowledge as loot (no item exists for it; it would not be a small data change). No caster in the crag
camp (the three there are the first fight). No NPC willingness formula: the knobs decide, and an outlaw in a fight he
chose is always willing.

## Test results (headless Linux, 2026-12-22)

`test_sk_magic_foes_keys` 20/20; `test_sk_magic_foes` 8/8 (9/9 in a throw-away merge with `claude/cloud-sk-magic-bodies`:
MF8, a real ward between them, 3.8 lost against 9.6); `test_sk_magic_core` 9/9; `test_wild_encounters_journey` 22/22;
`test_toll_takers_strike` 5/5; `test_db_bosses_unit` 21/21; `test_db_bosses_e2e` 10/10. Run once before the last changes to
the bolt and the lich: `test_wild_director` 37/37, `test_combat_brains` 17/17, `test_overhaul_p6b_live_combat` 10/10,
`test_config_live_combat_valley` 8/8, `test_review_loot_rebuild` 6/6, `test_ws8b_ranged_spells` 8/8, `test_pack_rules` 9/9,
`test_ws8_valley_dungeon_combat` 6/6, `test_overhaul_p1_ui_detox` 20/20. In a throw-away merge with
`claude/cloud-db-play`: `test_db_boss_duels --only=bone_lich` 6/6 (won by parry 47 s, dodge 69 s, guard 48 s; the
stranger falls in 6 s).

## Not proved, and known faults

- Light, sound and pose of a wind-up are checked as numbers (charge on the animator, sound beats counted), never seen or
  heard. The lich's body has no casting clip: he raises himself as for a blow.
- The lich is walked to from Belorgard and his spell stood in, stepped out of, walled off and broken there
  (`test_sk_magic_lich`, seed 1, a spire 814 m off, its third level). He was not beaten there: the test holds his health up.
- The chance of a caster on a road was checked on the draw (165 of 400), not by walking to one: the live test moves the
  encounter's number on to one whose draw has him.
- The hedge-caster's fan, a charge bolt's jolt and his staff blow when cornered are not in the live test.
- He says nothing before a spell (a lock-on row, light and sound only); the lich has a line.
- Seen in passing, not touched: the marksman's arrow is stepped by the encounters' tick and, as its node is in the tree,
  by the physics tick too, so by the code it flies at about twice its 34 m/s.

## For the PC to photograph

1. A road out of Belorgard, second road fight: the hedge-caster among the toll-takers, staff in hand.
2. His wind-up at 8-10 m, half-way and full, locked on, third and first person: stance, light at the hand, telegraph ring.
3. The bolt in the air beside a hero stepping aside; the same on a raised guard; its burst on a wall.
4. Up close: the fan (cold and heat), and the slowed or singed hero.
5. His spell broken by a sword blow (the light goes out, he reels). His pack and staff on the ground.
6. Seed 1 with the region on, mouth slot 3 (a spire, third level): the bone lich gathering, at 2 m and at 8 m; the bolt
   in flight in the dark; the line on screen.

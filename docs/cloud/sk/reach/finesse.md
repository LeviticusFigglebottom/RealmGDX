# Cloud SK reach: Finesse (short blades, bows, riding)

Part finesse of lane SK. Data: `data/progression/skill_trees/{short,ranged,riding}.json`; words:
`data/themes/{fantasy,prehistoric}/progression/skill_trees/{short,ranged,riding}.json`; hook:
`game/scenes/valley/sk/hooks/sk_hooks_finesse.gd`; tests: `game/tests/sk/test_sk_finesse.gd` (live, from New
Journey, FIN0..FIN11) and `game/tests/sk/test_sk_finesse_keys.gd` (consumers called directly, FINK1..FINK9).
60 perks (3 skills x 10 tiers x 2). Nothing here is GPU-verified: every check is headless.

## Path from the title screen

Title -> New Journey (the wizard, any preset) -> the valley at Belorgard. The training yard with its timber post
(`dummy_timber`), Ser Aldric's ring and the armory rack is a short walk from the start; Harrow's Stable is on the
south road at the town's edge; the Sunken Flagon's door is the rest (interact at the door: a room and a night).
After a rest, when a tier is waiting, the choice card ("Thinking Over the Days") offers the two perks.

### Short blades (`short`)
- Practised: any counted blow with a short blade (the dagger; the market_craft start carries it in weapon slot 2).
  Source `weapon_hit:short` (the bridge, WeaponSkills.use_recorded: a post teaches a trained hand nothing).
  Reachable by real input: weapon_slot_2, attack at the post (FIN1) or at the bandits on the crag.
- Perks act: in every melee blow with a short blade (`DungeonFight.land_swing`, the family's `backstab` row from
  profiles.json), in the felt numbers (stamina, poise, pierce, reach: the bridge's `weapon_felt`), and in the war
  band's swing rhythm (`ValleyWarBand._begin_swing`).
- Live: From the Flank (arc), Deep Cut (backstab x), Light Hands (stamina) at the post (FIN5, FIN7).
  Proven by direct call only: Mercy Stroke (needs a living foe at 15% health; a post never counts) and Cutthroats
  (needs a recruited war band in a fight) (FINK3, FINK4).

### Bows (`ranged`)
- Practised: an arrow that strikes (combat_hit with the bow in hand -> `weapon_hit:ranged`). Reachable: a bow is
  sold on the market stalls' boards ("Look over the wares"; short and long bows, with a quiver; the boards change
  weekly, stalls are open 07:30-17:00) and some starts carry one on the quick bar; its quick-bar key takes it in hand.
  Hold attack to draw, let go to loose. The market_craft start (the tests') has no bow, and the test reaches the
  stalls after they shut, so it puts the rack's bow in hand (printed as a shortcut).
- Perks act: `LivingValley.action_fire_recurve_bow` (speed, snap damage, head-shot bonus, and now the bow's felt armour
  pierce carried by the arrow), `RangedArrowProjectile.lodge_at` (head-shot bonus), ActionFSM draw speed and RigActor
  stamina (felt numbers, unchanged code).
- Closed here: arrows ignored the bow's felt armour pierce (WeaponSkills level and perks, and the tree's
  `ranged.pierce_add`): they now carry it (bounded 0.9, as every blow).
- Missing: no thrown weapon exists in the valley; the skill's name keeps "throwing" for when one does. The legacy
  verbs (pinning shot, ember nock, called shot) are words only in the old WeaponSkills table; side a of tiers 1-4 keeps
  the legacy perks' real felt numbers (draw, pierce, stamina) and says only those.

### Riding (`riding`)
- Practised: metres ridden (the hook polls `lv.player_actor.global_position` every 0.25 s while
  `ValleyMounts.is_mounted(slot)`; canter and gallop whole, walk and trot half; a step over 8 m is a load or teleport
  and counts nothing; 4000 m a day; told every 25 m) -> `riding:ride`; a blow from the saddle that lands
  (`ValleySaddle.struck`, 30 a day) -> `riding:strike`.
- Reachable: Bramble costs 150 copper at the stable rail (the start purse holds 120: work a forge shift or two, or
  finish the orientation quest, which gives her). Rail card -> "saddle" -> interact beside her mounts; forward and
  sprint ride (FIN3).
- Perks act: `ValleyMounts` (puts `riding.speed_mult` / `drain_mult` on the ridden horse, `HorseBody.rider_speed` /
  `rider_drain`, every 0.2 s; reads `riding.call_radius_mult` in `call_horse`), `ValleySaddle` (`can_fight`,
  `strike_from_saddle`, `_on_rider_hit` fall check), `ValleyWarBand._tick_member` (follow pace while the leader rides).
- Live: Far Whistle (the whistle from 232 m, refused before, heard after: FIN4, FIN9), Long Stride (x1.12 on the
  ridden horse; Easy on Her not chosen leaves her drain x1.0). Direct call: drain on a gallop, seat, saddle fight,
  mounted damage, band pace (FINK5..FINK8).
- Missing: no stabling fee or horse care cost exists to put a key on; striking from the saddle needs a war saddle
  (lane N) or Rough Rider (riding_3a); no mounted bow shot exists.

## Effect keys and consumers

| Key | op, bounds | Consumer (file: function) |
| --- | --- | --- |
| short.stamina_mult, poise_mult, pierce_add, reach_add_m | rules.json | valley_skill_book_life.gd: weapon_felt -> RigActor / DungeonFight |
| short.backstab_mult | mul 1..1.75 | game/combat/dungeon_fight.gd: short_blade_rule (from land_swing) |
| short.backstab_arc_deg | add 0..60 | game/combat/dungeon_fight.gd: short_blade_rule |
| short.finish_frac | add 0..0.3 | game/combat/dungeon_fight.gd: short_blade_rule |
| short.band_flank_rate (band) | mul 1..1.5 | game/combat/warband/valley_war_band.gd: flank_rate (from _begin_swing) |
| ranged.stamina_mult, draw_mult, pierce_add | rules.json | valley_skill_book_life.gd: weapon_felt (pierce_add now also on the arrow: living_valley.gd action_fire_recurve_bow) |
| ranged.arrow_speed_mult | mul 1..1.35 | game/scenes/valley/living_valley.gd: action_fire_recurve_bow |
| ranged.snap_add | add 0..0.35 | game/scenes/valley/living_valley.gd: action_fire_recurve_bow |
| ranged.headshot_mult | mul 1..1.5 | game/scenes/valley/living_valley.gd: action_fire_recurve_bow -> RangedArrowProjectile.headshot_mult (lodge_at) |
| riding.speed_mult | mul 1..1.3 | game/scenes/valley/valley_mounts.gd: rider_skill / _apply_rider_skill -> HorseBody._step |
| riding.drain_mult | mul 0.55..1 | game/scenes/valley/valley_mounts.gd: rider_skill / _apply_rider_skill -> HorseBody._stamina |
| riding.call_radius_mult | mul 1..3 | game/scenes/valley/valley_mounts.gd: call_horse |
| riding.seat_add | add 0..30 | game/scenes/valley/n/valley_saddle.gd: rider_tree (from _on_rider_hit) |
| riding.saddle_fight | add 0..1 | game/scenes/valley/n/valley_saddle.gd: can_fight |
| riding.mounted_dmg_mult | mul 1..1.5 | game/scenes/valley/n/valley_saddle.gd: strike_from_saddle |
| riding.band_pace_mult (band) | mul 1..1.5 | game/combat/warband/valley_war_band.gd: band_pace (from _tick_member) |

Legacy (side a, tiers 1-4 of short and ranged): WeaponSkills short_25..100, ranged_25..100 (data/combat/perks.json),
counted only when the tree chose them (`WeaponSkills.perk_gate`).

## Files edited outside the part's own

All small, function-scoped, commented `# cloud SK` / `cloud SK:`:
- game/combat/dungeon_fight.gd: land_swing's backstab lines; new `_book`, `short_blade_rule` at the end.
- game/combat/ranged_arrow_projectile.gd: `headshot_mult` (default 1.5, the old constant) used in lodge_at.
- game/scenes/valley/living_valley.gd: action_fire_recurve_bow (speed, snap, head shot, felt pierce; `draw` and
  `headshot_mult` added to last_projectile_fired).
- game/mounts/horse_body.gd: `rider_speed`, `rider_drain` (1.0 default) in _step and _stamina.
- game/scenes/valley/valley_mounts.gd: call_horse's radius, _physics_process tick calls `_apply_rider_skill`; new
  helpers at the end.
- game/scenes/valley/n/valley_saddle.gd: can_fight, strike_from_saddle, _on_rider_hit; new helpers at the end.
- game/combat/warband/valley_war_band.gd: _begin_swing's cooldown, _tick_member's follow pace; new helpers at the end
  (kept off the lines the might part changes in _resolve_swing).
- tools/ci/run_godot_headless_ci.ps1: two entries after test_life_skills.
No PC-lane file (game/rig, game/ui, menus, settlement, region, dungeon scenes, spell visuals) was edited.

## PC photo list (nothing GPU-verified)

Coordinates from test_sk_finesse's "places:" line (preset old_empire, seed 11, market_craft start): timber post at
x 31.4 z 13.3 (facing +z, yaw 0), Harrow's Stable anchor at x 11.5 z 40.4.
1. Training yard, morning (the start's clock): dagger in hand (weapon slot 2), stand at x 30.3 z 13.0 (1.1 m off the
   post, 75 degrees round from its back) facing the post; strike. Without From the Flank the post takes about 14;
   with it and Deep Cut about 37. From the front (x 31.4 z 14.4) about 13.5 either way.
2. Bow at x 31.4 z 20.3 (7 m in front of the post), held about a third of a second and loosed: with Flat Shot the
   arrow should look flatter and faster (about 50 m/s against 42).
3. Bramble led out to x 5.5 z 52.4 on the south road, facing south: mount, hold forward and sprint; with Long Stride
   she reaches about 12.4 m/s on the road (11.0 without).
4. About 233 m from her, toward the valley's middle: press the call-horse key. Without Far Whistle the toast
   "Bramble is too far away to hear you."; with it she sets off toward you (headless she had not arrived within
   60 s: worth watching on a PC whether she finds her way over that distance).
5. The Flagon's door after dark: interact, sleep; the choice card offers a finesse tier with both perks' words.

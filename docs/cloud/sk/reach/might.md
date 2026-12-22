# Cloud SK reach: Might (blade, heavy, polearm)

Part might of lane SK. What the player does from Title -> New Journey -> the valley to practise each skill, where every
perk acts in play, what is only a panel, what is missing. Nothing here is GPU-verified: the proofs are headless
(`game/tests/sk/test_sk_might.gd` live from New Journey, `game/tests/sk/test_sk_might_keys.gd` at each consumer).

## The path

Title -> New Journey (the wizard's default: preset old_empire, family market_craft) -> the walked valley at the start
hamlet. The creator gives blade 25 with the older WeaponSkills perk blade_25, which the tree keeps as its tier-1 choice
(`blade_1a`, `legacy`), so an older save's weapon perks carry over.

| Place (valley seed 11, start hamlet) | x, z | What is there |
| --- | --- | --- |
| Training yard, timber post (`dummy_timber`) | 31.4, 13.3 | attack: blows land; a post teaches an untrained weapon up to level 15 only |
| The smith's rack (yard) | 30.4, 18.4 | E: the smith's sale boards (ItemTrade "smith"): click a thing, then Buy. A bought weapon goes on the first free quick-bar cell; its key (1-4, then the spell keys) takes it in hand. This week's boards at seed 11 had a wood axe and a spear at 190 copper each |
| Drill-master (sparring ring) | 43.5, 17.4 | E: his card; a lesson costs coin and is one WeaponSkills level of XP |
| Ser Aldric (sparring partner) | 35.5, 16.0 | attack him: a spar; he yields at 15% health (a won spar) |
| The Flagon's door | about -23.0, -16.4 | E where the prompt says Rest (beside the door; the door itself says Enter): a room for the night (12 copper); the choice card opens at the next quiet moment after any night |
| Forge | 22.0, 16.0 | E: a shift (wage and a skilled hand's bonus) |

## Learning by doing (sources)

| Source | Skill | Hook | Bound |
| --- | --- | --- | --- |
| `weapon_hit:<family>` | blade, heavy, polearm | the bridge (`valley_skill_book_life.gd`, WeaponSkills.use_recorded) | WeaponSkills' anti-cheese rules: a post teaches up to level 15, a spar to 35, a live foe most; `max_per_use` 200 |
| `spar_won:<family>` | same | `sk_hooks_might.gd` (`spar_completed`, result player_victory) | 30 XP a win, 3 wins a day |
| `parry:<family>` | same | `sk_hooks_might.gd` (`parry_triggered`, the local player's own body) | 4 XP a parry, 25 a day |

The per-day counters are in memory only (a load starts them over: at worst one more day's small allowance). The
family is the weapon in hand (`SkWeaponFx.family_in_hand`). A lesson from the drill-master is a WeaponSkills use, so
it reaches the tree through `weapon_hit:<family>` too.

## Effect keys and their consumers

Every weapon key is `<family>.<what>`, read for the weapon in the hero's hand by `SkWeaponFx`
(`game/scenes/valley/sk/sk_weapon_fx.gd`: the loadout's weapon_id -> WeaponSkills.resolve_skill_family, as
ValleySkillsLife.weapon_key). The consumers are generic: **any of the six families** gets them by registering
`<family>.<what>` in its own skill file with the same consumer and token. In particular `<family>.damage_mult`
(token `".damage_mult"`, consumer `game/scenes/valley/valley_combat_encounters.gd`) works for short and unarmed as well
(melee blows; an arrow goes through register_projectile_hit and does not read it); finesse and grit may register it for their families with no new code.

| Key (scope) | Consumer (file:function) | What changes in play |
| --- | --- | --- |
| `<fam>.damage_mult` (self) | valley_combat_encounters.gd:apply_player_melee_hit | the hero's melee blow's damage (not on a blow that strays onto a friend) |
| `<fam>.stagger_add_s` (self) | valley_combat_encounters.gd:apply_player_melee_hit -> _apply_damage_to_target | seconds added to a stagger the blow causes (guard broken, poise broken) |
| `<fam>.kill_stamina` (self) | valley_combat_encounters.gd:apply_player_melee_hit | stamina back on the hero's body (fight_actor) when the blow fells a foe |
| `<fam>.shove_m` (self) | valley_combat_encounters.gd:apply_player_melee_hit (nudge_target) | a landed, unblocked blow drives a living foe back (walls hold him; posts do not move) |
| `<fam>.guard_break` (self, 0/1) | valley_combat_encounters.gd:apply_player_melee_hit | a heavy attack breaks a raised guard |
| `<fam>.riposte_through_guard` (self, 0/1) | valley_combat_encounters.gd:apply_player_melee_hit -> _apply_damage_to_target | a riposte (DungeonFight.land_swing marks it, `swing_mv.riposte`) is not taken by a raised shield. This makes the older perk blade_100's `ignores_shield_riposte` real |
| `<fam>.riposte_window_add_s` (self) | game/combat/feel/combat_feel_hooks.gd:on_enemy_blow (parry) | the parry's riposte window and the attacker's opening marker last longer |
| `<fam>.band_damage_mult` (band) | game/combat/warband/valley_war_band.gd:_resolve_swing (`band_drill_mult`) | the leader's drill: band members who fight with that family (WeaponKit family: blunt counts as heavy) hit harder, in the valley and in a field battle |
| `polearm.close_add` (self) | game/combat/dungeon_fight.gd:land_swing (`point_blank_mult`) | a long weapon's point-blank penalty (profiles.json point_blank, x0.5) is eased |
| `<fam>.stamina_mult`, `.poise_mult`, `.pierce_add`, `.reach_add_m` (self) | the bridge's `weapon_felt` (valley_skill_book_life.gd) -> RigActor.skill_mods -> DungeonFight | swing stamina, poise broken, armour pierce, reach (bounded by WeaponSkills.FELT_CAPS) |

## The trees (side a / side b)

Tiers 1-4 side a keep the older WeaponSkills perk (`legacy` blade_25..polearm_100: their felt numbers from
WeaponSkills.PERK_COMBAT_MODS count only when the tree chose them). Their old "verbs" (bind, woodsman, vault, cleave,
skewer, ...) are not wired anywhere in play; the theme docs describe only what is felt.

- **Blade**: the duelist (parry and answer: riposte window, through the guard, stagger) against the line fighter
  (damage, stamina back on a kill, guard break, the band's sword drill).
- **Heavy**: the stance-breaker (stagger, poise, damage) against the berserker (stamina back on kills, shove) and the
  leader's axe drill.
- **Polearm**: keep them off (shove, reach) against fight close (Short Grip, Butt and Blade) and the spear wall of the
  band (Pike Drill, Hedgehog, Wall of Spears).

## Reachable by real input, panel only, missing

- Reachable and proven live (test_sk_might.gd, player keys through Input.parse_input_event and clicks): a lesson
  raises blade; an axe and a spear bought at the smith's boards and taken in hand by their quick keys raise heavy and
  polearm on the post (the start purse of 130 cannot pay both and a lesson: the test tops it up once to their price,
  said in its header); a rest at the Flagon opens the choice card and its buttons choose; the blow on the
  post carries the chosen numbers at the consumer (blade damage x1.1, heavy damage x1.12 / stagger +0.35 / 15 stamina
  a kill, polearm shove 0.45 with polearm_1b and none before it); quick save / quick load keeps the choices.
  The levels are seeded near the tiers in that test to save time (said in its gate text).
- Proven at the consumer only (test_sk_might_keys.gd): the stagger's length, the shove's metres on a foe, the
  riposte through a guard, stamina on a kill, guard break, the riposte window, the band drill, the close grip, every
  felt key of every perk, the spar and parry sources and their day caps. A live parry, a won spar, a kill and a war
  band fight are reachable in the valley (Ser Aldric, the bandits' outpost, the wolves, a hired band) but too slow
  and timing-bound for a headless run.
- Not covered: inside the barrow (DungeonBestiary.apply_player_melee_hit) the per-blow keys (damage, stagger, shove,
  kill stamina, guard break, through guard) are not read; the felt keys and the riposte window are. Mounted blows
  (valley_saddle) go through apply_player_melee_hit and do get them. The Character sheet shows the WeaponSkills
  card, not the tree (a panel for the lead's UI part).
- Money: at the start an axe or a spear costs more than the purse holds after a lesson; a new player gets one by
  saving shift wages or from a fallen bandit's things.

## Closed by this part

- blade.json rewritten (20 perks, 9 keys); heavy.json and polearm.json new; fantasy words for all 60 perks;
  prehistoric names for the three skills and the perks whose fantasy nouns would be wrong.
- A longer riposte window and a riposte through the shield are now real in play through the tree's keys
  (`riposte_window_add_s`, `riposte_through_guard`); WeaponSkills' own riposte_window_s and ignores_shield_riposte
  are still read by nothing (CombatSys), the tree's keys replace them.
- test_life_skills SK5/SK6 updated (reason in its header): the tree took over the weapon toasts and has its own
  curve. SK6/SK7's `reason=unknown` was the typed-array bug fixed in 0f49ea60 on the base.

## Files edited outside the part's own files (each a small, function-scoped edit marked `# cloud SK`)

- `game/scenes/valley/valley_combat_encounters.gd`: apply_player_melee_hit, _apply_damage_to_target.
- `game/combat/dungeon_fight.gd`: land_swing (riposte mark, point-blank), new static point_blank_mult.
- `game/combat/feel/combat_feel_hooks.gd`: on_enemy_blow (parry window), var last_riposte_window_s.
- `game/combat/warband/valley_war_band.gd`: _resolve_swing, new static band_drill_mult.
- `game/tests/life/test_life_skills.gd`: SK5, SK6 (reason in the header).
- `tools/ci/run_godot_headless_ci.ps1`: two entries.

## PC photo list (nothing is GPU-verified here)

1. Yard, 10:00, at x 31.4 z 14.6 facing the timber post (31.4, 13.3), sword in hand with Keen Edge chosen: one light
   blow; the hit's damage number against a run without the perk.
2. The smith's rack (30.4, 18.4), 10:00: E, the boards; click the wood axe, Buy; its quick key: the axe in hand.
3. The bandits' outpost, any hour, heavy with Stunning Weight: a heavy blow that breaks a bandit's guard; time his
   reel against one without the perk.
4. Ser Aldric (35.5, 16.0), spear with Keep Them Off: each landed thrust drives him back about half a metre.
5. The Flagon's door (-23.0, -16.4), evening: E, the night passes and the "Thinking Over the Days" card shows two
   perks and "Decide later".
6. A hired war band of spearmen against the wolves with Pike Drill: their blows' damage in the fight log.

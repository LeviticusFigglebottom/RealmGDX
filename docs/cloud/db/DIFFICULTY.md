# Difficulty that is fair and named (cloud DB, item 4)

Branch `claude/cloud-db-difficulty`. Logic in `game/world/dungeons/db/`, numbers in
`data/dungeons/db/delve_settings.json`, words in `data/themes/fantasy/dungeons/delve_text.json`.

## What the player meets

On the New Journey page, beside "How hard a fight is" (`combat.difficulty`), a new rule, **"The places below"**
(knob `dungeon.delve_setting`, basic tier, player scope, never read by the Chronicle). It offers four settings:

| Setting | Meant for | In one line |
|---|---|---|
| **Lantern lit** | a first delve | slow to notice you, one at a time, break when hurt; slow blows that are called out; something to bind your wounds on every level |
| **Wayfarer's road** (default) | everyone | the places below as they are; a roll of bandages on each landing, a draught on the deepest level |
| **Old blood** | a veteran | they hear you sooner, circle to your flank, cry for their kin and fall back to them; more of them, harder blows, quicker tells, little to find |
| **No quarter** | a party that wants no mercy | they fight to the last, the whole level answers a cry, two may strike at once, short tells, heavy blows, nothing to find |

`combat.difficulty` still scales every fight in the world (damage both ways, attack tokens); the delve setting is
about the places below and the way their dwellers think. The two multiply.

## The five axes (never health)

Every setting is a whole way the dwellers fight and the place provides. `DelveSettings.lint` refuses a setting that
names a health key (`hp`, `max_hp`, `health`, `hp_mult`, `health_mult`, `poise`) and one that leaves any axis as the
default has it: a harder setting is wiser, more numerous, harder-hitting, quicker to strike and poorer, never spongier.

| Axis | Lever (data) | Where it acts | lantern_lit | wayfarer | old_blood | no_quarter |
|---|---|---|---|---|---|---|
| wits | `wake_mult` (notice radius x 9 m) | `DungeonBestiary.wake_radius` | 0.7 | 1.0 | 1.3 | 1.5 |
| wits | `leash_mult` (follow radius x 22 m) | `_step_one` noticed | 0.75 | 1.0 | 1.35 | 1.5 |
| wits | `flank` never / data / always | `_behind_a_watchful`, `_flank_step` | never | species | always | always |
| wits | `call_m` (a cry on seeing you or on running wakes sleepers this near, at most 6) | `DelveWits.call_for_help` | 0 | 0 | 14 m | 22 m |
| wits | `flee_morale` (MonsterAI breaks at 1/5 health below 60) | `MonsterAI.morale` | 30 (they run) | species | 40 (run, crying for kin) | 100 (never) |
| wits | `gap_mult` (breath between blows of the pack) | `_token_free_at` | 1.6 | 1.0 | 0.75 | 0.5 |
| wits | `extra_tokens` (bodies striking at once) | `_token_held_by_other` | 0 | 0 | 0 | +1 |
| wits | `lunge` (closing the room in one bound) | `_try_lunge` | off | on | on | on |
| numbers | `pack_mult` on every pack's count range | `DelveNumbers.packs_for` | 0.67 | 1.0 | 1.3 | 1.5 |
| numbers | `wanderers` extra wanderer packs a level (rooms no pack holds) | same | 0 | 0 | 1 | 2 |
| numbers | `escort_add` to a boss's escort | same | -1 | 0 | +1 | +2 |
| damage | `mult` on every blow | `DelveWits.tune` (species stats.damage) | 0.75 | 1.0 | 1.25 | 1.5 |
| tells | `windup_mult` (floored at the combat telegraph floor, 0.40 s) | `DelveWits.tune` | 1.35 | 1.0 | 0.85 | 0.75 |
| tells | `callout` ("X draws back for a heavy blow!") | `_step_one` telegraph | on | off | off | off |
| supplies | `per_level`, `deepest` | `DelveLive.on_level` | draught, 2 bandages, bread; +draught | bandages; +draught | -; +bandages | - |

Fairness is kept at run time, not trusted to the data: no wind-up ever falls under `CombatProfiles.telegraph_min_sec()`
(DS04), and a pack species still never begins a blow from outside the hero's guard arc unless the setting says it
flanks (the barrow's P3 rule). The default setting leaves the dwellers exactly as they were (DS05: the plan itself
is handed back, the bodies untouched); the barrow and the wild lairs never carry a profile (`DungeonBestiary.delve`
is `{}` there).

## A small party

Players who go down together (co-op slots: `GameSession.active_slot_ids`) face bigger packs:
`pack_mult x (1 + 0.35 x (players - 1))`, never past x1.9, at most four players counted (DS06). Companions and the
war band wait at the mouth (`ValleyWarBand` hides its bodies below; they do not fight underground), so they are not
counted for numbers; they are counted by the defeat story (a companion who comes down after you). The reading at the
mouth speaks to a party ("a stern test even for your party").

## The reading: danger you can read before you go in

`DelveDanger.reading(plan, profile, players, skill, name)`:

    threat = (0.4 + 1.2 x plan.danger) x (1 + 0.08 x (levels - 1)) x setting.danger_k x the party's growth of the packs
    might  = players x (1 + best weapon skill level / 40)
    band   = how many of [0.45, 0.9, 1.5, 2.6] threat / might passes: well within .. a fair match .. a stern test ..
             beyond you .. death waits there

Shown in three places:
1. **At the mouth**, a second line under the prompt: the signs at the entrance (one for the danger band: a cold hearth,
   old bones, fresh claw marks, a warning post with a skull, a whole party's bones; one for who lives there: banners and
   a watch-fire for outlaws, chalk signs for a cult, a breath of the grave for the dead...), how big it is (a single
   den, a small place under the hour, N levels deep), how dangerous for you, and the setting's name when it is not the
   default. Example from the e2e: `[E] Go down into Padruig's Hall` /
   `A cold hearth by the mouth, long out, a tattered banner on a pole and the ash of a watch-fire: a small place, under
   the hour; well within your strength (Lantern lit)`.
2. **In town**: the people of the settlement nearest a dungeon tell of it when you talk to them (SettlementTalk's
   news: one rumour per dungeon in the quest log of that settlement): `They say Padruig's Hall, by
   Draunbrook, is a small place, under the hour, and nothing a careful soul need fear.`
3. The reading counts your best weapon skill: a master reads a place two bands safer than a novice (DS07).

### One place, one name

A place has the name its dungeon bears (`SiteDungeonStory.name`): in the mouth's prompt, on the card at the door, in the toasts
going in and coming out, on the banner, on the map, in the town's talk, in the story of a fall and where a road leads
(`SettlementEntrances.said_name`). The POI's name ("Haunted Manor") is said only of a site without a dungeon.
`test_db_kinds_e2e` DK8, `test_region_entrances` N1.

### The reading and the first room

The reading went by the tier alone, and the dwellers' band (site_rules `dweller_band`) by health and plain blow alone. A giant
termite's venom (6 health after each bite) came on top of a blow already near the band. Now:
- **venom counts**: the bite and what it takes afterwards are together no heavier than the band's blow (`DelveNumbers.dweller_band`);
- **the reading looks at who lives there**: threat x `DelveNumbers.worst_pack`, how much more the worst pack but the boss's
  takes from a hero who only strikes than a full pack of the tier's own band, by the weapon in the reader's hand: an edge is
  little to the dead and to stone, so two mummies or two golems in the first hall read "a fair match" to one who carries it
  and "well within your strength" to one with a mace.
- `test_db_first_room`: the first fight in all 25 kinds at tier 1, by a hero who reads no tell and never guards: where the
  mouth says "well within your strength" he is still standing after it.

## Supplies: what you find

The first time each player reaches a level, the setting's supplies for it go into his pack (the same path as a
dungeon chest's things: `GearMaker.make` + `PlayerGear.take_new`, the one ItemLedger), told in a toast: *On the
landing you find what a delver before you left behind: Healing draught, 2 x Roll of bandages, Heel of bread.* Once a
level per player (the bus action `delve_supply` writes `supply:Lnn` into the save). Few things, each meant: at most six
a level (the lint refuses a shower).

## Falling below: defeat that becomes a story

The valley's defeat (`ValleyDefeat`, `combat.defeat_outcomes`, wounds, purse, clock) is extended, not duplicated:
`LivingValley._wake_from_defeat` asks `DelveLive.fall_story`, which in a site level draws one of four stories and
merges it into the valley's plan (the wound drawn by the valley's rules is kept):

| Story | Needs (combat.defeat_outcomes) | Hours | Health | Purse |
|---|---|---|---|---|
| dragged_out: a companion came down after you | rescued, and a companion in your party | 2 | 50% | - |
| found_by_passerby: someone from the nearest settlement found you at the mouth | rescued or debt | 6 | 40% | 20 cp for their trouble |
| robbed_at_mouth: the dwellers threw you out, lighter | robbed | 4 | 30% | half |
| taken_prisoner: held most of a day, you got loose in the night | captured, and dwellers the theme says keep prisoners (outlaws, smugglers, cultists, grave robbers, goblins) | 14 | 25% | a quarter |

Weights by setting (Lantern lit mostly rescues you; No quarter mostly robs or keeps you). Every story sets you down a
step out of the mouth you went in by and is **remembered**: the bus action `delve_fall` writes `fall:nn:<story>` for
you and `s<slot>:nn:<story>` for the place (save), a journal entry ("Fallen in the ..."), a `Defeat` deed on the notice
feed, and a rumour in the nearest settlement (`They say one of ours found a delver half dead at the mouth of
Padruig's Hall.`). Bounded: never death (permadeath is the ironman rule, not this), at most 14 hours, the purse share at
most half. The draw is SiteRng on the site's seed and the fall's number: the same fall tells the same story.

## Saves

No new subsystem. Two optional sets in `SiteDungeonSave` (written only when not empty, so a save without them is
byte-equal, DS09): per slot `delve_marks`, shared `delve_falls`. Row in `docs/SAVES.md`.

## Proof

- `game/world/dungeons/db/tests/test_delve_settings.gd` (unit, 65 checks): DS01 lint clean and the knob matches the
  data; DS02 each named setting changes wits, numbers, damage, tells and supplies in effect; DS03 health untouched in
  every setting; DS04 tells never under the telegraph floor; DS05 default is identity; DS06 party scaling, capped;
  DS07 the reading; DS08 the defeat story keeps to outcomes, companion, captors, bounds, determinism; DS09 save marks
  and byte-equality; DS10 cries for help. Planted faults (PF): a health-only setting, an axis left the same, damage
  out of bounds, a shower of supplies, an unknown thing, a ladder out of order, a missing axis, missing theme words.
- `game/world/dungeons/db/tests/test_delve_e2e.gd` (end to end, REALM_REGION=1, 22 checks, ~6 min): New Journey with "Lantern lit"
  set on the menu's schema model, the move keys to a mouth, the prompt's reading, the interact key down, the
  dwellers' wits and tells, the level's supplies, a fall in a fight (standing unguarded by a pack), the story, out by
  the mouth, the save and the town's talk, save -> title -> Continue.

Both are registered in `tools/ci/run_godot_headless_ci.ps1` and are the knob's `proof` (config_reach R2).

## Edits outside db/ (each small and function-scoped)

| File | Function | What |
|---|---|---|
| `data/config/schema.json` | knobs (end) | `dungeon.delve_setting` appended (id 324) |
| `chronicle/src/knob_ids.h`, `docs/CONFIG_SCHEMA.md` | generated | regenerated (`gen_knob_ids.py`, `config_docs.py`); DLL rebuild needed on Windows |
| `game/scenes/menu/schema_config.gd` | `RULE_LABELS`, `RULE_DOCS` | the rule's name and player words |
| `game/world/dungeons/dungeon_bestiary.gd` | `var delve`, `_spawn_occupants`, `wake_radius`, `_step_one`, `_consume_events`, `_token_held_by_other`, `_behind_a_watchful`, `_flank_step`, `_try_lunge` | one-line reads of the occupant's tuned fields |
| `game/scenes/valley/valley_site_dungeons.gd` | `prefetch`, `prepare`, `_install` | the profile handed to the worker and to the bestiary |
| `game/scenes/valley/living_valley.gd` | `interact_prompt`, `_site_level_visited`, `_wake_from_defeat` | reading line, supplies, fall story |
| `game/scenes/valley/valley_session.gd` | `record_site_dungeon_progress` | actions `delve_supply`, `delve_fall` and the fall's hooks |
| `game/world/dungeons/site/site_dungeon_save.gd` | `SHARED_OPT_SETS`, `SLOT_OPT_SETS` | `delve_falls`, `delve_marks` |
| `game/world/settlement/settlement_talk.gd` | `_news` | the town's reading of its dungeons |
| `data/config/examples/gentle_storybook.json` | overrides | `lantern_lit` |

## Not done / open

- Found on the way (not this lane's to fix): a loaded journey has no config overrides at all (`GameSession.config_overrides`
  is set only by `create_world`; the load path never restores it), so every journey knob (`combat.difficulty`,
  `combat.defeat_outcomes`, ...) falls back to its default after Continue. The delve setting is kept by its own
  journey record (`journey.delve_setting`); the general fix belongs to the config/saves owner.

- Companions and the war band do not fight underground (ValleyWarBand hides them below); the party scaling counts
  only players who go down together. When companions follow below, count them in `DelveLive.players_of`.
- The mouth's signs are words in the prompt, not voxels at the arch: the PC lane could dress the arch from
  `DelveDanger.reading(...).band` (bones, a warning post, claw marks) - see REACH.md "Photograph".
- "Use the room" is the lunge across the room and the flank; foes that hold a doorway or pull back to a lair room are
  not built.
- The rumour reaches the town's talk through the quest log; `SettlementReasons.news_for` says one news line per
  conversation, so a town with several dungeons tells them over several talks.

**Who keeps the first room of a tier 1 place stands there alone** (`SitePosts._first_alone`, 2026-12-23). Two cultists at the door
cost a new hero who only strikes all he had, where the mouth said "well within your strength"; one costs him 27 to 45 %.
`test_db_first_room` 5/5 over 48 places. Places entered before keep the plan they had.

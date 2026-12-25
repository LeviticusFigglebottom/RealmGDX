# Site dungeon story, roster and saves (cloud K, lane L-DUNGEONS)

Every dungeon site carries a reason to go there and a reward that matters, with notice-board and journal hooks,
and keeps its own state per save slot. Plans themselves: PLAN_FORMAT.md. Live wiring proposals: WIRING.md.

| piece | file |
|---|---|
| text (theme) | `data/themes/fantasy/dungeons/site_text.json` |
| story | `game/world/dungeons/site/site_dungeon_story.gd` (`SiteDungeonStory`) |
| roster | `game/world/dungeons/site/site_dungeon_roster.gd` (`SiteDungeonRoster`) |
| saves | `game/world/dungeons/site/site_dungeon_save.gd` (`SiteDungeonSave`, `DUNG`) |
| test | `game/world/dungeons/tests/test_site_dungeon_story.gd` (+ `tests/fixtures/chronicle_site_descriptors.json`) |

## Text (site_text.json)

One theme file, no text in code. Sections: `kinds` (name, short line, tone dark|regal|plain, name nouns and
adjectives), `entrances` (name, look), `factions` (name, short line), `purposes` (every room purpose id of
kinds.json), `names` (proper-name patterns per kind, beast and epithet parts), `reasons` (per reason id: title,
notice lines, 4 rumours, journal open and done lines, NoticeFeed `situation`), `rewards` (relic, hoard, cache, lore;
per kind or `default`; bands low = tier 1-2, mid = 3-4, high = 5+), `eras` (builder, builder_anon, formed, breach by
cause, occupant, `history` lines per Chronicle event token), `years` (phrases by how long ago), `events` (journal
lines for boss_slain, secret_found, looted, cleared, level_reached by tone), `generic` (fallbacks for everything),
`near_reasons` (which reason ids a settlement makes likely: founding reason, kind, state flags, history tokens),
`default_culture` (the name grammar used when no culture is known).

Tokens: `{name} {near} {place} {faction} {boss} {reward} {culture} {culture_adj} {breacher} {years} {years_event}
{kind} {entrance}`; name patterns also `{Adj} {Noun} {given} {epithet} {beast}`. `{given}` and `{place}` come from
the culture name grammars (`themes/fantasy/cultures/<id>.json` `names.rules` `given_m` / `family`, through
`HamletPeople.generate`): the builders' culture, else the near settlement's, else `default_culture`. `{place}` is the
near settlement's name six times in ten when one is known. `{boss}` is the boss pack's species name
(`themes/fantasy/monsters/species.json`).

## SiteDungeonStory

Pure static functions over a plan and an optional `near` ({name, settlement_id | id | settlement, culture}, as the
roster's `near_by_site_id` gives it). Every choice is a RealmRng draw on `STREAM_CNT_TEXT` keyed by the plan's own
seed. A line whose tokens do not all resolve is skipped for the next candidate, then the `generic` pool; nothing
raises on a plan missing fields (test F1-F3).

`name`, `title_name`, `kind_line`, `entrance_line`, `notice`, `rumours` (3 distinct), `journal_title`,
`journal(plan, stage)` (stage `open` | `done` | an event id), `era_lines` (builders, breach, the Chronicle event
behind a layer, who holds it now), `room_label(plan, room_id)`, `reward_name`, `boss_reward`, `context`,
`years_phrase`, `lint(kinds)` (every id has text), `hooks(plan, near)`.

### hooks(plan, near)

Shapes the systems take today; the caller fills `tick`, `now_ms`, `event_id`, `witnessed` in a ctx and calls it
for each registered player slot:

```
{site_id, name, title, situation, settlement_id,
 notice:  {call: "push_situation", situation_kind: <reason's situation: threat | missing_person | lost_item>,
           stage: "simmer", ctx: {settlement_id, text, importance, player_caused, site_id, tick, event_id}},
 rumours: [3 lines],
 journal: {open: J, done: J},                       J = {op: "add_journal", args: {kind: "dungeon", title, body}}
 deeds:   {dungeon_cleared: [push_event "SiteCleared", push_situation <situation> "closed", J],
           boss_slain:      [push_deed "Defeat", J],
           dungeon_looted:  [J], secret_found: [J]},
 proposed: {...}}
```

`push_event "SiteCleared"` and `push_deed "Defeat"` are what `BossEncounterSim._surface_boss_triumph_notice` already
sends. `add_journal` is the ValleySurfaces op (`kind`, `title`, `body`).

### New entry kinds (proposed, not added)

- `event.TreasureFound` in `data/surfacing/channels.json` `world_events`: channels `rumour`, `chronicle_page`,
  urgency `background`, example "\"They say the barrow gave up its gold.\" ...". Until then a looted hoard is a
  journal line only.
- A Chronicle deed for clearing a dungeon (`perform_deed(slot, "clear_dungeon", {settlement_id, site_id})`): the
  existing `DK_KILL` / `kill_bandit_captain` path (players.cpp emits `EK_SITE_CLEARED`, raises the settlement's
  safety and closes its open `SK_THREAT`) fits exactly once Chronicle knows the dungeon as a site; until then the
  game-side NoticeFeed records above stand in.

## SiteDungeonRoster

`from_region_plan(region_plan, knobs)`: DungeonRoster specs -> `SiteDungeonRecord.from_roster_spec`; the near
settlement is the hamlet nearest the site (its Chronicle id, name, culture); slots are DungeonRoster's.

`from_atlas(atlas, knobs)`: Chronicle world records (RECORDS.md): `{year, realms [{id, culture_id}], settlements
[{id, name, x, z, owner, founding_reason, kind_id, culture_id, famine, besieged, ruined, unrest, fire}], sites [{id,
kind, poi, x, z, biome, realm, near, origin, depth_tier, threat, plan_seed, history}], descriptors?}`. Sites whose
`kind` is `dungeon` or `lair` are planned; the culture is the realm's `culture_id` (else the settlement's); the near
settlement is `site.near`, else the nearest by position; its reasons come from `near_reasons`.

`from_chronicle_sites(source, sites, knobs, world)`: as from_atlas, the near settlement's SiteDescriptor read with
`get_site_descriptor_json` from a Chronicle / ChronicleView, or from captured JSON. Reachable headless (test C4 runs
Chronicle old_empire seed 1 for 60 years and gets the fixture's digest). Chronicle has no per-dungeon descriptor yet
(`get_sites` is RECORDS.md v2), so a dungeon's history is its own `history` rows plus the near settlement's.

History -> eras (`eras_from_history`, <= 2 layers, GAME_PLAN 4.11, history agrees with the present):
- builder: the kingdom's culture when the kind is built by it (kinds.json `builder_cultures`), else the kind's
  weighted pick, else `formed` for natural kinds; older than the oldest history row (a `colony_founded` row of the
  site itself dates it; else a draw of 60-400 years on the site's own seed).
- breach: the strongest mark, the site's own rows first, then the near settlement's (only `sacked`,
  `settlement_captured`, `famine`, `missing_presumed_dead`, `threat_escalated`, `site_cleared` reach a nearby
  dungeon; a town's own fires and rebuilds do not): `sacked` -> delving, `settlement_captured` -> rebuild,
  `building_burned` / `fire_started` -> collapse, `site_cleared` / `threat_escalated` / `famine` -> delving,
  `rebuilt` -> rebuild, `missing_presumed_dead` -> collapse. The layer keeps `event` and `year`; `era_lines` reads
  the event's `eras.history` line.

Out: `{format, version, source, plans_by_site_id, slots_by_site_id, near_by_site_id, records_by_site_id, errors,
digest}`; digest = SHA-256 over `site_id|slot|plan digest|near settlement` in slot order. Slot = reserved slots (1:
slot 0 is the Hollowbone Barrow) + index in id order, so dropping a later site moves nothing (test A4).

## Saves (SiteDungeonSave)

GameSession subsystem `site_dungeons`, chunk `DUNG`, mixed scope, beside `barrow`. Section 255
`{schema_version: 1, sites: {site_id: {locks_opened, secrets_opened, traps_sprung, rewards_looted, packs_slain:
[String], shortcut_opened, boss_slain, cleared: 0|1}}}`; per slot `{schema_version: 1, sites: {site_id: {keys_taken,
secrets_found, rewards_taken, packs_slain: [String], levels_visited: [int], stage: "" | "open" | "done"}}}`. Sets are
sorted; whole numbers and strings only; a bad section is refused without touching the state. A pack is keyed
`level/room/species` (`pack_key`). Mutators (`take_key`, `open_lock`, `find_secret`, `open_shortcut`, `spring_trap`,
`loot_reward`, `slay`, `visit_level`, `set_stage`) return `{ok, first, events}` with the story events they complete
(`boss_slain`, `cleared`, `looted`, `secret_found`, `level_reached`), for `hooks(plan).deeds`.

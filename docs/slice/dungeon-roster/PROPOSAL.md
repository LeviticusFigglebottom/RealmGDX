# Dungeon roster: from region sites to generated dungeons

Status: groundwork from the cloud dungeon track (branch `claude/project-thread-sw1krx`). Nothing in the game calls
it yet. This page says what exists, what the new pieces do, and what the lead decides before they go live.

## 1. Where things stand (integration head 292dada3)

- One generated dungeon plays: the Hollowbone Barrow in dungeon slot 0 (`ValleyWorld._build_embedded_dungeon`,
  `BarrowHalls.plan_for` over `DungeonGrammar`), with occupants (`DungeonOccupants.ROSTER`), bestiary and save.
- `_start_dungeon_prefetch` builds it with the biome hardcoded to `lakeland` (B1_AUDIT).
- The region plan already places up to 12 dungeon `sites` (PLAN_FORMAT section 8) with a POI, biome and seed, but
  `RegionSites` builds only the farmstead, so nothing stands at a site and nothing is generated for it.
- The M5 mission-graph generator (`MissionGraph`, eras, hero templates, `MissionLint`) lives in
  `game/world/dungeons/` but only `ProceduralDungeonHost` uses it, and no live scene does.
- The `dungeon.*` knobs (depth, loop_ratio, set_pieces, era_layers, trap_rate, loot_richness) are read by no code.
- `DungeonGrammar` has 6 dressing profiles; any other biome falls back to `mixed_forest`.

## 2. What this branch adds

| File | What it is |
|---|---|
| `data/dungeons/site_kinds.json` | POI to origin story (GAME_PLAN 4.11), per-origin weights for grammar theme, builder era, occupant era and hero template, all 37 biomes mapped to a grammar profile, and occupant packs in `DungeonOccupants.ROSTER` shape using only the three species the dungeon bestiary can field. |
| `game/world/dungeons/dungeon_roster.gd` | `DungeonRoster.plan(sites, world_seed, knobs, kinds)`: one spec per site with a stable slot (1..N by site id; slot 0 stays the barrow), the site's seed, seeded choices on `STREAM_CNT_DUNGEON_PLAN`, the resolved dungeon knobs and the occupant pack; a SHA-256 digest. `build(spec)` runs the live generator; `mission_plan(spec)` runs the M5 one for comparison; `validate_kinds` checks the data against the registries. |
| `game/world/dungeons/tests/test_dungeon_roster.gd` | Region plans for seeds 1, 5, 7 and a dense one: one spec per site, determinism, site order and later sites do not move a spec, the world seed and `dungeon.depth` reach the specs, up to 16 specs built and passed through `DungeonWalkability.lint` and `DungeonOccupants.plan`, distinct voxel hashes, and every grammar profile x theme built through `BarrowHalls` (the barrow test covers only lakeland / reliquary). |

The Hollowbone Barrow, `valley_world.gd`, the region planner and the bestiary are untouched, so the shipped cache
and its `CONTENT_VERSION` do not change.

## 3. How it plugs in (proposed order)

1. **Roster per world.** Where the region plan is built (cloud D's region pages), call `DungeonRoster.plan` with
   the plan's `sites`, the world seed and `DungeonRoster.resolve_knobs(journey overrides)`. Keep it beside the
   plan; its digest can join the plan's in the world hash.
2. **Entrances.** `RegionSites` places the POI's entrance piece at `site.pos` / `ground_y` and a trigger that moves
   the player to `ValleyWorld.dungeon_origin(spec.slot)`. This is the region lane's work.
3. **Build on demand.** `_build_embedded_dungeon` takes a slot and a spec (`DungeonRoster.build(spec, gore)`)
   instead of the valley zone's seed and theme; prefetch only the nearest entrance. This also retires the
   hardcoded `lakeland`.
4. **Occupants from the spec.** `DungeonOccupants.plan` and `BarrowHalls._choose_lairs` take an optional roster
   (`spec.pack`, default `ROSTER`) so a spider-free dungeon does not get an empty web hollow. Both scripts sit in
   the combat lanes' territory, so this is theirs to land.
5. **Saves per slot.** `DungeonBarrowSave` (DUNG chunk) keyed by slot, so each dungeon keeps its dead and its
   fires.
6. **Shipped cache.** Once generated dungeons are prefetched or baked, raise `CONTENT_VERSION` and rebake.

## 4. Decisions for the lead

- **Generator.** Recommend `BarrowHalls` over `DungeonGrammar` for the slice: it is live, combat-tuned (9 m lairs),
  linted and saved. The spec already records builder era, occupant era and hero template, so a later move to
  `MissionGraph` keeps the same rosters.
- **Knobs.** `depth`, `loop_ratio`, `set_pieces` and `trap_rate` reach the spec but no generator reads them, and
  the config rule says a menu knob must change what the player gets. Either keep them out of the menu until a
  generator honours them, or teach `DungeonGrammar` a second level for `depth >= 2` first.
- **Occupants the bestiary lacks.** Bandit holds and cult sanctums have no human bodies yet, so their packs use
  goblins and the restless dead. Sewers and cult dens have no POI, so no origin maps to them.
- **Biome map.** First cut: wet biomes take `lakeland`, dense forests `deepwood`, cold and high ground
  `pine_upland`, dry open ground `temperate_meadow` (ashlar, no moss), volcanic and rock ground `underdeep`.

## 5. Owed on the PC (the cloud cannot see the game)

- A contact sheet of about 12 roster dungeons across origins and biomes (the M5 exit sheet), to judge the dressing
  profiles in biomes they were not made for, most of all desert and volcanic ground.
- A walk through one non-barrow spec once steps 2 and 3 land.

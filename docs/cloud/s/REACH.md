# Lane S: what a player can reach (traced 2026-12-22 on `cloud-z-all` @ `80a2a866`)

The bar: a system counts only when a player meets it from Title, New Journey, by real input. Each row says how far
the path goes today and what lane S adds. "Reachable" means by input in a normal build; "test-only" means it runs
only in a headless test or a tool.

## The path into a site dungeon today

1. Title -> New Journey -> the world: `living_valley.tscn` built by `ValleyWorld.build_valley`.
2. **The region is off by default.** `ValleyWorld.region_on()` and `JourneyPlaces.region_on()` read the environment
   variable `REALM_REGION == "1"`; `Play_M2.bat` does not set it; no menu switch offers it to the player
   (`schema_config.gd` line 55 keeps a `region_view` for tests). With the region off the only dungeon is the
   hand-made Hollowbone Barrow (slot 0); no site dungeon, programme, blueprint, secret or puzzle is reachable.
3. With `REALM_REGION=1`: every dungeon mouth of the region leads to its roster slot (`ValleySiteDungeons`); the
   interact key at a mouth enters the site's level 0 (`test_valley_site_dungeon_mount` SM2). Inside: rooms are named
   on entry (`banner`: title, room label, era line at a level's entry room), mission points (keys, locks, secrets,
   one-way doors, rewards, traps) are used with the interact key over the CommandBus (`use_point`,
   `site_dungeon_progress`), stairs take the slot to the next level, occupants fight and stay slain, saves hold it.

| system | reachable | only a panel / test | missing |
|---|---|---|---|
| site dungeon itself | with `REALM_REGION=1` only | the roster in `SiteDungeonModel` (Journal panel cards) | a player-facing switch or default-on region (PC / lead decision, not lane S) |
| room purposes (programme) | the banner names the plan's purpose (`SiteDungeonStory.room_label`) | - | lane S purposes from the programme: wired into the banner by S (below) |
| room blueprints (furniture, props) | no | `SiteFurnish` (pure data), `test_room_blueprints` | voxel props in `SiteDungeonBuilder` (PC dungeons lane owns the builder; S proposes a call, section "Hooks") |
| play space (item 3) | the rooms as generated: 2.75-6 m across, corridors 1.25 m, ceilings 2.25-3 m | `play_space.json` bands, furnish `fit` stats | the PC dungeons lane is widening the generator; S measures it (SAMPLE.md) |
| secrets (hidden doors with a tell) | yes: "[E] Search the wall" at the secret's point opens it | - | fair clues away from the door (torn plans, rumours, lore that reveals): S adds `SiteSecrets` |
| shortcut back to the entrance | yes: a one-way door opened from the deep side (`open_shortcut`) | - | a clue that tells it is there: S |
| puzzles | no | - | S adds `SitePuzzles` (12+ families, solver) and puzzle points |
| pacing / story line | era lines at level entries | - | S adds a one-line story (furnish) and pacing roles |
| interiors (settlements) | buildings have interiors from `BuildingPlan` | - | blueprint data and validator by S; the call from the settlement lane is a proposal (INTERIORS.md) |

## Hooks S makes in live code (small, function-scoped; listed in STATUS_S)

- `game/scenes/valley/valley_site_dungeons.gd` `banner()`: adds `purpose_label` (what the room was built as, and
  what the occupants use it for now) and, at level 0's entry room, `story_line` (SiteFurnish).
- `game/scenes/valley/valley_site_dungeons.gd` `prepare()` / `nearest_use()` / `use_prompt()` / `use_point()`:
  clue and puzzle points from `SiteSecrets` and `SitePuzzles` beside the mission points, used with the interact key.

## What the PC must photograph (llvmpipe here is not a look)

With `REALM_REGION=1`, seed 1: enter the mouth of dungeon slot 1 (the one `test_valley_site_dungeon_mount` uses), stand
in the entry room, look into the first room past it; then a room whose banner says it was reused (for instance a chapel used as a
rite hall). Lane S changes no mesh until the builder hook lands; until then there is nothing new to see but banners.

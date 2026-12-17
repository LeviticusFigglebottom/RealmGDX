# Cloud dungeons status: generated dungeon groundwork

A cloud thread working from the user's main channel while the lead is paused. It never pushes integration, main
or a lane branch.

## Now
Updated 2026-12-17, on integration `292dada3`.

Branch `claude/project-thread-sw1krx` (based on `292dada3`), two commits, new files only:

| Commit | Files | What |
|---|---|---|
| 6119f454 | `data/dungeons/site_kinds.json`, `game/world/dungeons/dungeon_roster.gd`, `game/world/dungeons/tests/test_dungeon_roster.gd` | `DungeonRoster`: one dungeon spec per region-plan site (stable slot 1..N, slot 0 stays the Hollowbone Barrow; seeded origin story, grammar theme and biome profile, builder/occupant era, hero template, dungeon.* knobs, occupant pack), built through `BarrowHalls`. Data maps all 11 dungeon_entry POIs and all 37 biomes. Nothing calls it yet. |
| 8e3fa45a | `docs/slice/dungeon-roster/PROPOSAL.md` | How it plugs in (region sites -> roster -> entrances -> build per slot -> occupants from the spec -> saves per slot) and the decisions it needs. |

No existing file changes, so the barrow, `valley_world.gd`, the shipped cache and `CONTENT_VERSION` are as they were.

## Checks
- datalint: 13 errors, all the pre-existing R101 ones in `world/region_rules.json` (same count before and after).
- raw_rng_lint: 0. config_lint: 0 errors, 2 warnings (as before). gdparse: both new scripts parse.
- **Not run yet: `test_dungeon_roster.gd` in Godot.** Godot is not installed on this cloud machine; the install
  waits on the user's yes. Until it runs, treat the GDScript as unrun. The test prints the roster digests to pin
  as goldens.

## Merge order
After the lanes, any time: it adds files only. Run first:
`godot --headless --path game --script res://world/dungeons/tests/test_dungeon_roster.gd`
plus `test_barrow_halls.gd` and `test_ws8_dungeon_occupants.gd` as neighbours.

## Needs the lead
- Generator choice (proposal says BarrowHalls for the slice), whether the dungeon.* knobs stay out of the menu
  until a generator reads them, the first-cut biome-to-profile map, and packs for bandits and cultists (no bodies
  yet).
- PC look: a contact sheet of about 12 roster dungeons, most of all in desert and volcanic biomes.

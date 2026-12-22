# What a town shows of what befell it (TownMarks)

A house that burns stays burnt until its town has raised it again. One saved record says so, and the drawn house, its
lamps, its household and the town's mood read it, so what people feel and what the player sees cannot disagree.

## The record

`game/world/town/town_marks.gd`, a GameSession subsystem (`town_marks`, ECON, section 255: the same for every player).

| House state | What it means | What is seen |
|---|---|---|
| `burning` | on fire, by a spell (`by: player`) or the town's own fire (`by: town`) | the live fire, if its site is awake; else the ruin and its smoke |
| `burnt` | at least a third of it is gone (a cottage burnt right out loses 47 %: stone and floors do not burn) | charred frame, blackened lower walls, the roof down at one end, no lamps; smoke for a day |
| `scorched` | less is gone: it was saved | soot up the walls, a hole in the thatch; lived in; mended in 8 days |
| `scaffold` | the town has paid for it | new timber, poles and planks, no roof yet; two of the household at work by day |
| (no mark) | whole | as built, to the last voxel |

The Chronicle is the truth. It burns dwellings in its own fires, takes a burnt dwelling from the player's deed
(`burn_building`), and rebuilds: 3 stone and 2 timber a house out of the town's stock, or by hand from what there is
when the town has none (living economy). No coin changes hands. The record adds three things the ledger does not have:
which walked house stands for which dwelling (chosen once, then kept), the time the eye needs (at least 5 days burnt, 5
under scaffold), and what a live fire really did: a house saved by the bucket chain or the player is only scorched, and no
other house falls in its stead.

How often: 60 worlds of 100 years with the living settings, 8,585 fires. The median fire takes 5 % of its town, nine in ten
take 20 % or less, 1.8 % take about half or more. `debug_ignite` at 255 is such a catastrophe; 50 to 110 is the usual strength.

## Asking it

```
var m := TownMarks.of(session)
m.variant_of(settlement_id, house_id)      # "", "scorched", "burnt", "scaffold": how to draw it
m.empty_house(settlement_id, house_id)     # nobody sleeps there, no lamp
m.burning_house(settlement_id)             # where people run to ("" when nothing burns)
m.told(settlement_id, tick)                # for talk: [{house, state, days, by}], newest first
m.changed                                  # signal (town, house, state)
m.set_town(settlement_id, &"besieged", true, day, {...})   # a state of the whole town; town_state() reads it
```

## Who does what

- `HouseState` (`game/world/structures/house_state.gd`): the pass over a finished house, of any people: by the palette's
  names, then by each colour's surface (all wood chars, cloth and glass and whatever glows are gone); what nothing holds
  any more comes down. `VoxelCraft.grow_structure` runs it for a style with a `state`; without one a building is
  byte for byte what it was.
- `ValleyTownMarks` (`game/scenes/valley/valley_town_marks.gd`): Belorgard. Redraws one house in the town chunk
  (`CraftCellPatch`, a worker; 1 to 12 ms of the main thread measured), listens to the live fires, lights the town's own fire in the
  named house when a player is within 70 m, and hangs the smoke.
- `ValleyResidents.house_state`: a burnt-out household lodges at the tavern.

## A fire's time

A live fire is counted in its site's steps, 30 to a second of play, and so is everything that judges it: out after 15 s
without a flame, or after 40 s in which it took nothing more. `ValleySpellCaster` takes the steps it owes in batches, so a
house burns the same at 20 and at 100 frames a second (`test_fire_course`: 1200 steps and 13 % gone at both; with the
former rule, one step a frame at most, 801 steps and 6 %). A burning house is stepped whole, at the full rate, wherever its
watchers stand up to 90 m. A machine that cannot compute 30 steps a second burns it more slowly on the clock, down to half
speed on the ladder's last rung, and leaves the same ruin.

## Not there yet

- Generated towns: a marked house is laid burnt when the country is laid (`RegionDesign.variant_of`). A page that already
  stands cannot redraw one house yet (asked of the perf lane), so there it shows on the next visit to the game, not at once;
  and only Belorgard's houses can catch fire by spell or burn live.
- What rebuilding costs was checked in twin worlds of eight seeds (7 to 56 in sevens): in 14 and 28 the difference in stock
  is not the house's price (7.45 stone; 2.57 stone and 200 timber the other way). The towns' trade had probably drifted
  apart; that was not followed up (lead, 12-22).
- A save older than the kept lay (RegionLay) has no record of how its country was laid. The first opening lays it with
  today's planner: the same settlements in the same places and tiers, but other houses. After that it stays as it is
  (`test_save_old_towns`).
- Nobody speaks of it in words yet; only the mood changes.
- Buildings of stone, earth or felt (hold house, yurt, court house) hardly change when burnt: there is little in them the
  pass can take.

## Tests

`test_town_marks` (the record with a real Chronicle), `test_town_marks_stock` (what the rebuilding costs), `test_house_state`
(every people's homes), `test_valley_town_marks` (the drawn town), `test_burnt_household`, `test_fire_course`, `test_spell_burns_house` (a real
spell to the end). Pictures: `game/tools/visual_audit/burnt_house_frames.gd`.

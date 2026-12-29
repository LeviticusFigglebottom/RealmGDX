# game/people — NPC minds for the inn slice (M2)

Owner: the M2 "NPC minds + dialogue" workflow. Nothing here edits scenes, autoloads or `project.godot`; the
integrator wires it (see **Wiring** below). Every script is used through `preload` consts, because `class_name`
is not resolvable in headless `--script` runs.

## What it is

`PersonStore` is a **local stand-in for Chronicle** with the SIM_CONTRACT v0.3 tables and field order:
Person (§6.2), Info (memory, §6.7, cap 32), Relationship (§6.6, cap 30, kin/spouse/oath/life_debt never
evicted), Event (§6.8), Situation (§6.11), PlayerSlot (§17.1). It exposes the §17 view and write API by the same
names, so it can later be swapped for the chronicle DLL. That DLL has no person or info views yet, which is why
the store exists. Time is ticks (1 = one game minute). Randomness is the contract's counter RNG (`PeopleRng`,
parity-tested against the Python reference). Passes are two-phase (intent, then sort, then apply), so a run is a
pure function of (seed, knobs, journaled commands).

| file | role |
|---|---|
| `people_rng.gd` | SplitMix64 counter RNG `rng(seed, entity, stream, key, n)`, `Cursor`, `Local`; the stream constants |
| `people_enums.gd` | event, deed and situation kinds, flags, roles, bonds, trait poles, needs (from the contract) |
| `people_data.gd` | reads `data/` (repo root) and `people/data/`; knob defaults from `data/schema.json` |
| `person_store.gd` | the stub Chronicle: tables, views, writes, `advance_ticks`, snapshot, deltas, `state_hash` |
| `people_sim.gd` | hourly (schedules, needs and mood, table rumours, guard intents) and nightly (reports to the watch, mingling); `apply_deed`; defeat and law outcomes; `apply_command` |
| `deed_judge.gd` | canonical judgement J (`data/dialogue/deed_surfacing.json → judgement`) and opinion deltas |
| `inn_seed.gd` | `InnSeed.build(seed, knobs, cast)` loads `data/inn_cast.json` and sets 18:00 on day 120 |
| `crime_witness.gd` | Bubble side: witnesses by sight line (cone, range, hearing, LOS callable, notice roll on `PPL_Witness`); builds Deeds |
| `inn_layout.gd` | seat anchors from `DungeonPlan.inn_patrons_reference()` and observer lists for the witness pass |
| `inn_presenter.gd` | schedule → patrons to draw (same shape as `anchors.patrons`, plus `person` and `action`) |
| `opening.gd` | backgrounds, the personal tie at jump-in, and the arrival guarantee check (docs/OPENING.md) |
| `data/inn_cast.json` | Brackenford and the Sunken Flagon: 9 notables, places, relationships, past events, one open Situation |
| `data/quirks.json`, `activities.json`, `backgrounds.json` | quirk registry stub, the evening action templates, the background presets |

### The cast (9 notables; 8 traits each, 2 quirks, needs, mood, schedule)

| key | who | the quirk you see first | in the evening |
|---|---|---|---|
| marta | Marta Quillfeather, innkeeper | hums while working, counts everything | serves (wipe), sleeps late |
| brannoc | Brannoc Ashby, drover | gambler (bets on everything); cheated Tobble at dice (secret) | dice |
| odile | Sister Odile Vane, priest | fears the dark (candles); secret lover of Harl | talk, early bed |
| wendel | Old Wendel Marsh, elder | whittles a spoon that is never finished | drink with his pipe |
| pip | Pip Larkspur, bard | sings when drunk, vain | strum |
| harl | Harl Tenpenny, carter | fears water; wants the lost caravan found | drink at the bar |
| mags | Mags Thornbury, weaver (Wendel's niece) | curious, collects buttons | talk, gossip hub |
| tobble | Tobble Brask, thatcher | drinker, whistles through his teeth | drink, then asleep at the table |
| rusk | Sgt. Rusk Hallam, watch | silent on Sundays, curious | patrol (away) until 21:00, then watch from the balcony |

## Interfaces

**Build and run**
```gdscript
const Seed := preload("res://people/inn_seed.gd")
var store = Seed.build()                                # or Seed.build(seed, {"player.crime_witnesses": "lenient"})
var me: int = store.player_join(slot, "Name", {"location": store.venue, "look_phrase": "a red hood"})
Opening.apply(store, me)                                # background + personal tie (player.background_mode)
store.advance_ticks(n)                                  # host only; the sim clock (1 tick = 1 game minute)
```

**Views** (read-only; the same names as §17.2): `person(id)`, `display_name`, `first_name`, `info_of(id)`,
`info_row(holder, event)`, `relationships(id)`, `rel(a, b)`, `opinion(a, b)`, `bonds(a, b)`, `event(id)`,
`situation(id)`, `open_situations()`, `people_at(place)`, `schedule_of(id)`, `goals_of(id)`,
`events_since(id, filter, limit)`, `why(event, depth)`, `worldline(event, player)`, `players()`, `is_player`,
`slot_of`.

**Writes** (journaled): `submit(actor_id, op, args, client_seq)` for SIM ops (`learn_fact`, `converse`, `pay`,
`give_item`, plus the bus's other SIM ops as no-ops for now) and `submit_deed(deed)` for Bubble deeds (§10.1:
`{kind, subkind, agent, targets[3], place, magnitude (float), payload, witnesses[8], trace, slot}`). Both land at the
next tick, sorted by (order, issuer, seq). A player command's seq must rise per slot (gaps are allowed); seq 0 means
host-internal.

**Replication** (MULTIPLAYER_READY rule 6): `snapshot()` / `load_snapshot()` give the keyframe;
`encode_delta()` / `apply_delta()` carry only the rows that changed; `state_hash()` is FNV over the tables in id
order. Clients mirror the store from the keyframe and deltas and never run the sim.

**Signals**: `events_emitted(ids)`, `ticked(tick)`, `player_joined(slot)`, `player_left(slot)`.

**Crime witnesses** (Bubble):
`CrimeWitness.witnesses(store, agent, victim, act_pos, observers, los := Callable(), mode := "")`. `observers` is
`[{id, pos (eye, m), facing, awake}]`, and `InnLayout.observers(store)` builds it from the seats. In game, pass a
physics or VoxelWorld raycast as `los`. `mode` defaults to the `player.crime_witnesses` knob
(`lenient | realistic | omniscient`). Build the deed with `CrimeWitness.deed(...)`, call `store.submit_deed(deed)`,
and pass the deed to `BarkDirector.on_deed(deed)`.

**Presentation of the evening**: `InnPresenter.patrons(store)` returns
`[{person, pos (voxels), yaw, recipe, action, seat}]`. Feed it to the dungeon's existing `_place_npc` path
(`vpos(pos)`, `yaw`, and a `PatronBuilder` from `recipe`), or re-setup the VoxelNpc whose `action` changed
(`InnPresenter.changed(before, after)`, called hourly).

Schedule action mapping: drink → `drink` (mug), talk → `talk` (mug), dice → `dice`, strum → `strum` (lute),
sleep → `sleep` (eyes shut, head slumped, nothing held), serve → `wipe` (the innkeeper; the scene already draws her,
so her `recipe` is `{}`), watch → standing (balcony guest, nothing held). Patrol and go_home mean absent.

## The crime chain (tested end to end)

1. **Deed**: the Bubble resolves the witnesses and submits a Theft Deed.
2. **Next tick**: an Event (Deed/Theft; flags PLAYER_INVOLVED and WITNESSED) and hops-0 Info rows for the victim and the witnesses only. Coin moves. Witnesses' opinion drops by the canonical J.
3. **Each hour**: table talk passes it on (hops +1, confidence −35, named source, the liar's distortion).
4. **At 03:00**: keen holders report to the watch.
5. **By morning**: the guard holds the fact, takes an `arrest` goal on the agent, and marks the event TRACED.
6. **The guard's conversation is the arrest flow**:
   - **pay**: a Judgement event citing the crime; the goal clears.
   - **jail**: a Yield deed.
   - **resist**: the DialogueService emits `outcome("combat")`, and the Bubble fights. Its Defeat deed (victor kind law) draws on `TRV_Defeat` with `combat/defeat.json` weights:
     - captured: CAPTIVE flag, moved to the jail, Situation missing_person/jailed;
     - debt: a Situation of kind debt, owed to the victim;
     - robbed / rescued: as in defeat.json.

   The Situation's causes are [defeat, crime], so "Why?" walks back to the theft.

## Deviations (recorded)
- Grief reactions (`deeds.react.grief`: "we buried…") need the death of somebody else. Who was beaten, robbed or lost a purse, and those close to them, get the judgement reaction instead (dialogue_service `reaction`).
- `CaravanLost` facts use the theme vocabulary of `situation.caravan_missing` (`DialogueContext.KIND_ALIAS`).
- A fragment that opens with a time-of-day greeting ("Morning.") and has no `when` is only said at that time (`TextGrammar._time_ok`).
- Skills and kit from backgrounds live in `store.extra[player]`, because the stub has no skill table.

## Tests (headless; each prints `TEST <name> PASS|FAIL` and exits non-zero on failure)
```
godot --headless --path game --script res://people/tests/test_rng.gd          # RNG parity with the Python reference
godot --headless --path game --script res://people/tests/test_traits.gd       # trait-driven differences
godot --headless --path game --script res://people/tests/test_crime_chain.gd  # crime → witness → rumour → guard → defeat → Situation
godot --headless --path game --script res://people/tests/test_opening.gd      # backgrounds, ties, arrival guarantees
```
Run them under a timeout: a script error leaves the SceneTree running.

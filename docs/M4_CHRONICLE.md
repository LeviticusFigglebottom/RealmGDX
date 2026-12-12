# M4 Chronicle — "The Living Valley" (SIM_CONTRACT v0.4)

Implementation summary, wire formats, API reference, CLI flags, causal proof measurements, chunk audit, and verification gate results for the M4 Chronicle simulation layer (`chronicle/**`) per `docs/SIM_CONTRACT.md` v0.4 and `docs/GAME_PLAN.md` §6 M4.

---

## 1. Scope & Determinism Invariants

All M4 simulation logic lives in pure integer / 16.16 fixed-point C++20 inside `chronicle/src/` (also syntax-checked under C++17):
- Zero `float`, `double`, `<cmath>`, `<random>`, `<chrono>`, `rand()`, `unordered_map`/`unordered_set`, or theme nouns in `chronicle/src/` (`bash chronicle/tests/lint.sh`).
- Zero player singletons (`MULTIPLAYER_READY.md`): player identity comes exclusively from `PlayerSlot`, command `actor_id`, or event actors; every player mutation enters via the P0 two-phase journaled queue.
- Every new random draw uses an existing `SIM_CONTRACT.md` §4.3 / §13.3 `Stream` constant (`GEN_AnimalTraits`, `ECO_Growth`, `MON_Hunt`, `QST_Detect`, `QST_Moot`, `PPL_Schedule`); `tools/config_lint.py` reports 0 errors.
- Cross-platform & concurrency determinism verified across Linux g++, Windows MinGW `.exe`, Windows MinGW Godot GDExtension `.dll`, threads `1 == 6` (`--par-min 1`), save/load round-trips, and `DLT2` delta round-trips.

---

## 2. Wire Formats & Save Migration (SIM_CONTRACT v0.4)

Contract version bumped `0.3 -> 0.4` (`chronicle/src/contract.h`). `RLMSAVE` now writes **16 contract chunks** in §15.2 order:
`KNOB PERS HOUS SETL BLDG PROV FCTN PRTY SITE EVNT INFO RELN SITU ANML PSLT SCHD` (+ optional `JRNL`).

### 2.1 `ANML` Chunk v1 (§6.13)
- **Entity type:** `T_ANIMAL = 16` (`chronicle/src/ids.h`).
- **Row layout:** **76 bytes fixed width**, **16 little-endian scalars** (`DLT2` field count `F = 16`), bare `u32 name_seed` (never `NameRef`):
  1. `id` (`u64`, 8 B)
  2. `flags` (`u32`, 4 B — `alive=1, stolen=2, in_bubble=4, companion=8, herd=16, penned=32`)
  3. `created` (`Tick/i64`, 8 B)
  4. `species` (`TagId/u16`, 2 B — `1..12`: `sheep, cattle, pig, goat, poultry, dog, ox, horse, deer, boar, wolf, elk`; `0 = none`)
  5. `kind` (`u8`, 1 B — `0 livestock, 1 working, 2 mount, 3 pet`)
  6. `owner` (`EntityId/u64`, 8 B — household/settlement for domestic, `0` for wild biome packs)
  7. `home` (`EntityId/u64`, 8 B — barn/dwelling/settlement or wild province)
  8. `location` (`EntityId/u64`, 8 B — settlement or province)
  9. `name_seed` (`u32`, 4 B — bare seed, non-zero for named individuals)
  10. `birth_tick` (`Tick/i64`, 8 B)
  11. `death_tick` (`Tick/i64`, 8 B — `-1` while alive)
  12. `bold` (`i8`, 1 B)
  13. `hot` (`i8`, 1 B)
  14. `health` (`u8`, 1 B — `0..255`)
  15. `value` (`fx/i32`, 4 B)
  16. `count` (`u16`, 2 B — `1` individual, `> 1` herd/flock/pack)
- **RNG & Bubble isolation (§4.4, §6.13):**
  - Genesis traits (`bold`, `hot`, `name_seed`, initial herd size) draw from `GEN_AnimalTraits` with `key = 0`.
  - Per-head Bubble seeds derive strictly from `animal_head_seed(animal_id, head_index) = (u32)(rng(world_seed, animal.id, GEN_AnimalTraits, head_index + 1, 0) >> 32)` for `head_index in 0..count-1` (`0` if invalid or out of range; `plan_seed == animal_head_seed(id, 0)`). The Bubble never reads `world_seed`.
- **Worldgen & P7 seasonal ticks (`SYS_ANIMAL`):**
  - Worldgen spawns biome-matched livestock herds/flocks + working/mount individuals per settlement and wild prey + predator packs per province (scaled by `monsters.fauna_density`).
  - **Explicit v0.4 deviation (§6.13):** `SIM_CONTRACT.md` §6.13 states *"Unpromoted wild fauna and monsters are not Animals"*. In M4, wild biome prey/predator packs (`owner = 0, kind = AK_LIVESTOCK, AF_HERD`) are intentionally stored in `ANML` v1 (skipped when `monsters.fauna_density == 0`) so they participate deterministically in seasonal grazing/predation and `SK_THREAT` wolf-pack hooks until M5+ Bubble fauna promotion lands.
  - Every season boundary, `intent_animal_season` / `apply_animal_season` evaluates grazing, drought/famine/shelter effects, wild predation (`MON_Hunt`), and herd growth (`ECO_Growth`), updating `flags` (`AF_PENNED`), `health`, and `count` (clearing `AF_ALIVE` and setting `death_tick` when `count` reaches `0`; `apply_animal_season` does not mutate `Settlement.stock`).

### 2.2 `PRTY` v2 (§6.8) & `SITU` v3 (§6.11)
- **`PRTY` v1 -> v2:** appends `notables` (`u32` count + sorted `EntityId[]`) and `strength` (`fx`). Pre-M4 `PRTY` v1 saves migrate seamlessly (`strength` derived from `troops * morale`, `notables` empty).
- **`SITU` v2 -> v3:** appends `predicate` (`op u16, target u64, field u16, cmp u8, value fx`), `clock_start` (`Tick`), and `close_event` (`EventId`). Pre-M4 `SITU` v2 saves migrate cleanly (`clock_start = created`).
- **Pre-M4 & Pre-M3 Save Migration:**
  - `chronicle/tests/saves/pre_m4_old_empire_y10.sav.gz` (`contract 0.3`, `PRTY v1`, `SITU v2`, no `ANML`) loads, populates `ANML` deterministically, and advances cleanly.
  - `chronicle/tests/saves/pre_m3_dark_age_y10.sav.gz` (`contract 0.3`, missing `BLDG`/`SITE`/`ANML`) continues to migrate cleanly.
- **`DLT2` Version Refusal & Atomicity (§20.5):** `apply_delta` pre-validates all 17 table headers/versions/framing and stages mutations into a scratch `World` copy before swapping on target-hash match (zero partial apply on late chunk-version mismatch, malformed row, or target-hash failure); `--delta-check` mutates both `KNOB` and `ANML` headers on both empty (`d0`) and non-empty (`d`) deltas and verifies refusal with byte-identical base state.

---

## 3. Systems Added in M4

### 3.1 Local Settlement Prices & Price-Board Feed (8 Starting Goods)
- Covers all 8 starting goods in canonical `Good` order: `0 grain (STAPLE)`, `1 meat_fish (FARE)`, `2 timber (FUEL)`, `3 stone (BUILD)`, `4 iron (METAL)`, `5 tools_weapons (TOOL)`, `6 cloth (CLOTH)`, `7 luxury (LUXURY)`.
- `settlement_prices()` (`chronicle/src/m4_views.cpp`) computes `index_ratio = price / base`, `trend = (price - price_smoothed) / price_smoothed`, qualitative `band` (`glut <= 0.60`, `cheap <= 0.85`, `fair <= 1.20`, `dear < 1.80`, `scarce >= 1.80`), `last_shock_event` (newest `PriceShock`/`Famine`/`Drought`/`FireContained`/`Sacked`/`CaravanLost` within 90 days), and route-adjacent `neighbours` smoothed prices.
- Local prices react immediately to granary arson, caravan raids, famines, and grain/goods deliveries via `refresh_good_price()`.

### 3.2 Physical Caravans & Player Deed Hooks
- `active_caravans()` / `party_snapshot()` / `parties_near()` expose every live caravan's interpolated `(x, z)` position, `origin`, `destination`, fixed-point `progress` (`0..1000`), 8-good `cargo` / `cargo_manifest`, `guard_strength`, and `status` (`idle`, `trade`, `return`).
- Player Deeds enter through the P0 two-phase journal (`OP_DEED`) and propagate deterministically into stockpiles, local prices, building state, caravans, opinions/infamy/fame, `INFO` rumours, Situations, and `why()` / `worldline()` chains:
  - `DEED_DELIVER_GOODS` (`DK_TRADE` / `DS_DELIVER_GOODS`): adds stock, drops local price, clears famine if food security recovers, resolves open `SK_SHORTAGE` with `why() -> Deed`.
  - `DEED_BURN_BUILDING` (`DK_ARSON` / `DS_BURN_BUILDING`): burns target barn/granary/farmstead (`BH_BURNED`, `BF_RUINED`, preserving site invariants), destroys food stockpile, spikes local price (`EK_PRICE_SHOCK`), seeds local rumours, opens `SK_SHORTAGE` linked to the Deed.
  - `DEED_RAID_CARAVAN` (`DK_THEFT` / `DS_RAID_CARAVAN`): requires an in-transit caravan (`PO_TRADE`/`PO_RETURN`; rejects `PO_IDLE`), plunders cargo, parks the caravan `PO_IDLE` at `home.pos` for a 30-day rebuild cooldown, emits `EK_CARAVAN_LOST`, spikes destination good price, drops destination/home safety, and opens `SK_CARAVAN_MISSING` linked to the Deed.
  - `DEED_ESCORT_CARAVAN` (`DK_ESCORT` / `DS_ESCORT_CARAVAN`): requires an in-transit caravan (`PO_TRADE`/`PO_RETURN`; rejects `PO_IDLE`), safely delivers cargo to destination, follows §6.8 leg transitions (`PO_TRADE -> PO_RETURN` back to `home`, or `PO_RETURN -> PO_IDLE` at `home.pos`), raises destination/home safety & player fame, and resolves open `SK_CARAVAN_MISSING` with `why() -> Deed`.
  - `DEED_KILL_BANDIT_CAPTAIN` (`DK_KILL` / `DS_KILL_BANDIT_CAPTAIN`): emits `EK_SITE_CLEARED`, raises settlement safety & fame, resolves matching open `SK_THREAT` at `place` with `why() -> Deed` (all Deed situation targets validate `is_m4_situation_kind()`, expected `Situation.kind`, and `place`, never touching `SK_PLOT` or cross-kind/cross-place Situations).
  - Additional M4 situation resolution deeds: `DEED_MEDIATE_FEUD`, `DEED_SETTLE_DEBT`, `DEED_RESCUE_MISSING`, plus `OP_P_SELL` player market sales.

### 3.3 M4 6 Quest-Kind Situations, Visible Clocks & Organic `moot`
- All 6 M4 Situation kinds emit from real world conditions (6-day sliced `SYS_SITUATION_DETECT` in P5, plus immediate hooks on famine/arson/caravan loss):
  1. `shortage` (`SK_SHORTAGE = 0`, `standard` clock 6–10 d)
  2. `feud` (`SK_FEUD = 1`, `recurring` clock 4–7 d, up to 3 strikes)
  3. `threat` (`SK_THREAT = 2`, `recurring` clock 3–6 d, up to 3 strikes)
  4. `debt` (`SK_DEBT = 3`, `standard` clock 8–14 d)
  5. `missing_person` (`SK_MISSING = 4`, `standard` clock 5–9 d)
  6. `caravan_missing` (`SK_CARAVAN_MISSING = 7`, `standard` clock 4–7 d)
- Daily `SYS_SITUATION_TICK` (P5) advances visible clock stages (`simmer -> boil -> crisis -> due/strike`), updates `urgency` and `days_remaining`, emits escalation events (`EK_THREAT_ESCALATED`, `EK_FEUD_ESCALATED`, `EK_DEBT_COLLECTED`, `EK_MISSING_PRESUMED_DEAD`), and transitions organically resolved situations to `SS_MOOT` (`EK_SITUATION_CLOSED` with `SO_MOOT` + rumour seeding into residents' `INFO`) when `quests.moot_enabled == true`.
- `Situation.wanting[]` and `Situation.subjects[]` store valid non-`T_NULL` `EntityId`s only; good indices for `SK_SHORTAGE` and `SK_CARAVAN_MISSING` live strictly in `Situation.subkind`.

---

## 4. API Reference (`Chronicle` & `ChronicleView` GDExtension)

`Chronicle.view()` returns a read-only `ChronicleView` (`RefCounted`) with **no mutators and no `get_seed()`/`world_seed`** access.

| Method (`Chronicle` & `ChronicleView`) | Return | Description |
|---|---|---|
| `animal(animal_id)` | `Dictionary` | §17.2 `ANML` snapshot `{id, species, kind, kind_token, owner, home, location, name_seed, name, birth_tick, death_tick, bold, hot, health, value, count, flags, plan_seed}` |
| `animals_at(place_id)` | `PackedInt64Array` | Live animal IDs located at a settlement or province |
| `animals_in_settlement(settlement_id)` | `PackedInt64Array` | Live animal IDs located in a settlement |
| `animal_head_seed(animal_id, head_index)` | `int` | Deterministic Bubble per-head seed (`key = head_index + 1`); `0` if invalid, negative, `> 0xFFFFFFFF`, or out of range; equals `plan_seed` at `0` |
| `prices(settlement_id)` / `get_settlement_prices(settlement_id)` | `Dictionary` | §17.2 `{settlement, tick, goods_set:"basic8", price_band, goods[8], neighbours}` |
| `get_active_caravans()` | `Array[Dictionary]` | Active caravan `Party` snapshots with `origin`, `destination`, `progress (0..1000)`, `cargo[8]`, `cargo_manifest`, `guard_strength`, `status` |
| `party(party_id)` | `Dictionary` | Single live `Party` snapshot (§17.2) |
| `parties_near(vpos: Vector2i, radius_vox: int)` | `Array[Dictionary]` | Live parties within `radius_vox` of `vpos` |
| `get_active_situations(settlement_id)` | `Array[Dictionary]` | Open Situations (`0` = world-wide) with `kind_token`, `state_token`, `ladder_token`, `clock_stage_token`, `days_remaining`, `wanting`, `subjects`, `why_ids`, `why`, `player_linked` |
| `get_all_situations(settlement_id)` | `Array[Dictionary]` | Open + closed Situations (`0` = world-wide) |
| `situation(situation_id)` | `Dictionary` | Single Situation snapshot |
| `schedule_of(person_id, tick)` | `Dictionary` | §11.4 / §17.2 closed-form room-slot schedule anchor |
| `why(event_id)` / `why_events(event_id)` | `Array` | Causal chain (text / structured Dictionaries, up to 12 hops) |
| `worldline(event_id)` | `bool` | `true` if any event within 12 causal hops carries `EF_PLAYER` |
| `Chronicle.submit_deed(deed: Dictionary)` | `bool` | Journaled P0 Deed submission (`action: "DEED_DELIVER_GOODS" | "DEED_BURN_BUILDING" | "DEED_RAID_CARAVAN" | "DEED_ESCORT_CARAVAN" | "DEED_KILL_BANDIT_CAPTAIN" | ...`) |

### GDScript Example
```gdscript
var v: ChronicleView = ch.view()
var s1: int = (3 << 56) | 1

# 1. Inspect livestock & per-head Bubble seed (no world_seed needed)
var herds: PackedInt64Array = v.animals_in_settlement(s1)
var herd: Dictionary = v.animal(herds[0])
var head0_seed: int = v.animal_head_seed(herds[0], 0) # == herd["plan_seed"]

# 2. Read local price board & open situations
var board: Dictionary = v.prices(s1)
var grain_price: float = board["goods"][0]["price"]
var active_sits: Array = v.get_active_situations(s1)

# 3. Submit a player Deed and trace causal why()
ch.submit_deed({
    "slot": 0, "bubble_seq": 1, "agent": player_id, "place": s1, "target": s1,
    "action": "DEED_DELIVER_GOODS", "good": "grain", "amount": 4000, "witnesses": [player_id]
})
ch.advance_days(1)
```

---

## 5. CLI Flags & Script Verbs (`chronicle_cli`)

- `--days D`: run an additional `D` days beyond `--years N` (supports mid-year causal tests).
- `--animals [all|wild|<settlement>|<animal_id>] [--json]`: dump `ANML` rows with `plan_seed` and `head1`.
- `--prices <settlement|all> [--json]`: dump 8-good local price board(s) and neighbour smoothed prices.
- `--caravans [--json]`: dump active physical caravan snapshots (`origin`, `dest`, `progress/1000`, `guards`, `cargo`).
- `--situations [open|all|<settlement>] [--situations-all] [--json]`: dump Situations with visible clock state, `days_remaining`, `player_linked`, and `why_ids`.
- `--why <event_id>`: print causal `why()` chain and `player_linked` status.
- `--players <script>` new verbs & refs:
  - Time prefix `d<days>[+<minutes>]` alongside `y<years>[+<minutes>]`.
  - Entity refs: `caravan_transit`, `c<N>` (party), `b<N>` (building), `a<N>` (animal), `sit<N>` (situation).
  - Verbs: `cmd <seq> sell <s> <good> <n>`, `deed_deliver <seq> <s> <good> <units>`, `deed_burn <seq> <s|b> [good] [pct]`, `deed_raid <seq> <caravan> [good]`, `deed_escort <seq> <caravan>`, `deed_kill_bandit <seq> <s> [target]`, `deed_mediate <seq> <s>`, `deed_debt <seq> <s>`, `deed_rescue <seq> <s>`.

---

## 6. Causal Proof Numbers (`chronicle/tests/m4_valley.sh` & `m4_check.gd`)

Measured on `old_empire` (seed 1 unless noted):

| Proof Scenario | Control (Un-Deeded) | Deeded / Active World | Causal Chain & Invariants |
|---|---|---|---|
| **Burn granary** (`DEED_BURN_BUILDING`, `s1`, y2+5d) | grain `0.25` (`glut`), 0 player-linked shortages | grain `3.76` (`scarce`, **15.0x spike**), shock `#310`, `SK_SHORTAGE` open | `why` depth `3`, `player_linked=true`, `site_invariant_violations=0`, hashes diverge |
| **Deliver grain** (`DEED_DELIVER_GOODS`, 4000 grain at y2+2d, checked y2+5d) | burn-only: grain `3.76`, `SK_SHORTAGE` still open | grain `1.09` (`fair`, **-71% drop**), `SK_SHORTAGE` `resolved` | `why` depth `2` (`SituationClosed -> Deed delivers 4000 grain`), `player_linked=true` |
| **Raid caravan** (`DEED_RAID_CARAVAN`, `caravan_transit`, y2+5d) | caravan intact, 0 player-linked `caravan_missing` | `SK_CARAVAN_MISSING` opened at `#1` | `why` depth `5`, `player_linked=true`, hashes diverge |
| **Escort caravan** (`DEED_ESCORT_CARAVAN`, `caravan_transit`, y2+5d) | un-escorted `H=0x1725bf43cfc30dce` (outbound dest safety `0.8200`) | escorted `H=0x5f8b8bc7b1674c90` (outbound dest safety `0.8200 -> 0.9000`) | cargo delivered, §6.8 `PO_TRADE -> PO_RETURN` / `PO_RETURN -> PO_IDLE` at `home.pos`, idle caravans rejected |
| **Kill bandit captain** (`DEED_KILL_BANDIT_CAPTAIN`, `s4`, y8+3d) | organic threat `#940` unresolved | threat `#940` `resolved` | `why` depth `3`, `player_linked=true`, `SK_PLOT`/cross-kind/cross-place targets rejected, hashes diverge |
| **6 Situation kinds & clocks** (20y organic, no player) | `quests.moot_enabled=false`: `moot=0`, `failed=1731`, `open=1` | default: `shortage=1161, threat=260, feud=179, missing_person=144, caravan_missing=138, debt=30`; `standard=1473, recurring=439`; `moot=582, failed=1329`, **0 `T_NULL` subjects/actors** | clock sample `#64` `days_remaining 8 -> 4` (+4d, `simmer -> boil`) |
| **`ANML` v1 wire & migration** (seed `987654321`) | 0 `world_seed` leaks across all 4 JSON views; malformed `KNOB`/`ANML` delta `chunk_version` refused atomically (0 mutation) | `183` rows (`157` livestock, `26` wild), exact `76 B/row`; `138` herds evolve y0->y5 (`H=0xee9e29cba6e7f63c`); pre-M4 v0.3 save migrates `193` rows deterministically | threads `1 == 6 == save/load == DLT2 delta` |
| **Godot MinGW DLL (`m4_check.gd`)** | `ChronicleView` has no `get_seed`/`world_seed`; `animal_head_seed(a0, 1<<32) == 0`; control `price_ctl=0.25`, `ctl_plr=false` | `price_burn=3.79 -> price_deliv=1.08`, `burn_open=true (why=3)`, `deliv_res=true (why=2)` | DLL hashes **bit-identical** to Linux CLI at y0 (`0xf7f325546020968b`) & y5 (`0x36bee60d4948dc71`) |

---

## 7. Pre-M4 Chunk Audit & Golden Changelog

Audited against `origin/main` (`v0.3 M3`) across all 6 presets (seed 1):
- **Year 0 (worldgen):** **14 of 15** pre-M4 contract chunks (`KNOB PERS HOUS SETL BLDG PROV FCTN SITE EVNT INFO RELN SITU PSLT SCHD`) are **bit-for-bit identical** to pre-M4 v0.3 across all 6 presets! Only `PRTY` (v1 -> v2 schema) and new `ANML` (v1) change at year 0.
- **Year 50 / 100:** `KNOB` and `PSLT` remain bit-identical while active `ANML` seasonal ticks and 6-kind `SITU` lifecycles legitimately evolve simulation state. In the M4 verifier fix pass, removing bogus `T_NULL` good indices from `Situation.subjects[1]` / `EK_SITUATION_OPENED.actors[3]` kept **16/16** chunks identical at y0 and **14/16** chunks identical at y50/y100 (only `EVNT` and `SITU` moved).
- All 6 short goldens (`chronicle/tests/goldens/*.golden`) and 18 long goldens (`chronicle/tests/goldens/long/*.golden`) were blessed and documented in `chronicle/tests/goldens/CHANGELOG.md`:
  - `old_empire` y0: `0xf7f325546020968b`
  - `old_empire` y50: `0xe20646bd484606db`
  - `old_empire` long seed 1 y100: `0xeb05d534e49da8bd`

---

## 8. Verification Gate Summary

| Gate | Command / Runner | Result |
|---|---|---|
| Lint + C++17 + Config Lint | `bash chronicle/tests/lint.sh`, `make cxx17`, `python3 tools/config_lint.py` | **PASS** (0 errors, 0 CRLF; 2 experimental-example warnings in `config_lint.py`) |
| Linux + MinGW CLI + GDExtension DLL | `make -j4`, `make -j4 mingw`, `NO_SPIKE_COPY=1 JOBS=4 bash gdx/build.sh` | **PASS** (0 warnings) |
| M4 Living Valley Proof Gate + Regressions | `bash chronicle/tests/m4_valley.sh` (includes `build/linux/m4_regressions`) | **PASS** (`M4_REGRESSIONS: ALL PASS` 18/18, `M4_VALLEY: ALL PASS`) |
| Full M1–M4 Suite (`run_m1.sh`) | `JOBS=4 bash chronicle/tests/run_m1.sh` | **PASS** (`RUN_M1: ALL GATES PASS`, 400-world 100y in 11.4 s @ 6t) |
| Config Fuzz + Pytest | `python -B -m pytest -q tools/config_fuzz/tests` + `fuzz_configs.py --seed 1 --samples 50 --sim-samples 6 --sim-years 10 --jobs 4` | **PASS** (`15 passed, 1 skipped`; 944 fuzz cases, 930/930 twin agree, 14/14 negative fixtures rejected, 6/6 sims clean) |
| Windows MinGW `.exe` Parity | `chronicle_cli.exe` (`threads 1` & `threads 6 --par-min 1`, 100y `old_empire` s1) vs Linux | **PASS** (11/11 decade lines, 16 chunks each, **IDENTICAL**) |
| Windows Godot MinGW DLL Parity | `site_check.gd` + `m4_check.gd` + `compare_sites.sh` + `compare_m4.sh` | **PASS** (`SiteDescriptor` byte-identical; y0/y5 hashes **IDENTICAL**; `hi32=0`; `M4_GODOT_DLL: ALL PASS`) |

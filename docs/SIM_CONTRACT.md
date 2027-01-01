# REALM: Simulation Contract (`SIM_CONTRACT.md`)

*Contract version **0.4** (M3 Chronicle deviations adopted + M4 wire formats pinned), 2026-12-12. Binding for every agent
writing Chronicle, Bubble, content-planner, save or UI code. Parent documents: `docs/GAME_PLAN.md` (§3 architecture,
§8 owner decisions, both binding), `docs/MULTIPLAYER_READY.md` (binding from M1, made concrete in §20 here) and
`docs/SPEC.md` (the ported engine, bit-exact). What changed in 0.4 and what Chronicle code must change to conform:
§19.2 (v0.3 conformance: §19.1).*

**How to read this.** Every rule is binding unless it is tagged **[PROVISIONAL]**. A provisional rule is the answer to
code against today; it may change at the milestone named next to it, and the change will bump the contract's minor
version. Anything not covered here is the implementer's choice, **as long as it does not break §3 (numbers), §4 (RNG),
§8 (tick pipeline) or §16 (goldens)**. When in doubt, ask in the design ledger rather than inventing a fifth tier.

**Changing this contract.** Edit this file, bump the version in the header and in `chronicle/contract.h`
(`CONTRACT_VERSION_MAJOR/MINOR`), add a line to §19, and re-bless goldens in the same change if hashes move.
A major bump means old saves are refused (§15.5).

---

## 0. Ten rules to remember

1. One tick is one game minute. One game day is 1,440 ticks ≈ 30 real minutes (`time.day_length_min` = 30, i.e. time
   scale 1440 / 30 = 48×).
2. No `float`/`double` anywhere in the Chronicle library. Money, stock, opinion, population and politics use `fx`
   (Q16.16 `i32`) or `fxl` (Q47.16 `i64`).
3. All sim randomness is `rng(world_seed, entity_id, stream, key, n)`. There is no stateful global generator.
4. Every sim RNG stream has a config scalar and a salt (§13), and maps to one registry name in `schema.json`
   (lint L10/L11). Raw `rand()`/`randf()` in sim, worldgen or planners fails CI.
5. A tick runs passes. Each pass is: intents in parallel per province (read-only) → commands sorted → applied serially.
6. Entities have one 64-bit ID for life. Promoted commoners get `hash(settlement, household_slot, birth_tick)`.
7. Physics, movement and combat are **not** deterministic. They reach the sim only as **Deeds**, which are journaled.
8. The sim never writes voxels. Voxels change only through plans and explicit Events (Invariant 1 of the plan).
9. Core code knows **tags and roles**, never nouns. "grain", "sword" and "king" exist only in the theme pack.
10. The per-decade state hash of a headless run is the truth. It must be identical on 1 thread or 18, Debug or Release.

Since 0.3 (multiplayer-ready, §20): there is **no player singleton**. Players are Persons with a `PlayerSlot` row, and
every player action is a `PlayerCommand {actor_id, slot, client_seq, op, args}` that enters the same journal and
two-phase apply path as everything else.

---

## 1. Tiers and names

Two sets of names exist and they never overlap. The sim side (Chronicle, in C++) uses **World / Region / Bubble / Focus**.
The voxel side uses **Map / Sites / Field / Chunks**.

### 1.1 Simulation tiers

| Tier | Scope | Individuals simulated | Cadence | Deterministic? |
|---|---|---|---|---|
| **World** | the whole world | factions, settlements (as aggregates), households (as member lists), parties, lairs, **notables** (~2–5k on medium) | scheduler buckets (§8.2): hourly, daily, weekly-sliced, monthly, yearly-sliced | **yes** |
| **Region** | the **focus set**: the union over all players of each player's focus province plus its graph neighbours | World tier, plus household heads of every settlement in scope, plus every promoted person in scope | schedules every **10 ticks**, needs every **60 ticks** | **yes**, given the journal |
| **Bubble** | streamed full-resolution chunks around **each** player (radius `perf.bubble_radius_m`, 48 m default, up to 150 m); overlapping bubbles merge | everyone physically present (50–150 agents per bubble) | real time; agent AI at 4–10 Hz | **no** (outputs are journaled Deeds and commands) |
| **Focus** | whoever a player talks to or fights (1–20 per player) | full dialogue, memory recall, combat AI | per frame | **no** |

- **Region membership** is set by the journaled command `SetFocusProvince(slot, province)` (§17.3), one per player
  slot. A Bubble issues it when its player crosses a province border. Region scope is the union of every slot's focus
  province and its neighbours, so it is a deterministic function of the journal. Systems that take a focus (streaming,
  AI LOD, MatterSim focus, promotion "seen" tests) take a **set** of focus points, one per player (§20.4); a code path
  that reads "the" player position is a lint failure.
- **One canonical table.** A person is the same `Person` row whether they are updated weekly (World), every 10 minutes
  (Region) or per frame (Bubble/Focus). Detail level changes the update rate and which side tables are populated, never
  the object or its ID.
- Huge worlds stay cheap because far provinces run World tier only, and World-tier cost scales with
  settlements + parties + notables, not with area.

### 1.2 Voxel tiers

| Tier | What | Resolution | Lifetime | Owner |
|---|---|---|---|---|
| **Map** | worldgen grid: height, climate, biome, rivers, resources, roads, province ids | 16 m per cell (256 voxels) | whole world, built once at worldgen, road and resource fields mutable | Chronicle (C++) |
| **Sites** | plans for a place: `SiteDescriptor`, `BuildingPlan`, `DungeonPlan`, `NpcLook` | pure data | generated when a site comes within ~300 m, cached by key (§15.4) | planners (GDScript first) seeded by Chronicle |
| **Field** | `TerrainFn(x, y, z)`: Map plus the ported `fbm`/`value_noise`/`hash3` | 1/16 m, sampled on demand | stateless | VoxelWorld (C++) |
| **Chunks** | 32³ bricks inside 64³ sections; one 1/4 m LOD ring; heightfield beyond | 1/16 m (ring 1/4 m) | streamed ring around the player; edits stored as deltas | VoxelWorld (C++) |

"Field" means the terrain sampler only. MatterSim's `build_field_mesh` fields (temperature, charge, soak…) are called
**matter fields** to avoid the clash.

### 1.3 How the tiers line up

```
World   ≈ Map                     (everything; abstract)
Region  ≈ Sites within ~300 m     (plans exist, people have schedules)
Bubble  ⊆ Chunks (full res ring)  (voxels, MatterSim, real bodies)
Focus   ⊂ Bubble                  (dialogue, melee)
```

MatterSim, VoxelLiquid and VoxelConditions run only inside the Bubble. Outside it, fire, floods and weather are
**abstract** World-tier models (§12 for fire). (M0_PERF measured a coarse 1/4 m whole-region MatterSim at 10 ms/tick;
that is a possible *Bubble-ring* LOD for a later milestone, not a change to this rule.)

---

## 2. Time

### 2.1 Units (decided)

| Unit | Ticks | Notes |
|---|---|---|
| tick | 1 | = 1 game minute. Type `Tick` = `i64`, tick 0 = midnight, day 0 of year 0 of the epoch. |
| hour | 60 | |
| day | 1,440 | default ≈ 30 real minutes (`time.day_length_min` = 30 → scale 48 → 1 tick = 1.25 real s) |
| week | 8,640 (6 days) | 5 weeks per month |
| month | 43,200 (30 days) | 12 months per year |
| year | 518,400 (360 days) | |
| decade | 5,184,000 | golden-hash boundary (§16) |

- The calendar is 12 × 30 days with 6-day weeks so that every bucket divides evenly. Month and weekday **names** are
  theme data. **[PROVISIONAL until M6]**: a theme may ask for an intercalary festival week; if it does, it is added as
  a 13th "month" of 6 days and every bucket rule below still holds.
- Seasons: `time.days_per_season` (default 90 = 3 months) must divide 360; the schema lint enforces it (`divides`).
- 300 years = 155,520,000 ticks; `i64` is used anyway so nothing ever overflows.
- Calendar helpers (`year_of`, `month_of`, `day_of_month`, `dow`, `minute_of_day`) are integer functions in
  `chronicle/sim_time.h`. Nobody computes them by hand. (v0.3 accepts Track S deviation 2: the file is `sim_time.h`,
  because `time.h` shadowed the system `<time.h>` on the GDExtension include path.)
- **Pre-epoch ticks** (Track S deviation 9, accepted): `birth_tick` of people born before the epoch is negative. The
  sentinel −1 ("never") is used only by fields that are ≥ 0 whenever set (`death_tick`, `due`, `fire_started`);
  `birth_tick` has no sentinel.

### 2.2 Real time

- `time.day_length_min` (live knob, default 30, range 10–120, tested 15–60) sets real minutes per game day while walking
  around; the time scale is derived as `1440 / time.day_length_min` (48× by default, range 12×–144×). There is no
  separate `time.scale` knob.
- Travel, sleep and waiting set a compression factor (`time.travel_compression`, default: a 3-day journey ≈ 30 s real).
  During compression the Bubble is suspended and the Chronicle runs as fast as its passes allow.
- **Compression is a world-level request** (§20.6): a player submits `RequestCompression{factor, until}`; with one
  player it is granted at once (single-player auto-agrees), with 2+ players it is granted only when every connected
  slot has a matching request pending. Pause is a host setting, never a player command. The sim clock is authoritative
  on the host.
- The Bubble may keep a fractional clock (`float`, for sun angle and animation). It is not part of the contract. The
  Chronicle only ever sees whole ticks.

### 2.3 Skipping

The Chronicle never iterates empty ticks. After each tick it computes `next_due = min(next due tick of every phase,
next inbox item, next reaction)` and jumps there. Headless runs with no Region therefore advance hour by hour
(864k steps per 100 years).

---

## 3. Numbers: fixed point

### 3.1 Types (`chronicle/fixed.h`)

| Type | Storage | Meaning | Range | Use for |
|---|---|---|---|---|
| `fx` | `i32` Q16.16 | real number | ±32767.99998 | rates, ratios, multipliers, prices per unit, legitimacy, cohesion, morale, urgency, confidence-as-fraction |
| `fxl` | `i64` Q47.16 | real number, same 16 fraction bits | ±1.4·10¹⁴ | money, treasuries, stock, population totals, **every accumulator/sum** |
| `Trait` | `i8` | trait axis | −100..+100 (others invalid) | §7 |
| `Opinion` | `i16` | opinion, permille | −1000..+1000 | relationship edges |
| `Lvl` | `u8` | fraction `v/256` | 0..255 | needs, condition, confidence, salience, fire intensity |
| `Tick` | `i64` | game minutes | ≥ 0, −1 = never | all times |
| `VPos` | `i32` ×2 or ×3 | position in **voxels** (1/16 m) | ±134,000 km | party and site positions; Map cell = `VPos >> 8` |
| `TagId` | `u16` | interned theme token | 0 = none | §14 |

`fx` ↔ `fxl` conversion is a sign extension (same scale); narrowing `fxl` → `fx` **saturates**.

### 3.2 Arithmetic and rounding (decided, identical in every build)

```cpp
fx  fx_add(fx a, fx b)  = sat32((i64)a + b);                      // saturating, never wraps
fx  fx_mul(fx a, fx b)  = sat32(((i64)a * b + 0x8000) >> 16);     // round half up (toward +inf)
fx  fx_div(fx a, fx b):                                           // round half away from zero
      if (b == 0) { diag(DivZero); return a == 0 ? 0 : (a > 0 ? FX_MAX : FX_MIN); }
      i64 n = (i64)a << 16, h = (b > 0 ? (i64)b : -(i64)b) / 2;
      return sat32((n >= 0 ? n + h : n - h) / b);
fxl fxl_mul(fxl a, fxl b) = sat64(((i128)a * b + 0x8000) >> 16); // __int128
fxl fxl_div  — as fx_div in i128.
i32 fx_floor(fx a) = a >> 16;          i32 fx_round(fx a) = (a + 0x8000) >> 16;
fx  fx_sqrt(fx a)  = isqrt_u64((u64)max(a,0) << 16);              // integer bitwise isqrt
fx  fx_exp2(fx), fx_log2(fx)  — 256-entry integer tables + linear interpolation (tables are committed literals)
fx  fx_pow(fx base, fx e) = fx_exp2(fx_mul(e, fx_log2(base)))    // base > 0
```

- Right shift of negative values is arithmetic (C++20 guarantees it; the library is built with `-std=c++20`).
- Saturation is the same in Debug and Release. Debug builds also count saturations in `diag` (diagnostics are never
  hashed).
- Sums over many entities accumulate in `fxl` and are narrowed once at the end.
- Lerp: `a + fx_mul(t, b − a)`. Exponential smoothing: `s += fx_mul(alpha, x − s)`.
- Clamp helpers: `fx_clamp`, `lvl_from_fx` (`clamp(fx >> 8, 0, 255)`), `fx_from_lvl` (`v << 8`).
- **Order of operations is part of the contract**: reordering a formula moves the goldens, so it needs a re-bless.

### 3.3 Forbidden float paths

The Chronicle library (`gdx/src/chronicle/**`) must not contain `float`, `double`, `long double`, `<cmath>`, `<random>`,
`std::chrono` (except in the profiler), `rand`, `time(`, thread ids, or pointer values used as keys. A CI lint greps for
them. There are exactly three crossing points, each in one named file:

| Crossing | File | Rule |
|---|---|---|
| config text → `fx` | `chronicle/knobs.cpp` | decimal **text** is parsed with integer arithmetic (`round-half-even(digits·65536 / 10^k)`), never `strtod` |
| Bubble float → `fx` | `chronicle/ingest.cpp` | `fx_from_float_boundary(f) = (i32)floor(f·65536 + 0.5)` with saturation, applied when a Deed or command is **journaled**. The journal stores the `fx`, so replays never touch floats. |
| `fx` → display | `chronicle_gd/views.cpp` | `v / 65536.0` for views only; one-way |

Other determinism hazards that are also linted: iteration over `std::unordered_map`/`unordered_set` (use sorted
`std::map` or sorted vectors), `std::sort` with a comparator that can tie (every sort key ends with the entity ID),
reading the wall clock, and depending on WorkerThreadPool task order.

---

## 4. Random numbers (counter-based)

### 4.1 Algorithm (decided): chained SplitMix64 finaliser

```cpp
u64 mix64(u64 z) {                       // SplitMix64 finaliser (Steele/Vigna)
    z += 0x9E3779B97F4A7C15ull;
    z = (z ^ (z >> 30)) * 0xBF58476D1CE4E5B9ull;
    z = (z ^ (z >> 27)) * 0x94D049BB133111EBull;
    return z ^ (z >> 31);
}
u64 rng(u64 world_seed, EntityId entity, Stream stream, u64 key, u32 n) {
    u64 salt = knobs.salt(domain_of(stream));            // §13; 0 by default
    u64 h = mix64(world_seed ^ 0x52454C4D5F524E47ull);   // "RELM_RNG"
    h = mix64(h ^ entity);
    h = mix64(h ^ (((u64)stream << 48) | ((salt & 0xFFFFFFFFull) << 16) | (n >> 16)));
    h = mix64(h ^ key);
    return mix64(h ^ (u64)(n & 0xFFFF));
}
```

- Philox was rejected: costlier, and the sim needs one draw per decision, not bulk streams. Quality is checked by a
  PractRand smoke test over 2³⁰ outputs in CI-nightly **[PROVISIONAL: test added in M1]**.
- `key` is usually the **tick** of the pass. It may instead be a revision counter (plan revisions, §4.4) or a
  worldgen coordinate; the call site documents which.
- `n` is the draw index within one `(entity, stream, key)`. Intent functions get an `RngCursor` that holds those three
  values and increments `n` itself, so the call order inside one pure function is the only thing that matters.
- **No draw ever depends on another entity's draw count.** One extra draw for Alice never changes Bob.
- `mix64` and `rng` are exposed to GDScript as static methods of `ChronicleRng` (§17), so planners never re-implement
  64-bit multiplication in GDScript.

### 4.2 Derived draws (`chronicle/rng.h`)

| Helper | Definition |
|---|---|
| `u32 next_u32()` | high 32 bits of `rng(...)` |
| `u32 below(u32 bound)` | `(u64)next_u32() * bound >> 32` (Lemire, no rejection; bias < 2⁻³² · bound, accepted) |
| `i32 range(i32 lo, i32 hi)` | `lo + below(hi − lo + 1)` (inclusive) |
| `fx unit()` | `next_u32() >> 16` → [0, 1) in Q16.16 |
| `bool chance(fx p)` | `unit() < fx_mul(p, domain_scale)` clamped to [0, 1]; see §13.2 |
| `fx bell(fx spread)` | Irwin–Hall: `(unit()+unit()+unit()+unit() − 2.0) · spread`, range ±2·spread |
| `u32 pick_weighted(span<const fxl> w)` | cumulative sum in `fxl`, `unit()` scaled by the total, first index whose cumulative sum is greater; zero total → index 0 |
| `void shuffle(span<T>)` | Fisher–Yates with `below` |

### 4.3 Named streams

`enum class Stream : u16` in `chronicle/streams.h`. The **high byte is the domain**, the low byte the sub-stream.
Values are **append-only**: never renumber, never reuse. Each stream must be listed in §13.3 with its knobs.

```
0x00 SYS   01 ApplyOrder  02 IdSalt  03 Diag
0x01 WG    01 Height 02 Warp 03 Rivers 04 Climate 05 Biomes 06 Resources 07 SiteFounding
           08 Cultures 09 Factions 0A Roads 0B POI 0C Lairs 0D Provinces
           0E Faiths 0F Myth 10 Calendar 11 Ley
0x02 GEN   01 Name 02 Traits 03 Quirks 04 Look 05 Attributes 06 Ambition 07 Faith 08 Skills 09 Background
           0A EraName 0B AnimalTraits
0x03 DEM   01 Birth 02 Death 03 Marriage 04 Migration 05 Illness 06 Twins 07 NotableDeath
0x04 ECO   01 Production 02 Price 03 Caravan 04 RoadDecay 05 Growth 06 Trade
0x05 PPL   01 Decision 02 Opinion 03 Memory 04 Rumour 05 Schedule 06 CatchUp 07 Lie 08 Witness
0x06 POL   01 Policy 02 Succession 03 Plot 04 Diplomacy 05 War 06 Battle 07 Admin 08 Justice
           09 RevoltResponse 0A Colony 0B Verdict
0x07 INJ   01 Roll 02 Plague 03 Drought 04 MonsterMigration 05 Omen 06 Prophet 07 OreStrike 08 DarkEvent
0x08 FIRE  01 Ignite 02 Spread 03 Response 04 Rebuild 05 Casualty
0x09 MON   01 LairGrowth 02 Raid 03 Migrate 04 Spawn 05 Bestiary 06 Hunt 07 Response
0x0A QST   01 Detect 02 Beat 03 Twist 04 Director 05 Reward 06 Moot 07 Complication 08 Callback
0x0B CNT   01 SettlementPlan 02 BuildingPlan 03 Interior 04 DungeonPlan 05 NpcLook 06 Loot 07 Ageing 08 BiomePOI
           09 BiomeQuirk 0A Flora 0B Text 0C Loadout 0D MonsterLook 0E SettlementIdentity 0F ItemLook
0x0C TRV   01 Encounter 02 Weather 03 Defeat 04 News
0x0D MAG   01 NpcCaster 02 Backlash 03 Surge 04 Aptitude 05 Lore 06 Guild 07 WitchHunt
0x0E CRF   01 Variance 02 Profile 03 Repertoire 04 Feast
0x0F PLR   01 Gather 02 Farm 03 Disease 04 Gamble
```

**Domain and sub-stream limits.** Domains are `0x00..0x0F` and sub-streams `0x01..0x1F`: Chronicle's per-stream scale
table has 16 × 32 slots (`stream_slot`). 0x0F PLR is the last domain that fits; a 17th domain, or a 32nd sub-stream in
one domain, needs the slot table widened in the same change (no golden moves, it is an index).

**Registry names (v0.2).** Config, biome data and the New Game UI name streams by dotted **registry names**
(`worldgen.biome`, `fire.response`, …) declared in `data/config/schema.json → rng_streams[]`. Each registry entry
lists the `Stream` constants it covers in its `enum` field (one name may cover several constants, e.g.
`people.demography` = DEM_Birth/Death/Marriage/Illness/Twins/NotableDeath) and its `side`: `sim` (drawn by
Chronicle), `planner` (drawn by GDScript planners from a plan seed derived on the `CNT_*` constant, §4.4) or `local`
(`LocalRng`). **Every constant above appears in exactly one registry entry**, and `chronicle/src/streams.h` may only
declare constants listed here; `tools/config_lint.py` L10 enforces both. The generated table is CONFIG_SCHEMA §12.
The constants appended in v0.2 (DEM_NotableDeath, POL_RevoltResponse, and the registry gaps GEN_Background,
PPL_Witness, POL_Colony, INJ_DarkEvent, CNT_BiomeQuirk, CNT_Flora, MAG_Surge) follow the append-only rule.

**Appended in v0.3** (DESIGN_DATA_INDEX §5.2 final numbering, CRAFTING §15, GAPS §6), each with its owner and key
convention:

| Constant | Registry | Side | Entity / key |
|---|---|---|---|
| WG_Faiths 0x010E, WG_Myth 0x010F, WG_Calendar 0x0110 | `worldgen.lore` | sim | worldgen (entity 0); WG_Calendar observances key = settlement id |
| WG_Ley 0x0111 | `worldgen.ley` | sim | worldgen |
| GEN_EraName 0x020A | `history.eras` | sim | entity = faction, key = era start tick |
| GEN_AnimalTraits 0x020B | `people.animals` | sim | entity = Animal id; key `0` = row genesis (`bold`, `hot`), key = `head_index + 1` (`1..count`) = Chronicle-derived per-head Bubble seed (§6.13) |
| POL_Verdict 0x060B | `crime.verdict` | sim | entity = accused, key = trial tick |
| MON_Hunt 0x0906 | `monsters.raids` | sim | entity = party, key = tick |
| MON_Response 0x0907 | `monsters.responses` | sim | entity = site or settlement, key = tick; the other system's stream stays as `handoff_stream` |
| QST_Complication 0x0A07 | `quests.complications` | sim | entity = Situation, key = tick |
| QST_Callback 0x0A08 | `quests.callbacks` | sim | entity = Situation, key = consequence row index (QST_Fill withdrawn) |
| CNT_Text 0x0B0B | `content.text` | planner | plan seed per document owner |
| CNT_Loadout 0x0B0C | `combat.loadout` | planner | plan seed per person |
| CNT_MonsterLook 0x0B0D | `monsters.looks` | planner | plan seed from (party id, index) or the notable's id |
| CNT_SettlementIdentity 0x0B0E | `content.settlement_identity` | planner | plan seed per settlement |
| CNT_ItemLook 0x0B0F | `crafting.look` | planner | plan seed from `Item.look_seed` (CNT_Heraldry withdrawn: heraldry is `hash3(Faction.heraldry_seed, field)`) |
| MAG_Aptitude 0x0D04, MAG_Lore 0x0D05, MAG_Guild 0x0D06, MAG_WitchHunt 0x0D07 | `magic.aptitude`, `magic.lore`, `magic.guilds`, `magic.witch_hunts` | sim | aptitude: entity = person, key 0; others: key = tick |
| CRF_Variance 0x0E01 | `crafting.variance` | sim | entity = crafter, key = the crafter's craft serial |
| CRF_Profile 0x0E02 | `crafting.profiles` | sim | entity = settlement, key = profile rev |
| CRF_Repertoire 0x0E03 | `crafting.lore` | sim | entity = master, key 0 |
| CRF_Feast 0x0E04 | `crafting.feasts` | sim | entity = eater (settlement for abstract feasts), key = meal serial |
| PLR_Gather 0x0F01, PLR_Farm 0x0F02, PLR_Disease 0x0F03, PLR_Gamble 0x0F04 | `player.gather`, `player.farm`, `player.disease`, `player.gamble` | sim | entity = the acting player's Person (farm: the plot Building), key = that player's per-op serial. Drawn in P0 when the journaled command applies, so N players never share a counter. |
| TWN_Life 0x1001, TWN_Act 0x1002, TWN_Arena 0x1003 | `town.life`, `town.acts`, `town.arena` | planner (life), sim (acts, arena) | life: entity = settlement, key = business index (who keeps it, its name, its quirk); acts: entity = the acting player's slot hashed with the business, key = that slot's per-business act serial; arena: entity = settlement, key = the bout's day and number (cloud CT, `game/world/townlife/`). |
| PLR_Defeat 0x1101 | `player.defeat` | sim | entity = 0, world seed = the defeat's own draw key (world seed, slot, defeat serial hashed), key = which draw (outcome, wound, severity). Game side only (`game/scenes/valley/valley_defeat.gd`). |

**Key conventions for existing streams (v0.3):** `GEN_Background` key 1 = start date and season; `QST_Director` key 0 =
arrival start picker; `MON_LairGrowth` key = month index during play and year in epoch history, key = week for the
stir pass. New local registry entries: `dialogue.lines`, `dialogue.persuasion`, `magic.local`, `crafting.local`,
`bubble.fauna`.

Bubble-only randomness (hit variance, particles, critter wander, bark choice) uses a **local** generator
(`LocalRng`, any algorithm). It is outside the contract and may only reach the sim through a journaled Deed. It is
still parameterised: registry entries `combat.local`, `matter.local` and `bubble.local` (side `local`) name its knobs.

### 4.4 Deriving per-system and per-plan streams

- A system draws with `ctx.rng(Stream::X, entity)` inside its intent function. The context fixes `key = tick` of the
  pass. Two systems never share a stream.
- A sub-decision that needs its own independent sequence uses a different `Stream` constant (add one) rather than
  offsetting `n`.
- **Plan seeds**: `plan_seed = (u32)(rng(seed, owner_id, Stream::CNT_*, plan_rev, 0) >> 32)`. `owner_id` is the
  building, site or person; `plan_rev` increments only when the owner's history changes (rebuilt, extended, aged into a
  new condition bucket). Planners in GDScript draw from `PlanRng.new(plan_seed)`, a counter-based wrapper over
  `ChronicleRng.rng(plan_seed, 0, stream, 0, n)`. Planners never read the world seed (plan §3.3).
- **Worldgen** uses `entity = 0`, `key = (u64)cell_index` or a site index.
- **Genesis** of a person uses `entity = person_id`, `key = 0`. A person's name, look, traits and quirks are a pure
  function of their ID and their household's culture, so the baker is the same on every visit.

---

## 5. Entity IDs

### 5.1 Layout (decided)

```
 63   62 ............ 56   55   54 ........................................ 0
 [0] [ type (7 bits)    ] [H] [ payload (55 bits)                            ]
```

- Bit 63 is always 0, so IDs survive GDScript's signed `int` unchanged.
- **H = 0**: serial ID. The payload is a per-type counter starting at 1, incremented only in the serial apply phase.
  It is never reused, even after the entity dies.
- **H = 1**: hashed ID (promoted commoners only, §5.3).
- `EntityId 0` is null. `type(id) = id >> 56`, `is_hashed(id) = id >> 55 & 1`.

### 5.2 Types (append-only)

| Code | Type | Code | Type |
|---|---|---|---|
| 0 | Null | 9 | Event |
| 1 | Person | 10 | Situation |
| 2 | Household | 11 | Building |
| 3 | Settlement | 12 | Quest (instance) |
| 4 | Province | 13 | Route (road edge) |
| 5 | Faction (realms and all other factions) | 14 | Policy instance |
| 6 | Party | 15 | Lair *(reserved; lairs are currently Sites with an occupant faction)* |
| 7 | Site | 16 | Animal (owned animals: livestock, working animals, pets, mounts; §6.13, v0.3) |
| 8 | Item (unique items only) | 17–126 | reserved |
| | | 127 | Debug/test |

A player is **not** an entity type: players are Persons (type 1) with a `PlayerSlot` row (§6.11, §20.1).

Data IDs (materials, goods, biomes, cultures, quirks, roles, building types) are **not** entities. They are `u16`
registry indices (`TagId`, `GoodId` = `u8`, `BiomeId` = `u8`, `CultureId` = `u16`) assigned at theme load in sorted
token order, so they are stable for a given theme version (§14.3). (`SITE` v1 widens `Site.biome` to `u16` on the wire
while `Province.biome` remains `u8`, §6.6, §6.9.)

### 5.3 Promotion IDs (decided)

A commoner held as a household member record gets this ID when promoted:

```cpp
EntityId promoted_id(EntityId settlement, u32 household_slot, Tick birth_tick, u8 twin_index) {
    u64 h = mix64(0x50524F4D4F544521ull ^ settlement);            // "PROMOTE!"
    h = mix64(h ^ (((u64)household_slot << 8) | twin_index));
    h = mix64(h ^ (u64)birth_tick);
    return ((u64)TYPE_PERSON << 56) | (1ull << 55) | (h & PAYLOAD_MASK_55);
}
```

- `settlement` and `household_slot` are the member's **origin** (where they were born), stored in the member record
  and in the Person row. They never change when the person migrates, so the ID is stable for life.
- `household_slot` is a per-settlement counter assigned when the household is founded, never reused.
- `twin_index` (0 normally) separates siblings born on the same tick.
- The world seed is deliberately **not** part of the ID: IDs are names, not randomness. Genesis draws still use the
  world seed through `rng()`.
- **Collision** (another live Person already has the ID with a different origin; expected ~10⁻⁵ per world): retry with
  `h = mix64(h ^ k)`, k = 1, 2, … The result is recorded in the member record so it never changes afterwards.
  Promotion is a journaled command applied serially, so the retry order is deterministic.
- Anyone can compute the ID before promotion (`Chronicle.promoted_id(...)`), so the Bubble can spawn and draw an
  unpromoted extra with the same face the promoted person will have.

---

## 6. Canonical entity tables

### 6.1 Conventions

- Storage is C++ struct-of-arrays or array-of-structs at the implementer's choice. The **field list and order below is
  the serialisation and hash order** (§15, §16).
- Serial entities live in vectors indexed by payload. Hashed persons live in a sorted map. All iteration is in
  ascending ID order.
- Field tags: **[derived]** = cache recomputed after load, not saved and not hashed. **[local]** = owned by the Bubble,
  saved in the non-contract `BUBL` chunk, not hashed. **[region]** = populated only while the entity is in Region scope
  or individual; cleared (zeroed) on fold-back. **[Mn]** = a *staged* field (below).
- `PlaceRef` = an `EntityId` of a Settlement, Building, Site, Party or Province (0 = nowhere).
- `NameRef` = `{CultureId culture; u32 name_seed; EventId epithet; u32 lineage_seed; u32 parent_seed}`. Text is realised
  by the theme grammar (§14). v0.3 appended `lineage_seed` (inherited per the culture's `lineage_inherit`: paternal,
  father_name, clan, house, hold, lineage or none) and `parent_seed` (the father's `name_seed` at birth); both change
  the state hash.
- Fixed-capacity inline arrays are noted `[N]`; side tables are noted `→ Table`.
- Every row starts with `EntityId id; u32 flags; Tick created;`, omitted below.
- **Staged fields (v0.3).** A field whose system has not landed yet is *staged*: it is part of the layout but is not
  serialised until the chunk version that implements it. Present fields are always serialised **in the order listed
  here**; implementing a staged field bumps that chunk's `chunk_version` (§15.5) and re-blesses goldens. A field tagged
  **[Mn]** is expected by milestone n; untagged fields of tables Chronicle already writes are expected now (§19.1 lists
  the current gaps). This replaces the "append at the end only" reading of §18 rule 3 for staged fields; fields that
  are new to the contract are still appended.
- **Accepted M1 extensions.** Fields Track S appended after the contract fields (marked *ext* below) are accepted into
  the contract in the position shown.

### 6.2 Person

| Field | Type | Notes |
|---|---|---|
| origin_settlement, origin_household_slot, birth_tick, twin_index | `EntityId, u32, Tick, u8` | identity for hashed IDs; kept for serial too |
| death_tick | `Tick` | −1 if alive |
| sex, body | `u8, u8` | body plan token index (theme); also accepts **monster body tokens** for notable monsters (v0.3) |
| name | `NameRef` | full NameRef (§6.1), including `lineage_seed`, `parent_seed` |
| culture, faith | `CultureId, TagId` | |
| household, residence | `EntityId ×2` | residence = settlement |
| location | `PlaceRef` | coarse; exact position is **[local]** |
| party | `EntityId` | 0 if not in a party |
| role | `TagId` | core role token (§14.2), e.g. `role.ruler`, `role.artisan` |
| employer, liege | `EntityId ×2` | |
| traits | `Trait[8]` | §7.1, in that order |
| quirks | `u16[3]` | 0 = empty slot |
| attributes | `u8[5]` | Might, Grace, Wits, Presence, Vigor (0–100) |
| health | `Lvl` | 255 = whole |
| wounds | `u16` | 16 lasting-injury bits; their meanings are `data/combat/hit_zones.json` (theme names them) |
| fame, infamy | `fx ×2` | kept separate (Fable style) |
| wealth | `fxl` | coin |
| needs | `Lvl[6]` | **[region]** food, safety, rest, social, wealth, purpose |
| mood | `i8` | World-tier persons use household/cohort mood |
| ambitions | `Ambition[2]` | `{u16 template; EntityId target; fx progress; Tick since}` |
| schedule_phase, last_local_tick | `u8, Tick` | **[region]**; `SchedulePhase` (`0..7`, §11.4) and catch-up anchor |
| look_rev | `u16` | bumps `NpcLook` plan revision (wealth tier, wear, morphology) |
| tier_state | `u8` | Cohort(0, not a row) / Transient / Permanent / Notable / Player |
| office | `EntityId` | *ext*: province governed (0 = none) |
| plot | `EntityId` | *ext*: the plot Situation this person belongs to |
| spouse | `EntityId` | *ext*: mirrors the `spouse` bond edge |
| parent | `EntityId` | *ext*: dynastic parent (the one who raises the child) |
| → Info, Relationship, Skills, Membership, PlayerSlot | side tables | §6.11 |

Flags (bit values fixed in v0.3, matching the M1 code): `ALIVE 1, NOTABLE 2, HASHED 4, PLAYER 8, PERMANENT 16,
IN_BUBBLE 32, CAPTIVE 64, OUTLAW 128, COMPANION 256, HIDDEN_IDENTITY 512` (HIDDEN_IDENTITY: shapeshifters, disguises).
`PLAYER` is set exactly when a `PlayerSlot` row points at the person; code tests the flag or the slot table, never a
global "the player" id.

**Genesis traits (v0.3, CRAFTING §11 and GAPS G-44).** §7.1's genesis gains two deterministic, bounded terms and no new
draws: `t = clamp(culture_mean[t] + resource_nudge[t] + hardship[t] + bell(people.trait_spread · 25), −100, 100)`.
- `resource_nudge[t]`: weighted sum of the trait nudges of the birth settlement's top 3 resource tokens
  (`data/crafting/npc_profiles.json → resource_tendencies`), times `crafting.resource_personality`, clamped to ±10 per
  axis. It is the only resource → person term.
- `hardship[t]`: famine, war or plague events in the birth settlement within 5 years after `birth_tick` shift traits by
  the table in GAPS G-44, times `people.hardship_imprint`, clamped to ±10 per axis. Applied in closed form at genesis
  or promotion; no ongoing state.

### 6.3 Household

| Field | Type | Notes |
|---|---|---|
| settlement, household_slot | `EntityId, u32` | |
| culture, faith | `CultureId, TagId` | |
| head | `EntityId` | a Person row if individual, else 0 (head is member 0) |
| members | `Member[12]`, `u8 count` | see below |
| dwelling | `EntityId` | Building |
| wealth | `fxl` | |
| food | `fx` | days of food in store |
| mood | `i8` | cohort mood used at World tier |
| role | `TagId` | main livelihood, keys cohort summaries |
| good | `u8` | *ext*: the good the household produces (keys the economy; `GOOD_NONE` = none) |

`Member { Tick birth_tick; u8 twin_index; u8 sex; u8 age_band; TagId role; u8 flags; EntityId promoted_id; }`.
A member with `promoted_id ≠ 0` is a Person row; the member record stays as the household's pointer. Births add
members; deaths and departures remove them (emigrants travel as their member record to the new household, origin
fields unchanged).

### 6.4 Settlement

| Field | Type | Notes |
|---|---|---|
| name | `NameRef` | |
| province, site | `EntityId ×2` | |
| founded, founding_reason | `Tick, TagId` | `found.ford`, `found.crossroads`, `found.mine`, `found.shrine`, `found.harbour`, … |
| tier | `u8` | hamlet 0 … metropolis 4 |
| culture, faith, owner | `CultureId, TagId, EntityId` | owner = faction |
| stock, demand | `fxl[G]` ×2 | G = goods in the resolved `economy.goods_set` (8 for `basic8`, ≤ `MAX_GOODS` = 32); fixed per world, so no count prefix. `demand[g]` is 30-day rolling demand (including craft-input demand for `METAL`). |
| price, price_smoothed | `fx[G]` ×2 | daily spot `p = base · clamp((demand + ε) / (stock + ε), 1 / economy.price_band, economy.price_band) · (1 + ECO_Price noise)` (`ε = 1.0`, `price_band` default 4.0, noise scaled by `economy.volatility`); `price_smoothed` is EMA with α = 1/10 |
| safety, prosperity, food_security, unrest | `fx ×4` | 0..1 |
| garrison, walls | `u16, u8` | |
| x, z | `VPos` | *ext*: position in voxels |
| land, yield | `u32[G]`, `fx[G]` | *ext*: worker capacity per good (fields, pasture, woods, quarry, mines, workshops); local resource multiplier from the Map |
| next_household_slot | `u32` | *ext*: §5.3 household slot counter (never reused) |
| besieger, siege_progress | `EntityId, fx` | *ext* |
| fire | `FireState` | *ext* order, §12: `{u8 active, intensity, response, flags; fx burned; Tick started; EventId event}` |
| ruined, caravans, fire_delay | `u16, u8, u8` | *ext*: dwellings burned and not yet rebuilt; caravan parties homed here; hours before bucket chains form |
| workers | `u32[G+1]` | adults by produced good, `[G]` = non-producers. **State** (saved and hashed), accepting Track S deviation 3: it is age-banded at the last rebuild and cannot be derived at load. |
| buildings | `→ Building` list, sorted by slot **[M3]** | |
| build_queue | `BuildIntent[≤16]` **[M3]** | ordered intents exported to content |
| craft_profile | `CraftProfile` **[M5]** | CRAFTING §11: `{u16 rev; Product products[8]; u8 cuisine_quality}`, `Product = {u64 craft_key; u8 quality; u32 look_seed; u8 quirks[2]}` for blade, heavy, polearm, armour_metal, armour_soft, bow, staple_dish, remedy. Stats are never stored (recomputed from the craft key). Recomputed only as a P1 Reaction to a changed input (founding, resource strike or exhaustion, route opened or closed, best smith died or moved 20 skill points, majority culture change) and at decade compaction; tie-breaks on `CRF_Profile` (key = rev). State, because inputs drift between recomputes. |
| cohorts | `Cohort[≤16]` **[derived]** | `{TagId role; u32 count; i8 mood}`, rebuilt daily from households |
| population, households | `u32`, `EntityId` list **[derived]** | |

**Local settlement price table & basic-8 wire order (v0.4, M4).** Under `economy.goods_set = basic8` (`G = 8`),
`stock[G]`, `demand[G]`, `price[G]`, `price_smoothed[G]`, `land[G]`, `yield[G]` and `Party.cargo[G]` are indexed in
canonical `Good` order (`chronicle/src/core_tokens.h`, storage and hash order):

| Index | Core token | Core tags (`kGoodTags`, §14.2) | Base price (`fx`) | Fantasy theme id (`STRUCTURES.md §9.1`) |
|---|---|---|---|---|
| 0 | `STAPLE` | `food` | 1.0 | `grain` |
| 1 | `FARE` | `food` | 1.5 | `meat_fish` |
| 2 | `FUEL` | `fuel`, `build` | 1.2 | `timber` |
| 3 | `BUILD` | `build` | 2.0 | `stone` |
| 4 | `METAL` | `metal` | 4.0 | `iron` |
| 5 | `TOOL` | `tool`, `military` | 8.0 | `tools_weapons` |
| 6 | `CLOTH` | `cloth` | 3.0 | `cloth` |
| 7 | `LUXURY` | `luxury` | 20.0 | `luxury` |

Daily P5 economy (`OP_ECO_DAY`) updates all four arrays atomically per settlement and emits `PriceShock` (`payload[0] =
good_index`) on sharp spikes. The read-only `ChronicleView.prices(settlement)` feed (§17.2) is the single wire source
for the M4 `market_cross` `price_board`, shop pricing (GAPS G-55) and `dialogue/topics.json → prices`; the Bubble never
computes independent local prices.

### 6.5 Building

`settlement, site: EntityId; slot: u16; type: TagId; lot: VPos[4] (x0,z0,x1,z1); storeys: u8; condition: Lvl;
burn: Lvl; owner: EntityId; built: Tick; plan_rev: u16; archetype_version: u16; history: BuildingMark list (append-only);
style_culture: CultureId; district: u8` **[M3]** (`BLDG` v1, canonical field order).

- **Flags** (`u32` bitmask, fixed in v0.4): `RUINED 1, BURNING 2, UNDER_CONSTRUCTION 4, ABANDONED 8, FIREBREAK 16,
  WELL 32` (water source for bucket chains), `CLEARED 64` (`BF_CLEARED`, adopted from M1_TRACK_S §11).
- **`BuildingMark` (`history` rows, v0.4, adopted from M1_TRACK_S §10).** Each row is
  `BuildingMark { EventId event; Tick tick; u8 change; u32 detail; }`, append-only; appending a mark increments
  `plan_rev`. `event` is the `EventId` recorded for the change, or the proximate settlement Event it answers (e.g.
  `FireStarted` for a partial rebuild, `FireContained`/`BuildingBurned` for fire damage), or `0` when no standalone
  Event exists yet (founding, growth, abandonment, expansion, household reoccupation/conversion).
  - `change` (`u8`, `BuildingChange`, append-only): `0 founded, 1 built, 2 expanded, 3 burned, 4 rebuilt, 5 abandoned,
    6 converted, 7 reoccupied, 8 demolished, 9 cleared`.
  - `detail` (`u32`, change-specific): `expanded` = new `storeys`; `converted` = previous `type` (`TagId`);
    `abandoned`, `reoccupied`, `built` (on a reused cleared plot) and `cleared` = serial of the household `EntityId`
    (`0` if none); all other changes = `0`.
- **`BF_CLEARED` (`= 64`) and cleared-plot reuse (v0.4, adopted from M1_TRACK_S §11).** When `OP_FIRE_END` clamps
  `Settlement.ruined` to the settlement's living household count, the dropped ruined dwellings are cleared away (empty
  ruins outermost-slot first, then occupied ruins of the poorest households): `RUINED | FIREBREAK | BURNING |
  ABANDONED` are cleared, `CLEARED` (`64`) is set, `owner = 0`, `condition = 0`, `burn = 0`, and a `cleared`
  (`change = 9`) mark is appended referencing the `FireContained` event. The row keeps its `slot` and `lot`. When a
  settlement houses a new household, it tries vacant standing dwellings first (same kind, then other kind converted),
  then **reuses the first `CLEARED` plot** (clearing `CLEARED`, resetting `storeys = 1`, `condition = 255`, `burn = 0`,
  `built = tick`, `style_culture = household.culture`, appending `built`), and allocates a new spiral plot only when no
  vacant or cleared plot exists.
- `type` is the TagId `bt.<id>` of a STRUCTURES type (content reads types); its **role** is a §14.2 building role (the
  sim counts roles). `seat` counts as `hall` for role counts.
- `style_culture` (v0.3, STRUCTURES §12): the builder's culture at build time, for conquest layering; a conquered
  town keeps old buildings in the old style. `district` (v0.3): district index from the SettlementPlan.
- `owner` may be a player's Person: a player-built structure registers as a Building row with that owner (GAPS G-1),
  so Chronicle can tax, raid or burn it.
- **Conversions and burn events (v0.4, adopted from M1_TRACK_S §10).** Once `build_queue` (`BuildIntent{convert}`,
  §6.11) and per-building `FIRE_Spread` (§12) land, `convert` intents emit `BuildingConverted` and per-building
  `burn = 255` emits `BuildingBurned`. While `build_queue` is staged and fire runs at the settlement-abstract tier,
  dwelling conversions on reoccupation (`cottage ↔ farmstead`) and abstract-fire building burns record `converted` /
  `burned` `BuildingMark` rows without emitting standalone per-building events.
- **Building & cross-settlement lot invariants (v0.4, adopted from M1_TRACK_S §11).** Every living household owns
  exactly one non-`CLEARED` dwelling in its own settlement (`Household.dwelling` ↔ `Building.owner`); `slot` is
  contiguous `0..n−1` per settlement; the count of standing `RUINED` dwellings equals `Settlement.ruined`; every
  building's `lot` lies inside its `Site.footprint`; and **no two `Building.lot` rectangles anywhere in the world may
  overlap (`a.x0 < b.x1 && b.x0 < a.x1 && a.z0 < b.z1 && b.z0 < a.z1` is false for every pair across all settlements:
  `lot_overlaps() == 0`)**.

### 6.6 Province

`name: NameRef; owner: EntityId (faction); capital: EntityId; settlements: EntityId list (sorted); neighbours:
EntityId list (sorted); resources: fx[5] (fertility, ore, fish, timber, stone); danger: fx;` *ext:* `plague_until,
drought_until: Tick; plague_event, drought_event: EventId; biome: u8 (dominant biome class)`; then `biome_share:
u8[≤8] {BiomeId, share}` **[M3]**`; weather_today: u8 (TagId index)` **[M4]**`; lairs: EntityId list` **[M5]**`;
region_flag: u8 [derived]`.
The Map cells of a province are the Map's per-cell `province` field (the Map regenerates from seed and knobs, §15.2),
so the M0 `cells: CellRange list` field is dropped. Provinces are the **intent-parallel partition** (§8.3).

### 6.7 Faction (realms and every other faction)

| Field | Type | Notes |
|---|---|---|
| kind | `u8` enum | Realm 0, VassalHolding 1, Guild 2, Cult 3, Order 4, BanditCompany 5, Colony 6, CityState 7, MonsterTribe 8 |
| name, culture | `NameRef, CultureId` | |
| faith | `TagId` **[M7]** | |
| parent | `EntityId` | liege faction; depth ≤ 2 in v1 |
| leader, heir | `EntityId ×2` | |
| government, succession_law | `TagId, u8` | succession: Primogeniture 0, Elective 1 (v1); `strongest_claim` is v2 only (until then its weight folds into Elective) |
| policies | `EntityId[6]` **[M7]** | Policy instances |
| treasury | `fxl` | |
| legitimacy, cohesion, admin_capacity, admin_load | `fx ×4` | |
| holdings | Settlement ID list (sorted) | provinces held are derived from their settlements |
| wars, claims | sorted side lists: wars `{EntityId other; u8 kind; Tick since; EventId cause}`, claims `EntityId` | |
| capital, army, plot | `EntityId ×3` | *ext* |
| war_weariness | `fx` | *ext* |
| last_succession | `EventId` | *ext* |
| origin | `EntityId` | *ext*: realm it seceded from |
| treaties | sorted side list, same row as wars | *ext* order (marriage pacts and every later treaty kind) |
| heraldry_seed | `u32` **[M3]** | heraldry is `hash3(heraldry_seed, field)` through the culture's weights; no stream |
| faith_patron | `u16` **[M7]** | v0.3 (CULTURES): patron deity index in the faction's faith |
| → Membership | side table `{person, rank u8, joined Tick}` **[M7]** | players hold ranks here like anyone else |
| → Standing | side table `{faction, person, standing: fx}` **[M7]** | v0.3: replaces the M0 field `standing_with_player`, which assumed one player. One row per (faction, player Person); notables may get rows too. |

### 6.8 Party

`kind: u8 (Army 0, Caravan 1, Warband 2, MonsterPack 3, Pilgrims 4, Refugees 5, Patrol 6, PlayerParty 7); owner:
EntityId; leader: EntityId; notables: EntityId list` **[M4]**`; troops: {TagId type; u16 count}[≤6]; pos: VPos(x,z);
route: Route EntityId list` **[M8]**`; route_ix: u16` **[M8]**`; goal: PlaceRef; order: u8; speed: i32 voxels/tick;
strength: fx` **[M4]**`; morale, supplies: fx; home: PlaceRef;` *ext:* `cause: EventId; cargo: fxl[G]; depart, arrive:
Tick` (caravans: the current leg; position is interpolated). Flags (`u32`): `ALIVE 1`.

- **Orders** (v0.3 numbering = the M1 code, then appended): Idle 0, Trade 1, Return 2, Travel 3, Siege 4, Raid 5,
  Patrol 6, Flee 7, Escort 8, Hunt 9.
- **Troops** `type` is a TagId that accepts role tokens and **species tokens** (monster packs, v0.3). A party with one
  troop type has one row (M1–M3 stores a single `u32` troop count until multi-type rows land).
- **Caravan cargo & leg wire format (v0.4, M4).** A `Caravan` (`kind = 1`) is a persistent party homed at `home`
  (up to `min(settlement.tier, 3)` per settlement, rate scaled by `economy.caravan_density` on `ECO_Caravan`; `leader`
  is a promoted merchant master):
  - `cargo[G]` (`fxl[G]`, no count prefix) uses the canonical `Good` index order of §6.4 (`0..7` for `basic8`). Every
    unit in `cargo[g]` is deducted from the departing settlement's `stock[g]` on `OP_CARAVAN_DEPART` (outbound `order =
    Trade`) or `OP_CARAVAN_ARRIVE` (return cargo when flipping to `order = Return`), and added to `goal.stock[g]` on
    arrival; `cargo` is all zero while `order = Idle`.
  - **Leg & position interpolation:** while `order ∈ {Trade, Return}`, `pos (x, z)` is the **leg origin** (anchor of
    `home` on `Trade`, anchor of the remote settlement on `Return`), `goal` is the leg destination `Settlement`,
    `depart` is leg start tick, and `arrive = depart + 1440 + dist(origin, goal) / speed` (1 day loading + travel at
    default `speed = 400` voxels/tick ≈ 1.5 km/h). The canonical world position at tick `t` is deterministic integer
    interpolation: `pos` if `t ≤ depart`, `settlement(goal).pos` if `t ≥ arrive`, else `pos + (goal_pos − pos) · (t −
    depart) / (arrive − depart)` (64-bit integer arithmetic). When `order = Idle`, `pos = home.pos`, `goal = 0`, and
    `arrive` is the earliest next departure tick (2-day refit after return; 30-day rebuild cooldown after
    `CaravanLost`). (When multi-hop `route`/`route_ix` lands at M8, `pos` and `goal` step edge by edge along `route`.)
  - **M4 encounter, escort & raid hooks:** the Bubble spawns an in-transit caravan at its interpolated position with
    wagon load matching `cargo[]`, guards matching `troops`/`strength`, and escorts/passengers in `notables`. Plunder
    or physical destruction reaches Chronicle as `Theft`/`Kill` Deeds or `OP_CARAVAN_LOST`, emitting `CaravanLost`
    (`payload[0] = floor(cargo_value)`), zeroing `cargo`, and rolling master survival on `ECO_Caravan`; a successful
    escort emits `Escort` Deed / `CaravanRecovered`.
- A `PlayerParty` has the player as leader; with several players each slot leads its own PlayerParty, or one leads and
  the others are `notables` of it.

### 6.9 Site

`kind: TagId (core site role, §14.2); biome: u16 (widened BiomeId on the SITE v1 wire); cell: VPos(x,z); footprint: VPos[4]; plan_seed: u32;
plan_rev: u16; archetype_version: u16; condition: Lvl; occupant: EntityId (faction); threat: fx; population: u16;
dark: u8 (bitmask: execution, burial, mass_grave, battlefield, plague, torture, cult)`; `history: EventId list`;
v0.3 appended: `hoard_value: fxl` (drake hoards, MONSTERS); `sanctity: fx` (abstract, −1..+1; QUESTS, MAGIC);
`last_entered_tick: Tick` (−1 = never; `unexplored_ruin` opportunities); `stage: u8` **[derived]** (lair stage 0–4
from population / capacity, MONSTERS). The whole table is **[M3]** (`SITE` v1, canonical field order).
Settlements, dungeons, lairs, ruins, shrines, battlefields, gallows, crypts and POIs are all Sites. Dark places are
first-class Sites (owner decision 3). How much gore they show is decided at surfacing, not in the sim (§14.4).

- **Settlement Site conventions (v0.4, adopted from M1_TRACK_S §10–§11).**
  - `biome`: `SITE` v1 widens `Site.biome` to `u16` (2 bytes) on the wire (whereas §5.2 `BiomeId` and `Province.biome`
    in `PROV` are `u8`), storing the core `BiomeClass` (`water 0, meadow 1, forest 2, upland 3, mountain 4, wetland 5`)
    while the Map is class-based; the theme maps it to a registry biome id in `SiteDescriptor` (which exposes both
    `biome_class` and `biome`).
  - For `kind = settlement` Sites, `Site.population` and `Site.threat` remain `0` because the owning `Settlement` row
    holds authoritative population and security; non-settlement Sites (lairs, camps, dungeons) populate them.
  - **Cross-settlement lot invariant (`lot_overlaps() == 0`):** settlement plots are placed on a 16 m (`256`-voxel)
    square spiral around `Site.cell`, skipping road corridors toward route neighbours and skipping any plot whose lot
    would overlap an existing lot of **any** settlement (maintained via a `[derived]` 256-voxel bucket index and
    per-settlement cursor; serial, deterministic). `Site.footprint` is the tight bounding box of the settlement's own
    lots, and `lot_overlaps() == 0` is a binding invariant across the entire `Building` table and every exported
    `SiteDescriptor` (§6.5, §17.2).

**Player-hamlet path (GAPS G-1, v0.3).** Outside any settlement, when 3 or more Buildings owned by players stand within
one Map cell's 8-neighbourhood and one of them has the `hearth` flag, the next daily pass emits a `found` BuildIntent
(`cause` = the event of the last building's completion). Applying it creates a Site (`kind = settlement`) and a
Settlement (`founding_reason = found.player_hamlet`, `owner` = the founding players' faction or 0, tier hamlet) and
re-points those Buildings at it. From then on it is an ordinary settlement: migration (`systems.migration`) can bring
settlers, and it can be taxed, raided or burned.

### 6.10 Item (unique items only)

`base: TagId; material: u16 (MatterSim material id via theme); quality: u8; count: u16; maker: EntityId; holder:
PlaceRef or Person; owner_of_record: EntityId (theft tracking); durability: u16; enchant: u32 (reserved);
history: EventId list`; v0.3 appended (CRAFTING §13): `craft_key: u64; look_seed: u32; quirks: u8[2]; origin:
EntityId (settlement whose profile or forge made it); made: Tick; corrosion: u8; wear_flags: u8 (dented, soaked,
burned, broken); freshness: Lvl`. `durability` is CRAFTING's "condition". The table is **[M5]**.
Commodity goods are never entities; they are `fxl` stocks.

- **Stats are never stored.** They are recomputed from `craft_key` (+ material, quality, quirks) by the pure craft
  function, so records stay small and reproducible. `crafting.max_quirks` ≤ 2 because `quirks` is `u8[2]`.
- **One item model, bounded promotion.** Every non-commodity item is first a ~40-byte **item record** (the same fields
  minus `history` and `holder`) in a **per-player item ledger** (`LDGR` chunk, §15.2): host-authoritative, keyed by
  player slot, outside the state hash, written by the same versioned delta encoders as saves (§20.5). A record becomes
  an Item **entity** only when it matters to someone else: it is the instrument of a Deed (promoted at Deed
  submission), it leaves a player's hands into the world and is fine or better, masterwork or quirked, it is given to or
  taken from a notable, a quest names it, or it is an heirloom older than 30 years. Crafting alone never promotes.
- **Caps:** at most `crafting.promoted_cap` (default 64) promoted Items whose last link is a given player, and at most
  `crafting.settlement_item_cap` (default 8) held by NPCs per settlement. Over a cap, the least recently referenced
  item that no live Event, Quest or notable names is demoted back to a record (its EventIds are kept). Items named only
  by compacted events demote at decade compaction. Promotion and demotion are journaled `Promote`/`Demote` entries.

### 6.11 Side tables

| Table | Row | Caps |
|---|---|---|
| **Info** (facts, memories and rumours: one model) | `{holder, event: EventId, subject: EntityId, source: EntityId, confidence: Lvl, valence: i8, salience: Lvl, hops: u8, distortion: u8, learned: Tick}`. A memory is a row with `hops = 0`. Serialised per holder (§15.2 `INFO`), so `holder` is implicit; `source`, `confidence` and `distortion` are **[M2]**. | notables and anyone who met a player: 32; others: 4 memories + 8 active facts. **[PROVISIONAL until M2]**: the M1 World tier keeps 8 per person. Eviction: lowest `salience·confidence`, then oldest, then lowest event ID. |
| **Relationship** (directed) | `{from, to, opinion: Opinion, familiarity: Lvl, bonds: u16}`. Serialised per `from` (§15.2 `RELN`), so `from` is implicit. Bond bits: kin 1, spouse 2, rival 4, oath 8, debt 16, lover 32, mentor 64, liege 128, companion 256, life_debt 512 (v0.3: the `rescued` defeat outcome) | ~30 per notable (`people.relationship_cap`); **[PROVISIONAL until M2]**: 16 in the M1 World tier. Eviction: lowest `|opinion|·familiarity`, never kin/spouse/oath/life_debt |
| **Skills** **[M2]** | `{person, skill: u8, level: u8, xp: u16}`; skill indices in §14.2 | notables, companions, players |
| **Situation** | `{id, kind: u8, wanting: EntityId[3], subjects: EntityId[3], place: PlaceRef, urgency: fx, due: Tick, stakes: fx, causes: EventId[2], state: u8, event: EventId` (*ext*: the event that opened it)`, predicate: {op u16, target EntityId, field u16, cmp u8, value fx}` **[M4]**`, subkind: TagId, strikes: u8, ladder: u8` **[M4]**`}`. v0.3: `subkind` carries the cross-area subkinds (`witch_trial`, `licensing_raid`, `lair_threat`, the `opportunity` subkinds…; registry `data/quests/situation_kinds.json → cross_area_subkinds`), `strikes` counts failed approaches, `ladder` indexes the clock ladder (`data/quests/clocks.json`). Kinds below. | |
| **Quest** **[M4]** | `{situation, giver, player, beat: u16, twist: u16, approach_stakes: fx[4], state, variant: u8, credit: u8}` + side list `QuestPredicate[≤4]` (same shape as the Situation predicate). `player` is the accepting player's Person (any slot); `credit` is the shared-credit share of the other players and allies. | |
| **BuildIntent** **[M3]** | `{seq, kind: u8, type: TagId, slot, cause: EventId}`; kinds: found 0, build 1, upgrade 2, repair 3, rebuild 4, raze 5, wall 6, **convert 7** (v0.3: same footprint, new type; mansion → tenement, temple re-dedication, house → plague house, a seized guildhall; emits `BuildingConverted`, history keeps the old type) | |
| **PlayerSlot** (v0.3, §20.1) | `{slot: u8, person: EntityId, joined: Tick, focus_province: EntityId, last_client_seq: u32, flags: u8}`; flags: HOST 1, ACTIVE 2 (has a body in the world). Rows sorted by `slot`. | `slot` 0..N−1; N is a host setting (1 in the initial release) |
| **Standing** **[M7]** | `{faction, person, standing: fx}` (§6.7) | one row per (faction, player) plus notables on demand |

<!-- enum SituationKind -->
```
SituationKind (u8, append-only; data/quests/situation_kinds.json core_index must match)
   0 shortage          1 feud              2 threat            3 debt
   4 missing_person    5 succession        6 plot_forming      7 caravan_missing
   8 ambition_blocked  9 heresy           10 siege            11 lost_item
  12 fire             13 opportunity
```

- `fire` (12) is contract-owned (§12); at the World tier fire is abstract settlement state and opens no Situation; Region
  and quest code open one when a player can act on a fire.
- `opportunity` (13, accepted v0.3) is the lure kind: subkinds `treasure_rumour`, `contest`, `unexplored_ruin`,
  `pilgrimage`, `bounty`. Rate: `quests.lure_rate`.
- Requested but **not accepted yet**: `apprenticeship` (CRAFTING §16). Until QUESTS defines it, an apprenticeship is
  `ambition_blocked` with the player as `wanting` and subkind `apprenticeship`.
- Defeat outcomes map onto existing kinds (`data/combat/defeat.json` is canonical): robbed → `lost_item`, debt →
  `debt`, captured → `missing_person` (subject = the defeated player), rescued → `debt` plus a `life_debt` bond and a
  callback; `none` is a fixed brawl result.

### 6.12 Event (the log)

| Field | Type | Notes |
|---|---|---|
| id | `EventId` (type 9, serial) | strictly increasing in apply order; never reused |
| tick | `Tick` | |
| kind | `u16` core `EventKind` | the enum below (append-only) |
| subkind | `TagId` | theme detail (which spell, which crime, which policy tag) |
| place | `PlaceRef` | |
| actors | `{EntityId id; u8 role}[4]` | roles: agent 0, victim 1, target 2, beneficiary 3, witness 4, instrument 5 |
| causes | `EventId[2]` | 0 = none; see §9.2 |
| magnitude | `fx` | system-defined 0..∞ |
| base_importance | `fx` | magnitude × fame × rarity; **proximity to a player is applied at view time only** (per viewing player) |
| payload | `i64[2]` | kind-specific (e.g. old/new condition, goods id and amount) |
| flags | `u16` | SECRET 1, WITNESSED 2, TRACED 4, DEED 8, PLAYER_INVOLVED 16, FABRICATED 32 (a lie), GORE 64 (surfacing hint) |
| origin | `u8` | Chronicle 0, BubbleDeed 1, PlayerCommand 2, Injector 3 |
| deed_kind | `u16` | v0.3: the `DeedKind` (§10.1) when `kind = Deed`, else 0. Appended, so `EVNT` bumps its chunk version. |

`PLAYER_INVOLVED` means *any* player Person is an actor; which player is read from the actors, never from a global.

<!-- enum EventKind -->
```
EventKind (u16, append-only; 0-46 are the M1 Chronicle values)
   0 None                 1 Founded              2 Death                3 Succession
   4 WarDeclared          5 Peace                6 Battle               7 SettlementCaptured
   8 Annexed              9 PlotFormed          10 PlotJoined          11 PlotRevealed
  12 Execution           13 Exile               14 Revolt              15 RevoltRecognised
  16 RealmFell           17 Famine              18 PriceShock          19 Plague
  20 Drought             21 OreStrike           22 TierChange          23 DebugNudge
  24 ArmyRaised          25 ArmyDisbanded       26 CapitalMoved        27 NotableArrived
  28 OfficeGranted       29 PlotAbandoned       30 SuccessionCrisis    31 Married
  32 Birth               33 FireStarted         34 FireFought          35 FirebreakCut
  36 FireContained       37 BuildingBurned      38 Rebuilt             39 CaravanLost
  40 Promoted            41 FellInBattle        42 MarriagePact        43 Sacked
  44 AllianceCall        45 ColonyFounded       46 ColonyJoined
  47 Deed                48 AmbitionFulfilled   49 AmbitionThwarted    50 InjectorStarted
  51 SituationOpened     52 SituationClosed     53 SiteCleared         54 Seizure
  55 ThreatEscalated     56 CaravanRecovered    57 Reconciled          58 Judgement
  59 FeudEscalated       60 DebtForgiven        61 DebtCollected       62 MissingPresumedDead
  63 Pardon              64 Riot                65 PlagueEnded         66 FactionDissolved
  67 Purge               68 Rite                69 Burial              70 Expulsion
  71 ContestWon          72 PolicyEnacted       73 PolicyRepealed      74 BountyPosted
  75 ExecutionScheduled  76 Harvest             77 EraBegan            78 EraEnded
  79 GuildSchism         80 LicenceIssued       81 LicenceRevoked      82 WitchTrial
  83 TomeFound           84 SpellDiscovered     85 Duel                86 Brawl
  87 Rout                88 MonsterRaid         89 Flood               90 Shipwreck
  91 BuildingConverted   92 Crafted             93 Feast               94 FeastSickness
  95 TechniqueLearned    96 PatternWritten      97 Trial               98 Verdict
  99 Election           100 Inheritance        101 Massacre           102 PlayerJoined
 103 PlayerLeft
```

Who asked for what (v0.3): 47–51 complete the M0 examples and §9.1 ("every Situation opened or closed"); 52–71 QUESTS
(`SituationClosed` payload = outcome and approach); 72–76 DIALOGUE (`PolicyEnacted`/`PolicyRepealed` carry the
policy tag as `subkind`; QUESTS' `Policy(subkind)` uses them); 77–78 CULTURES; 79–84 MAGIC (`SpellDiscovered` is
emitted for players only, for the journal); 85–87 COMBAT; 88–90 MONSTERS; 91 STRUCTURES; 92–96 CRAFTING (`Crafted`
only for masterworks or the first appearance of a quirk per player); 97–100 GAPS (trials G-19, elections G-45,
inheritance G-21); 101 §14.4 dark events; 102–103 §20.

**Aliases** (names used in design docs and data that are *not* separate kinds): `PeaceMade` = Peace (5); `Marriage` =
Married (31); `NotableDeath` and `PlagueDeath` = Death (2) with a rank condition or with `causes[0]` = the Plague
event; `Killed`, `Theft`, `Arson`, `Rescue`, `Desecration`, `BuildingDamaged` = `Deed` (47) with that `deed_kind`.

### 6.13 Animal (v0.3; herd/flock wire format pinned in v0.4, GAPS G-25 and G-7) **[M4]**

Owned animals that someone can see, steal, ride or mourn: town livestock herds/flocks and named beasts as agents (M4),
mounts (M8), pets (M11). Unpromoted wild fauna and monsters are not Animals (they are Bubble agents governed by
`monsters.fauna_density` / `bubble.fauna`, and monster `Party` rows).

| Field | Type | Notes |
|---|---|---|
| species | `TagId` | content token (stable id; display name in the theme) |
| kind | `u8` | livestock 0, working 1 (dog, cat, draught), mount 2, pet 3 |
| owner | `EntityId` | Person, Household or Settlement; a player's Person for player animals |
| home, location | `PlaceRef ×2` | home = stable, byre, barn, pen or property Building/Site; location = coarse current place (exact position is **[local]**) |
| name_seed | `u32` | named animals only (pets, mounts, the goose that guards the bridge); `0` = unnamed. Wire-pinned bare `u32 name_seed` in `ANML` v1 (matching `SETL`/`PROV` and `animal(id)`), not the 5-field `NameRef` tuple; theme grammar uses the `owner`/home settlement's culture |
| birth_tick, death_tick | `Tick ×2` | `death_tick = −1` while alive (`count > 0`) |
| bold, hot | `Trait ×2` | the two temper axes reused from §7.1 (fear near fire and monsters, biting, bolting); row genesis draws on `GEN_AnimalTraits` (`people.animals`, `entity = animal.id, key = 0`) with `people.trait_spread` |
| health | `Lvl` | mean health for a herd/flock row (`255` = whole) |
| value | `fx` | per-head market value in coin (theft and sale; total herd value = `fxl_mul(value, fxl_from_int(count))`) |
| count | `u16` | v0.4: head count (`1` for individual mounts, pets, working or named animals; `1..255` for a `HERD` livestock herd/flock row; `0` when wiped out and `ALIVE` cleared) |

- **Flags (`u32`, fixed in v0.4):** `ALIVE 1, STOLEN 2, IN_BUBBLE 4, COMPANION 8, HERD 16` (grouped livestock
  herd/flock row with `count ≥ 1`; individual animals have `HERD = 0` and `count = 1`), `PENNED 32` (sheltered in
  byre/stable/pen vs grazing outside).
- **Herd/flock & Bubble semantics (v0.4).** A farmstead or herder household's town livestock lives as one canonical
  `ANML` row per `(owner, species)` with `kind = 0` and `HERD` set, so World/Region state stays compact while the Bubble
  materialises up to `count` agents around `location` (capped by host `machine` budgets). Per-head visual/temper
  variation (for `head_index ∈ 0..count−1`) is derived by Chronicle on the sim side as
  `head_seed = (u32)(rng(world_seed, animal.id, GEN_AnimalTraits, head_index + 1, 0) >> 32)` — using
  `key = head_index + 1` (`1..count`) so `key = 0` stays exclusively reserved for row genesis (`bold`, `hot`), with no
  new stream. Per §4.4, the Bubble never reads `world_seed`; Chronicle exposes the derived `u32` seed via
  `animal(id).plan_seed` (`head_index = 0`, i.e. `key = 1`, **[derived]** and not saved in `ANML` v1) and
  `animal_head_seed(animal, head_index)` (§17.2), which the Bubble passes to `ChronicleRng.plan_rng(head_seed)`. Taking
  one or more heads without consent submits a `Theft` Deed (`targets[0] = animal.id`, `payload[0] = species`,
  `payload[1] = heads_taken`; a mount theft also opens `lost_item`); monster raids (`MonsterRaid`) or partial theft
  decrement `count`, clearing `ALIVE` and setting `death_tick` only when `count` reaches `0`.
- **Wire format (`ANML` v1).** Contract chunk (hashed), positioned in §15.2 table order (after `ROUT` and before `PSLT`,
  i.e. immediately after `SITU`/`QUST` while `POLI`/`ROUT` are staged): `u32 row_count`, followed by rows in ascending
  `EntityId` (entity type 16, serial, H = 0). Each row is **76 bytes fixed width (16 little-endian scalars)** — the
  standard row prefix followed by the table fields in exact order:
  `EntityId id (u64); u32 flags; Tick created (i64); TagId species (u16); u8 kind; EntityId owner (u64); PlaceRef home (u64); PlaceRef location (u64); u32 name_seed; Tick birth_tick (i64); Tick death_tick (i64); Trait bold (i8); Trait hot (i8); Lvl health (u8); fx value (i32); u16 count`.
  Specifically, `ANML` v1 serialises bare `u32 name_seed` (4 bytes, matching `SETL`, `PROV`, and `animal(id).name_seed`,
  omitting the other `NameRef` fields `culture`/`epithet`/`lineage_seed`/`parent_seed`). Delta-encoded in `DLT2`
  (§20.5) as an append-only dense table keyed by `Animal.id` (`F = 16` scalars per row).

---

## 7. Personality

### 7.1 The 8 traits (exactly these, in this order)

Stored as `Trait` (`i8`), −100..+100, positive pole first. Index order is the storage and hash order.

| # | Axis (+ / −) | Drives |
|---|---|---|
| 0 | **Bold / Timid** | combat stance (Press vs Guard), flee threshold, risk weight in decisions (rebellion, adventure, raids), firefighting role (Bold enters burning houses and leads bucket chains; Timid saves belongings or flees), willingness to confront the player |
| 1 | **Kind / Cruel** | mercy vs execution, treatment of captives and debtors, use of gallows and torture (dark events), charity and alms, approval of the player's violent deeds, NPC harmful-spell gating |
| 2 | **Honest / Deceitful** | lying in dialogue (FABRICATED facts), rumour distortion added per hop, quest-giver lies (beat template), bribe acceptance, trade fraud, keeping treaties |
| 3 | **Greedy / Generous** | price markup, theft and smuggling, tolls and tax policy, gifts, caravan arbitrage aggressiveness, looting; looks (rings, well-fed) |
| 4 | **Pious / Profane** | tithes and temples, sanctity use, reaction to necromancy, heresy and desecration of crypts, pilgrimages, policy preferences |
| 5 | **Ambitious / Content** | ambition generation rate, office-seeking, plotting, marrying up, migrating to cities, starting businesses |
| 6 | **Loyal / Fickle** | plot recruitment resistance, desertion, betrayal, companion leaving, contribution to faction cohesion, oath bonds |
| 7 | **Hot / Calm** | escalation speed, brawls and duels, opinion swing size, decision noise temperature, casting in anger, panic in fires |

- **Genesis**: `t = clamp(culture_mean[t] + resource_nudge[t] + hardship[t] + bell(people.trait_spread · 25), −100, 100)` from `GEN_Traits` (the two v0.3 terms are deterministic and bounded, §6.2). Children
  of two individual Persons: `t = (parent_mean + fresh_draw) / 2` (integer, rounding toward zero). Hashed commoners
  never blend parents, because their parents' individuality depends on where the player has been.
- **Decision utility** (`PPL_Decision`): `score = base + Σ_t fx_mul(w_t, t/100) + needs_term + opinion_term +
  ambition_term + noise`, `noise = bell(people.decision_noise · (1 + max(Hot,0)/100) · 0.1)`. Weights `w_t` are data in
  the action template. Ties broken by template ID.
- **Opinion drift** (weekly): compatibility is `Σ_t sign-agreement` over traits where both |t| ≥ 30, with data-table
  weights (Kind–Cruel and Honest–Deceitful repel strongly; shared quirks attract).
- Curiosity and vanity are **quirks**, not axes (plan §7.2). No ninth axis may be added without a major contract bump.

### 7.2 Quirks

- `u16` IDs from the theme registry `quirks/*.json`: `{token, category, effects[], visible: bool, conflicts[], weight}`.
- Core understands only these **effect tags** (append-only): `fear(tag)`, `love(tag)`, `hate(group_tag)`,
  `habit(anim_tag)` (a visible idle: hum, sing, whittle), `vice(tag)` (gambling, drink → debt and brawl weights),
  `secret(tag)` (secret heretic, hidden lover → Situation seeds), `collector(item_tag)` (clutter and loot),
  `vanity`, `curious`, `phobia_place(site_role)`, `oath(tag)`, `appetite(good_tag)`.
- Count: notables 3, promoted commoners 2 (`people.quirk_count` shifts both, 1..3). **Every notable has at least one
  `visible` quirk** (P4: seen within 30 s). Draws come from `GEN_Quirks` without replacement, skipping conflicts;
  culture weights apply.

---

## 8. The tick pipeline

### 8.1 Passes

A **pass** is one `(phase, system, slice)` and always runs:

```
1. INTENT  (parallel, one task per province with work)
     for each issuer homed in this province and due in this pass, in ascending ID order:
         system.intent(const World&, issuer, RngCursor, CommandSink&)    // reads only, emits commands
2. SORT    concatenate all sinks; sort by (order_key, issuer, seq)
3. APPLY   (serial) for each command: validate preconditions against the *current* state, then mutate;
           ops marked POOLED only record their claim here
4. REDUCE  (serial) per target in ascending ID: resolve pooled claims (pro-rata, largest remainder, ties by issuer ID)
5. REACT   handlers of events created in 3–4 may enqueue Reactions for the NEXT tick's Reaction phase (never this pass)
```

- `order_key = rng(seed, issuer, SYS_ApplyOrder, tick, pass_index)`. **Decision:** the plan said "sorted by
  (entity_id, seq)"; a per-pass shuffle key is added in front so low (old) IDs do not always win contested commands.
  The sort is still a total order and still independent of thread count.
- **Home province** of an issuer: a Person → their residence's province (or their party's province); Household and
  Settlement → its province; Party → the province under `pos` at the start of the pass **[PROVISIONAL until the Map lands in M1: the province of
  the nearest settlement, ties to the lower settlement index; M1 replaces the O(settlements) scan with a Map lookup]**; Faction → its capital's
  province (homeless factions go in partition 0); Site → its province.
- Intents may not allocate IDs. They emit `Spawn` commands; apply assigns serial IDs in sorted order.
- Intent functions are pure: no static state, no caches that persist between passes unless they are rebuilt
  deterministically at pass start.
- A failed validation drops the command and writes a diagnostic (diagnostics are not hashed).

### 8.2 Scheduler

Phases run in this fixed order within a tick. Each phase lists its systems in order; each system is its own pass.

| # | Phase | When (T = tick, m = minute of day) | Systems, in order |
|---|---|---|---|
| P0 | **Inbox** | any tick with journaled external input | player commands and Deeds (§10, §20.2), sorted by `(arrival_tick, slot, seq)` and applied serially (no intent step) |
| P1 | **Reactions** | any tick with queued reactions | reactions sorted by `(target, cause_event, seq)` run as intents for their target (incl. CraftProfile recomputes, §6.4) |
| P2 | Region.Schedule | `T % 10 == 0`, Region active | schedules (activity, location within settlement) |
| P3 | Region.Needs | `T % 60 == 0`, Region active | needs decay and satisfaction |
| P4 | World.Hourly | `T % 60 == 0` | Parties (movement, encounters, battles, sieges); Fire (abstract §12); Lairs (raids due) |
| P5 | World.Daily | `m == 0` | Weather; Economy (production at monthly recipe rates ÷ 30, consumption, prices); Caravans (routing); Rumour exchange; Situations (detect, clocks, moot); Fire risk (accidental ignitions); **Lairs.Monthly** (v0.3: a lair runs when `day_of_month == mix64(site_id) % 30`: growth at `r / 12` under the default `monsters.growth_cadence = monthly`, the spring brood pulse, migration decisions; `MON_LairGrowth` key = month index) |
| P6 | World.WeeklySliced | `m % 60 == 0`; a notable runs when `dow·24 + hour == mix64(id) % 144` | Notables: decisions, opinion drift, ambitions, memory decay; **Lairs.Stir** (v0.3: lairs known to any player, same slicing on the site id; heralded stage changes; key = week index; every lair when cadence = `session`) |
| P7 | World.Monthly | day of month 0, `m == 0` | Factions (policy, admin load, cohesion, plots, diplomacy, war declarations); Injectors; Situation director (world part) |
| P8 | World.YearlySliced | day of month 0, `m == 0`; a settlement runs when `month == mix64(id) % 12` | Demography (births, deaths, marriages, migration, tier growth); Road decay; Lair growth **only** when `monsters.growth_cadence = yearly` and in epoch history (key = year) |
| P9 | Decade | year % 10 == 0, first tick of the year, after P8 | Event compaction (§9.3), keyframe snapshot (every `history.snapshot_interval_years`, a multiple of 10), golden hash (§16) |

- `mix64(id) % N` slicing spreads load and is deterministic. A system that must see all its entities in the same pass
  (for example factions) is unsliced.
- Each knob that scales a cadence (`sim.notable_period`, etc.) is **hidden** and fixed per world at creation; changing
  cadence moves goldens.
- **Decided (M0 spike d, `docs/M0_PERF.md`/`docs/M0_REPORT.md`)**: the daily economy stays unsliced. Measured 8 µs
  average, 0.2 ms worst on a medium world, far below the 4 ms slicing threshold. Re-check at 10k settlements (M8).

### 8.3 Threads

- Intent tasks run on Godot's `WorkerThreadPool` in-game and on `std::thread` workers in `chronicle_cli`
  (`--threads N`, default 8, never more than 8 on the dev PC). Task completion order is irrelevant because of the sort.
- While a pass's APPLY/REDUCE runs, the Chronicle holds a write lock. GDScript views (§17) take a read lock per call.
  **[PROVISIONAL until M2]**: if the lock shows up in frame time, views switch to a published double-buffer.

### 8.4 Commands

```cpp
struct Command {
    EntityId issuer; u32 seq;          // seq increments per issuer per pass; for player commands = client_seq
    u16 op; u16 flags;                 // flags: POOLED 1, PLAYER 2, FROM_DEED 4
    EntityId target;
    i64 a[4];                          // op-specific; fx/fxl stored raw
    EventId cause;                     // the event this command answers (0 if none)
    u32 ext, n_ext;                    // v0.3: variable payload words in the pass's ext buffer (0 = none)
};
```

- **Payload commands (v0.3, Track S deviation 7 accepted).** A command may carry `n_ext` `i64` words in the pass's
  payload buffer, so bulky per-entity results travel as one command (`OP_ECO_DAY`: one per settlement-day;
  `OP_FIRE_END`: the casualty list). The payload is part of the command: it sorts with it, is journaled with it when
  the command is a player command, and is hashed nowhere except through the state it produces. The sort key never
  reads the payload.
- **Draw keys carried by commands (Track S deviation 6 accepted).** A sack draws on `FIRE_Ignite` keyed by the siege
  goal, carried in the `OP_SIEGE` arguments; battle commander-fate draws travel in `OP_BATTLE a[2..3]` from a
  `POL_Battle` cursor. A command may carry draws made in its intent; the applier must not draw again.
- **Player commands** (§20.2) are `PlayerCommand {actor_id, slot, client_seq, op, args}`. In P0 each becomes a Command
  with `issuer = actor_id` (the slot's Person), `seq = client_seq`, flags `PLAYER`; validation checks that the slot
  owns `actor_id`.

Ops are an append-only `enum class Op : u16` in `chronicle/ops.h` (M1: `core_tokens.h`), each with: validator,
applier, whether POOLED, and the GDScript-visible name if a player may submit it (§17.3). M1 retired ops 2–4 (the
3-good economy); their numbers stay reserved.

---

## 9. Events, causes and information

### 9.1 Emitting

Only APPLY/REDUCE handlers and the Inbox create Events. An Event is created whenever state changes in a way a player
could perceive (P3), at minimum: deaths, births of notables, building condition crossing a 25 % bucket, price moves of
more than 20 % in a day, faction changes, war and peace, succession, every Deed, every Situation opened or closed.

### 9.2 Causes

- `causes[0]` is the **proximate** cause (the event this one directly answers: the arson that made the building burn).
  `causes[1]` is the **enabling** cause (the famine that made the arsonist desperate), or 0.
- Commands carry `cause`; the handler copies it into `causes[0]` of what it emits. Systems set `causes[1]` from the
  issuer's top motive (the Info row or Situation that scored highest in its decision).
- A cause always has a lower EventId than its effect. The graph is therefore acyclic and "Why?" walks downward.
- **Worldline**: an event is *player-linked* if any ancestor within 12 hops has `PLAYER_INVOLVED`. Computed on demand
  in views, never stored.

### 9.3 Compaction (in the Decade phase)

An event older than `chronicle.retain_years` (default 50) is deleted if its `base_importance` is below
`chronicle.retain_threshold` **and** nothing retained references it (causes, Info, item/site/building history,
Situations, epithets). References to deleted events become 0. The pass is deterministic and part of the golden.
Deleted IDs are never reused.

### 9.4 Information spread

Info rows move only through `PPL_Rumour` (daily, at taverns, markets and road encounters, about 8 active facts per
commoner) and through direct witnessing. Each hop: `confidence −= rumour_decay`, `hops += 1`, and a Deceitful source
may add `distortion` or emit a FABRICATED event. A lord reacts to the player's deed only once an Info row about it
reaches him.

---

## 10. The Deed boundary

### 10.1 What a Deed is

The Bubble and Focus tiers (physics, MatterSim, movement, combat, dialogue) are **not deterministic**. Anything they
do that the world must remember is turned into a **Deed** by the Bubble's `DeedResolver` (C++) and submitted to the
Inbox. The Deed is converted to fixed point and **journaled** on submission (§15.3), so replaying a save reproduces
the sim exactly even though the physics would not.

```cpp
struct Deed {
    u16 kind;                 // DeedKind (enum below)
    TagId subkind;            // which spell, which weapon family, which act
    EntityId agent;           // 0 = unknown/environment
    EntityId targets[3];
    PlaceRef place;
    fx magnitude;             // already converted at the boundary
    i64 payload[2];
    EntityId witnesses[8]; u8 witness_count;
    u8 trace;                 // 0 = clean, 1 = evidence left (blood, tracks), 2 = caught in the act
    u8 attribution;           // Direct, Blame (via MatterSim slot), DamageShare, ItemLedger, Self-report
    u8 slot;                  // v0.3: the player slot that owns the reporting Bubble (merged bubbles: lowest slot)
    u32 bubble_seq;           // monotonic per slot across every journaled kind (= the slot's seq, §20.2)
};
```

<!-- enum DeedKind -->
```
DeedKind (u16, append-only)
   0 None             1 Kill             2 Wound            3 Assault          4 Theft
   5 Arson            6 Vandalism        7 Trespass         8 Rescue           9 Heal
  10 Gift            11 Trade           12 Bribe           13 Threaten        14 Lie
  15 Desecrate       16 Consecrate      17 Free            18 Imprison        19 Extinguish
  20 Build           21 Repair          22 BuildingDamaged 23 Death           24 Spared
  25 Accuse          26 Recruit         27 Escort          28 Mediate         29 Inform
  30 Betray          31 Bewitch         32 IllegalCasting  33 Defeat          34 Yield
  35 Poison          36 Poach           37 Pickpocket      38 Plant           39 LockPicked
  40 Dig
```

- 1–24 are the M0 kinds (`Death` = a non-agent death, `BuildingDamaged` = §10.4; neither is judged). v0.3 appended
  25–30 (QUESTS), 31–32 (MAGIC), 33–34 (COMBAT), 35 (CRAFTING: feeding someone a harmful brew or dish), 36–40 (GAPS:
  poaching under `hunting_rights`, pickpocketing, planting an item on someone, picking a lock, digging protected
  masonry or someone's ground; `Build` already existed).
- **Every judged Deed kind has exactly one row** in the canonical judgement table
  `data/dialogue/deed_surfacing.json → judgement.deeds` (`deed.<Kind>`), which drives both what NPCs say and how
  opinion moves (all 38 judged kinds, 1–40 excluding `BuildingDamaged` and `Death`, now have rows).
- Deed flags (judgement modifiers, in `payload[1]` bits): `dishonour 1, false_accusation 2, aiding_fugitive 4,
  public 8, self_defence 16`.

- Deeds apply at the next tick boundary (Inbox phase). Each becomes an Event of kind `Deed` with `deed_kind` set and
  the `DEED` flag (SECRET when `witness_count == 0`), plus Info rows (memories) for the agent, the targets and each
  witness.
- A secret deed can later be **traced**: guards run a `PPL_Decision` investigation that scores the `trace` level. If
  traced, the Event gains `TRACED` and Info rows spread from the investigator.

### 10.2 Attribution sources

| Source | Rule |
|---|---|
| Direct | melee or ranged hit, dialogue act, item transfer done by an actor |
| DamageShare | a kill goes to the actor with the last hit, **and** to any actor with ≥ 30 % of the damage dealt in the last 60 real seconds (both appear as `agent` and `instrument` actors) |
| Blame (MatterSim) | the cell's blame slot (below) resolved through the blame table |
| ItemLedger | the item's previous holder at the time of the act (theft, planted evidence) |
| Environment | agent 0, e.g. a lightning strike or a hearth fire; still an Event |

### 10.3 MatterSim blame slots and the blame table

The ported MatterSim already stores a per-cell `cause` byte, but that byte is the **process code** (0–17: none, built,
painted, melted, froze, boiled, condensed, burned, smothered, corroded, sanctity, soaked, dried, decayed, shocked,
moved, ignited, shattered). It is part of the bit-exact port and is **not** reused for actors.

**Decision:** add a parallel per-cell `blame` byte array to `gdx/src/matter_sim.*`. Rules:
- The parity dumps never include it, and `harness/run_matter.ps1` must stay 226/226 after the change.
- Slot 0 = environment/none, 255 = untraceable (lost), 1..254 = live slots.
- Propagation: ops (`paint`, `paint_box`, `add_heat`, `discharge`, `set_cell`) stamp the **current op blame** (set by
  `set_op_blame(slot)`, default 0). Ignition from a burning neighbour copies the igniter's blame. Spawned flame,
  smoke and fumes copy the source's blame. Moves swap blame with the rest of the cell. Melt, boil, freeze, corrode and
  decay keep the cell's blame. A newer act always overwrites an older blame.
- New methods: `set_op_blame(slot)`, `get_blame(cell)`, `blame_histogram(from, to) → PackedInt32Array(256)`,
  `remap_blame(old, new)` (active bricks only).

The **BlameTable** lives in the Bubble (C++): `slot → {EntityId actor; TagId act; EventId event; Tick tick; u32
live_cells; u16 generation}`.
- `acquire(actor, act)` returns the lowest free slot. Free = `live_cells == 0` after the last census.
- Census: once per real second, a worker counts blame bytes over awake bricks and refreshes `live_cells`.
- **Recycling when full:** evict the slot with the oldest `tick` among those whose actor is 0 or already has a
  newer slot; otherwise the oldest overall. Its cells are remapped to 255 (`remap_blame`) **before** the slot is
  reused, so a slot never silently changes owner. `generation` increments on each reuse.
- The table is saved in the non-contract `BUBL` chunk; it does not affect the hash.

### 10.4 When the Bubble emits

| Physical fact | Deed |
|---|---|
| an agent with a Chronicle ID dies | Kill (attributed) or Death (environment) |
| a Building's footprint loses solid voxels or gets burned cells crossing a 25 % condition bucket | BuildingDamaged (per-slot attribution from `blame_histogram` over the footprint; the largest live slot is the agent, others are instruments) |
| a fire in a settlement is first detected by a resident | Arson (if a live slot has a non-zero actor) or Event FireStarted (environment) |
| a fire is extinguished or a firebreak is cut | Extinguish / Vandalism-by-consent (the `subkind` says firebreak) |
| an item changes holder without consent | Theft |
| the player or an NPC completes a dialogue act (bribe, threaten, lie, gift) | the matching kind |

Thresholds are knobs in `bubble.*` (hidden tier).

---

## 11. Promotion, demotion and catch-up

### 11.1 States

`Cohort` (member record only) → `Transient` (Person row, may fold back) → `Permanent` (Person row for life) →
`Notable` (Permanent + World-tier individual decisions). Every player Person is `Player` (one per `PlayerSlot`).

### 11.2 Promotion triggers (all journaled as `Promote` commands)

- Region entry: household heads of settlements in Region scope (the union over all players' focus provinces, §1.1)
  become **Transient** (needed for schedules).
- Bubble: a commoner is **seen** by any player (in Focus, spoken to, or within 8 m and in view for 3 s), named in a
  rumour or quest, or does something that produces a Deed → **Transient**.
- Systems: a commoner chosen for an office, a quest subject, a plot recruit, a party leader → **Permanent**.
- Genesis on promotion: name, look, traits, quirks and attributes from `GEN_*` streams with `entity = promoted_id`,
  `key = 0`. Culture and faith from the household. Needs start at the household's mood mapped to `Lvl`.

### 11.3 Demotion (fold-back)

A Transient person leaving Region scope folds back into their member record **unless** any of these hold, in which
case they become **Permanent**:
1. an Info row of theirs references an event with `PLAYER_INVOLVED`, or they have a relationship edge with any player;
2. a relationship edge with a notable with `|opinion| ≥ 300` or any bond;
3. they hold a unique Item, lead a party, hold an office or rank, or are a Situation or Quest subject;
4. they are an actor in an event with `base_importance ≥ people.permanence_threshold`.

On fold-back the Person row is deleted, its ID is cleared from `Member.promoted_id`, and its **[region]** fields are
lost. Re-promotion produces the same ID and the same genesis. `people.permanent_cap` (default 20,000, hidden) bounds
permanents; above it the least important Permanent non-notables fold back, ordered by `(base importance of their
newest event, id)`.

### 11.4 Catch-up (closed form, no replay)

When a place re-enters Region or Bubble scope after `Δ = now − last_local_tick`:
- **Schedules**: the phase is `schedule_at(role, dow(now), minute_of_day(now))`; no history is replayed.
- **Needs**: `n = clamp(n0 − decay·Δ + satisfy(schedule, Δ), 0, 255)` with `satisfy` the integral of the schedule's
  average satisfaction (a table per role, integer).
- **Stocks** (household food, shop shelves): `stock −= daily_use · days(Δ)`, refilled from settlement stock at the
  settlement's last daily price.
- **Positions**: the schedule's anchor building and room slot, plus `PPL_CatchUp` jitter keyed `(id, now)` (`people.schedule_jitter`).
- Catch-up writes no Events. It is a pure function of `(state, now, id)`.

**Room-slot schedule anchors (v0.4, M4; GAPS G-24).** `Person.schedule_phase` (`u8`, **[region]**) holds an append-only
`SchedulePhase` value:

| Code | Phase | Anchor room slot (`data/structures/_vocab.json → rooms[*].slots`) | Default place |
|---|---|---|---|
| 0 | `Sleep` | `sleep` | `Household.dwelling` (or assigned `bedchamber` / `dormitory` / `cell_monastic` / rented `guest_room`) |
| 1 | `Work` | `work` | workplace `Building` matching person's `role` and `employer` (hours from `function.hours`) |
| 2 | `Meal` | `sit` | `Household.dwelling` (`hearth_room` / `kitchen`) or `tavern` |
| 3 | `Social` | `sit` | `tavern`, `market`, or `temple` (weighted by `Pious` trait and observances) |
| 4 | `Errand` | none (transit / outdoor) | delivery/errand between dwelling/workplace and `market` or `well` |
| 5 | `Worship` | `sit` (or shrine yard) | `temple` / `wayside_shrine` on holy days or by `Pious` trait |
| 6 | `Shelter` | `sit` or `sleep` | `Household.dwelling` (curfew, storm or night override) |
| 7 | `Emergency` | none (outdoor) | active fire (`well` / bucket chain by `Bold`/`Loyal`) or siege/raid shelter |

- **Hours & modifiers:** `Work` windows come from the building's `function.hours` template in
  `data/structures/_vocab.json → hours` (`dawn_dusk`, `shop`, `market`, `tavern`, `inn`, `temple`, `civic`, `always`,
  `night`, `seasonal`, `private`), shifted by culture day-shape, holidays/market days, owner traits (`Greedy` +1 h,
  `Content` −1 h), settlement overrides (`fire`, `curfew`, `siege`, `plague`, weather), and per-person `PPL_Schedule`
  jitter scaled by `people.schedule_jitter`.
- **Deterministic slot binding & `owner_scope`:** every room kind in `data/structures/_vocab.json → rooms` declares
  `slots {work, sleep, sit, store, owner_scope}` where `owner_scope ∈ {household, business, renter, faith, faction,
  public}`. A schedule selects only rooms whose `owner_scope` permits that person (household member, business staff,
  active renter, clergy, faction member, or public). When multiple people target the same `(building, room_kind,
  slot_kind)`, slot indices are assigned deterministically in ascending `Person.id` order (overflow spills to another
  matching room in the building or the building yard, ties broken on `PPL_Schedule`). Accessing a `store` slot or
  occupying a `sleep` slot outside one's permitted `owner_scope` submits a `Theft` or `Trespass` Deed (§10.1). The
  Bubble reads resolved anchors exclusively via `ChronicleView.schedule_of(person, tick)` (§17.2).

While a person is `IN_BUBBLE`, their World and Region intents still run but may only emit **proposal** commands
(`ProposeGoal`) that the Bubble AI executes physically and reports back as Deeds. Decisions such as "murder rival" are
thereby carried out in front of the player instead of being teleported into the log.

---

## 12. Fire in settlements (owner decision 8)

- `FireState` per settlement (v0.3, accepting Track S deviation 5): `{u8 active; u8 intensity; u8 response; u8 flags
  (FOUGHT 1, BREAK 2); fx burned (share of the town burned by the current fire); Tick started; EventId event (its
  FireStarted)}`, plus the Settlement fields `ruined` (dwellings burned and not yet rebuilt) and `fire_delay` (hours
  before the bucket chains form). Per building (once Buildings exist, M3): `burn: Lvl` and the `BURNING` flag.
- **World tier (M1, decided).** Fire is abstract settlement state, not a Situation. Hourly (P4): intensity grows
  (faster in drought, when the wells are also low); bucket chains engage after `fire_delay` (usually 1 h; longer when
  it smoulders unseen, +1 h in drought, +2 h under siege, 4–10 h during a sack by the commander's cruelty); brigade
  strength comes from `sim.fire_response`, residents' Bold and Loyal traits and the tier; above intensity 100 the chains
  lose ground; a firebreak is cut when `sim.firebreak_demolition` is on. Streams `FIRE_Ignite/Spread/Response/Rebuild/
  Casualty` (0x0801–0x0805). A sack ignites on `FIRE_Ignite` keyed by the siege goal (§8.4). Events: FireStarted,
  FireFought, FirebreakCut, FireContained, BuildingBurned, Rebuilt, Sacked. When `OP_FIRE_END` clamps
  `Settlement.ruined` down to the living household count, the excess ruined dwellings are cleared with `BF_CLEARED`
  (`= 64`) and a `cleared` building history mark (§6.5) so standing ruined dwellings stay equal to `Settlement.ruined`.
- **Outside the Bubble once Buildings exist** (World.Hourly, `FIRE_Spread`, M3+): each burning building raises `burn` by
  `fire.burn_rate × (1 − wetness)` and ignites lot-adjacent buildings with chance `fire.spread_rate ×
  adjacency × material_flammability` (theme tags), blocked by `FIREBREAK` buildings and stone. Buildings reaching
  `burn = 255` become RUINED and emit `BuildingBurned`.
- **Remediation** (`FIRE_Response`, `sim.fire_response` = none | basic | organised, default organised): residents
  within the settlement are assigned roles by trait (§7.1 Bold/Timid, Loyal) to bucket chains from `WELL` buildings and
  water Sites, wetting of neighbours, and (organised only) firebreak demolition of the cheapest adjacent building.
  The response multiplies down the spread and burn rates. Each action is an Event (`FireFought`, `FirebreakCut`), so
  it is visible in rumours and books.
- **Inside the Bubble** MatterSim burns for real and NPCs perform the same roles physically: queue at a well, pass
  buckets (Tide-style water painting), throw water (`add_wetness`, `paint`), demolish a firebreak. Abstract state
  seeds MatterSim on entry (cells ignited proportionally to `burn`) and is rebuilt from `blame_histogram` and the burned
  fraction per footprint on exit. **[PROVISIONAL until M4]**: the exact seeding rule.
- **Rebuilding** (`FIRE_Rebuild`, daily): burned or ruined buildings enqueue `rebuild` BuildIntents ordered by owner
  wealth, settlement prosperity and `fire.rebuild_rate`. Rebuilt buildings bump `plan_rev`, so the new building looks
  new while the history keeps the scorch (content ageing pass).
- `magic.fire_spread_in_towns` (default on) gates whether MatterSim fire may cross building lots inside the Bubble.

---

## 13. Configuration hooks

### 13.1 Knobs in the core

- The schema (`data/config/schema.json`, plan §5.3; see `docs/CONFIG_SCHEMA.md`) is the only declaration. A build step generates
  `chronicle/knob_ids.h` (`enum class Knob : u16`, append-only) and a table of defaults.
- At world creation the knob values are resolved (preset overrides, then user overrides), parsed to `fx`/`i32`
  (§3.3) and frozen into `KnobTable`. Knobs flagged `"live": true` in the schema (the list is generated in
  CONFIG_SCHEMA §11) may change during play; any **live knob that affects the sim** changes through a journaled
  `SetKnob` command, which only the host may submit.
- **Knob scope (v0.3, MULTIPLAYER_READY rule 10).** Each knob has a `scope`: `world` (default; host-owned, frozen into
  `KnobTable`), `player` (a per-player client preference: camera, `combat.style`, `content.gore`, `dialogue.verbosity`,
  `crafting.complexity`, accessibility…) or `machine` (performance budgets of the machine that runs it; on the host
  they bound the authoritative Bubble, on clients only presentation). Only `world` knobs enter `KnobTable`, the save
  header and the hash; `player` knobs are stored per slot in `PLYR`; `machine` knobs live in the user profile. A
  `player`/`machine` knob may not be read by a sim system (lint L13).
- The resolved world knob table is written in canonical form into the save header and into the `KNOB` chunk, which is
  the first contract chunk and is hashed at every golden point (v0.3 accepts Track S deviation 4: the hash covers the
  knob table every decade, not only at year 0).
- **Staged world knobs** (schema `"staged": true`, 2026-12-18, the `politics.directive_*` knobs of §20.8). A staged
  knob's `key=value` line enters the canonical table (save header, `KNOB`, hash) **only when its value differs from
  the schema default**. Adding a staged knob therefore moves no golden, and a save written before it existed (which
  lacks the line) still round-trips (`load_resolved` gives it the default, `canonical_text` omits it again).
  Systems read staged knobs at every use, never copied into state rows, so they are ready for `SetKnob`.

### 13.2 Every RNG domain has a config scalar

1. **Intensity**: every `Stream` has at least one scale knob. `RngCursor::chance(p)` multiplies `p` by the stream's
   bound scale before comparing, and `bell()` multiplies spread by its bound spread knob, automatically. A system
   that bypasses the bound scale fails review.
2. **Salt**: each domain (`SYS`, `WG`, `GEN`, …) has an advanced knob `rng.salt.<domain>` (`u32`, default 0, group
   `rng`; domains `sys wg gen dem eco ppl pol inj fire mon qst cnt trv mag crf plr`) that is
   mixed into `rng()` (§4.1). This gives the New Game screen per-domain "reroll" buttons (reroll names but keep the
   terrain; reroll politics but keep the map).
3. **Off switch**: every domain whose system can be toggled (`sys.plague`, `sys.monsters`, …) skips its draws when off;
   other systems must run correctly without it (plan §5.3 toggle matrix).

### 13.3 Stream → knob table (defaults = The Old Empire preset)

v0.4 confirms the `MON_Migrate` per-stream binding (`monsters.migration_rate`). v0.3 adds the rows of every constant appended in §4.3 and the knobs of the integration pass. v0.2 reconciled this table with `data/config/schema.json` (M0 review H1–H3): every name below is a real schema key, defaults and ranges are copied from the schema (whose defaults *are* the Old Empire preset), and each row names the registry entry that owns the constants. `chance()`/`bell()` apply the first listed knob as the bound scale unless a row notes a per-stream binding (`MON_Migrate` → `monsters.migration_rate`); enum knobs scale through their `values` table.

| Stream(s) | Registry name | Scale / spread knob(s) | Default (Old Empire) | Range |
|---|---|---|---|---|
| WG_Height, WG_Warp | `worldgen.height` | `world.mountainousness` | 1.0 | 0.0–3.0 (tested 0.3–2.0) |
| WG_Rivers | `worldgen.rivers` | `world.river_density`, `world.lake_density` | 1.0, 1.0 | 0.0–3.0 (tested 0.3–2.0); 0.0–3.0 (tested 0.2–2.0) |
| WG_Climate | `worldgen.climate` | `world.climate`, `world.climate_spread`, `world.rainfall` | temperate, 1.0, 1.0 | frozen -14 / cold -4 / temperate 9 / warm 18 / hot 27; 0.0–3.0 (tested 0.4–2.0); 0.0–3.0 (tested 0.3–2.0) |
| WG_Biomes | `worldgen.biome` | `biomes.weights`, `biomes.patch_scale_km`, `biomes.target_count` | {}, 1.0, 0 | 0.25–8.0 (tested 0.5–3.0); 0–64 (tested 0–24) |
| WG_Resources | `worldgen.resources` | `world.resource_richness` | 1.0 | 0.25–3.0 (tested 0.5–2.0) |
| WG_SiteFounding | `worldgen.sites` | `settlement.density`, `world.wilderness_share` | 1.0, 0.35 | 0.1–3.0 (tested 0.4–2.0); 0.0–0.95 (tested 0.1–0.7) |
| WG_POI, WG_Lairs, CNT_BiomePOI | `worldgen.poi` | `world.poi_density`, `world.dungeon_density`, `content.dark_places` | 1.0, 1.0, 1.0 | 0.0–4.0 (tested 0.3–2.5); 0.0–4.0 (tested 0.3–2.5); 0.0–3.0 (tested 0.25–2.0) |
| WG_Cultures | `worldgen.culture` | `culture.count`, `culture.style_spread` | 5, 1.0 | 1–16 (tested 2–8); 0.0–2.0 |
| WG_Factions | `worldgen.factions` | `politics.realm_count`, `politics.max_realm_share` | [1, 1], 0.85 | 0–64 (tested 0–20); 0.1–1.0 (tested 0.15–0.9) |
| WG_Provinces | `worldgen.provinces` | `world.province_scale` | 1.0 | 0.25–4.0 (tested 0.5–2.0) |
| WG_Roads, ECO_RoadDecay | `economy.roads` | `economy.road_decay` | 1.0 | 0.0–3.0 |
| GEN_Name | `people.names` | `people.name_style`, `culture.border_blend` | culture, 0.25 | culture / anglo / norse / latin / fey / mixed; 0.0–1.0 |
| GEN_Traits, GEN_Ambition | `people.traits` | `people.trait_spread`, `people.hardship_imprint`, `crafting.resource_personality` | 1.0, 1.0, 1.0 | 0.25–2.0; 0.0–2.0; 0.0–2.0 (the last two scale deterministic genesis terms, §6.2) |
| GEN_Quirks | `people.quirks` | `people.quirk_count` | [2, 3] | 0–5 |
| GEN_Look, CNT_NpcLook | `people.looks` | `content.variety`, `culture.border_blend` | 1.0, 0.25 | 0.0–2.0; 0.0–1.0 |
| GEN_Attributes, GEN_Skills | `people.talents` | `people.talent_spread` | 1.0 | 0.0–3.0 (tested 0.3–2.0) |
| GEN_Faith | `people.faith` | `people.faith_diversity` | 1.0 | 0.0–3.0 (tested 0.0–2.0) |
| GEN_Background | `player.backgrounds` | `player.background_mode`, `start.near_holiday_days`, `time.start_season` | generated, 2, random | generated / preset / custom; 0–10; spring / summer / autumn / winter / random |
| DEM_Birth, DEM_Death, DEM_Marriage, DEM_Illness, DEM_Twins, DEM_NotableDeath | `people.demography` | `people.demography_rate` | 1.0 | 0.25–3.0 |
| DEM_Migration | `people.migration` | `people.migration_rate` | 1.0 | 0.0–3.0 (tested 0.0–2.0) |
| ECO_Production, ECO_Price | `economy.shocks` | `economy.volatility` | medium | low 0.5 / medium 1.0 / high 1.6 / wild 2.5 |
| ECO_Caravan, ECO_Trade | `economy.caravans` | `economy.caravan_density` | 1.0 | 0.0–3.0 (tested 0.3–2.0) |
| ECO_Growth | `settlement.growth` | `settlement.growth_rate`, `settlement.seat_grandeur` | 1.0, 1.0 | 0.0–3.0 (tested 0.3–2.0); 0.0–2.0 |
| PPL_Decision | `people.decisions` | `sim.dynamism` | medium | calm 0.3 / low 0.6 / medium 1.0 / high 1.5 / chaotic 2.2 |
| PPL_Opinion, PPL_Memory | `people.opinion` | `people.opinion_volatility`, `people.memory_cap` | 1.0, 32 | 0.0–3.0 (tested 0.3–2.0); 8–64 |
| PPL_Rumour, TRV_News | `rumor.spread` | `people.rumor_speed` | 1.0 | 0.1–4.0 (tested 0.3–2.5) |
| PPL_Lie | `people.deceit` | `people.deceit_rate` | 1.0 | 0.0–2.0 |
| PPL_Schedule, PPL_CatchUp | `people.schedules` | `people.schedule_jitter` | 1.0 | 0.0–2.0 |
| PPL_Witness | `crime.witness` | `player.crime_witnesses` | realistic | lenient / realistic / omniscient |
| POL_Policy | `politics.policy` | `politics.policy_churn` | 1.0 | 0.0–3.0 |
| POL_Succession | `politics.succession` | `politics.succession_crisis_rate`, `politics.succession_laws`, `politics.election_volatility` | 1.0, ["primogeniture", "elective"], 1.0 | 0.0–3.0 (tested 0.0–2.0); primogeniture / elective / theocratic / strongest_claim; 0.0–2.0 |
| POL_Plot | `politics.plots` | `politics.plot_rate` | high | none 0.0 / low 0.5 / medium 1.0 / high 1.6 / rampant 2.5 |
| POL_War | `politics.war` | `politics.war_frequency`, `politics.war_curve` | low, rising | none 0.0 / low 0.5 / medium 1.0 / high 1.6 / constant 2.5; flat / rising / falling / cyclic |
| POL_Diplomacy | `politics.diplomacy` | `politics.diplomacy_rate` | 1.0 | 0.0–3.0 (tested 0.3–2.0) |
| POL_RevoltResponse | `politics.revolt_response` | `politics.revolt_response` | 1.0 | 0.0–3.0 (tested 0.3–2.0) |
| POL_Battle | `combat.autoresolve` | `combat.autoresolve_variance` | 1.0 | 0.0–2.0 (tested 0.3–2.0) |
| POL_Admin | `politics.admin` | `politics.admin_capacity_mult` | 0.6 | 0.2–3.0 (tested 0.4–2.0) |
| POL_Justice | `politics.justice` | `politics.law_harshness` | 1.0 | 0.0–2.0 |
| POL_Colony | `politics.colonies` | `politics.colony_founding` | 0.3 | 0.0–3.0 |
| INJ_Roll (× `sim.dynamism`), INJ_* | `history.injectors` | `sim.injector_rate`, `sim.injector_set` | 1.0, ["plague", "drought", "monster_migration", "omen", "prophet", "ore_strike", "flood"] | 0.0–3.0 (tested 0.3–2.0); plague / drought / monster_migration / omen / prophet / ore_strike / flood / blight_spread |
| INJ_DarkEvent | `history.dark_events` | `content.dark_events` | 1.0 | 0.0–3.0 |
| FIRE_Ignite | `fire.town_ignition` | `sim.town_fire_rate` | 1.0 | 0.0–3.0 (tested 0.0–2.0) |
| FIRE_Spread | `fire.spread` | `magic.fire_spread_rate`, `magic.fire_spread_in_towns` | 1.0, true | 0.25–2.0 |
| FIRE_Response | `fire.response` | `sim.fire_response`, `sim.fire_brigade_share` | organised, 0.25 | none / basic / organised; 0.0–0.6 |
| FIRE_Rebuild | `fire.rebuild` | `sim.rebuild_rate` | 1.0 | 0.0–3.0 |
| FIRE_Casualty | `fire.casualties` | `sim.fire_lethality` | 1.0 | 0.0–2.0 |
| MON_LairGrowth, MON_Spawn, MON_Bestiary | `monsters.lairs` | `monsters.pressure`, `monsters.lair_growth`, `monsters.undead`, `monsters.named_rate`, `monsters.growth_cadence`, `monsters.brood_pulse`, `monsters.recolonize_years` | low, 1.0, normal, 1.0, monthly, true, 3 | none 0.0 / low 0.5 / medium 1.0 / high 1.6 / very_high 2.5; 0.0–3.0; off 0.0 / rare 0.4 / normal 1.0 / plentiful 2.0; 0.0–3.0; yearly / monthly / session; 0.0–20.0 years |
| MON_Raid, MON_Migrate, MON_Hunt | `monsters.raids` | `monsters.raid_rate`, `monsters.migration_rate` | 1.0, 1.0 | 0.0–3.0; 0.0–3.0 (v0.4 confirmed: `MON_Raid` and `MON_Hunt` scale by `monsters.raid_rate`; `MON_Migrate` scales by `monsters.migration_rate`) |
| MON_Response | `monsters.responses` | `monsters.sim_coupling` | 1.0 | 0.0–2.0 |
| QST_Detect, QST_Beat | `quests.templates` | `quests.density`, `quests.lure_rate` | 1.0, 1.0 | 0.0–3.0 (tested 0.3–2.0); 0.0–2.0 |
| QST_Complication | `quests.complications` | `quests.complication_rate` | 1.0 | 0.0–2.0 |
| QST_Callback | `quests.callbacks` | `quests.callback_rate` | 1.0 | 0.0–2.0 |
| QST_Twist | `quests.twists` | `quests.twist_rate` | 0.3 | 0.0–1.0 |
| QST_Moot | `quests.clocks` | `quests.clock_speed`, `quests.moot_enabled` | 1.0, true | 0.25–3.0 |
| QST_Director | `director.nudge` | `quests.director_strength`, `quests.opening_hook`, `quests.arrival_director_days` | normal, true, 2 | off 0.0 / gentle 0.5 / normal 1.0 / insistent 1.8; bool; 0–5 days |
| QST_Reward | `quests.rewards` | `quests.reward_scale`, `dungeon.loot_richness` | 1.0, 1.0 | 0.25–3.0; 0.0–3.0 (v0.3 split from `content.loot`) |
| CNT_Loot | `content.loot` | `dungeon.loot_richness` | 1.0 | 0.0–3.0 |
| CNT_SettlementPlan | `content.settlement_layout` | `content.variety`, `settlement.firebreak_density`, `settlement.district_contrast`, `settlement.rural_spread` | 1.0, 1.0, 1.0, 1.0 | 0.0–2.0 each |
| CNT_BuildingPlan | `content.building` | `content.variety`, `content.storeys_max`, `content.age_bias` | 1.0, 2, 0.0 | 0.0–2.0; 1–3 (tested 1–2); -1.0–1.0 |
| CNT_Interior | `content.interior_clutter` | `content.clutter`, `content.lock_rate` | 1.0, 1.0 | 0.0–2.0; 0.0–3.0 |
| CNT_DungeonPlan | `content.dungeon` | `dungeon.depth`, `dungeon.loop_ratio`, `dungeon.set_pieces`, `dungeon.era_layers` | [1, 3], 0.3, [1, 2], 2 | 1–6; 0.0–1.0; 0–3; 1–2 |
| CNT_Ageing | `content.ruins` | `content.ruin_frequency`, `content.history_marks` | 1.0, 1.0 | 0.0–3.0; 0.0–2.0 |
| CNT_BiomeQuirk | `biome.quirks` | `biomes.quirk_intensity` | 1.0 | 0.0–2.0 |
| CNT_Flora | `content.flora` | `content.flora_density`, `content.whimsy`, `content.variety` | 1.0, 1.0, 1.0 | 0.0–2.0 (tested 0.25–1.75); 0.0–2.0; 0.0–2.0 |
| TRV_Encounter | `travel.encounters` | `travel.encounter_rate` | 1.0 | 0.0–3.0 |
| TRV_Weather | `weather.fronts` | `weather.variability` | 1.0 | 0.0–2.0 |
| TRV_Defeat | `combat.defeat` | `combat.permadeath`, `combat.defeat_outcomes`, `combat.wounds`, `combat.npc_mercy` | false, ["robbed", "debt", "captured", "rescued"], normal, 1.0 | robbed / debt / captured / rescued; off 0 / rare 0.1 / normal 0.25 / harsh 0.45; 0.0–2.0 |
| MAG_NpcCaster | `magic.npc_casting` | `magic.npc_casters`, `magic.legality` (enum: gates who may roll) | personality, culture | none / law_abiding / personality / anyone; culture / free / licensed / feared / banned |
| MAG_Backlash | `magic.backlash` | `magic.backlash` | 1.0 | 0.0–2.0 |
| MAG_Surge | `magic.surges` | `magic.wild_surges` | 1.0 | 0.0–2.0 |
| WG_Faiths, WG_Myth, WG_Calendar | `worldgen.lore` | `culture.lore_variety`, `people.faith_diversity`, `culture.holiday_density`, `culture.minor_observances` | 1.0, 1.0, 1.0, 1.0 | 0.0–2.0; 0.0–3.0; 0.0–2.0; 0.0–2.0 |
| WG_Ley | `worldgen.ley` | `magic.ley_density`, `magic.prevalence` | 1.0, common | 0.0–3.0; none 0.0 / rare 0.35 / common 1.0 / everywhere 2.0 |
| GEN_EraName | `history.eras` | `history.era_min_years`, `history.chronicler_bias` | 5, 1.0 | 1–30 years; 0.0–2.0 |
| GEN_AnimalTraits | `people.animals` | `people.trait_spread` | 1.0 | 0.25–2.0 |
| POL_Verdict | `crime.verdict` | `politics.law_harshness` | 1.0 | 0.0–2.0 |
| CNT_Text | `content.text` | `history.chronicler_bias`, `content.variety` | 1.0, 1.0 | 0.0–2.0; 0.0–2.0 |
| CNT_Loadout | `combat.loadout` | `combat.arms_level`, `content.variety` | 1.0, 1.0 | 0.0–2.0; 0.0–2.0 |
| CNT_MonsterLook | `monsters.looks` | `content.variety` | 1.0 | 0.0–2.0 |
| CNT_SettlementIdentity | `content.settlement_identity` | `settlement.identity_strength` | 1.0 | 0.0–2.0 |
| CNT_ItemLook | `crafting.look` | `content.variety` | 1.0 | 0.0–2.0 |
| MAG_Aptitude | `magic.aptitude` | `magic.prevalence`, `people.talent_spread` | common, 1.0 | none 0.0 / rare 0.35 / common 1.0 / everywhere 2.0; 0.0–3.0 |
| MAG_Lore | `magic.lore` | `magic.lore_density`, `magic.prevalence` | 1.0, common | 0.0–3.0; as above |
| MAG_Guild | `magic.guilds` | `magic.guild_politics`, `magic.prevalence` | 1.0, common | 0.0–3.0; as above |
| MAG_WitchHunt | `magic.witch_hunts` | `magic.witch_hunts`, `magic.legality`, `politics.law_harshness` | 1.0, culture, 1.0 | 0.0–3.0; culture / free / licensed / feared / banned; 0.0–2.0 |
| CRF_Variance | `crafting.variance` | `crafting.variance` | 1.0 | 0.0–2.0 |
| CRF_Profile | `crafting.profiles` | `crafting.regional_spread`, `content.variety` | 1.0, 1.0 | 0.0–2.0; 0.0–2.0 |
| CRF_Repertoire | `crafting.lore` | `crafting.lore_density` | 1.0 | 0.0–3.0 |
| CRF_Feast | `crafting.feasts` | `crafting.feast_impact`, `crafting.spoilage` | 1.0, 1.0 | 0.0–2.0; 0.0–3.0 |
| PLR_Gather | `player.gather` | `player.gather_yield` | 1.0 | 0.0–3.0 |
| PLR_Farm | `player.farm` | `player.farm_variance` | 1.0 | 0.0–2.0 |
| PLR_Disease | `player.disease` | `people.disease_virulence` | 1.0 | 0.0–3.0 |
| PLR_Gamble | `player.gamble` | `player.gamble_luck` | 1.0 | 0.0–2.0 |
| SYS_ApplyOrder, SYS_IdSalt, SYS_Diag | `system.structural` | `rng.salt.sys` (structural: salt only, no intensity) | 0 | 0–4294967295 |

Every knob above must exist in the schema with `tier`, `range`, `supported_range` and `doc`. `tools/config_lint.py`
L11 fails CI if this table names a knob the schema does not declare, and L10 fails if a `Stream` constant has no
registry entry.

---

## 14. Theme boundary

### 14.1 The rule

Core C++ (Chronicle, Bubble rules, ops) refers to **core tokens** and **registry indices**, never to theme nouns. The
words "grain", "sword", "king", "mana", "elf" may not appear in `gdx/src/chronicle/**` (a lint greps the theme's noun
list). Names, descriptions, dialogue, book text and calendar names are produced by the theme's text grammar in
GDScript from `NameRef`, `TagId` and Event data.

### 14.2 Core tokens (`chronicle/core_tokens.h`, append-only)

| Family | Tokens |
|---|---|
| goods tags | `food`, `fuel`, `build`, `metal`, `tool`, `military`, `cloth`, `luxury`, `arcane`, `drink`, `medicine`, `reagent` (v0.3) |
| roles | `ruler`, `heir`, `noble`, `official`, `priest`, `guard`, `soldier`, `merchant`, `artisan`, `laborer`, `farmer`, `herder`, `fisher`, `miner`, `scholar`, `healer`, `entertainer`, `criminal`, `beggar`, `child`, `executioner`, `gravedigger` |
| site roles | `settlement`, `dungeon`, `lair`, `ruin`, `shrine`, `battlefield`, `execution`, `burial`, `mass_grave`, `plague_pit`, `waystation`, `landmark`, `resource` |
| building roles | `dwelling`, `market`, `tavern`, `temple`, `smithy`, `granary`, `warehouse`, `barracks`, `hall`, `well`, `wall`, `gate`, `gallows`, `crypt`, `jail`, `workshop`, `farmstead`, `mill`, `dock`, then v0.3 (STRUCTURES §12): `seat` (parent `hall` for role counts), `tower`, `bath`, `venue`, `school`, `hospice`, `bank`, `stable`, `bridge` |
| founding reasons | `found.fields`, `found.pasture`, `found.woods`, `found.quarry`, `found.mine`, `found.harbour`, `found.crossroads` (M1 order), then `found.ford`, `found.shrine`, `found.player_hamlet` (v0.3, §6.9) |
| substances | `heat`, `cold`, `charge`, `water`, `earth`, `rot`, `sanctity`, `mind`, `air` (v0.3, M9+) |
| damage types | `cut`, `pierce`, `crush` (v0.3; COMBAT `families.json → damage_mix`; with the substances they are the only `weak`/`resist` keys besides `bane_*` special tags) |
| weapon families | `blade`, `heavy`, `polearm`, `short`, `ranged`, `unarmed`, `blunt`, `thrown` (v0.3: `blunt` trains `heavy`, `thrown` trains `ranged`) |
| monster families | `beast`, `undead`, `goblinoid`, `spirit`, `fey`, `aberration`, `giant`, `dragon`, `elemental`, `construct`, `humanoid` (v0.3; = `monsters.species_set` options; outlaws and cults are `humanoid`; `human` is retired) |
| light kinds | `SPELL_HEAT`, `SPELL_CHARGE`, `SPELL_HOLY`, `SPELL_PROFANE` (v0.3; STYLE_RULES §5.1 `LOOK`) |
| animal kinds | `livestock`, `working`, `mount`, `pet` (v0.3, §6.13) |
| skills | v0.3, lead decision 1 (19 skills, `Skills.skill` index in this order): weapons 0 `blade`, 1 `short`, 2 `heavy`, 3 `polearm`, 4 `ranged`, 5 `unarmed`; magic 6 `magic.heat`, 7 `magic.cold`, 8 `magic.charge`, 9 `magic.water`, 10 `magic.earth`, 11 `magic.sanctity`; general 12 `athletics`, 13 `stealth`, 14 `speech`, 15 `trade`, 16 `craft`, 17 `lore`, 18 `riding`. `magic.rot`, `magic.mind`, `magic.air` append at M9. `might` and `presence` are attributes, not skills. Crafting uses the fallback: cooking trains `craft` at ×0.5 XP, alchemy trains `lore`. |
| bonds, needs, situation kinds, event kinds, deed kinds | as listed in §6.11, §6.12 and §10.1 |

**Content tokens (v0.3, lead decision 6).** Species, item, lair and weapon-shape ids (`wolf`, `wolf_pelt`,
`wpn.blade.arming`, `bt.stone_keep`…) are stable **content tokens**, like biome ids: data may use them in core files,
their display names live only in the theme, and the theme-noun lint checks that each token has a theme entry, not that
the id is noun-free. Succession `strongest_claim` is v2 only.

A theme maps each of its nouns to one or more core tokens (`"grain": {"tags": ["food"]}`). A token whose name
happens to be an English noun (`farmer`) is a **role**: a theme may render it as "thrall" or "hydroponics tech".

### 14.3 Registry stability

Theme registries are loaded in sorted token order, so indices are stable for a theme version. The save header stores
the theme id and the hash of its registries; a mismatch on load is refused unless a migration exists.

### 14.4 Tone and gore (owner decision 3)

The sim records dark events plainly (Execution, Massacre, Desecration, PlagueDeath) and marks `GORE` as a surfacing
hint. `content.gore` (off / low / full, default low, live) is read only by surfacing and the Bubble (gibs, blood
decals, corpse display, gallows occupancy). The sim's state and hash never depend on it. Whimsy versus darkness is a
property of **places and events** (dark Sites, `content.dark_places`, `content.dark_events`), not a global filter.

---

## 15. Save format

### 15.1 Container (decided)

```
"RLMSAVE\0"  u32 format_version (=1)  u16 contract_major  u16 contract_minor
header TLV:  world_seed u64, tick, theme_id + registry hash, game build string, schema_version,
             canonical world knob table (sorted "key=value" text, decimal fx; scope world only, §13.1),
             journal_cursor, player slot count
chunks:      repeated { FourCC tag; u16 chunk_version; u16 flags (OPTIONAL, CONTRACT); u64 length; u32 crc32; payload }
```

Little-endian throughout. Payloads are the canonical serialisation of §6 tables: rows in ascending ID, fields in table
order, variable-length lists prefixed with a `u32` count. **[PROVISIONAL until M4]**: chunk compression (LZ4 per chunk,
flag bit), added once saves exceed 50 MB.

### 15.2 Chunks

| Tag | Contents | Contract (hashed)? |
|---|---|---|
| `KNOB` | the resolved world knob table, canonical form (v0.3: accepted from Track S; first contract chunk, hashed every golden point) | yes |
| `MAP_` | mutable Map fields (roads, resource depletion); the rest regenerates from seed and knobs. **Staged**: absent while the Map is immutable (M1, Track S deviation 4 accepted); it appears with the first mutable Map field | yes |
| `PERS` `HOUS` `SETL` `BLDG` `PROV` `FCTN` `PRTY` `SITE` `ITEM` `EVNT` `INFO` `RELN` `SKIL` `SITU` `QUST` `POLI` `ROUT` `ANML` `PSLT` `STND` | §6 tables (`ANML` §6.13, `PSLT` PlayerSlot, `STND` Standing: v0.3) | yes |
| `SCHD` | scheduler state: next due ticks, reaction queue, serial counters per type | yes |
| `JRNL` | journal of external input since the last keyframe (§15.3) | no (input, not state) |
| `KEYF` | optional decadal keyframes (history scrub, recovery) | no |
| `VOXD` | voxel deltas per section (§15.4) | no |
| `BUBL` | Bubble state per bubble: positions, velocities, AI states, MatterSim snapshot near its players, blame table | no |
| `LDGR` | v0.3: per-player item ledgers (unpromoted item records, CRAFTING §13), keyed by slot | no (host state, delta-encoded, outside the hash by design) |
| `PLYR` | UI-side data **per player slot** (journal notes, map marks, known recipes, experimentation journal, reputation views, `player`-scope knob values); each player's sim state is in `PERS`/`PSLT` | no |

- **Chunk order** is the table order above; a staged chunk (not yet written by Chronicle) is simply absent, and the
  hash skips it. Chronicle M1 wrote 12 chunks; M3 writes 15 contract chunks in order (`KNOB PERS HOUS SETL BLDG PROV
  FCTN PRTY SITE EVNT INFO RELN SITU PSLT SCHD`); M4 adds `QUST` (after `SITU`) and `ANML` (after `ROUT`, before
  `PSLT`).
- **Persons in two tables (Track S deviation 8 accepted).** `PERS` holds serial persons in ascending payload, then
  hashed (promoted) persons sorted by id. Because the hashed bit sits above the payload, that is ascending `EntityId`
  order. `INFO` and `RELN` serialise per person in the same order: for each person a `u32` count, then its rows
  (`INFO`: event, subject, [source, confidence], valence, salience, hops, [distortion], learned; `RELN`: to, opinion,
  familiarity, bonds), rows sorted by event id and by `to` respectively.

- **`DIRV` (player directives, §20.8), staged optional contract chunk, v1, between `PSLT` and `SCHD`.** Rows
  `{EntityId faction; u8 kind; EntityId issuer; Tick since, until; EntityId target; EventId event}` sorted by faction,
  at most one per faction. **While the table is empty the chunk is not hashed, not written and not sent in a delta**,
  so every world in which no directive was ever active has exactly its pre-directive hash and save bytes; a save
  without `DIRV` loads as an empty table (no migration, the hash check still applies). Once a directive is active
  `DIRV` is hashed like any contract chunk; when the last one lapses it drops out again. In `DLT2` it is one row
  (key 0) holding the whole table, present only when the base or the target has directives.

Unknown chunks with the OPTIONAL flag are skipped; unknown CONTRACT chunks refuse the load.

### 15.3 Snapshot plus deltas

- **Chronicle**: a save is a full snapshot of every contract chunk (small: tens of MB on medium) **plus** the journal of
  external input since the last keyframe. Loading uses the snapshot directly. `--verify-replay` in dev builds loads
  the keyframe, replays the journal and checks the snapshot's hash, which catches any leak of non-journaled input.
- **Journal entries**: `{Tick arrival; u8 slot; u32 seq; u8 kind (Command 0 | Deed 1 | SetKnob 2 | SetFocusProvince 3 |
  Promote 4 | Demote 5 | PlayerJoin 6 | PlayerLeave 7 | RequestCompression 8); payload}`, already in fixed point.
  `slot` is the issuing player slot (255 = host/system, e.g. debug nudges); `seq` is that slot's monotonic counter
  (`client_seq` for commands, `bubble_seq` for Deeds). P0 applies entries sorted by `(arrival, slot, seq)`, a total
  order independent of network arrival order.
- **Delta encoders (`DLT2`, §20.5).** Every chunk type has a versioned delta encoder: `encode_delta(prev, cur) → bytes`
  and `apply_delta(prev, bytes) → cur`, keyed by `EntityId` (or slot / `0` for single-row chunks) with a per-row field
  mask. Saves (keyframe + deltas), network replication and `KEYF` use the same encoders. In v0.4 (`DLT2`, adopted from
  M1_TRACK_S §9), every table header in a delta carries its chunk's `u16 chunk_version`, and `apply_delta` refuses any
  delta whose table `chunk_version` differs from the reader's (§20.5). Gate: snapshot + replayed deltas reproduce the
  state hash (`--delta-check`, including mismatched-version refusal).
- **Voxels**: `VOXD` stores, per 64³ section, the edits relative to the generator's output: sorted runs of
  `(index u32, material u16)` plus the list of `(plan owner id, plan_rev, archetype_version)` that overlapped the
  section when the edits were made. If a plan's `archetype_version` changed since (new generator), deltas inside that
  plan's footprint are **dropped**, not misapplied (plan risk 11). Deltas outside footprints are kept.

### 15.4 Plan cache

Plans are cached on disk keyed by `(world_seed, owner id, plan_rev, archetype_version, condition_bucket)`. The cache is
disposable and never part of a save.

### 15.5 Versioning

- `contract_major` mismatch → refuse with a message naming the versions.
- `contract_minor` or `chunk_version` older → run the registered migration chain `migrate_<TAG>_v<N>_to_v<N+1>`, each a
  pure function with a round-trip test. Newer → refuse.
- Every migration ships with a fixture save in `tests/saves/`.

---

## 16. Golden hashes

### 16.1 Definition (decided)

The **state hash** at tick T is computed after every pass of tick T has finished:

```
H = mix64(((u64)CONTRACT_MAJOR << 32 | CONTRACT_MINOR) ^ world_seed)
for each CONTRACT chunk in tag order (§15.2 table order):
    h_tag = mix64(fourcc)
    for each 8-byte little-endian word w of the chunk's canonical payload (zero-padded):
        h_tag = mix64(h_tag ^ w)
    H = mix64(H ^ h_tag)
```

Hashing the save serialiser's own bytes means there is **one serialiser** (plan risk 7) and save layout changes move
the goldens on purpose.

### 16.2 Golden points and output

At year 0 (after worldgen, before the first tick) and at every decade boundary (Decade phase, after compaction):

```
chronicle_cli --preset old_empire --seed 1 --years 100 --hash [--threads N]
→ year=0   tick=0        H=0x…  MAP_=0x… PERS=0x… HOUS=0x… …
→ year=10  tick=5184000  H=0x…  …
```

Per-chunk hashes are printed so that a drift can be bisected to a table at once.

### 16.3 CI gates

| Gate | When | Rule |
|---|---|---|
| goldens | every change to `gdx/src/chronicle/**` or the theme data | 6 presets × seed 1 × 50 years must match `tests/goldens/*.txt` |
| goldens-long | nightly | 6 presets × seeds 1–3 × 100 years |
| threads | nightly | `--threads 1` and `--threads 8` produce identical lines |
| build parity | nightly | Debug vs Release, MinGW (Windows DLL) vs g++ (Linux CLI) identical |
| divergence | nightly | v0.3 (Track S §5 proposal accepted): a journaled `DebugNudgeTrait(+10 Bold)` on one notable at tick 0 changes the **date-free major-history sequence** (ordered kinds and actors of Founded, Succession, WarDeclared, Peace, SettlementCaptured, Annexed, RealmFell, Revolt) by year 100 on **≥ 10 of 20 seeds**, and the `+0` control nudge changes it on **0 of 20**. The year-100 hash must change in every nudged run. (The M0 wording "move at least one border" was not measurable.) |
| two-player | nightly from M4 | v0.3 (§20.7): a headless 2-slot run with scripted command streams for both slots; host save, reload, replay of both journals and the delta-encoder round trip all reproduce the state hash; swapping the arrival order of same-tick commands from different slots does not change it |
| replay | nightly | save at year 37, `--verify-replay` from the year-30 keyframe matches |
| lints | every change | float/unordered/rand/noun greps (§3.3, §14.1), stream table complete (§13.3), `tools/config_lint.py` 0 errors (CONFIG_SCHEMA §6.1) |

Re-blessing: `chronicle_cli … --bless` rewrites the golden file. The same change must add a line to
`tests/goldens/CHANGELOG.md` saying why the hashes moved. The voxel parity harnesses (`run_ours.ps1` 239/239,
`run_matter.ps1` 226/226) stay as separate, permanent gates.

---

## 17. C++ ↔ GDScript API

### 17.1 Layout

- `gdx/src/chronicle/`: pure C++20, **no Godot headers**. Builds both into the GDExtension and into `chronicle_cli`
  (Linux g++ in WSL `hymn`, and MinGW).
- `gdx/src/chronicle_gd/`: the Godot binding classes below. This is the only place that converts between Godot types
  and contract types.
- GDScript never holds a pointer into C++ tables, only IDs. IDs are `int`; fixed-point values arrive as `float`
  (display only); tags arrive as `StringName` theme tokens.

### 17.2 Read-only views

| Class | Methods (all read-only) |
|---|---|
| `Chronicle` (RefCounted) | `create_world(config: Dictionary, theme_dir: String) -> Error`, `load(path)`, `save(path)`, `advance_real(delta: float)`, `advance_ticks(n: int)`, `get_tick()`, `get_calendar() -> Dictionary`, `promoted_id(settlement, household_slot, birth_tick, twin) -> int`, `knob(key) -> Variant`, `players() -> Array` (v0.3: one Dictionary per PlayerSlot `{slot, person, joined, focus_province, flags}`), `local_slot() -> int` (the slot this client controls; 0 single-player), signals `ticked(tick)`, `events_emitted(ids: PackedInt64Array)` (once per tick, batched), `player_joined(slot)`, `player_left(slot)` |
| `ChronicleView` (from `Chronicle.view()`) | `person(id) -> Dictionary` (fields of §6.2, traits as `PackedInt32Array`), `household(id)`, `settlement(id)`, `building(id)`, `faction(id)`, `party(id)`, `site(id)`, `item(id)`, `animal(id)` **[M4]**, `event(id)`, `situation(id)` |
| | bulk: `people_at(place) -> PackedInt64Array`, `residents(settlement)`, `animals_at(place) -> PackedInt64Array` **[M4]**, `parties_near(vpos, radius)`, `sites_near(vpos, radius, kind_tag)`, `prices(settlement) -> Dictionary`, `schedule_of(person, tick) -> Dictionary` |
| | information: `info_of(person, limit) -> Array`, `relationships(person) -> Array`, `opinion(from, to) -> int` |
| | history: `events_since(event_id, filter: Dictionary, limit) -> PackedInt64Array`, `why(event_id, depth) -> Array` (cause chain), `worldline(event_id) -> bool`, `importance(event_id, viewer_pos) -> float` (adds proximity for the viewing player) |
| | crafting (v0.3, CRAFTING §14): `craft_preview(spec: Dictionary) -> Dictionary`: **pure and read-only**, the same function the `craft` applier runs (craft key, stats band, look inputs, the quirk chance as a band, never the drawn result); `craft_profile(settlement) -> Dictionary` |
| | multiplayer: `standing(faction, person) -> float`, `ledger(slot) -> Array` (item records, host-authoritative) |
| | content: `site_descriptor(site) -> Dictionary`, `building_plan_input(building) -> Dictionary` (type, lot, culture, owner traits, wealth, history, `plan_seed`), `npc_look_input(person) -> Dictionary`, `animal_head_seed(animal, head_index) -> int` **[M4]** |
| `ChronicleRng` (static) | `mix64(x)`, `rng(seed, entity, stream, key, n)`, `plan_rng(plan_seed) -> PlanRng` |
| `PersonView`-style helpers | GDScript `Actor` wraps an ID and calls `ChronicleView.person(id)` lazily; a dead or folded ID returns `{}` and the Actor reports `is_valid() == false` |

Dictionary keys are documented in `docs/API_CHRONICLE.md` (to be written with the M1 binding) and are append-only.

**M4 view wire schemas (v0.4, append-only keys; fixed-point values converted to display `float` at this boundary per §3.3):**
- **`prices(settlement) -> Dictionary`** (local settlement price table & `market_cross` `price_board` / G-55 shop feed):
  `{settlement: int, tick: int, goods_set: StringName, price_band: float, goods: Array[Dictionary], neighbours: Array[Dictionary]}`.
  Each element of `goods` (length `G`, in §6.4 canonical `Good` index order `0..G−1`) is
  `{index: int, core_token: StringName, tags: Array[StringName], base: float, price: float, price_smoothed: float, index_ratio: float, trend: float, band: StringName, stock: float, demand: float, last_shock_event: int}`
  where `index_ratio = price / base`, `trend = (price − price_smoothed) / price_smoothed`, `band ∈ {glut, cheap, fair, dear, scarce}`
  (thresholds `≤ 0.60, ≤ 0.85, ≤ 1.20, < 1.80, ≥ 1.80` of `base`), and `last_shock_event` is the newest relevant
  `PriceShock`/`Famine`/`Drought`/`FireContained`/`Sacked`/`CaravanLost` `EventId` within 90 days (`0` if none).
  Each `neighbours` entry is `{settlement: int, prices_smoothed: PackedFloat32Array}` for route-adjacent towns (for
  price-board trade hints and `dialogue/topics.json → prices`).
- **`schedule_of(person, tick) -> Dictionary`** (NPC room-slot schedule anchor, §11.4):
  `{person: int, tick: int, phase: int, phase_token: StringName, building: int, place: int, room_kind: StringName, slot_kind: StringName, slot_index: int, owner_scope: StringName, hours_template: StringName, phase_start: int, phase_end: int, override: StringName, jitter_vox: Vector2i}`
  (`phase` = `SchedulePhase` `0..7`; `slot_kind ∈ {"work", "sleep", "sit", ""}`; `slot_index = −1` when outdoor/transit;
  `owner_scope ∈ {"household", "business", "renter", "faith", "faction", "public"}`; `hours_template` from `_vocab.hours`
  or `""`; `override ∈ {"", "fire", "curfew", "siege", "plague", "weather", "holiday"}`).
- **`party(id) -> Dictionary`** (and each row of `parties_near(vpos, radius)`):
  `{id: int, kind: StringName, owner: int, leader: int, notables: PackedInt64Array, home: int, goal: int, order: int, order_token: StringName, x: int, z: int, origin_x: int, origin_z: int, speed: int, troops: int, strength: float, morale: float, supplies: float, depart: int, arrive: int, cargo: PackedFloat32Array}`
  where `(x, z)` is the evaluated `party_pos(p, tick)` (§6.8) and `cargo` has length `G` in §6.4 `Good` order.
- **`animal(id) -> Dictionary`** and **`animal_head_seed(animal, head_index) -> int`** (M4 `ANML` views, §6.13):
  `animal(id)` returns `{id: int, species: StringName, kind: int, kind_token: StringName, owner: int, home: int, location: int, name_seed: int, birth_tick: int, death_tick: int, bold: int, hot: int, health: int, value: float, count: int, flags: Array[StringName], plan_seed: int}`.
  `plan_seed` is **[derived]** by Chronicle (not stored in `ANML` v1) as
  `(u32)(rng(world_seed, animal.id, GEN_AnimalTraits, 1, 0) >> 32)` (head `0`, `key = 1`);
  `animal_head_seed(animal, head_index)` returns `(u32)(rng(world_seed, animal.id, GEN_AnimalTraits, head_index + 1, 0) >> 32)`
  for `head_index ∈ 0..count−1` (`0` if invalid or out of range; equal to `plan_seed` at `head_index = 0`), so the
  Bubble never reads `world_seed` (§4.4).
- **`site_descriptor(site) -> Dictionary`** (`realm-site-descriptor/1`, M3, §6.5 & §6.9): byte-identical to
  `chronicle_cli --site <id> --json`; `buildings[*].flags` includes `"cleared"` (`BF_CLEARED = 64`),
  `buildings[*].history[*]` carries `{tick, year, change, event, event_kind, detail}`, and all exported lots satisfy
  `lot_overlaps() == 0`.

### 17.3 Writing: commands and deeds only

| Method | Use |
|---|---|
| `submit(actor_id: int, op: StringName, args: Dictionary, client_seq: int) -> int` | v0.3: a `PlayerCommand` (§20.2) from the slot that owns `actor_id` (buy, sell, pay, give_item, take_item, accept_quest, join_faction, set_directive, rest, travel_to, **craft**, **eat**, **dig**, **build_piece**, …). Returns the journal seq. Validated at apply; the result arrives as Events. Single-player code passes the local slot's person and its own counter. |
| `submit_deed(deed: Dictionary) -> int` | a Deed from a Bubble's DeedResolver (§10.1), stamped with that Bubble's slot. Floats are converted here and journaled. |
| `bubble_enter(slot, site)`, `bubble_leave(slot, site)`, `set_focus_province(slot, id)` | per-slot tier changes (journaled, §20.4) |
| `promote(settlement, household, member_index) -> int`, `demote(person)` | §11 (journaled) |
| `commoners(settlement_id) -> Array`, `household_people(household_id) -> Array`, `promote(household_id, member, role) -> bool` | cloud PR, bound: a town's grown household members who have no Person row, with the id, name, sex, age and traits `World::member_person` says they will keep; who lives in a house; and one of them raised by a journaled `Promote` (§11.2) at the next tick, with a role word (never ruler, heir, noble or child). The first two only read |
| `request_compression(slot, factor)` | v0.3: a slot asks for sleep/travel compression; applied only when every active slot has an open request (§20.6) |
| `set_knob(key, value)` | live `world` knobs, host only (§13.1); `player`-scope knobs are set on the slot's `PLYR` data without a command |

New player commands (v0.3; ops appended, names as exposed):
- `craft {recipe, inputs[≤8] (item records or goods), station, technique}`: CRAFTING §14. The applier computes the
  craft key, draws variance on `CRF_Variance` (entity = actor, key = the actor's craft counter) and quirks, writes an
  item record to the slot's ledger, and emits `Crafted` only under §6.12's rule.
- `eat {item or good, amount}`: needs (`player.needs`), feast buffs (`CRF_Feast`), spoilage and poison checks; a
  harmful dish fed to someone else arrives as a `Poison` Deed, not through `eat`.
- `dig {cell, amount}` and `build_piece {piece, pos, rot}`: player building (GAPS G-1); completed structures register
  Building rows owned by the actor (§6.5, §6.9).
- `directive {faction, kind, settlement}` (`OP_P_DIRECTIVE`, 2026-12-18): a leader's directive (§20.8). GDExtension:
  `submit_directive(actor_id, slot, kind, settlement_id, client_seq)` (faction = the actor's liege), with the reads
  `directive_check(actor_id, kind, settlement_id)` (also `cost`, what the decree takes from the treasury at once, and
  `host`, the men it calls up: `directive_cost`, the figure the applier charges), `get_directives()`, `get_realm_policy(faction_id)`,
  `directive_rejections(since)` and `directive_kinds()`.

There is no setter on any view. GDScript code that needs to change world state goes through `submit`; a missing op
is added to `ops.h`, not worked around.

### 17.4 Bubble ownership

While a person is `IN_BUBBLE`: the Bubble owns their position, animation and combat state (**[local]**). The Chronicle
owns everything in §6.2. The Bubble reads `schedule_of()` and `ProposeGoal` commands and reports Deeds; it never
edits Chronicle fields directly.

---

## 18. Lint and review checklist (for every Chronicle change)

1. No forbidden tokens (§3.3), no theme nouns (§14.1).
2. Every new random draw uses a `Stream` that is listed in §13.3 with a scale knob, through `ctx.rng`.
3. New fields are added at the **end** of their table, with a chunk version bump and migration; staged fields (§6.1)
   are serialised in contract order when they land.
4. New event kinds, deed kinds, situation kinds, ops, streams, entity types and core tokens are appended, never
   inserted.
5. Every new sim variable names its player-facing surface (P3) in the design ledger.
6. Goldens are re-blessed with a reason, or unchanged.
7. (v0.3) No code reads "the player": player identity comes from the `PlayerSlot` table, a command's `actor_id`, or an
   event's actors (§20).
8. (v0.3) Sim systems read only `world`-scope knobs (lint L13).
9. (v0.3) Every new chunk ships its delta encoder in the same change (§20.5).

---

## 19. Provisional register and change log

| Item | Section | Decide by |
|---|---|---|
| intercalary festival week | §2.1 | M6 |
| PractRand quality test | §4.1 | M1 |
| Party home province = nearest settlement's province | §8.1 | M2 (Map lands) |
| view read-lock vs double buffer | §8.3 | M2 |
| abstract ↔ MatterSim fire seeding rule | §12 | M4 |
| save chunk compression | §15.1 | M4 |
| `docs/API_CHRONICLE.md` key lists | §17.2 | M2 |
| Info and Relationship caps of the M1 World tier (8 / 16) | §6.11 | M2 |
| `chronicle/` at the repo root (Track S deviation 1, accepted provisionally) | §17.1 | M2 merge into `gdx/src/chronicle/` |
| `apprenticeship` situation kind (CRAFTING §16) | §6.11 | M4, with QUESTS |
| judgement rows for deed kinds 35–40 | §10.1 | M4, with DIALOGUE |
| player-slot count above 1, network transport | §20 | post-1.0 (owner decision) |

**Track S deviations (M1_TRACK_S §4), v0.3 decisions.** 1 repo-root location: accepted provisionally (register above).
2 `sim_time.h`: accepted (§2.1). 3 `workers[]` saved: accepted as state (§6.4). 4 no Map chunk, `KNOB` hashed every
decade: accepted (`MAP_` staged, `KNOB` first, §15.2, §13.1). 5 abstract fire fields: accepted (§6.4, §12). 6 sack and
battle draws carried in commands: accepted (§8.4). 7 payload commands: accepted (§8.4). 8 persons in two tables:
accepted (§15.2). 9 negative pre-epoch ticks: accepted (§2.1). §5 proposals (INFO/RELN layouts, promoted-id triggers,
divergence gate): accepted (§15.2, §11, §16.3). No deviation is rejected; §19.1 lists where the code must still move.

**Track S M3 deviations & audit questions (M1_TRACK_S §9–§11), v0.4 decisions.** All five M3 proposed deviations and
both §9 open contract questions are **adopted**: (1) `MON_Migrate` binds `monsters.migration_rate` (§13.3, §19.1 item
3, matching `chronicle/src/worldgen.cpp`); (2) `DLT2` per-table chunk versions and version-mismatch refusal codified in
§15.3, §19.1 item 17 & §20.5; (3) `Building.history` uses `BuildingMark {event, tick, change, detail}` rows (`event = 0`
when no standalone Event exists yet), plus M3 conversion/abstract-fire event staging (§6.5) and settlement `Site`
`biome` class / zero `population`/`threat` conventions (§6.9); (4) `BF_CLEARED = 64` and `cleared` (`BH_CLEARED = 9`)
building history change with cleared-plot reuse before new spiral plots (§6.5, §12); (5) cross-settlement lot
non-overlap invariant `lot_overlaps() == 0` across all settlements (§6.5, §6.9).

| Version | Date | Change |
|---|---|---|
| 0.1 | 2026-12-10 | First draft (M0). Decisions: tick = 1 game minute; 360-day calendar with 6-day weeks; SplitMix64 counter RNG with per-domain salt; 7-bit type / hashed-flag ID layout; per-pass shuffle key in front of (issuer, seq); separate MatterSim `blame` array (the existing `cause` byte stays a process code); hash over the canonical save bytes. |
| 0.2 | 2026-12-10 | M0 review. Stream registry names (schema `rng_streams[].enum`/`side`) mapped 1:1 onto §4.3 constants, lint L10/L11; §13.3 rewritten with real schema keys (40 phantom knob names removed, 30 knobs added to the schema incl. `rng.salt.*`, `sim.fire_lethality`, `politics.diplomacy_rate`, `politics.law_harshness`, `content.gore_decay_days`, `content.flora_density`); appended DEM_NotableDeath, POL_RevoltResponse, GEN_Background, PPL_Witness, POL_Colony, INJ_DarkEvent, CNT_BiomeQuirk, CNT_Flora, MAG_Surge; `time.scale` replaced by `time.day_length_min`; live flag defined; seasons must divide 360; daily economy stays unsliced (spike d); Party home province provisional. Goldens re-blessed (knob table and streams changed). |
| 0.3 | 2026-12-10 | Registry integration pass (DESIGN_DATA_INDEX §5/§6a, STRUCTURES, CRAFTING, GAPS, MULTIPLAYER_READY, M1_TRACK_S). **Multiplayer made concrete (§20)**: PlayerSlot table + `PSLT` chunk, `PlayerCommand {actor_id, slot, client_seq}`, journal sorted by `(arrival, slot, seq)`, union focus set, per-slot bubbles, delta encoders, `Standing` replaces `standing_with_player`, knob `scope`. **Streams**: 28 constants appended (97 → 125) (WG 0x0E–0x11, GEN 0x0A–0x0B, POL 0x0B, MON 0x06–0x07, QST 0x07–0x08, CNT 0x0B–0x0F, MAG 0x04–0x07, new domains CRF 0x0E and PLR 0x0F) with §13.3 rows; `QST_Reward` split to `quests.rewards`. **Tables**: entity type 16 Animal (§6.13); staged-field rule; NameRef lineage/parent seeds; Person flag bits, accepted extensions, genesis `resource_nudge`/`hardship`; Settlement accepted extensions, `workers` as state, `CraftProfile`; Building `style_culture`, `district`, roles; Site `hoard_value`, `sanctity`, `last_entered_tick`, `stage`, player-hamlet path; Item craft fields + per-player ledger + promotion caps; Situation kinds enumerated (fire = 12, opportunity = 13), `subkind`/`strikes`/`ladder`; Quest `variant`/`credit`/predicates; BuildIntent `convert`; bonds companion/life_debt; Party orders aligned with M1 code. **Enums**: EventKind numbered (0–46 = M1 code, 47–103 appended) with aliases; Event `deed_kind`; DeedKind numbered 0–40. **Scheduler**: monthly-sliced lairs, weekly stir. **API**: `players()`, `submit(actor_id, …, client_seq)`, `craft_preview`, commands craft/eat/dig/build_piece/RequestCompression. **Tokens**: building roles, `reagent`, `air`, damage types, weapon families blunt/thrown, monster families, light kinds, 19 skills, content-token rule. **Gates**: divergence wording, two-player gate. All nine Track S deviations accepted. Goldens must be re-blessed when Chronicle conforms (§19.1). |
| 0.4 | 2026-12-12 | M3 Chronicle deviation reconciliation (M1_TRACK_S §9–§11) + M4 wire formats pinned. **Adopted deviations:** `MON_Migrate` confirmed bound to `monsters.migration_rate` (§13.3, §19.1 item 3); `DLT2` delta wire header with per-table `u16 chunk_version` and version-mismatch refusal codified (§15.3, §19.1 item 17, §20.5); `Building.history` adopted as `BuildingMark {event, tick, change, detail}` with `BuildingChange` 0–9 and M3 conversion/burn event staging (§6.5); `BF_CLEARED = 64` / `cleared` history mark and cleared-plot reuse adopted (§6.5, §12); settlement `Site` `biome` (`u16` on `SITE` v1 wire, widening §5.2 `BiomeId = u8`) / zero `population`/`threat` conventions and global cross-settlement lot non-overlap invariant `lot_overlaps() == 0` adopted (§5.2, §6.5, §6.9). **M4 wire formats pinned:** `ANML` v1 76-byte fixed-width binary layout with bare `u32 name_seed`, herd/flock `count: u16`, `HERD 16` / `PENNED 32` flags, and Chronicle-derived per-head Bubble seeds (`GEN_AnimalTraits` `key = head_index + 1`, exposed via `plan_seed` / `animal_head_seed`; §4.3, §6.13, §15.2, §17.2); basic-8 `Good` wire order, `economy.price_band` formula, and `prices(settlement)` price-board feed (§6.4, §17.2); caravan `Party` `cargo[G]`, `depart`/`arrive` leg interpolation and encounter/escort/raid hooks (§6.8, §17.2); `SchedulePhase` (`0..7`), `_vocab.hours` + `_vocab.rooms` `slots {work, sleep, sit, store, owner_scope}` anchor resolution and `schedule_of(person, tick)` view schema (§6.2, §11.4, §17.2). Schema remains v2 (275 knobs, 125 streams). See §19.2. |
| 0.4+ | 2026-12-18 | **Player directives (§20.8), hash-neutral.** `OP_P_DIRECTIVE` appended; `DirectiveKind`/`DirectiveReject` core tokens; staged optional `DIRV` chunk (not hashed, saved or delta-encoded while empty, §15.2); staged world knobs (`"staged": true`, omitted from `KNOB` at their default, §13.1): 10 `politics.directive_*` knobs (schema 285 knobs). `PolicyEnacted`/`PolicyRepealed` emitted. Every golden and long golden unchanged (no re-bless). |
| 0.4+ | 2026-12-23 | **The players' own sky on the roads (§20.14), hash-neutral.** `OP_ROAD_WEATHER`, `RoadPass` and `CaravanHazard` 5-8 appended; staged optional `RWTH` chunk between `DIRV` and `SCHD` (not hashed, saved or delta-encoded while nobody told the weather). Every golden and long golden unchanged (no re-bless). |

### 19.1 Conformance list for Chronicle (v0.3)

What `chronicle/src` must change to conform to v0.3 (none of it was edited by the integration pass):

1. `contract.h`: `CONTRACT_VERSION_MINOR = 3`.
2. `knob_ids.h`: regenerate with `tools/gen_knob_ids.py` (schema v2: 275 knobs, all new ones appended; fingerprint
   changes). `KNOB` chunk writes only `scope: world` knobs.
3. `streams.h`: append the v0.3 constants of §4.3 (domains 0x0E CRF and 0x0F PLR are new; `stream_slot` already sizes
   16 × 32). Bind each to the first knob of its §13.3 row; `QST_Reward` now binds `quests.reward_scale`; updated rows
   (GEN_Name, GEN_Traits, MON_Raid, …) keep their first knob. **Confirmed in v0.4 (adopted from M1_TRACK_S §9, matching
   §13.3 and `chronicle/src/worldgen.cpp`):** `MON_Migrate` binds the second knob of its row, `monsters.migration_rate`
   (`MON_Raid` and `MON_Hunt` bind `monsters.raid_rate`; gated by `tests/streams_bind.sh`).
4. Situation kinds: renumber `SK_FIRE` 7 → **12**; add `caravan_missing 7`, `ambition_blocked 8`, `heresy 9`,
   `siege 10`, `lost_item 11`, `opportunity 13`; append `event`, `subkind`, `strikes`, `ladder` to the Situation row.
5. Events: append `deed_kind: u16` to the Event row (EVNT chunk version +1); append EventKinds 47–103 in §6.12 order.
6. Add the `DeedKind` enum (§10.1) and `Deed.slot`.
7. Person flags: define `IN_BUBBLE 32`, `CAPTIVE 64`, `COMPANION 256`, `HIDDEN_IDENTITY 512` (existing bits unchanged).
8. Bonds: add `COMPANION 256`, `LIFE_DEBT 512`; never evict `life_debt`.
9. Party orders: append `Raid 5, Patrol 6, Flee 7, Escort 8, Hunt 9`.
10. NameRef: append `lineage_seed`, `parent_seed` (person and faction names; PERS/FCTN chunk versions +1).
11. Settlement: stock/price arrays are length G (already); `workers` stays saved (no change); `craft_profile` at M5.
12. Faction: drop `standing_with_player` (never implemented); `Standing` side table at M7.
13. `PlayerSlot` table and `PSLT` chunk (after `SITU`, before `SCHD` once ANML is present); the person with flag
    `PLAYER` must have a slot row; the bubble/focus code takes a slot.
14. `SetFocusProvince(slot, province)`; Region scope = union of the slots' focus provinces.
15. Journal entries `{arrival, slot, seq, kind, payload}` sorted by `(arrival, slot, seq)`; add kinds PlayerJoin,
    PlayerLeave, RequestCompression.
16. `PlayerCommand` path in P0: `issuer = actor_id`, `seq = client_seq`, slot-owns-actor validation.
17. Delta encoders for every contract chunk (§20.5) and the snapshot+delta round-trip gate. **Codified in v0.4 (adopted
    from M1_TRACK_S §9):** delta format `DLT2` embeds each table's `u16 chunk_version` in the table header and refuses
    mismatched chunk versions (`--delta-check`).
18. `ANML` chunk and Animal table at M4; Building/Site/Item fields at M3/M5 as tagged.
19. Genesis: add the `resource_nudge` and `hardship` terms (no new draws) when their data lands.
20. Lairs: monthly-sliced pass in P5, weekly stir in P6, yearly growth only for cadence `yearly` and epoch history.
21. Divergence gate: switch to the 10/20 vs 0/20 sequence test; add the two-player gate at M4.
22. Re-bless goldens with a `tests/goldens/CHANGELOG.md` entry (knob table and fingerprint changed even with no
    behaviour change).
23. `rules.h` / `rules.py` twin: unchanged (24 rules); `magic.schools` option names changed (heat/cold/charge/…,
    migrations in schema `option_migrations`) and `time.start_season` defaults to `random`; any code that reads either
    must follow.

### 19.2 Conformance list for Chronicle (v0.4)

Status of v0.4 items against `chronicle/src` (none of `chronicle/` was edited by this contract pass):

1. **Already implemented in Chronicle (M3 / §19.1 audit):** `MON_Migrate` → `monsters.migration_rate` (`worldgen.cpp`,
   `tests/streams_bind.sh`), `DLT2` versioned delta headers and refusal (`save.cpp`, `--delta-check`), `BLDG` v1 with
   `BuildingMark` rows and `BF_CLEARED = 64` / `cleared` reuse (`sites.cpp`, `core_tokens.h`), `SITE` v1 with
   `lot_overlaps() == 0` (`sites.cpp`, `tests/sites.sh`).
2. **Version bump (when Chronicle adopts v0.4):** set `CONTRACT_VERSION_MINOR = 4` in `chronicle/src/contract.h` and
   re-bless goldens with a `tests/goldens/CHANGELOG.md` entry (because `CONTRACT_MINOR` enters the §16.1 state-hash
   seed).
3. **M4 wire formats (staged for M4 implementation):**
   - `ANML` v1 chunk & `Animal` table (76 bytes/row fixed width with bare `u32 name_seed`, `count: u16`, `HERD 16` /
     `PENNED 32` flags, §6.13), `DLT2` table entry, and `animal(id)` (with derived `plan_seed`) / `animals_at(place)` /
     `animal_head_seed(animal, head_index)` views (§17.2).
   - `prices(settlement)` read-only view (§6.4, §17.2) feeding the `market_cross` `price_board`, G-55 shops and
     `dialogue/topics.json → prices`.
   - `PRTY` M4 fields (`notables`, `strength`) and `party(id)` / `parties_near()` view exposing evaluated `party_pos`,
     `cargo[G]`, `depart`, `arrive` (§6.8, §17.2).
   - `Person.schedule_phase` (`SchedulePhase` 0–7) and `schedule_of(person, tick)` room-slot anchor view resolved
     against `data/structures/_vocab.json` `hours` and `rooms[*].slots` (§6.2, §11.4, §17.2).

---

## 20. Multiplayer-ready (owner decision 2026-12-10; concrete in v0.3)

Binding source: `docs/MULTIPLAYER_READY.md`. The initial release is single-player; nothing here adds networking. It
fixes the shapes so that a later network layer is a transport, not a rewrite.

### 20.1 PlayerSlot

`PlayerSlot {u8 slot; EntityId person; Tick joined; EntityId focus_province; u32 last_client_seq; u8 flags}` (§6.11),
saved and hashed in `PSLT`, sorted by slot. A player is an ordinary Person (`tier_state = Player`, flag `PLAYER`).
Joining creates (or adopts) the Person and the slot row through a journaled `PlayerJoin` and emits `PlayerJoined`;
leaving clears `ACTIVE`, keeps the Person in the world (as a Permanent person, who may be absent) and emits
`PlayerLeft`. Slot 0 is the host. Single-player is one slot.

### 20.2 PlayerCommand

`PlayerCommand {EntityId actor_id; u8 slot; u32 client_seq; u16 op; args}`. `client_seq` increases by one per command
per slot and is checked against `last_client_seq` (duplicates and gaps are rejected and logged, never reordered).
Routing:
- **Sim commands** (state in §6) are journaled and applied in P0, sorted `(arrival, slot, client_seq)`.
- **Bubble commands** (movement, swings, casting, building pieces) go to the host's Bubble, which is authoritative;
  their consequences reach the sim only as Deeds (§10) stamped with the slot.
Clients predict locally and reconcile against host state; nothing a client predicts is hashed.

### 20.3 Bubbles

One Bubble per active slot, centred on its player. Overlapping bubbles merge into one Bubble (owner = the lowest slot
among them) and split again when they separate. Deeds carry the reporting slot. Budgets for each Bubble come from
`machine`-scope knobs of the host.

### 20.4 Focus set

Tier promotion (§11) and Region scope (§1.1) use the **set** of focus provinces, one per slot. A province is in Region
scope while any slot focuses it or a neighbour of it. `importance()` proximity is per viewing player.

### 20.5 Delta encoders

Every runtime-mutable chunk (contract and non-contract, including `BUBL` and `LDGR`) has a versioned
`encode_delta/apply_delta` pair keyed by `EntityId` (or player `slot` for `PSLT`, or `0` for single-row chunks `KNOB`,
`SCHD`, `JRNL`) with per-row field masks (§15.3). Saves (keyframe + deltas), the network and history scrubbing use the
same encoders; a chunk version bump bumps its encoder.

**`DLT2` wire format (v0.4, adopted from M1_TRACK_S §9, replacing unversioned `DLT1`).** Little-endian throughout:

```
header:      u32 magic = 0x32544C44 ("DLT2")
             Tick base_tick, Tick target_tick, u64 base_hash, u64 target_hash
tables:      for each delta-encoded table in canonical chunk order (§15.2, followed by JRNL):
                 u32 tag (FourCC)  u16 chunk_version  u32 row_count  u32 body_len  u8 body[body_len]
row in body: u64 key  u8 mode (DM_PATCH = 0 | DM_FULL = 1)
             if DM_FULL (new row or variable-length field count changed):
                 u32 row_len  u8 row_bytes[row_len]              // identical to canonical save row I/O
             if DM_PATCH (existing row, same scalar count F):
                 u32 F  u8 bitmask[(F + 7) / 8]  u32 fields_len  u8 fields[fields_len]
                 // each set bit i emits: u8 scalar_len (1..8) + u8 bytes[scalar_len]
```

**Refusal rules (`apply_delta`):**
1. Refuse if `magic != "DLT2"`, or if `base_tick != world.tick`, or if `base_hash != state_hash()`.
2. For each table, refuse if `tag` breaks canonical order or if **`chunk_version` differs from the reader's
   `chunk_version`** for that chunk (error names the table, delta version, and reader version; no silent partial apply).
3. Refuse if a `DM_PATCH` targets a missing key, if its scalar count `F` disagrees with the base row, or if any row or
   table body is truncated or has trailing bytes.
4. After applying all tables and rebuilding `[derived]` caches (`rebuild_derived()`), refuse if `state_hash() !=
   target_hash`. The `--delta-check` gate tests both round-trip hash equality and chunk-version mismatch refusal.

### 20.6 Time

Time runs for everyone. Pause is a host setting (single-player: pause freely). Sleep and travel compression need a
`RequestCompression` from every active slot; the host applies the smallest requested factor. No per-player clocks.

### 20.7 Gate

From M4, the two-player gate (§16.3) runs nightly.

### 20.8 Directives (P5 leader verbs, 2026-12-18)

A player who leads (or serves) a realm gives it a **directive** that biases the realm AI for
`politics.directive_days` (default 180 days). `OP_P_DIRECTIVE` (appended `Op`) is a `PlayerCommand`: target = faction,
`a0` = `DirectiveKind` (`raise_taxes 1, lower_taxes 2, make_peace 3, muster 4, build_wall 5`, append-only), `a1` = the
target settlement of `build_wall`.

**Who may issue (`directive_check`, `chronicle/src/players.cpp`).** The issuer is alive and not captive; the faction is a
living realm with a capital; the issuer is **sworn** to it (`liege == faction`) and is an **officer**: its ruler or
heir, an office holder (`Person.office`), a ruler/heir/noble/official by role, or a sworn member with
`fame >= politics.directive_min_fame`. A player is an ordinary Person, so an adopted noble or official directs at once
and a newcomer earns it by fame. One active directive of each kind per realm (per target town for `build_wall` and
`declare_war`), so several measures hold in a season; enacting `raise_taxes` repeals a `lower_taxes` in force and the
reverse (`PolicyRepealed`, caused by the new enactment); the `DIRV` table is sorted by faction, kind, target. `make_peace` needs a war, `muster` coin, `build_wall`
an own settlement below `politics.directive_wall_max` and `politics.directive_wall_cost` in the treasury. A refusal is
logged in diagnostics as `{tick, slot, seq, 100 + DirectiveReject}` (`no_actor 1, bad_kind 2, bad_realm 3, not_sworn 4,
not_officer 5, active 6, at_peace 7, treasury 8, bad_settlement 9, walls_max 10`).

**Effects (existing draws only: a directive changes chances and amounts, never the number of draws).**
raise/lower taxes multiply the monthly tax rate (`politics.directive_tax_raise` / `_lower`) and add/subtract
`politics.directive_unrest_raise` / `_lower` to every town's daily unrest target; `make_peace` adds
`politics.directive_peace_bonus` to the monthly peace chance (same `POL_Diplomacy` draw) and becomes the treaty's second
cause; `muster` raises the host at once (even in peace; `EK_ARMY_RAISED` caused by the decree), keeps it under arms
at home while the directive holds and multiplies the war levy by `politics.directive_muster_levy`; a `declare_war` the
crown decrees also raises the host at once at the plain levy when none is under arms (the treasury pays, at most half); `build_wall` pays
the treasury and raises `Settlement.walls` by one at once (a `BR_WALL` Building row waits for a wall building type in
`sites.cpp`). Enacting emits `PolicyEnacted` (place = capital or the target town, actors issuer/faction/target,
`subkind` = `DirectiveKind`, importance 0.6); the daily pass lapses it with `PolicyRepealed` (cause = the enactment,
importance 0.35). `DirectiveKind` values are the first policy tags of `PolicyEnacted.subkind` (§6.12); the M7
`POLI` Policy instances may later absorb `DIRV`. State: `DIRV` (§15.2); knobs: staged (§13.1).

**A ruler's war (`declare_war`, cloud U; `players.cpp` "a ruler's war").** Kinds are appended: `terms_white 7,
terms_take_tribute 8, terms_pay_tribute 9, terms_take_town 10, terms_cede_town 11, recall_war 12` (applied at once, never
held in `DIRV`) and `terms_dictated 13` (an event's `subkind` only; nobody issues it). A decree war's two hosts wait at home
until `politics.war_march_hour` of the next morning (a war declared less than six hours before that hour marches a day later); until then `recall_war` ends it at the cost of legitimacy (0.03).
At that hour at most `politics.war_answer_max` neighbours join the named realm's host with their levy: realms that border
either side, are at peace with everyone, hold no pact with the declaring realm, whose ruler thinks no better than +300 of
its ruler, and that it outweighs by `politics.war_answer_fear`; a named realm that is not itself outweighed so gets no
help. Each joining emits `AllianceCall` (`subkind` 3; actors the named realm, the declaring realm, the one that answers;
payload its men). A decree war calls out at least 40 hands a realm, or `politics.war_levy_floor_share` of its people, up to
120; a neighbour that answers sends its plain levy only.
`call_league 14` (cloud U; a1 = a town of the realm it is against; applied at once): a ruler whose realm a neighbour outweighs by
`politics.war_answer_fear` binds up to `politics.war_league_max` realms that border either, fear the same neighbour, are at peace,
hold no pact with it and whose rulers think no worse of the caller than -300 (and every member of a league they already stand in) by
`TK_LEAGUE` treaties through `OP_LEAGUE`; 25 coin a realm, and the strong neighbour's ruler thinks 200 the worse of the caller. Needs
`politics.model` living. At the march of a decree war against it at most `politics.war_league_max` of those bound (at peace, the strongest first; a league the realms formed by themselves counts) send their plain levies to the caller's host (`AllianceCall`
`subkind` 3, the caller first). Rejections: 17 `no_partner`, 18 `not_feared`. Upkeep, the second war, the plain peace and the tribute read `politics.war_upkeep`, `war_feed_days`,
`war_white_peace_days`, `war_tribute_share`. A town of a realm whose host is gone falls within `politics.war_siege_days` of siege in
a decree war. When the siege of a **player's** capital succeeds while the realm still has another town or
50 coin, the victor dictates a peace instead (a town, the tribute of a score of 3, legitimacy 0.15) and the realm lives;
otherwise the town falls and the realm with it (`RealmFell`), and the player lives on as a subject. A player's realm is not
annexed in peace. No draw anywhere; only worlds with a decree war or a player on a throne are touched.

`leave_league 15` (cloud U; a1 = a town of the realm it is against; applied at once): the ruler's treaties of that league go, and each partner's ruler thinks 150 the
worse of him. It is the answer "no" to a **call to arms** (`war_calls`: a league partner of a realm a player rules is at war with their threat). `declare_war` is the
answer "yes", and for a called war it needs no common border. Three days (`kCallDays`, counted from the war, the treaty or the reign, whichever is last) without an answer leave the
league for him: the same event with payload[1] = 0. Refusal: `DR_NO_PARTNER`. **A realm a player rules draws as before but acts only by decree:** no war, league, union or peace of
its own (`faction_decide`, `played`). A realm behind in the score of a war with a player's draws no peace either: its terms are the ruler's to take. **A war another ruler declares on it** (`war_brought`) stands as that ruler's `declare_war` directive on its capital, so the rules of
a decree war hold for both sides, and `war_answer` also brings the player's own league. No format change: directives, treaties and events as before.

**Envoys in peace** (cloud U; a1 = a town of the realm they ride to; the crown's alone; applied at once; `players.cpp` `envoy_check`): `envoy_gift 16` moves a twentieth of the treasury (60 to 500 coin) and warms that ruler by 120, once in 30 days
for each realm (`active`); `envoy_pact 17` binds both by a treaty of kind `TK_PACT 3` when that ruler thinks at least +100 of this one, +250 when his realm outweighs it by `politics.war_answer_fear` (19 `cold`), nothing binds them yet and they are at peace; `break_pact 18` ends it:
that ruler thinks 300 the worse of him and no better than -100, every other ruler 60, legitimacy falls by 0.03. A pact counts for `pacted` (no war between the two). When a friend is attacked (he did not declare the war) `war_calls` calls the
player as a league does; `leave_league` or three days' silence ends the pact (event payload[1] of 2 or 3). When the player is attacked, his friends with a free hand march in his host with his league (`defenders_of`).
A league called with a friend in it replaces the pact.
**Embassies at a player's court** (`court_initiative`, monthly, only for a realm a player rules, at peace, `politics.model` living, `politics.court_initiative` > 0; a counter draw on `POL_Diplomacy` at keys of its own):
`AllianceCall` `subkind` 4 (a pact offered) or 5 (a tribute asked; payload the coin), actors the realm that sends, the player's, its ruler. Open for five days (`embassies`) until `envoy_pact`, `pay_demand 19`,
`send_home 20` or the daily lapse (`send_home` with the player's silence). A tribute sent home costs 100 of that ruler's opinion and, by a draw keyed on the embassy (a half, by Bold and Kind), brings his war.
**The court of a ruler a player serves** (cloud W; `politics.court_subjects`, a share of `politics.court_initiative`; the realm of a player's `liege` whose leader is no player; once in 360 days at most): a tribute is asked of him in the same way, never a pact.
His answer (`court_pays`) is fixed for the embassy: he pays when the treasury holds twice the sum and a draw on `POL_Diplomacy` (a half, by Kind and Bold) says so. Any person of the realm may carry it, no office wanted: `bear_as_is 21`, `bear_kinder 22`, `bear_ruder 23`,
or `bear_paid 24` (the sum out of the bearer's own purse, which the game debits). The event is `pay_demand` or `send_home` with the bearer as agent; the way stands in payload[0] of the first and payload[1] of the second. Sent home it costs 100, 50 or 150 of that ruler's opinion, and
the chance of war is the above, an eighth of it, or half as much again. Nobody carries it: on the fifth day the ruler's own answer goes, at 100 and a quarter of that chance. `court_embassies(actor)` lists those that wait; `war_terms` has `why_bearer`, `why_way`, `why_mine`. Without a player in the world nothing differs.

**Fame travels** (cloud U; SPEC_LEDGER G052). A player's deed is judged at once in the town where it was done. The province's notables (standing 2) and the realm's court (standing 3) hear of it on the day word reaches
their town: a day for every 15 km begun (`news_days`, at most 40), and think of him then. The words under way are `World::news` (chunk `NEWS`, optional: absent while empty, so worlds without a player and older saves are
unchanged). `news_day` runs daily, serial, without a draw.

**What the history remembers** (cloud U; SPEC_LEDGER S02, S03, S04, S06; `politics.model` living only, so the goldens keep their meaning):
- `EK_SIEGE_LAID` (105): place the town, actors {the besieging realm, the town's realm, the host}, cause the war, payload {men, tier}. The first host before a town keeps the siege; a second one helps it on.
  `EK_SIEGE_LIFTED` (106): actors {the town's realm, the besieger, the host}, cause the laying, payload {days}, `subkind` `SiegeEnd` (`marched off 0, host gone 1, peace 2, driven off 3`). A town taken is `SettlementCaptured` alone.
  A daily pass (`sieges_day`) lifts the siege of a host that has gone. Both are witnessed: they frighten or gladden the town, and are talked of.
- `EK_WAR_DECLARED` without a cause of its own names one (`war_grievance`): the last town taken or sacked, rising, claim, league, siege, battle or peace between the two within 30 years, else hunger in the attacker's
  realm within a year, else its new ruler within five. No draw; it does not change who declares war.
- `OP_STRIKE`: the leader of a plot of 60 days and two people strikes for the seat (6 % a month by Bold and Ambitious) at `plot_odds`' strike, the odds a player has. Won: a coup (`Succession` `subkind` coup, without
  `EF_PLAYER` when no player is in it); lost: the plot is revealed and judged. A plot with a player in it waits for the player. A player put down this way keeps his life and his place in the town, not the crown.
- Nobles and officials without a governor's office may plot too where the seat is elected or the realm is one town, and there ambition counts for more. A plot with no land outside the capital no longer calls a rising that nobody follows.

### 20.9 Live politics cadence (staged, 2026-12-18)

At the live time scale (1 game day ≈ 30 real minutes) the monthly faction/injector pass (P7) runs once every ~15 real
hours, so a play session never sees a new war. Five **staged** world knobs (§13.1: off the `KNOB` line and the hash at
their defaults, so no golden moves) give a live cadence that acts **only while a player slot is active**
(`World::live_player`: some `PlayerSlot` has `PSF_ACTIVE`). History before the first join, and any world without a
player, is the same at every value (only the `KNOB` chunk differs; `tests/cadence.sh`).

- `time.live_politics_days` N (int 1..30, default 30). With N < 30 and a player joined, on every day of the month with
  `day_of_month % N == 0` other than the 1st, the faction pass runs **decisions only** (`intent_faction_live`: peace,
  war, levy, annexation, fealty of free holds, plot uncovered; cohesion, legitimacy, treasury and weariness stay
  monthly) and the injector pass runs whole, both in the P7 position. Every per-pass chance of these passes, and of the
  monthly pass itself, is multiplied by `1 / ceil(30 / N)` (the passes per month), so the rate per month is kept.
  Hourly notable batching is skipped on such a day as on the 1st. N = 30: no extra pass, no scaled chance.
- `politics.live_war_boost` / `politics.live_peace_boost` (default 1.0): with a player joined, further multipliers on
  the war-declaration and peace chances (on top of the scale above).
- `politics.army_speed` (default 1.0): with a player joined, a host's hourly march `speed x 60` is multiplied.
- `politics.siege_rate` (default 1.0): with a player joined, the hourly siege progress (after its 1/240 cap) is
  multiplied.

No new stream, draw kind or state row: an extra pass draws on its own tick's keys. The knobs are read at every use, so
they are ready for `SetKnob`. Making a non-default value the default re-blesses only worlds with a joined player
(the six goldens have none); any save or test hash taken after a join moves.

Godot side: `game/world/realm/live_cadence.gd` (`LiveCadence`) is the one switch. `ENABLED_BY_DEFAULT` (false) decides
whether `ValleySession.boot` and the New Journey wizard's watch-mode world add `LiveCadence.LIVE_KNOBS`
(`time.live_politics_days` 1, `politics.live_war_boost` 300, `politics.live_peace_boost` 60, `politics.siege_rate` 8);
session config / boot opts `live_cadence` and the environment variable `REALM_LIVE_CADENCE` override it per run.

### 20.10 Tax at the collector (staged, 2026-12-18)

The realm's tax collector (GDScript `game/world/realm/realm_collectors.gd`) assesses each player slot standing in a
town of the realm at the realm's own rate (`realm_tax_rate` plus a war surcharge) on purse and holdings, in copper
pennies (cp). The answer reaches the realm as `OP_P_TAX` (appended `Op`), a `PlayerCommand` through the session's
CommandBus: target = the realm, `a0` = cp paid, `a1` = `TaxOutcome` (`paid 0, pleaded 1, refused 2`, append-only),
`a2` = the town where the collector stood.

- **Units.** The treasury counts coin (`fxl`), as Person wealth and the market's prices do; 1 coin = 1 crown = 10 cp
  (`JourneyPurse.CP_PER_CROWN`, the market's `price x 10`). A payment of N cp adds `N / politics.tax_cp_per_coin`
  coin (default 10, fixed point, no rounding to whole coin). The cp come out of the GDScript valley purse, which is the
  player's coin; the player Person's Chronicle wealth is not touched.
- **Paid / pleaded**: the treasury rises by the cp paid (a plea that ends at 0 cp changes nothing).
- **Refused** (`a0` = the share of the cost in 1/10000, 1 to 10000; 0 = the whole, as in every journal before 25 December
  2026; the collector's script takes it from the sum refused, so that a few pennies do not cost what a manor's tax does):
  the town's `unrest` rises at once by `politics.tax_refuse_unrest` (default 0.05; it eases
  back toward its daily target, §6.4) and every officer of the realm (its ruler, heir, office holders, nobles and
  officials sworn to it; the same people as §20.8's station) thinks `politics.tax_refuse_opinion` (default 80 of
  +-1000) worse of the refuser (`Rel.opinion`). This is the player's standing with the realm in Chronicle terms;
  `Chronicle.realm_standing(realm, person)` reads it (ruler's opinion, officers' mean).
- **Validation** (`tax_check`, `players.cpp`): the issuer is a living player, the realm a living `FK_REALM`, the outcome
  known, `0 <= a0 <= 10^8` (at most 10000 when refused), and the town is the realm's. A refusal is logged as
  `{tick, slot, seq, 300 + TaxReject}` (`no_actor 1, bad_realm 2, bad_outcome 3, bad_amount 4, bad_settlement 5`).
- No draw, no event (the collector's card, notice and rumour tell it), no new state row. A world that never sees
  `OP_P_TAX` is unchanged; the three knobs are staged (§13.1). Tests: `chronicle/tests/tax.sh`.

### 20.11 Live caravan hazards (staged, 2026-12-18)

Without a player the daily caravan pass lands a caravan at the first midnight after `Party.arrive`, so a caravan is
never really late (army raids within 2 km aside). While a player slot is active (`World::live_player`), a serial pass
runs every midnight **before** the caravan pass (`caravan_hazards`, `sys_economy.cpp`), over the caravans on the road
(trade or return leg) in ascending id, at each one's interpolated position:

| hazard | stream (entity = the caravan, key) | daily chance | cost |
|---|---|---|---|
| weather | `TRV_Weather`, tick | season (spring 3 %, summer 1.5 %, autumn 4 %, winter 8 %) x2 upland/mountain, x1.5 wetland, x `economy.caravan_weather_delay` | 1-2 days (winter 1-3) |
| war | `TRV_Encounter`, tick | a host at war with the caravan's realm within 8 km of it or 3 km of its goal: 40 % x `economy.caravan_war_delay` | 1-3 days |
| road | `TRV_Encounter`, tick ^ `"ROAD" << 32` | danger = half the province's danger + max(0, 0.5 - the nearest town's safety) + the threat of the worst den (`SR_LAIR` site) of that nearest town within 4 km (the dens of other towns do not count, so an emptied den is felt), clamped to 1: plundered (loaded caravans only) danger x 1 % x `economy.caravan_raid_rate`, else held danger x 15 % x the same | lost, or 1-2 days |

- A delay adds the days (at most 5 a day) to both `depart` and `arrive`, so the leg (and the return leg, which is
  `arrive - depart`) keeps its length; the leg's start point is moved so the caravan stays where it stands. It emits
  `EK_CARAVAN_DELAYED` (appended, 104): place = the settlement nearest the caravan (`Map.nearest`), actors
  {home victim, agent (the enemy realm or the lair; 0 for weather and brigands), goal target, caravan instrument},
  `subkind` = `CaravanHazard` (`weather 1, war 2, bandits 3, beasts 4`, append-only) of the hazard that cost most
  days, payload {days, new arrival tick}, importance 0.15.
- A road raid is `EK_CARAVAN_LOST` with `subkind` = bandits or beasts and actor 1 = the town it was lost near (the
  army raid keeps subkind 0 and actor 1 = the enemy realm); the cargo is gone, the caravan rests 30 days at home and a
  `caravan_missing` Situation opens as for the army raid.
- **Detours (2026-12-23).** With a player joined and `economy.caravan_raid_rate` above 0, the caravan pass takes 2.5 x the
  outlaws' danger of a trip off its worth: half the province's danger + max(0, 0.5 - the town's safety), the worse of
  home and goal. To a town whose safety is at its floor nobody sets out; its carts go to the next best town. The same
  serial pass lets a town's safety grow back to 0.6 (4 % of what it lacks every ten days) while no `threat` Situation is
  open there: a captain killed, or an outlaw time run out, opens the road again. `get_settlements` gives `road_danger`.
- No player: the pass never runs, so the six goldens and every world without a player are unchanged at any knob value
  (only `KNOB` differs when a knob is set). History before the first join is the same. Tests:
  `chronicle/tests/caravan_delay.sh` (neutrality, delays move arrivals and caravans land no earlier, war detours name
  the enemy, threads 1 = 6, save/load and delta mid-hazard, a leave stops them).

Godot side: `game/scenes/valley/valley_economy_news.gd` tells "late by N days because ..." on the arrival notice and
"held up near X by Y" / "lost on the road near X" for the valley's caravans from these events.

### 20.12 Plots against a ruler (2026-12-21)

A player overturns a ruler through the realm's own plot machinery (§6.11 `SK_PLOT`, `Person.plot`, the court's
monthly uncovering in `faction_decide`, `OP_REVEAL_PLOT`), with reach and odds scaled by `deed_standing` (1..4:
fame, office, wealth, the notables who think well of them; docs/VISION.md section 2.1). `OP_P_PLOT` (appended `Op`)
is a `PlayerCommand`: target = the realm the actor is sworn to, `a0` = `PlotAction` (`start 1, join 2, back 3,
win_persuade 4, win_pay 5, strike 6, revolt 7, expose 8, leave 9, hear 10, served 11, ransom 12, friend 13, escape 14, plead 15, pardon 16`, append-only), `a1` = the person acted on (a
claimant, someone to win), `a2` = the gift in copper pennies (win_pay; the GDScript purse pays it, as `OP_P_TAX`
§20.10, and the person's wealth rises by `a2 / politics.tax_cp_per_coin`).

**Who may act (`plot_check`, `chronicle/src/players.cpp`).** A living, free player sworn to a living realm with a
ruler, who is not its ruler. `start` and `back` need standing 2 and no plot of one's own (`start`: none in the realm;
`back`: the realm's plot, if any, must be led by the claimant); `join` needs the realm's plot to be known (one is in
it, knows its leader or a friend in it, has heard of it, or stands at 2); `win_*` need membership; `strike` and
`revolt` need the plot's organiser (`wanting[2]`, else its leader) and standing 2, and a `strike` that would seat
the organiser needs standing 3 (a backed claimant who stands in the plot sits instead); `revolt` needs plotters'
land outside the capital; `expose` needs a known plot one does not lead. A refusal is logged as
`{tick, slot, seq, 400 + PlotReject}` (`no_actor 1, bad_action 2, bad_realm 3, not_sworn 4, is_ruler 5, standing 6,
no_plot 7, plot_exists 8, in_plot 9, not_member 10, not_organizer 11, bad_target 12, funds 13 (the desk's purse),
unknown_plot 14, no_lands 15, not_ready 16, not_held 17, tried 18`).

**State (no new chunk).** The plot is an `SK_PLOT` Situation as before; a player's plot also uses `wanting[1]` (the
claimant it means to seat), `wanting[2]` (the player organising a plot someone else leads), and, once revealed,
`subjects[1..2]` (players in prison), `due` (the day they go free) and `close_event` (their sentence). All are
existing `SITU` fields (§15.2), so saves, deltas and hashes carry them unchanged.

**Odds (`plot_odds`, `plot_approach_odds`; fixed point, clamped to 0..1).** might = the plotters' share of the
realm's people + half the share of its officers in the plot + 0.15 x (standing - 1) + 0.15 x the court's regard for
the player (`tax_standing` mean / 1000); guard = 0.15 + 0.30 x legitimacy + 0.30 x cohesion + 0.1 x the ruler's
boldness (if bold) + 0.1 x the officers' mean regard for the ruler. strike = 0.4 + might - guard; revolt (with
land) = 0.35 + 1.2 x share + 0.1 x (standing - 1) - 0.5 x cohesion + 0.15 x regard. A person asked to join (or a
claimant asked to stand) says yes with 0.30 + 0.15 x (standing - 1) + 0.5 x their regard for the player - 0.4 x
their regard for the ruler + 0.25 x ambition - 0.25 x loyalty - 0.2 x (cohesion - 0.5), + 0.1 if a friend of the
leader, + a gift's weight (coin / (coin + 50 + own wealth / 4), x 0.5..1 by greed, - 0.2 x honesty), + 0.3 x
ambition for a claimant; on a no they tell the ruler with 0.05 + 0.4 x loyalty + 0.4 x regard for the ruler - 0.4 x
regard for the player. The ruler's own family (spouse, parent, child, sibling) who do not hate the ruler (regard >
-300) never join and always tell. Each act draws once on `POL_Plot` keyed by the player and
`(tick << 20) ^ seq ^ (action << 56)`; no other stream moves.

**Outcomes (events with causes; `EF_PLAYER`, origin `EO_PLAYER`).**
- `start`/`back` open the plot: `PlotFormed` (secret; subkind = the action; actor 2 = the claimant). `join`, a won
  person, a claimant who agrees: `PlotJoined` (secret; subkind = the action; actor 2 = the player who won them;
  causes {the plot, the approach}). Every approach is an `EK_DEED` (secret; `deed_kind` recruit or bribe; payload
  {1 won | 0 refused | 2 refused and told, cp}); a refusal costs the player 100 (a refused gift 150) of that
  person's regard.
- A told refusal reveals the plot through `OP_REVEAL_PLOT` with `PlotRevealed.subkind` = betrayed (2), actor 2 = the
  one who told, causes {the approach, the plot}.
- `strike` won: the plot closes and `OP_SUCCEED` seats its claimant (else its organiser) on the SAME realm;
  `Succession.subkind` = coup (1), `payload0` = 2, actor 3 = the organiser, caused by the plot; the old ruler is
  driven out (liege 0, `PF_OUTLAW`, `Exile` caused by the coup); legitimacy and cohesion fall a further 0.10; the
  plotters' regard for the new ruler rises 200, the rest of the court's falls 150 (a seat taken by force invites the
  next plot); an organiser who does not sit gains fame 0.3 and 400 of the new ruler's regard.
- `revolt` won: `OP_DECLARE_REVOLT` in the leader's name (a breakaway realm, distinct from the coup), its `Revolt`
  marked `EF_PLAYER` with the player as actor 3.
- `strike`/`revolt` lost: `PlotRevealed.subkind` = crushed (3), actor 2 = the player.
- `expose`: the player leaves the plot, which is revealed with subkind informer (1); the ruler's regard for them
  rises 300, the officers' 100, fame 0.2, and the treasury pays up to 50 x standing (at most a tenth of it).
- `leave`: a leader's plot is abandoned (`PlotAbandoned`); an organiser stops backing; a member steps out.

**Sentences (`plot_reveal_players`, the `OP_REVEAL_PLOT` hook; also when the court uncovers a plot a player is in).**
Every player among the revealed plotters pays half their wealth to the treasury, gains 0.2 infamy, and by standing:
below 2 (a nobody carrying messages) the gallows (a `Verdict`, then the `Execution`; ways out below); below 3 a year in the ruler's prison (`Verdict`
subkind prison, payload0 = the release tick, `PF_CAPTIVE`, the gallows instead for a plot's leader under a cruel
ruler, kindness < -20); from 3 exile (liege 0, office and rank lost, `PF_OUTLAW`, `Exile`) and a price on their head
(`BountyPosted`, payload0 = 150 x standing). A daily serial pass (`release_plot_prisoners`, only with player slots)
frees a prisoner on their day (`Pardon`, caused by the sentence). NPC plotters are judged as before.

**The plot as people (2026-12-23, cloud U; `docs/cloud/u/PLOT.md`).**
- `hear` (10): somebody told the actor of the realm's plot. Refused without an open plot (`no_plot`) or to one who is in it. The actor
  then knows its leader (a relation of 20), so `join` and `expose` are open to them (`plot_known`). No event, no draw.
- A member who does not organise the plot may give the word (`strike`; `politics.model living`, the organiser not a player): the
  plot's own leader strikes at `plot_odds` as above, if `leader_dares`: strike odds of at least 0.10 - 0.05 x the leader's boldness;
  else `not_ready` (16) and nothing is lost. `OP_STRIKE` (a leader's own hour, §20.12 S04) now also comes with a player among
  the members, never when a player leads or organises.
- **Sentences have ways out** (`plot_doom`, `sentence_check`, `apply_sentence`). Every player sentenced for a plot is held in its closed
  row (`subjects[1..2]`, `due`, `close_event`; what was tried in `flags` from `SITF_TRIED`, 8 bits a subject). The gallows are a
  `Verdict` of subkind 2 with a day's grace: the daily pass hangs them at the first midnight with `due` past. Banishment is held too
  (`close_event` = the `Exile`), a year. A new ruler (not the one who gave the sentence) lets every one of them go. Acts, whatever the
  actor is sworn to; refused with `not_held` (17), `tried` (18), `funds`, `bad_target`:
  `served` (11) prison, after a day in the walked world's cell; `ransom` (12) prison, `a2` >= 150 cp x standing; `friend` (13) `a1` of regard
  >= 200 speaks, heard at 0.40 + 0.4 x the ruler's regard for them + 0.3 x theirs for the actor (- 0.15 under the rope), three at most,
  - 50 or - 150 of regard; `escape` (14) once, 0.40 (0.30 under the rope) + 0.1 x (standing - 1): banished with a price, or half
  the wealth, 0.1 infamy, and under the rope `due` is now; `plead` (15) the gallows, once, all wealth, 0.45 + 0.35 x the ruler's kindness
  + 0.3 x regard + 0.1 x (standing - 1): prison instead; `pardon` (16) banishment, `a2` >= 500 cp x standing: sworn again. One draw
  each on `POL_Plot`, as every act. Reads: `plot_state` `sentence*`, `ransom_cp`, `pardon_cp`, `escape`, `plea`, `tried_*`,
  `friends_asked`; `plot_friends(actor_id)`.
- In a player's realm (daily, slots only) a plot whose leader has died or left the realm passes to the most ambitious of its people, or ends.
- `strike` seats the organiser below standing 3 too (from 2, as ever) when at least 4 are sworn and either they are half or more of
  the realm's officers or the strike's odds are 1 (`acclaimed`; `politics.model living`): the court has chosen him. The odds are the strike's own.
- A coup thanks a player who stood in it without leading or sitting: fame 0.3, 400 of the new ruler's regard, and the informer's sum
  from the treasury (`plot_reward`). An informer loses 400 of the regard of each plotter given up.
- A ruler who is a player may `expose` the plot against them (`a2` = 1: its leader hangs, else is exiled): `PlotRevealed.subkind`
  = ruler (4), actor 2 = the ruler; no reward. Any other act stays `is_ruler`.
- Reads: `plot_state` adds `fate` (gallows | prison | exile, `sentence_plotter`'s rule), `reward`, `cp_per_unit`, `formed_tick`,
  `formed_event`, `leak` (the court's monthly chance, `plot_leak`), `dares`; `plot_people(actor_id)` lists the plotters, the leader
  first, each with what they hold against the ruler (`why`: the Facts their opinion is made of, heaviest first).

**No player, no change.** Every path starts from an `OP_P_PLOT` or a player's membership; the `OP_REVEAL_PLOT`
changes (the informer and how on the event, the act as its first cause) apply only when its command carries them,
which only the player paths do. The six goldens are unchanged (6/6, 18/18). Tests: `chronicle/tests/plots.sh`
(`plots_test`: validation, neutrality of a refused act, a coup with save/load and delta mid-plot, a backed claimant
seated, a crushed strike's prison and release, exile and price, the gallows, betrayal by kin, a nobody's head, the
informer's reward, a rising; and the soak's claimant script at threads 1 and 4).

Godot side: `game/world/realm/plot_desk.gd` (`PlotDesk`, `ValleySession.plot_desk()`) lists the acts per slot with
their odds and refusals (`Chronicle.plot_state`, `plot_targets`, `plot_check`), submits through the CommandBus and
the session router (`realm_plot`) to `Chronicle.submit_plot`, and tells the outcome: a notice and a journal line
for the slot, a rumour for every other slot when the plot is out in the open, and a price on the slot's head as a
bounty with the walked town's watch (`TrialSim.record_crime`). The war-council map-table has a "Plots against the
ruler" page and the plot's line (`valley_activity_stations.gd`). Words: `game/ui/strings/en_ui.json` `plot.*`.
Test: `game/world/realm/tests/test_plot_live.gd`.

### 20.13 Succession by claim (2026-12-22)

A player's act seats a chosen living claimant on a realm's throne: the lever a story's ending uses when it names who
is crowned ("The Crown", ending `crowned`, cloud MQ). `OP_P_SEAT` (appended `Op`) is a `PlayerCommand`: target =
the realm, `a0` = the claimant, `a1` = a cause event (the act that opened the way; 0 = none). Nothing calls it unasked:
a world without it is unchanged (goldens 6/6 and 18/18).

**Who may be crowned (`seat_check`, `chronicle/src/players.cpp`).** The actor is a living player; the realm is a
living realm with a ruler; the claimant is a living person sworn to it, not its ruler already, and not a player's
person (a player takes a seat only through a plot, by standing, §20.12). A refusal is logged as
`{tick, slot, seq, 500 + SeatReject}` (`no_actor 1, bad_realm 2, dead 3, rules 4, player 5, not_sworn 6`); the
binding's `seat_check(actor, realm, claimant)` answers the same rule before a submit.

**Outcome (no draw).** The claimant becomes the ruler (role ruler; their plot membership ends; a plot they lead or
mean to sit through closes); `EK_SUCCESSION` subkind `SH_CLAIM` (2) with actors {realm, claimant, the old ruler, the
player}, causes {the named cause, else the realm's open plot or its last succession; the plot or last succession},
`EF_PLAYER`; legitimacy -0.12, cohesion -0.08, unrest +0.08 in each of the realm's towns; the old ruler, if alive,
exiled and outlawed (`EK_EXILE` caused by the succession, offices passed on); the heir becomes the new ruler's eldest
child sworn to the realm when there is one; officers who thought well of the old ruler lose 150 of regard for the
new; the new ruler gains 300 of regard for the player. When the old ruler died first (a killing in the same hour),
the realm's own succession reaction (`RK_SUCCESSION`) sees a living ruler seated by a claim and does not unseat them.

**Binding.** `submit_seat(actor_id, slot, realm_id, claimant_id, cause_event, client_seq)`, `seat_check(actor_id,
realm_id, claimant_id)` -> {ok, reason, reason_code}, `seat_rejections(since_index)`. The story provider's effect
`{"do": "seat", "on": <role>}` (`game/world/stories/valley_stories.gd`) asks it. Tests: `chronicle/tests/claim.sh`
(29 checks), `game/tests/stories/test_story_claim.gd`.

### 20.14 Lairs that live, and the guard against a standstill (2026-12-23)

`chronicle/src/lairs.cpp`. Under `economy.model=living` only: a classic world and a save from before it have no lair rows, draw nothing and keep their hashes.

- **State** is the existing SITE row, kind `lair`, no new chunk: `population` = beasts, `threat` = what §20.11's caravans fear, `history` = its last 16 raids, `last_entered_tick` = when it was emptied. The town it hunts round is the one nearest to it (`map.nearest`).
- **World making** (`WG_Lairs`): dens for 0.3 x `monsters.pressure` of the towns, one a town at most, 300 to 900 m out on dry ground.
- **Each month** (P5, serial, on day `mix64(id) % 30`; one counter draw per den, stream and tick): it grows (`MON_LairGrowth`, `monsters.lair_growth`); a full one breeds out into an empty den or a new one round the next town (`MON_Migrate`), up to 0.5 x pressure of the towns; it raids (`MON_Raid`), twice as often in winter; the garrison hunts a den that has raided within the year (`MON_Response`, 3 men or more; a quiet one is let be), and one hunt, like the moot's, brings down 1 + men / 16 beasts (`lair_hunt_bag`), so a strong den is thinned and not emptied at a stroke; an empty one is found again after `monsters.recolonize_years` (`MON_Spawn`).
- **A raid** (`EK_MONSTER_RAID`, actors {town victim, lair agent}, payload {food lost, herd head lost}) takes up to a twentieth of the food in store, a head of an unpenned herd and some safety, is witnessed, and opens a `threat` Situation with the lair as subject 1 when none is open. A strike of such a threat is a raid of that lair.
- **Cleared** by the garrison (month or moot) or by a player: deed `DEED_CLEAR_LAIR` (`DK_KILL`, subkind `DS_CLEAR_LAIR` 9, place = the town). It answers a threat about beasts (subkind 1), never one about brigands. `EK_SITE_CLEARED`, actor 1 = the lair.
- **Views:** `get_sites("lair")` lists the living dens with `beasts`; the invented ones of older worlds are left out where dens live, the other sites keep their ids.
- **Standstill** (`sim.stagnation_guard`, `politics.model=living`): when no border has moved for 50 years (capture, annexation, revolt, fall of a realm, a colony founded or joined) the monthly plague, drought and ore chances are doubled, and one more times for every ten further years, up to four times.

### 20.15 The fates of realms are remembered (2026-12-23)

Under `politics.model=living` only: a classic world and its goldens do not change, nor does the save's shape (the rows are ordinary `INFO`). An older living save opens as it was and remembers what happens from then on.

- **Which.** `EK_SUCCESSION` (by right, a coup, a claim), `EK_REALM_FELL` and `EK_PLAGUE` are *fates*. `World::witness` runs for each when it happens: the notables of the capital and the realm's ruler, heir and office holders learn it at once, at salience 230 (`kFateSalience`, a war's) or the event's own if higher. The weekly rumours (`PPL_Rumour`) carry it on among the people it concerns (`fact_valence` is not 0: those sworn to the realm, or to the conqueror of a fallen one, and those who live at the place; the plague only for the latter).
- **What they do not do.** Their `fact_subject` is 0, so no opinion moves by them; no draw is made.
- **Room.** A mind keeps `FACT_CAP` (8) rows and at most `kFateFacts` (2) of them are fates: a third takes the older one's place. In a full mind a fate takes the least salient row like any other memory.
- **View.** `fates_remembered(world, settlement, max_age)` (`m4_views.h`), bound as `get_fates(settlement_id, max_days)`: newest first, what a living notable of the town, or sworn to the realm that holds it, still has in mind: `what` (`heir | coup | claim | fallen | plague`), `how` the old ruler went (`died | battle | gallows | driven_out`), `realm`, `ruler`, `old_ruler`, `conqueror` with their names, `place`, `here`, `days`, `holders`, `holders_here`, `ruler_is_player`.
- **In the walked town** (`game/people/town_fates.gd`, `DialogueService.fates_fn`): one in four of the townsfolk brings it up unasked for 90 days, anyone tells it when asked for news for 360, each once to each player (`fate.*` lines, `data/themes/fantasy/dialogue/world.json`). A binary without `get_fates` leaves the talk as it was.
- **Tests.** `chronicle/tests/fates.sh` (`--plant 1|2`), `game/tests/pr/test_fallen_ruler_told.gd` (`--plant`).

### 20.16 A famine that lasts, and an Empire where one may be (2026-12-23)

- `Settlement.flags` gains `SF_FAMINE_YEAR` (2) and `SF_FAMINE_LONG` (4), set at the turn of the year (`Chronicle::step`, `economy.model=living` only) while `SF_FAMINE` holds; the row's format is the same, a classic world never sets them.
- In a famine half the craft households a year take to the land (§ demography, `short_hands`) only where the hands on it would grow under two thirds of what the town eats, or where the famine has seen two turns of the year. A passing drought leaves the crafts alone.
- A first realm with half the towns is an Empire only where `politics.max_realm_share` is 0.5 or more; elsewhere its government is drawn like any other's and it bears `FF_KINGDOM`.

### 20.17 A player's heir plays on (2026-12-23)

`OP_P_SUCCEED` (appended `Op`, a `PlayerCommand`): target = 1 when the parent died of it, 0 when they step down; `a0..a2` = the heir's name, UTF-8, 24 bytes at most, low byte first. No draw beyond `spawn_person`'s own; a world
without it is unchanged (goldens).

- The slot's person keeps its id and is the heir: twenty years old, unwed, child of the parent. The seat, the decrees in force, the treasury and what people think of the house stay with the id.
- The parent gets a new Person record with their name, birth, sex, spouse, parents and traits; dead when they died of it.
- A crown handed on is an `EK_SUCCESSION`, subkind `SH_RIGHT`, actors {realm, heir, parent}, cause: the realm's last succession, `EF_PLAYER`, witnessed.
- `HEIR` (staged optional contract chunk, v1, between `NEWS` and `SCHD`): {person, parent, since, was, name[3]}, absent while empty. `theme::person_name_at(id, tick)` reads it: an event is told with the name of its day.
- Binding: `submit_succeed(actor_id, slot, name, died, client_seq)`; `ValleyFamily.hand_on` sends it. Tests: `chronicle/tests/succeed.sh`, `game/world/realm/tests/test_ruler_save.gd` RS9 to RS11.

### 20.18 The players' own sky on the roads (staged, 2026-12-23, cloud WE)

The host plays the weather the player sees (`WeatherClimateSim`); until told, the Chronicle rolled another one for the
caravans (§20.11). `OP_ROAD_WEATHER` (appended `Op`; host/system input only, slot 255, a player's own command is ignored)
tells it: `a0` = 1 known / 0 forgotten, `a1` = pass (`RoadPass`: open 0, hard 1, shut 2) | why (`CaravanHazard`) << 8 |
cart loss << 16 | host loss << 32 (basis points of a day's way, 0..10000). Godot: `Chronicle.set_road_weather(known, pass,
why, haul_loss, host_loss)`, `get_road_weather()`, `road_over_mountain(from, to)`.

- **Where it holds** (`World::road_weather_at`): known, and the place lies in an active slot's focus province or one next to
  it. Everywhere else, and in a world nobody told, §20.11 stands as it was.
- **Over a mountain** (`World::over_mountain`): the straight line between two towns meets a `BC_MOUNTAIN` map cell,
  or 4096 voxels and more of upland on end; two cells at either end are left out.
- **Caravans.** Shut pass: none sets out over it (`run_caravan_chunk`, `intent_caravan`: that destination is passed over, so
  it trades elsewhere or stays at home); one on the road waits 3 days, then looks again (`pass_shut`). Else the daily chance
  of a hold-up is the cart loss x `economy.caravan_weather_delay` (x2 over a hard pass), 1 day (storm 1-2), on the draw the
  dice used (`TRV_Weather`, tick). `CaravanHazard` appended: mud 5, snow 6, storm 7, pass_shut 8.
- **Hosts.** Marching in the region an army makes `1 - host loss` of its step, a siege there as much less headway, and in
  snow the besieger loses `host loss / 500` of its men an hour more.
- **State.** `World::road_weather`, optional chunk `RWTH` v1 (as `DIRV`: absent, unhashed and unsaved while nobody told it),
  its own delta row. Goldens and every world that never sees the op are unchanged. Tests: `chronicle/tests/road_weather.sh`.
### 20.19 A player's place (2026-12-23)

Houses and a hearth that a player raised become an **ordinary settlement**: a new row at the end of `SETL` with its `SITE`,
sworn to the realm of the nearest town, in that town's province. The economy, the monthly levy (§7 `intent_faction`), wars,
sieges, fires, situations and demography then treat it as they treat every town. `chronicle/src/places.cpp` holds the rest.

**Op.** `OP_P_PLACE` (appended `Op`) is a player command whose journal `ext` is `{place, action, words...}`
(`Chronicle::submit_place`, binding `submit_place`): `found 1 {x, z, houses | hearth << 8 | fence << 16, metres to the road,
name}`, `state 2 {houses | hearth << 8 | fence << 16, metres}`, `rename 3 {name}`, `give 4 {good, units}`, `answer 5
{the raid's event id, permille of the loot taken back}`. A name is at most 40
bytes of UTF-8. The Bubble counts houses, hearth, fence and road by geometry; houses leave out the founder's own. A refusal is
logged as `{tick, slot, seq, 600 + PlaceReject}` (`no_actor 1, bad_action 2, has_place 3, too_close 4` (60 m from another
green)`, off_map 5, water 6, no_houses 7, no_hearth 8, name 9, not_yours 10, bad_goods 11, no_raid 12`).

**State.** `PLCE` v1, a staged optional chunk like `DIRV`: absent, unsaved and unhashed while empty. One row a founded place:
founder, slot, name, houses, hearth, fence, road, and who came from where and why. The place's roads (to the three nearest older
settlements of its province, so no realm gains a new neighbour) are a pure function of `SETL` and are laid again after a load
(`attach_place_roads`). The old towns' street plans and site plans leave such a road out.

**The day (`place_day`, serial, only while a row exists).**
- *Safety* has one owner, `keep_watch`: a tenth a day toward 0.75, less the outlaws of the next town's roads (`outlaw_danger`, §20.11),
  less 0.15 x the threat of the den that hunts round that town, +0.1 with a fence, -0.15 for a month after a raid, -0.35 with a hostile
  host within 4 km; never under 0.10. The yearly healing of the towns' roads in `caravan_hazards` leaves a place out.
- *Raids:* at most one a month, and only of a place with people and ten of food in store. Robbers: `outlaw_danger` x 4 % a day; a hostile
  host within 2 km: 15 %; halved by a fence, scaled by `economy.caravan_raid_rate`. A den raids by its own month (`lairs_day`): one raid
  has one victim, the town or, with 1/2 (fenced 1/4), a place on that town's ground (`place_takes_raid`). A raid takes 30 to 60 % of the
  store (beasts only food) and, one time in four, a life.
- *Help:* at most once a month a road neighbour that is fed and whose notables hold the founder at 100 or more sends food when the
  place is hungry or was just robbed.
- *Going*, once a week, one household: no roof or hearth (at once); else six times in ten: food under 15 %, a siege, or fear, while safety is under 0.25
  **and** a road neighbour is safer by 0.05 than the place is without the fright of its last raid (`refuge`) **and** it is no fright that
  passes: two raids or more within the year (`often_robbed`; one that the founder answered with half the loot or more is not
  counted), or the country itself leaves the place under 0.25.
- *Coming*, once a week, one household, when nothing is lacking (`place_needs`): hearth, a free house, 20 days of food (not asked
  of houses that stood empty for a year: who comes there brings 20 days along), a road within 250 m, no siege, fire or plague, and
  safety 0.4 with fewer than two raids within the year, or no road neighbour that is safer. The heaviest true push of a road
  neighbour (war 10, fire 9, hunger 8, sickness 7, a host near 6, fear 5, levy 4 to 5, regard 3, land 1) sets who and why.
- *Empty* it is no prize: hosts pass it by (`empty_place` in `intent_army`), it is held by whoever holds the next town, and no realm
  lives on in it. It revives by itself, as above.

Neither yearly migration (P8) nor a crowd of the hungry (`intent_demography`) picks a place as its goal, and no den is dug for it nor a
migrating pack sent to it. Draws: `DEM_Migration` and `TRV_Encounter`, entity = the place, key = tick ^ "PLCE" << 32 (^ 1 who goes or
comes this week, ^ 2 whether a den's raid falls on it).

**Events (appended).** `EK_PLACE_FOUNDED 107`, `EK_HOUSEHOLD_CAME` and `EK_HOUSEHOLD_LEFT` (subkind = `PlaceReason`, first cause = what
drove them, payload = heads, people there now), `EK_PLACE_RAIDED` (subkind = `CaravanHazard`, payload = food lost, dead),
`EK_PLACE_HELPED` (payload = food, regard).

**A raid answered (2026-12-23, appended).** While a raid of the place is less than a day old the founder may meet the robbers in the
Bubble, and `answer` says once how it went: that share of the food in the raid's payload goes back into the store, safety rises by
up to 0.25 and unrest falls by up to 0.10. `EK_PLACE_HELD 112` (first cause = the raid, payload = food kept, permille) tells it and
is what makes the raid answered, so `PLCE` stays v1. Without `answer` everything is as the raid left it. The dead stay dead.

**No player's place, no change:** goldens 6/6 and 18/18 as they were. Tests: `chronicle/tests/places.sh`,
`chronicle/tests/places_centuries.sh` (lives of 100 years; `docs/cloud/dg/CENTURIES.md` has the survey of 200 to 300).

### 20.20 The history keeps to the world's own rule (2026-12-24, cloud PR)
`politics.max_realm_share` was a rule of the opening map only: by the year a journey begins the greatest realm stood past it in 28 to 40 seeds of 40. Under `politics.model = living` it now holds in play, by what happens there and never by a cut:
- **Fear at the world's own measure.** `Params::fear_share` = the lesser of 0.40 and `max_realm_share` (at least 0.10). Leagues, resentment, the feared realm's readiness for peace, a conquest's momentum, hired swords and unions all read it; a league disbands under three quarters of it.
- **Bounded worlds** (`Params::bounded`: `max_realm_share` under 0.75). `World::towns_allowed()` = that share of the peopled towns, at least one. A realm that holds as many declares no war of its own, takes in no neighbour and no free hold; a town its host storms is sacked (`EK_SACKED`), pays its share of the treasury and stays its lord's, and the war is three towns nearer its peace. A player's realm keeps what he takes. A colony's charter covers no more towns than that. No first realm has an imperial court there.
- **It comes apart by risings.** `OP_UPRISING` a[0] = how many of the old realm's nearest towns go with the one that rises. For four months after a succession in a realm at its limit the chance is `kParting` (60) times as high, and a quarter of the realm goes, or half of what is too much: it is parted at its ruler's death. Without that the greatest stood at their limit for good and the map moved a third as much.
- **The opening map:** land left over when the great realms are full goes, a province at a time, to the neighbour that holds least.
`old_empire` (0.85) is not bounded and its histories are what they were, byte for byte; so are all worlds under `politics.model = auto`. Gate: `chronicle/tests/own_rule.py`.

### 20.21 A ruler feeds a hungry town (2026-12-24, cloud PR, by the lead's word)
A merchant's cart carries 40 to 130 measures; a town of two thousand eats 1,500 a day. So a burnt granary left bread dear for a season: trade brings wares, not a harvest. Under `economy.model = living`, once a day before the caravans (`relief_day`, serial, no draw):
- A town of a realm that has bread for ten days or less gets `SF_RELIEF` (8) and keeps it until it has four weeks' bread. While it does, every other day (every fourth until 2026-12-30), the nearest town of the same realm whose own caravan is at home and whose barns hold more than its fair store (30 days) loads half of what is over, five days of the hungry town's bread at most, four carts on the road at most.
- Where no town of the realm has any to give, the ruler buys it (2026-12-30): from the nearest town of a crown it is not at war with, or of none, at that town's full price; the coin goes to its crown. So does the crown of a single town.
- The ruler pays half the grain's price from the treasury, never more than half of what lies there; a poor or lone realm sends little or nothing.
- The cart is that town's caravan (`PTF_RELIEF`, 4): the caravans' road and time, half as long again from the tenth month on; none sets out, nor is any asked for, with a hostile host by. The hazards of 20.11 fall on it as on any. What is robbed does not come.
- `EK_RELIEF` (appended; subkind `ReliefStep` sent, came; place the hungry town, actors the town, the town that gives, the ruler, the cart; payload measures, days). `get_active_caravans` rows carry `relief`. The town's notables see it come and think better of their ruler.
Measured with nine tenths of the bread gone in autumn, 115 hungry towns of 180 worlds: fair again (1.3 of its base) on day 41 in the middle, day 108 without; day 50 before 2026-12-30, when three in ten got nothing because their realm had nothing. Gate: `chronicle/tests/relief.sh`.

### 20.22 A lord plots for a wrong of his own (2026-12-25, cloud PR, by the lead's word)
In The Old Empire only 3 worlds of 60 had a plot against a newcomer's ruler that lasted two weeks. All three had an elected ruler. In a realm with a born heir hardly a plot was begun in a century, and on that day none stood: only a governor may begin one (about eight to a realm), he weighs his will to it against the realm's cohesion (0.8 to 1.0 there) and his regard for the ruler, and nothing he lived through outweighed that. Under `politics.model = living`, in **one vast realm** (`vast_realm`: it holds half of all towns that are anybody's, or more, and the world is not bounded by 20.20), a wrong done to a person's own house now weighs in. Elsewhere a wronged lord has another crown to ride to, or the great realm comes apart by the risings of 20.20, and nothing changes there.
- **The wrongs** (`Grudge`, append-only): `passed_over` 1, a succession set him aside: a child or a brother or sister of the late ruler, where a stranger or a younger child took the seat, or where they have the better wits and bearing (attributes 2 and 3) than the elder one who took it; or, where no child of the late ruler sits, the lord whose name came second among the electors (`actors[3]` of the succession, role victim). `office_lost` 2, his parent's lands went to a stranger. `taxes` 3, see below. `kin_hanged` 4. `town_lost` 5, his own town was stormed, sacked or left to starve.
- **They are memories.** A wrong is a row of `INFO` like any other: the event, the ruler it is held against, how bad (30 to 90). `World::remember_wrong` gives it to those it was done to, children too. So it is in the save as memory is (no new chunk), fades in twenty years, and ends with that ruler. A succession held as a wrong is not one of the fates (20.15): it weighs on the opinion of its ruler and does not count to the two a mind keeps of those. Older saves open as they were and remember from then on.
- **Taxes** (`tax_day`, at the turn of the year, serial): a province bears 2 % x (0.5 + its towns' prosperity - half their unrest), between 1 and 3 %. Where the ruler's rate (`realm_tax_rate`: his greed, a player's decree) is a tenth over that, its governor holds it against him: `EK_HEAVY_TAXES` 114 (actors governor, ruler, realm; payload the levy and what is borne, in basis points), once in three years.
- **What it does** (`grudge_of`, `grudge_push`): the wrongs add up, to 1 at most, times 1.8; for one passed over also 0.4 x cohesion + 0.4 x ambition, for the better the realm the more was taken. This is added to the will to begin a plot, to join one and to stay in it. Who has such a wrong may plot without an office. Others join a plot begun for a wrong more readily (0.3). The noise and the chance drawn are the ones that were there; there is no new draw.
- **Said aloud:** `EK_PLOT_FORMED.payload[0]` = the wrong, its first cause = the event that did it. `plot_state`: `grudge`, `grudge_event`; `plot_people`: `grudge`. The plotter's own words name it (`why.kind.Succession`, `OfficeGranted`, `HeavyTaxes` in `plot_words.json`).

Measured with the walked game's own test (`WarWorlds.plotted`): 11 worlds of 60, before 3; on seeds 1 to 240: 39, before 13. The five other presets, 20 seeds each over 300 years, are what they were. Gate: `chronicle/tests/plot_causes.sh`.

### 20.23 A player's town, its year day by day (2026-12-30, cloud PR, by the lead's word)
A town's people are born, die, move out and move away once a year, all on the first day of the town's own month (`intent_demography`; month = `mix64(id) % 12`), and nothing tells of it. A player who lived there for two months saw nothing of it, or all of it in one midnight.
- **Where a player lives** (an active slot's person's residence), the year that begins with the town's own day is reckoned household by household on the 360 days from it, each on the day of its own id (`town_day_of`), with the same chances, keyed by the household and the tick as ever. A house made in that very year waits for the next: its people were reckoned where they came from. The tier is weighed on the last day alone. Every other town keeps its one day.
- **When it begins:** `town_days_pass` (P8, daily, serial) keeps one row a town, `TDAY` v1 {town, since}, a staged optional chunk like `DIRV`: absent, unsaved and unhashed while empty. By days goes only a year of the town that begins after `since`. So whoever joins in the middle of a year finds it reckoned already, and nobody is reckoned twice.
- **When he goes** (or moves), the households whose day was still to come are reckoned at the next midnight, together: nobody is left out.
- **Older saves** have no row; they get it on their first midnight, and go the old way to the town's next own day.
- **Told:** `EK_TOWN_BIRTH` 115, `EK_TOWN_DEATH` 116, `EK_TOWN_HOUSE` 117 (importance 0.04, never major): place and actors[0] = the town, actors[1] = the household, actors[2] = the new one; payload = {the seed of the name, age | sex << 8 | how many << 16}. A new house is founded by two: somebody of another house of the town moves in (18 to 45, at most ten years older or younger, never one of the two eldest, who keep their house; of the other sex in 19 of 20; by hash, no draw), and payload[0] >> 32 is the seed of that name (`events_since`: `with`). 73 of 73 houses in the gate; births over five years 1.049 of the old way. Nobody gets a row for it. `events_since` gives `who`, `age`, `sex`, `many`.
- **Weddings add no births:** nobody is taken whose going would leave a house without a mother or a father; a house that can have children only for the wedding carries `HF_WED` (4, saved and hashed), and each house's chance of a child is then times others / (others + such houses), counted over the town on that day. Without it 3 to 4 in 100 more were born than in the one reckoning of a year.

Measured: 23 births, 23 deaths and 4 new houses a year to 1,000 people, so in a town of 5,000 something on every second day, in one of 570 on every thirteenth. Five years in 18 towns by the old way and the new: births 1.017, deaths 1.043. A day of the world with 5,201 people in his town: 0.155 ms, 0.136 before. Without a player every golden stands. Gate: `chronicle/tests/town_year.sh`.

### 20.24 The seat is voted on (2026-12-30, cloud PR, by the lead's word)
`EK_ELECTION` had a number and no line of code that made one. Where a council or a free city rules (`GOV_COUNCIL`, `GOV_FREE_CITY`), `elections_day` (daily, serial; `politics.model living`, only while a player is joined) holds a vote once a year on the realm's own day (`election_day_of`).
- **Who stands:** the head, and the best of the realm's living nobles, officials, merchants, governors and heir between 25 and 75 as the electors weigh them (as at a ruler's death: wits, bearing, ambition, fame, a whim). Having sat there last year is worth 42; the legitimacy above a half and the court's opinion up to 40 each. Draws: `POL_Succession`, entity = the realm, key = 0xE1EC00000000 + year.
- **Mostly the same head again:** `EK_ELECTION` {realm, who won, who stood against}, subkind 0, payload[0] = voices of a hundred. Another (subkind 1): the old head stays in the realm as a noble, and an `EK_SUCCESSION` with subkind `SH_VOTE` 3, caused by the election, says so to everything that watches a seat; `get_fates` calls it `heir`, how `voted`.
- **Not voted on:** a crown, a temple, a chief; a seat a player holds; a realm with nobody to stand.

Measured in 16 worlds over 6 years: 206 votes, another head in 19. Without a player there is none and every golden stands. Gate: `chronicle/tests/elections.sh`.

### 20.25 Young people with names (2026-12-30, cloud PR, by the lead's word)
When a town needed a new notable, `World::promote_from` raised the eldest grown person up to 55. From year 25 on nine in ten of the named were over fifty: hardly one wed, and a third to two thirds of the seats went to somebody who was not the heir.
- Under `politics.model living` somebody from 22 to 45 is raised, whoever it falls to (the least `mix64` of house, birth and twin; no draw); only where there is none of that age the eldest, as before. The classic model is what it was.
- Whoever has a name still counts at home as a mother or father (`demography`): their houses stood without a child otherwise, and a land lost up to 8 in 100 of its people.

Measured (24 worlds of each preset, 200 years; docs/cloud/pr/YOUNG_NAMES.md): over fifty 87 to 40 in 100, weddings two to three times as many; people, wars, plots and fallen realms within chance. `chronicle/tests/young_names.cpp` counts it.

### 20.26 What a full chest pays for (2026-12-30, cloud PR, by the lead's word)
A crown takes two in a hundred of its people's plenty a month and spent it on hosts and on bread for the hungry (20.21) alone: in a quiet land the chest only grew (free_cities: 2.8 coin a head at the start, 21 after 200 years). Under `economy.model = living`, once in thirty days after the relief (`works_month`, serial, no draw):
- What lies over the crown's reserve, four coin a head of its people (times `economy.starting_wealth`; twice what worldgen gives it), goes out, a twelfth of it: half as wages in its town of least prosperity, half in one in five of the others, who take turns; none in a town besieged. `prosperity` rises there as by a caravan's takings, by a hundredth at most.
- While a player is joined each of these is told: `EK_TOWN_WORKS` 118 (importance 0.04, never major; place and actors[0] the town, actors[1] the ruler, actors[2] the realm; subkind `WorkKind`; payload = {the wages, the days it lasts, 8}). What it is follows from what the town lacks, the first that holds: houses open since a fire (roofs), bread for less than thirty days (granary), sickness within the year (well), a cart of its own lost within the year (road); else bridge, road and well in turn. Without a player nothing is told and nothing else differs. Gate: `chronicle/tests/works.sh`.
- The realm of a player who rules is left alone: he spends his own.
Free Cities now: 4.2 coin a head after 100 years, 3.3 after 200. Gate: `chronicle/tests/relief.sh` RL7.

### 20.27 A hungry town rises (2026-12-30, cloud PR, by the lead's word)
A town whose ruler sent it nothing had no voice. Under `economy.model = living`, once a day after the relief (`riot_day`, serial; one draw a candidate town and day on `POL_Plot`, key `0x5107 << 32 | day`), with or without a player:
- **Ground:** 150 people or more, a lord, no siege, bread (smoothed) at twice its base or over, and for ten days no cart of the ruler's come and none on its way. Then one day in twelve it rises; no town twice within two years.
- **Told:** `EK_RIOT` subkind `RIOT_ROSE` (importance 0.35): actors = {the town, the ruler, the realm}; causes[0] = the last thing within 120 days that brought it there (a cart lost, a fire, sack or siege, a drought, else the realm's war), 0 when there is none; payload = {the price in hundredths of its base, `RiotWhy`: his purse was empty, no barn had any, he had not heard}.
- **Its end, on the third day,** a second `EK_RIOT` with the first as its cause: `RIOT_FED` (bread under one and a half times its base), `RIOT_HEARD` (a cart is on its way, or the ruler now sends one past his thrift: a barn keeps ten days' bread instead of thirty, and all his purse is open), or `RIOT_UNHEARD`. Unrest falls by 0.15, or grows by 0.10 when nobody heard it; the town's notables think the worse of their ruler, and so plots and risings find more hands. No grain is made. For a player who rules nothing is sent by itself.
- **How often** (3 worlds of each kind, 100 years): in 100 years of one town 6.9 (Wide Country), 5.7 (Dark Age), 4.6 (Provinces), 4.3 (Frontier), 2.3 (Free Cities), 1.8 (Old Empire). Gate: `chronicle/tests/riot.sh`.
A realm that stands two towns or more over its world's rule (20.20) now has restless lords at all times, not only after a succession: some stood so from the first map on.

### 20.28 A player at the risen town (2026-12-31, cloud PR, by the lead's word)
What a player does while a town stands before its granary ends it, in the history itself. `OP_P_RIOT` (appended `Op`) is a player command: target = the town, `a0` = `RiotWay`, `a1` = its amount. The whole rule is `riot_check`; a refusal pushes `700 + RiotReject` and moves nothing. No draw.
- **BREAD** (`a1` whole units of grain, from the slot's own pack): into the town's barn; ends as `RIOT_GIVEN`.
- **WORD** (`a1` copper pennies he answers for, the GDScript purse pays): his coin goes into the crown's chest (`politics.tax_cp_per_coin`), and the ruler sends a cart past his thrift, a cart like any (20.27). Ends as `RIOT_HEARD`. Where no cart would leave: `none_to_send`, and nothing is taken. `riot_state(town, pledge)` says beforehand which barn, how much and how many days.
- **CROWD, WATCH** (`a1` 1 his side won, 0 it lost; the fight is the Bubble's): `RIOT_OPENED` or `RIOT_CLEARED`, by who won.
- **Told and minded:** the end is an `EK_RIOT` with the rising as its cause and the player as `actors[3]`; payload = {the amount, the way}. Unrest falls by 0.15 (bread, word), by 0.05 (opened) or grows by 0.10 (cleared). The town's people of name think 80, 40 or 60 better of him, or 60 worse if he stood with the watch; the realm's officers 60 the other way round when he took a side.
- A rising that has had its end has no second on the third day. Gate: `chronicle/tests/riot_play.sh`, with a planted fault.

### 20.29 A ruler who sees to a town himself (2026-12-31, cloud PR, by the lead's word)
`works_month` (20.26) leaves a player's realm out: he spends his own. Now he can, by five directives (`DIR_WORKS_ROOFS` 25 to `DIR_WORKS_BRIDGE` 29, `a1` = a town of his; `TownWork` = kind - 24), at once and never held in `World::directives`. No draw.
- **Whose:** the crown's alone. Refused: `not_ruler`, `bad_settlement` (not his, empty, besieged), `nothing_to_mend` (roofs where no house stands open), `active` (a work in that town within the last 60 days), `treasury`.
- **Price:** half a coin a head, 80 to 1500 (about what gifts to a court cost), out of the realm's chest, whatever the reserve. `directive_check` gives it as `cost`, and as `wanted` the work the town lacks most.
- **Effect:** prosperity as the other crowns' works (20.26), unrest falls by 0.04, the town's people of name think 25 better of him. Told as `EK_TOWN_WORKS` like any other, flagged as a player's, for eight days: the board, the talk and the people at the heap follow from it.
- Gate: `chronicle/tests/own_works.sh`, with a planted fault.

### 20.30 Whoever spoke for a risen town before the bench (2026-12-31, cloud PR, by the lead's word)
Under `economy.model = living`, once a day after `riot_day` (`trials.cpp trial_day`, serial, no draw), with or without a player:
- **Who speaks:** `riot_voice`: one of the town's grown commoners (25 to 59), by the rising's own number. Asking raises nobody; `riot_state` gives the name.
- **Called:** the day after a rising ended `RIOT_UNHEARD`, `RIOT_OPENED` or `RIOT_CLEARED`, where the ruler is no player and no kinder than 10 (`T_KIND`). He becomes a Person of the town (`promote_member`), no notable (he neither plots nor is given an office), and `EK_TRIAL` subkind `TRIAL_CALLED` is told: actors = {he, the ruler, the realm}, causes[0] = the end of the rising, payload = {the day the bench sits, five days on; what the town did}.
- **Weight** (`trial_weight`, 0 to 100): 50, and 25 for a granary broken open or 10 for a square that had to be cleared, less half the ruler's kindness and a quarter of his honesty, and a quarter of his temper more.
- **Left alone,** the day after: 70 and over `TRIAL_SENT_AWAY` (he lives from then on in the nearest other town, outside the realm if one is within twice as far), 53 and over `TRIAL_FINED`, else `TRIAL_LET_GO`. A second `EK_TRIAL` with the call as its cause. Unrest moves by +0.06, +0.02 or -0.04; he holds it against the ruler; the town's people of name remember it. If he dies before it, there is none.
- **A player** (`OP_P_TRIAL`: target = the town, `a0` = the verdict, `a1` = `TrialSide`, `a2` = pennies): the bench itself is the host's; what it says is history from then on. For or against him on the day alone, a fine on any day before. He thinks 200 better or worse of the player, the town's people of name 40, the realm's officers 40 the other way round (a fine paid minds none of them). Refusals push `800 + TrialReject`.
- Gate: `chronicle/tests/trial.sh`, with a planted fault.

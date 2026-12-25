# M1 Track S: Chronicle core + watch

Date: 2026-12-10. Contract: `SIM_CONTRACT.md` v0.2. Code: `chronicle/` (library `src/`, theme `theme/`,
CLI `cli/`, GDExtension `gdx/`), viewer `spikes/chronicle_view/`, captures `captures/chronicle/`.
Usage and layout: `chronicle/README.md`.

## 1. What was built
- **World tier per the contract.** It has the scheduler phases P0 Inbox, P1 Reactions, P4 hourly (armies, burning
  settlements), P5 daily (economy, caravans, fire risk/rebuild), P6 weekly-sliced notables, P7 monthly
  (factions, injectors), P8 yearly-sliced demography and P9 decade hash. Every pass is two-phase: intents run in
  parallel and only emit Commands, which are sorted by `(rng(SYS_ApplyOrder), issuer, seq)` and applied serially.
  Bulky per-settlement results travel as command payloads (`Command.ext`, one `OP_ECO_DAY` per settlement-day).
- **Map grid.** Cells are 16 m (256 voxels). Each cell has fBm height and moisture, a biome class
  (water/meadow/forest/upland/mountain/wetland, mapped to registry biomes by the theme), the nearest settlement
  and its province (multi-source BFS). Landmass options supported: coastline, continent, island. `inland` and
  `archipelago` fall back to coastline.
- **8 goods** by core tag: STAPLE, FARE, FUEL, BUILD, METAL, TOOL, CLOTH, LUXURY.
  - Production depends on workers, land, yield, tools and drought/siege.
  - TOOL and LUXURY consume METAL, FUEL and CLOTH as inputs.
  - Food substitutes between STAPLE and FARE. There is spoilage.
  - Prices are banded by `economy.price_band` and smoothed.
  - Prosperity and unrest respond to the realm, siege, ruin and the ruler's Greedy and Kind traits.
- **Settlements on resources.** Sites are dart-thrown over land. Each site's score combines fertility, pasture,
  forest, stone, ore and water, sampled at 9 points about 200 m out. The minimum score and the minimum distance
  both relax over rounds. Yields come from the resources, and so does the founding reason (fields, pasture,
  woods, quarry, mine, harbour, crossroads). Households pick their trade from the yields, and split-off
  households pick the most rewarding trade by price, yield, free land and craft inputs.
- **Realms** with legitimacy, cohesion and admin capacity/load.
  - War (pacts and the ruler's opinion of the rival gate it), levies (cohesion, Bold), armies as hourly
    Parties, sieges, battles, peaceful annexation.
  - Plots lead to mutiny. Recruitment runs along relationship edges or by letter between office holders, and the
    court may uncover a plot and execute or exile its members.
  - Succession is primogeniture (the eldest living child, so dynasties persist) or elective, with crises.
- **Fire as an event type** (abstract at the World tier). Ignition depends on tier, drought, siege, or a sack
  after a capture, which is the commander's Kind trait drawing on `FIRE_Ignite`. The hourly sequence is:
  1. intensity grows (faster in a drought, when the wells are also low),
  2. bucket chains respond after the alarm (`fire_delay`: usually 1 h; 21% of fires get 2–4 h and 4% get 5–10 h
     because they smoulder unseen; +1 h in a drought, +2 h under siege; a sack holds the townsfolk off for
     4–10 h depending on the commander's cruelty). Brigade strength comes from `sim.fire_response`, residents'
     Bold and Loyal traits and the town tier. Above intensity 100 the chains lose ground (to 25% at 255),
  3. a firebreak is cut if `sim.firebreak_demolition` is on.

  A fire that got away burns until the firebreak and the shrinking fuel stop it. At default settings
  (3 presets × 3 seeds × 100 y) 2,084 fires: median 5% burned, 82 reach ≥ 25%, 4 are great fires (≥ 50%,
  BUILDING_BURNED; max 58%), mostly sacks under cruel commanders (before: max 14%, 0 great). Casualties: commoners in proportion to the damage, and
  notables by Bold. Burned households are `ruined` and pay a production penalty plus migration push. A rebuild
  drive spends BUILD and FUEL. Events: FIRE_STARTED, FIRE_FOUGHT, FIREBREAK_CUT, FIRE_CONTAINED,
  BUILDING_BURNED, REBUILT, SACKED.
- **Promotion IDs for commoners** (§5.3). `promoted_id(settlement, household_slot, birth_tick, twin)` has a
  collision retry chain. Hashed persons live in a sorted side table, and the member record keeps `promoted_id`.
  A commoner is promoted when:
  - an office or heirdom must be filled and no kin is available;
  - a caravan needs a master;
  - a master dies on the road;
  - a `JK_PROMOTE` journal entry arrives.

  At Old Empire seed 1, year 100, 219 of the 238 living notables are promoted commoners.
- **Caravans** are persistent Parties, one per settlement tier and at most 3. They take the best arbitrage route
  to a neighbour and carry real cargo there and back. Hostile armies within 2 km can plunder them, which may
  kill the master.
- **People.**
  - Information: relationships (cap 16) and Facts (cap 8, salience fading over 20 years) learned by witnessing
    (by residence or court) and passed on as rumours along edges.
  - Opinions of the ruler include the Facts a person holds about the ruler's deeds.
  - Marriages: within the realm, or between ruling houses, which creates a marriage pact.
  - Dynastic births blend the parents' traits, and upbringing drifts them.
  - Commanders: a Bold ruler leads the army in person. Bold and Wits shape battle strength, and commanders can
    fall in battle.
- **Snapshot save/load (§15).** `RLMSAVE` header with seed, tick, theme, build, the canonical knob table,
  the journal cursor and the state hash. Chunks with CRC32. ONE templated serialiser is used for save, load and
  the hash, so they cannot drift apart. Load regenerates the Map and routes from seed and knobs, replaces every
  table and checks that the state hash equals the saved one. `--verify-replay` re-simulates keyframe to
  snapshot with the snapshot's journal.
- **Watch mode** (`spikes/chronicle_view`): the Godot 2D viewer over the `Chronicle` GDExtension class. See the
  README for the API.

## 2. Test results (this PC, WSL hymn, Godot 4.8-beta5)
| test | result |
|---|---|
| lint (no float/double/cmath/random/chrono/unordered/theme nouns in `src/`), C++17 syntax, MinGW build | ok, 0 warnings |
| determinism, Old Empire seed 1, 100 y, threads 1 vs 6 (`--par-min 1`, forced parallel) | IDENTICAL, 11 decade hashes × 12 chunks |
| 400 settlements, 100 y, threads 1 vs 6 forced parallel | IDENTICAL |
| Linux CLI vs MinGW `.exe` (Windows, 6 threads) | IDENTICAL, 11 lines |
| Linux CLI goldens vs **MinGW GDExtension DLL through Godot** (`hash_check.gd`, 6 presets × 6 decades) | IDENTICAL, 36 hashes |
| save@y30 → load → y100 vs the straight run | IDENTICAL, 7 decade hashes |
| `--verify-replay`: keyframe y30 saved without the nudge → snapshot y37 whose journal has a nudge arriving at y32 | MATCH, 1 entry replayed; control (snapshot without the nudge) has a different hash |
| save at y1 with a truly pending nudge (arrives y2) → load → y30 | IDENTICAL to the nudged straight run `0xd25bdb8494468ed4`, differs from no nudge `0xbefaa60c06b00c94` |
| save/load through the DLL (seed 2, save@30 → load → 50) | MATCH `0x39cf7c22787b45be` |
| goldens, 6 presets × seed 1 × 50 y (`tests/goldens/*.golden`) | OK. Old Empire y0 `0x2a9e8e9d2578d4fb`, y50 `0x9e05dfed6996e512` |
| goldens-long, 6 presets × seeds 1–3 × 100 y (`tests/goldens/long/`) | 18/18 OK. Old Empire seed 1 y100 `0xa50fdb7edef23fce` |
| S14: `knob_ids.h` current; C++ rules vs Python twin (`tests/rules.sh`) | 315/315 configs agree (6 presets, 2 examples, 7 targeted, 300 sweep); 24/24 rules fire at least once |
| `tools/config_lint.py` | 0 errors (2 warnings in the custom_massive example, pre-existing) |

**Causality (new test, `tests/divergence.sh`).**
- The nudge is the ruler of realm #1, +10 Bold at year 1.
- "Major history" is the ordered sequence of WAR, PEACE, MUTINY, RECOGNISE, FALL, ANNEX, CAPTURE, CROWN, PACT and
  SACK lines over 100 years, with dates and serials stripped. A war that only shifts by a month does not count.
- **Result: 19/20 seeds changed** (target ≥10; 20/20 before the verifier follow-up, seed 2 is now unchanged).
  At M0 it was 2/8, measured on dated lines. The border proxy (final realm lineup with settlement counts)
  differs in 19/20 too.
- **Control** (+0 Bold: the same journal entry and NUDGE event, which shifts event IDs, but no trait change):
  **0/20 changed** (history, loose and lineup). The divergence is therefore causal, not ID or RNG noise.
- Caveat (verifier): +10 Bold is helped by a hard cutoff in `commander()`: a ruler with Bold > 0 leads in person.
  Other nudges also diverge (verifier: +1 Bold 12/20, +10 Kind 10/20, realm #2's ruler 14/20, −10 Bold 20/20).
- Traced channels:
  - Seeds 1 and 9: the +10 lifts the ruler above Bold 0, so the ruler takes command in person (`commander()`).
    The sack of the first captured town then follows a different commander's Kind trait, and the realms'
    histories split from year 1.
  - Seed 2: the first difference is a rebuild finishing six months later (y68 instead of y69). Through
    levy/treasury and opinions, a different town is captured in y73.

**Perf. The M1 target is MISSED.** M0_REPORT task S11 set "400 settlements × 100 years < 4 s". Measured
(`tests/perf_m1.sh`, wall time, sim only). The first row pair is before the bit-identical optimisation pass of
the v0.3 catch-up (hashed-person index; live-person, army and caravan lists; cached route distances;
squared-distance checks; cached per-issuer entity hash); the last is after it, on a busy desktop:
| world | threads 1 | threads 6 |
|---|---|---|
| Old Empire 40 settlements, 100 y (before) | 1.60 s | 1.59 s |
| 400 settlements (`world.size_km=12.65`), 100 y, before (verifier follow-up) | 33.1 s | 22.7 s |
| 400 settlements, 100 y, before (pre-session source rebuilt by the verifier, same PC as below) | 33.2 s | 26.8 s |
| 400 settlements, 100 y, **after** (gate runs and the verifier's A/B, 2026-12-10) | 15.4–17.8 s (**3.9–4.5× over S11**) | 13.0–16.9 s (**3.3–4.2× over S11**) |
| 400 settlements, 100 y, S11 pass, Linux CLI (interleaved A/B, best of 3, 2026-12-11): before → after | 15.6 → **13.0 s** (1.20×; **3.2× over S11**) | 14.3 → **11.1 s** (1.28×; **2.8× over S11**) |
| 400 settlements, 100 y, S11 pass, MinGW exe on Windows (same protocol) | 21.8 → **15.4 s** (1.42×) | 17.0 → **11.2 s** (1.51×) |
| 400 settlements, 100 y, S11 round 2, Linux CLI (2026-12-11, PC under load; see below): before → after | 14.7 → **12.5 s**, **1.10–1.17×** (verifier, 4 methods; builder's 1.22× withdrawn) | 12.2 → **8.9 s**, **1.37–1.44×** (verifier; builder's 1.50× withdrawn) |
| 400 settlements, 100 y, S11 round 2, MinGW exe on Windows (interleaved best of 3) | 22.6 → **21.0 s** (1.08×); paired A/B 1.14× | 21.6 → **12.9 s** (1.67×) |

**S11 perf pass (2026-12-11).** This pass was bit-identical. It did not reach the 4 s target, which would need
about a further 3×.
- Gates after the pass:
  - `run_m1.sh`: ALL GATES PASS, with goldens unchanged.
  - `run_tests.ps1`: ALL PASS. The MinGW DLL through Godot is identical to Linux.
  - The 400-world hashes at 1 and 6 threads are identical.
  - The base and new exes produce byte-identical hash and summary output.
- `MON_Migrate` is now bound to `monsters.migration_rate`. Both knobs default to 1.0, so the goldens do not move.
- Person lookups:
  - `each_living` walks a parallel row array with prefetch, instead of doing one hash probe per id.
  - `find_person` and `person_alive` are single-probe.
  - Rumour has-heard checks use a merge walk over the sorted fact lists.
- Fixed point:
  - `fxl_mul` and `fxl_div` take a 64-bit path when no overflow is possible; otherwise they use the i128 path.
  - `isqrt_u64` starts at the top set bit and is branch-free.
  - Both were checked exhaustively against the old code: 400 M multiply/divide pairs and 133 M square-root inputs.
- Apply:
  - Commands are applied straight from the per-task sinks, with no merge copy.
  - Spans are ordered by a top-bits bucket pass plus insertion sort. If the result is not strictly ordered it
    falls back to `std::sort`. Sort cost dropped about 3×.
  - Faction and demography passes are weighted so that small ones stay inline.
  - Parallel passes only partition the provinces that are used.
- Thread pool: tasks are claimed with one CAS on a generation-tagged word, the caller runs tasks too, and workers
  spin briefly before sleeping.
- Smaller changes:
  - `OP_HOUSEHOLD_YEAR` reuses World scratch vectors.
  - Settlement-cache age checks use tick ranges instead of a division per member.
  - Caravan route scoring is branch-free.
  - The hourly fire scan is skipped while nothing burns, using a counter of burning towns.
- Tried and dropped (no measurable gain): radix sort, notable-slot prefetch, a fast path for RNG `bell`, and
  forcing notable passes parallel.
- The remaining time is mostly the hourly notable slices and the daily economy:
  - Notable intents are about 21 % of the 1-thread profile and are bound by memory latency: rows, relations and
    facts were last touched a week earlier.
  - Economy intents are about 18 % and are compute-bound on RNG and fixed point.
  - Serial apply and its sort are about 12 %.
- Getting to 4 s needs contract-level changes, for example batched per-good noise, sharded apply, or coarser
  notable slicing. Those are outside a bit-identical pass.

**S11 perf round 2 (2026-12-11).** This round is also bit-identical, and the 4 s target is **still missed**: the
best final runs are 12.3 s at 1 thread (3.1× over) and 8.8 s at 6 threads (2.2× over).

Protocol. The PC was heavily loaded by other work (the same base binary ran 13.8 s to 19.5 s for the same job), so
sequential timings swing by ±20 %. Each change was measured as a *paired concurrent* A/B instead: both binaries
run at the same time on the y70 save of the 400 world (y70→y100), 3–5 rounds, median ratio. The ratios repeat to
about ±0.7 %.

Changes, each kept only if it measured faster (paired gain over the previous stage):

| # | change | gain |
|---|---|---|
| 1 | `warm_notable`: before an hourly notable slice, a staged bulk prefetch of each issuer's id slot, row, relation/fact lists, faction, the rumour partner (its RNG draw replayed read-only) and the liege, in chunks of 48 | T1 +5.5 % |
| 2 | `Person` as a 64-byte-aligned row: the fields every intent reads in line 0, traits/relations/facts headers in line 1, cold fields after (save order unchanged) | T1 +2.6 % |
| 3 | `Household` and `Building` hot/cold rows; row prefetch in the settlement rebuild, `settle_buildings`, `promote_from` and demography loops; demography's three cursors share one household prefix | T1 +0.4 % (noise; kept, harmless) |
| 4 | notables get parallel weight 4; the faction prefetch covers 128 B | T1 +1.8 %; T6 +11.5 % |
| 5 | caravan: the home's side of every route sum hoisted out of the route loop; `at_war`, `pacted`, `hperson` inline | T1 +2.4 % |
| 6 | relations and facts stored inline in the `Person` row (`InlineVec<Rel, REL_CAP>`, `InlineVec<Fact, FACT_CAP>`); a save whose count is over the cap now fails to load instead of loading an over-cap list | T1 +6.5 % |
| 7 | rumour choice: "has the partner heard it?" is asked only for a fact that would beat the best so far | T1 +0.5 % (noise; kept, simpler) |
| 8 | prefetch of the shared event row at `SHARE_FACT` emit; the daily fire check needs 8× the issuers to go parallel | T1 +1.5 %; T6 +1.3 % |
| 9 | notable passes are cut into one contiguous chunk per worker instead of per province (no main-thread read of every cold notable row before dispatch) | T6 +3.7 % |
| 10 | notable parallel weight 8 (slots of 8+ notables dispatch) | T6 +5.3 % |
| 11 | every parallel pass uses contiguous issuer chunks (4 per worker; 1 for notables) instead of province partitions | T6 +8.9 % |
| 12 | the touched-settlement cache rebuild runs in parallel (per settlement, disjoint writes); buildings stay serial | T6 +2.9 % |
| | **cumulative, paired, base vs final** (builder's figure, NOT reproduced; see the verifier row below) | ~~T1 1.22×, T6 1.50×~~ |
| | **cumulative, independent verifier** (paired concurrent y70→100 ×5, paired full 0→100 ×3, sequential interleaved best of 3, seed 3 60 y; WSL load 4–6) | **T1 1.10–1.17× (median 1.147× on the builder's own protocol), T6 1.37–1.44× (median 1.438×)** |

Memory cost of what was kept (not reported by the builder, found by the verifier): peak RSS of the 400 world over
100 y rose about 5 %, 111–113 → 117–118 MB, mostly from the inline relation and fact lists in each `Person` row.

Tried and dropped (measured slower or not worth it): household members inline in the row (+1.2 % speed but
+39 % peak memory, 121 → 168 MB); batched `units()` draws for the economy noise (−1.7 %); batched `bell` (−5 %);
branch-free fact loops (−1.7 %); a pipelined per-intent warm ring (−2.7 % against the bulk warm).

Per-pass time (`--profile`, 400 world, 100 y, ms, intent and apply together; base → final, same session):

| pass | threads 1 | threads 6 |
|---|---|---|
| notable | 6013 → 4951 | 6737 → 4254 |
| economy | 2856 → 2830 | 1737 → 1597 |
| caravan | 2094 → 1900 | 1825 → 1137 |
| demography | 1892 → 1905 | 1207 → 1052 |
| fire_day | 206 → 200 | 361 → 236 |
| army | 223 → 217 | 261 → 248 |
| faction | 172 → 138 | 118 → 90 |
| **sim** | 13777 → 12436 | 12608 → 8946 |

Self-time hotspots (`perf`, software sampling, 1 thread; base over 100 y, final over y70→y100):
`intent_notable` 17.2 % → 10.3 %, `intent_economy` 14.7 % → 12.4 %, `intent_caravan` 7.5 % → 7.3 %,
`intent_demography` 7.3 % → 7.7 %, `hperson` 4.3 % → inline, `apply_economy` 3.3 % → 3.6 %; new: `warm_notable`
3.2 %, `rebuild_settlement_cache` 3.4 %. At 6 threads the main thread is mostly serial apply.

What still stands between this and 4 s:
- Serial apply (sort, `apply_command`, the per-settlement building pass) is about 30 % at 1 thread and most of
  the main thread at 6. A sharded apply is a contract change.
- Notable intents are still bound by memory latency. A cold rerun of the same slice is 2.6–3.3× slower than a
  warm one, and a reversed rerun is as fast as a warm one, so the cost is data and TLB misses, not branches.
  Transparent huge pages (`GLIBC_TUNABLES=glibc.malloc.hugetlb=1`) gave a further 5–10 % on Linux, but it is
  not enabled by the binary.
- Economy intents are compute-bound on the 64 noise draws per settlement-day. They are fixed by the contract's
  draw order.

Gates for round 2:
- `run_m1.sh`: ALL GATES PASS, with goldens unchanged.
- A full-output A/B against the base binary is identical on every preset at seed 3 for 60 y, on Old Empire seed 1
  at T1 and seed 2 at T6 with `--par-min 1`, and on the 400 world at T1 and T6 (`--par-min 1`). The A/B covers
  logs, summaries and hashes.
- The MinGW exe's hashes are identical to Linux at T1 and T6 (Old Empire, and the 400 world).
- The MinGW DLL, run through Godot on a scratch copy of `chronicle_view`, matches all 36 golden decade hashes.
  Its save/load round-trip and its two-player test both MATCH.
- The M3 SiteDescriptor comparison (control and ignite) is identical between Linux and the DLL.
- New gate in `tests/perf_m1.sh`: over 20 y at 6 threads with the default par_min, at least 150,000 of the
  206,665 passes must run in parallel (round 1: 22,085, so it FAILS; round 2: 187,685). The hashes must also be
  identical to the 1-thread run.

Before and after do the same work: steps, passes and commands (52,571,142) are identical, both builds are `-O2`,
and the full event logs and summaries are identical on all 6 presets × seeds 1–3 plus the 400 world (seeds 1–2).

At year 100 the 400 world has 286,139 people, 2,348 notables (2,212 promoted), 19 realms, 1,353 famines and 1,511
caravans lost; 52.6 M commands (S11's "measure command volume": M0 had ~83 M with 3 goods). Parallel speedup is
1.46× at 400 settlements and none at 40, because the apply step is serial and most passes have < 64 issuers.
Per-pass volume (`--profile`, 400 settlements, 20 y, 1 thread): economy 400 cmds/pass (one payload command per
settlement-day), caravans 146, notables 36 (hourly slots), demography 905 (monthly slices).

**S11 perf round 3 (JOB-020, 2026-12-12, cloud runner).** Bit-identical, and the 4 s target is **still missed**.
The job asked for at least 2.0× more; this round gives about **1.06× at 1 thread** and 1.03–1.07× at 4.

Runner: a 4-vCPU Linux VM (Intel Xeon 2.3 GHz, g++ 13.3, `-O2`), not the lead's PC. Wall time on it swings about
±4 % between identical runs (an A-vs-A check gave 0.967), so each change was judged by instruction count
(callgrind, deterministic) and kept only if it did no more work than before and kept every hash.

| # | change | why it is exact |
|---|---|---|
| 1 | an idle caravan's route search loops only over goods the home has a surplus of, and returns at once when there are none | a good without surplus added 0; with no surplus no route can beat the threshold, so no draw was made |
| 2 | `Ctx` computes the issuer's RNG entity prefix on the first cursor and the `SYS_ApplyOrder` key on the first emit, not for every issuer up front | the same values when used; an issuer that never emits never needed its key |
| 3 | a notable's `PPL_Decision` noise is drawn only in the plot branch that adds it | that stream has no other draw in the intent; draws are counter-based |
| 4 | a travelling caravan computes its position only when its owner is at war; the `ECO_Caravan` cursor is made where its one draw is taken | the position only feeds the army scan, which finds nothing at peace |
| 5 | `RngCursor::bell` split into `scaled_spread` and `bell_scaled`; the economy scales its two spreads once per settlement instead of sixteen times | `bell(x) == bell_scaled(scaled_spread(x))` |

Results (400 world, Old Empire seed 1, base `9940aec` vs this round, same runner):

| measure | base | round 3 |
|---|---|---|
| 100 y, threads 1, best of 3 (interleaved) | 17.30 s | **16.25 s** (1.065×) |
| 100 y, threads 4 (= nproc), best of 3 (interleaved) | 17.90 s | **16.72 s** (1.070×) |
| instructions, sim only, 10 y (callgrind) | 12.27 G | **11.51 G** (−6.2 %) |
| gprof samples, 100 y, threads 1 | 15.79 s | 14.69 s (−7.0 %) |

Per pass (`--profile`, 100 y, ms, one run each): threads 1 economy 4121 → 3761, caravan 2801 → 2316, notable
7489 → 6624, demography 3164 → 2924, fire_day 302 → 224; threads 4 caravan 2781 → 2660, notable 8508 → 8197, the
rest within noise.

gprof self time, 100 y, threads 1 (base → round 3): `intent_economy` 3.20 → 3.18 s, `intent_notable` 2.02 → 2.20 s
(it now holds the inlined emit and key work that `run_pass` held), `intent_demography` 1.75 → 1.51 s,
`intent_caravan` 1.06 → 1.19 s (same: the hoisted key work moved in), `warm_notable` 0.75 → 0.64 s, the
`run_pass` intent lambda 0.53 s → gone from the top ten.

On this runner 4 threads are no faster than 1 (base too: 17.9 s vs 17.3 s). A plain 4-thread CPU loop scales
4×, so the loss is in Chronicle's passes: the economy pass gains nothing at 4 threads and notable passes get
slower, because the spinning workers (`cli/pool.h` backoff, kept as the job asked) share the cores with the serial
apply. On the lead's PC 6 threads were 1.4× faster than 1, so the 4-thread numbers here say little about it.

Tried and dropped: prefetching the next spans' commands, payload and issuer row in `apply_sinks` (no gain at
1 or 4 threads); skipping the four production draws of a good with no output (12 % of goods; slower, the branch
mispredicts); a four-draw bulk path in `bell` (more instructions, as in round 2); a double-precision exact
division (this CPU's 64-bit divide is already about 6 cycles).

What still stands between this and 4 s is unchanged from round 2: serial apply, memory latency in notable
intents and the economy's 64 noise draws per settlement-day. None of those can shrink much without a contract
change.

**S8 re-profile at 2,000 settlements** (`tests/perf_2000.sh`, 20 y, 6 threads): 14.4 s for 20 years (≈ 72 s per
century), 2,002 settlements, 989k people, 14.5k notables, 53.4 M commands. Notables are 48% (6.8 s; hourly
slices of ~104 notables, each scanning all persons for some decisions), caravans 19%, economy 18%,
demography 4%, fire_hour 4% (`brigade_of` scans all persons per burning town per hour). The daily economy at
358 µs per 2,002-settlement pass stays affordable unsliced, as S8 assumed.

The fixes are M2 work and are not attempted here: per-settlement person indexes instead of `each_person` scans
(notables, brigades, demography), batch per-good noise into one draw, shard the apply step by home province,
and weekly economy with daily interpolation if needed (the hashed-person index and live lists are done; the
per-settlement indexes, noise batching and apply sharding are still open). A regression guard in `perf_m1.sh`
fails the suite if the 6-thread 400 run exceeds 30 s (tightened from 60 s after the optimisation pass, so a 2×
slowdown now fails).

**Old Empire, 3 seeds** (captures at y0, y50, y100):
- seed 1: 3 realms at y100 (the Duchy of Zanostead, 26 settlements, now outweighs the old Empire);
- seed 2: 2 realms;
- seed 3: 5 realms.

Seeds 1–6 at y100 after the follow-up: mutinies 5, 3, 5, 4, 4, 1; realms 3, 2, 5, 4, 2, 2; population 20–35k
(from 20k); 1, 0, 1, 0, 0, 0 great fires among 102–155 fires per seed.

## 3. Watch mode and captures
`captures/chronicle/old_empire_seed{1,2,3}_y{000,050,100}.png` are 1440×900 captures, windowed with
`--fixed-fps 60` through the capture mode of `main.gd`, re-rendered after the verifier follow-up with the DLL
built from the final sources. `captures/chronicle/capture_log.txt` records each capture's hash line; all 9
equal the Linux CLI goldens-long hashes (seed 1 y100 `0xa50fdb7edef23fce`, seed 2 y100 `0x5f6b76f832745a3c`,
seed 3 y100 `0x9379feaeaa77a625`). **All 9 images were viewed.** They show:
- biome-shaded terrain under a 30% realm tint; the tint and the realm borders now follow the owner of each
  cell's nearest settlement (not the province owner), so a realm holding towns in a split province shows its
  territory and its settlement dots match the tint around them (verifier finding 9);
- faint province borders and dark realm borders;
- settlements sized by population, with fire, famine and siege rings; army triangles;
- the realm panel, largest realm first, two lines per realm (one compact line each above 5 realms), so every
  realm fits: seed 3 y100 lists all five, down to the Duchy of Pelliias (2 settlements);
- a colour-coded ticker.

Seed 1 at y100: the Duchy of Zanostead (26 settlements) and the Duchy of Morenfell (10) have broken away and the
Empire of Zanilstead holds 4. Seed 2 at y50 shows the Principality of Quenaias (8 settlements) breaking away in
y49. Duplicate realm names now get an ordinal in the theme ("… the Second"), display only (finding 8).

## 4. Deviations from SIM_CONTRACT v0.2 (to settle in v0.3)
1. **Location.** The library stays at repo-root `chronicle/` and builds its own DLL (`chronicle/gdx/`, private
   godot-cpp copy), because `gdx/` belongs to Track V. It moves into `gdx/src/chronicle/` when the tracks merge.
2. **`time.h` renamed to `src/sim_time.h`.** It shadowed the system `<time.h>` once `src/` was on the include path
   of the GDExtension build. Contract §2 names `chronicle/time.h`.
3. **`workers[]` is serialised in SETL.** It is age-banded at the last rebuild and cannot be derived at load time,
   because caches rebuild only when touched. Contract option: mark it state, or rebuild all caches on a fixed
   cadence.
4. **The Map is not a chunk.** It is immutable in M1 and regenerates from seed and knobs at load. KNOB stays in
   every decade hash.
5. **Fire is abstract.** It lives in settlement fields (`fire_*`, `ruined`), not a Situation, at the World tier.
   Streams `FIRE_Ignite/Spread/Response/Rebuild/Casualty` (0x0801–0x0805) were added.
6. **A sack draws on `FIRE_Ignite`** keyed by the siege goal, via the OP_SIEGE payload. Battle commander-fate
   draws travel in OP_BATTLE `a[2..3]` (`POL_Battle` cursor).
7. **Payload commands.** `Command.ext/n_ext` carry variable payloads, so OP_ECO_DAY (32 words) and OP_FIRE_END
   (casualty list) are one command each. Proposed for §6.
8. **Persons in two tables.** Serial persons stay in `persons`; hashed (promoted) persons sit in `hpersons`,
   sorted by id. The canonical order is serial first, then hashed. INFO and RELN serialise per person in that
   order.
9. Pre-epoch births still use negative `Tick`, as at M0.

## 5. Proposed contract changes (v0.3)
- Make payload commands (`ext`) official, sorted with their command.
- Add `INFO` and `RELN` per-person layout (Facts: event, subject, valence, salience, hops, learned; Rels: to,
  opinion, familiarity, bond flags) to §15.
- Settle the World-tier fire fields and the FIRE streams (§12).
- Add `promoted_id` for caravan masters and replacement officials to the §5.3 trigger list.
- Formalise the divergence gate: "≥10/20 seeds change the date-free major-history sequence; the +0 control must
  give 0/20".

## 6. Known gaps and balance notes
- **Not done from the M1 Track S list:** S11 perf target (above); S1 library move (deviation 1).
  S13 PractRand is **done** (v0.3 catch-up): harness `tools/rng_stream.cpp` (five draw patterns) and
  `tests/practrand.sh` (nightly, not in the suite; 1 GB smoke, `TLMAX=64GB` nightly). PractRand **0.94** is built
  in WSL at `~/practrand_build/RNG_test` (setup in `chronicle/README.md`). Result 2026-12-10, `TLMAX=64GB`
  (outputs and timestamped `run.log` in `chronicle/tests/out/practrand/`): keys, entities, streams and seeds pass
  64 GB with 0 failures (seeds: one "unusual" line, p = 1−4.6e-4); cursor passes 32 GB clean. Cursor is capped at
  32 GB because `RngCursor` has a u32 draw counter and repeats after 2^32 draws, a harness limit (the sim draws
  at most a few hundred values per cursor).
- There is no Region or Bubble tier, and no event compaction.
- Frontier Colonies (S10, done in the follow-up): free notables charter colonies (`EK_COLONY_FOUNDED`, stream
  POL_Colony scaled by `politics.colony_founding`), realms take in free holds by fealty (`EK_COLONY_JOINED`),
  and free folk replace their dead headmen. Seeds 1–3 at y100: 2, 2 and 3 colonies, 145/119/183 notables
  (before: 168 → 2). Colonies are chartered fast (years 0–18) at the preset's 2.0.
- Famines are frequent (about 1 per settlement per 40 years).
- FARE workers overshoot their land at the Old Empire scale.
- The Empire's cohesion runs low (0.02–0.4) for decades before a mutiny lands.
- Daggerfall and Shattered presets are very warlike: 150–300 battles a century and many caravans plundered.
- `gdx/` (Track V) was not touched by this track. Gates re-run after the follow-up anyway: `run_ours.ps1` 239/239 exact, `run_matter.ps1` 226/226 exact; `chronicle/tests/run_tests.ps1`: `RUN_M1: ALL GATES PASS`, MinGW .exe IDENTICAL (threads 1 and 6), DLL through Godot IDENTICAL (36 hashes) + round trip MATCH, `RUN_TESTS: ALL PASS`.

## 7. Verifier follow-up (2026-12-10)
| # | finding | fix |
|---|---|---|
| 1 | S11 perf target missed, not disclosed | Disclosed in §2 with fresh numbers (5.7–8.3× over), per-pass command volume, the M2 fix list and a 60 s regression guard (now 30 s, §2). Not fixed; v0.3 catch-up cut it to 3.3–4.5× over (§2). |
| 2 | S8, S10, S13, S14 not mentioned | S14 done: `tools/gen_knob_ids.py` → `src/knob_ids.h` (192 knobs, `--check` in the suite; every `Knobs` lookup in `src/` uses `KnobId`), `src/rules.cpp` evaluator for all 24 rules incl. the 9 `$derived` values (climate coverage given a provisional definition), Python twin agreeing on 315 configs, applied at every create in the CLI and the DLL (`--rules`, `--config`, `get_rule_report()`). S10 done (colonies, §6). S8 done (2,000-settlement profile, §2). S13 harness done; PractRand run later done, all pass (§6). |
| 3 | pending-nudge test was not pending | Nudge now arrives at y2, save at y1; also checks it differs from no nudge. |
| 4 | no great fires at default | Alarm delay, overwhelmed buckets, drought, sacks hold the chains off: 4 great fires and 82 ≥ 25% in 2,084 (§1). `fire_stats.sh` reports it in the suite. |
| 5 | `--verify-replay` replayed no journal | Keyframe saved without the nudge, snapshot y37 with a nudge arriving at y32: 1 entry replayed, MATCH, plus a control. |
| 6 | fragile drivers | `run_m1.sh` returns non-zero on any failed gate (incl. divergence < 10 or control ≠ 0, perf regression); `run_tests.ps1` imports the project first, deletes the old hash file, times Godot out (300/600 s) and propagates every failure; `hash_check.gd` exits with an error if the class is missing or the DLL round trip mismatches; `compare_dll.sh` fails on a missing file or round-trip MISMATCH. |
| 7 | load hash check is near-tautological | Kept (it catches serialiser asymmetry); the save → load → continue equality remains the real gate. |
| 8 | perf table quoted year-0 numbers; duplicate realm name | Year-100 numbers in §2; theme ordinals. |
| 9 | panel overflow; tint by province owner | Fixed (§3). |
| 10 | goldens-long, border check | `tests/goldens_long.sh` (18 goldens); divergence reports the lineup proxy (19/20, control 0/20). |

Goldens re-blessed once (logged in `tests/goldens/CHANGELOG.md`): `Settlement.fire_delay` is a new saved and
hashed field, so every hash moved, including year 0. Saves written before this change are not compatible (untested; the format has no migration).

## 8. Verifier follow-up 2 (2026-12-10, v0.3 catch-up)
| # | finding | fix |
|---|---|---|
| F1 | PractRand evidence in `tests/out/practrand/` stale (0-byte keys, 4 GB runs, README written mid-run) | Re-ran `TLMAX=64GB` end to end (18:10–18:20); all five files are 64 GB/32 GB runs plus a timestamped `run.log`; README corrected (the "unusual" line is in seeds in this run). |
| F2 | this doc stale (§2 perf, §6 PractRand blocked, 0.95) | §2 has before/after perf, §6 the PractRand result with 0.94. |
| F3 | perf guard 60 s too loose | `perf_m1.sh` guard 30 s (6 threads, 400 world). |
| F4 | divergence baselines reused across preset/years/data changes | `divergence.sh` keys the cache on preset + years (`tests/out/div/base.key`) and drops it when anything under `data/` is newer. |

## 9. SIM_CONTRACT v0.3 conformance (§19.1 audit, 2026-12-11)

Every item of §19.1 was checked against `chronicle/` at main `e114c69`. The list has 23 items (the job brief said
22). The full table, with file and line evidence, is in the pull request for offload job 13
(`offload/chronicle-conformance`).

- **Done before this pass (19):** items 1-16 and 21-23. Items 11 and 12 needed no code (Settlement unchanged; no
  `standing_with_player`). Item 21's two-player gate already runs in `run_m1.sh` step 4b, ahead of M4.
- **Fixed in this pass (2):**
  - item 17: the delta encoders and the round-trip gate existed, but a delta did not say which chunk versions it
    was written with. Each table in a delta now carries its chunk version (delta format `DLT2`), a delta with a
    version this build does not read is refused, and `--delta-check` checks that refusal;
  - item 20: the P5 lair pass ran every lair on day 0 of the month, and the P6 stir picked an hour out of 168,
    though the week has 144 hours (6 days), so a lair with a slot of 144 or more would never stir. The monthly pass
    now runs a lair on day `mix64(id) % 30` and the stir uses the 144-hour week. There are no lair rows yet, so no
    hash moved.
- **Deferred (2, plus parts):** item 18 (ANML at M4; the M3 Building/Site rows wait for the M3 hamlet-from-site
  system, and Item fields are M5, per the staged-field rule); item 19 (no per-settlement resource tokens yet and no
  hardship table, GAPS G-44); the yearly lair growth of item 20 (monster tables, M5); the Standing table of
  item 12 (M7).
- **Goldens:** unchanged. Nothing in this pass changes a draw or the saved format of a contract chunk (the delta
  format is not part of the state hash).
- **Tests (cloud Linux box, 4 vCPU, GCC 13, on main `66452fc` with the yielding pool):** every `run_m1.sh` gate
  passes, the 400-settlement perf run included (22.3 s at 1 thread and at 6; the S11 4 s target is still missed). PractRand (`TLMAX=8GB TLMIN=1GB`) passes in all five modes with 3 "unusual"
  lines and nothing worse. The PractRand script now uses doubling checkpoints, counts "unusual" lines and treats
  an RNG_test crash as a failure (README "PractRand").

Open contract questions **(resolved — adopted in SIM_CONTRACT v0.4)**:
1. Item 3 says MON_Raid/Migrate keeps its first knob, so `MON_Migrate` is bound to `monsters.raid_rate`; the §13.3
   row note says MON_Migrate scales by the second knob (`monsters.migration_rate`). Chronicle kept the first knob
   until the S11 pass (§2), which bound `MON_Migrate` to `monsters.migration_rate` (the row note). Nothing draws
   the stream yet, so `tests/streams_bind.sh` gates the binding directly (§11). **Adopted in SIM_CONTRACT v0.4 (§13.3,
   §19.1 item 3):** `MON_Migrate` scales by `monsters.migration_rate` (`MON_Raid`/`MON_Hunt` scale by
   `monsters.raid_rate`).
2. Should §19.1 item 17 (or §20.5) name the per-chunk version in the delta header, as done here? **Adopted in
   SIM_CONTRACT v0.4 (§15.3, §19.1 item 17, §20.5):** `DLT2` per-table `u16 chunk_version` headers and mismatch refusal
   are codified.

Outside §19.1 but seen during the audit (not changed, since each would move goldens or is later work):
- Streams that draw but are not bound to a scale knob under §13.2: GEN_Name, GEN_Attributes, the WG_* worldgen
  streams, FIRE_Response, DEM_Illness/Twins, ECO_Trade, the PPL_* memory/lie/schedule streams, POL_Policy/Admin.
- Person fields without a milestone tag that Chronicle does not have: faith, quirks, wounds, mood, ambitions,
  look_rev, tier_state, and NameRef `epithet`.
- §15.1 header fields (player slot count, schema_version) and §15.5 migrations / optional-chunk skip.

## 10. Track Chronicle step 2: M3 Sites and Buildings (2026-12-11)

The Chronicle side of GAME_PLAN M3 ("one hamlet stamped from a Chronicle SiteDescriptor with a building history
(founding → boom → fire → rebuild)"). Code: `chronicle/src/sites.h`, `sites.cpp`; hooks in `world.cpp` (emit,
owner change, derived index), `chronicle.cpp` (the `touched` loops), `sys_economy.cpp` (firebreak, fire end,
rebuild), `worldgen.cpp` (end of worldgen), `save.cpp` (chunks, delta tables, pre-M3 migration).

**Contract items implemented (staged → saved now, §6.1; §19.1 item 18):**
- §6.5 **Building** table, new contract chunk `BLDG` v1 (after SETL), fields in contract order. Types are the five
  M3 STRUCTURES types (`cottage`, `farmstead`, `barn`, `wayside_shrine`, `well`; TagIds `bt.<id>` appended in
  `core_tokens.h`), roles from §14.2 (checked against `data/structures/types/*.json` by the gate).
- §6.9 **Site** table, new contract chunk `SITE` v1 (after PRTY): one Site (kind `settlement`) per settlement, with
  biome, anchor, footprint (bounding box of all lots), `plan_seed`/`plan_rev` (§4.4, `CNT_SettlementPlan`),
  condition (share of dwellings standing), occupant (follows the owner) and `history` (TierChange, FireStarted,
  FirebreakCut, FireContained, BuildingBurned, Rebuilt, Sacked, SettlementCaptured, ColonyFounded/Joined).
- §6.4 `Settlement.site` is set; `Settlement.buildings` is a [derived] index over BLDG rows (sorted by slot).
  §6.3 `Household.dwelling` is set.
- §17.2 `site_descriptor`: CLI `--site <settlement|hamlet|all> [--json] [--site-out f]`, GDExtension
  `get_site_descriptor(settlement_id) -> Dictionary` and `get_site_descriptor_json(id) -> String` (the same bytes
  as the CLI). Debug fire nudge: CLI `--ignite s4@<tick>[:intensity[:delay_h]]`, GDExtension
  `debug_ignite(settlement_id, intensity, delay_hours)` (host journal entry, `OP_FIRE_IGNITE`).

**Building history, from the sim's own outcomes only:** founding (worldgen: the well on the green, a wayside shrine
and the first 3–5 households' houses at `founded`; the other year-0 households' houses `built` between founding and
year 0); growth (a new household reoccupies the first vacant standing house, else `built` on the next plot: the
boom); `expanded` (a household of 6+ gains a storey); `burned` (the dwellings the abstract fire adds to `ruined`,
nearest to an origin house drawn on `FIRE_Spread` keyed by the Site and the fire's event; barns in that radius burn
too); `demolished` (FirebreakCut: the cheapest standing house); `rebuilt` (OP_FIRE_REBUILD's own count, occupied
first by owner wealth, then slot; the farm's barn with it; rebuilt in the town's current culture); `abandoned`
(household died out or migrated); `converted` (a vacant house reoccupied by the other kind: cottage ↔ farmstead);
`reoccupied`. Plots: one Map cell (16 m) each, a square spiral round the green skipping the road corridors toward
each route neighbour; roads in the descriptor run from the green to the footprint edge toward those neighbours.

**Proposed deviations (adopted in SIM_CONTRACT v0.4):**
1. **Adopted in v0.4 (§6.5):** Building `history` rows are `BuildingMark {event, tick, change, detail}`, not bare
   `EventId`s: moving in/out and partial rebuilds have no Event of their own in the M1 log (`event` = the Event, or the
   one it answers, `0` = none).
2. **Adopted in v0.4 (§6.5, §12):** Conversions are recorded in the history (`converted`) without emitting a
   `BuildingConverted` event, and per-building burns (`burned`) emit no per-building `BuildingBurned` while
   `build_queue` (`BuildIntent{convert}`) and per-building `FIRE_Spread` remain staged.
3. **Adopted in v0.4 (§6.9):** Site `biome` holds the core biome class (`BiomeClass`; the theme maps it to the registry
   biome in `SiteDescriptor`); settlement Sites keep `population`/`threat` 0 (the Settlement owns them).

**Still staged / not done:** `Settlement.build_queue` (BuildIntent, [M3]); per-building hourly fire spread
(§12 "outside the Bubble once Buildings exist"); `Province.biome_share` and `Faction.heraldry_seed` ([M3], not
needed for a hamlet); districts (always 0); player-hamlet path; types beyond the five M3 types (towns are drawn with
cottages and farmsteads only).

**Goldens moved (re-blessed, `chronicle/tests/goldens/CHANGELOG.md`):** BLDG and SITE are new hashed chunks and HOUS
(dwelling) and SETL (site) gained values. **Simulation unchanged:** the other 11 chunk hashes are identical to the
pre-M3 build in 18/18 runs (6 presets × seeds 1–3 × 100 y, 198 decade lines), and the full event-log text of Old
Empire and Dark Age seed 2 is line-identical. Old Empire y0 `0x50c3faab16d57c9d`, y50 `0x37b3022bfc9fdc26`.

**Gates (`run_tests.ps1`: RUN_TESTS ALL PASS; `run_m1.sh`: ALL GATES PASS):** threads 1 vs 6 (15 chunk hashes),
save/load, journal replay, goldens 6/6 and goldens-long 18/18, divergence 19/20 (control 0/20), two players, delta
round trip, MinGW exe identical, DLL hashes identical (36), plus the new
- `tests/sites.sh` (in run_m1): (a) building-table invariants 0 violations and ruined dwellings == `settlement.ruined`
  in 3 presets × y37/y100; (b) the same seed + history gives a byte-identical descriptor at threads 1, 6
  (par-min 1), twice, and after save@y30/load; (c) Belorgard (#4, hamlet) at y40: no nudge 0 burned, 0 rebuilt,
  empty site history; fire nudge at y20: 7 burned/demolished, 6 rebuilt, site history fire_started →
  firebreak_cut → fire_contained → rebuilt, 11 of 20 building histories differ; (d) 14275 buildings in 40
  settlements: tokens and roles match `data/structures`, lots inside the footprint, one plot per lot, ordered
  histories, 0 violations; (e) a pre-M3 save (`tests/saves/pre_m3_dark_age_y10.sav.gz`) loads, is migrated and
  runs on with 0 violations.
- `run_tests.ps1` step 9 (`tests/godot_site`, `tests/compare_sites.sh`): the MinGW DLL through Godot gives
  byte-identical SiteDescriptor JSON to the Linux CLI for the control (10435 bytes) and the fire run (12409 bytes),
  and its Dictionary agrees with the JSON.

**Numbers and known issues:** 400 × 100 y perf is unchanged within noise (pre-M3 12.4–15.1 s vs M3 12.5–14.0 s at 6
threads, interleaved; S11 4 s target still missed). The Old Empire y100 save grows from 3.1 MB to 5.4 MB (143k
buildings in the 400 world, 14k in the 40). The ruined mirror is not exact in the 400 world at y100: 2774 ruined
dwellings vs `settlement.ruined` 2612, off in 4 of 400 towns (likely cause, not yet confirmed: the fire-end clamp
`ruined <= households` lowers the counter without a rebuild, so those ruins stay). Houses accumulate: a hamlet that
shrinks keeps its vacant houses (Belorgard y100: 74 buildings, 35 abandoned), which content may show as derelict.

## 11. M3 verifier fix pass (2026-12-11)

Findings from the independent M3 verification, each fixed with a gate that fails on the pre-fix build and passes
now. Simulation still unchanged: the 11 non-M3 chunk hashes (KNOB PERS PROV FCTN PRTY EVNT INFO RELN SITU PSLT
SCHD) are identical to the pre-fix build in 18/18 runs (6 presets x seeds 1-3 x 100 y, 198 decade lines).

| # | Finding | Fix | Gate: before -> after |
|---|---|---|---|
| 1 | Pre-M3 save migration ran `generate_sites` before `rebuild_derived` (households empty) | `save.cpp`: `rebuild_derived()` first | `sites.sh` (e) at zero ticks: 40 buildings, 1,837 violations, ruins 0 vs 28 -> 2,336 buildings, 0 violations, 28 = 28 |
| 2 | `OP_FIRE_END` clamps `ruined` to the households without un-ruining houses | `World::buildings_cleared`: the ruins the counter drops are cleared (`BF_CLEARED` = 64, history `cleared`); a cleared plot is built on again before a new plot | `sites.sh` (a), 5 drift worlds + 400-world: off by 37 / 7 / 835 / 360 / 18 / 162 -> 0 in all |
| 3 | Lots of neighbouring towns overlap; the footprint test could not see it | Plot spiral skips any plot whose lot overlaps an existing lot of any settlement ([derived] lot index by 16 m bucket + per-settlement cursor; serial, so deterministic); `lot_overlaps()` is part of `site_invariant_violations` | `sites.sh` (a) C++ count and (d) independent Python sweep: 930 (Old Empire s1 y100) -> 0; 400-world -> 0 |
| 4 | M3 cost ~10%, not "none" | Cause: `add_building` replayed the whole spiral per house (O(n^2) per town); `settle_buildings` rescanned the town per homeless household and per farm. Now a cursor, one scan with per-kind vacancy queues, and `site_condition` only when a dwelling was added | Instruction counts (callgrind, Old Empire s1, threads 1, 100 y): perf-only 13.51 G, M3 before 14.51 G (+7.4%), now 13.78 G (+2.0%). Wall clock (pinned, min of 7, noisy PC): 948 / 1,058 / 1,039 ms |
| 5 | `--ignite` / `debug_ignite` with a bad settlement id crashed or hit the wrong settlement | `OP_FIRE_IGNITE` ignores a target that is not an existing settlement; `debug_ignite` returns false for it | `sites.sh` (f): s9999, s0, a person id fail before (crash / wrong town) -> ignored, world chunks identical, control fire still differs; Godot `BADIGN refused 4 of 4` |
| 6 | MON_Migrate rebinding had no gate | CLI `--stream-scale <id>`; `tests/streams_bind.sh` (in run_m1) | old binding: 2 of 5 checks fail -> 5/5 |
| 7 | CRLF in 7+ files | normalised to LF (also README, gdx sources, this doc) | `lint.sh` CR check |
| 8 | DLL Dictionary check compared only 4 fields | `site_check.gd` writes the Dictionary out canonically and compares it with the JSON byte for byte ("year" keys aside) | DICT CTL/IGN MATCH (20 buildings) |

Goldens moved (BLDG/SITE/HOUS only; CHANGELOG row): 3 of 6 goldens, 8 of 18 long. Old Empire y0
`0xa9d5cd8bae83bd8c`, y50 `0x8543b5b6f2551249`; long s1 y100 `0xd50249d1f4f95ac4`.

Windows half without touching `spikes/`: `gdx/build.sh` takes `NO_SPIKE_COPY=1`; the MinGW exe matches Linux at
threads 1 and 6; the DLL hash check (run from a scratch copy of `spikes/chronicle_view`) is identical (36 decade
hashes, round trip and players MATCH); `tests/godot_site` CTL 10,435 / IGN 12,409 bytes identical to the CLI.

**Still open:** S11 4 s target (400 x 100 y, two run_m1 runs on a loaded PC: 13.5-14.2 s at 1 thread, 11.6-12.7 s at 6; 2.8-3.5x over). Vacant houses still
accumulate (Old Empire s1 y100: 14,275 buildings for 40 towns; Galormar 1,839 buildings for 723 households after
its boom). With overlap now forbidden, a booming town grows round a close neighbour instead of into it. Both proposed
deviations 4 (`BF_CLEARED` = 64 / `cleared` history change and cleared-plot reuse, §6.5 & §12) and 5 (cross-settlement
lot non-overlap invariant `lot_overlaps() == 0`, §6.5 & §6.9) are now **adopted in SIM_CONTRACT v0.4**.

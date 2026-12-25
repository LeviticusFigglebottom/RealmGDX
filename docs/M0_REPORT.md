# M0 report: contracts and spikes

*2026-12-10. Closes GAME_PLAN §6 M0. Written by the M0 lead after the two verifier passes and the review fixes below.
Binding inputs: `docs/GAME_PLAN.md` (§3, §6, §8 owner decisions). Detail lives in the documents linked from each
section; this file is the summary and the M1 plan.*

---

## 1. What M0 produced

| Deliverable | Where | State |
|---|---|---|
| Simulation contract (tiers, time, fixed point, counter RNG, IDs, tick pipeline, Deeds, promotion, fire, config hooks, saves, goldens) | `docs/SIM_CONTRACT.md` | **v0.2** (v0.1 draft + review fixes, §19 change log) |
| Config schema format, 6 presets, 2 example Custom configs, lint, doc generator | `docs/CONFIG_SCHEMA.md`, `data/config/`, `tools/config_lint.py`, `tools/config_docs.py` | **192 knobs** (25 basic / 159 advanced / 8 hidden; 8 live), **70 RNG registry streams** covering all **97** contract `Stream` constants, 24 validation rules. Lint: 0 errors, 2 deliberate warnings |
| Biome registry | `docs/BIOMES.md`, `data/biomes/` | **37 biomes** (5 tagged v1), **83 POIs** of which **21 dark**, each dark POI with off/low/full gore variants |
| Content style rules (from the reference builders, with file:line citations) | `docs/STYLE_RULES.md` | 571 lines; 10 golden tests specified for M1 Track V |
| Perf spikes (a) meshing/sky/collision, (b) builders, (c) MatterSim | `docs/M0_PERF.md`, `spikes/perf/` | done, reproduced by the verifier within ~15 % |
| Perf spike (d): Chronicle prototype (World tier, 100 years) | `chronicle/` (C++20, no floats, g++ 13 + MinGW) | done; determinism, divergence and perf tests in `chronicle/tests/` |
| MatterSim parity (carried from the port) | `harness/run_matter.ps1` | 226 / 226 bit-exact |
| Pixel parity (stock beta5 + extension vs the fork) | - | **not done in M0**; moved to M1 Track V (it is already an M1 exit item) |

## 2. Key numbers (this PC: i9-12900K, Windows 10, pinned to the 8 P-cores)

| What | Number | Source |
|---|---|---|
| 64³ section mesh (extension, one thread) | **p50 7.2 ms, p95 20.7 ms** | M0_PERF (a) |
| 64³ section mesh + greedy collision | p50 23.7 ms, **p95 37.0 ms** | M0_PERF (a) |
| 64³ section mesh, native-buffer C++ bench (same algorithm) | p50 2.8 ms, **p95 4.8 ms**; collision still p95 17.8 ms | M0_PERF (a) |
| Sky bake for a section with neighbour occupancy | p50 41 ms, **p95 87 ms**; one dug voxel p95 46 ms; own cells only ≈ 0.6 ms (*estimate*) | M0_PERF (a) |
| Threaded `build_chunks(64)`, whole region (528 sections), 8 P-cores | 2.39 s with collision (≈ 220 sections/s), 1.57 s without; mesh-only scales only 1.9× | M0_PERF (a) |
| `CottageBuilder` one house | **80 ms** (165 ms if Windows moves the thread to an E-core) | M0_PERF (b) |
| Whole builds | slice 0.47 s, region **3.6 s**, dungeon **5.5 s** (chapel 1.17 s) | M0_PERF (b) |
| Characters | villager 1.3 ms, others 2.6–20 ms; all 18 doors 16 ms | M0_PERF (b) |
| MatterSim step, 128×96×128 cells at 1/16 m, 20 actors | light fire 5.1 ms; fully involved house **19.4 ms p50 / 22.2 ms p95** | M0_PERF (c) |
| Whole tick in the house fire (sim + remesh + actors) | **76 ms p50 / 95 ms p95** vs a 33.3 ms budget; remesh 35 ms (≈ 9 ms/chunk), 20 actors 8–10 ms | M0_PERF (c) |
| MatterSim street 256×128×256 | 36 ms sim alone; settle after import 93 ms | M0_PERF (c) |
| Whole region at 1/4 m | 10 ms/tick total | M0_PERF (c) |
| Dense volume memory | 640×256×700 dungeon **109.6 MiB** + ≈ **550 MiB** of meshes (14.2 M vertices); a dense 2×2 km world would be ≈ 244 GiB | M0_PERF memory |
| Chronicle, Old Empire (40 settlements, 13 provinces, ~4,500 households, ~270 notables), 100 years | **0.59 s** on 1 thread (≈ 170 sim-years/s), 0.69 s for the MinGW .exe | `chronicle/tests/out`, final run |
| Chronicle, 400 settlements, 100 years | **8.0 s** on 1 thread, **7.3 s** on 8 threads (≈ 12.5–14 sim-years/s) | final run (the author measured 7.1 / 5.9 s on a quieter machine) |
| Chronicle daily economy pass | 8 µs average, 0.2 ms worst (slicing threshold: 4 ms) | `--profile` |
| Chronicle scaling projection | roughly linear: ≈ 3 s per 100 years at 8 km, ≈ 200 s at 64 km (~10k settlements) (*estimate*) | chronicle report |

Threads help Chronicle only in the intent phase; the bottleneck is the serial apply of ~83 M commands at 400
settlements.

## 3. Exit criteria (GAME_PLAN §6 M0) and the decisions they force

| Exit item | Verdict | Resulting design decision |
|---|---|---|
| Numbers recorded | **Met.** All four spikes recorded and independently reproduced. | - |
| "If section p95 is over 15 ms, the streaming design changes (bigger bricks, or sky only on change)" | **Triggered**: mesh p95 20.7 ms, mesh + collision 37 ms, sky with neighbours 87 ms. | **(1) Mesher writes native buffers** (native bench: p95 4.8 ms, under budget). **(2) Sky only on change:** a newly loaded section bakes only its own 8³ sky cells (≈ 0.6 ms); the ±24-cell neighbourhood is recomputed only when occupancy changes, deferred and time-sliced. **(3) Collision only near actors** (one or two sections around the player and Focus actors) with a new bitmask greedy pass; Bubble NPCs use a voxel-grid kinematic mover. **(4) Brick size stays 32³ bricks in 64³ sections**: bigger bricks do not help, because sky cost scales with its 24-cell reach and meshing is fixed by native buffers. **(5) Upload budget**: pre-pack surfaces on workers; ArrayMesh commit is 1–2 ms/section on the main thread, so ≈ 2–3 sections/frame at 4 ms. |
| "If a cottage takes seconds, porting the rasteriser to C++ is pulled into M3" | **Not triggered**: 80 ms per cottage; a 30-house hamlet ≈ 2.4 s. | **Rasteriser stays in GDScript through M3.** Builders run on worker threads or behind the prefab cache, never on the main thread. Re-measure at M3 with real hamlets. |
| (c) MatterSim in the region slice with 20 actors | **One house fits the sim step on its own thread; the whole tick does not** (76–95 ms vs 33 ms). | (1) Restore the reference's parallel checkerboard brick stepping (our port steps bricks serially). (2) Throttle dirty-chunk remeshing (per-tick chunk budget, coarse remesh for smoke). (3) Actors on a kinematic voxel mover, not 20 CharacterBody3D on one trimesh. (4) MatterSim stays inside the Bubble (SIM_CONTRACT §1.3); the coarse 1/4 m whole-region layer (10 ms/tick) is a candidate Bubble-ring LOD for M4+, not adopted. |
| (d) Chronicle 100 years of 40 settlements | **Met**: 0.59 s, deterministic on 1/6/8 threads and Linux/MinGW. | Daily economy **stays unsliced** (SIM_CONTRACT §8.2 provisional resolved). Far provinces of massive worlds need a sparser cadence (M8). Serial apply is the scaling limit; measure again at 10k settlements. |
| Contracts written | **Met** (SIM_CONTRACT v0.2, CONFIG_SCHEMA, STYLE_RULES, BIOMES). | Cross-document contradictions found by the verifiers are fixed (§5). |
| Finish MatterSim and pixel-parity work | MatterSim **met** (226/226). Pixel parity **not met**. | Carried into M1 Track V, which already requires parity captures within floor. |

**Two findings outside the spikes, both now M1/M3 gates:**
- **Windows 10 E-core scheduling.** Godot's main thread drifts onto E-cores and everything runs ≈ 2× slower (region
  6.8 s, cottage 165 ms, fire tick 133 ms). The game needs a mitigation (keep the main and sim threads on P-cores, or
  disable power throttling for them). **M3 gate.**
- **`RegionBuilder` is not deterministic.** `_forest()` runs fern rows on WorkerThreadPool and `flora.fern()` writes
  into neighbouring rows while other rows read them, so two builds differ (5,463,953 vs 5,464,209 faces). This breaks
  Invariant 1. It lives in the read-only `ours/game` tree, so the fix lands in the M1 Track V lift (two-pass decide
  then write, or row partitioning). **M1 Track V must fix it before any G-REG golden is blessed.**

## 4. Determinism and divergence (Chronicle, after the review fixes)

Final run: `powershell -File chronicle\tests\run_tests.ps1` plus a sanitizer/preset sweep, 2026-12-10.

| Check | Result |
|---|---|
| Old Empire seed 1, 100 years, 1 vs 6 vs 8 threads (6 and 8 both `--par-min 1`, every pass parallel) | **IDENTICAL** on all 11 decade hashes. y0 `H=0x30df4f3842677fc7` … y100 `H=0x78fb6f195283517b` |
| MinGW .exe on Windows (1 thread; 6 threads forced parallel) vs Linux | **IDENTICAL** |
| 400 settlements, 1 vs 8 threads | **IDENTICAL** |
| All 6 presets × seeds 1–3 × 50 years, 1 vs 8 threads forced parallel | **IDENTICAL** (18 / 18) |
| ASan + UBSan, Old Empire 100 years on 6 threads, and every preset 50 years | exit 0, **0 reports** |
| Nudge `ruler:bold:+10@y1`, seed 1 | state hash differs from y10 onward (PERS, SETL, PROV, FCTN, PRTY, EVNT, RELN, SCHD; SITU from y50) |
| Same nudge, major-event history, Old Empire seeds 1–8 | differs in **2 of 8** seeds (5 and 6: first change a war in y20 / y43; 23 and 124 differing event lines; different year-100 realms). The pre-review build differed in 3 of 8 (seed 1's y78 mutiny was one of them). |
| Old Empire seeds 1–3, first mutiny | y49, y65, y67 (preset note: "mutiny ~yr 60–120"). Year 100: seed 1 Gwynenbrook 38 + Zanostead 2; seed 2 Caeliias 22 + Ithiven 18; seed 3 three realms (Evaemere 8, Keleford 11, Free League of Rosiathas 21) |

**What the divergence result means.** The GAME_PLAN M1 demo asks for "a one-trait nudge at year 1 produces a
measurably different year 100". The state hash always moves, so the letter of the test holds. The *visible* history
moves in only about a quarter of seeds, because a ruler's Bold trait reaches the world mainly through war declarations
and nothing else couples it to other people yet. That is a real gap for the game's pitch, so M1 Track S adds causal
coupling (opinion of the ruler feeding plots and loyalty, rumours, battle morale) and changes the CI gate to "major
events differ in ≥ 50 % of 20 seeds" (§7, S6).

## 5. Verifier findings and resolution

### 5.1 Docs, data and perf verifier

| Id | Finding | Resolution |
|---|---|---|
| H1 | Two RNG stream registries (contract enum vs schema string names), no mapping | **Fixed.** Schema `rng_streams[]` entries now carry `enum` (the C++ constants) and `side` (`sim` / `planner` / `local`). Every one of the 97 contract constants is in exactly one entry; 21 entries were added. New lint **L10** enforces the mapping against SIM_CONTRACT §4.3 and `chronicle/src/streams.h`. |
| H2 | SIM_CONTRACT §13.3 named 40 knobs absent from the schema | **Fixed.** §13.3 rewritten with real schema keys, defaults and ranges copied from the schema; 30 knobs added where a real gap existed (talent spread, faith diversity, migration, opinion volatility, deceit, schedule jitter, diplomacy, revolt response, policy churn, succession crises, law harshness, autoresolve variance, fire lethality, province scale, gore decay, flora density, 14 `rng.salt.*`). New lint **L11** fails if §13.3 names an unknown knob or registry stream. |
| H3 | Streams with no knob (SYS_*, WG_Provinces, DEM_Twins, salts, LocalRng, FIRE_Casualty) | **Fixed.** All mapped; `rng.salt.<domain>` knobs exist (group `rng`); LocalRng is registered as `bubble.local`, `combat.local`, `matter.local`; FIRE_Casualty → `sim.fire_lethality`. The lint now scans `chronicle/src` too (21 files). |
| H4 | `RegionBuilder` nondeterminism reproduced | **Open, M1 Track V (V3).** The tree is read-only for M0. |
| M1 | GAME_PLAN still said directional combat was "v2 only if asked" and used `combat.directional` | **Fixed** in §4.6, the M9 line and §7.2 to match owner decision 6 (`combat.style`). |
| M2 | GAME_PLAN biome counts stale (M8 "6–8", "one at a time") and old knob names | **Fixed** in §4.1 and M8: registry is data from M0, M3 ≥ 3, M4 ≥ 6, M8 ≥ 12; knobs are `biomes.*`, `settlement.density`. |
| M3 | No `live` knob mechanism; `time.scale` missing | **Fixed.** Schema field `live: true` (8 knobs), documented in CONFIG_SCHEMA §3; the contract now uses `time.day_length_min` (scale = 1440 / it) everywhere. |
| M4 | Calendar vs `time.days_per_season` = 28; snapshot interval vs decade goldens | **Fixed.** Default 90 days, must divide 360 (`divides`, lint-checked); snapshot interval is a multiple of 10 (`multiple_of`); goldens stay per decade. |
| M5 | Gibbet and gallows gore variants inverted vs STYLE_RULES | **Fixed** in `_pois.json` and BIOMES §6 (8 variants: low = bone and rag, hooded figures, no flesh; full = remains keep their clothing). The `content.gore` knob doc now matches STYLE_RULES §7.2. |
| M6 | STYLE_RULES §13 knobs, defaults, preset name, seed and path disagreed with the schema | **Fixed.** Table rebuilt from the schema; `content.gore_decay_days` and `content.flora_density` added to the schema; `combat.gore` alias removed (one knob); reference reachability restated without the non-existent "Classic" preset and `reference` seed; all three docs now point at `data/config/`. |
| M7 | "≈ 244 TiB" should be GiB | **Fixed** in M0_PERF (two places). |
| L1 | Default/type mismatches between §13.3 and the schema | **Fixed** by the §13.3 rewrite (values are copied from the schema). |
| L2 | `fx` vs `fxl` for money; coarse MatterSim layer; spike (d) milestone | **Fixed**: GAME_PLAN §3.4 now names `fx`/`fxl`; SIM_CONTRACT §1.3 and M0_PERF note the coarse layer is not adopted; spike (d) recorded as done in M0 (§8.2, §19). |
| L3 | Biome palette group names reused with different ramps; two exact duplicates | **Rule added** (BIOMES §5 item 7: local groups are `<biome>.<group>` in the global id table). Promoting `sandstone` and `granite` to the shared palette is M1 Track V (V7). |
| N1 | M0_PERF (a) max column came from the unpinned run | **Fixed** with the pinned maxima. |
| STYLE refs | `dungeon_prison.gd:441-500` out of range; bare `:415` | **Fixed** (`:441-492`, `dungeon_builder.gd:415`). |

### 5.2 Chronicle verifier

| Id | Finding | Resolution |
|---|---|---|
| A | All author claims reproduced; the "8 threads" run never went parallel | Test 1 now runs 8 threads with `--par-min 1`. |
| C1 | `POL_Diplomacy` had no scale knob | **Fixed**: `politics.diplomacy_rate` (a separate knob, because tying peace to war frequency would make warlike worlds also slower to make peace). |
| C2 | §13.3 knob names differed from the code | **Fixed** on the contract side (the code already used the schema's names); `law.harshness` renamed to `politics.law_harshness` in code. |
| C3 | `DEM_Death` and `POL_War` each shared by two systems | **Fixed**: appended `DEM_NotableDeath` and `POL_RevoltResponse`. |
| C4 | Party home province = nearest settlement's province, O(settlements) scan | **Contract amended** as provisional until the Map lands; O(1) Map lookup is M1 Track S (S3). |
| D1 | Reactions on one target in one tick got identical draws | **Fixed**: reactions use `key = reaction seq` (unique). |
| D2 | Dead `f.heir == pid` condition in `kill_person` | **Fixed**. |
| D3 | Empty-province indexing (latent UB) | **Fixed** with guards. |
| D4 | `Knobs::int_range` turned bad text into 0 silently | **Fixed**: keeps the default and reports the key. |
| D5 | Pool `stop_` read outside the lock | **Fixed** (`std::atomic<bool>`). |
| D6 | Settlement caches refreshed only when touched | Disclosed deviation; **M1 Track S (S2)** decides rebuild cadence in the contract. |
| Missing knobs | Six knobs the code reads were not in the schema | **Fixed** (all now in the schema). |
| Regressions | `run_ours.ps1` 239/239, `run_matter.ps1` 226/226 | Re-run after the review edits: still 239/239 and 226/226 (§8). |

The fixes moved the goldens on purpose: contract minor version 2, a 192-knob table and new streams all feed the hash.

## 6. Owner decisions: where each one lives now

| # | Decision | Carried by |
|---|---|---|
| 1 | Build on REALM | builders, kits and palette are the base (STYLE_RULES); credit the friend in-game (M6 UI task) |
| 2 | Camera both | M2 (rig must read in first and third person); `camera.default` knob (live) |
| 3 | Whimsy + dark places, gore setting | `content.gore` off/low/full (live, display-only), `content.dark_places`, `content.dark_events`, `content.gore_decay_days`; 21 dark POIs with gore variants; STYLE_RULES §7 |
| 4 | ~30 real min per day | `time.day_length_min` = 30 (live); 1 tick = 1 game minute |
| 5 | No permadeath by default | `combat.permadeath` off, `combat.defeat_outcomes`, TRV_Defeat |
| 6 | Combat style option | `combat.style` simple / directional (live); directional by M9 |
| 7 | Customisable to massive, dozens of biomes | `world.size` up to custom 64 km (experimental above 8 km); 37 biomes now; M3 ≥ 3, M4 ≥ 6, M8 ≥ 12 |
| 8 | Fire burns towns, visible remediation | SIM_CONTRACT §12; `magic.fire_spread_in_towns`, `sim.fire_response` (organised default), brigade share, firebreaks, `sim.rebuild_rate`, `sim.fire_lethality`; FIRE_* streams all have knobs |
| all | Everything RNG-driven configurable with presets | 97 constants → 70 registry streams → knobs; L1/L10/L11 lint; 6 presets + Custom |

## 7. M1 plan (3–4 weeks, two parallel tracks), adjusted by the numbers

### Track S: Chronicle core + watch

| # | Task | Why / numbers |
|---|---|---|
| S1 | Move `chronicle/` into `gdx/src/chronicle/` as a library + `chronicle_cli`; keep the MinGW and Linux builds and the `make lint` float/unordered ban | contract §17.1; prototype is repo-root |
| S2 | Settle every prototype deviation (README list): accept into the contract or fix (negative pre-epoch ticks, KNOB chunk per decade, notable mortality slot, cache rebuild cadence D6, appended fields) | contract §19 |
| S3 | Map grid (16 m cells) with province ids; Party home province by Map lookup (removes the O(settlements) scan per party per hour) | C4; scaling to 10k settlements |
| S4 | Snapshot save/load through the single serialiser, `--verify-replay`, round-trip test | contract §15, §16.3 |
| S5 | Goldens: 6 presets × seed 1 × 50 years in `tests/goldens/`, CI gate; nightly 1-vs-18-thread and Linux-vs-MinGW | contract §16.3 |
| S6 | **Causal coupling for divergence**: ruler traits feed notable opinion → plots/loyalty; battle morale from commander traits; first Facts/rumours. **New gate:** a one-trait nudge at year 1 changes major events in ≥ 50 % of 20 seeds (today 2 of 8) | §4 of this report; GAME_PLAN M1 demo |
| S7 | Promotion and hashed commoner IDs; catch-up in closed form | contract §5.3, §11; not built yet |
| S8 | 8 goods (from 3) and caravans as Parties; daily economy stays unsliced (re-profile at 400 and 2,000 settlements) | spike (d): 8 µs avg / 0.2 ms worst |
| S9 | Abstract fire (FIRE_Ignite/Spread/Response/Rebuild/Casualty) with remediation Events | owner decision 8; contract §12 |
| S10 | Balance from soak metrics: Daggerfall preset loses ~40 % population; Frontier has no realms so nothing political happens until colonies exist (add colony founding) | chronicle report |
| S11 | Serial-apply throughput: measure command volume per pass; batch same-target commands; target 400 settlements × 100 years < 4 s | 8.0 s today; ~83 M commands |
| S12 | Crude Godot 2D watch view (borders, ticker, speed) over the read-only views | GAME_PLAN M1 |
| S13 | PractRand smoke test (nightly) | contract §4.1 provisional |
| S14 | Generate `knob_ids.h` from `schema.json`; C++ rule evaluator for the 24 validation rules | CONFIG_SCHEMA §14 |

### Track V: Sparse world, same pixels

| # | Task | Why / numbers |
|---|---|---|
| V1 | `VoxelWorld`: 32³ bricks (uniform / paletted / dense), 16-bit global ids, 64³ sections with a 66³ padded mesher copy | GAME_PLAN M1; brick size confirmed by spike (a) |
| V2 | **Native-buffer mesher** (reserved vectors, one commit per surface), bit-identical output to the ported mesher | p95 20.7 → ≈ 4.8 ms measured in the native bench |
| V3 | **Fix the `RegionBuilder` fern race** in the lifted builder (two-pass decide/write or row partitioning), and add a "build twice, hash equal" test to every builder | H4; Invariant 1 |
| V4 | Sky: own-cells bake at load (≈ 0.6 ms), neighbourhood recompute only on change, deferred and time-sliced | p95 87 ms with neighbours |
| V5 | Collision only within the physics ring, bitmask greedy pass (target ≈ 1 ms/section, *estimate* to verify) | greedy collision ≈ 15 ms/section even native |
| V6 | Load the existing region (768 × 704) into `VoxelWorld`; **pixel parity** of all slice views + dungeon vs the fork within floor (the M0 parity item carried here) | M1 exit; the old `VoxelVolume` stays as the oracle |
| V7 | Content lift without change: `CottageBuilder(BuildingPlan)`, `VillagerBuilder(NpcLook)`, `DungeonPlan`; the 10 STYLE_RULES goldens (G-PAL … G-CHUNK); handle the door-bay-2 and 49-voxel gable assumptions; promote the duplicate `sandstone`/`granite` ramps | STYLE_RULES §12; L3 |
| V8 | Builders on worker threads with a prefab cache (no main-thread builds) | cottage 80 ms, dungeon 5.5 s |
| V9 | Chunk-invariance test: a section generated alone, in 3 × 3, or in random load order is byte- and mesh-identical | M1 exit |
| V10 | MatterSim: restore parallel checkerboard brick stepping; per-tick remesh budget | house fire tick 76–95 ms vs 33 ms |
| V11 | E-core mitigation prototype (thread affinity or power-throttling opt-out for main and sim threads), measured on this PC | ≈ 2× slowdown; M3 gate |

### M1 exit (unchanged from GAME_PLAN, plus two gates from M0)
Goldens green; chunk-invariance test; parity captures within floor; **plus** every builder repeatable (V3) and the
divergence gate (S6).

## 8. Regression status

- `config_lint.py`: 0 errors, 2 deliberate warnings. `config_docs.py --check`: up to date.
- Chronicle: `make lint`, `make cxx17`, all tests above.
- `harness\run_ours.ps1`: exact **239 / 239**, exit 0. `harness\run_matter.ps1`: exact **226 / 226**, summary
  differences 0, exit 0 (both run after all review edits, 2026-12-10). The review changed no `gdx/` code.

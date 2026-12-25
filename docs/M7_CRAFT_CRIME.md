# M7 Track 2 — Interactive `simple`-Mode Forging & Cooking, Court Trials, Disguise & Identity Recognition, Crime Organisations & The Fence (`spikes/m7_craft_crime/`)

*Status: verified spike on local branch `m7/crafting-and-crime`. Implements `docs/GAME_PLAN.md` §4.14 & §6 M7 ("Player forging and cooking in `simple` mode (owner playtests the hammer timing); trials, disguise, crime organisations and the fence"), `docs/GAPS.md` (G-17, G-18, G-19, G-55, G-57), `docs/CRAFTING.md`, `docs/MULTIPLAYER_READY.md`, and `docs/SIM_CONTRACT.md`.*

---

## 1. Architecture Overview & Public APIs

The spike is self-contained inside `spikes/m7_craft_crime/` (zero edits outside `spikes/m7_craft_crime/**` and `docs/M7_CRAFT_CRIME.md`). Every system is strictly **`MULTIPLAYER_READY`** (zero player singletons; all active sessions, trial dockets, bounties, disguises, syndicate standings, inventories, and ledgers are keyed by `player_slot: int`) and uses counter-based deterministic SplitMix64 RNG (`CcRng`) on canonical `SIM_CONTRACT.md §4.3` streams (`STREAM_CRF_VARIANCE 0x0E01`, `STREAM_CRF_FEAST 0x0E04`, `STREAM_PPL_WITNESS 0x0508`, `STREAM_POL_JUSTICE 0x0608`, `STREAM_POL_VERDICT 0x060B`, `STREAM_ECO_TRADE 0x0406`).

| Module | File | Public API & Responsibility |
|---|---|---|
| **Data Root** | `core/data_root.gd` (`M7DataRoot`) | Portable `../../data` resolver (`dir()`, `reset()`, `missing_error()`) validating `data/crafting/{materials,processes,cooking,ingredients,cuisines}.json`, `data/combat/weapons.json`, `data/cultures/hearthfolk.json`, and `data/dialogue/deed_surfacing.json`. |
| **Deterministic RNG & Codec** | `core/cc_rng.gd` (`CcRng`) | SplitMix64 counter RNG (`draw_u64`, `draw_float01`, `draw_int_range` overflow-safe over full int64, `draw_bell` NaN/Inf-guarded), canonical sorted-key 64-bit `hash_variant` (exact JSON float/int parity up to `2^53 - 1`), lossless JSON `to_hex64`/`from_hex64`, and strict zero-crash Variant validators (`as_int`, `as_float`, `as_bool`, `as_string`, `is_canonical_slot_key`, `has_non_finite`). |
| **Repo Data Loader** | `core/cc_data.gd` (`CcData`) | Loads real repository data: `53` materials, `49` ingredients, `12` heat sources, `10` quench media, `5` tempers, `19` stations (enforcing Rule C1 `is_station_heat_legal`), `11` cook methods, `14` dish templates, `9` meal/drink buffs, `11` culture cuisines, `31` melee weapons, `5` culture law tables (`hearthfolk`, `fenfolk`, `imperial`, `clanfolk`, `fjordfolk`), and `38` canonical deed judgements. |
| **Interactive `simple` Crafting** | `craft/simple_craft_sim.gd` (`SimpleCraftSim`) | Strictly `player_slot`-keyed interactive forging (`start_forge_session`, `step_forge`, `hammer_strike`, `quench_and_finish`, `evaluate_timing_gauge`, `gauge_pos_at`) and cooking (`start_cook_session`, `add_cook_ingredient`, `step_cook`, `stir_pot`, `pull_dish`, `compute_spoilage`). |
| **Court Trials** | `crime/trial_sim.gd` (`TrialSim`) | M2/M4/M5-compatible crime ingestion (`record_crime`), trial lifecycle (`begin_trial`, `submit_defense`, `resolve_trial`, `get_slot_status`) with 4 magistrate trait axes (`honest`, `cruel`, `greedy`, `lawful`), direct eyewitness (`hops == 0`) vs hearsay (`hops >= 1`) testimony weighting, physical evidence, 6 player defense verbs (`plead_guilty`, `argue_alibi`, `challenge_witness`, `bribe_magistrate`, `invoke_faction_patron`, `demand_ordeal`), and 5 deterministic verdicts (`acquitted`, `fined`, `stocks_pillory`, `gaol_sentence`, `exiled_outlaw`). |
| **Disguise & Recognition** | `crime/disguise_sim.gd` (`DisguiseSim`) | Per-slot disguise & notoriety state (`equip_disguise`, `clear_disguise`, `damage_disguise`, `set_wanted_profile`, `evaluate_recognition`). Evaluates garb faction/culture/role, hood/mask cover, stolen/forged/legit badge & quality, integrity (`0.0..1.0`), proximity, observer rank, eyewitness familiarity, contraband/notoriety, and voice/accent tells against `RECOGNITION_THRESHOLD = 0.55`. |
| **Crime Syndicates & Fence** | `crime/underworld_sim.gd` (`UnderworldSim`) | Models `thieves_guild` (`Nightmarket Cutpurses`) and `smugglers_ring` (`Rivergate Smugglers`), heat crackdown meter & `0.85` lockdown cap, per-slot standing/rank/contracts (`set_standing`, `set_syndicate_heat`, `accept_contract`, `complete_contract`), item ownership (`register_item`), legitimate merchant rejection of hot items (`sell_to_legal_merchant`), Fence pricing & purchase (`quote_fence`, `sell_to_fence`), and Laundering / Reforging Stamp Removal (`start_launder_item`, `collect_laundered_item`). |
| **Authoritative Session** | `core/cc_session.gd` (`CcSession`) | Composes all 4 systems under one multiplayer-ready session (`join_slot`, `leave_slot`, `is_slot_active`, `active_slots`, `slot_hash`, `state_hash`, `save_snapshot`, `save_json`, `load_snapshot`, `load_json`) with lossless `hex64` int64 encoding (`world_seed_hex`, `current_tick_hex`, `item_id_hex`, `craft_key_hex`), embedded 64-bit `state_hash_hex` checksum validation, subsystem seed consistency checks, and deep zero-crash deserialization hardening. |

---

## 2. Four Core Systems Summary

### 2.1 Interactive `simple`-Mode Forging & Cooking (`SimpleCraftSim`)
- **Forging `simple` Mode (Hammer Timing & Heat Window)**:
  - Live billet thermal curve from ambient (`25 °C`) -> hearth heat-up -> optimal work window `[work_c_lo, work_c_hi]` (e.g., `ferrous.steel` `[850..1150 °C]` from `materials.json`) -> anvil cooling -> explicit `reheat` cycles -> quench.
  - Deterministic oscillating hammer timing gauge (`0.00..1.00`, sweet spot centered at `0.50`): strict grade ordering `perfect (1.00) > good (0.82) > graze (0.48) > miss (0.06)`.
  - Quench severity monotonicity directly from `processes.json` (`q.air < q.fat [tallow] < q.oil < q.water < q.brine` on hardness: `1.178 < 1.262 < 1.276 < 1.374 < 1.416`).
  - **Monotonic quality proof**: 5 well-timed strikes inside `[850..1150 °C]` with 1 reheat produce `precision = 0.973`, `quality = 188 (fine)`, `hardness = 1.253`, `light_damage = 22.3`, `durability = 629 hits`, strictly dominating 5 cold/mistimed strikes (`precision = 0.051`, `quality = 103 (common)`, `hardness = 1.067`, `light_damage = 19.7`, `durability = 359 hits`).
- **Cooking `simple` Mode (Pot Heat & Stir/Pull Timing)**:
  - Uses real `data/crafting/ingredients.json`, `cooking.json`, and `cuisines.json` (e.g. Clanfolk `dish.stew` via `cook.boil` with `meat.game`, `root_veg`, `spice.hot`).
  - Pulling early yields `underdone` (`q = 97`, raw toxicity `0.20` preserved, `0` buffs); stirring and pulling in the sweet spot yields `done` (`q = 208 fine`, `nutrition = 0.55`, `buff.fed + buff.warming`, crock spoilage preservation); leaving unstirred on high heat yields `burnt` (`q = 61 crude`, `charred = true`, halved `nutrition = 0.27`, `bitter = 0.51`, `0` buffs).

### 2.2 Court Trials System (`TrialSim`)
- Ingests M2/M4/M5 crime witness records (`deed_kind`, `hops`, `confidence`, `traced`, `bounty_delta`) and validates real culture `law.crime_severity` tables.
- Rejects clean zero-bounty slots with no active charges (`no_active_charges`).
- Weighs direct eyewitnesses (`hops == 0`) heavily over hearsay (`hops >= 1`) alongside physical evidence and magistrate traits (`honest`, `cruel`, `greedy`, `lawful`).
- Supports all 6 player defense verbs (with per-trial duplicate-verb & duplicate-witness-challenge spam guards) and all 5 verdicts (preserving active bounties in unrelated jurisdictions):
  - **Strong `hops == 0` Eyewitness Conviction**: `gaol_sentence` (`score = 94.5`, `14 d` gaol, clears jurisdiction bounty/wanted, `rep delta -25` -> `post_reputation = -15`).
  - **Hearsay Discredited (`hops == 1`) + Faction Patron**: `acquitted` (`score = 2.6`, bounty cleared, `rep delta +5` -> `post_reputation = 15`).
  - **Bribe Honest Judge (`honest +80`)**: backfires with `bribery_charge = true` (`+120 cp` bribery crime, `score = 85.6 -> gaol_sentence`).
  - **Bribe Greedy Judge (`greedy +85`)**: accepted (`120 cp` paid, `score = 0.4 -> acquitted`).
  - **Remaining Verdicts/Verbs**: `plead_guilty + argue_alibi -> fined`, mid theft -> `stocks_pillory`, high-bounty arson -> `exiled_outlaw` (`wanted = true`), `demand_ordeal -> acquitted`.

### 2.3 Disguise & Identity Recognition (`DisguiseSim`)
- Strictly `player_slot`-keyed disguise profile (`garb_faction`, `garb_culture`, `garb_role`, `hood_mask_cover`, `badge_kind`, `badge_quality`, `integrity`, `voice_accent_match`, `soot_or_marks`, `blown`).
- Deterministic recognition check (`RECOGNITION_THRESHOLD = 0.55`):
  - Wanted unmasked Slot 0 vs ordinary guard (`8 m`): `score = 0.718 -> recognized = true` (`no_disguise`).
  - Wanted Slot 0 in clean `town_watch` disguise (`integrity = 0.95`, `hood = 0.55`, stolen badge `0.85`): passes townsfolk (`0.049`) and ordinary guard (`0.042`, `recognized = false`, `blown = false`).
  - Close-up familiar eyewitness (`2 m`, `familiarity = 0.80`): `score = 1.000 -> recognized = true`, `disguise_blown = true`, restores `wanted = true` (`eyewitness_pierced`).
  - Torn disguise (`integrity = 0.18`, guard at `3 m`): `score = 1.000 -> recognized = true`, `disguise_blown = true` (`torn_disguise`).

### 2.4 Crime Organisations & The Fence (`UnderworldSim`)
- Models `thieves_guild` and `smugglers_ring` with heat/crackdown meters (`lockdown_cap = 0.85`), per-slot standing/rank (`Outsider`..`Guildmaster`), and underworld contracts.
- **Legitimate Shopkeeper**: rejects `stolen = true` heirlooms (`stolen_goods_rejected`), retaining item cleanly.
- **The Fence**: buys hot/stolen goods with deterministic payout scaling (`low standing 10 -> 72 cp < high standing 70 -> 94 cp > high heat 0.65 -> 73 cp`; actual sale `92 cp`, advancing to Rank 3 `Shadowbroker`). Refuses transactions under heat lockdown (`0.90 >= 0.85 -> fence_lockdown_high_heat`) or unowned items (`item_not_owned`).
- **Laundering / Reforging Stamp Removal**: deducts fee (`39 cp`) and enforces cooldown (`60` ticks, rejecting early collection with `launder_in_progress`); upon collection clears `stolen = false` and sets `laundered = true` while keeping `original_stolen_from` in `provenance_hidden`, allowing the legal merchant to buy the ring for `153 cp` (`+114 cp` net profit vs `80 cp` direct fence quote).

---

## 3. Running Headless Verification (`--headless --import` Prerequisite)

Because `spikes/m7_craft_crime/` uses global `class_name` scripts, run a one-time headless import to generate `.godot/global_script_class_cache.cfg` before executing tests:

```powershell
$godot = "C:\Users\<user>\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe"
& $godot --headless --import --path spikes/m7_craft_crime
& $godot --headless --path spikes/m7_craft_crime --script res://tests/test_m7_craft_crime.gd
```

### Automated Gate Results (`tests/test_m7_craft_crime.gd`)

Executed **twice** in separate Godot 4.8-beta5 headless processes:
- **Run 1**: **31/31 PASS, 0 FAIL** (`exit 0`, `0` script/engine errors), `M7_CRAFT_CRIME_HASH=5a0b810a0d5b337a`
- **Run 2**: **31/31 PASS, 0 FAIL** (`exit 0`, `0` script/engine errors), `M7_CRAFT_CRIME_HASH=5a0b810a0d5b337a` (**cross-process bit-identical**)
- **`python tools/config_lint.py .`**: **0 errors, 2 warnings** (unchanged baseline, `exit 0`)
- **`python tools/datalint/datalint.py data`**: **0 errors, 0 warnings, 0 info** (`229` files, `exit 0`)
- **`python tools/m4_check/check_m4.py --strict`**: **0 errors** (`3` unchanged baseline warnings, `exit 0`)

| Gate | Checks | Result | Verified Proof & Negative Controls |
|---|---|---|---|
| **DATA** | 1 / 1 | **PASS** | Canonical `data/crafting/*.json` (`53` materials, `49` ingredients, `12` heat sources, `10` quenches, `19` stations, `14` dish templates), `weapons.json` (`31`), `cultures/*.json` (`5`), and `deed_surfacing.json` (`38`) load cleanly. |
| **CC1** | 6 / 6 | **PASS** | Warm/perfect forging (`prec=0.973`, `q=188 fine`, `hard=1.253`, `dmg=22.3`, `dur=629`, `1` reheat) strictly beats cold/miss (`prec=0.051`, `q=103 common`, `hard=1.067`, `dmg=19.7`, `dur=359`); quench hardness `air(1.178) < tallow(1.262) < oil(1.276) < water(1.374) < brine(1.416)`; timing gauge `perfect(1.00) > good(0.82) > graze(0.48) > miss(0.06)`; cooking `underdone(q=97, tox=0.20, 0 buffs)` < `done(q=208, buff.fed+buff.warming)` > `burnt(q=61, bitter=0.51, charred, 0 buffs)`; neg controls & hardening regressions (NaN gauge/spoilage, `-0.5` override, `bellows=false` action, double-quench/pull, tiny-share `0/0` NaN guard, non-inverted cook window) verified cleanly. |
| **CC2** | 6 / 6 | **PASS** | Strong `hops=0` eyewitnesses + evidence convict to `gaol_sentence` (`score=94.5`, `14 d`, bounty cleared); all 5 verdicts (`acquitted`, `fined`, `stocks_pillory`, `gaol_sentence`, `exiled_outlaw`) & all 6 defense verbs verified; discrediting `hops=1` hearsay + patron -> `acquitted` (`score=2.6`); honest judge bribe backfires (`bribery_charge=true -> gaol_sentence`, `85.6`) vs greedy judge bribe accepted (`acquitted`, `0.4`, `120 cp`); neg controls & hardening regressions (zero-crash bad `witness_ids`, zero mutate-on-fail, bounty int64 overflow, verb/challenge spam, double-verdict, cross-jurisdiction bounty preservation) verified cleanly. |
| **CC3** | 6 / 6 | **PASS** | Unmasked wanted Slot 0 spotted (`0.718 >= 0.55`); clean `town_watch` disguise passes townsfolk (`0.049`) & ordinary guard (`0.042`, `blown=false`); close-up eyewitness pierces disguise (`1.000`, `blown=true`, `wanted=true`); torn disguise (`integrity=0.18`) pierced (`1.000`, `blown=true`); neg controls & hardening regressions (bad badge kind, `NaN` integrity, negative slot, zero mutate-on-fail on unjoined slots, notoriety/garb/damage bounds) verified cleanly. |
| **CC4** | 5 / 5 | **PASS** | Legal merchant rejects `stolen=true` heirloom (`stolen_goods_rejected`); Fence payout scales with standing (`72 -> 94 cp`) & heat (`94 -> 73 cp`) and purchases cleanly (`92 cp`, Rank 3); Fence laundering enforces fee (`39 cp`) & cooldown (`60t`), clears `stolen=false` while preserving `provenance_hidden`, enabling legal merchant sale (`153 cp`); neg controls & hardening regressions (heat lockdown `0.90 >= 0.85`, unowned item, zero-crash bad `stolen_tick`, `-500` negative-tick bypass, launder-queue ID collision, double-collect/fence, int64 tick/coin overflow) enforced cleanly. |
| **CC5** | 3 / 3 | **PASS** | Bidirectional 2-player isolation: Slot 0 driving all 4 systems leaves Slot 1 hash `100%` untouched (`811e077a36cdd011`), and Slot 1 driving all 4 systems leaves Slot 0 hash `100%` untouched (`2b93f1915f323183`); departed slot (`leave_slot`) & unknown culture rejection keep Slot 0 untouched; static regex lint across all `core/`, `craft/`, `crime/`, `tools/` GDScript files (`9` files) finds **0 player-singleton hits** and **0 unseeded RNG hits**. |
| **CC6** | 4 / 4 | **PASS** | Full JSON snapshot (`hex64` int64 encoding + embedded 64-bit `state_hash_hex` checksum) round-trips bit-identically (`master=a0c6d7de691e448b`, `slot0=6fdad838b1318b57`, `slot1=918b5d7dfb1279a6`), including mid-session forging & laundering continuation (`5a0b810a0d5b337a == 5a0b810a0d5b337a`); `10/10` malformed/tampered/bad-schema/`NaN`/`Inf`/negative snapshots AND `15/15` resigned corrupt deep `from_dict()` snapshots rejected cleanly with `0` script errors, plus `CcRng` full int64 span / `NaN` / `2e15` JSON parity and large int64 (`> 9e15`) seed + tick round-trip (`7fedcba987654321`) verified. |

---

## 4. Windowed Interactive Capture Verification (`m7_craft_crime_dashboard.png`)

Rendered via windowed Vulkan Forward+:

```powershell
$godot = "C:\Users\<user>\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe"
& $godot --path spikes/m7_craft_crime --fixed-fps 30 --script res://tools/capture_m7_craft_crime.gd
```

- **Output**: `spikes/m7_craft_crime/results/m7_craft_crime_dashboard.png` (`1600 × 900` RGB8 PNG).
- **Visual inspection summary** (verified directly via `read_file`):
  - **Zero overlapping text, zero clipped borders, crisp contrast** across the top banner and all 6 dashboard cards.
  - **Column 1 (Forging & Cooking `simple` Mode)**: Live plotted billet temperature curve showing `[850..1150 °C]` optimal green window, warm+reheat orange curve with 5 gold strike dots & quench drop vs cold blue dashed curve with 5 red strike dots; visual Hammer Timing Gauge with warm strikes clustered inside `PERFECT` vs cold strikes in `MISS`/`GRAZE`; side-by-side live stat comparison (`188 FINE / 629 hits` vs `103 COMMON / 359 hits`) and 5-quench hardness strip; live Cooking Pot Temperature Curve plotting `UNDERDONE`, `DONE SWEET SPOT (STIRRED)`, and `BURNT / CHAR ZONE` plus 3 live outcome cards (`q=97` underdone / `q=208 fine` done with `fed+warming` / `q=61 crude` burnt with `bitter=0.51`).
  - **Column 2 (Court Trials & Disguise Recognition)**: Honest vs Greedy magistrate trait header, 4 live verdict cards (`GAOL_SENTENCE 94.5`, `ACQUITTED 1.3`, Honest Bribe backfire `BRIBERY_CHARGE -> GAOL_SENTENCE 82.6`, Greedy Bribe accepted `ACQUITTED 0.2`), and 5 live horizontal Recognition Meters against the gold `0.55` threshold line (`0.718 SPOTTED`, `0.049 PASSED`, `0.042 PASSED`, `1.000 BLOWN` eyewitness, `1.000 BLOWN` torn).
  - **Column 3 (Crime Syndicates, The Fence & 2-Slot Isolation)**: Live heat meters for `thieves_guild` (`0.24`) and `smugglers_ring` (`0.15`) against the red `0.85` lockdown cap; Hot Heirloom legal rejection + standing/heat scaling (`72 -> 94 -> 73 cp`, sold `92 cp` Rank 3) + live negative control verdicts (`fence_lockdown_high_heat`, `item_not_owned`); Laundering Stamp Removal pipeline (`39 cp` fee, live `launder_in_progress` early-collect guard -> `stolen=false` with `provenance_hidden` retained -> legal shop sale `+153 cp`, net `+114 cp` vs `80 cp` direct fence quote); and the `MULTIPLAYER_READY` Slot 0 / Slot 1 `100% UNTOUCHED` hash parity & save/load verification badge (`201b9853f06f34ad`).

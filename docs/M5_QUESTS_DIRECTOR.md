# M5 Track 5 — All 12 Situation Kinds, 40 Beat Templates & The Situation Density Director (`spikes/m5_quests_director/`)

*Status: verified spike on branch `m5/quests-director`. Covers `GAME_PLAN.md` §4.8 & §6 M5 ("All 12 Situation kinds and about 30 beat templates. The situation density director. ... an owner play-through of 3 generated quests with different resolutions."), `docs/QUESTS.md`, `docs/SIM_CONTRACT.md` v0.4 (§4.3, §6.11, §14.4, §17), and `docs/MULTIPLAYER_READY.md`.*

---

## 1. Architecture & Compliance Invariants

All runtime modules live self-contained inside `spikes/m5_quests_director/` (strict ownership: zero modifications to `chronicle/**`, `data/**`, `game/**`, `gdx/**`, `reference/**`, or other `spikes/*`) and optionally bind read-only to the live `Chronicle` + `ChronicleView` GDExtension DLL via `spikes/m5_quests_director/bin/chronicle.gdextension`:

- **Deterministic Counter-Based RNG (`SIM_CONTRACT.md` §4.3):** `M5QuestRng` (`core/quest_rng.gd`) implements SplitMix64 counter-based draws `draw_u64(world_seed, entity_id, stream, key, n)` keyed to the exact contract `0x0A` QST stream constants:
  - `QST_Detect` (`0x0A01`), `QST_Beat` (`0x0A02`), `QST_Twist` (`0x0A03`), `QST_Director` (`0x0A04`), `QST_Reward` (`0x0A05`), `QST_Moot` (`0x0A06`), `QST_Complication` (`0x0A07`), `QST_Callback` (`0x0A08`).
  - Zero global RNG state; static lint across all `.gd` files in `spikes/m5_quests_director/**` confirms **0** `randi()` / `randf()` / `randi_range()` / `randf_range()` / `randomize()` / `RandomNumberGenerator` hits.
- **Zero Player Singletons (`MULTIPLAYER_READY.md`):** Every player exposure list, quest acceptance, beat progression, resolution reward/reputation ledger, focus settlement, and sequence counter is strictly keyed by `player_slot: int >= 0`. Static lint reports **0** player-singleton hits, and Gate Q4 proves bidirectional Slot 0 ↔ Slot 1 isolation, shared-world co-op transition (`acting -> resolved`, `non-acting subscriber -> moot`), and departed-slot rejection.
- **Display-Only Gore Contract (`SIM_CONTRACT.md` §14.4):** `content.dark_events` (`0.0..3.0`) scales dark-template selection (`0.0` strictly disables all 9 dark templates), whereas `content.gore` (`off`/`low`/`full`) selects display prose columns only and never changes selection, clocks, outcomes, or `sim_pacing_hash()`.

### Module Layout

| File | Class | Responsibility |
|---|---|---|
| `spikes/m5_quests_director/core/data_root.gd` | `M5DataRoot` | Portable `../../data` locator (`quests_dir`, `theme_quests_dir`, `schema_path`, `preset_path`, `missing_error`). |
| `spikes/m5_quests_director/core/quest_rng.gd` | `M5QuestRng` | SplitMix64 counter-based RNG (`0x0A01..0x0A08`), canonical 64-bit sorted-key Variant hasher (`hash_variant`), and JSON-lossless `to_hex64`/`from_hex64`. |
| `spikes/m5_quests_director/core/text_format.gd` | `M5TextFormat` | Deterministic ordinal dates (`12th of Snowend, Year 1`), short dates (`Y2 M01 D07`), sentence capitalization, comma integers, and plural helpers. |
| `spikes/m5_quests_director/quests/m5_quest_catalog.gd` | `M5QuestCatalog` | Loads and validates all 10 `data/quests/*.json` registries (`situation_kinds`, `story_templates`, `dark_templates`, `quest_kinds_m4`, `clocks`, `approaches`, `consequences`, `job_sources`, `predicates`, `director`), quest/tone knobs from `data/config/schema.json`, and all 4 `data/themes/fantasy/quests/*.json` theme packs. Provides complete M5 diegetic specs for all 12 core v1 kinds (+ `fire` & `opportunity`), zero-leak beat/complication fallbacks, `render_text()`, `find_unresolved_tokens()`, `find_dev_doc_leaks()`, and `validate_quest_surface()`. |
| `spikes/m5_quests_director/quests/m5_beat_engine.gd` | `M5BeatEngine` | Multi-beat, multi-resolution quest state machine materializing all 12 core kinds (+2 ext) and all 40 beat templates (31 story + 9 dark), visible clock ladders (`standard`, `hostage`, `slow_burn`, `recurring`), complications, 3+ distinct resolution branches (`diplomatic`, `violent`, `dark`, `lawful`) + organic `moot`, deterministic `branch_hash`, terminal-state immutability, and strict `to_dict()`/`from_dict()`. |
| `spikes/m5_quests_director/quests/density_director.gd` | `SituationDensityDirector` | Situation Density Director & 5-settlement valley coordinator enforcing valley/per-settlement concurrent caps, per-kind & per-(settlement, kind) cooldowns, 30-day template anti-repetition, variety diversity weights, dynamic Chronicle world-stress response (famine/war/lair overflow/unrest), `QST_Director` quiet-period nudges, per-slot multiplayer tracking, live read-only Chronicle sync (`sync_valley_from_chronicle`), and checksummed `save_json()`/`load_json()`. |
| `spikes/m5_quests_director/tests/test_m5_quests_director.gd` | `SceneTree` | Headless automated gate suite (Gates Q1–Q5 + negative controls + adversarial hardening + static lints), outputting `results/m5_quests_director_gates.json`. |
| `spikes/m5_quests_director/tools/capture_m5_director.gd` | `SceneTree` | Windowed `1600×900` native-`SubViewport` UI capture rendering `results/m5_director_and_resolutions.png`. |

---

## 2. All 12 Core v1 Situation Kinds & 40 Beat Templates

`M5QuestCatalog` loads all **14** Situation entries in `data/quests/situation_kinds.json` (**12 Core v1 Situation kinds**, `core_index 0..11`, plus contract-owned `fire` #12 and requested `opportunity` #13) and all **40 beat templates** (**31** in `story_templates.json` + **9** in `dark_templates.json`, totaling **126 beats**):

| # | Situation Kind | M5 Quest Kind | Clock Ladder | Story Tpls | Dark Tpls | Complications | 120-Day Valley Spawns |
|---|---|---|---|---:|---:|---:|---:|
| 01 | `shortage` *(M4)* | `relieve_shortage` | `standard` | 9 | 2 | 3 | 5 |
| 02 | `feud` *(M4)* | `end_feud` | `recurring` | 10 | 2 | 3 | 6 |
| 03 | `threat` *(M4)* | `clear_threat` | `recurring` | 15 | 4 | 3 | 6 |
| 04 | `debt` *(M4)* | `settle_debt` | `standard` | 10 | 2 | 3 | 2 |
| 05 | `missing_person` *(M4)* | `find_missing` | `standard` | 10 | 5 | 3 | 6 |
| 06 | **`succession`** *(M5)* | `shape_succession` | `slow_burn` | 4 | 1 | 3 | 4 |
| 07 | **`plot_forming`** *(M5)* | `unmask_plot` | `slow_burn` | 3 | 2 | 2 | 4 |
| 08 | `caravan_missing` *(M4)* | `recover_caravan` | `standard` | 11 | 0 | 3 | 5 |
| 09 | **`ambition_blocked`** *(M5)* | `break_deadlock` | `slow_burn` | 3 | 0 | 2 | 3 |
| 10 | **`heresy`** *(M5)* | `answer_heresy` | `slow_burn` | 1 | 7 | 3 | 3 |
| 11 | **`siege`** *(M5)* | `break_siege` | `standard` | 2 | 0 | 2 | 5 |
| 12 | **`lost_item`** *(M5)* | `recover_heirloom` | `standard` | 10 | 3 | 2 | 4 |
| *13* | *`fire` (contract-owned)* | *`fight_fire`* | *`hostage`* | *3* | *1* | *3* | *(contract ext)* |
| *14* | *`opportunity` (requested)* | *`seize_opportunity`* | *`slow_burn`* | *4* | *0* | *0* | *(ext lure)* |

- **31 Story Templates:** `ambition_ladder`, `bargain_night_vanishing`, `contest`, `contest_champion`, `cursed_item`, `doesnt_want_found`, `double_hire`, `false_accusation`, `hidden_culprit`, `inside_man`, `love_across_lines`, `lying_giver`, `misrule_crime_wave`, `named_beast_bounty`, `old_debt_old_wound`, `relic_chain`, `rival_adventurer`, `siege_supply`, `sympathetic_target`, `the_bigger_fish`, `the_informant`, `the_last_heir`, `the_price_of_mercy`, `the_proud_refuse`, `third_party_opposes`, `ticking_hostage`, `too_late_already`, `trap_reward`, `treasure_rumour`, `weather_turns`, `wrong_monster`.
- **9 Dark Templates:** `battlefield_scavengers`, `body_snatcher`, `dawn_execution`, `gibbet_debt`, `grave_robbers`, `plague_house`, `scapegoat`, `the_quiet_cult`, `witch_hunt` (all 9 vary display prose across `content.gore = off / low / full`; `witch_hunt` is excluded from random `QST_Beat` frame draws per `QUESTS.md` §8 rule 7 and invoked only via explicit `MAG_WitchHunt` / forced template ID).

---

## 3. Situation Density Director Rules & 120-Day Pacing Metrics

`SituationDensityDirector` reads `data/quests/director.json` (6 nudges: `ripen_ambition`, `route_party`, `advance_injector`, `surface_dormant`, `lair_stir`, `dark_event`; arrival 2h / steady 6h cadence; daily nudge cap) and schema knobs (`quests.density`, `quests.director_strength`, `quests.twist_rate`, `quests.clock_speed`, `quests.moot_enabled`, `quests.complication_rate`, `content.dark_events`, `content.gore`):

| Metric (120-Day 5-Settlement Valley: Calm D1–60 + Crisis D61–120) | Director Paced (`director_bypass=false`) | Bypass Negative Control (`director_bypass=true`) |
|---|---:|---:|
| Valley Concurrent Cap | **6** | 6 *(bypassed)* |
| **Max Active Concurrent Situations** | **6 / 6** *(0 cap violations)* | **31** *(145 cap violations)* |
| **Max Active Per Settlement** | **2 / 2** | Exceeded |
| **Cooldown Violations** | **0** | **54** |
| **Calm Avg -> Crisis Avg Active** | **4.88 -> 5.83** *(responsive, `<= 6`)* | Unbounded spike |
| **Distinct Core Kinds Seen** | **12 / 12** *(53 total spawns)* | Unpaced |
| **Shannon Variety Entropy** | **3.52 bits (98.3% of max)**, max kind share **11.3%** | — |
| **Dark Tone Knob (`content.dark_events`)** | `0.0 -> 0 dark (0.0%)` · `1.0 -> 18 (34.0%)` · `2.0 -> 20 (37.0%)` | — |
| **SIM_CONTRACT §14.4 Gore Invariance (`off` vs `full`)** | Bit-identical `sim_pacing_hash = e9def0ca6124a940` | — |
| **Quiet-Period Nudges (`QST_Director`, 40 quiet days)** | **6** deterministic nudges (`lair_stir: 2`, `route_party: 2`, `surface_dormant: 2`) | — |

---

## 4. Owner Playthrough Proof — 3+ Generated Quests With Different Resolutions

| Playthrough | Kind / Location | Frame + Twist | Triggered Complication | Resolution Branch & Deed | Outcome Delta | Deterministic `branch_hash` |
|---|---|---|---|---|---|---|
| **1. Diplomatic** | `succession` (*Who Wears the Seal*, @ Draidor) | `the_last_heir` + `third_party_opposes` | *Banners Before the Gate* (`siege`) | `broker_accord` (`Mediate`) | `+95 Coin`, `+0.70 Fame`, `+24 Rep` | `fd805309…` |
| **2. Violent** | `siege` (*Rations Behind the Wall*, @ Belorgard) | `siege_supply` + `inside_man` | *Treachery at the Postern* (`plot_forming`) | `lead_dawn_sally` (`Kill`) | `+150 Coin`, `+0.90 Fame`, `+28 Rep` | `ba04fb52…` |
| **3. Dark / Deceptive** | `plot_forming` (*Knives Beneath Wilarwyn*, @ Wilarwyn) | `the_quiet_cult` `[DARK]` + `the_informant` | *Sudden Vacancy* (`succession`) | `join_plot_dark` (`Betray`) | `+220 Coin`, `+0.60 Infamy`, `-26 Rep` | `03f3f944…` |
| **4. Organic MOOT** | `lost_item` (*The Missing Keepsake*, @ Uliias) | `relic_chain` + `cursed_item` | *(watch resolved first)* | `moot` (`SituationClosed`, `player_linked=false`) | `0 Coin`, clean non-self cause | `090a218a…` |

Gate Q2 additionally proves **same-seed branching divergence**: taking the exact same `succession` quest on seed `77` and resolving it down `broker_accord`, `press_claim_steel`, or `forge_codicil_dark` produces 3 distinct `branch_hash`es, distinct chronicle lines, distinct rewards, and opposite fame/infamy/reputation deltas, with strict terminal-state immutability once closed.

---

## 5. Automated Verification Gates & Commands

**Fresh Checkout Prerequisite:** On a fresh checkout without `spikes/m5_quests_director/.godot/`, run `--headless --import` once so Godot registers `bin/chronicle.gdextension`:

```powershell
C:\Users\<user>\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path spikes/m5_quests_director --import
C:\Users\<user>\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path spikes/m5_quests_director --script res://tests/test_m5_quests_director.gd
```

Executed **twice** in separate fresh Godot 4.8-beta5 headless processes:
- **Run 1**: **26/26 PASS** (`exit 0`, `SUITE_HASH=ef75ffad622e3dfc`, `results/m5_quests_director_gates.json` SHA-256 `9412CCD82708575978BE2CE2BFCE40F8D8EA12BE5525A6CAED6B00CC0B1D4FC4`)
- **Run 2**: **26/26 PASS** (`exit 0`, `SUITE_HASH=ef75ffad622e3dfc`, byte-identical SHA-256)
- **`python tools/config_lint.py .`**: **0 errors, 2 warnings** (unchanged baseline, `exit 0`)
- **`python tools/datalint/datalint.py data`**: **229 files; 0 errors, 0 warnings, 0 info** (`exit 0`)
- **`python tools/m4_check/check_m4.py --strict`**: **0 errors** (`3 warnings, 8 info`, unchanged baseline, `exit 0`)

| Gate | Checks | Result | Verified Proof & Negative Controls |
|---|---:|---|---|
| **Q1** | 5 / 5 | **PASS** | All 12 core v1 Situation kinds (+2 ext = 14) & all 40 beat templates (31 story + 9 dark, 126 beats) validated; **70/70** kind×seed + **600/600** template×gore×seed materializations pass with `0` token leaks, `0` dev-doc leaks & `0` grammar/article leaks (`9/9` dark templates vary gore copy); live Chronicle DLL bridge verified (`old_empire` Y2, `H=0xab9e9813fb2f374d`); negative controls catch synthetic `#tok#`/`{tok}`/`$slot` leaks, 5 dev-doc leaks, 7 grammar/double-article leaks, and unknown kinds. |
| **Q2** | 4 / 4 | **PASS** | 4 distinct M5 generated quests played end-to-end (diplomatic, violent, dark, organic moot) with complications & 4 unique branch hashes; same-seed 3-way branch divergence verified; 0 surface leaks; terminal-state immutability blocks re-resolve/advance/moot. |
| **Q3** | 6 / 6 | **PASS** | 120-day 5-settlement valley pacing holds `max_concurrent=6/6`, `max_per_settlement=2/2`, `0` cap violations, `0` cooldown violations; crisis surge responsive (`4.88 -> 5.83`); `12/12` core kinds active with `3.52 bits (98.3%)` entropy & `11.3%` max share; dark tone knob `0.0 -> 0` vs `2.0 -> 20`; gore `off == full` `sim_pacing_hash` exact; quiet nudges on `QST_Director`; negative control `director_bypass=true` caught (`peak 31 > 6`, `145` cap & `54` cooldown violations). |
| **Q4** | 6 / 6 | **PASS** | Forward & reverse Slot 0 ↔ Slot 1 isolation exact (`9aaf1cf15f52b025`, `b4d629f847c037ad`); shared-world resolution credits acting Slot 0 and transitions subscriber Slot 1 cleanly to `moot`; departed Slot 1 rejected; static lint reports **0** player-singleton hits & **0** unseeded RNG hits across `spikes/m5_quests_director/**`. |
| **Q5** | 5 / 5 | **PASS** | Mid-run JSON save/load reproduces bit-identical `state_hash` (`78b5b80a3200cf3a`), `sim_pacing_hash`, `slot_hash(0)` (`ba785d265065d144`), `slot_hash(1)` (`b2f76a7f62e6cdde`), and `+15d` forward parity (`7dd4695b48382a6c`); lossless signed int64 (`> 9e15` & negative) hex64 JSON round-trip verified across `world_seed`, `next_situation_id`, and huge `player_slot`; atomic `configure()`/`set_world_stress()`, strict numeric typing, negative/unknown spawn rejection (0 ID leak), 0-settlements sim & `NaN`/`Inf` RNG safety verified; 13 baseline + 11 crafted valid-checksum `from_dict()` schema/type/range attacks rejected cleanly with `0` crashes and `0` state mutation. |

---

## 6. Windowed UI Capture Verification (`1600×900`)

Rendered via:
```powershell
C:\Users\<user>\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path spikes/m5_quests_director --fixed-fps 30 --script res://tools/capture_m5_director.gd
```

- **Output:** `spikes/m5_quests_director/results/m5_director_and_resolutions.png` (`1600 × 900` RGB8 PNG).
- **Visual inspection notes:** Verified directly via image read across all panels — crisp dark-slate high-contrast layout with zero text clipping, zero ellipses, zero element overlap, and 100% live-computed telemetry badges/tiles (zero hardcoded counts). Displays all 12 core v1 Situation kinds (+2 extended kinds #13–#14) with ladder pills, Story/Dark template counts, and color-matched 120-day valley spawn share bars (Gold = 6 new M5 core kinds, Green = 6 M4 core kinds); live Director invariant, tone-scaling & gore-invariance telemetry cards + live `MULTIPLAYER_READY` isolation bar; the 120-day Calm vs Crisis pacing chart cleanly contrasting Director-paced active count (`<= 6`) against the dashed gold `HARD VALLEY CAP = 6` pill and crimson Uncapped Bypass Control spiking to `31` (`145` cap violations); and all 3 multi-resolution playthrough cards (`DIPLOMATIC / MEDIATED`, `VIOLENT / COMBAT`, `DARK / DECEPTIVE`) plus the 4th `ORGANIC MOOT` footer bar.

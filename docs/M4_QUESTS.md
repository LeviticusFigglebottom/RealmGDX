# M4 Quests, Chronicle Book, Dev Worldline Viewer & Save/Load Proof

Implementation summary, architecture, interfaces, automated gate results (Q1–Q6 with negative controls), Worldline divergence measurements, Save/Load delta verification, and UI capture verification for `spikes/m4_quests/` connected directly to the live M4 `Chronicle` + `ChronicleView` GDExtension DLL (`8a5c558`, `SIM_CONTRACT.md` v0.4).

---

## 1. Architecture & Compliance Invariants

All runtime modules live inside `spikes/m4_quests/` and bind directly to `spikes/m4_quests/bin/chronicle.windows.template_debug.x86_64.dll` via `spikes/m4_quests/bin/chronicle.gdextension`:

- **Strict Read/Write Boundary (`SIM_CONTRACT.md` §17):** GDScript never mutates Chronicle directly. All world queries read exclusively via `chronicle.view()` (`ChronicleView`, verified seed-free) and read-only `Chronicle` getters (`get_settlements`, `get_notables`, `get_realms`, `events_since`, `players`, `state_hash`). All player deeds and actions enter through `chronicle.submit_deed(...)` / `chronicle.submit(...)` keyed by `player_slot: int` with monotonic per-slot `bubble_seq` / `client_seq`.
- **Zero Player Singletons (`MULTIPLAYER_READY.md`):** Every quest log entry, pinned quest, discovered rumor, Chronicle Book bookmark, deed submission, and sequence counter is strictly keyed by `player_slot: int` (`0`, `1`, ...). Static lint across all scripts in `spikes/m4_quests/` reports `0` singleton violations, and Gate Q4 proves bidirectional 2-player slot isolation (`slot0` ↔ `slot1`).
- **Determinism:** Zero unseeded `randi()` / `randf()` / `randi_range()` / `randf_range()` / `randomize()` calls anywhere in `spikes/m4_quests/` (static lint reports `0` violations). Template selection, complication triggering, and surface-form draws use `RandomNumberGenerator` seeded deterministically via `QuestDirector.make_rng(world_seed, situation_id, beat_idx, salt)`.

---

## 2. Module Layout & Interfaces

| File | Class | Responsibility |
|---|---|---|
| `spikes/m4_quests/core/data_root.gd` | `DataRoot` | Portable `../../data` locator (`schema_path`, `preset_path`, `quests_dir`, `theme_quests_dir`, `missing_error`). |
| `spikes/m4_quests/quests/quest_data.gd` | `QuestData` | Loads and validates `quest_kinds_m4.json`, `situation_kinds.json`, `story_templates.json`, `dark_templates.json`, `clocks.json`, `approaches.json`, `consequences.json`, `text_kinds.json`, `nouns.json`, `text_templates.json`, and `text_consequences.json`. Provides token-safe `render_text()` and `validate_quest_surface()` (catches `#token#`, `{token}`, and `$slot` leaks). |
| `spikes/m4_quests/quests/quest_director.gd` | `QuestDirector` | Watches live `ChronicleView.get_active_situations()` and `get_all_situations()`. Materializes all 6 M4 quest kinds with deterministic beat templates, visible clocks (`ticks_remaining`, `days_remaining`, `urgency_tier`: `calm`/`pressing`/`critical`/`expired`, `clock_kind`: `standard`/`recurring`), midpoint/stress complications, organic `MOOT` synchronization with exact `view.why()` causes, and a per-slot Deed Resolution Bridge (`DEED_DELIVER_GOODS`, `DEED_BURN_BUILDING`, `DEED_RAID_CARAVAN`, `DEED_ESCORT_CARAVAN`, `DEED_KILL_BANDIT_CAPTAIN`, `DEED_MEDIATE_FEUD`, `DEED_SETTLE_DEBT`, `DEED_RESCUE_MISSING`). |
| `spikes/m4_quests/quests/player_quest_log.gd` | `PlayerQuestLog` | Strictly per-slot (`player_slot: int`) quest acceptance, active/completed/failed/moot lifecycle, pinned quest, discovered rumors, Chronicle Book bookmarks, per-slot SHA-256 hashes, and 64-bit-ID-safe JSON serialization (`to_dict` / `from_dict`). |
| `spikes/m4_quests/ui/chronicle_book.gd` | `ChronicleBook` | Parchment-styled In-Inn Chronicle Book reader (`Control`) + static read-only data model (`build_book_data`, `export_plain_text_from_data`). Four chapters: *I. Valley Annals* (dated events, `[WORLDLINE DEED]` badges, `why()` causal chains), *II. Local Ledger* (live 8-good price board + active caravans), *III. Deeds & Rumors* (open/resolved/moot situations + Worldline highlights + slot rumors), *IV. Notable Fates* (notables with dominant 8-axis trait summaries). Supports chapter switching, pagination, and per-slot bookmarks. |
| `spikes/m4_quests/ui/worldline_view.gd` | `WorldlineView` | Dev Worldline Divergence Viewer (`Control` + `run_scenario`). Clones two independent `Chronicle` instances from the exact same saved binary baseline snapshot (Control vs Player Deed), fast-forwards identically, and computes 8-good local & valley price deltas, semantic Situation diffs, `worldline(ev) == true` causal chains (`why()` / `why_events()`), caravan & settlement diffs, Chronicle Book Annals diff, and state-hash divergence. |
| `spikes/m4_quests/core/valley_save.gd` | `ValleySave` | Combined M4 Valley Save/Load bundle (`<base>.rlmsav` Chronicle binary + `<base>.meta.json` checksummed envelope with per-slot `PlayerQuestLog`, `QuestDirector`, delta context, and direct `RLMSAVE` v2 / contract `0.4` binary header & chunk inspector). Verifies both bundle SHA-256 and Chronicle binary SHA-256 before loading. |
| `spikes/m4_quests/tests/test_m4_quests.gd` | `SceneTree` | Headless automated gate suite (Q1–Q6 + negative controls + static lints), outputting `spikes/m4_quests/results/quests_gates.json`. |
| `spikes/m4_quests/tools/capture_quests_ui.gd` | `SceneTree` | Windowed `1600×900` native-`SubViewport` UI capture driver rendering `chronicle_book_and_quests.png` and `worldline_divergence.png`. |

---

## 3. Worldline Divergence Proof Numbers (M4 §6 Premise Proof)

All runs execute live against the M4 `Chronicle` GDExtension DLL on `old_empire` (seed `1`), branching Control and Player from identical binary `RLMSAVE` baseline snapshots:

| Scenario (`deed`) | Jump-In & Focus | Price / World Impact | Situation & Causal Chain | State Hash Divergence | Chronicle Book |
|---|---|---|---|---|---|
| **`burn_granary`** (`DEED_BURN_BUILDING`, 90% grain) | `y2`, `Draidor` (`s1`), `+5d` | Grain **`0.25 → 3.79`** (**`+1,418.2%`**, `GLUT → SCARCE`, stock `78,326 → 1,588`); Cloth `1.29 → 1.40` (`+8.8%`); FoodSec `100% → 21%`, Unrest `6% → 22%` | `shortage` opened (`NONE → OPEN`, `7d` clock), `4` Worldline events, `why()` depth **`3`** (`SituationOpened ← BuildingBurned ← Deed`) | `0x67c0847d279c2a5b ≠ 0x3f3e5795537b3227` | **DISTINCT** |
| **`deliver_grain`** (`DEED_DELIVER_GOODS`, 4,000 grain) | `y8`, `Wilarwyn` (organic shortage), `+3d` | Grain **`4.08 → 2.12`** (**`-48.1%`**) | Organic `shortage` resolved (`OPEN → RESOLVED`), `2` Worldline events, `why()` depth **`2`** (`SituationClosed ← Deed`) | `0x85ae13ddd6bf9e80 ≠ 0x389a7827a1ce8e10` | **DISTINCT** |
| **`raid_caravan`** (`DEED_RAID_CARAVAN`, outbound trade caravan) | `y2`, `Beloias`, `+5d` | Max price delta **`+0.57`** (**`+108.5%`**), `5` caravan diffs (30d rebuild cooldown & reroute ripples) | `caravan_missing` opened (`player_linked=true`), `4` Worldline events, `why()` depth **`3`** (`SituationOpened ← CaravanLost ← Deed`) | `0x259d08b199af3879 ≠ 0xb5bce9b6f813aa5d` | **DISTINCT** |
| **`kill_bandit_captain`** (`DEED_KILL_BANDIT_CAPTAIN`) | `y8`, `Belorgard` (`s4`, organic threat), `+3d` | Safety restored & raiders cleared in `Belorgard` | Organic `threat` resolved (`OPEN → RESOLVED`), `3` Worldline events, `why()` depth **`3`** (`SituationClosed ← SiteCleared ← Deed`) | `0xc6b2ff26b70a9d07 ≠ 0x1e477281b301da77` | **DISTINCT** |
| **Negative Control (`none`)** | `y2`, `Draidor` (`s1`), `+5d` | **`0.00`** price delta across all 8 goods | `0` situation diffs, `0` Worldline events | **`0x67c0847d279c2a5b == 0x67c0847d279c2a5b`** | **IDENTICAL** |

---

## 4. Verification Gate Summary

Commands executed on `m4/quests-and-worldline`:

1. `python tools/datalint/datalint.py data` → **PASS** (`229 files; 0 errors, 7 warnings, 0 info`)
2. `python tools/m4_check/check_m4.py --strict` → **PASS** (`0 errors, 3 warnings, 8 info`; all 6 M4 quest kinds & 50/50 quest stream contract checks pass)
3. `Godot_v4.8-beta5_win64_console.exe --headless --path spikes/m4_quests --script res://tests/test_m4_quests.gd` → **PASS (`25/25`, exit `0`, 0 warnings, 0 leaked RIDs/objects)**

| Gate | Checks | Key Verified Proof & Negative Controls |
|---|---|---|
| **Q1** Data & Surface Forms | **4/4 PASS** | All 6 M4 quest kinds (`31` story templates, `9` dark templates, `4` clock ladders) load, validate, and materialize cleanly with non-empty localized `giver` + `ambient` surface forms and `0` unresolved token leaks. Negative control catches 3 unresolved `{token}` / `#token#` / `$slot` leaks and missing quest kind. |
| **Q2** Live Chronicle DLL & Organic MOOT | **6/6 PASS** | `Chronicle` + seed-free `ChronicleView` registered; `old_empire` seed 1 y0 hash matches M4 golden `0xf7f325546020968b`; y8 active Situations materialize with both `standard` and `recurring` visible clocks counting down + complication triggers; organic `MOOT` (`q_720575940379280302`, `find_missing @ Uliias`, `y8+4d`) closes cleanly with `view.why()` cause while Slot 1 remains untouched. Negative control (`moot_sync_enabled=false`) leaves 4 stale active quests caught by `find_stale_active_quests()`. |
| **Q3** Worldline Divergence | **5/5 PASS** | All 4 live M4 deeds (`burn_granary`, `deliver_grain`, `raid_caravan`, `kill_bandit_captain`) diverge state hashes, move prices/situations, emit `worldline(ev)==true` multi-hop `why()` chains, and alter Chronicle Book text. Negative control (Control vs Control) proves `0` divergence. |
| **Q4** 2-Player Isolation & Static Lint | **5/5 PASS** | 2 live `PlayerSlot`s joined (`72057594037928218`, `72057594037928219`); forward and reverse Slot 0 ↔ Slot 1 quest log & Chronicle Book bookmark isolation verified by SHA-256; `0` player-singleton lint hits; `0` unseeded RNG lint hits across all scripts in `spikes/m4_quests/`. |
| **Q5** Save/Load with Deltas | **4/4 PASS** | `ValleySave` writes valid `RLMSAVE` v2 contract `0.4` (`17` chunks, `ANML` v1 = `178` rows × `76` B/row, `PRTY` v2, `SITU` v3, `PSLT`). Reload reproduces bit-identical `state_hash` (`0x23ab2aada9fa6cd0`), exact 8-good prices, situations, `worldline()` flags, 2-slot quest logs, Chronicle Book text, and `+3d` forward parity (`0xe16546a5adc97096`). Independent negative controls reject tampered metadata (`bundle_sha256`), tampered binary snapshot (`chronicle_sha256`), and missing path. |
| **Q6** End-to-End Determinism | **1/1 PASS** | Two full runs from scratch produce byte-identical quest IDs/templates/text, Chronicle Book plain-text (`7,501` chars), Worldline diff JSON, and `state_hash` (`0xb0bdb5d0a10dd2da`). |

---

## 5. Windowed UI Capture Verification (`1600×900`)

Rendered via `Godot_v4.8-beta5_win64_console.exe --path spikes/m4_quests --fixed-fps 30 --script res://tools/capture_quests_ui.gd` using a native `1600×900` `SubViewport` (Vulkan Forward+) and visually inspected:

- **`spikes/m4_quests/results/chronicle_book_and_quests.png` (`1600×900`):**
  - Left: Parchment-styled **Chronicle of Belorgard — Inn Ledger** (`the Empire of Zanilstead`, `y 8 m01`, Pop 68, FoodSec 24%, Unrest 41%, `Reader: Slot 0`) with 4 chapter tabs, 5 real dated Belorgard annals (including `[WORLDLINE DEED]` entries with 2-hop `why()` cause lines and an organic `feud moot` reconciliation), and Folio pagination footer.
  - Right: Live **Belorgard Market Board** (all 8 real Chronicle goods with prices & color-coded bands), **Quest Board & Journal (Slot 0)** with slot isolation badges (`SLOT 0: 5 TRACKED`, `SLOT 1: 0 (ISOLATED)`), an **ACTIVE** critical-urgency `relieve_shortage` card with filled red clock progress bar (`1d / 1440 ticks left`) and triggered `Lying Giver (Threat)` complication callout, a **RESOLVED [WORLDLINE]** card for Belorgard's cleared threat, and an organic **MOOT (RESOLVED WITHOUT PLAYER)** card (`Torches on the Hill — Halorford`) displaying its exact `view.why()` Chronicle cause.
- **`spikes/m4_quests/results/worldline_divergence.png` (`1600×900`):**
  - Side-by-side Dev Worldline viewer for `burn_granary` (`Draidor`, `old_empire` seed 1, `y 2 m01 +5d`): header with `[DIVERGED]` badge and distinct Control vs Player state hashes (`0x67c0847d279c2a5b ≠ 0x3f3e5795537b3227`), full 8-good local price delta table (`Grain 0.25 → 3.79, +1418.2%, GLUT → SCARCE`) with peak shock bar comparison (`Stock 78,326 → 1,588`), semantic Situation/Settlement/Caravan impact panel (`[WORLDLINE] [OPENED_IN_PLAYER] Shortage @ Draidor: NONE → OPEN`), bottom-left 3-hop causal `why()` trees (`Event #309` & `Event #308`), and bottom-right side-by-side Control vs Player Chronicle Book Annals diff.
- Zero text clipping, zero overlapping elements, high contrast across both light parchment and dark dev-inspector palettes, and 100% live Chronicle data.

# M7 Track 1 — Progression, Reputation, Companions & Property Ownership (`spikes/m7_progression/`)

*Branch: `m7/progression-companions` | Spike: `spikes/m7_progression/` | Contract: `docs/GAME_PLAN.md` (§4.6, §4.9, §6 M7), `docs/MULTIPLAYER_READY.md`, `docs/SIM_CONTRACT.md` v0.4, `docs/COTTAGE_GRAMMAR.md`*

---

## 1. Architecture & Public APIs

All four M7 Track 1 systems live self-contained inside `spikes/m7_progression/` with zero edits outside `spikes/m7_progression/**` and `docs/M7_PROGRESSION.md`. Every module is strictly **`player_slot`-keyed** (`MULTIPLAYER_READY.md`: zero player singletons), uses deterministic counter-based SplitMix64 RNG (`core/progression_rng.gd`: zero unseeded global RNG), and reads canonical REALM design data via `core/data_root.gd`.

### 1.1 Use-Based Skills & Perks Engine (`progression/weapon_skills.gd` — `M7WeaponSkills`)
- **Data Sources**: Reads `data/combat/families.json`, `data/combat/weapons.json` (`41` real weapons across melee, ranged, and thrown), `data/combat/perks.json` (`24` milestone perks at levels `25 / 50 / 75 / 100`), `data/themes/fantasy/combat/styles.json` (fantasy perk display names), and `data/config/schema.json` (`player.skill_rate`, `player.perk_pace`).
- **All 6 Canonical Weapon Skill Families (`SIM_CONTRACT.md §14.2`)**: `blade`, `short`, `heavy` (`blunt` sub-family maps to `heavy`), `polearm`, `ranged` (`thrown` sub-family maps to `ranged`), `unarmed`.
- **Anti-Cheese Diminishing Returns**: Training dummies / zero-risk targets (`target_kind = "training_dummy" | "zero_risk"`, `risk_factor = 0`) decay monotonically per consecutive hit (`1 / (1 + 0.55 * n)`) and stop at `DUMMY_XP_CAP = 180` / `DUMMY_MAX_LEVEL = 15`, guaranteeing zero perks can be cheesed without live combat risk.
- **Public API**:
  - `load_data() -> Dictionary`, `configure(opts) -> Dictionary`
  - `register_slot(player_slot)`, `unregister_slot(player_slot)`, `has_slot(player_slot)`, `active_slots()`
  - `record_combat_use(player_slot, weapon_or_family, action, opts := {}) -> Dictionary`
  - `get_skill(player_slot, weapon_or_family) -> Dictionary`, `get_all_skills(player_slot) -> Dictionary`
  - `has_perk(player_slot, perk_id) -> bool`, `invoke_perk_verb(player_slot, perk_id) -> Dictionary`
  - `get_combat_modifiers(player_slot, weapon_or_family) -> Dictionary` (real mechanical modifiers: `stamina_cost_mult`, `poise_break_mult`, `riposte_window_s`, `armour_pierce`, `draw_speed_mult`, `reach_m`, `unlocked_verbs`)
  - `slot_hash(player_slot)`, `state_hash()`, `to_dict(include_checksum)`, `from_dict(snap, require_checksum)`

### 1.2 Reputation Ledger, Faction Rank Verbs & Council Votes (`progression/faction_ledger.gd` — `M7FactionLedger`)
- **Three-Level Ledger**: Tracks per-slot reputation for both factions (`iron_crown`, `hearth_watch`, `free_guild`, `red_lanterns`) and settlements (`Draidor #1001`, `Belorgard #1002`, `Wilarwyn #1003`) with **separate `fame`, `infamy`, `trust`, and `standing` axes**.
- **Canonical Deed Morality & Spillover**: Scores deeds using `data/dialogue/deed_surfacing.json` (`judgement.deeds`) weighted by each faction's 8-axis ethos (`SIM_CONTRACT §7.1`), propagating deterministic cross-faction rivalry spillover (`-45%`) and ally spillover (`+25%`).
- **6-Tier Rank Ladder & Gated Verbs**: `outsider (0) -> initiate (1) -> sworn (2) -> warden (3) -> elder (4) -> councillor (5)` unlocking 6 rank- & standing-gated verbs: `requisition_supplies`, `call_escort`, `petition_council`, `inspect_vault`, `sponsor_decree`, `cast_council_vote`.
- **Deterministic Council Votes**: Supports motions (`lower_tariff`, `fund_watch`, `declare_truce`, `charter_guild`) voted on by 5 deterministic 8-axis NPC councillors (tie-broken via `M7Rng.STREAM_POL_SUCCESSION`) plus transparent sponsor credibility (`standing_sway`), player lobbying, and Councillor ballots; rejects duplicate open motions and re-proposals of already-enacted policies; enacted policies are visible across all player slots on the shared world faction state.
- **Public API**:
  - `register_faction(spec)`, `register_slot(player_slot)`, `unregister_slot(player_slot)`
  - `record_deed(player_slot, faction_id, deed_kind, settlement_id, magnitude, opts) -> Dictionary`
  - `promote_rank(player_slot, faction_id, step_all := false) -> Dictionary`, `get_unlocked_rank_verbs(player_slot, faction_id)`
  - `invoke_rank_verb(player_slot, faction_id, verb_id, args := {}) -> Dictionary`
  - `propose_motion(player_slot, faction_id, motion_kind, title_override := "") -> Dictionary`
  - `lobby_councillor(player_slot, faction_id, motion_id, councillor_id, method := "persuade") -> Dictionary`
  - `cast_player_vote(player_slot, faction_id, motion_id, vote) -> Dictionary`
  - `resolve_council_vote(faction_id, motion_id) -> Dictionary`
  - `get_faction_rep(player_slot, faction_id)`, `get_settlement_rep(player_slot, settlement_id)`, `get_enacted_policies(faction_id)`

### 1.3 Companions With Approval — Party of 4 (`progression/companion_party.gd` — `M7CompanionParty`)
- **Party Cap**: Strictly enforces `MAX_PARTY_SIZE = 4` (from `data/config/schema.json` `player.companion_cap`), rejecting a 5th recruit (`party_full`) until a slot is freed by dismissal or walkout.
- **8-Axis Trait Reactions & Threshold Lifecycle**: Six catalog companions carry 8-axis `i8` traits (`bold`, `kind`, `honest`, `greedy`, `pious`, `ambitious`, `loyal`, `hot`) and react deterministically to player deeds (`help_poor`, `burn_granary`, `raid_caravan`, `spare_foe`, `steal`, `bribe`):
  - **`loyal` (`>= +70`)**: activates companion's unique Loyalty Perk (`Shield Oath`, `Cutthroat Flank`, `Iron Formation`, `Sanctuary Poultice`, `Fletcher's Eye`, `Axe Surge`).
  - **`strained` (`<= -20`)**: emits deterministic warning bark.
  - **`broken` (`<= -60`)**: companion walks out / leaves party, revoking loyalty perks and refusing re-recruitment.
- **Public API**:
  - `register_slot(player_slot)`, `recruit_companion(player_slot, companion_id)`, `dismiss_companion(player_slot, companion_id, reason)`
  - `apply_deed(player_slot, deed_kind, magnitude, context) -> Dictionary`
  - `issue_order(player_slot, order, target_companion_id := "") -> Dictionary` (`hold`, `follow`, `charge`, `wait_here`, `go_home`)
  - `trigger_camp_banter(player_slot, camp_tick) -> Dictionary`
  - `get_party(player_slot)`, `get_companion(player_slot, companion_id)`, `get_departed(player_slot)`, `get_active_loyalty_perks(player_slot)`

### 1.4 Property Ownership — Buy or Inherit a Generated House (`progression/property_deeds.gd` — `M7PropertyDeeds`)
- **Real `CottageGrammar` / `SiteDescriptor` Specs**: Tracks `settlement_id`, `building_id`, `building_type`, `culture`, `biome`, voxel `lot [x0, z0, x1, z1]`, `storeys`, `plan_seed`, `condition`, `acquisition ("purchased" | "inherited")`, `deed_value`, `upkeep_cp` (scaled by `player.property_upkeep`), `hearth_home`, `storage_chest_id`, and `tax_status`.
- **Invariants**: Enforces `SIM_CONTRACT §6.5` `lot_overlaps() == 0`, refuses non-dwelling structure types & ruined houses, and enforces strict zero duplicate ownership across player slots.
- **Public API**:
  - `register_property(spec)`, `lot_overlaps() -> int`, `register_slot(player_slot, starting_coin_cp)`
  - `purchase_property(player_slot, building_id, settlement_standing) -> Dictionary`
  - `record_notable_death(npc_owner_id, death_tick) -> Dictionary`
  - `claim_inheritance(player_slot, building_id, inheritance_tax_rate := 0.10, bind_hearth := true) -> Dictionary`
  - `set_hearth_home(player_slot, building_id)`, `run_upkeep_cycle(player_slot, months := 1)`, `stash_deposit(player_slot, building_id, item_id, qty)`
  - `get_property(building_id)`, `get_slot_deeds(player_slot)`, `get_coin(player_slot)`

### 1.5 Unified Coordinator (`progression/progression_world.gd` — `M7ProgressionWorld`)
- Coordinates `join_player`, `leave_player` (releasing departing slot property deeds cleanly), atomic `dispatch_deed` (pre-validating both faction & companion subsystems before mutating either), `buy_property`, unified `slot_hash(player_slot)`, `state_hash()`, and atomic checksummed JSON persistence (`save_json` / `load_json`) using lossless `hex64` encoding for all 64-bit integers (`world_seed`, `current_tick`, `joined_tick`, `person_id`, `camp_tick`, `plan_seed`, `npc_owner_id`, `death_tick`, `player_slot`).

---

## 2. Automated Headless Gate Suite (`tests/test_m7_progression.gd`)

Executed **twice** in separate Godot 4.8-beta5 headless processes:
- **Run 1**: **28 / 28 PASS** (`failed=0`, `exit 0`), `SUITE_HASH=66fbbfc604f7470a`
- **Run 2**: **28 / 28 PASS** (`failed=0`, `exit 0`), `SUITE_HASH=66fbbfc604f7470a` (cross-process bit-identical)
- Machine-readable report: `spikes/m7_progression/results/m7_progression_gates.json`

| Gate | Checks | Result | Verified Proof Metrics & Negative Controls |
|---|---|---|---|
| **P1** | `5 / 5` | **PASS** | Loaded `6` canonical weapon families (`8` raw), `41` real weapons, `24` milestone perks from `data/combat/`. Exercised all 6 families (`blade` Lv 79/Master 3 perks `AP 0.513`, `heavy` via `wpn.blunt.mace` Lv 79/Master `poise x2.44, AP 0.513`, `ranged` + `wpn.thrown.javelin` Lv 61 `draw x1.27, reach 70.0m`, `polearm` Lv 57 `reach 2.25m`, `short` Lv 57 `spd x1.29`, `unarmed` Lv 53 `poise x1.23`). Anti-cheese dummy cap: 1st hit `19 XP` -> 7th hit `4 XP` -> capped at `103/180 XP` (`Lv 4`, `0` perks cheesed). Negative controls (`11/11`): unknown family, negative/NaN/overflow XP (`1e30`), non-bool `is_training_dummy`, invalid action, locked (`blade_100`) & unknown perk, unregistered, departed & negative slot rejected with `0` mutation. |
| **P2** | `6 / 6` | **PASS** | Deeds updated `iron_crown` (`standing +885, fame 488, infamy 0`), settlement `Draidor #1001` (`+752`), ally `hearth_watch` (`+222`), and rivals `red_lanterns` & `free_guild` (`-397` each). Climbed full 6-tier ladder (`outsider -> initiate -> sworn -> warden -> elder -> councillor`), unlocking all `6/6` rank verbs (`requisition_supplies`, `call_escort`, `inspect_vault`, `petition_council`, `sponsor_decree`, `cast_council_vote`). Contested Council Vote `lower_tariff` swung from baseline NPC `2-2` (`FAIL`) to `5-2` (`PASS`, `swung_by_player=true`, `standing_sway=+11.06` exact ballot arithmetic). Separate fame/infamy proven on Slot 1 arson (`fame=0, infamy=106`). Negative controls: under-ranked verbs, duplicate open & already-enacted motions, malformed verb args/faction specs, outsider vote, and duplicate vote rejected cleanly. |
| **P3** | `5 / 5` | **PASS** | Party of 4 enforced (`4/4` recruited; 5th recruit `comp_torin` rejected `party_full`; duplicate recruit rejected). Contrasting 8-axis reactions to the **same** deed (`raid_caravan`): honorable Ser Alden `-31` vs ruthless Vespera `+28`. Dark-path thresholds: Ser Alden warned at `strained` -> walked out at `broken` (`-68`), Vespera hit `loyal` (`+79`) unlocking `Cutthroat Flank`. Honorable-path: Ser Alden (`+93`, `Shield Oath`) & Sister Maren loyal while Vespera dropped to `-28`. Orders, deterministic camp banter, exact dismiss/re-recruit approval preservation (`-52 == -52`), and rejected orders/rejoin for walked-out/dismissed companions verified. |
| **P4** | `5 / 5` | **PASS** | `lot_overlaps() == 0`; overlapping lot & non-dwelling (`gallows`) refused. Slot 0 purchased generated `Oaklane Cottage #12` (`600 -> 150 cp`, `chest_s1001_b12`, `hearth=true`) and inherited `Chalkridge Townhouse #19` upon Patron Edric Vale's death (`10%` tax `72 cp`, `150 -> 78 cp`, hearth shifted `#12 -> #19`). Upkeep cycle verified (`46 cp` paid month 1 `current`, `rem=32 cp`; month 2 flagged `delinquent`). Negative controls: low standing, insufficient coin (`0` lost), ruined house `#44`, duplicate Slot 1 purchase/stash/hearth access, alive-patron, double-death & non-heir inheritance claims, int64 coin/stash overflows, and departing owner deed release + clean save/load round-trip all verified. |
| **P5** | `5 / 5` | **PASS** | Forward 2-slot isolation: Slot 0 full progression across all 4 systems left Slot 1 hash `ef8da0f174fcea36` 100% unchanged. Reverse isolation & atomic `dispatch_deed`: Slot 1 progression (`escort_caravan`/`civic_service` alias parity + `0` state mutation on rejected `magnitude=6.0`) & purchase of `#24` left Slot 0 hash `ca0c75dd7aa3ba9f` 100% unchanged. Shared-world consistency: enacted council policy visible to all slots while exclusive deeds `#12/#19` blocked Slot 1 double-ownership. Static lint across `spikes/m7_progression/**`: **`0` player-singleton hits**, **`0` unseeded global RNG hits**. |
| **P6** | `2 / 2` | **PASS** | Lossless `hex64` int64 (`world_seed=8152386140832988911`, `tick=9007199254741007`, `camp_tick=9007199254741007`, `plan_seed=9007199254741009`, negative/boundary int64s) JSON save/load bit-identical (`H=a28d8790855b9f25`, `s0=aec0d04fffe1028b`, `s1=fdeabe9976246e78`) with exact post-load forward parity (`H2=9b76d4720210931a`) and `leave_player` deed release round-trip. Adversarial hardening (`46/46` vectors): malformed/empty JSON, tampered checksum, wrong/non-string format, int64 slot-key overflow/leading-zero, deep checksum-resigned type & invariant corruptions across all 4 subsystems + world coordinator, `advance_ticks` overflow, `NaN`/`Inf`, negative slots & invalid IDs all rejected with `0` script errors and `0` state mutation. |

---

## 3. Windowed Forward+ UI Capture (`1600×900`)

- **Output**: `spikes/m7_progression/results/m7_progression_dashboard.png` (`1600 × 900` RGB8 PNG, rendered via `spikes/m7_progression/tools/capture_m7_progression.gd`).
- **Visual Inspection Summary** (verified directly via `read_file`):
  - Clean 3-column dark-slate dashboard with zero overlapping text, zero clipped borders, and balanced vertical alignment across all panels.
  - **100% live-computed values**: displays all 6 canonical weapon family skill bars (`BLADE` Lv 81, `SHORT` Lv 59, `HEAVY (+blunt)` Lv 81, `POLEARM` Lv 62, `RANGED (+thrown)` Lv 69, `UNARMED` Lv 54) with `25/50/75` milestone ticks, unlocked perk names, mechanical combat modifiers, and live Anti-Cheese Training Dummy Guard (`103/180 XP`, Lv 4, 0 perks); Reputation Ledger with settlement/ally/rival spillover, 6-tier Iron Crown Rank Ladder (`Councillor`), `6/6` unlocked rank verbs, and full 6-ballot **Live Council Vote: Lower Market Tariff** (`Baseline NPC: 2-2 FAIL | Sponsor Cred +11.1 -> Final: 5 AYE - 2 NAY PASS · SWUNG BY PLAYER`, showing transparent `Base + Cred [+ Lobby] -> Final` arithmetic on every NPC ballot); **Party of 4** companion cards across distinct approval states (`LOYAL +99`, `STRAINED -24`, `WARM +41`, `LOYAL +100`), `5th Recruit: PARTY_FULL` badge, and live contrasting deed reaction feed; **Property Deeds** showing `PURCHASED Oaklane Cottage #12`, `INHERITED Chalkridge Townhouse #19 [HEARTH HOME]`, `SLOT 1 DEED Coppergate Smithy-House #24 [OWNER: SLOT 1]`, and `lot_overlaps = 0`; and the bottom **2-Slot Isolation & Hex64 Save/Load Checksum** footer (`EXACT`, `BIT-IDENTICAL`, `0 Singletons · 0 Unseeded RNG`).

---

## 4. Reproduction Commands

### Fresh Checkout Prerequisite (`--headless --import`)
```powershell
& "C:\Users\<user>\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe" --headless --path spikes/m7_progression --import
```
*(Required once on a fresh checkout without `.godot/` so Godot builds `.godot/global_script_class_cache.cfg` and registers all `M7*` script classes.)*

### Run Automated Headless Gate Suite (`P1–P6`)
```powershell
& "C:\Users\<user>\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe" --headless --path spikes/m7_progression --script res://tests/test_m7_progression.gd
```

### Render Windowed Forward+ `1600×900` Dashboard Capture
```powershell
& "C:\Users\<user>\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe" --path spikes/m7_progression --fixed-fps 30 --script res://tools/capture_m7_progression.gd
```

### Repo Validation Lints
```powershell
python tools/config_lint.py .
python tools/datalint/datalint.py data
python tools/m4_check/check_m4.py --strict
```

# M8 Track 1 — Scale & Travel: 4×4 km World, Silhouettes, Mounts, Fast Travel, War Bands, Banking & Siege (`spikes/m8_scale_travel/`)

*Status: verified spike on branch `m8/scale-and-travel`. Covers `GAME_PLAN.md` §6 M8 ("A medium 4 × 4 km world with about 40 settlements; town silhouettes at distance, mounts, fast travel with encounters and news on arrival; region-tier schedules at scale, instanced battles with a war band of 3 orders; biomes ≥ 12; banking, siege and wall integrity, ferries, market days. **Exit:** perf budgets hold; the owner rides from a city to a distant visible castle.") and `docs/MULTIPLAYER_READY.md`.*

Gate suite: **20/20 PASS**, two consecutive headless runs bit-identical (`suite_hash = d1a2131c17600967`).

---

## 1. Ownership & invariants

- Everything lives in `spikes/m8_scale_travel/**` plus this doc. No edits to `data/`, `reference/`, `chronicle/`, `game/` or other spikes. The spike binds read-only to the live `Chronicle` and `VoxelVolume` GDExtension DLLs via `bin/*.gdextension`, and reads `data/` through `core/data_root.gd` (`schema.json`, `presets/old_empire.json`, `biomes/*.json`).
- **Deterministic RNG (`SIM_CONTRACT.md` §4.3):** `M8Rng` is a counter-based SplitMix64 `draw_u64(world_seed, entity_id, stream, key, n)` on named contract streams (`WG_Biomes`, `WG_Roads`, `PPL_Schedule`, `PPL_CatchUp`, `POL_Battle`, `ECO_Trade`, `CNT_SettlementPlan`, `CNT_Text`, `TRV_Encounter`, `TRV_Weather`, `TRV_News`, …). No `randf/randi/randomize/shuffle/pick_random/RandomNumberGenerator` anywhere (static lint, see M8-5).
- **No player singletons (`MULTIPLAYER_READY.md`):** every mount, saddlebag, coin purse, bank account, letter of credit, loan and war band is keyed by `player_slot: int >= 0` (full signed 64-bit slots survive save/load via hex64). There is no `[autoload]` in `project.godot`.
- **Lossless snapshots:** all 64-bit IDs are encoded as `{"$i64": "<16-hex>"}`; `M8Session.load_json` validates format, sorted-key checksum and per-row schema **atomically** before mutating live state.

### Module layout

| File | Class | Responsibility |
|---|---|---|
| `core/data_root.gd` | `M8DataRoot` | Portable `../../data` locator. |
| `core/m8_rng.gd` | `M8Rng` | Counter-based RNG, canonical `hash_variant`, hex64 JSON codec. |
| `core/m8_session.gd` | `M8Session` | Owns the five subsystems, slot join/leave, `slot_hash`, `state_hash`, checksummed save/load. |
| `scale/world_silhouettes.gd` | `WorldSilhouettes` | Seeds 40 settlements on a 4000 m × 4000 m world from the live Chronicle, assigns ≥ 12 verified `data/biomes` ids, builds per-archetype distant silhouettes (city cathedral, castle keep, hamlet granary) with visibility ranges, and batches them into one `MultiMesh`. Finds the city→castle pair used by the exit criterion. |
| `scale/region_schedules.gd` | `RegionSchedules` | 1,280 region-tier actors (32 per settlement) evaluated per step with settlement overrides (siege, market day, ferry). |
| `travel/travel_sim.gd` | `TravelSim` | Mounts (walk/trot/gallop, stamina, saddlebag carry), ferries (hours, storm/siege closure, exact fares), fast travel that advances real Chronicle ticks, deterministic encounters (escort > mounted > foot) and "News on Arrival" digests. |
| `battle/warband_battle.gd` | `WarbandBattle` | Instanced war band battles with orders `HOLD`, `CHARGE`, `FLANK` (+ `FALL_BACK`) vs enemy stances `braced_spears`, `skirmish_raiders`, `shieldwall`. |
| `civic/m8_economy_siege.gd` | `M8EconomySiege` | Counting-house banking (deposits, interest, letters of credit, loans, default → bounty + debt Situation), siege engines vs per-section wall integrity and repair, market days. |
| `tests/test_m8_scale_travel.gd` | `SceneTree` | Headless gate suite → `results/m8_scale_travel_gates.json`. |
| `tools/capture_m8_scale_travel.gd` | `SceneTree` | Windowed Forward+ captures (two 1600×900 PNGs). |

---

## 2. Gates (all PASS)

| Gate | What it proves | Genuineness controls |
|---|---|---|
| M8-1 world | Live `old_empire` Chronicle → 4000×4000 m, 40 settlements, 15 distinct verified biomes; same seed → same hash. | **Seed-sensitivity control:** Chronicle seed 2 gives a different world hash (`b9aca4c7…` vs `20028caa…`), so same-seed equality is not degenerate. |
| M8-1 silhouettes | City (42 m, vis 2856 m), castle (44 m, vis 2992 m) and hamlet (13 m) silhouettes are distinct; city→castle pair Bramilholt→Bramaethas is 1321 m apart and visible; 234 instances in one MultiMesh. | Distinct silhouette hashes and required component kinds per archetype. |
| M8-1 schedules | 1,280 actors evaluated, avg ≈ 0.26 ms/step (< 2 ms target, < 5 ms gate); identical `schedule_hash` from an independent session at the same tick. | Timings recorded outside the deterministic hash. |
| M8-1 negatives | Bad settlement, bad silhouette, unknown biome, null and empty Chronicle rejected with zero state mutation. | |
| M8-2 mounts | Foot 4.50 m/s → trot 11.39 m/s (2.53×) → gallop 14.06 m/s; carry 40 → 75 kg; gallop drains stamina. | |
| M8-2 ferries | Crown Channel blocked at night, in storm and under siege (with the right closure reason); open crossing moves the slot and charges exactly 9 g. | |
| M8-2 fast travel | Bramilholt→Bramaethas advances the real Chronicle +4320 ticks; same ambush kind gives escort (+18 g) > mounted (0) > foot (−15 g); 3 news items. | |
| M8-2 negatives | Unreachable/invalid/same destination, unowned mount, cross-slot mount theft, overload, negative/NaN ride rejected. | |
| M8-3 war band | Same seed, 18 vs 18 braced spears: FLANK and HOLD win with fewer losses; blind CHARGE is routed; FALL_BACK withdraws. | **Fresh-instance replay** gives the same hash; **24-seed sweep** FLANK < CHARGE casualties 24/24 and HOLD < CHARGE 24/24 (not a cherry-picked seed); **matchup control** CHARGE vs unbraced raiders wins (`victory_rout`), so the defeat comes from the brace × order interaction, not a hard-coded per-order result. |
| M8-3 negatives | Invalid order, dead war band, wrong slot, unknown battle, 0 allies rejected. | |
| M8-4 banking | 300 g → 306.05 g over 10 days; letter of credit Fenothas→Wilowyn 200 g − 6 g fee; loan default posts a 150 g bounty and a debt Situation. | |
| M8-4 siege | Trebuchet breaches Ashilwyn's south wall (100 % → 0 %, defence 1.00 → 0.55, silhouette updated); repair 140 g → 70 %. | |
| M8-4 market day | Fenothas day 20: stock ×1.68, spread 9.5 % vs 18 %, caravans 5 vs 2; suspended during siege. | |
| M8-4 negatives | Overdraft, negative deposit, double LOC redeem, hamlet bank, repair of intact wall, breach of unwalled hamlet, bad section/engine rejected. | |
| M8-5 isolation | Slot 0 mounts, banks, fast-travels and fights → Slot 1 hash unchanged; then the reverse; departed slot rejected. | **Sensitivity control:** the acting slot's own hash must change (otherwise equality proves nothing). |
| M8-5 lint | 0 player-singleton hits, 0 unseeded-RNG hits across all `.gd` files. | **Planted-violation control:** 8/8 synthetic violations (`randf()`, `randi()`, `randomize()`, `RandomNumberGenerator`, `.shuffle()`, `.pick_random()`, `the_player`, `get_player()`) are caught by the same regexes; `[autoload]` absent; 0 `lint-ignore` escapes in source. |
| M8-6 save/load | All 5 subsystems round-trip via hex64 (incl. slot 9007199254741237 > 2^53) and continue bit-identically after restore. | |
| M8-6 adversarial | 14 vectors (malformed/empty JSON, tampered format, bad checksum, non-dict, re-signed negative slot / fake biome / bad order / negative deposit, negative join slot and coin, INF/NaN saddlebag, negative loan) rejected with 0 mutation. | Crafted attacks are **re-signed with a valid checksum**, so they exercise schema validation, not just the checksum. |

---

## 3. Captures (windowed Forward+, 1600×900)

- `results/m8_city_to_castle_ride.png` — the exit criterion. Over-the-shoulder riding camera (24° FOV) behind the mounted rider on the King's Road outside Bramilholt's gatehouse, looking down the road across the Crown Channel ferry to **Bramaethas at its real distance (1321 m) and true 1:1 scale** (keep 46 m, built from the `WorldSilhouettes` descriptor). It reads as a dark slate skyline against the bright horizon sky under light aerial haze (exponential fog 0.00013 → ~84 % transmittance at 1.3 km). HUD: mount/gait/carry/stamina, castle callout projected from the real 3D position, ferry callout, News on Arrival.
- `results/m8_scale_warband_dashboard.png` — 4×4 km map (40 settlements, 70 roads, 5 ferries, the 1321 m ride, siege, market days, 15-biome legend), the three war band orders on the same seed, banking, wall integrity, region schedules and 2-slot isolation. The pass tally is read from `m8_scale_travel_gates.json`, not hard-coded.

Review fixes in this pass: removed the floating untextured sky quad and the oversized stepped "cone" foreground tree; the castle is no longer exaggerated (an earlier version scaled it 2.35–2.65×) and no longer fogged out; the ferry callout no longer covers the rider.

---

## 4. Running

```powershell
$G = "C:\Users\<user>\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe"
& $G --headless --path spikes/m8_scale_travel --import
& $G --headless --path spikes/m8_scale_travel --script res://tests/test_m8_scale_travel.gd      # gates JSON
& $G --fixed-fps 30 --path spikes/m8_scale_travel --script res://tools/capture_m8_scale_travel.gd  # windowed PNGs
```

## 5. Known limits / follow-ups

- The vista foreground is a hand-stamped `VoxelVolume` set piece and the valley is a procedural heightfield, not streamed world chunks. Streaming the real 4×4 km terrain is still to do.
- War band battles are abstract squad resolution with a 2D formation diagram; there are no 3D combatants yet.
- Only a few of the 42 M8 structure types appear, as silhouettes. The full structure grammar is a separate M8 track.

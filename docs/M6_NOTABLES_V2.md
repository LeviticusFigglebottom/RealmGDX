# M6 Track 2 — Notables v2: Ambitions, 2 Succession Laws, Plots & Policies With World Surfaces (`spikes/m6_notables_v2/`)

*Status: verified spike on branch `m6/notables-v2`. Covers `GAME_PLAN.md` §4.3 (People & Personality), §4.5 (Factions, Politics, Policy & War), §6 M6 ("Notables v2: ambitions, 2 succession laws, plots, policies with surfaces."), `docs/SIM_CONTRACT.md` v0.4 (§4.3, §6.2, §6.7, §6.11–§6.12, §7.1, §17), and `docs/MULTIPLAYER_READY.md`.*

---

## 1. Architecture & Compliance Invariants

All runtime modules live self-contained inside `spikes/m6_notables_v2/` (strict ownership: zero modifications to `chronicle/**`, `data/**`, `game/**`, `gdx/**`, `reference/**`, or other `spikes/*`) and bind read-only to the live M4 `Chronicle` + `ChronicleView` GDExtension DLL via `spikes/m6_notables_v2/bin/chronicle.gdextension`:

- **Deterministic Counter-Based RNG (`SIM_CONTRACT.md` §4.3):** `M6NotablesRng` (`core/notables_rng.gd`) implements SplitMix64 counter-based draws `draw_u64(world_seed, entity_id, stream, key, n)` mapped bit-for-bit to contract stream constants:
  - `GEN_Ambition` (`0x0206`) — trait-weighted personal ambition selection & notable genesis stats
  - `PPL_Decision` (`0x0501`), `PPL_Opinion` (`0x0502`), `PPL_Rumour` (`0x0504`), `PPL_Witness` (`0x0508`) — daily ambition progress, witness leaks, and opinion shifts
  - `POL_Policy` (`0x0601`), `POL_Succession` (`0x0602`), `POL_Plot` (`0x0603`), `POL_Justice` (`0x0608`), `POL_Verdict` (`0x060B`) — policy enactment, elector voting, conspiracy ripening, exposure leaks, and arrests/warrants
  - `CNT_Text` (`0x0B0B`) — deterministic Town Crier / Notice Board proclamations
  - Static regex lint across all `.gd` files in `spikes/m6_notables_v2/**` confirms **0** unseeded global RNG hits.
- **Zero Player Singletons (`MULTIPLAYER_READY.md`):** `PoliticalActions` (`notables/political_actions.gd`) keys every endorsement, plot action, secret ledger, favor balance, policy lobby, coin purse, influence score, and `client_seq` counter strictly by `player_slot: int >= 0` (including full signed 64-bit slots). Static lint confirms **0** player-singleton hits, and Gate NV5 proves bidirectional Slot 0 ↔ Slot 1 bit-exact isolation.
- **Lossless Canonical Hex64 JSON Snapshots:** Because live Chronicle `EntityId`s (`(type << 56) | payload`, e.g. `0x0500000000000001` for realms and `0x0100000000000001` for persons) exceed IEEE-754 float64 exact-integer precision (`2^53 ≈ 9e15`), `M6NotablesRng.encode_json_lossless` / `decode_json_lossless` wraps every 64-bit integer as `{"$i64": "<16-hex>"}` and validates a canonical sorted-key `state_hash_hex` checksum + row schema **atomically** before mutating live state.

### Module Layout

| File | Class | Responsibility |
|---|---|---|
| `spikes/m6_notables_v2/core/data_root.gd` | `M6DataRoot` | Portable `../../data` locator (`schema.json`, `presets/old_empire.json`, `cultures/_shared.json`, `dialogue/documents.json`, `themes/fantasy/dialogue/documents.json`, `quests/situation_kinds.json`). |
| `spikes/m6_notables_v2/core/notables_rng.gd` | `M6NotablesRng` | SplitMix64 counter-based RNG (`GEN_Ambition`, `PPL_*`, `POL_*`, `CNT_Text`), canonical sorted-key 64-bit `hash_variant`, and lossless `to_hex64`/`from_hex64` JSON encoder/decoder. |
| `spikes/m6_notables_v2/notables/notables_v2_sim.gd` | `NotablesV2Sim` | Live Chronicle DLL seeder + synthetic court fixtures, 6 trait-driven Ambitions + `ambition_blocked` Situations, 2 Succession Laws (`primogeniture` vs `elective`) + heirless crisis, 5 Plot kinds with secrecy/leaks/execution/exposure, and 6 Policies with observable world surfaces & Town Crier proclamations. |
| `spikes/m6_notables_v2/notables/political_actions.gd` | `PoliticalActions` | Strictly `player_slot`-keyed player political verbs (`endorse_candidate`, `discover_plot_secret`, `join_plot`, `expose_plot`, `warn_plot_target`, `blackmail_plotter`, `lobby_policy`, `back_ambition`) + atomic checksummed bundle `save_json()`/`load_json()`. |
| `spikes/m6_notables_v2/tests/test_m6_notables_v2.gd` | `SceneTree` | Headless automated gate suite (Gates NV1–NV6 + negative controls + adversarial hardening + static lints), outputting `results/m6_notables_v2_gates.json`. |
| `spikes/m6_notables_v2/tools/capture_m6_notables.gd` | `SceneTree` | Windowed `1600×900` native-`SubViewport` UI capture rendering `results/m6_notables_v2_dashboard.png`. |

---

## 2. Core Systems Implemented

### 2.1 Trait-Driven Personal Ambitions (6 Kinds)
Every notable holds up to 2 ambitions (`SIM_CONTRACT.md` §6.2) scored from the exact 8 trait axes (`bold, kind, honest, greedy, pious, ambitious, loyal, hot`) on `GEN_Ambition` (`0x0206`) and advanced daily on `PPL_Decision` (`0x0501`):

| Ambition ID | Label | Primary Trait Drivers | Fulfillment World Effect | Frustration / Blocker Outcome |
|---|---|---|---|---|
| `claim_seat` | Claim the High Seat | `+ambitious`, `+bold`, `-loyal` | Grants high office & `+0.22` fame | Stalled blocker (`>= 8d`) opens `ambition_blocked` (`core_index = 8`) |
| `monopolize_trade` | Monopolize the Grain Trade | `+greedy`, `+ambitious`, `-honest` | `+160` personal wealth & fame | Stalled -> `ambition_blocked` -> `AmbitionThwarted` (`-35` opinion) |
| `crush_rival` | Crush a Court Rival | `+hot`, `-kind`, `+bold` | `-0.18` rival fame, `+0.10` infamy | Thwarted grudge drops opinion toward blocker to `-100` |
| `build_sanctuary` | Raise a Stone Sanctuary | `+pious`, `+kind`, `-greedy` | `-0.06` settlement unrest & fame | Player `back_ambition(clear_blocker=true)` resolves `ambition_blocked` |
| `reform_law` | Reform the Realm's Charter | `+honest`, `+loyal`, `-hot` | `+0.07` realm legitimacy, `+0.06` cohesion | Petitions stalled until obstruction clears |
| `raise_warband` | Raise a Sworn Warband | `+bold`, `+hot`, `+loyal` | `+0.24` martial fame | Recruits disperse on frustration |

### 2.2 Two Succession Laws (`primogeniture` vs `elective`)
- **`primogeniture`**: Walks strict hereditary order (`eldest living legitimate child` → `living sibling` → `living cadet kin`). Weak or underage heirs (`age < 16`, `bold < -20`, `ambitious < -20`, or `fame < 0.35`) trigger a measurable legitimacy/cohesion penalty (`-0.24` legitimacy, `-0.13` cohesion, `+0.11` capital unrest) and open a contested `succession` Situation (`core_index = 5`). When a realm is **heirless** (`0` living kin), it triggers a `SuccessionCrisis` (`EventKind 30`), sets `leader = 0` (`interregnum = true`, matching `data/quests/situation_kinds.json`), crashes legitimacy by `-0.35`, and opens an urgent `succession` Situation.
- **`elective`**: Every living realm elector casts a deterministic `POL_Succession` (`0x0602`) ballot weighted by trait compatibility, candidate fame, wealth, attributes (`Wits + Presence`), ambition, personal opinion, and `player_slot`-keyed endorsements & bribes (Greedy/Deceitful electors respond strongly to bribes, while fiercely Honest electors `honest >= 65` penalize bribery). Produces a complete vote tally and per-elector ballot ledger. If a realm has `0` eligible candidates or `0` ballots (`0` electors and no player elector ballots), it cleanly enters an interregnum `SuccessionCrisis` instead of seating a ruler on `0/0` votes. Endorsements are cleared upon succession, and endorsing/bribing the sitting ruler is rejected.
- **Same-Ruler-Death Proof (Gate NV2, `King Aldric Valen`):**
  - Under `primogeniture`: `Prince Rowan Valen` (Age 15, weak/contested) inherits → legitimacy `0.72 -> 0.48 (-0.24)`, unrest `+0.11`.
  - Under `elective`: `Duke Corvin Thorne` wins council `6/9` votes → legitimacy `0.72 -> 0.82 (+0.10)`, unrest `-0.04`.
  - With Slot 0 endorsement + `140` coin bribe: `8` electors swayed → `Lady Isolde Valen` wins `9/10` votes.

### 2.3 Conspiracies / Plots (5 Kinds) & Player Interventions
All 5 plot kinds (`assassinate_ruler`, `usurp_seat`, `embezzle_tithe`, `frame_rival`, `sabotage_granary`) track conspirators, daily progress, a secrecy/exposure meter with deterministic leak rolls (`POL_Justice` `0x0608` / `PPL_Witness` `0x0508`), a linked `plot_forming` Situation (`core_index = 6`), and 4 `player_slot`-keyed intervention verbs (`join_plot`, `expose_plot`, `warn_plot_target`, `blackmail_plotter`):
- **Same-Conspiracy Divergence (Gate NV3):**
  - **Branch A (Unchecked):** `assassinate_ruler` reaches `100%` on Day 6 → kills `King Aldric Valen`, triggers succession (`100001 -> 100002`), logs `PlotRevealed` + `Death` + `Succession`.
  - **Branch B (Slot 0 Exposed):** dismantled cleanly → `King Aldric Valen` saved, conspirators marked `jailed`/`wanted` (`POL_Verdict` `0x060B`, verified under both standard `law_harshness=1.0` [`3 jailed`] and lenient `law_harshness=0.2` [`1 jailed, 3 wanted`]), logs `PlotRevealed` + `Verdict`.
  - Secondary kinds verified end-to-end: `usurp_seat` (exiles ruler & seizes seat), `sabotage_granary` (`grain` price `1.00 -> 1.45`), `embezzle_tithe` (drains 25% treasury), `frame_rival` (jails rival & strips office). Conspiracies targeting a dead/deposed ruler or incapacitated rival abandon cleanly (`PlotAbandoned`, `EventKind 29`, situation `moot`) rather than striking a replacement ruler or self-exiling a usurper.

### 2.4 Policies With Visible World Surfaces (6 Kinds)
Every policy maps 1:1 to a verified `policy_tag` in `data/cultures/_shared.json`, enforces mutual-exclusion conflict rules (`grain_tariff` ↔ `free_charter`) across ruler decrees, council lobbying, and snapshot loads, keeps `compute_world_surfaces()` strictly read-only, and renders Town Crier / Notice Board proclamations from `data/themes/fantasy/dialogue/documents.json` on `CNT_Text` (`0x0B0B`) with `0` unresolved template tokens:

| Policy ID | Culture Tag | Grain / Goods Delta | Tax & Fine Mult | Guard / Curfew | Unrest | Visible World Surface Prop |
|---|---|---|---|---|---|---|
| `grain_tariff` | `tolls` | `grain +28%`, `meat_fish +10%` | Tax `+8%`, Fine `+10%` | Guard `+5%` | `+0.12` | Toll booths & chalk tariff slates on bridges/gates |
| `curfew_watch` | `curfew` | `luxury +6%`, `cloth +4%` | Tax `+1%`, Fine `+50%` | Guard `+45%`, **Curfew ON** | `+0.09` | Dusk curfew bell, shuttered taverns & lantern patrols |
| `sanctuary_tithe` | `tithes` | `grain +8%`, `cloth +10%` | Tax `+6%`, Fine `+10%` | Guard `+5%` | `+0.05` | Tithe collectors at household doors & gilded banners |
| `conscription_levy` | `conscription` | `grain +18%`, `tools +25%` | Tax `+4%`, Fine `+20%` | Guard `+35%` | `+0.16` | Recruiting sergeant & pike racks; thin harvest crews |
| `free_charter` | `open_market` | `grain -15%`, `cloth -12%` | Tax `-5%`, Fine `-15%` | Guard `-10%` | `-0.12` | Unbarred market gates, full stalls & foreign caravans |
| `hearth_fire_code` | `fire_watch` | `timber +10%`, `stone -5%` | Tax `+2%`, Fine `+15%` | Guard `+20%` | `-0.04` | Painted bucket racks under eaves & chimney wardens |

---

## 3. Automated Verification Gates & Commands

**Fresh Checkout Prerequisite:** On a fresh checkout without `spikes/m6_notables_v2/.godot/`, run `--headless --import` once so Godot registers `bin/chronicle.gdextension`:

```powershell
C:\Users\<user>\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path spikes/m6_notables_v2 --import
C:\Users\<user>\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path spikes/m6_notables_v2 --script res://tests/test_m6_notables_v2.gd
```

Executed **twice** in separate fresh Godot 4.8-beta5 headless processes with **0** script/engine errors:
- **Run 1**: **25/25 PASS** (`exit 0`, `SUITE_HASH=f24020521a6b195e`, `results/m6_notables_v2_gates.json` SHA-256 `BEBBA4BA7A628F484491621775B58B5719A203128676C7F889F407C35B880A45`)
- **Run 2**: **25/25 PASS** (`exit 0`, `SUITE_HASH=f24020521a6b195e`, byte-identical SHA-256)
- **`python tools/config_lint.py .`**: **0 errors, 2 warnings** (unchanged baseline, `exit 0`)
- **`python tools/datalint/datalint.py data`**: **229 files; 0 errors, 0 warnings, 0 info** (`exit 0`)
- **`python tools/m4_check/check_m4.py --strict`**: **0 errors** (`3 warnings, 8 info`, unchanged baseline, `exit 0`)

| Gate | Checks | Result | Verified Proof & Negative Controls |
|---|---:|---|---|
| **NV1** | 5 / 5 | **PASS** | Live Chronicle DLL (`old_empire` Y2, `H=0xab9e9813fb2f374d`) seeded deterministically (`2` realms, `40` settlements, `287` notables, `284` ambitions across `6/6` kinds); all 6 ambitions progress, stall blockers open `2` `ambition_blocked` Situations (`core_index=8`), `5` fulfill & `1` thwarts (`op=-100`), Slot 0 backing clears deadlock; 6 negative controls + atomic Chronicle guard & ambition target/blocker/status/bounds regressions verified. |
| **NV2** | 5 / 5 | **PASS** | Same ruler death diverges cleanly: `primogeniture` → `Prince Rowan Valen` (`weak=true`, `leg=-0.24`, `unr=+0.11`) vs `elective` → `Duke Corvin Thorne` (`6/9` votes, `leg=+0.10`, `unr=-0.04`); Slot 0 endorsement + bribe sways `8` electors to `Lady Isolde Valen` (`9/10` votes); sibling/cadet fallback & heirless crisis (`interregnum=true`, `sit=7001`, `leg=-0.35`); 4 negative controls + elective 0-elector/0-candidate crisis, post-succession endorsement clear, sitting-ruler bribe rejection & 0-realm empty sim round-trip verified. |
| **NV3** | 4 / 4 | **PASS** | Same 3-conspirator assassination plot diverges cleanly: unchecked → `executed` (leader `100001 -> 100002`) vs Slot 0 exposed → `dismantled` (`3 jailed`, target saved); all 5/5 plot kinds (`assassinate_ruler`, `usurp_seat`, `embezzle_tithe`, `frame_rival`, `sabotage_granary`) + `blackmail`/`warn`/`join` + lenient-law `wanted` verdict verified; 5 negative controls + ruler self-assassination, stale dead-target abandonment, usurper self-exile, repeat-warn spam, direct neg slot, dead-leader blackmail & ghost favor(0) regressions verified. |
| **NV4** | 5 / 5 | **PASS** | All `6/6` policy tags verified against `data/cultures/_shared.json`; `grain_tariff + curfew_watch` (`grain 1.28g`, `tax 19%`, `guard x1.50`, `fine x1.60`, `curfew=ON`, `unrest 0.35`, approvals `+1/-6`) contrasts cleanly with `free_charter` (`grain 0.85g`, `tax 5%`, `fine x0.85`, `unrest 0.02`); 0 proclamation token leaks; 6 negative controls + conflicting policies (`grain_tariff <-> free_charter` + lobby), jailed ruler enact/repeal rejection & read-only `compute_world_surfaces()` verified. |
| **NV5** | 2 / 2 | **PASS** | Bidirectional Slot 0 ↔ Slot 1 isolation bit-exact (`Slot 1 b305a68dad02a72d`, `Slot 0 5fe34668d5a4aeac`); departed Slot 1 rejected; static regex lint across `spikes/m6_notables_v2/**` reports **0** player-singleton hits & **0** unseeded global RNG hits (including `randfn`, `pick_random`, `shuffle`). |
| **NV6** | 4 / 4 | **PASS** | Mid-sim live Chronicle 64-bit `EntityId` (`rid=0x0500000000000001`) JSON round-trip bit-identical (`H=e334825fdb06b12d`) + 15-day continuation exact (`H+15d=0c61a16b2d706402`); extreme int64 (`> 9e15`, `INT64_MAX`, `INT64_MIN`, negative) hex64 round-trip lossless; 26 adversarial & extended audit vectors (malformed JSON, non-dict `from_dict`, tampered checksum, crafted valid-checksum missing counters / OOB knobs / conflicting policies / corrupt settlement, notable, event, slot & lobby rows, `NaN`/`Inf`, negative slot/bribe, full-int64 `draw_int_range`, atomic rollback) all rejected cleanly with `0` errors and `0` state mutation. |

---

## 4. Windowed UI Capture Verification (`1600×900`)

Rendered via:
```powershell
C:\Users\<user>\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path spikes/m6_notables_v2 --fixed-fps 30 --script res://tools/capture_m6_notables.gd
```

- **Output:** `spikes/m6_notables_v2/results/m6_notables_v2_dashboard.png` (`1600 × 900` RGB8 PNG).
- **Visual inspection notes:** Verified directly via image inspection across all four quadrants — crisp dark-slate high-contrast layout with zero text clipping, zero overlap, dead-center graph connectors, and 100% live-computed simulation values. Displays all 6 Ambitions spanning all 4 lifecycle states (`FULFILLED`, `BLOCKED -> SIT#7002`, `THWARTED`, `ACTIVE`) + live Chronicle `old_empire` Y2 distribution (`287` notables); side-by-side Primogeniture vs Elective Succession on the exact same ruler death (`Prince Rowan Valen` vs `Duke Corvin Thorne 6/9 votes`), sample council ballots, Slot 0 endorsement swing (`Lady Isolde Valen 9/10`), and Heirless Crisis strip; custom-drawn Live Plot Web with Secrecy (`76%`) & Progress (`54%`) meters and Unchecked Executed vs Slot 0 Exposed divergence cards; and the Valenford Policies & Visible World Surfaces comparison table, rendered Town Crier Proclamation (`CNT_Text 0x0B0B`), Visible World Props (P3), and 2-Slot Isolation status bar.

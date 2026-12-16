# WS6 — Flame, Tide and Storm on MatterSim in the valley

Lane `ws6-magic`, branch `claude/cloud-ws6-magic` (from `claude/overhaul-integration` `528b684`, plus the
`claude/cloud-toolchain` merge). Requirement R15 of `VERTICAL_SLICE_PLAN.md`; M2 gates `GAME_PLAN.md:737-738`;
owner decision 8 (NPC firefighting); `MAGIC.md` §4, §7, §9.

## What was built

| File | What it is |
|---|---|
| `game/scenes/valley/valley_spell_caster.gd` (`ValleySpellCaster`, Node) | The valley's spellcasting. The inn's three substances (`SPELLS`: Flame `ember_dart`/`kindle`, Tide `water_jet`/`douse`, Storm `lightning`/`spark`). The spell choice is kept per `player_slot`. Each cast is a `GameCommand` (op `cast`) on the caster's own `CommandBus`/`PlayerSlots`, checked against the slot that owns the actor, and executed by the site's `MagicSystem`. That compiles the spell into MatterSim ops (`paint`/`add_heat`/`discharge`) under a BlameTable slot. It steps every live site at a fixed 30 Hz. It records each deed with its cause and sends the first burn of a building to the Chronicle. It also times every matter step (`perf_report`). |
| `game/scenes/valley/valley_matter_site.gd` (`ValleyMatterSite`) | One valley building on MatterSim. It builds the cottage the valley draws for a site-plan row: the same `CottageGrammar.plan_for` + `CottageGrammar.prefab` (with `CottageCondition`) that `VoxelCraft.grow_structure` runs for that seed. It stands the cottage on a dirt and grass yard with a water butt, inside its own `MatterRegion`, in the prefab's local frame. The frame's transform is the site's quarter-turn and position. The site carries the inn's matter stack: `MatterActors`, `MatterDeeds`, `MatterWatch` (front door as an opening, the house as a footprint) and `FireResponse` (the butt as its water source). |
| `game/scenes/valley/valley_fire_crew.gd` (`ValleyFireCrew`) | The live bucket response. When a site wakes, the Belorgard residents who are out and within 30 m join its `FireResponse`. Boldness comes from their role (guard 85 + fire_warden, smith 80, farmer 65 … child 0), +15 for the house they live in. While the brain has a resident fetching, throwing or fleeing, the crew holds that resident's schedule and walks the drawn body where the brain walks it. When the brain lets go, it releases the resident. |
| `game/scenes/valley/tests/valley_magic_rig.gd` | Test helper (not a test). |
| `game/scenes/valley/tests/test_valley_spell_matter.gd` | Gates: soak then shock, the burned door opens a route, cast cost, caps and focus, live prewarm. |
| `game/scenes/valley/tests/test_valley_spell_deed.gd` | Gate: a spell fire on a building emits a deed with the player as cause, through the live Chronicle. |
| `game/scenes/valley/tests/test_valley_fire_crew.gd` | Gate: the bucket response against a control with no residents. |

There is no per-spell and no per-combo code. Soak-then-shock, a door burning through and fire spreading all come
from MatterSim's own rules, through the unchanged `game/magic/magic_system.gd` and `game/matter/*`. The test greps
the two new logic files for combo names and spell ids, and finds none.

## Decisions (one line each)

- The matter site for the slice is a **Belorgard cottage** (`SITE_TYPES = ["cottage"]`). The granary and the other M4 structures have no `CottageBuilder` anchors yet, so the dev `burn_granary` deed stays as it is.
- The tests use the valley site plan's **`cottage_nw`** (seed 21, quarter-turn 1). The turn means every position goes through the local↔world transform.
- The grammar builds the front door **swung open**. The site **swings it shut** about its hinge (the same voxels) so that the door has to burn before the way is open.
- The watched opening box is the **leaf plus the open cell row in front of it**. A box made only of leaf reads as all sill in `MatterWatch`.
- The door test **aims at the lower third of the leaf**. Lit at its centre, the leaf's bottom boards stand for more than 30 s (fire climbs). Lit low, it burns through in 12.3 s.
- **One Chronicle burn deed per player per building.** It is sent on the first `Arson` or `BuildingDamaged` that player causes on that site. Later bucket losses stay local (`deed_log`).
- **Focus and caps** (`MAGIC.md` §9, `budgets.json`): `MagicSystem` enforces the per-cast cell cap (`min(magic.cell_cap, rank cap)`) and the soft and hard burning caps. Each site steps only bricks within `perf.matter_radius_m` (24 m) of a player: one focus point per slot. A site with no player within 60 m does not step at all, and at most 2 sites are live (the oldest cold one is dropped).
- **Live sites build on a worker thread** (`prewarm_near`: the nearest cottage within 40 m, polled once a second). A frame never waits for one. A cast at a cottage that is still building has no matter effect (`why = "still waking"`), and the staff tracer still flies. Tests set `sync_build`.
- The Will pool is shared by every site's `MagicSystem` (`magic.will = caster.will`), so moving between cottages does not refill it.
- **Spell selection** uses the existing actions `spell_slot_1/2/3` (Flame/Tide/Storm) and `spell_radial` (a tap cycles; same as the inn). `cast_bolt` (G) casts the selected bolt with the staff in hand, and so does the staff's charged primary attack. The choice shows as a HUD toast.
- **`cast_touch` (H) is not bound in the valley.** The valley already handles `debug_toggle_hints` on H in the same handler. Touch forms are reachable through `ValleySpellCaster.cast(slot, origin, point, true)`.
- The staff tracer has two new colour keys, `water` and `charge` (the inn's Tide and Storm colours). Cast audio now uses the spell's school (`heat`/`water`/`charge`) and spell id.
- The fire-crew tests run with `sim.fire_response_delay_s = 4` (the schema default is 20 s; live play keeps 20). This is the same brain on a shorter test.
- **The fire-crew gate uses a woodpile in the cottage yard, not the house** (see "Fire crew" below for why).

## Deed path (the API ws5-deeds builds on)

1. Matter facts become deed dicts in `MatterDeeds` (`game/matter/matter_deeds.gd`): Arson on detection, Vandalism when the door opens, BuildingDamaged per 25 % lost, Wound/Kill, Extinguish. Each is attributed from the BlameTable slot that `MagicSystem` took for the cast (`region.begin_act(actor, "spell.<id>")`).
2. `ValleySpellCaster._on_deed(site, d)` copies each one into `deed_log` and adds `site`, `player_slot`, `person` (the Chronicle person id) and `cause = {player_slot, actor, act, blame_slot}`. It then emits **`deed_recorded(deed)`**. **This signal is the hook for ws5** (witnesses → `CrimeWitness`, rumours, guards).
   Every record is also passed to **`ValleySpellCaster.deed_sink`** (a Callable). The record is shaped for ws5's
   `ValleyDeedsPresenter.on_matter_deed` (origin/claude/cloud-ws5-deeds `30cbb49`), which reads these fields:
   - `slot`: the acting player's slot; -1 when the agent is not a player, which the presenter skips.
   - `agent`.
   - `kind` / `kind_name` (`Arson`, `Vandalism`, `Wound`, `Extinguish`, ...).
   - `place`: **world** metres. The local point is kept in `place_local`, and MatterDeeds' own Bubble slot in `bubble_slot`.
   - `magnitude` and `subkind` (`spell.ember_dart`).

   **The one-line binding for the PC lead** (after both branches are merged), inside `LivingValley._valley_spells()` or
   right after its first call:
   `_spells.deed_sink = _deeds_presenter().on_matter_deed`
   It is the equivalent of ws5's README line "`matter_deeds.sink = deeds_presenter.on_matter_deed`". Here each site's
   `MatterDeeds.sink` is already the caster's `_on_deed`, which adds the player slot and the world place first.
   A fire near the tithe granary then becomes ws5's granary arson. ws5 writes into Belorgard's PersonStore, and this
   lane's own Chronicle `DEED_BURN_BUILDING` (step 3) is a separate record, so nothing is submitted twice.
3. On the first Arson or BuildingDamaged by a player on a site, the caster calls
   **`QuestDirector.submit_deed_for_slot(session.chronicle, player_slot, "DEED_BURN_BUILDING", params, session.quest_log)`**
   through `ValleySpellCaster.bind_session(session)`. `params` is `{place: settlement_id, target: building owner or settlement_id, amount: % of the house lost (minimum 1), magnitude, cause, site}`. `submit_deed_for_slot` stamps `agent = PlayerSlots.person_of(slot)`, `slot` and `bubble_seq`, then calls `Chronicle.submit_deed` (`DK_ARSON`/`DS_BURN_BUILDING`). The result is kept in the deed's `chronicle` field and in `chronicle_log`. Tests can set `deed_submit` (a `(slot, action, params) -> Dictionary` callable) instead.

## Edits to shared files (for the PC lead's merge)

| File | Function | Edit and why |
|---|---|---|
| `game/scenes/valley/living_valley.gd` | `_unhandled_input` | The `cast_bolt` branch passes `_valley_spells().element_of(local_slot)` instead of `"arcane"` (the R15 replacement at ~:2287-2290). Four new branches: `spell_slot_1/2/3` → `action_select_spell(0/1/2)`, `spell_radial` → `action_select_spell(-1)` (cycle). |
| `game/scenes/valley/living_valley.gd` | new, next to `action_cast_spell_bolt` | `var _spells`, `var _fire_crew`, `func _valley_spells()` (creates the caster on first use and binds the session, the site plan, ground height, the player slot and `ValleyFireCrew`), and `func action_select_spell(index)`. |
| `game/scenes/valley/living_valley.gd` | `action_cast_spell_bolt` | The default `"arcane"` maps to the slot's element. After the tracer is launched, one line calls `_valley_spells().cast(local_slot, muzzle, aim_point)`. The audio call uses the spell's school and id, and `last_projectile_fired` carries `"spell"`. |
| `game/ai/valley_residents.gd` | class vars, `_tick_agent` | `var external_hold := {}` and an early `return` in `_tick_agent` for held residents. This is the hook for the bucket crew; nothing else changes. |
| `game/combat/ranged_arrow_projectile.gd` | `SPELL_COLORS` | Two new keys, `water` and `charge`. |
| `tools/ci/run_godot_headless_ci.ps1` | core `$godotSuites` | Three rows: `test_valley_spell_matter`, `test_valley_spell_deed`, `test_valley_fire_crew`. |

`valley_world.gd` is not edited. Its 24³ `MatterSim` arson proof (`run_granary_arson_matter_sim`) stays as it is.

## Gates (Linux headless, this machine: 4 cores shared, load average about 10)

Command: `godot --headless --path game --script res://scenes/valley/tests/<test>.gd` (exit code = failures), and the
same rows through `bash tools/ci/run_godot_headless_ci.sh --only test_valley_`.

| Gate | Test | Result |
|---|---|---|
| Soak then shock, no special case | `test_valley_spell_matter` | DRY: the struck resident takes 4.7 hp of shock and the one 0.7 m away takes 0.0. WET (Tide from slot 0 first): both soaked 1.00, and B takes **18.2 hp** through the wet yard. A takes 22.1 > 4.7. B's harm is Storm's (actor 202, slot 1) with Tide (201) as the instrument, and the Wound deed is recorded for slot 1. The grep finds no combo or spell-id logic. |
| A burned door opens a route | `test_valley_spell_matter` | Flame at the shut front door. `route_opened` comes at tick 370, **12.3 s** after the cast, attributed to the caster (`spell.ember_dart`). `MatterWatch.is_open` is true. The Vandalism deed's cause is `{player_slot 0, actor 1, spell.ember_dart, blame_slot 1}`. |
| Cast cost | `test_valley_spell_matter` | Matter step over the **3 s after the cast** (90 steps): median **4.96 ms**, p95 12.94, max 25.05. Gated: the median fits a 30 Hz frame. **Reported, not gated:** 13.3 s after the cast, with the house alight (~11,900 burning cells), the median is 33.7 ms, p95 49.2, max 51.7 (MatterSim alone: median 32.0). Site build: 8.5 to 12.9 s of CPU (prefab 2 to 4 s; the 60 settle ticks wake every brick, about 1,000 to 1,300 of them). |
| Caps and focus | `test_valley_spell_matter` | A cast over `magic.cell_cap = 50` is refused for its slot (`too many cells (929 > 50)`) and touches no cells. The focus radius is 24 m. A site with no player within 60 m does not step. |
| Live prewarm | `test_valley_spell_matter` | The site builds on a worker thread (8.98 s) and is attached on the main thread. A cast while it builds returns at once with no matter effect, and a cast after lands on the site. |
| Spell fire on a building → deed with the player as cause | `test_valley_spell_deed` (**9/9**) | Live `ValleySession` (seed 42). Arson agent = slot 0's actor (7001), person 72057594037928223. Cause = `{player_slot 0, spell.ember_dart, blame_slot 1}` = the cast's slot. The Chronicle accepted `DEED_BURN_BUILDING` (agent = that person, slot 0, place = the valley settlement). Only one burn deed per player per building. |
| NPC firefighting vs a control | `test_valley_fire_crew` (**5/5**) | Two Bold residents fetch and throw (**22 throws**) and the Timid one flees. Nobody acts in the control. The fire burns **382 of 936** woodpile cells with the crew and **442** in the control (86 %). |

`test_valley_spell_matter` passes **23/23** in its first run (24 checks after the "still waking" check was added; see
the final run below). Wall times on this machine: spell_matter 57 s, spell_deed 27 to 47 s, fire_crew 74 s.

### Fire crew: what the numbers say

- **Damp wood smoulders.** The summed hot-spot intensity near the woodpile is *higher* with the crew (231,000 against 196,047): it burns more slowly but for longer. The gate is therefore stated as fuel burned (the damage done), which drops 14 %.
- **Buckets cannot save a burning cottage.** Against the cottage itself, once the door and the front are alight (about 2,000 burning cells by the time the crew starts), the bucket crew makes no measurable difference. Summed intensity over 40 s: 0 residents 2,928,446; 2 Bold 2,979,141 (24 throws); 5 Bold 2,994,341 (58 throws). One bucket is 10 litres, about 44 cells, against thousands of burning cells.
- **Decision 8's organised response needs more than buckets:** wetting the next roof, firebreaks, and the fire warden's spells (MAGIC.md §8). Only the bucket brain exists today, and that work is not in this lane.
- **Bug for the matter owner:** `MatterWatch` keeps a fire's `pos` from its first detection (`_scan_fires` never moves it). Buckets keep landing on the spot where the fire started, not where it burns now.

## Known failures and pre-existing issues

- `test_overhaul_p6b_live_combat` (full profile, not core):
  - **Crash:** two of four runs crashed with signal 11 in a VoxelCraft worker thread (`m4_biome_data.gd:229` `profile` → `voxel_craft_job.gd:139` `_cache_read`). One of those two runs was the **unmodified base** files, so the crash is pre-existing (a thread-safety bug in the craft job's cache read on Linux).
  - **P6B-08 fails on the unmodified base too, and identically:** `wolf1_hp 58.0->58.0 wolf2_hp 46.0->46.0`, 9/10 both with my edits and on base (`living_valley.gd`, `valley_residents.gd` and `ranged_arrow_projectile.gd` checked out from `528b684`). Neither the arrow nor the staff tracer damages the wolf headless, so the failure is pre-existing and not about magic.
- `tools/ci/data_tools_ci.sh` fails only on `fork_drift doc check` (`docs/FORK_DRIFT.md` summary stale: 3 new
  GDScript files). Per the PC lead's decision, the refresh is **not committed**; the lead regenerates it at merge.

## Frames owed (the PC lead renders these)

The cottage is `cottage_nw`: site plan pos (-27.0, 11.5), quarter-turn 1, so its front faces world **+X**. With
ground height `h` there, the door centre is about world **(-25.2, h + 1.44, 10.3)**. All frames are live in the
valley, with the spell staff equipped (weapon slot 4).

| # | Shot | Camera | In-game time | What must be visible |
|---|---|---|---|---|
| F1 | Spell choice and tracers | TP camera behind the player at (-19.0, h + 1.7, 10.3), looking at the door | 18:30 | The "Spell: Tide" toast after `spell_slot_2`. One frame each of Flame (orange), Tide (blue) and Storm (pale blue) tracers in flight toward the door. |
| F2 | The fire spreading | Same camera | 18:30, frames at cast +3 s, +12 s, +30 s | +3 s: flames on the lower door leaf and embers, with fire light on the yard. +12 s: the doorway open (charred stubs, ash on the sill). +30 s: fire up the front frame into the thatch, with smoke. **The static town mesh must not draw over the simulated cottage** (see PC-lead actions). |
| F3 | The bucket response | Wider camera at (-17.0, h + 3.0, 4.0) looking at (-24.5, h + 0.8, 10.0), so the yard, the door and the water butt are in frame | 12:00 on a market day (the most residents out); Flame cast at the door; frames at cast +22 s and +30 s (live delay 20 s) | Residents walking from the butt to the door. One throwing, with water splashing at the door. One fleeing. Their schedule poses suspended while they are held. |
| F4 | Soak then shock | Two residents standing about 0.7 m apart in the yard; camera 4 m away at chest height | 12:00 | Tide soak (wet sheen and puddle), then Storm: an arc from one resident to the other. |
| F5 | Perf during a cast (`perf_budget`) | F2 camera with the perf overlay / `route_perf` on | 18:30 | Frame time and `ValleySpellCaster.perf_report()` (matter step ms) at cast +1 s, +3 s, +15 s and +30 s. Also the frame-time spike, if any, when the site attaches after its worker-thread build (the player walking toward the cottage with the staff out). Headless reference: median step 4.96 ms in the first 3 s and 33.7 ms at 13 s on this 4-core shared box (M0_PERF measured 76 ms/tick for a fully involved house on the PC). |

## PC-lead actions

1. **The cottage is drawn twice.** The valley's merged town mesh (`VoxelOverworld._build_dressing`, per 64 m cell) still draws the cottage after its MatterSim site wakes. The site's `MatterView` draws the simulated cottage over the same voxels, so a burnt wall still shows the static one. Rebuild that cell's batch without the site (or hide the site's prefab) while a site is live. This is world/town code, which the PC lead owns.
2. **Spell HUD.** The choice is shown with `hud.show_toast` only. A spell slot or radial in the HUD is UI work (PC lead).
3. **`cast_touch` (H) in the valley.** It clashes with `debug_toggle_hints` (H). Pick a binding, or gate the hints key behind dev shortcuts.
4. **Residents walk straight lines** while the crew holds them (FireResponse walks bodies without `TownNav`). In the yard that is fine; for a house deep in a lane it needs nav.
5. **Perf.** The first matter step after a site attaches, and a fully involved house (33 to 50 ms headless here), are WS9 territory. The degrade ladder in `budgets.json` (radius ×0.8 above 22 ms p95 …) is not implemented.
6. **ws5-deeds binding** (one line, see "Deed path"): `_spells.deed_sink = _deeds_presenter().on_matter_deed`.

## Final gate run (merged head: integration `799aa17` + this lane)

- `bash tools/ci/run_godot_headless_ci.sh`: **29/30 in one pass.**
  - All five Python checks pass: `input_lint --strict-raw`, `raw_rng_lint`, `mouse_capture_lint`, `shortcut_clash_lint` and `verify_release_readiness --strict`. So does `lint_player_singleton`.
  - `test_release_readiness` was killed (exit 137, out of memory on this shared box). It **PASSES on its own rerun** (`--only test_release_readiness`, 305 s).
  - The three WS6 rows:
    - `test_valley_spell_matter` **24/24**. Cast window: median 3.14 ms, p95 8.64, max 18.67. Fire window at 13.3 s: median 28.95 ms, p95 41.0.
    - `test_valley_spell_deed` **10/10**, including the ws5 `on_matter_deed` field check.
    - `test_valley_fire_crew` **5/5** (382 cells burned against 442; 22 throws; 2 fighters).
- `bash tools/ci/data_tools_ci.sh`: 54 PASS, 1 FAIL. The failure is `fork_drift doc check` only (FORK_DRIFT.md is stale by 3 new files), which is expected and not refreshed, per the lead.
- `bash tools/ci/overhaul_checks_ci.sh`: exit 0. Its gates are report-only, and `road_vignettes` FAIL is pre-existing world content.

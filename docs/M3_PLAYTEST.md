# M3 Playable Hamlet Release (`m3-0.1`) — Playtest Guide

**Launch:** Unzip `REALM_M3_Hamlet_win64.zip` anywhere (including paths with spaces) and double-click **`REALM_M3_Hamlet.exe`**. Keep the bundled `data/` folder beside the `.exe` (or set `REALM_DATA_DIR`).

**Featured Settlement:** **Belorgard** (`old_empire`, Chronicle seed `1`, settlement `#4`, `pine_upland` biome, `imperial` culture, 40 years of simulated history, 20 lots, 3 roads).

---

## Controls

| Key | Action |
|---|---|
| `WASD` | Move |
| `Mouse` | Look (1st / 3rd person) |
| `Shift` | Sprint |
| `Space` | Jump |
| `C` / `Ctrl` | Crouch |
| `V` | Toggle 1st-person / 3rd-person over-the-shoulder camera |
| `Mouse Wheel` | Zoom 3rd-person camera distance |
| `T` | Cycle time of day (`Morning Home` -> `Morning Commute` -> `Work Hours` -> `Market Green`) |
| `F5` | Toggle Chronicle history (`CTL — No Fire` vs `IGN — Year-20 Fire`) |
| `H` | Toggle HUD hotkey hints |
| `Esc` | Open / close Pause & Help Menu (Resume, Toggle History, Cycle Time, Toggle Camera, Quit) |

Optional CLI launch flags (after `--`):

```powershell
# Default Belorgard (CTL, no fire)
.\REALM_M3_Hamlet.exe

# Launch directly into Belorgard Year-20 Fire history (IGN)
.\REALM_M3_Hamlet.exe -- ignite=20

# Launch an alternate Chronicle seed (auto-selects a dense-stampable hamlet, e.g. Pellunbrook s34 on seed 2)
.\REALM_M3_Hamlet.exe -- seed=2

# Headless live-player verification sweep
.\REALM_M3_Hamlet.exe --headless --fixed-fps 60 -- --test-sweep seed=1 ignite=-1 seconds=30

# Capture a settled windowed screenshot and exit
.\REALM_M3_Hamlet.exe -- --shot=C:\path\to\belorgard.png
```

---

## What to Explore in Belorgard

1. **Control (`CTL`) vs Year-20 Fire (`IGN`) — press `F5` (or use the `Esc` menu):**
   - **Control (`CTL`, default):** 20 lots with 15 `CottageGrammar` dwellings, intact timber barn (slot 7), 10 living households + 3 Chronicle notables (**31 living villagers**), and striped-awning market stalls around the central well.
   - **Year-20 Fire (`IGN`, press `F5`):** A brief loading notice appears while Belorgard rebuilds on the exact same terrain and seed with a Year-20 fire (`intensity=200, delay_h=6`) followed by 20 years of recovery: `10/20` lots change (`3,003,964` changed voxels), slot 7 stands as a charred, open-walled burned barn ruin, `6` lots are rebuilt/upgraded dwellings (including slot 8's rebuilt 2-storey house), abandoned lots rise (`8 -> 13`), population drops to 5 surviving households + 3 notables (**18 living villagers**, **49 residents across both histories**), and `16/17` surviving villagers reroute their daily work commutes away from burned ruins (`11` changed workplaces).
2. **49 Living Villagers with Daily Schedules — press `T`:**
   - Every resident is a physical `HamletNpcActor` (`CharacterBody3D`, `ACTOR_LAYER`) generated deterministically from Chronicle households (`lineage_seed = owner`, so kin share recognizable facial and garment traits) plus living Chronicle notables.
   - Press `T` to step through **Morning Home (`0.05`)**, **Morning Commute (`0.22`)**, **Work Hours (`0.35`)**, and **Market Green (`0.72`)** — watch villagers emerge from cottages, walk along graded roads and village lanes (`86.0%` CTL / `94.3%` IGN road+walk share), work at active non-abandoned yards/stalls/barns, gather around the village green well and stalls, sit on radial wooden benches, and step laterally aside (`SCALE.md` §10 N1 make-way) when you approach in lanes or doorways.
3. **Enterable Furnished 1- and 2-Storey Cottages:**
   - Every standing and rebuilt dwelling has an open front doorway leading straight into a warmly lit (`HamletWorld` hearth + upper-loft lighting), furnished interior (hearth, tables, chairs, shelves, and beds matched to household size).
   - Multi-storey cottages (such as slot 8 beside the east lane) feature wide walkable boxed timber stairs (`W >= 16` voxels) leading up to furnished upper lofts; press `V` to try the collision-swept 3rd-person camera on streets, doorways, and stairs.

---

## Portable Data Root & Fail-Fast Behavior

`spikes/hamlet/core/hamlet_data_root.gd` resolves `data/` in strict priority order:
1. `REALM_DATA_DIR` environment variable override
2. `<executable directory>/data` (portable standalone release zip)
3. `<res://>/../../data` (repository checkout)
4. `res://data`

If `data/` is missing or incomplete (lacking `config/`, `cultures/`, `biomes/`, or required JSON files), the executable logs a clear one-line error to stderr, exits cleanly with code `2` and `0` `SCRIPT ERROR` lines in headless mode, and shows an on-screen error modal with a **Quit to Desktop** button in windowed mode.

---

## Verified Automated Gates & Exported Sweep Numbers (2026-12-12)

### Exported Standalone Verification (unzipped into `unzip test path\REALM_M3_Hamlet\`)

| Run | Settlement | Buildings / Residents | Tour & Distance | Falls / Respawns / NaN / Uncovered | Frame Time (med / p99 / worst) | Result |
|---|---|---:|---|---|---|---:|
| Boot check (`--check-boot`) | — | `chronicle=ok`, `voxel=ok`, `nav=ok` | portable `data/` beside exe | — | — | **PASS** (exit 0) |
| CTL sweep (`seed=1 ignite=-1 seconds=30`) | Belorgard (`s4`) | `20` / `31` | `97.5 m`, green + cottage slot 4 entered + return + lane | `0 / 0 / 0 / 0` | `20.95 / 43.74 / 50.15 ms` | **PASS** (exit 0) |
| IGN Fire sweep (`seed=1 ignite=20 seconds=30`) | Belorgard (`s4`) | `20` / `18` | `98.2 m`, green + cottage slot 4 entered + return + lane | `0 / 0 / 0 / 0` | `11.32 / 25.86 / 35.33 ms` | **PASS** (exit 0) |
| Alt seed sweep (`seed=2 ignite=-1 seconds=30`) | Pellunbrook (`s34`) | `23` / `50` | `95.0 m`, green + cottage slot 8 entered + return + lane | `0 / 0 / 0 / 0` | `48.27 / 69.58 / 83.86 ms` | **PASS** (exit 0) |
| Missing-data negative control (`no data test\`) | — | — | prints `"missing data/ folder"`, `0` `SCRIPT ERROR` | — | — | **PASS** (exit 2) |
| Partial-collision negative control (`legacy`) | Belorgard (`s4`) | `20` / `31` | `26.0 m`, `return_green` & `lane` unreached | `661 / 0 / 0 / 676` | `16.67 / 19.54 / 24.60 ms` | **FAIL as intended** (exit 1) |
| Windowed screenshots (`--shot=...`, CTL & IGN) | Belorgard (`s4`) | `31` CTL / `18` IGN | `1600×900` Vulkan Forward+ visually inspected | — | — | **PASS** (exit 0) |

### Repository Regression & Release Feature Suites

- `spikes/hamlet/tests/test_m3_release.gd`: **3/3 PASS** (`R1_portable_data_root`, `R2_demo_ux_pause_and_history`, `R3_alt_seed_auto_hamlet`, 3/3 negative controls caught, exit 0).
- `spikes/hamlet/tests/test_hamlet_fall.gd`: **PASS** (`0` falls, `0` respawns, `0/36,608` missing columns across `572` chunks, `20/20` doors, `2p_det=true`, `90.8 s`); `legacy` control **FAIL AS INTENDED** (`36,188` falls, `36,032` missing columns, `78.3 s`).
- `spikes/hamlet/tests/test_hamlet_integrated.gd`: **14/14 PASS** + 14/14 negative controls (`755.4 s`, byte-identical determinism hashes `vox=0298095921`, `res=556f115339`, `nav=4712167608932019388`, `sch=c7c8cda5ff`; `I7` scanned `122` runtime scripts recursively with `0` player-singleton / global-RNG hits; `I14` demo boot `31` NPCs, `35` interior lights, `0` falls).

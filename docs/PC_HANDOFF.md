# RealmGDX: consolidated handoff for the PC lead (2026-12-21)

> **Update 2026-12-21, evening (PC lead).** The merge gate (section 2) is cleared: `claude/duet-stage3` is in
> `claude/overhaul-integration` with both Windows chronicle DLLs rebuilt (goldens 6/6 and 18/18 on Linux and Windows).
> Fixed on the way: the war decree's words and its Realm Ledger button; every midnight, journey and deed advanced the
> Chronicle twice its days; a stall blocked the guild waystone. G34 fails on Windows too (the inn arrival spot stands in
> a table; being fixed). Running now: PC lanes `prod-{people,weapons,look,perf,ui-review,dungeons,worldgen2,creatures,
> items,motion}` and `gate-fixes`; cloud sessions R, P, V, X, Y, W, N, T (briefs and status on `claude/cloud-hub`), whose
> finished work session Z is merging into `claude/cloud-z-all`. Take that branch next: rebuild the DLLs, photograph
> `docs/cloud/z/PHOTOS.md`, merge.

One entry point for the local PC Claude lead after Stage 3. It says where every branch stands, what to do first, what
only the PC can do, and what is left on the road to the full production game. It does not repeat the long documents;
it tells you which section of each to read and in what order.

## Now (2026-12-22, 05:20 ET): read this before section 1, which describes 21 December

**Integration is `b033b701`.** On it since Stage 3 (`4f99e8ed`): UI, combat, people, thirteen kinds of site dungeon, the inn, items (one inventory, `ItemLedger`), the bestiary's bodies, the illustrated codex, walking with planted feet, towns with walls, gates and streets, far houses, and autosaves written behind play. Full core list on Linux: 188 of 193; the five were compared with the version before: two old failures (repaired since in `2307b8aa`), two that fail only under load, one timing limit that the old version misses as well.
**Never set `SceneTree.physics_interpolation` while the world stands** (`f1041703`: every tree on the village square, all headless tests green). Look at frames before every push of this branch: `first_look.gd` and `capture_contact_sheet.gd`.

**Next on `claude/trial-stage3`:** a ruler's journey can be saved (`DIRV`), the voxel library's exit crash, saves proved against kills and damaged files, combat round five. After it: motion (`claude/prod-motion-ticks-2`), the two freezes with the country on (`claude/look-voxel-crash-fix` `c73fa675`), wider dungeons (`claude/prod-dungeons`), `claude/scrub-local-paths`, `claude/prod-perf-typed-2`, `claude/prod-perf-graphics`, then `claude/prod-look` (water, terrain) and `claude/prod-nature` on top of it.

**The country beyond the valley is still off by default** (`REALM_REGION=1`). It goes on when a ten-minute ride through two towns shows no long frames, the triangles on rock steps are gone and a release export starts with a cold and a warm cache.

**The engine race.** Godot at our commit writes an untyped operator's signature before its function pointer (`gdscript_vm.cpp`, `OPCODE_OPERATOR`); two threads running such a line for the first time can crash or read a wrong value. Release builds are hit in more places than debug builds (whole-number `/` and `%`, `object == null`), so no test sees it. Answer: typed worker code with `tools/op_lint`, and a patched release template built from source (`tools/engine/`), in work.

**Cloud:** `docs/cloud/AUDIT1_ORDERS.md` on `claude/cloud-hub` rules the cloud lanes: repair what QA's six players broke before adding anything. Z merges the repairs into `claude/cloud-z-all`; its `chronicle/` differs from integration, so rebuild the DLLs when that tree comes over. Test runners: ask with `docs/cloud/gate/REQ_*.md`.

**Public repository:** `tools/public_lint` (on `claude/scrub-local-paths`) fails on any home folder with a name in it.

## 0. Read in this order

1. **This file** (start to end).
2. `docs/VISION.md`: the owner's north star. Section 2 and 2.1 are binding design rules (regulated, disruptable,
   bounded systems; bands hold quiet times, crises swing and recover; the player matters but is not a god). Section 5
   is the per-pillar status table.
3. `docs/CLAUDE_RESUME_HANDOFF.md` section 1-2 (owner decisions, modularity contract), section 5 (Phase A ship
   gate), section 6 (Phase B milestones B1-B9) and section 7 (PC guardrails: worktrees, `render.lock`, per-worktree
   `user://`, no `git stash`, DLL rebuilds in WSL). Its Stage 3 block at the top is regenerated from the same state as
   section 4 below.
4. `docs/CLOUD_DUET_HANDOFF.md` section 0.S3, 5.1.S3 and 6.S3: each Stage 3 milestone's files, tests and flags.
5. `docs/WORLD_VITALITY.md`: the 300-year soak runs and the Rise and fall table.
6. `docs/CLAUDE_VISUAL_HOOKUP_MAP.md` section 0 (visual deferral map) when you start the GPU passes.

## 1. Where everything stands

| Branch | Tip | State | What to do |
| --- | --- | --- | --- |
| `main` | `6fac1e09` | untouched since 2026-12-15 | Merge into it only at the Phase A ship gate (`CLAUDE_RESUME_HANDOFF.md` section 5). |
| `claude/overhaul-integration` | `4ad73788` | Stage 1 skeleton (code `2ce45991`) + docs syncs | The integration line. Merge `claude/duet-stage3` into it (section 2). |
| `claude/duet-stage3` | see `docs/cloud/STATUS_DUET.md` on `claude/cloud-hub` (C22 code `231a8e35`) | Stage 3 cloud work C1-C22, tested on Linux | `git merge-tree` against integration: **0 conflicts** (2026-12-21). Merge gate: the Windows chronicle DLL rebuild. |
| `claude/duet-l-all-wired` + `claude/cloud-d-shape` | `b02b7570` + `dd822de8` | world look/terrain, 0 conflicts vs `2ce45991` | Needs the Windows `realm_voxel` ABI-3 DLL rebuild and GPU review of 2 look/terrain gates. |
| `claude/prod-people` | `72975dc3` | ON HOLD, gates `main` | 6 GPU defects logged 2026-12-19 in the lane's request notes on the PC (tool prop sizes, smith gown vs apron, pale hands on darker skins, sleeve mismatch, an elder's patchy white hair, outrider eyes shut) + 3 hero hand failures in `test_figure_sculpt.gd`. |
| `claude/prod-perf` | `29eaa789` | 1 conflict (`region_sites.gd`) | `.import` tracking ruling + GPU A/B instancing shots before `REALM_MERGED_CRAFT`. |
| `claude/prod-worldgen` | `596c18c4` | WIP, 19 conflicts | Start from Cloud's `claude/duet-worldgen-rebase` (`9bf18b5e`); `start.place` re-appended at the schema's end, then DLL rebuild + GPU start/wall frames. |
| `test_weapon_fit.gd` | on integration | 10/786 3P pose misses | PC lane `weapons`, with GPU swing frames. |
| `claude/cloud-hub` | mailbox | `docs/cloud/STATUS_DUET.md` | Where cloud sessions report; write `docs/cloud/INBOX_<lane>.md` to hand them work. |

Ignore `origin/claude/cloud-b-ws6b` (stale). Older `claude/duet-*` branches (`-integration`, `-viewmodels`,
`-config-reach`, `-d-entrances`, `-k-dungeons`, `-f-settlements`) were merged or superseded by Stage 3; see
`CLOUD_DUET_HANDOFF.md` section 2 before deleting any.

## 2. Do first: the merge gate

1. In WSL (the master handoff's section 7 says how), check out `claude/duet-stage3` and rebuild **both**
   `game/bin/chronicle.windows.template_debug.x86_64.dll` and `..._release...` from `chronicle/`. The old DLLs refuse
   the 324-knob schema (since C16) and lack the war decree binding (`war_targets`, C21) and the hand rebuild (C22).
2. Run `chronicle/tests/goldens.sh` and `goldens_long.sh` with `CLI=` the Windows build: 6/6 and 18/18 must match the
   Linux hashes in `chronicle/tests/goldens/` (unchanged by C21 and C22).
3. `"$GODOT" --headless --import --path game` (new class_names: `TownPressure`, and earlier Stage 3 classes).
4. Windows suites that prove the merge: `tests/config_live/test_world_living_politics.gd`,
   `test_world_living_economy.gd`, `world/realm/tests/test_ruler_war.gd`,
   `scenes/valley/tests/test_valley_town_crisis.gd`, `tests/world/test_valley_vitality.gd`,
   `world/realm/tests/test_directive_desk_live.gd`, `tests/test_unified_playable_audit.gd`, then
   `tools/ci/run_godot_headless_ci.ps1 -Profile core` and `bash tools/ci/data_tools_ci.sh` (70/70) and
   `overhaul_checks_ci.sh` (69/69).
5. Merge `claude/duet-stage3` into `claude/overhaul-integration` (your usual lane merge script, if you use one), push, then rebuild the
   release package and run the exported-EXE smoke (it expects `input=130/130`).

Known failures that are not Stage 3's: `people/tests/test_crime_chain.gd` 4 checks (sight line, a rumour to Rusk),
`slice_ws2 test_first_ten_minutes` TM04 (gallows line of sight), `test_grand_full_game_e2e` G34 (inn camera 2.25 m,
Linux only). (`chronicle world_sites_test`'s "10 v2 failures" were the binary run from the repository root; fixed by cloud V,
`claude/cloud-v-work`: run `bash chronicle/tests/world_sites.sh`.)

## 3. What Stage 3 built (cloud, Linux, 2026-12-20/21)

All on `claude/duet-stage3`, each with tests (counts in `CLOUD_DUET_HANDOFF.md` section 6.S3):

- **C1-C9, the polished slice:** Realm Ledger (22 pages in the `UI_STYLE.md` look), 14 screens scrubbed of developer
  wording, Site Dungeons mounted in the valley with occupants and water, the three S10 spell items, one natural Cast
  key, no hints toggle, Mod Manager and Pursuits pages, Realm Ledger in the pause menu, developer keys and F12 hidden
  in release builds.
- **C10-C13, the vision and how a journey begins:** `docs/VISION.md` and the world vitality soak; living politics on
  every map; take over anyone alive where you begin (ruler to beggar); six ways to begin in New Journey.
- **C14-C16:** six ready-made characters; a take-over arrives as "Your Place"; a living economy (per-good stores,
  glutted trades switch, on by default in New Journey).
- **C17-C19:** the v2 map holds the living stores (3 of 6 presets in band); a player's first year as a soak cause;
  60 days of the walked town as a test.
- **C20:** opinions of the player fade slowly; killings, fires and rescues keep half their weight.
- **C21:** deeds carry by standing (fame, office, wealth, notables' regard; a ruler's deed reaches the court); a ruler
  can declare war on a bordering realm from the war-council table.
- **C22:** towns swing hard in crises and recover. `TownPressure` turns the Chronicle's own settlement (siege, fire,
  ruins, famine, war, hunger, unrest, plenty) into the walked town's mood: it lands in about a day and lifts over
  about a week. In the living economy a town with no timber to buy rebuilds burnt houses by hand (Belorgard used to
  keep 10 ruined houses forever). A ruler's war is now held to the extremes bands, not the small-cause band.

## 4. Only the PC can do these (Stage 3's flags)

<!-- Keep in step with /home/user/duet/state.json pc_gaps (rendered into CLAUDE_RESUME_HANDOFF's Stage 3 block). -->

1. **Merge gate:** section 2.
2. **Decision, world scale:** the region (several settlements round Belorgard) runs only with `REALM_REGION=1`.
   Turning it on makes 19 more New Journey settings change the walked world (`python3 tools/config_reach/config_reach.py
   report`, section pending). Needs Vulkan frames and the windowed perf probe first. Twelve look knobs are unread
   (`content.storeys_max`, `content.clutter`, `content.flora_density`, `content.age_bias`, `content.variety`,
   `culture.style_spread`, `culture.biome_adaptation`, `settlement.district_contrast`, `world.poi_density`,
   `biomes.overlay_rate`, `people.uniqueness_strictness`, `combat.helmet_vision`): wire them only with frames to judge.
3. **GPU screenshots (1080p and 2560x1080, all three materials):** every Realm Ledger page and its badge glyphs (EB
   Garamond / Cinzel, else bundle a fallback), Pursuits chapter, title Mod Manager, pause menu entry, New Journey's
   "How you want to begin" row, the origin page's take-over cards, the Your Place panel, the creator's Ready-made row
   and six faces, the war-council table's war choices, the 14 scrubbed screens' headers and the World Codex entries.
4. **GPU review:** site dungeon levels (mesh, materials, lights, occupants' rigs and placement, pool water) and the
   1-3 s main-thread build of a level that was not prefetched.
5. **GPU review:** slice gate S10 frames (fire spread, bucket response, perf during a cast) and the 1.8 m
   touch-vs-bolt reach by feel in first and third person.
6. **Windows checks:** release export shows no developer keys on the Controls page and F12 does nothing; G34 on
   Windows.
7. **Held branches:** section 1 rows for `duet-l-all-wired`/`cloud-d-shape`, `prod-people`, `prod-perf`,
   `prod-worldgen`, `test_weapon_fit`.

Nothing Stage 3 rendered was signed off on a GPU; anything rendered under `llvmpipe` is labelled
`llvmpipe / NOT GPU-verified`.

## 5. The rest of the road to the full game

The milestone plan is `CLAUDE_RESUME_HANDOFF.md` section 5 (Phase A: judge the PC lanes, visual bar, 12-shot
contact sheet, `OVERHAUL_CHECKS_STRICT=1`, certified release, merge to `main`) and section 6 (Phase B: B1 2 km
valley and live config, B2 M7 progression/factions/property/companions/crafting/law, B3 M8 4 km world, kingdoms,
sieges, travel, B4 M9 magic and directional combat, B5 second theme gate, B6 M11 livelihoods and survival, B7 M12
structures/culture/biome breadth, B8 M13 mounts, sailing, sculpting, modding SDK, B9 M14 ship quality and 1.0).
Every milestone ships live-playable in the release EXE with GPU captures and perf budgets (`<= 350` draw calls,
`>= 60` FPS 1% lows at 1080p High).

What Stage 3 changes in that plan:

- **Already done headless (needs only the GPU look):** B8's in-game Mod Manager screen (C5); B2's ruler verbs now
  include war (C21); P2/P4's ways to begin and take-overs (C12-C15); P8's living economy (C16); levers to overturn a
  ruler, scaled by standing (`claude/cloud-r-plot`: `OP_P_PLOT`, SIM_CONTRACT §20.12, the war-council table's plots
  page; `chronicle/` changed, so the Windows DLLs must be rebuilt before it runs on the PC).
- **Open design gaps found by the soak and the town tests (cloud-able, see section 6):**
  - Kingdoms rise and fall (C23, cloud R, `WORLD_VITALITY.md` run F): with `politics.model = living` a small realm
    has six legible roads up (leagues against the strongest, a conquest's momentum, an able or beloved ruler, claims
    and unions by marriage, rich towns' hired swords, a breakaway that keeps going), each with a loop back and its
    cause in `why()`. All 6 presets hold every band; the per-realm rise target (a quarter to a half of runs) is met
    in dark_age and shattered_provinces, not yet in old_empire and frontier_colonies (too often, as before),
    free_cities (6 of 10) or daggerfall_classic (2 of 10). **`chronicle/` changed (sys_politics, apply, core_tokens:
    `OP_LEAGUE`, `TK_LEAGUE`; theme; gdx story text): rebuild the Windows `chronicle` DLLs (debug and release).**
    Goldens unchanged (classic and v2 politics untouched).
  - Done on `claude/cloud-r-plot` (2026-12-21): the player can overturn a ruler, scaled by standing (start or join a
    plot, back a claimant, win the court by persuasion or a gift, strike for the seat of the same realm, raise a
    rising, expose a plot for favour; failure brings the gallows, a year in prison, or exile with a price on the
    head). Still open: in the soak a lord of standing 2 never takes a cohesive realm's seat; whether a great lord's
    way to standing 3 (fame, office, wealth, friends) is reachable in play is for the owner to judge on the PC.
  - The walked town now feels a crisis (`PersonStore.town_reasons`), but barks and dialogue do not yet name it
    ("the granary burned", "the siege"); faces show mood already.
  - The v2 map: done on `claude/cloud-v-work` (cloud V): 6 of 6 presets within every band with living politics and
    economy (`WORLD_VITALITY.md` run F), world_sites_test fixed, organic map sheets to judge in
    `docs/prod/worldgen/pics/`. The default flips after the PC judges the frames.
  - A long-play soak of the walked valley's own layer (P9, P10).
- **PC-only in Phase B:** every visual, rig, animation, VFX, shader, lighting, camera and audio-balance item; the
  region/streaming default; Windows DLLs; release builds; perf on the RX 9070 XT.

## 6. Working hands-free at full capacity

- **Lanes:** keep the master handoff's worktree-per-lane model (section 7). A sensible split for Phase A:
  (1) merge gate + integration + release, (2) people/faces (`prod-people`), (3) weapons/combat feel
  (`test_weapon_fit`, combat-anim), (4) world look (`duet-l-all-wired` + `cloud-d-shape` + `prod-worldgen`),
  (5) perf (`prod-perf`, draw calls, streaming), (6) UI GPU screenshots of section 4 item 3, (7) site dungeons and S10
  frames. One windowed Godot at a time (`render.lock`); headless runs in parallel.
- **Cloud help:** cloud sessions run Linux headless Godot 4.8-beta5 and the Chronicle CLI, with no GPU and no Windows
  DLLs. Hand them pure GDScript, data, Chronicle C++ source, tests and soaks: the open design gaps in section 5, the
  v2 fixes, config wiring proven headless, and test triage. Write the brief to `docs/cloud/INBOX_<lane>.md` on
  `claude/cloud-hub`; they report in `docs/cloud/STATUS_<lane>.md` and push `claude/<lane>` branches for you to
  merge after a Windows DLL rebuild when `chronicle/` changed.
- **Invariants every lane keeps:** `MULTIPLAYER_READY` (per-slot only), `raw_rng_lint check` 0, no
  `var_to_bytes`/`store_var` in owned scripts, `theme_lint check` 0 T01 at baseline 13067 (fantasy words like
  "crown" or "coin" belong in theme data; say "ruler"), `l10n_lint --strict` 0/0, `input_lint --strict-raw` 0,
  0 SCRIPT ERROR, 0 orphans, `data_tools_ci.sh` 70/70, `overhaul_checks_ci.sh` 69/69, goldens unchanged unless blessed
  with a reason in `chronicle/tests/goldens/CHANGELOG.md`, `docs/FORK_DRIFT.md` refreshed.
- **Public repo hygiene:** commit as `LeviticusFigglebottom` with the noreply address, stage files by name (never
  `git add -A`), no secrets, personal data or local paths, delete stray `.uid`/`.import` files, never force-push,
  never touch `reference/`, `.wslconfig`, `docs/OFFLOAD_JOBS.md`, `analysis/ghidra`.
- **Honest GPU rule:** never sign off a look without Vulkan frames; label any `llvmpipe` render
  `llvmpipe / NOT GPU-verified`.
- **Keep the handoffs current** at every merge: this file, the master handoff's top block, `STATUS_DUET.md`, and
  `VISION.md` section 5.

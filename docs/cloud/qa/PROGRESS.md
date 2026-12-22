# QA audit: progress of the lanes (cloud QA, 2026-12-22 ~07:45 UTC)

Sources: `git ls-tree origin/claude/cloud-hub docs/cloud/`, every `STATUS_<X>.md` and `INBOX_<X>.md` on the hub,
`git for-each-ref` on all 274 remote branches (commit times in UTC), and `git rev-list --count` between branches.
I did not run Godot, so the lanes' gate numbers are quoted from their own reports and not re-run.

## Verdict

| Area | Grade | One line |
|---|---|---|
| Throughput of the lanes | **B** | Most lanes since 12-21 delivered what their briefs asked for, with tests, in about 10 hours each |
| Merge hygiene | **D** | `main` is 7 days and ~2,200 commits behind. `cloud-z-all` lacks the tree fix and has the bug. 89 of 274 branches carry unmerged commits, and L's whole lane (71-78 commits) is stranded |
| Player reach | **D** | The country round Belorgard is behind `REALM_REGION=1`, so K, L, D, S, DB (and T's pack biomes) cannot be reached from New Journey. 112k lines of "pillar" sims answer only the dev console |
| Overlap and coordination | **D** | 4 courts, 2 road-encounter directors, 4 rumour stores, 4-5 skill systems; four lanes started today (CT, DB, MQ, SK) on ground that others already hold |
| Honesty of status reports | **C** | Gate numbers are detailed and mostly consistent. Self-reported clock times are wrong (up to +10 h), and "READY" means "ready on my branch", not "ready on the merge" |
| Spend on things no player sees | **D** | 614 test files (255k lines), 109 capture/showcase scripts, 45 lint tools, 56k lines of Markdown; soak and vitality tuning of a world the player sees mostly through notices |

---

## Branch staleness (the merge branches)

| From → to | Commits in "to" not in "from" |
|---|---|
| `main` → `overhaul-integration` | 1,926 |
| `main` → `cloud-u-all` / `cloud-z-all` / `cloud-qa-audit` | 2,127 / 2,153 / 2,196 |
| `overhaul-integration` → `cloud-u-all` / `cloud-z-all` | 267 / 228 |
| `cloud-u-all` → `cloud-z-all` | 66 |
| `cloud-z-all` → `cloud-u-all` | 40 |
| `cloud-z-all` → `overhaul-integration` | **1: `ae62fb98` "TickSmooth off: the tree's physics interpolation piled every MultiMesh tree on the square"** |

`origin/main` was last touched on 2026-12-15 (`6fac1e09`). Nobody plays or clones `main`.

---

## Findings

**1. `cloud-z-all` ships the "every tree on the square" bug. Lane: Z (now).** z-all merged `f1041703` at 07:05 UTC
(`fb72922f "Merge claude/overhaul-integration (f1041703) into cloud-z-all"`) but not `ae62fb98`, the fix. INBOX_T and
INBOX_U (02:15 ET) say "use ae62fb98, not f1041703 ... never set SceneTree.physics_interpolation while the world stands",
and headless tests cannot see the bug. Each branch, checked with `git merge-base --is-ancestor`:
- has the bug, not the fix: `cloud-z-all`;
- has both (fine): `cloud-ct-work`, `cloud-mq-frame`, `cloud-db-*`, `cloud-qa-audit`;
- has neither (fine until they merge z-all): `cloud-u-all`, `cloud-sk-trees`, `cloud-s-blueprints`, `cloud-t-merge`,
  `cloud-w-looks`.
Z: merge `overhaul-integration` again before anyone else bases on z-all.

**2. The country is off by default. About six lanes built content no New Journey can reach. Lanes: lead + PC.**
`game/scenes/valley/valley_world.gd:222-223` `region_on()` returns `OS.get_environment("REALM_REGION") == "1"`, and so does
`game/scenes/menu/journey_places.gd:88`. Behind this switch: K site dungeons, L biomes/landforms/POIs/roadside, D
paging and far country, S blueprints and puzzles, DB (it says so: STATUS_DB "Decision asked of the lead now"), and
T's pack biomes ("reach the ground only with REALM_REGION=1"). The PC branch `prod-look-default-on` (24cec83d, "The
country round Belorgard is on by default") has 133 commits not in this tree. Merging it, or not, is the single
biggest reach decision open. Until it is made, DB should not add bosses and loot that nobody meets.

**3. Lane L is stranded, and nobody has picked it up. Lanes: lead / PC.** `cloud-l-all` has 71 commits and
`duet-l-all-wired` has 78 commits that are not in any merge branch. Last activity 12-18 15:53 and 12-20 13:50. STATUS_L
still shows part 5 fauna "running (subagent)", so that session died mid-part. INBOX_L 12-19 21:40 ET: "kept on its own
branch for the returning PC Claude lead (... 2 open look/terrain gates: looks borders 10/17 m, badlands 43%)". Merge it
with the region switch (finding 2) or cut it. Today it is two days of biome, flora and POI work behind a switch,
on a branch drifting further from integration.

**4. The older lanes are idle, and their inboxes hold messages they will never read. Lanes: C, D, F, K, L, M (and B, E, G, H, I).**

| Lane | Owns | Last activity (UTC) | State | Unmerged | Inbox after last status |
|---|---|---|---|---|---|
| B | integration, pad, classes, combat sys | 12-16 11:02 | idle/done | 0 | INBOX_B 12-16, no reply needed |
| C | headless verify, packs, theme audit, config | 12-18 15:50 | idle; `c-verify` "restarting" never finished | c-verify 55, c-integ-fix 40, c-old-verify 17 | 6 "integration is now ..." notices (12-18..12-19), none acted on |
| D | paged 2x2 km valley, far country | 12-18 15:52 | idle; `d-shape` READY, never merged; `d-entrances` "not ready until W1 understood" | d-shape 27 | 4 notices, none acted on |
| F | many settlements | 12-18 15:52 | done (merged) | 0 | 4 notices |
| K | site dungeons | 12-18 15:38 | done (merged) | 0 | 4 notices |
| L | biomes, POIs | 12-18 15:53 | **stuck/abandoned mid-part** | 71-78 | 4 notices |
| M | economy felt, realm watch, war band, directives, manor, deeds | 12-18 15:50 | done (cloud-m-all merged) | m-reach 2 | 4 notices; M cadence "READY, needs the PC lead's switch" (live politics cadence) unanswered |
| E, G, H, I, DUNGEONS, QUESTS | one-off threads 12-17 | 12-17 | done | 0-2 | - |

Cut `cloud-c-verify` and `cloud-c-old-verify` (verification of an integration five merges ago). Either merge
`cloud-d-shape` (kernel ABI 3, READY 12-18) or close it on purpose. Answer M's cadence switch.

**5. The 12-21 wave (N, P, R, V, W, X, Y) is done and merged by Z. Lanes: those leads, Z.**

| Lane | Owns | Last activity | State | Not yet in qa-audit | Notes |
|---|---|---|---|---|---|
| N | land, needs, homestead, family/pets, water/saddle | 12-22 01:40 | done/idle | n-all 5, n-clock 4 | STATUS still lists "reach audit in progress (subagent)" |
| P | town voices, crisis acts, soak, old failures | 12-21 23:16 | done | p-all 7 | `test_walked_valley_soak` red on the merged tree (Z: calibrated on the double-day clock) |
| R | realms rise, plots against a ruler | 12-22 00:39 | done | 0 | Chronicle C++ change, DLL rebuild needed; its "roads up" cost v2 a preset band (Z bisect) |
| V | v2 world map | 12-21 21:43 | done | 0 | grid A* roads "run in right-angle steps" (open, visible) |
| W | war band, battles, sieges, road travel, lord, court, craft | 12-22 03:19 | done | w-looks 15, w-all 11, w-travel 7 | court overlaps X's assize (OWNERS: "kept as two") |
| X | skills, factions, companions, property, law | 12-22 00:49 | done | 0 | the fence's body "was not built headless: check it renders" (unverified) |
| Y | wild encounters, villains, places, nests | 12-21 23:39 | done | 0 | - |

Their inboxes say "wait for cloud-z-all and base on it". No new instructions have reached them since, so they are
idle. The lead should close them out, or give them a follow-up from Z's open list.

**6. The current wave (S, T, U, Z, then CT, DB, GT, MQ, QA, SK today).**

| Lane | Owns | Last activity | State | Not in qa-audit | Overlap / concern |
|---|---|---|---|---|---|
| S | dungeon blueprints, secrets, puzzles, interiors | 12-22 05:17 | READY (s-blueprints) | **59** | B04 vs PC's 8 m disc: decision asked of lead, unanswered (STATUS_S). All region-only |
| T | CI list, settings obeyed, second theme, modkit, B9 | 12-22 05:52 | READY (t-merge 221/227) | 11 | lacks ae62fb98. Found real bugs (double Chronicle day, empty `world_sites.sh`) |
| U | road traffic, wayside, rumours, map, measured ride | 12-22 06:48 | READY | 0 (in this tree) | 3rd system putting walkers on the road (with L roadside and caravan parties); `test_rumours_journey` segfaulted once, left as "not U's" |
| Z | merging, OWNERS, fit, long play | 12-22 07:05 | active | 0 | finding 1. `test_z_long_play` LP4 S16 (+1.77 MB/day static memory) open. CI "not all green" |
| CT | cities that work | 07:39 | started | 39 | overlaps F (settlements), N (shop), X (factions, property), W (craft stations) |
| DB | dungeon kinds/sizes, bosses, loot, difficulty | 07:43 | started | 75-76 | overlaps K (13 kinds), S, PC `prod-dungeons-wide` (DungeonSpace sizes); unreachable (finding 2) |
| MQ | story engine, 7 quest lines | 07:41 | started | 3 | overlaps M4 quests, M5 director, dynamic quests, orientation questline, Y `VillainRoll`, R plots |
| SK | Bannerlord skill trees | 07:39 | started | 2 | the 5th skill system (`trade_skills`, `weapon_skills`, W `StationCraft` skill, X skills/perks); lacks ae62fb98 |
| GT | test runner for gate requests | 07:38 | started | - | infrastructure |
| QA | this audit | 07:39 | active | - | - |

Before CT, DB, MQ and SK write code, each should get one line in OWNERS.md naming what it replaces, as
OWNERS.md did for the 12-21 pairs. Otherwise there will be a sixth skill system and a fifth court.

**7. Big code no player reaches. Lane: lead (cut).** `game/ui/world_hud_orchestrator.gd` `_WAVE5_PILLAR_DEFS`
lists **48 "pillar" sims (112,250 lines)**: horology, armoury, ceramics, luthiers, orangeries, banquets, mint, assize,
tournaments and more. `ensure_pillar_sim` is called only from `_inspect_wave5_pillar`/`_inspect_wave6_pillar`, the dev
console. Their walked-valley surface, `ValleyPillarHub`, is built only when `show_legacy_kiosk_props` is true
(`living_valley.gd:61,571`, default false). The codex quotes their spec tables. They overlap the lanes' real systems (W craft vs 14
craftworks sims, X law vs `RoyalAssizeSim`, N livelihoods vs orangeries and banquets). Their messages are the shouting
text in QUALITY.md 1.1. Cutting them, with their tests and 109 `capture_*_showcase.gd` tools, removes about a tenth of the
game's GDScript and most of the bad writing.

**8. A lot of effort polishes what no player sees. Lanes: R, V, P, T, Z; lead to rebalance.**
- Tests: 614 test files, 254,795 lines, against 1.18 M lines of `.gd` in total. Each lane adds its own journey
  suites with planted faults. That is good discipline, but `test_life_law` alone "takes ~12 min, mostly real-time
  waits" (STATUS_X).
- Headless world tuning: R (realm rise, plots), V (v2 map bands) and Z (soak bisects) spent most of 12-21 and 12-22 moving
  `docs/WORLD_VITALITY.md` preset bands (6x10x300-year soaks). A player sees this as a few notices a day (P: "at most 2
  a day"). M's REACH found most of the world "hidden by the live clock's filter".
- Docs and tooling: 280 Markdown files (56,240 lines), 45 tool folders, 67,785 lines of Python lints. Every lane
  writes REACH.md, a PHOTOS list and "PC must look at" lists. The PC now owes far more photographs than it can take
  (Z's PHOTOS.md alone has 60 entries).
- Lints that pass against a baseline (theme_lint 12,949) let each lane add fantasy nouns, as long as it removes the
  same number elsewhere.
What players would see and nobody owns: key remapping UI, the "[E]" prompts, one money word, the region switch, the
prehistoric grammar (QUALITY.md 1.8, 2.1, 4.2, 5.1).

**9. Status reports: the clocks are wrong, and "READY" is local. Lanes: all, lead.**
- T's STATUS (hub commit 05:53 UTC) has log entries "~09:30 UTC" and "~16:00 UTC" on 12-22. R's (hub commit 00:40 UTC)
  has 03:40, 03:45 and 04:30 UTC. QA's own status says "07:50" in a file committed 07:39. The ordering of entries is
  usable, but the times are not. The lead should go by the commit time.
- "READY" means green on the lane's branch. On the merge, Z found reds the lanes did not report: `test_walked_valley_soak`
  (P), `test_w_court_live` C2, `test_w_lord_live` L2/L6, `test_valley_mounts` SOLID/PERF, `test_ride_pose` WHISTLE,
  `test_n_water_e2e` (STATUS_Z rows 4 and log). There is no merged-tree gate that all lanes must pass.
- Stale hub files: `STATUS.md` (12-16), `STATUS_B` (12-16), `STATUS_C/D/F/K/L/M` (12-18) still show "running" rows.
  `docs/SAVES.md` §1 still says the game has no save (QUALITY.md 3.4).

**10. Questions to the lead that have no answer. Lane: lead.**
- S: B04 8x8 square vs the PC's 8 m disc for fight rooms (STATUS_S "Decisions for the lead").
- DB: whether the region goes on by default (STATUS_DB).
- M: the live-politics cadence switch ("READY, needs the PC lead's switch"). The knob `time.live_politics_days` exists but still defaults to 30 (monthly, i.e. off; `data/config/schema.json:6670`), so a 10-minute session still sees almost no politics.
- Z: "Open, for the PC and the owner": an N homestead bed does not bind the hearth, an X cottage is not a family home
  for N, two furnishing models, smithing counted twice, the road party is not restored from a save, and a Y walk-in
  can be drawn while W's party stands (OWNERS.md).
- D: `d-entrances` "not ready until W1 at block (600, 100) is understood" (since 12-18).
- T: "397 allow-listed English UI strings still to port". "DEFAULT BEHAVIOUR CHANGE" (a downed hero now takes the defeat
  outcome; 35% friendly fire), which needs an owner's yes.

---

## What to cut or merge (recommended order)

1. Z: merge `ae62fb98` into `cloud-z-all` now (finding 1).
2. Lead: decide the region default (`prod-look-default-on`). If yes, merge L (`cloud-l-all` or `duet-l-all-wired`), D
   `d-shape`, and S's 59 commits behind it. If no, pause DB and tell S, K and L their work is shelved.
3. Lead: fast-forward or reset `main` to a green merge so that the public default branch is not 2,200 commits old.
4. Cut the 48 Wave 5 pillar sims and their showcase tools (finding 7), or move them to an archive branch.
5. Close `cloud-c-verify`, `cloud-c-old-verify`, `project-thread-*` and the 12-16/12-18 status files. Mark lanes B-M
   finished on the hub.
6. Before CT, DB, MQ and SK go further, extend OWNERS.md with: courts (4), road encounters (2 directors + 3 walker
   systems), rumours (4), skills (5), caravans (3), tournaments (2), UI string tables (2), barks (3).
7. Give the next free lane the player-facing items nobody owns: remap UI and pad bindings, "[E]" from the binder, one money
   word, the prehistoric grammar, the save blockers in the valley (QUALITY.md 3.3).
8. Owner: the public-repo items in QUALITY.md §6 (personal paths in 262 files, `analysis/ghidra/` decompiled code,
   `reference/` permission, 69 MB of DLLs).

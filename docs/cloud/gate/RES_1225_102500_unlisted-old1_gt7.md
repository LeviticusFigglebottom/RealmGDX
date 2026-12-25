# RES 1225_102500_unlisted-old1_gt7
- **FINAL**, GT7, 2026-12-25 21:49 UTC. claude/cloud-t-country2 c52442a55. **Taken by GT7, 10:24 UTC: test_m_battle_live, test_p5_rank_manor_scene, test_enlist_journey, test_flagon_first_minute, test_items_valley_live, test_grand_full_game_e2e, test_unified_playable_audit, test_wave10_codex_and_guide, test_wave7_dungeon_reliquary, test_wave7_valley_stations, test_wave8_hud_perf_l10n, test_wave9_wilderness_sites, test_valley_m7_craft_property_faction_e2e, test_m_manor_live, test_directional_live, test_m2_ux_and_knobs, test_playable_world_wiring, test_structure_registry_132.** What is not named here is not mine. **Closed: test_m2_ux_and_knobs was killed for memory twice and has no verdict here (GT8 has it on cloud-z-final).**
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **12 green, 6 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 14 suites.

- `test_enlist_journey` was cut at 1800 s; three rows had failed by then (whole lines below).
- `test_wave10_codex_and_guide`: every count is five too low: 921 entries where 916 are asked (512 for 507, 929 for 924, the "bio" chapter 40 for 37): new pages, old numbers.
- `test_m2_ux_and_knobs` was killed for memory, no verdict; it runs again.

## Red
- `test_grand_full_game_e2e` rc 1, 523 s, 0 SCRIPT ERROR, peak 6960 MB, 1 beside at start
    - [FAIL] [G02] MainMenu 3-Theme Wizard (Fantasy / Prehistoric / Steampunk), Victorian Brass skin & upright layout -- themes=["fantasy", "prehistoric", "steampunk"] ground=#181512 hashes_distinct=true
    - [FAIL] [G04] Playable World 1 (LivingValley): Weather + Acoustics + Codex + NoticeBoard + PhotoMode + DevConsole + 0 orphans -- weather=storm amb_fx=2->0/0 orphans=0
    - [FAIL] [G12] 14-Day Coupled Climate (37x4=148) -> Acoustics + FaunaEcology + Herbalism + Astronomy/Tides/Moonlight -- days=14 hunt=true forage=true moon_delta=true amb_fx=0/0
    - [FAIL] [G14] CartographySim Fog-of-War + WorldCodexModel (>=500 entries, 6 chapters, per-slot auto-unlock isolation) -- codex=506 hi_cells=197 bliz_cells=21 s0_unlock=true s1_bleed=false
    - [FAIL] [G23] PostM14Session + Steampunk Pack #3 (3 themes, their ops, live steam torque) + M13 Depth (2P isolated) -- themes=3 ops=51 torque=113166 tax_err=0
    - [FAIL] [G29] Wave 5 ValleyPillarHub: 5 Waystones on grounded standing stones in the default LivingValley dispatch canonical `interact` -> NoticeFeed + Codex -- waystones=5 grounded=true interact=false s1_clean=true
    - [FAIL] [G30] Wave 5 CalendarSeasonHud (G-48): zero-overlap, 4-season/storm/Blood-Moon sync & Pause/PhotoMode hiding -- overlap_ok=false seasons=["Spring", "Summer", "Autumn", "Winter"] modal_ok=true
    - [FAIL] [G34] G-32 Onboarding & Inn Polish: 5-preset OpeningArrivalDirector, 2P isolation, lossless $i64 & Marta portrait cam -- presets=false iso=true i64=true inn_cam=2.25m orphans=0 inn=false (dark true/true hearth true well true thatch true facing true wall true head 0.05 tie true) line=Hold up, stranger — I know that face. A hundred and twenty c
    - [FAIL] [G35] Windows Release Readiness: export_presets.cfg (x86_64), 7/7 scenes, DataRoot (46 prefs/133 actions) & bootable launcher.tscn -- main=res://scenes/launcher.tscn preset=true scenes=7/7 boot=true orphans=0
- `test_enlist_journey` rc 124 (guard: cut for time), 1802 s, 0 SCRIPT ERROR, peak 4545 MB, 1 beside at start
    - FAIL [SERVE] TERMS: wage, bounty, roll, drum, desertion, discharge and the war are named in numbers before the click  (The terms of the Kingdom of Zanilbrook / Serjeant Tilda Crane, for the Kingdom of Zanilbrook / Leave /  / You serve 7 or 30 days, as you choose. You answer the roll at this post every 3 days, and your pay is handed to you there. When the drum beats you have some hours' warning, then you march with th
    - FAIL [DRUM] the card names both hosts, what is asked, and what staying away costs  (The drum beats: fall in / the Kingdom of Zanilbrook against the Kingdom of Belargard / Leave /  / Your company goes to relieve the men in the siege lines. You fall in now and walk out by the road; the garrison comes out at the trenches most nights. You stand in the line until it is thrown back or you are. Leaving it while it fights is
    - FAIL [RISE] the serjeant's roll has him so  (The Recruiting Serjeant / Serjeant Tilda Crane, for the Kingdom of Zanilbrook / Leave /  / "File-leader in the host of the Kingdom of Zanilbrook, until 8 Firstthaw," Serjeant Tilda Crane reads from the roll. At war with the Kingdom of Belargard. Its host, 64 strong, lies before Gwynilwick, 2.0 km from here; the drum calls companies to the lines. / Your rank / File-leader /
- `test_unified_playable_audit` rc 1, 721 s, 0 SCRIPT ERROR, peak 6871 MB, 1 beside at start
    - [FAIL] BOOT :: Subprocess launcher.tscn -- --check-boot exits 0 with PASS and 0 errors/leaks — rc=1
    - [PASS] BOOT :: Subprocess launcher.tscn -- --nodata --check-boot exits 1 with FAIL banner and 0 SCRIPT ERROR — rc=1
    - [FAIL] MENU_UX :: MainMenu navigates cleanly across Settings(35 prefs), Credits(live CREDITS.md), Load Game, and back to Title
    - [FAIL] ROUNDTRIP :: MainMenu QuickHamletButton launches live Belorgard Hamlet with villagers, CalendarHud, saves_root & MAIN MENU button — settlement=Belorgard pop=50
    - UNIFIED_PLAYABLE_AUDIT FAIL 25/28
- `test_wave10_codex_and_guide` rc 1, 48 s, 0 SCRIPT ERROR, peak 3026 MB, 1 beside at start
    - [FAIL] [W10C-01] Live 10-chapter WorldCodexModel indexes exact 916 entries across 10 canonical chapters with 0 duplicates — total=921 chapters=10 dupes=0
    - [FAIL] [W10C-02] Default 6-chapter WorldCodexModel contract strictly preserved (507 live / 509 fallback) — live6=512 fallback6=514
    - [FAIL] [W10C-03] Chapters I/II/IV/VI/VII preserve exact legacy regression counts (132/37/3/88/50) — arch=132 bio=40 her=3 poi=88 inst=50
    - [FAIL] [W10C-07] Fallback 10-chapter WorldCodexModel (no Chronicle) deterministically indexes 924 entries, 0 dupes — fallback10=929 chapters=10 dupes=0
    - [FAIL] [W10C-08] WorldHudOrchestrator & DevConsole `codex_stats` report exact 916 entries / 10 chapters with 0 orphans — orch=921 console=921 chapters=10 orphans=0
    - [FAIL] [W10C-19] Format-3 .rlmsav lossless $i64 round-trip restores 916 entries, exact state_hash & rejects tampered bytes — bytes=2896 hash=f1f71e243fc6
    - [FAIL] [W10C-28] Canonical deterministic WAVE10_CODEX_GUIDE_DIGEST computed cleanly — sha256=a05549001571998e87f5da5a6b3df9c5ceb5ff298f43e6b86286f46435de099c
- `test_m2_ux_and_knobs` rc -9 (killed, memory?), 79 s, 0 SCRIPT ERROR, peak 4632 MB, 2 beside at start
    - no FAIL line; last lines:
    - Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
    - == U1/U2: dialogue camera framing (Marta) & pause-menu prompt suppression
    - Critters: 14 rats, 9 bug haunts, 10 webs, 74 moth lights, 2 roosts, 7 fly clouds
- `test_m2_ux_and_knobs` rc -9 (killed, memory?), 1631 s, 0 SCRIPT ERROR, peak 5240 MB, 1 beside at start
    - no FAIL line; last lines:
    -   [PASS] K0 schema validation rejects unknown keys & bad enums and clamps out-of-range numbers guarded={ "time.day_length_min": 10.0, "magic.fire_spread_rate": 2.0 } warns=4
    - == K1-K4: live config_overrides effect vs default world
    - Dungeon: loaded from cache
    - Critters: 14 rats, 9 bug haunts, 10 webs, 74 moth lights, 2 roosts, 7 fly clouds
    - InnEvening: region collision for 36 of 56 chunks near the spawn and the regulars in 150 ms; the rest in the background
    - InnEvening: ready in 11281 ms { &"generate": 652, &"region": 5887, &"world_mesh": 2875, &"set": 1221, &"people": 646, &"total": 11281 }
- `test_playable_world_wiring` rc 1, 228 s, 0 SCRIPT ERROR, peak 5114 MB, 2 beside at start
    - [FAIL] HamletDemo mounts WorldHudOrchestrator (10 screens + CalendarHud + DevConsole) + HamletPauseMenu place='Halungard' tabs=10
    - PLAYABLE WORLD WIRING SUITE FAIL 23/24

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_m_battle_live | c52442a55 | pass | 268 | 4.5 | yes |
| test_p5_rank_manor_scene | c52442a55 | pass | 139 | 4.1 | yes |
| test_flagon_first_minute | c52442a55 | pass | 127 | 5.1 | yes |
| test_items_valley_live | c52442a55 | pass | 163 | 4.2 | yes |
| test_wave7_dungeon_reliquary | c52442a55 | pass | 64 | 4.7 | yes |
| test_wave7_valley_stations | c52442a55 | pass | 169 | 4.4 | yes |
| test_valley_m7_craft_property_faction_e2e | c52442a55 | pass | 42 | 3.1 | yes |
| test_wave8_hud_perf_l10n | c52442a55 | pass | 157 | 4.3 | yes |
| test_m_manor_live | c52442a55 | pass | 48 | 3.1 | 0 |
| test_directional_live | c52442a55 | pass | 48 | 3.1 | 0 |
| test_wave9_wilderness_sites | c52442a55 | pass | 224 | 4.6 | yes |
| test_structure_registry_132 | c52442a55 | pass | 199 | 3.1 | yes |

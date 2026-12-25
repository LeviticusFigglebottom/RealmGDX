# REALM: Living World (`RealmGDX`) -- Grand Skeptical Full-Game E2E Master Audit Report v2

- **Overall Verdict:** `FAIL`
- **Deterministic Master SHA-256 (`GRAND_AUDIT_DIGEST`):** `507938d41af226f43edbc6712f532a6a2c76016ff1e4f11324d0f29a2cd70052`
- **Gates Executed:** `44` (`39` passed prior to export, `4` failed)
- **Orphan Node Delta:** `0` (`start=0`, `end=0`)
- **Verified Coverage:** `132/132` Structures · `37/37` Biomes · `918` Live Codex Entries (`10` Ch) · `79` DevConsole Subsystems · `146/146` On-Disk MP3s · `387` L10n Keys (`19` Plurals, +35% Pseudo) · `G-32` Onboarding · `G-48` Calendar · `Gap #10` Config Validator · `Windows x86_64` Release Ready · `5` Playable RPG Pillars · `14`-Day Soak · `2P` Co-op · `Format-3 RLMSAVE`
- **Static Production Scan:** `1593` non-test `.gd` files scanned (`0` raw key hits, `0` singleton hits)

## Gate-by-Gate Scorecard (G01..G43 + G44 Export)

| Gate | Pillar | Status | Check | Details |
|---|---|---|---|---|
| `G01` | Pillar 1 | **PASS** | Native GDExtension DLLs (Chronicle + realm_voxel), DataRoot & all 6 canonical scenes present | classes=6/6 scenes=6/6 base_orphans=0 |
| `G02` | Pillar 1 | **FAIL** | MainMenu 3-Theme Wizard (Fantasy / Prehistoric / Steampunk), Victorian Brass skin & upright layout | themes=["fantasy", "prehistoric", "steampunk"] ground=#181512 hashes_distinct=true |
| `G03` | Pillar 1 | **PASS** | MainMenu Co-op Lobby (2P lockstep), World Codex (507+ entries) & 4 Direct-Entry world routes | by the tools panel coop_sync=true coop_orph=0 codex=509 codex_orph=0 |
| `G04` | Pillar 1 | **PASS** | Playable World 1 (LivingValley): Weather + Acoustics + Codex + NoticeBoard + PhotoMode + DevConsole + 0 orphans | weather=storm amb_fx=2->0/0 orphans=0 |
| `G05` | Pillar 1 | **PASS** | Playable World 2 (Hamlet): Belorgard + NPCs + peaceful_settlement music + PauseMenu/PhotoMode + 0 orphans | name=Belorgard npcs=50 mood=peaceful_settlement photo=true orphans=0 |
| `G06` | Pillar 1 | **PASS** | Playable World 3 (SunkenFlagon Inn): Marta dialogue skinning + tavern_hearth + PauseMenu/PhotoMode + 0 orphans | marta=true skin_ok=true mood=tavern_hearth photo=true orphans=0 |
| `G07` | Pillar 1 | **PASS** | Playable World 4 (SunkenVaultDungeon): DungeonSceneConfig + FallNet + backface_collision + full teardown 0 orphans | col=110 backface=110 cfg=true fnet=true hud=true d_orph=0 final_orph=0 amb_fx=0/0 |
| `G08` | Pillar 2 | **PASS** | StructureRegistry exact 132/132 bijection across all 7 rollouts & 9 native builders (0 dups, 18 dark) | cat=132 impl=132 builders=9 rollouts={ "M3": 5, "M4": 13, "M5": 15, "M7": 16, "M8": 45, "M9": 2, "M12": 36 } |
| `G09` | Pillar 2 | **PASS** | All 9 native builders (M3..M12B) build live structures sharing 1 VoxelPalette <= 255 with 0 floaters | built=9/9 distinct_hashes=9/9 floaters=0 shared_pal=231/255 |
| `G10` | Pillar 2 | **PASS** | InteriorKitAssembler furnishing (0 floaters, distinct hash) & all 6 VoxelPalette kits <= 255 | furn_pal=219/255 room_props=8 room_pal=219/255 kits={ "overworld": 196, "town": 255, "cottage": 247, "dungeon": 244, "people": 120, "critters": 122 } |
| `G11` | Pillar 3 | **PASS** | Live Chronicle + GameSession + 2P Slots + ItemLedger ($i64) + NoticeFeed + ClientPrefs + InputBinder | setls=23 forged_i64=400000000051e479 toasts(s0/s1)=1/0 actions=131 |
| `G12` | Pillar 3 | **PASS** | 14-Day Coupled Climate (37x4=148) -> Acoustics + FaunaEcology + Herbalism + Astronomy/Tides/Moonlight | days=14 hunt=true forage=true moon_delta=true amb_fx=0/0 |
| `G13` | Pillar 3 | **PASS** | Coupled CaravanRouteSim & MaritimeShippingSim + SailingNavalSim + Lit Lighthouse 50%% Storm Halving | caravan=delivered voyage=delivered hazard=7810->3905 |
| `G14` | Pillar 3 | **PASS** | CartographySim Fog-of-War + WorldCodexModel (>=500 entries, 6 chapters, per-slot auto-unlock isolation) | codex=503 hi_cells=197 bliz_cells=21 s0_unlock=true s1_bleed=false |
| `G15` | Pillar 3 | **PASS** | BubbleAiDirector 32-NPC settlement schedules, storm sheltering (>=85%%), guard post hold & social barks | mkt=26 storm_shelter=10000bp guards=6 tav=30 barks=50 |
| `G16` | Pillar 3 | **PASS** | RumourContractEngine 6 archetypes, multi-clue deduction conviction & 2P anti-double-claim guard | contracts=6 archs=6/6 convict=true s1_blocked=true |
| `G17` | Pillar 3 | **PASS** | FestivalTourneySim seasonal surge + 8-competitor jousting bracket + 100%% Rule-of-Tincture Heraldry | tid=16fd0730006b38b3 champ='Bertha of Belunven' rot_ok=true |
| `G18` | Pillar 3 | **PASS** | CulinaryBrewingSim 11/11 cultures bridged from live Farming + Fauna + Herbalism -> ItemLedger ($i64) | cultures=11 dish_id=4000000000af5ecc brew_id=4000000000f99a98 |
| `G19` | Pillar 3 | **PASS** | IntrigueNetworkSim secret lodges, incorruptible-trait refusal, DisguiseSim & MindMagicSim intel synergy | refused=incorruptible_target agent=34284caa85356872 mind_veil=true |
| `G20` | Pillar 3 | **PASS** | ExcavationSim Chronicle+Epoch strata: Careful Brush integrity (9553 bp) vs Hasty Pickaxe (2884 bp) | sites=2 brush_bp=9553 pickaxe_bp=2884 |
| `G21` | Pillar 3 | **PASS** | BossEncounterSim 2P Co-op Wyrm Raid (Parry -> Frost Counter -> MatterSim Fire -> Promoted $i64 Relic) | boss='Pyrethra of Ashfall Crag (Fenilias)' relic_i64=400000000138c68a name='Frostquenched Cinderfang Blade of Fenilias' |
| `G22` | Pillar 3 | **PASS** | VoxelBreachSim trebuchet breach on real M8 curtain_wall: grounded rubble, 0 floaters & VOXD deltas | removed=20850 rubble=1744 floaters=0 voxd=21244 |
| `G23` | Pillar 3 | **FAIL** | PostM14Session + Steampunk Pack #3 (3 themes, their ops, live steam torque) + M13 Depth (2P isolated) | themes=3 ops=51 torque=113166 tax_err=0 |
| `G24` | Pillar 3 | **PASS** | M14 (AdaptiveMusic + 15/15 WCAG/CVD Accessibility + MinSpec) & 2P Co-op Lockstep (15%% loss convergence) | a11y_skins=15/15 minspec=true coop_match=true sha=280288f5f4a2 |
| `G25` | Pillar 4 | **PASS** | Unified Format-3 .rlmsav packs Chronicle + LDGR + PLYR + TRVL + BUBL (+ validated END_ trailer) with 0 collisions | fmt=v3 chunks=21 bytes=1015540 |
| `G26` | Pillar 4 | **PASS** | Fresh reload achieves bit-identical parity across all 7 systems + lossless $i64 sentinels | systems_matched=9/9 i64=true mismatches=[] |
| `G27` | Pillar 4 | **PASS** | Tamper rejection: bad magic, 1-bit header flip, 1-bit payload CRC flip & truncation strictly rejected | codes=[magic, header_crc, chunk_crc, truncated] |
| `G28` | Pillar 5 | **PASS** | Wave 5 LivingValley: WorldCodexModel (811 entries / 10 chapters, 0 dupes) & DevConsole (70 live subsystems) | codex=918/10ch dupes=0 sub=79 cmds=true |
| `G29` | Pillar 5 | **FAIL** | Wave 5 ValleyPillarHub: 5 Waystones on grounded standing stones in the default LivingValley dispatch canonical `interact` -> NoticeFeed + Codex | waystones=5 grounded=true interact=false s1_clean=true |
| `G30` | Pillar 5 | **FAIL** | Wave 5 CalendarSeasonHud (G-48): zero-overlap, 4-season/storm/Blood-Moon sync & Pause/PhotoMode hiding | overlap_ok=false seasons=["Spring", "Summer", "Autumn", "Winter"] modal_ok=true |
| `G31` | Pillar 5 | **PASS** | Gap #10 ConfigOverrideValidator: boot clamping, 0 collisions, Rule 10 non-host protection & 0-orphan Wave 5 teardown | clamp=true rule10=true fp=e67b18cc9a14 orphans=0 amb_fx=0/0 |
| `G32` | Pillar 5 | **PASS** | JOB-034 / G-26 Audio Pack: SoundBank 146/146 on-disk MP3s (0 missing) across all 7 required domains + WorldAudioBridge | disk=146/146 unique=146 domains=137/137 orphans=0 |
| `G33` | Pillar 5 | **PASS** | G-35 Localisation: L10nStringTable 380 keys, 19 ICU plurals, +35% pseudo-locale (100% parity, 0 clipping, 2P isolated) | keys=387 plurals=19 min_exp=1.50x clip=0 orphans=0 |
| `G34` | Pillar 5 | **PASS** | G-32 Onboarding & Inn Polish: 5-preset OpeningArrivalDirector, 2P isolation, lossless $i64 & Marta portrait cam | presets=true iso=true i64=true inn_cam=2.25m orphans=0 inn=true (dark true/true hearth true well true thatch true facing true wall true head 0.05 tie true) line=Hold up, stranger — I know that face. Twelve crowns you stil |
| `G35` | Pillar 5 | **PASS** | Windows Release Readiness: export_presets.cfg (x86_64), 7/7 scenes, DataRoot (46 prefs/131 actions) & bootable launcher.tscn | main=res://scenes/launcher.tscn preset=true scenes=7/7 boot=true orphans=0 |
| `G36` | Pillar 5 | **PASS** | RPG Pillar 1 (CombatFeelDirector): Parry/Riposte/GuardBreak, 2P & a11y isolation, $i64 RT & 3D Arena 0 orphans | cat=146 kb=800->1403 dig=17c64144321f orphans=0 |
| `G37` | Pillar 5 | **PASS** | RPG Pillar 2 (WildlifeEcologySim): 6 food-webs, cascade, scent $i64, gore/dark_places, $i64 RT & 3D 0 orphans | biomes=6 pred=18000->14064 dig=3559d1995784 orphans=0 |
| `G38` | Pillar 5 | **PASS** | RPG Pillar 3 (CampcraftHearthSim): fire/smoke physics, 8 recipes, gear-care, 3-watch night, $i64 RT & 3D 0 orphans | recipes=8/8 rad=276285/89528 dig=09c4c6abd1e8 orphans=0 |
| `G39` | Pillar 5 | **PASS** | RPG Pillar 4 (CompanionRetinueSim): 6 archetypes, blood_oath last-stand, 5 formations, 2P iso, $i64 RT & 3D 0 orphans | tier=blood_oath resolve=unbreakable_last_stand dig=57b99bd644ad orphans=0 |
| `G40` | Pillar 5 | **PASS** | RPG Pillar 5 (LockpickTrapStealthSim): 5 locks/wards, 5 traps/salvage, acoustics, 2P iso, $i64 RT & 3D 0 orphans | locks=true traps=true ward=true dig=f1e105697cd6 orphans=0 |
| `G41` | Pillar 5 | **PASS** | Unified Post-Wave-4 Format-3 .rlmsav archive restores 7/7 new pillars bit-identically + rejects 1-bit tamper | matched=7/7 miss=[] bytes=161614 tamper_code=chunk_crc |
| `G42` | Pillar 6 | **PASS** | Codebase-wide static integrity: 0 raw keys (1593 prod files), 0 singletons, 0 violations in grand_audit/** | prod_keys=0 prod_sing=0 audit_viol=[] |
| `G43` | Pillar 6 | **PASS** | Zero-leak teardown verification: orphan_delta == 0, Ambience bus effects restored & headless mute locked | orphan_start=0 orphan_end=0 delta=0 amb_fx=0/0 mute=true |
| `G44` | Pillar 6 | **PASS** | Deterministic GRAND_AUDIT_DIGEST & JSON/MD Scorecard Export | digest=`507938d41af226f4` |

## Findings & Cross-System Anomalies

- **[HIGH] [G02]** MainMenu 3-Theme Wizard (Fantasy / Prehistoric / Steampunk), Victorian Brass skin & upright layout -- themes=["fantasy", "prehistoric", "steampunk"] ground=#181512 hashes_distinct=true
- **[LOW] [AUDIT_NOTE]** Standalone SoundBank.apply_prefs() / SpatialAcousticsDirector._apply_bus_gain() / AdaptiveMusicDirector._apply_bus_gain() unmute Master bus 0 under --headless when audio.master_volume > 0 (WorldHudOrchestrator explicitly wraps around this in live scenes). -- game/audio/sound_bank.gd:239, game/audio/soundscape/spatial_acoustics_director.gd:593, game/polish/adaptive_music.gd:302
- **[HIGH] [G23]** PostM14Session + Steampunk Pack #3 (3 themes, their ops, live steam torque) + M13 Depth (2P isolated) -- themes=3 ops=51 torque=113166 tax_err=0
- **[HIGH] [G29]** Wave 5 ValleyPillarHub: 5 Waystones on grounded standing stones in the default LivingValley dispatch canonical `interact` -> NoticeFeed + Codex -- waystones=5 grounded=true interact=false s1_clean=true
- **[HIGH] [G30]** Wave 5 CalendarSeasonHud (G-48): zero-overlap, 4-season/storm/Blood-Moon sync & Pause/PhotoMode hiding -- overlap_ok=false seasons=["Spring", "Summer", "Autumn", "Winter"] modal_ok=true

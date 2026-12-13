# REALM: Living World (`RealmGDX`) -- Grand Skeptical Full-Game E2E Master Audit Report

- **Overall Verdict:** `FAIL`
- **Deterministic Master SHA-256 (`GRAND_AUDIT_DIGEST`):** `8cde7163647f53cefd3649f3b8e20d128fe6aed5dcb6b304edf3f54097322b61`
- **Gates Executed:** `30` (`28` passed prior to export, `1` failed)
- **Orphan Node Delta:** `0` (`start=0`, `end=0`)
- **Verified Coverage:** `132/132` Structures · `37/37` Biomes · `507` Codex Entries · `3` Themes · `4` Playable Worlds · `14`-Day Multi-System Soak · `2P` Co-op Lockstep · `Format-3 RLMSAVE`
- **Static Production Scan:** `420` non-test `.gd` files scanned (`0` raw key hits, `0` singleton hits)

## Gate-by-Gate Scorecard (G01..G29 + G30 Export)

| Gate | Pillar | Status | Check | Details |
|---|---|---|---|---|
| `G01` | Pillar 1 | **PASS** | Native GDExtension DLLs (Chronicle + realm_voxel), DataRoot & all 6 canonical scenes present | classes=6/6 scenes=6/6 base_orphans=0 |
| `G02` | Pillar 1 | **PASS** | MainMenu 3-Theme Wizard (Fantasy / Prehistoric / Steampunk), Victorian Brass skin & upright layout | themes=["fantasy", "prehistoric", "steampunk"] ground=#181512 hashes_distinct=true |
| `G03` | Pillar 1 | **PASS** | MainMenu Co-op Lobby (2P lockstep), World Codex (507+ entries) & 4 Direct-Entry world routes | coop_sync=true coop_orph=0 codex=507 codex_orph=0 |
| `G04` | Pillar 1 | **PASS** | Playable World 1 (LivingValley): Weather + Acoustics + Codex + NoticeBoard + PhotoMode + DevConsole + 0 orphans | weather=storm amb_fx=2->0/0 orphans=0 |
| `G05` | Pillar 1 | **PASS** | Playable World 2 (Hamlet): Belorgard + NPCs + peaceful_settlement music + PauseMenu/PhotoMode + 0 orphans | name=Belorgard npcs=50 mood=peaceful_settlement photo=true orphans=0 |
| `G06` | Pillar 1 | **PASS** | Playable World 3 (SunkenFlagon Inn): Marta dialogue skinning + tavern_hearth + PauseMenu/PhotoMode + 0 orphans | marta=true skin_ok=true mood=tavern_hearth photo=true orphans=0 |
| `G07` | Pillar 1 | **PASS** | Playable World 4 (SunkenVaultDungeon): DungeonSceneConfig + FallNet + backface_collision + full teardown 0 orphans | col=110 backface=110 cfg=true fnet=true hud=true d_orph=0 final_orph=0 amb_fx=0/0 |
| `G08` | Pillar 2 | **PASS** | StructureRegistry exact 132/132 bijection across all 7 rollouts & 9 native builders (0 dups, 18 dark) | cat=132 impl=132 builders=9 rollouts={ "M3": 5, "M4": 13, "M5": 15, "M7": 16, "M8": 45, "M9": 2, "M12": 36 } |
| `G09` | Pillar 2 | **PASS** | All 9 native builders (M3..M12B) build live structures sharing 1 VoxelPalette <= 255 with 0 floaters | built=9/9 distinct_hashes=9/9 floaters=0 shared_pal=231/255 |
| `G10` | Pillar 2 | **PASS** | InteriorKitAssembler furnishing (0 floaters, distinct hash) & all 6 VoxelPalette kits <= 255 | furn_pal=219/255 room_props=8 room_pal=219/255 kits={ "overworld": 196, "town": 255, "cottage": 247, "dungeon": 244, "people": 120, "critters": 122 } |
| `G11` | Pillar 3 | **PASS** | Live Chronicle + GameSession + 2P Slots + ItemLedger ($i64) + NoticeFeed + ClientPrefs + InputBinder | setls=23 forged_i64=400000000051e479 toasts(s0/s1)=1/0 actions=79 |
| `G12` | Pillar 3 | **PASS** | 14-Day Coupled Climate (37x4=148) -> Acoustics + FaunaEcology + Herbalism + Astronomy/Tides/Moonlight | days=14 hunt=true forage=true moon_delta=true amb_fx=0/0 |
| `G13` | Pillar 3 | **PASS** | Coupled CaravanRouteSim & MaritimeShippingSim + SailingNavalSim + Lit Lighthouse 50%% Storm Halving | caravan=delivered voyage=delivered hazard=7810->3905 |
| `G14` | Pillar 3 | **PASS** | CartographySim Fog-of-War + WorldCodexModel (>=500 entries, 6 chapters, per-slot auto-unlock isolation) | codex=501 hi_cells=197 bliz_cells=21 s0_unlock=true s1_bleed=false |
| `G15` | Pillar 3 | **PASS** | BubbleAiDirector 32-NPC settlement schedules, storm sheltering (>=85%%), guard post hold & social barks | mkt=26 storm_shelter=10000bp guards=6 tav=30 barks=50 |
| `G16` | Pillar 3 | **PASS** | RumourContractEngine 6 archetypes, multi-clue deduction conviction & 2P anti-double-claim guard | contracts=6 archs=6/6 convict=true s1_blocked=true |
| `G17` | Pillar 3 | **PASS** | FestivalTourneySim seasonal surge + 8-competitor jousting bracket + 100%% Rule-of-Tincture Heraldry | tid=16fd0730006b38b3 champ='Bertha of Belunven' rot_ok=true |
| `G18` | Pillar 3 | **PASS** | CulinaryBrewingSim 11/11 cultures bridged from live Farming + Fauna + Herbalism -> ItemLedger ($i64) | cultures=11 dish_id=4000000000af5ecc brew_id=4000000000f99a98 |
| `G19` | Pillar 3 | **PASS** | IntrigueNetworkSim secret lodges, incorruptible-trait refusal, DisguiseSim & MindMagicSim intel synergy | refused=incorruptible_target agent=34284caa85356872 mind_veil=true |
| `G20` | Pillar 3 | **PASS** | ExcavationSim Chronicle+Epoch strata: Careful Brush integrity (9553 bp) vs Hasty Pickaxe (2884 bp) | sites=2 brush_bp=9553 pickaxe_bp=2884 |
| `G21` | Pillar 3 | **PASS** | BossEncounterSim 2P Co-op Wyrm Raid (Parry -> Frost Counter -> MatterSim Fire -> Promoted $i64 Relic) | boss='Pyrethra of Ashfall Crag (Fenilias)' relic_i64=400000000138c68a name='Frostquenched Cinderfang Blade of Fenilias' |
| `G22` | Pillar 3 | **PASS** | VoxelBreachSim trebuchet breach on real M8 curtain_wall: grounded rubble, 0 floaters & VOXD deltas | removed=20850 rubble=1744 floaters=0 voxd=21244 |
| `G23` | Pillar 3 | **PASS** | PostM14Session + Steampunk Pack #3 (3 themes, 21 ops, live steam torque) + M13 Depth (2P isolated) | themes=3 ops=21 torque=113166 tax_err=0 |
| `G24` | Pillar 3 | **PASS** | M14 (AdaptiveMusic + 15/15 WCAG/CVD Accessibility + MinSpec) & 2P Co-op Lockstep (15%% loss convergence) | a11y_skins=15/15 minspec=true coop_match=true sha=2876d6412d62 |
| `G25` | Pillar 4 | **PASS** | Unified Format-3 .rlmsav packs Chronicle + LDGR + PLYR + TRVL + BUBL (+ validated END_ trailer) with 0 collisions | fmt=v3 chunks=21 bytes=1016393 |
| `G26` | Pillar 4 | **FAIL** | Fresh reload achieves bit-identical parity across all 7 systems + lossless $i64 sentinels | systems_matched=8/9 i64=true mismatches=["ledger_s0(54469dd263!=debfd6df15)"] / REAL BUG: ItemModel.from_dict (game/crafting/item_model.gd:579) injects craft_profile['craft_key'] missing from ItemModel.create_loot_unique (item_model.gd:271-278) on ["Frostquenched Cinderfang Blade of Fenilias(loot_unique)"]; 2nd_rt_idempotent=true |
| `G27` | Pillar 4 | **PASS** | Tamper rejection: bad magic, 1-bit header flip, 1-bit payload CRC flip & truncation strictly rejected | codes=[magic, header_crc, chunk_crc, truncated] |
| `G28` | Pillar 5 | **PASS** | Codebase-wide static integrity: 0 raw keys (420 prod files), 0 singletons, 0 violations in grand_audit/** | prod_keys=0 prod_sing=0 audit_viol=[] |
| `G29` | Pillar 5 | **PASS** | Zero-leak teardown verification: orphan_delta == 0, Ambience bus effects restored & headless mute locked | orphan_start=0 orphan_end=0 delta=0 amb_fx=0/0 mute=true |
| `G30` | Pillar 5 | **PASS** | Deterministic GRAND_AUDIT_DIGEST & JSON/MD Scorecard Export | digest=`8cde7163647f53ce` |

## Findings & Cross-System Anomalies

- **[LOW] [AUDIT_NOTE]** Standalone SoundBank.apply_prefs() / SpatialAcousticsDirector._apply_bus_gain() / AdaptiveMusicDirector._apply_bus_gain() unmute Master bus 0 under --headless when audio.master_volume > 0 (WorldHudOrchestrator explicitly wraps around this in live scenes). -- game/audio/sound_bank.gd:239, game/audio/soundscape/spatial_acoustics_director.gd:593, game/polish/adaptive_music.gd:302
- **[MEDIUM] [AUDIT_NOTE]** Cross-system Format-3 save/reload hash divergence on loot_unique items (BossEncounterSim relics): ItemModel.create_loot_unique omits 'craft_key' from craft_profile, whereas ItemModel.from_dict unconditionally sets it.craft_profile['craft_key'] = it.craft_key on reload, mutating ItemLedger.slot_hash(0) on first save/reload (2nd round-trip is idempotent=true; all semantic relic fields preserved). Affected: ["Frostquenched Cinderfang Blade of Fenilias(loot_unique)"]. Fix: initialize 'craft_key': it.craft_key in create_loot_unique or guard line 579. -- game/crafting/item_model.gd:271-278 & game/crafting/item_model.gd:579
- **[HIGH] [G26]** Fresh reload achieves bit-identical parity across all 7 systems + lossless $i64 sentinels -- systems_matched=8/9 i64=true mismatches=["ledger_s0(54469dd263!=debfd6df15)"] | REAL BUG: ItemModel.from_dict (game/crafting/item_model.gd:579) injects craft_profile['craft_key'] missing from ItemModel.create_loot_unique (item_model.gd:271-278) on ["Frostquenched Cinderfang Blade of Fenilias(loot_unique)"]; 2nd_rt_idempotent=true

# Overhaul quality checks (report only)

| Check | Status | Result |
|---|---|---|
| rig_scale | FAIL | 1 non-uniform character scale(s); 0 other non-uniform scale(s) noted |
| gear_clearance | FAIL | 28 item/bone pairs clip past the limit (deepest 4.0 voxels); 15 smooth meshes; 12 Craft_* overlays; 0 scenarios missing |
| ground_confetti | FAIL | 3/3 worlds fail; hamlet: 16215 singles, 23919 tiny, 2 bumps; region: 1457 singles, 3528 tiny, 29 bumps; valley: heightfield |
| road_vignettes | FAIL | 5/6 roads fail; longest bare stretch 167 m (limit 75); 12 roadside vignettes over 1004 m of road outside towns (at least 14 needed) |
| perf_budget | FAIL | worst 9281 draw calls, worst 1% low 4.8 FPS over 3 scene runs |
| ui_layout | FAIL | 0 rotated text, 11 full-rect surfaces outside the allow list, 0 unbounded autowrap labels (static, 45 files); 230 runtime findings |

## rig_scale

- game/scenes/valley/living_valley.gd:1241: player_actor.rig scale (1.26, 1.36, 1.26)
- note: review (computed per-axis scale on a character, not gated): game/actors/voxel_npc.gd:143: _body Vector3(1.0 + breath * 0.012, 1.0 + breath * 0.018, 1.0 + breath * 0.012)

## gear_clearance

- lucerne_warhammer into head: 4.0 voxels deep in sprint frame 2 (limit 1)
- great_dane_axe into head: 3.7 voxels deep in sprint frame 0 (limit 1)
- spell_staff into head: 3.2 voxels deep in heavy_swing frame 4 (limit 1)
- halberd into head: 3.2 voxels deep in heavy_swing frame 4 (limit 1)
- ash_spear into head: 3.1 voxels deep in heavy_swing frame 4 (limit 1)
- kite_shield into torso: 3.0 voxels deep in block frame 6 (limit 0)
- kite_shield into head: 2.9 voxels deep in idle frame 9 (limit 1)
- heater_shield into head: 2.8 voxels deep in sprint frame 5 (limit 1)
- recurve_bow into head: 2.7 voxels deep in heavy_swing frame 3 (limit 1)
- heater_shield into torso: 2.7 voxels deep in heavy_swing frame 2 (limit 0)
- bastard_longsword into head: 2.5 voxels deep in heavy_swing frame 4 (limit 1)
- arming_sword into torso: 2.3 voxels deep in light_swing frame 9 (limit 1)
- battle_axe into torso: 2.2 voxels deep in light_swing frame 9 (limit 1)
- buckler into head: 2.2 voxels deep in sprint frame 8 (limit 1)
- rondel_dagger into torso: 2.2 voxels deep in light_swing frame 9 (limit 1)
- flanged_mace into torso: 2.2 voxels deep in light_swing frame 9 (limit 1)
- falchion into torso: 2.1 voxels deep in light_swing frame 9 (limit 1)
- falchion into head: 2.0 voxels deep in bow_draw frame 9 (limit 1)
- arming_sword into head: 1.9 voxels deep in bow_draw frame 0 (limit 1)
- spell_staff into torso: 1.8 voxels deep in light_swing frame 8 (limit 1)
- ash_spear into torso: 1.7 voxels deep in light_swing frame 8 (limit 1)
- halberd into torso: 1.5 voxels deep in light_swing frame 8 (limit 1)
- battle_axe into head: 1.5 voxels deep in bow_draw frame 9 (limit 1)
- flanged_mace into head: 1.4 voxels deep in idle frame 9 (limit 1)
- rondel_dagger into head: 1.4 voxels deep in bow_draw frame 0 (limit 1)
- lucerne_warhammer into torso: 1.3 voxels deep in bow_draw frame 0 (limit 1)
- buckler into torso: 1.3 voxels deep in light_swing frame 9 (limit 0)
- great_dane_axe into torso: 1.3 voxels deep in bow_draw frame 8 (limit 1)
- smooth mesh on the default path: arming_sword (weapon), 83% of 620 triangles not axis-aligned
- smooth mesh on the default path: bastard_longsword (weapon), 88% of 808 triangles not axis-aligned
- smooth mesh on the default path: falchion (weapon), 82% of 442 triangles not axis-aligned
- smooth mesh on the default path: battle_axe (weapon), 71% of 702 triangles not axis-aligned
- smooth mesh on the default path: great_dane_axe (weapon), 63% of 1130 triangles not axis-aligned
- smooth mesh on the default path: flanged_mace (weapon), 71% of 816 triangles not axis-aligned
- smooth mesh on the default path: lucerne_warhammer (weapon), 71% of 944 triangles not axis-aligned
- smooth mesh on the default path: ash_spear (weapon), 76% of 664 triangles not axis-aligned
- smooth mesh on the default path: halberd (weapon), 72% of 888 triangles not axis-aligned
- smooth mesh on the default path: rondel_dagger (weapon), 80% of 432 triangles not axis-aligned
- smooth mesh on the default path: recurve_bow (weapon), 84% of 607 triangles not axis-aligned
- smooth mesh on the default path: spell_staff (weapon), 88% of 1052 triangles not axis-aligned
- smooth mesh on the default path: buckler (shield), 65% of 706 triangles not axis-aligned
- smooth mesh on the default path: kite_shield (shield), 73% of 692 triangles not axis-aligned
- smooth mesh on the default path: heater_shield (shield), 68% of 672 triangles not axis-aligned
- 12 Craft_* overlay meshes on the default player body

## ground_confetti

- hamlet: 16215 single-voxel islands (limit 0); most from groups tuft, flower, weed, crop
- hamlet: 261.353 tiny clusters per 100 m2 in the worst 128 m tile (limit 1.0); most from groups tuft, flower, weed, crop
- hamlet: 2 single-column terrain bumps (limit 0); most from groups tuft, flower, weed, crop
- region: 1457 single-voxel islands (limit 0); most from groups tuft, flower, bark, capbrown
- region: 167.045 tiny clusters per 100 m2 in the worst 128 m tile (limit 1.0); most from groups tuft, flower, bark, capbrown
- region: 29 single-column terrain bumps (limit 0); most from groups tuft, flower, bark, capbrown
- valley: terrain is a heightfield, not voxels (the overhaul requires voxel terrain here)
- note: hamlet: fine-step share 1.0 (report only), 19 airborne specks (not gated)
- note: region: fine-step share 0.97 (report only), 0 airborne specks (not gated)

## road_vignettes

- west_bridge_mill: 155 m with no vignette (110-265 m along the road), limit 75 m
- east_caravan_highroad: 167 m with no vignette (88-255 m along the road), limit 75 m
- north_quarry_road: 97 m with no vignette (55-152 m along the road), limit 75 m
- south_watchtower_switchback: 79 m with no vignette (55-134 m along the road), limit 75 m
- south_watchtower_switchback: 93 m with no vignette (134-228 m along the road), limit 75 m
- deepwood_glade_trail: 128 m with no vignette (0-128 m along the road), limit 75 m
- deepwood_glade_trail: vignettes only 22 m apart (128-150 m), minimum 25 m near a settlement

## perf_budget

- hamlet: resolution [1600, 900] is not 1920x1080
- hamlet: 9281 draw calls at heading_0 (limit 350)
- hamlet: 1% low 4.8 FPS (limit 60)
- inn: resolution [1600, 900] is not 1920x1080
- inn: 2495 draw calls at heading_45 (limit 350)
- inn: 1% low 44.4 FPS (limit 60)
- valley: resolution [1600, 900] is not 1920x1080
- valley: 508 draw calls at heading_135 (limit 350)

## ui_layout

- hud @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/NoticeToastBar/ToastStack/NoticeToast_7 (PanelContainer) within 20 px of the edge at [918, 230, 346, 48]
- hud @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/NoticeToastBar/ToastStack/NoticeToast_6 (PanelContainer) within 20 px of the edge at [918, 176, 346, 48]
- hud @1280x720: /root/LivingValley/ValleyHUD/VitalsCluster/WeaponSlotsRow/WeaponSlot_4 (Label) within 20 px of the edge at [169, 691, 38, 11]
- hud @1280x720: /root/LivingValley/ValleyHUD/VitalsCluster/WeaponSlotsRow/WeaponSlot_3 (Label) within 20 px of the edge at [133, 691, 30, 11]
- hud @1280x720: /root/LivingValley/ValleyHUD/VitalsCluster/WeaponSlotsRow/WeaponSlot_2 (Label) within 20 px of the edge at [67, 691, 59, 11]
- hud @1280x720: /root/LivingValley/ValleyHUD/VitalsCluster/WeaponSlotsRow/WeaponSlot_1 (Label) within 20 px of the edge at [19, 691, 42, 11]
- hud @1280x720: /root/LivingValley/ValleyHUD/VitalsCluster/@HBoxContainer@1676/ActiveWeaponLabel (Label) within 20 px of the edge at [19, 674, 194, 13]
- hub:journal @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/PlayerScreensHost/ModalMargin/ModalColumn/ScreenStack/JournalScreen/JournalFrame (PanelContainer) within 20 px of the edge at [26, 86, 1229, 619]
- hub:journal @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/PlayerScreensHost/ModalMargin/ModalColumn/UnifiedTabBar (PanelContainer) within 20 px of the edge at [26, 14, 1229, 66]
- hub:inventory @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/PlayerScreensHost/ModalMargin/ModalColumn/ScreenStack/InventoryScreen/InventoryFrame (PanelContainer) within 20 px of the edge at [26, 86, 1229, 619]
- hub:inventory @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/PlayerScreensHost/ModalMargin/ModalColumn/UnifiedTabBar (PanelContainer) within 20 px of the edge at [26, 14, 1229, 66]
- hub:map @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/PlayerScreensHost/ModalMargin/ModalColumn/ScreenStack/MapScreen/MapFrame (PanelContainer) within 20 px of the edge at [26, 86, 1229, 619]
- hub:map @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/PlayerScreensHost/ModalMargin/ModalColumn/UnifiedTabBar (PanelContainer) within 20 px of the edge at [26, 14, 1229, 66]
- hub:market @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/PlayerScreensHost/ModalMargin/ModalColumn/ScreenStack/MarketScreen/MarketFrame (PanelContainer) within 20 px of the edge at [26, 86, 1229, 619]
- hub:market @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/PlayerScreensHost/ModalMargin/ModalColumn/UnifiedTabBar (PanelContainer) within 20 px of the edge at [26, 14, 1229, 66]
- hub:crafting @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/PlayerScreensHost/ModalMargin/ModalColumn/ScreenStack/CraftingScreen/CraftingFrame (PanelContainer) within 20 px of the edge at [26, 86, 1229, 619]
- hub:crafting @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/PlayerScreensHost/ModalMargin/ModalColumn/ScreenStack/CraftingScreen/CraftingFrame/CraftingColumn/CraftingSplit/BenchColumn/BlueprintScroll/BlueprintList/BpRow_arm_vambraces (Button) within 20 px of the edge at [46, 2126, 611, 26]
- hub:crafting @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/PlayerScreensHost/ModalMargin/ModalColumn/ScreenStack/CraftingScreen/CraftingFrame/CraftingColumn/CraftingSplit/BenchColumn/BlueprintScroll/BlueprintList/BpRow_arm_tabard (Button) within 20 px of the edge at [46, 2098, 611, 26]
- hub:crafting @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/PlayerScreensHost/ModalMargin/ModalColumn/ScreenStack/CraftingScreen/CraftingFrame/CraftingColumn/CraftingSplit/BenchColumn/BlueprintScroll/BlueprintList/BpRow_arm_spaulders (Button) within 20 px of the edge at [46, 2069, 611, 26]
- hub:crafting @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/PlayerScreensHost/ModalMargin/ModalColumn/ScreenStack/CraftingScreen/CraftingFrame/CraftingColumn/CraftingSplit/BenchColumn/BlueprintScroll/BlueprintList/BpRow_arm_scale_coat (Button) within 20 px of the edge at [46, 2040, 611, 26]
- hub:crafting @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/PlayerScreensHost/ModalMargin/ModalColumn/ScreenStack/CraftingScreen/CraftingFrame/CraftingColumn/CraftingSplit/BenchColumn/BlueprintScroll/BlueprintList/BpRow_arm_sabatons (Button) within 20 px of the edge at [46, 2011, 611, 26]
- hub:crafting @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/PlayerScreensHost/ModalMargin/ModalColumn/ScreenStack/CraftingScreen/CraftingFrame/CraftingColumn/CraftingSplit/BenchColumn/BlueprintScroll/BlueprintList/BpRow_arm_open_helm (Button) within 20 px of the edge at [46, 1982, 611, 26]
- hub:crafting @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/PlayerScreensHost/ModalMargin/ModalColumn/ScreenStack/CraftingScreen/CraftingFrame/CraftingColumn/CraftingSplit/BenchColumn/BlueprintScroll/BlueprintList/BpRow_arm_mail_shirt (Button) within 20 px of the edge at [46, 1954, 611, 26]
- hub:crafting @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/PlayerScreensHost/ModalMargin/ModalColumn/ScreenStack/CraftingScreen/CraftingFrame/CraftingColumn/CraftingSplit/BenchColumn/BlueprintScroll/BlueprintList/BpRow_arm_jerkin (Button) within 20 px of the edge at [46, 1925, 611, 26]
- hub:crafting @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/PlayerScreensHost/ModalMargin/ModalColumn/ScreenStack/CraftingScreen/CraftingFrame/CraftingColumn/CraftingSplit/BenchColumn/BlueprintScroll/BlueprintList/BpRow_arm_hood (Button) within 20 px of the edge at [46, 1896, 611, 26]
- hub:crafting @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/PlayerScreensHost/ModalMargin/ModalColumn/ScreenStack/CraftingScreen/CraftingFrame/CraftingColumn/CraftingSplit/BenchColumn/BlueprintScroll/BlueprintList/BpRow_arm_hauberk (Button) within 20 px of the edge at [46, 1867, 611, 26]
- hub:crafting @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/PlayerScreensHost/ModalMargin/ModalColumn/ScreenStack/CraftingScreen/CraftingFrame/CraftingColumn/CraftingSplit/BenchColumn/BlueprintScroll/BlueprintList/BpRow_arm_hat (Button) within 20 px of the edge at [46, 1838, 611, 26]
- hub:crafting @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/PlayerScreensHost/ModalMargin/ModalColumn/ScreenStack/CraftingScreen/CraftingFrame/CraftingColumn/CraftingSplit/BenchColumn/BlueprintScroll/BlueprintList/BpRow_arm_greaves (Button) within 20 px of the edge at [46, 1810, 611, 26]
- hub:crafting @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/PlayerScreensHost/ModalMargin/ModalColumn/ScreenStack/CraftingScreen/CraftingFrame/CraftingColumn/CraftingSplit/BenchColumn/BlueprintScroll/BlueprintList/BpRow_arm_great_helm (Button) within 20 px of the edge at [46, 1781, 611, 26]
- hub:crafting @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/PlayerScreensHost/ModalMargin/ModalColumn/ScreenStack/CraftingScreen/CraftingFrame/CraftingColumn/CraftingSplit/BenchColumn/BlueprintScroll/BlueprintList/BpRow_arm_gloves (Button) within 20 px of the edge at [46, 1752, 611, 26]
- hub:crafting @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/PlayerScreensHost/ModalMargin/ModalColumn/ScreenStack/CraftingScreen/CraftingFrame/CraftingColumn/CraftingSplit/BenchColumn/BlueprintScroll/BlueprintList/BpRow_arm_gauntlets (Button) within 20 px of the edge at [46, 1723, 611, 26]
- hub:crafting @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/PlayerScreensHost/ModalMargin/ModalColumn/ScreenStack/CraftingScreen/CraftingFrame/CraftingColumn/CraftingSplit/BenchColumn/BlueprintScroll/BlueprintList/BpRow_arm_gambeson (Button) within 20 px of the edge at [46, 1694, 611, 26]
- hub:crafting @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/PlayerScreensHost/ModalMargin/ModalColumn/ScreenStack/CraftingScreen/CraftingFrame/CraftingColumn/CraftingSplit/BenchColumn/BlueprintScroll/BlueprintList/BpRow_arm_fur_mantle (Button) within 20 px of the edge at [46, 1666, 611, 26]
- hub:crafting @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/PlayerScreensHost/ModalMargin/ModalColumn/ScreenStack/CraftingScreen/CraftingFrame/CraftingColumn/CraftingSplit/BenchColumn/BlueprintScroll/BlueprintList/BpRow_arm_cuisses (Button) within 20 px of the edge at [46, 1637, 611, 26]
- hub:crafting @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/PlayerScreensHost/ModalMargin/ModalColumn/ScreenStack/CraftingScreen/CraftingFrame/CraftingColumn/CraftingSplit/BenchColumn/BlueprintScroll/BlueprintList/BpRow_arm_cuirass (Button) within 20 px of the edge at [46, 1608, 611, 26]
- hub:crafting @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/PlayerScreensHost/ModalMargin/ModalColumn/ScreenStack/CraftingScreen/CraftingFrame/CraftingColumn/CraftingSplit/BenchColumn/BlueprintScroll/BlueprintList/BpRow_arm_coif (Button) within 20 px of the edge at [46, 1579, 611, 26]
- hub:crafting @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/PlayerScreensHost/ModalMargin/ModalColumn/ScreenStack/CraftingScreen/CraftingFrame/CraftingColumn/CraftingSplit/BenchColumn/BlueprintScroll/BlueprintList/BpRow_arm_cloak (Button) within 20 px of the edge at [46, 1550, 611, 26]
- hub:crafting @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/PlayerScreensHost/ModalMargin/ModalColumn/ScreenStack/CraftingScreen/CraftingFrame/CraftingColumn/CraftingSplit/BenchColumn/BlueprintScroll/BlueprintList/BpRow_arm_chausses (Button) within 20 px of the edge at [46, 1522, 611, 26]
- hub:crafting @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/PlayerScreensHost/ModalMargin/ModalColumn/ScreenStack/CraftingScreen/CraftingFrame/CraftingColumn/CraftingSplit/BenchColumn/BlueprintScroll/BlueprintList/BpRow_arm_cap (Button) within 20 px of the edge at [46, 1493, 611, 26]
- hub:crafting @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/PlayerScreensHost/ModalMargin/ModalColumn/ScreenStack/CraftingScreen/CraftingFrame/CraftingColumn/CraftingSplit/BenchColumn/BlueprintScroll/BlueprintList/BpRow_arm_brigandine (Button) within 20 px of the edge at [46, 1464, 611, 26]
- hub:crafting @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/PlayerScreensHost/ModalMargin/ModalColumn/ScreenStack/CraftingScreen/CraftingFrame/CraftingColumn/CraftingSplit/BenchColumn/BlueprintScroll/BlueprintList/BpRow_arm_breastplate (Button) within 20 px of the edge at [46, 1435, 611, 26]
- hub:crafting @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/PlayerScreensHost/ModalMargin/ModalColumn/ScreenStack/CraftingScreen/CraftingFrame/CraftingColumn/CraftingSplit/BenchColumn/BlueprintScroll/BlueprintList/BpRow_arm_bracers (Button) within 20 px of the edge at [46, 1406, 611, 26]
- hub:crafting @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/PlayerScreensHost/ModalMargin/ModalColumn/ScreenStack/CraftingScreen/CraftingFrame/CraftingColumn/CraftingSplit/BenchColumn/BlueprintScroll/BlueprintList/BpRow_arm_boots (Button) within 20 px of the edge at [46, 1378, 611, 26]
- hub:crafting @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/PlayerScreensHost/ModalMargin/ModalColumn/ScreenStack/CraftingScreen/CraftingFrame/CraftingColumn/CraftingSplit/BenchColumn/BlueprintScroll/BlueprintList/BpRow_wpn_unarmed_knuckles (Button) within 20 px of the edge at [46, 1349, 611, 26]
- hub:crafting @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/PlayerScreensHost/ModalMargin/ModalColumn/ScreenStack/CraftingScreen/CraftingFrame/CraftingColumn/CraftingSplit/BenchColumn/BlueprintScroll/BlueprintList/BpRow_wpn_unarmed_gauntlet (Button) within 20 px of the edge at [46, 1320, 611, 26]
- hub:crafting @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/PlayerScreensHost/ModalMargin/ModalColumn/ScreenStack/CraftingScreen/CraftingFrame/CraftingColumn/CraftingSplit/BenchColumn/BlueprintScroll/BlueprintList/BpRow_wpn_unarmed_fists (Button) within 20 px of the edge at [46, 1291, 611, 26]
- hub:crafting @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/PlayerScreensHost/ModalMargin/ModalColumn/ScreenStack/CraftingScreen/CraftingFrame/CraftingColumn/CraftingSplit/BenchColumn/BlueprintScroll/BlueprintList/BpRow_wpn_thrown_rock (Button) within 20 px of the edge at [46, 1262, 611, 26]
- hub:crafting @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/PlayerScreensHost/ModalMargin/ModalColumn/ScreenStack/CraftingScreen/CraftingFrame/CraftingColumn/CraftingSplit/BenchColumn/BlueprintScroll/BlueprintList/BpRow_wpn_thrown_net (Button) within 20 px of the edge at [46, 1234, 611, 26]
- hub:crafting @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/PlayerScreensHost/ModalMargin/ModalColumn/ScreenStack/CraftingScreen/CraftingFrame/CraftingColumn/CraftingSplit/BenchColumn/BlueprintScroll/BlueprintList/BpRow_wpn_thrown_knife (Button) within 20 px of the edge at [46, 1205, 611, 26]
- hub:crafting @1280x720: /root/LivingValley/WorldHudOrchestrator/HudRoot/PlayerScreensHost/ModalMargin/ModalColumn/ScreenStack/CraftingScreen/CraftingFrame/CraftingColumn/CraftingSplit/BenchColumn/BlueprintScroll/BlueprintList/BpRow_wpn_thrown_javelin (Button) within 20 px of the edge at [46, 1176, 611, 26]
- ... and 191 more (see summary.json)

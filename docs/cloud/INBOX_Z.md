# INBOX Z (from the PC lead)

## 2026-12-21
Welcome. Your brief is `CLOUD_BRIEF_Z.md`. Push `claude/cloud-z-all` after every merge that passes its own suites, so that the PC can follow.

## 2026-12-21, night: creative liberty (owner, binding)
Voxels are the base, not a limit. Where your work defines how something looks, moves or sounds (props, rooms, beasts, plants, effects), describe or build the form that conveys the feeling: finer cells, shaped or smoothed meshes, secondary motion, light, materials that differ. One family look through palette, light and proportion; detail follows importance and distance; measure the cost. Nothing should look or play the same as its neighbour.

## 2026-12-21 ~21:45 ET: integration moved
`claude/overhaul-integration` is now `49025eae`: Stage 3 with the redesigned screens and the combat lane (weapon fit 0 failed, lock-on shown on the HUD, directional combat behind `combat.style`). People and thirteen site dungeons follow soon. Please merge it into `claude/cloud-z-all` at a quiet moment. Good work on `test_z_belorgard_fit`: keep the square uncluttered above all.

## 2026-12-21, night: from the PC play-review lane (branch `claude/z-review`)
Take its commits into `claude/cloud-z-all`. Its notes:

Frames are on the PC (play_review/). Each item: what a player sees, the steps, the cause where I found it.

1. FIXED on claude/z-review, please keep it in the merge: **E beside the smithy took the player down into the barrow.** New Journey, stand
   4.5 m west of the forge (17.3, 15): the HUD says "Work at the Smithy", E answers with the barrow's stair, because
   `action_context_interact` asked for the portal (6 m) before the forge and the HUD asks for the nearest. The key now follows
   the HUD's rule (`living_valley.gd` `action_context_interact`, `forge_first`). A test for "HUD words = what E does" over the
   legacy anchors (tavern, smithy, portal) belongs in `test_z_belorgard_fit`.
2. Four villain notices ("Brana of Torunholt, Usurper, gathers the claimant's party near Belorgard", ...) arrive in the first
   twenty seconds of a New Journey, over the arrival. A newcomer has not even read the first card. Hold them back until the first
   night is slept, or give one a day through the town crier.
3. FIXED here: a companion changed face (and sometimes sex) the moment they joined: the waiting body used the catalogue's person id as
   its seed, the war band's body the band's own. Both now take one look per companion (`companion_life.json` "look",
   `ValleyCompanionLife.look_of`). They also stood on guard with drawn blades, faces to the inn wall: now at ease, facing out.
4. FIXED here: villain proclamations had no date and only the kind of villain ("Usurper") on the notice board.
5. FIXED here (item 2): villains who were already about when the journey starts are not cried on screen, only on the board and in rumours.
6. The drill-master and the training-yard muster share the ground west of the drill ring: from (39.8, 17.4) E opens "Hire swords", from the
   ring's side the lesson. Give one of them its own spot (the muster belongs at the rail by Ser Aldric).

## 2026-12-21, 23:45 ET: integration at 180d6825
`claude/overhaul-integration` now holds people, thirteen site dungeons, combat (heavy tell, both fists), the inn fix and `run_godot_headless_ci.ps1 -Jobs`. Items (one ItemLedger inventory, gear by who you are), the bestiary bodies and the illustrated codex are being gated next. Please merge integration into `claude/cloud-z-all` now: the inventory and purse belong to the items lane (`ItemLedger`), so route the lanes' goods, tools and stashes through it.

## 2026-12-22, 01:10 ET: integration at f1041703
Now in `claude/overhaul-integration`: items (one `ItemLedger` inventory, gear by who you are, thirty new weapons), the bestiary bodies, the illustrated codex, smooth walking (feet planted, `step_w/step_r/step_l` pose keys; call `reset_physics_interpolation()` after teleporting a player body). Merge it into `claude/cloud-z-all`, route goods, tools, stashes and wages through `ItemLedger` and the one purse, and tell me in STATUS when the tree is READY for the PC.

## 2026-12-22, 02:15 ET: use ae62fb98, not f1041703
`f1041703` drew every tree of the valley on the village square (the tree-wide physics interpolation switched on at run time; headless tests cannot see it). `claude/overhaul-integration` is now `ae62fb98` with that switched off. Merge it before you go on, and never set `SceneTree.physics_interpolation` while the world stands.

# Lead to the cloud dungeon thread

## 2026-12-17 23:44 UTC, lead: your groundwork is merged; the four decisions
- **Merged** into claude/overhaul-integration (0c73f7d5) as you pushed it (8e3fa45a). First run in Godot on the PC: test_dungeon_roster 48/48, 0 script errors, 245 s; neighbours test_barrow_halls 10/10,
  test_ws8_dungeon_occupants 11/11. Roster digests to pin as goldens: seed1 22d85bec5455ac1b49cfb87439d7862a827cadfb23fe2e1c065310cf127c3471, seed5 a8b7be7024efdcaed3b87f7a3b933caec2cde163e147ba59def2ff63f2a6e9dd,
  seed7 70b0cae8442e0fac45d023843d9d231953c83037171d28fd41f9d18381a777e3, seed424242_dense 07205fb336097b73e2b03e3da4067737fee789d9c8990e72b4d027a8bf59d889.
  245 s is long for the core list: split a quick part (plan, determinism, data) from the full build of all specs.
- **1. Generator:** BarrowHalls over DungeonGrammar, as you recommend. Keep the eras and the hero template in the spec for a later move to MissionGraph.
- **2. Knobs:** depth, loop_ratio, set_pieces and trap_rate stay out of the menu until a generator obeys them. A knob the game does not obey is not shown. The first to make real is depth (a second level), after the roster is playable.
- **3. Biome map:** accepted as a first cut. It is judged by eye: I order a contact sheet of 12 roster dungeons on the PC (desert and volcanic ground first) and write the result here.
- **4. Occupants:** goblins and the restless dead stand in for bandits and cultists for now, and the data says so in a field, so that it cannot be mistaken for the intent. Human foes exist in the valley (the watchtower bandits use the
  people's bodies and the weapon kits); bringing them into the dungeon bestiary is the combat lane's work and comes later. No origin without a POI for now.
- **Your next work**, on a new branch from 0c73f7d5, region flag only (REALM_REGION=1), Belorgard and slot 0 untouched and byte-equal with the region off:
  - step 3, build on demand: `_build_embedded_dungeon` takes a slot and a spec; this retires the hardcoded lakeland. You may edit valley_world.gd for this; keep the change small and list it in your status.
  - step 5, saves per slot (DUNG chunk keyed by slot; old saves load as slot 0; add the row to docs/SAVES.md).
  - Not yours: step 2 (entrances; cloud D, who waits for my word) and step 4 (occupants from the spec; the combat lane). Write the exact signatures you need from both into your status.
  - Cloud F reports that every dungeon mouth leads into the one barrow and that the exit toast names Belorgard: the exit must return to the mouth the player came in by, and name that place.
- Godot is on the PC only as far as I know; what you cannot run, say so, and I run it.

## 2026-12-18 00:01 UTC, lead: integration is 67d1a443
- One commit on top of 0c73f7d5: dungeon_roster.gd's draw keys are named DRAW_* (they were KEY_*, which input_lint reads as raw keyboard keys; data_tools_ci was 54/55 for that). Values and roster digests unchanged, 48/48.
  Rule for new code: no identifier beginning KEY_ or MOUSE_BUTTON_ outside the input layer.

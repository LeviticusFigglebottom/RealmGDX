# Lane `scenes`: the hamlet, the Sunken Vault and the inn's captions (branch `claude/prod-scenes`)

The owner's playtest found the hamlet at about 5 FPS and both the hamlet and the vault reading as developer demos:
a debug strip of numbers over the hamlet, "[E] Wayfarer Hearth · Simmer Stew & Tend Steed (2.8m)", a "WALK MODE /
MAIN MENU" box in the vault with "F12 Walk/Fly · Esc Free Cursor", no player body in the vault, and the inn's
gestures written as stage directions ("(Mags: stare)", a floating "Fidgets").

## Round three (2026-12-17)

### The beige haze (fixed at the source)

The lane's round-two hamlet frames were buried in a dense beige haze; the lead's capture had a blue sky. Dumped in
every live viewport (`scenes_lane_frames.gd env_dump`, `direct`, `no_preset`; same hour, 1920x1080):

| capture | the hamlet's environment in force |
|---|---|
| through the title, then GraphicsQuality High (what the frames tool did, and what the settings window does when a player picks a quality in play) | the hamlet's own blue environment (fog 0.0018, sky 4780cc) with **volumetric fog on at Godot's default density 0.05, white albedo**: the haze (`r3_hamlet_haze_before_preset_vfog`) |
| through the title, no preset | the same environment, volumetric fog off: blue |
| the hamlet scene on its own (`direct`) | identical: blue (`r3_hamlet_direct_no_title`) |

No other environment, camera environment, compositor, camera attributes or FogVolume was in force in the game's
viewport; the title's and the hero preview's WorldEnvironments live in their own worlds. The cause was
`polish/graphics_quality.gd`: High and Ultra set `volumetric_fog_enabled = true` on every WorldEnvironment, also in
scenes tuned only for exponential fog (the hamlet; the vault and the inn author their own volume), which turns on Godot's default volume.
Now a preset never invents volumetric fog: the scene's own setting, seen the first time a preset touches its
environment, is the ceiling (Low and Medium still turn it off). The valley's AtmosphereRig and
`rendering/atmosphere.gd` author theirs and keep it. Gate: `test_overhaul_p2_perf_and_viewmodel` 166 / 166 (the
synthetic scene with no authored volume stays off on every preset; one with an authored volume is on for High
and Ultra, off for Low and Medium).

The title backdrop is **not** drawing under play: Godot's `SubViewportContainer` sets its SubViewport to
UPDATE_DISABLED whenever the container is hidden (a probe: shown 4, menu hidden 0, shown again 4, its CanvasLayer
hidden 0), and every dump in play read update 0. The draw counts my round-two probe printed were the viewport's
last frame. What it would cost if it did draw (forced ALWAYS, same turn, same run): frame p50 7.84 -> 9.26 ms,
draw calls p50 172 -> 242, max 290 -> 350. Nothing to fix there.

### Presets in the other scenes

- Title: the game boots the menu with the preset on the current scene (the launcher), which held the title
  backdrop's WorldEnvironment, so before the fix the title had the same white volume over its green. Dumped after
  the menu's own High call (`title_dump`): volumetric fog off, the warm exponential fog only (`r3_title_after_high_preset`).
- Vault and inn: `dungeon_scene_config.gd` authors its own volume (density 0.008, blue-grey albedo), so the preset
  keeps it on High exactly as before.
- Valley: the AtmosphereRig sets the volume itself on every relight (0.25 s), so the preset never decided it there.
  The hamlet now has the same rig (below).

### The hamlet under the valley's sky

`hamlet_demo.gd` mounts the valley's AtmosphereRig (procedural sky, sun by the hour and season, exponential and
volumetric fog by the weather, fill light, the day clock) fed by a WeatherClimateSim on the hamlet's seed and
biome. Its clock starts at 08:30, as a journey's does, and runs at the game's day length. The static sky
(`HamletWorld.build_environment`) is only used by its tests now. Frames: `r3_hamlet_atmosphere_rig_0830_*` (the
low morning sun, long shadows across the green). Same run, `gdrun.sh -m`, 1920x1080 High:

| sky | avg FPS | 1% low | p50 / p99 ms | draw calls p50 / max |
|---|---|---|---|---|
| AtmosphereRig | 147.2 | 68.8 | 6.11 / 14.54 | 146 / 329 |
| old static sky | 146.1 | 70.1 | 6.42 / 14.27 | 176 / 287 |

The residents' day phases (`_day_t`) still run on the hamlet's own schedule; the sky does not drive them.

### Third-person lens through drawn voxels (combat-feel's camera)

`stall_probe` puts the hero beside each market stall at 16 headings in third person and tests the lens against the
voxel volume. 2 of 32 positions put the lens in a tree canopy beside stall 0 (`r3_tp_lens_in_canopy_by_stall0`;
the positions are in `requests/prod-scenes.md`). The spring arm probes collision layer 1 only, which canopies
(and the round-two awning) do not have.

## What a player notices

| was | now |
|---|---|
| Hamlet at 4.6 FPS (lead capture, integration 3dd7b6eb), 14.5 FPS with the same build's residents all on the full tick | 155 FPS average, 76 FPS 1% low, 1920x1080 High, first person turning a full circle where the journey arrives |
| Hamlet debug strip (Pop, Lots, Silver, Blade %, ...), "T Time · F5 Fire · H Hints" | The player HUD: health and stamina (`hud_iron`), crosshair, one key-cap prompt, the place plate "Belorgard", F1 help. Debug keys and the strip only with `--dev-shortcuts` |
| "[E] Wayfarer Hearth · Simmer Stew & Tend Steed (2.8m)", "Talk to House 16 Spouse" | "Warm yourself at the wayfarer's hearth", "Read the notice board", "Shoot at the fair butts", "Talk to Pru Churchcroft" (the resident's name) |
| A resident 2.6 m behind the town crier took the interact key | The nearer thing wins the key and the prompt (station, event or person) |
| Hamlet pause titled with sim phases ("Morning Commute") and time/history buttons | "Paused — Belorgard", "Midday"; Resume / Main Menu / Quit to Desktop; the time and history buttons only in dev |
| Vault: no body, a walker camera, the "WALK MODE / MAIN MENU" box, scale mannequins on the floor | The player's own created hero (body from the creator, the creator's weapon in hand and in the view model, first or third person with V), the vault's HUD (vitals, prompt, "The Sunken Vault / Beneath the drowned stair"), the gilt pause arch "At rest in The Sunken Vault", F1 help. No mannequins in play |
| Vault prompts ("[E] Approach") | "Study the reliquary altar · 0 of 5 seals set" and the like, from where the hero stands |
| Inn: "(Mags: stare)", "Wendel: (Whittles curled pine shavings...)", a floating "Fidgets" | "Marta watches you.", "Brannoc fidgets." in the room log; spoken barks float without their *stage directions* ("Truly, truly, a fine night for it.") |

## Changes

- **Hamlet residents, tiered** (`world/hamlet/hamlet_npc_actor.gd`, `world/hamlet/hamlet_shadow_casters.gd`).
  The cost was 50 residents each running the RigActor's full physics tick (`move_and_slide`, hurtboxes, pose). Now
  the LOD pass (every 0.25 s, nearest first) puts at most 2 residents within 7 m on the full tick (and any resident
  held for talk); the rest move kinematically along their schedule paths (eased, ground-snapped) and are posed
  every tick to 10 m, 30 Hz to 24 m, 15 Hz to 40 m and 5 Hz beyond, with staggered phases so the far poses do not
  land on one tick.
- **Scene player HUD** (`ui/hud/scene_player_hud.gd`, new) for scenes without the valley HUD, placed in
  `HudLayout` regions; steps aside under pause. **Scene pause** (`ui/hud/scene_pause_menu.gd`, new): the valley's
  gilt arch with a host adapter. `ui/hud/controls_help.gd`: `&"hamlet"` and `&"vault"` rows (additive).
- **Hamlet** (`scenes/hamlet/hamlet_demo.gd`, `hamlet_pause_menu.gd`): prompts in player words, names, nearer
  wins, dev keys behind `--dev-shortcuts`, pause words.
- **Vault** (`scenes/dungeon/dungeon.gd`): in a player's session (`_player_session()`: the launcher, not a capture
  or test) the vault mounts the slot's hero (`_mount_hero`): `CreatorJourney.slot_desc_or` for the body,
  `PlayerController` with cameras and the slot's prefs and bindings, `WeaponLoadoutController` +
  `CreatorJourney.apply_loadout` and the valley's equip path for the weapon, and the creator lane's
  `HeroVoice.mount` when `people/creator/hero_voice.gd` is present (soft-loaded: it is on the creator branch).
  The old walker keeps no collision and rides the hero's feet, so every prompt, door and step trap measures from
  the hero. `player_session_override` lets tests ask for a player's session. Lane fields carry a `vault_` prefix
  (the inn extends `dungeon.gd`). The launcher skips its dungeon overlay when the world has `has_player_hud()`.
- **Vault draw calls** without changing the look: glowing parts cast no shadow (`dungeon_glow_shadows.gd`, after
  the prop bakes in the alcove, hazards and reliquary), no scale mannequins in play, rats/bugs/spiders cast no
  shadow.
- **Inn captions** (`scenes/inn/inn_captions.gd`, new, and the caption code in `inn_bubble.gd`, `inn_evening.gd`,
  `inn_hud.gd`): tells and gestures as prose sentences; a gesture goes to the room log, not to a speaker's pill.
- **Capture tool** `tools/visual_audit/scenes_lane_frames.gd` (`docs/SAVES.md`: none:tooling): travels through the
  launcher, shoots the frames below and measures uncapped (vsync off) with per-frame physics wall time;
  `lod_off` puts every resident back on the full tick (the hamlet before this lane, same build).

## Numbers (`bash ../tools/gdrun.sh -m`, 1920x1080, High, AMD RX 9070 XT, uncapped, first person turning a full circle)

| scene | run | avg FPS | 1% low | frame p50 / p99 ms | physics wall p50 / p99 ms | draw calls p50 / max |
|---|---|---|---|---|---|---|
| hamlet | lead capture, integration 3dd7b6eb | 4.6 | 2.8 | 212 / - | - | 268 / 274 |
| hamlet | this branch, `lod_off` (every resident full tick) | 14.5 | 4.5 | 45.6 / 220 | 43.1 / 217 | 161 / 287 |
| hamlet | this branch | **154.7** | **75.8** | 5.88 / 13.19 | 2.79 / 7.26 | 174 / 290 |
| vault, entrance | this branch, hero | 103.5 | 48.1 | 8.9 / 20.8 | 1.3 / 4.1 | 141 / 354 |
| vault, hall by the altar | this branch, hero | 93.1 | 44.2 | 9.8 / 22.6 | 1.8 / 4.9 | 337 / 379 |

The hamlet rows were run with nothing else of mine on the PC. The vault rows ran beside my own headless gates
(an earlier hamlet run in the same conditions read 46.6 1% low where the quiet one read 75.8), so they are low.
Hamlet: physics is 2.8 ms a tick, well under 8 ms. Gate `test_hamlet_resident_lod` (headless, not timing-based):
1 of 50 residents on the full tick (cap 2), every resident's tick costs 11.2 player ticks (max 16) against 66.8
with all on the full tick; walkers move and far walkers are re-posed; a resident held for talk 49 m away runs the
full tick and goes back after.

Vault census (`test_ws9_census_dungeon`, headless estimate): start view 272 before, 265 now (budget 299); in
play 238. In the window the hall by the altar still peaks at 379 (p50 337): see "Not done".

## Gates (all run by name through `gdrun.sh`, this branch)

| gate | result |
|---|---|
| test_hamlet_resident_lod (new, core CI list) | 9 / 9 |
| test_vault_hero (new, core CI list) | 11 / 11: hero in the vault, built from the slot's creator (not the fallback), on the floor, the creator's first weapon (a bow discipline) in hand, controller on slot 0, the proxy follows, the capsule off, the HUD, no mannequins, the interact key opens the altar from 1.34 m |
| test_inn_captions_prose (new) | 12 / 12 |
| test_ws3_hamlet_talk_live, test_talk_face_hamlet, test_wave7_hamlet_stations | pass |
| test_wave9_hamlet_events | 36 / 36 |
| test_ws9_census_hamlet, test_ws9_census_dungeon (16 / 16), test_ws9_census_inn | pass |
| test_hud_layout | pass |
| test_ws8_vault_hud, wave7 reliquary, wave8 hazards, wave10 alcove, test_dungeon_polish_integrated | pass |
| test_wave8_inn_activities | pass |
| test_input_and_prefs_wiring, test_playable_world_wiring, test_playable_slice_release | pass |
| input_lint --strict-raw, raw_rng_lint, mouse_capture_lint, shortcut_clash_lint | 0 findings |

## Frames (`docs/prod/scenes/frames/`, 256 colours, the real game through the launcher, 1920x1080)

| frame | shows |
|---|---|
| before_hamlet_1920x1080 | lead capture: the debug strip, "[E] Wayfarer Hearth · Simmer Stew & Tend Steed (2.8m)", floating station labels |
| before_dungeon_1920x1080 | lead capture: "WALK MODE / MAIN MENU" box, developer key list, no body |
| before_inn_1920x1080 | lead capture: "(Pip: sing)", "(Mags: stare)", "Wendel: (Whittles...)", a floating "Fidgets" |
| after_hamlet_01_talk_prompt | first person at the hearth: "E Talk to Pru Churchcroft", vitals, place plate |
| after_hamlet_02_station_prompt | "E Read the notice board" |
| after_hamlet_03_help | F1 help: Move, Sprint, Jump, Crouch, First or third person, Talk/use, Journal/satchel/map, Pause |
| after_hamlet_04_third_person | the hero from behind in the square, "E Warm yourself at the wayfarer's hearth" |
| after_hamlet_05_pause | "Paused — Belorgard", "Midday", settings, Resume / Main Menu / Quit to Desktop |
| after_vault_01_hero_first_person | the hero's sword and shield in first person down the entrance corridor, "The Sunken Vault" |
| after_vault_02_hero_third_person_altar | the created hero with sword and shield by the altar, "E Study the reliquary altar · 0 of 5 seals set" |
| after_vault_03_help | F1 help in the vault |
| after_vault_04_pause | the gilt arch: "At rest in The Sunken Vault", Resume, Journal & Map, Settings, Return to Title, Quit |
| after_inn_01_captions_prose | "Marta watches you." and "Brannoc fidgets." in the room log; "Truly, truly, a fine night for it." floating and in Odile's pill (the hum left out) |

## Not done / not verified

- Vault draw calls: the hall by the altar peaks at 379 in the window (p50 337), over the 350 budget. About 19 are
  the hero's own body casting into the shadowed lamps' cube faces (also in first person). Findings for perf in
  `requests/prod-scenes.md`. The inn (376) is the perf lane's; not changed here beyond the captions.
- Vault 1% lows (44-48) were measured beside my own gates; not re-measured quiet.
- The hero's voice in the vault is wired but not heard: `hero_voice.gd` is not on this branch. The vault has no
  fight (the hero carries the weapon; strikes are not answered by anything in the vault).
- The hamlet's third-person camera can sit inside a market-stall roof next to a stall (seen in a capture); the
  PlayerController camera does not test props. Not changed (camera lane's file).
- The hamlet pause still uses its own panel class (`HamletPauseMenu`), restyled; moving it to `ScenePauseMenu` is
  a UI-lane follow-up.

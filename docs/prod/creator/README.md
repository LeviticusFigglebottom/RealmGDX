# P5 creator: Who You Are

New Journey has a third step: Who You Are. It works like Bannerlord's character creator. You set the appearance on the real voxel rig, choose a four-stage lifepath, choose a discipline and name the character. Begin Journey then starts the journey. The character (the creator chunk) is saved with the journey. Every scene that spawns the player builds the player's body from it.

Schema: `docs/slice/creator/SCHEMA.md` (v1.1). Branch: `claude/prod-creator`.

## What was built

| Piece | File |
|---|---|
| Appearance tables, 8 ready faces, voice | `game/people/data/creator/appearance.json` |
| Appearance to voxel body (face, hair, beard, marks, build, height, skin) | `game/people/creator/hero_builder.gd` (HeroBuilder extends VillagerBuilder) |
| Appearance API, dresses, per-slot creator store, rig desc | `game/people/creator/hero_look.gd` (HeroLook) |
| Lifepath and discipline data and effects (**stub for Cloud B**) | `game/people/data/creator/lifepaths.json`, `disciplines.json`, `game/people/creator/creator_rules.gd` |
| Glue between the creator chunk and the game | `game/people/creator/creator_journey.gd` (CreatorJourney) |
| Live, turnable 3D preview (own World3D, plinth, idle anim, drag or buttons to turn, face/full framing, held weapon) | `game/scenes/menu/creator/hero_preview.gd` |
| The creator window (four pages: Appearance, Lifepath, Discipline, Summary) | `game/scenes/menu/creator/character_creator.gd` |
| Tests | `game/people/creator/tests/test_hero_look.gd`, `test_character_creator.gd` |
| Evidence tools | `game/people/creator/tools/capture_heroes.gd` (staged preview), `capture_creator_game.gd` (real game) |

### The pages

- **Appearance.** Eight ready faces (Drover, Wayfarer, Veteran, Fen-witch, Scholar, Rider, Elder, Outrider) and Randomise.
  - Selectors for body, build, height, eyes, brows, nose, mouth, hair style and beard.
  - Swatches for skin (8), eye colour (6), hair and beard colour (9).
  - Marks: up to 2 of 6.
  - Voice: 6 voices with a pitch setting and "Hear it", which plays a procedural bark.
  - Changing a face row moves the camera in to the face.
- **Lifepath.** Four stages: Raised, Youth, Became, Drive. Each has 4 or 5 cards with a voxel postcard, short flavour text and the effects in a line. Choosing a card moves to the next stage.
- **Discipline.** Blade and shield, the hunter's bow, the hedge-staff, and spellblade. Each card has a "What this gives you" list. The figure in the preview holds the weapon.
- **Summary.** Name field with Suggest, a description line, the road here (I–IV), the five attributes as bars with numbers, skills, what you carry, spells, and why you came (the Opening tie). Begin Journey stays refused until there is a name.

### What the choices change in the game (checked in CC20–CC29)

- **Discipline:**
  - the dress the player wears (man_at_arms, ranger, hedge_mage, spellblade);
  - the WeaponLoadoutController slots, with slot 1 active;
  - starting weapon-skill levels (`CreatorRules.apply_to_session`).
- **Lifepath:** attributes, skills and kit, and the purse. The purse and kit go through the background record, the same path ws7b's `JourneyPurse.apply_background_start` uses for background coin: `starting_coin` in crowns (coin_cp / 10, at 1 crown = 10 cp) and `starting_gear` = the kit. After integration 190c29a this is the only path: the creator does not pass its own `starting_coin` to `join_slot`. WS5c's `adopt_purse` then makes the Person's wealth match (CC25, CC28).
- **Drive:**
  - the spawn-picker background family;
  - therefore the Opening preset and tie (debt → sellsword/debt_owed, kin → hedge_witch, vow → pilgrim, rival → smuggler, heirloom → nobody). Heirloom falls back to the history_forged family.
- **Name:** replaces the generated `character_name` in the background and the Opening hook.

### Where the body is applied

All of these call `CreatorJourney.slot_desc_or` / `hero_desc`, so first-person arms come from the same rig desc:

| Scene | Spawn site |
|---|---|
| Valley | `living_valley._spawn_local_player` (journey.creator; also hamlet rebuilds) |
| Inn | `inn_bubble.join_player` |
| Hamlet | `hamlet_demo` |
| Dungeon | `procedural_dungeon_host` |

The launcher carries the creator chunk in `JOURNEY_KEYS` and registers it for the slot in `_begin_journey`. The other scenes read the slot store (`HeroLook.creator_for_slot`), so state is kept per player_slot and there is no singleton. A journey loaded from a save carries `journey.creator` in TRVL.

### Small edits to shared files

- `main_menu.gd`:
  - adds SCREEN_CREATOR and the creator view;
  - Next on the origin page opens the creator;
  - the "Who you are" background cards are replaced by one line;
  - `launch_new_world` adds `creator`; Esc goes back one page;
  - `creator_enabled = false` restores the old two-step wizard.
- `launcher.gd`: `creator` added to JOURNEY_KEYS, plus one line in `_begin_journey`.
- `living_valley.gd`: changes in `_journey_boot_opts`, `journey_state`, `_spawn_local_player` and `_mount_combat_stack` (new journeys only; a loaded save keeps its own loadout).
- `valley_session.gd`: `journey.creator`.
- One line each in `inn_bubble.gd`, `hamlet_demo.gd` and `procedural_dungeon_host.gd`.
- `tests/test_unified_playable_audit.gd`: after the origin Next it now presses Begin in the creator.
- `tools/release_pkg/HOW_TO_PLAY.txt`: describes step 3.
- `docs/FORK_DRIFT.md`: refreshed (file count only).

## Evidence (real game, 256-colour PNG, `frames/`)

All of these come from the real launcher (title, New Journey, Who You Are, Begin), captured by `capture_creator_game.gd`. Nothing was staged. `frames/capture_log.txt` has the draw calls and FPS for each frame.

| Frame | What it shows |
|---|---|
| `p1_look_face_*`, `p1_look_body_*` | Appearance page, face and full framing, at 1920x1080 and 2000x840 |
| `p2_lifepath_youth_*`, `p2_lifepath_drive_*` | Lifepath page, stages II and IV |
| `p3_discipline_*` | Discipline page with "What this gives you" open for the bow |
| `p4_summary_*` | Summary page with the name, attributes, skills, carry and the tie |
| `a_valley_tp`, `a_valley_fp` | Maud Fenwick (Wayfarer face, ginger braid, bow) in the valley, third and first person |
| `a_inn_tp` (face), `a_inn_tp1`, `a_inn_tp3` (back with braid and mantle), `a_inn_fp` | The same character after F7 to the Sunken Flagon |
| `same_character_valley_vs_inn.png` | Valley and inn crops side by side |
| `b_valley_*`, `c_valley_*`, `three_characters_side_by_side.png` | Osric Hale (Elder face: ebony, bald, long white beard, staff), Brannoc Vey (Drover face: fair, ginger, forked beard, blade and shield), next to Maud |

Every image was looked at. Notes on what was found and fixed:

- Fixed in the first pass:
  - the hover tooltip appeared in the preview;
  - the preview yaw accumulated between shots;
  - the inn F1 help covered the player;
  - the scar was a flat pink that read as paint on olive skin. It is now a shade of the wearer's own skin.
- Heavy eyes lost their whites on deep skins. They keep the whites now, and the lid hoods the outer corners.
- The Elder face (ebony skin, white heavy brows and full beard) read as a white mask. Two changes: the beard no longer covers the cheek row under the eyes, and the heavy brow juts only at its outer ends.
- The valley and inn frames above were taken **before** these two fixes, so b_valley still shows the mask. `frames/heroes_after/` has the HeroPreview re-render after the fixes (faces_elder, faces_wayfarer, faces_fenwitch, lineup). The Elder's brows, eye whites and beard are now separate, though at lineup distance the face still reads weaker than on light skins.

## Gates

| Gate | Result |
|---|---|
| `test_hero_look.gd` | 298/298 PASS |
| `test_character_creator.gd` (CC01–CC29, through the real launcher) | 26/26 PASS (~49 s) |
| `input_lint.py --strict-raw` | 0 errors, 0 raw-key matches |
| `raw_rng_lint.py check` | 0 errors |
| `fork_drift.py --check docs/FORK_DRIFT.md` | fresh |
| `data_tools_ci.sh` (after merging integration 190c29a) | 55/55 passed (240 s) |
| `overhaul_checks_ci.sh` | exit 0. rig_scale, road_vignettes and ui_layout (static) PASS; the other checks are NEEDS_PC (report only) |
| `run_godot_headless_ci.ps1 -Profile core` | 82/82 passed (2376 s), including ws7b inn purse 10/10 |

All Godot runs used `APPDATA=<worktree>/.userdata` (lead's rule). `.userdata/` is in `.git/info/exclude`.
| Perf (creator pages) | 125–191 draw calls; valley 210–232; inn 716–1012 (the inn's own load) |

## Decisions (D-rows)

- D1: The creator is a third wizard step, not a separate screen before the wizard. The realm and settlement come first, so the drive can pick a background family that the settlement actually offers.
- D2: The drive replaces the old "Who you are" background cards. The background family follows the drive, and the Opening tie follows from the background.
- D3: A journey with no creator UI (Quick Begin, `--scene`, tests) still gets a full creator chunk. The default choices are used, the face is drawn from the world seed, and the drive follows the selected background, so old flows keep their Opening tie.
- D4: The empty creator equals today's soldier hero exactly (checked in test_hero_look), so scenes without a journey look the same as before.
- D5: Lifepath and discipline data are P5 stubs that follow the schema. Cloud B replaces the files wholesale.
- D6: The discipline loadout and weapon skills apply to new journeys only. A loaded save keeps its own.
- D7: A scar is drawn as a shade of the wearer's skin, not a fixed pink.
- D8: A pale beard stops below the eyes and heavy brows jut only at their outer ends, so the eyes stay readable on deep skins.
- D10: The creator's coin and kit replace the generated background's `starting_coin` and `starting_gear`. The character is who you are, and the background only supplies the family and the tie.
- D9: The UI uses UiWindow and the theme variations directly. P4's shared components (`claude/prod-ui`) had not landed.

## Not done

- Cloud B's `claude/cloud-b-classes` had not landed on origin, so it is not integrated and the stubs are still in use.
- P4 ui shared components had not landed.
- The inn's own combat ignores the discipline: the inn spawns `&"blade"` and its Flame/stance HUD. Only the body carries over.
- The hamlet and dungeon bodies are hooked but have no frames of their own.
- The voice is a preview bark only; nothing else in the game uses `voice` yet.
- Faces on the darkest skins are still lower in contrast than on light skins, and feminine bodies differ only a little from masculine ones.

# P5 creator: Who You Are

New Journey has a third step: Who You Are. It works like Bannerlord's character creator. You set the appearance on the real voxel rig, choose a four-stage lifepath, choose a discipline and name the character. Begin Journey then starts the journey. The character (the creator chunk) is saved with the journey. Every scene that spawns the player builds the player's body from it.

Schema: `docs/slice/creator/SCHEMA.md` (v1.1). Branch: `claude/prod-creator`.

## Phase A, round three (2026-12-16 evening)

Merged `claude/overhaul-integration` @ `3dd7b6eb`: Cloud B's real `lifepaths.json`, `disciplines.json`, `kit.json`
and `CreatorRules` replace the P5 stubs (theirs won everywhere), plus P4's UI kit and b-pad's `PadNav` on the creator.
No conflicts. The creator UI and every scene hook kept working on the real data with no API change.

What a player will notice:

- **The discipline carries into the Sunken Flagon** (`game/people/creator/inn_discipline.gd`, finished). The inn
  spawns the body in the discipline's family and puts slot 1 of the creator loadout in hand: a recurve bow, a spell
  staff, an arming sword and heater shield, or a sword for Sword and spark. Bow and staff shoot (hold to draw or
  charge, release to loose an arrow or a bolt at the crosshair; a shot that strikes is a hit the inn's witnesses,
  crime chain and deeds see). First person holds the same weapon. Q still swaps to the inn's own blade and axe.
  The inn HUD's stance line names the weapon in hand ("Recurve bow · Guard stance") from `InnDiscipline.hud_line()`
  (a three-line edit in `inn_hud.gd`).
- **The chosen voice is heard in play** (`hero_voice.gd`), mounted on the player's body in valley, inn, hamlet and
  dungeon: an effort on every heavy swing and every third light one (no caption), a hurt grunt, a gasp when winded,
  a cry when downed, and a greeting when a conversation opens (the inn's own talk through the body's
  `dialogue_choice open` command, the valley's and hamlet's `ResidentTalk` for this slot, polled with back-off so the
  dialogue code needs no hook). The hamlet's shiver barks speak in it too. All from `HeroLook.voice_notes`, seeded
  per slot, no RNG.
- **Words on the pages read as a book, not a key list.** Read every page with the real data for three characters at
  1920x1080 and 2560x1080 with `tools/dump_creator_text.gd` (0 overflowing or clipped labels, 0 key-like strings):
  - money is in the game's own crowns ("15 crowns", "2 crowns poorer"), not "150 coin" (it was the raw copper count);
  - lifepath cards show what the choice does, with numbers, built from the option's own data
    ("Presence +5 · Trade 10, Speech 5 · Wax tally-tablet · 4 crowns") instead of B's prose `grants_line`, which
    named skills like keys ("Wits, tide, earth");
  - skills use the character screen's family names and the discipline cards' school names ("Ranged 30", "Water magic
    20", "Sanctity 5"), never `skill.magic.water`;
  - "You carry" names the kit as the pack does ("A recurve bow, a rondel dagger; wax tally-tablet, coil of snare
    wire, ...; and 15 crowns.");
  - "Why you came" is the drive's own story, not its effects line;
  - the description reads "peat hair in a braid", not "peat hair braid".
- **Deep skins:** pale brows and beards take the hair shade nearest the skin that still stands a clear value step
  (0.25) from it, instead of the brightest, and a pale heavy brow parts over the nose. The Elder (frost hair, ebony
  skin) no longer reads as a white mask: two soft grey-white brows, white eyes with dark irises, a grey-white beard.

Stopped on the lead's word (a new `prod-people` lane takes over faces, hair and bodies at a finer voxel size): a
flared kirtle for feminine bodies was built, rendered (back view: it read as a stepped hoop, not cloth) and left
out; the round-two hip and shoulder trim stays as it was. No further sculpting in `hero_builder.gd`.

### P4's round-two findings (merged integration `5b0fd314` first)

- **Steppers** read as one control, "‹  Masculine  ›": flat gilt chevrons (no frame, so no corner studs) right
  beside the value, with a gilt underline on hover and focus (`_stepper()` in `character_creator.gd`; node names
  `Prev_<id>`, `Value`, `Next_<id>` kept, so pad navigation and tests still find them). The voice-pitch row uses it.
- **"You carry"** begins with a capital ("A spell staff, a rondel dagger; prayer beads, ...").
- **Long columns** ("Why you came" on the summary, the brows and below on Appearance): a wine fade over the column's
  foot with "More below ▾", shown only while there is more to scroll to.
- **First view of the preview is the face** (the page opens on the face framing, not the full figure) and the
  front fill light is stronger and a little from the side, so nose and brow cast on every skin. No sculpting.
- **History lines** in the wizard's Advanced > History (`watch_mode.gd`, two function-scoped edits): the headline and
  the cause go through `ChronicleFormat.prose()` / `format_why_prose()`, census counts "(pop 399)" and any "[Tag]"
  are dropped, and the cause reads as a sentence: "Because in Y1 M11, the Empire of Zanilstead takes Wilaemere from
  the Kingdom of Variaven." (was "Cause: Y1 M11 — [Capture] The Empire of ... takes Wilaemere (pop 399) from ...").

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

All from the real launcher (title, New Journey, Who You Are, Begin, then `travel_to_realm` for the other scenes),
captured by `tools/capture_creator_game.gd` (`chars=a,b,c scenes=valley,inn,hamlet,dungeon history=1`). Nothing staged.
Three characters: **a** Maud Fenwick (Wayfarer face, feminine, ginger braid, bow), **b** Osric Hale (Elder face on
ebony skin, bald, long white beard, spell staff), **c** Brannoc Vey (Drover face, fair, forked ginger beard, arming
sword and heater shield). The stale round-one frames (`b_valley_*` with the white mask, the 2000x840 pages) are gone.

| Frame | What it shows |
|---|---|
| `pages/a_p1_look_face_*` (both sizes), `a_p2_lifepath_youth_1920x1080`, `a_p3_discipline_2560x1080` | Maud's pages after the P4 fixes: one-control steppers, face-first preview, effects lines with numbers, "More below" fade |
| `pages/b_p1_look_face_1920x1080`, `b_p4_summary_1920x1080`, `c_p4_summary_1920x1080` | Osric (Elder face on ebony skin) on the first view, and the summaries ("A spell staff, ...", "An arming sword and a heater shield, ...") |
| `pages/h_history_1920x1080` | the wizard's Advanced > History: "Because in Y1 M11, the Empire of Zanilstead takes Wilaemere from the Kingdom of Variaven." |
| `three_characters_valley.png` | a, b, c in the valley, third person, facing the camera, side by side |
| `<a,b,c>_valley_tp*.png` | each in the valley (face; `tp1` from behind) with the weapon of their discipline |
| `a_inn_tp1`, `b_inn_tp`, `c_inn_tp1` | the Sunken Flagon: HUD reads "Recurve bow · Guard stance", "Spell staff · Guard stance", "Arming sword and heater shield · Guard stance" |
| `<a,b,c>_hamlet_tp.png` | the same bodies in the hamlet |

What the frames showed (every PNG was opened):

- Osric's face reads on ebony skin in the creator and the valley: grey-white brows, white eyes with dark irises,
  grey-white beard. In the inn's orange light and at distance the brows still read as one pale bar (people lane).
- The inn's third-person camera at the door is cramped against the frame (`a_inn_tp1`): the body fills the lower
  middle. The HUD line is right.
- No dungeon frames: the launcher's dungeon (`scenes/dungeon/dungeon.tscn`) has no player body; the creator's hook is
  in `procedural_dungeon_host`, which the launcher never runs (filed in `requests/prod-creator.md`).
- Perf: creator pages 125-189 draw calls; valley about 260; inn 328-378.

## Gates

After merging integration `5b0fd314` and the P4 fixes:

| Gate | Result |
|---|---|
| `test_hero_look.gd` | 301/301 PASS |
| `test_character_creator.gd` (CC01-CC34, through the real launcher) | 31/31 PASS |
| `test_creator_rules.gd` | PASS, 156 checks |
| `test_creator_journey.gd` | PASS, 28 checks |
| `tests/inn_purse/test_inn_purse.gd` | 10/10 PASS |
| `test_pad_creator.gd` | 11/11 PASS |
| `test_m6_integrated.gd` (watch_mode cards) | 17836 passed, 0 failed |
| `lint_player_singleton.gd` | exit 0 |
| `input_lint.py --strict-raw` | 0 errors, 0 raw-key matches |
| `raw_rng_lint.py check` | 0 errors |
| `data_tools_ci.sh` | 54/55; only `fork_drift doc check` fails (FORK_DRIFT.md counts 3 scripts fewer than the tree; the lane may not commit that file) |
| `dump_creator_text.gd` (all four pages, three characters, both sizes) | 0 overflowing, clipped or key-like labels |

All Godot runs used `APPDATA=<worktree>/.userdata` through `tools/gdrun.sh`.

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
- D11: Lifepath cards show the option's effects with numbers, built from its own data, not Cloud B's prose `grants_line`.
- D12: Money is told in crowns and pennies (10 copper to the crown), as the purse is.
- D13: The voice's effort sound has no caption (it is breath, not words); hurt, downed and greeting lines do.
- D14: A pale brow or beard on deep skin takes the hair shade nearest the skin that still stands 0.25 luminance from
  it, then a 0.18 value step, so the face keeps its features instead of a white mask.
- D15: A stepper is one control: chevron, value, chevron, close together, no frame on the chevrons.
- D16: The creator opens on the face framing; the full figure is one button away.

## Not done

- Dungeon: the launcher's dungeon has no player body, so the creator's look, weapon and voice cannot be seen there
  (the hook exists in `procedural_dungeon_host`). Needs the dungeon owner.
- The Elder's frost brows still read as a pale bar in warm, low light at distance; finer faces belong to `prod-people`.
- The feminine kirtle was left out (in history at `601c2ad3` for `prod-people`).
- `docs/FORK_DRIFT.md` is stale by the three new scripts (data_tools_ci 54/55); the lane rules forbid committing it.

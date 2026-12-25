# Lane b-pad: gamepad and keyboard reach for the slice pages

Branch `claude/cloud-b-pad`, based on `claude/overhaul-integration` (merged up to `8633943`).

Every player page added in the slice week now opens, takes focus, moves, takes a choice and closes with a gamepad
alone and with the keyboard alone. A mouse is never needed.

## Final key and button list per page

Pad names are Xbox layout (Back = View, Start = Menu). Keyboard keys are defaults; all are remappable per player slot.

| Page | Open (keyboard) | Open (gamepad) | Move focus | Take / press | Switch | Scroll / turn | Close |
|---|---|---|---|---|---|---|---|
| Hub (Journal ... Crime) | `I` `J` `M` `;` `'` `L` `K` `P` `O` `U` | Back (opens Inventory) | Arrow keys / d-pad / left stick | Enter, Space / A | `Q` `E` or `[` `]` / LB RB (tabs, both groups, wrapping) | Page Up / Down / right stick | Esc / B (or the page's key again) |
| Chronicle Book | F11; or in the hub `R` or the header's "Chronicle Book" | Back, then X (or the header button + A) | Arrow keys / d-pad (chapter ribbons, Prev / Next Folio) | Enter / A (open the focused chapter, turn the folio) | `Q` `E` / LB RB step chapters (wrapping) | Page Up / Down / right stick turn a folio | Esc / B, or F11 |
| Worldline | F8; or in the hub `F` or the header's "Worldline" | Back, then Y (or the header button + A) | the page itself holds focus | | | Up / Down, Page Up / Down / right stick | Esc / B, or F8 |
| Granary, notice board, stall cards | `E` near it | X near it | Up / Down / d-pad over the choices | Enter / A | | | Esc / B |
| Arrest card | opens when the watch reaches you | same | Up / Down / d-pad | Enter / A (pay, go quietly, resist) | | | Esc / B |
| Notice board window (writs) | opens from its board | same | Arrow keys / d-pad (writs, then the case's actions) | Enter / A | | Page Up / Down / right stick | Esc / B |
| Spell select | `5` Flame, `6` Tide, `7` Storm | d-pad right cycles (wraps) | | | | | |
| Talk (WS3 panel) | `E` in front of a resident | X in front of a resident | Up / Down / d-pad (also `W` / `S`) | Enter, Space / A; `1`-`9` pick a line | | | Esc or Tab / B (farewell) |
| Who You Are (P5 creator) | New Journey step 3 | same (A on "Next: Who You Are") | Arrow keys / d-pad | Enter, Space / A | `Q` `E` or `[` `]` / LB RB step Appearance, Lifepath, Discipline, Summary | | Esc / B: one page (or lifepath stage) back |

Name entry on the creator's Summary needs a keyboard; a pad player uses "Suggest a name" (focus never lands in the
name field on its own).

Focus rules: a page focuses its first useful control when it opens (the open chapter's ribbon, the selected writ,
the first choice that can be taken, else the card's Close). After a page rebuilds its rows (a choice taken, a writ
read), focus comes back to it; any direction or accept with nothing focused also puts focus back on the page.

## Input actions: 124 -> 126

New, `menu` context: `menu_scroll_up` (Page Up, right stick up) and `menu_scroll_down` (Page Down, right stick down).
Counts moved in step: `launcher.gd` `--check-boot` (126), `test_launcher`, `test_input_and_prefs_wiring`,
`test_m6_integrated`, `test_release_readiness` (RS01/RS06), `test_grand_full_game_e2e` (G35), `test_m14_ship_quality`
(menu 13/13), `docs/INPUT.md`, `docs/RELEASE_BUILD.md`. ws6b's `cast_touch` move to Caps Lock touches other lines of
`actions.json` / `INPUT.md` and keeps the count; no conflict expected.

## Decisions

- Pad open path for the Book and the Worldline is the hub (the accessibility verifier already routed both through
  `open_inventory`): Back opens the hub, X / Y (menu_secondary / menu_tertiary) or the two header buttons open them.
  The pause menu was not used: the UI detox test forbids "Worldline" there.
- Godot 4.8's built-in `ui_accept` has no gamepad button, so A never pressed a focused control anywhere. InputBinder now
  mirrors the slot's `menu_confirm` / `menu_back` / `menu_up..right` gamepad bindings onto `ui_accept` / `ui_cancel` /
  `ui_up..right` (rebinding re-mirrors).
- Esc with an interaction card open used to open the pause menu over the card; the pause menu now leaves it to the card.
- A held right stick turns at most one Book folio every 220 ms; keys and buttons turn one per press.
- Finding, not fixed (outside this lane): in the valley, Tab is both `spell_radial` (spell cycle) and
  `debug_freecam_toggle` (the orchestrator's photo mode, which takes it first). Keyboard spell select uses 5 / 6 / 7.

## Gates

- `test_pad_pages` (new, core list): 73/73, live valley, pushed InputEvents (keys, pad buttons, right stick), talk
  included, zero script errors, zero orphans.
- `test_pad_creator` (new, core list): 11/11, the P5 creator by pad and keys.
- Accessibility verifier (`test_m14_ship_quality`): 235/235; gamepad audit adds `pad_pages` 9/9 and checks that
  ui_up/down/left/right/accept/cancel carry a gamepad event.
- `input_lint --strict-raw`: 126 actions, 0 schema errors, 0 raw-key matches.
- `test_input_and_prefs_wiring` 28/28, `test_m6_integrated` 17460/0.
- `data_tools_ci.sh`: 54/55; the one failure is `fork_drift doc check` (one more GDScript file, `ui/kit/pad_nav.gd`;
  1380 -> 1381). `docs/FORK_DRIFT.md` is not committed from lanes: regenerate on merge.
- `overhaul_checks_ci.sh`: OK.
- Core list: see the lane report.

## Shared-file edits (function names)

- `game/scenes/valley/living_valley.gd`: one call `_bind_pad_pages()` in `_bind_hud_orchestrator`; new
  `_bind_pad_pages`, `_on_hub_book_requested`, `_on_hub_worldline_requested`.
- `game/scenes/launcher.gd`: the `--check-boot` action count (126) and a comment.
- `game/core/input_binder.gd`: `_apply_bindings_to_input_map` calls new `_mirror_menu_pad_onto_ui`.
- `game/ui/screens/player_screens_host.gd`: signals `chronicle_book_requested`, `worldline_requested`; `_ensure_ui`
  (two header buttons), `open_screen` (focus), new `focus_active_page`, `has_focus_inside`, `request_chronicle_book`,
  `request_worldline`; `dispatch_input_event`, `_sync_tab_bar`.
- `game/scenes/valley/valley_hud.gd`: `_ensure_windows` attaches PadNav to the Book, Worldline, dev worldline, map.
- `game/scenes/valley/valley_pause_menu.gd`: `_unhandled_input` (Esc yields to an open interaction card).
- `game/ui/interaction_card.gd`: `_apply_spec`, `open`, new `focus_first_choice`, `has_focus_inside`,
  `_refocus_if_lost`; `_unhandled_input`.
- `game/ui/chronicle_book.gd`: new `step_chapter`, `step_page`, `focus_target`.
- `game/quests/emergent/notice_board_view.gd`: `_ensure_ui`, `refresh`; new `focus_target`, `_focus_inside`,
  `_refocus_after_rebuild`.
- `game/scenes/menu/creator/character_creator.gd`: `_build` (calls new `_attach_pad_nav`), `_rebuild_page` (refocus).
- `game/polish/accessibility_verifier.gd`: `PAD_PAGE_PATHS`, `PAD_FOCUS_ACTIONS`, `audit_gamepad_coverage`.
- `data/input/actions.json`, `docs/INPUT.md`, `docs/RELEASE_BUILD.md`, `tools/ci/run_godot_headless_ci.ps1`.
- `tools/release_pkg/test_exported_exe_smoke.ps1` and `tools/release_pkg/tests/test_release_pkg.py`: input=126/126.
- New: `game/ui/kit/pad_nav.gd`, `game/scenes/valley/tests/test_pad_pages.gd`, `game/scenes/menu/tests/test_pad_creator.gd`.

## Frames owed (PC lead)

1. Hub header with the two new buttons: valley, 1920x1080, press I at the Belorgard green at 18:00; the header row
   reads "[ / ] Pages · Chronicle Book · Worldline · Close" and must not crowd the title at text size 1.0 and 1.5.
2. Focus ring visibility: the same hub with a pad, Back then d-pad down once; the focused control must show a visible
   focus style on `forge_iron` and on a culture page (Market).
3. Chronicle Book with the pad: Back, X; the open chapter's ribbon shows focus.
4. Interaction card at the tithe granary (X): the first choice shows focus.

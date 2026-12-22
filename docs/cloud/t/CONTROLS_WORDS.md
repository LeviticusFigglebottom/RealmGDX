# Controls: words (cloud T, branch `claude/cloud-t-controls-words`)

PC lead's order, INBOX_T 2026-12-22 08:15, items 3 and part of 4: no key's name in any sentence; larger text without
cut words; colour never the only sign.

## 1. What a player can do now

- **Every prompt names the key they have.** Sentences write the action, `[@interact]`, never a key. `InputPrompt`
  (`game/core/input_prompt.gd`) puts the key or pad button bound now in its place when the text is drawn:
  `"[@interact] Talk to Marta"` reads `[E] Talk to Marta` on keys, `[X] Talk to Marta` on an Xbox pad, `[G] ...`
  after interact is moved to G in Settings. An action with nothing bound reads `(unbound: Interact / Talk)`, never an
  id. A pad player whose action has no pad button reads the key (as `UiKeyCap.action_text` already did).
- **It follows a remap or a device switch at once**, with no walk away and back: the HUD prompt (its key cap and its
  words), world signs (Label3D billboards of stations, road encounters, wild sites, the notice post), footers, the
  dialogue key hint, the waypost pill/footer/close button, the pause footer and the dungeon's controls hint redraw
  when the binding or the slot's device changes (`InputPrompt.live` / `InputPrompt.epoch`). Toasts, notice toasts,
  loading tips, codex pages and both string tables fill when shown.
- Where it is used: the HUD prompt and toasts (`valley_hud.gd`), notice toasts (`notice_toast_bar.gd`), codex pages
  and search (`codex_words.gd`, `world_codex_model.gd`), the UI string table (`ui_strings.gd`) and the l10n table
  (`l10n_string_table.gd`; the pseudo-locale keeps a marker whole), hub tab tooltips (`player_screens_host.gd`: the
  "hotkey" letters are gone), onboarding hints (`onboarding_overlay.gd`: no fixed "WASD"/"E"/"C" fallbacks).
- **Wrong actions fixed** while converting: the inn modals said "E choose" but choosing is the focused button's
  `ui_accept` (E was never read there); the dungeon hint said "F12 Walk/Fly" but the dungeon reads
  `debug_freecam_toggle`; the codex perf HUD named F3 (now War Band: Hold) besides F12; the hub's Market and
  Crafting tabs fell back to "B" and "C" while their actions are on ";" and "'"; onboarding's `{craft}` said "C"
  (crouch) for the crafting screen.
- **Larger text: no cut words.** At text size 1.75 (the largest Settings offers) and UI scale 2.0 on a 2560x1440
  window (1280x720 canvas), every Title page, New Journey page, Settings tab, the creator's pages, the Mod Manager and
  every Realm Ledger page shows its words whole (one exception, section 3). The Title menu now honours 1.75 (it was
  capped at 1.50). Window tabs wrap and scroll sideways instead of clipping; ledger cards stand one a row at large
  text and a card title is never narrower than its longest word; the ledger index widens with the text; the creator's
  turn buttons wrap and its preview's minimum gives way; status lines wrap instead of ending in "..."; the codex
  woodcut gives way on a short canvas; the Title's wordmark and plaque spacing give way so Quit stays on screen.
- **Colour is never the only sign** (section 4).

## 2. Proofs (headless, registered in `tools/ci/run_godot_headless_ci.ps1`; data gate in `tools/ci/data_tools_ci.sh`)

| Proof | What it drives | Planted fault |
|---|---|---|
| `tools/input_lint/key_text_lint.py check` (13 pytest cases, `tools/input_lint/tests/test_key_text_lint.py`) | every string literal in `game/` (not tests, not capture tools) and every string in `data/`: `[E]`, "press E", "Esc to close", `F7`, `"hotkey": "J"`, `{"key": "E"}`, "E choose · Esc close". Baseline **0**. | one per rule K01-K06, a JSON prompt, a scene text |
| `test_input_prompt_words` (8 checks, LivingValley from New Journey by button presses) | Flagon door prompt cap = bound key; codex line and toast; rebind via `InputBinder.rebind_keys` + `apply_slot_to_input_map` -> G at once; a pad press (`Input.parse_input_event`) -> X; a key press -> back; unbound -> `(unbound: Open Waypost Travel)` | a sign written with a fixed `[E]` is caught (it says E, the key is G) |
| `test_text_fit_largest` (51 checks) | `TextFitAudit` (`game/polish/text_fit_audit.gd`) on every page above at text 1.75 / UI 2.0: cut, ellipsised, mid-word, hidden lines, past a clipping box, off the page | a fixed-width clipped label, an ellipsised button, a word broken in two, a label past its clipping panel |
| `test_text_fit_in_world` (13 checks, LivingValley, pad only) | pause menu, every hub tab (RB), Chronicle Book, Worldline at text 1.75 on 1280x720 | a ratchet: a page may only lose cut words (BASELINE per page); the audit's planted faults are TF3 |
| `test_colour_not_alone` (5 checks) | valley map marks, an interaction card's shut choice, status badge marks | two marks differing only in colour |

The allow-list of the lint (each with its reason, in the file): `game/ui/kit/ui_keycap.gd` (the key-word table),
`game/core/input_prompt.gd` (its doc names the markers it replaces), `game/ui/dev_console.gd` (developer only),
`valley_rank_verbs.gd` "Shift paid" (a work shift), `data/input/actions.json` `contexts` (developer notes, owned by
the input part), `data/combat/input_modes.json` `bindings` (design notes; only numbers are read). JSON `doc` fields
are developer documentation and skipped; `print`/`push_warning` lines are logs.

## 3. Left, and why

- **Settings, Controls tab**: each binding's keys show in a 260 px label that clips at text 1.75
  ("Enter / Space / [A / Cross]" needs 358 px; 14 rows). `game/ui/settings_window.gd` belongs to the settings part;
  the change: give the binding label `autowrap_mode = AUTOWRAP_WORD_SMART` (no `clip_text`) or a width that grows with
  the text size. `test_text_fit_largest` lists it under `OWNED_ELSEWHERE` and fails once it is fixed and still listed.
- **The device feeder**: nothing in the game calls `InputDeviceMode.note_event` yet (the controls core's job). Until
  it does, prompts switch to pad buttons only when a pad is connected at start; the proof mounts a one-line
  forwarder for the parsed events. When the core's feeder lands, drop `Forwarder` from `test_input_prompt_words`.
- **UI scale 2.0 on a 1600x900 window** (an 800x450 canvas) at text 1.75 still cuts words on most pages (measured:
  ~500 findings, mostly windows whose minimum is larger than the canvas). UI scale 2.0 is meant for large screens; the
  gate measures it on 2560x1440. Capping UI scale by window size is a settings decision (settings part).
  *Done 2026-12-22, and corrected: the canvas is 800x450 at 2.0 in a window of any size, so the scale is limited by the
  canvas, `UI_SCALE.md`.*
- **In-world pages at the largest text** (`test_text_fit_in_world`, 66 cut words left, a ratchet): the pause menu is
  clean; window subtitles now wrap instead of "..." (all windows). Left, per page, in files of the hub lanes: each
  hub page has one row wider than the window at 1.75 (journal: the tab row "Rumours & Notices (9)" and the hint
  level buttons; character, companions, council, crime: their own tab rows; chronicle: the chapter tabs and the
  search bar; crafting: the category row and the preview's "Keep pattern"; the map: "Whole valley" and the inspector
  names; inventory: the filter row and "Load 4.8 / 40 kg"; market: its subtitle line), which also pushes the
  window's Close past the right edge. The Chronicle Book's leaf runs 66 px past the window on the right and its
  page-turn row 95 px below. The fix for each is the one used here: `autowrap_mode = AUTOWRAP_WORD_SMART` plus
  `WholeWords.keep` (game/ui/kit/whole_words.gd) on the row's buttons, or an `HFlowContainer` for the row.
  Dialogue and interaction cards are not walked at 1.75 yet. The World Codex keeps its own text cap of 1.30.
- `HOW_TO_PLAY.txt` (a printed guide, not drawn by the game) names the default keys and pad buttons and says how to
  change them; `tools/release_pkg/tests` checks every one of them against `data/input/actions.json`.
- `UiKeyCap.marker_cap` returns the raw marker for an unbound action; the HUD now asks `InputPrompt.key_for` in that
  case. Suggested for the keycap's owner: return `""` there so every caller falls back the same way.

## 4. Colour is never the only sign

| Where | Meaning | Before | Now | Check |
|---|---|---|---|---|
| Valley map (local map window) | hamlet in famine / granary burned | red vs green dot | a cross in the dot and "· famine" / "· granary burned" after the name | CN1 |
| Valley map | dungeon vs other place | purple vs teal square | dungeon a diamond, others squares | CN2 |
| Valley map | road caravan | gold dot (like a hamlet dot) | a triangle | drawn, CN2 style |
| Interaction cards (granary, stall, board, stations) | a choice you cannot take now | greyed only (a hint line only when the data gave one) | "✕ " before the words | CN3 |
| Ledger card badges, UiPanelModel.STATUS | ready / caution / blocked / active / warning / critical | tone colour | each tone has its own mark (✓ △ ✕ ● ▲ ◆) and a word | CN4 (was already so; now held) |
| Map screen (hub) | crisis, dungeon, selected, here | already shapes: halo + "!", triangle, ring | unchanged | read in `map_screen.gd` |
| HUD health / stamina | running low | the bar's length; the groove breathes, a steady outline with reduced motion | unchanged | read in `valley_hud.gd` `_VitalBar` |
| Combat telegraphs | which side / what blow | G-33 shape glyphs with the colour-blind palette | unchanged | combat lanes' tests |

## 5. For the PC to photograph (real GPU; everything above is headless, `llvmpipe / NOT GPU-verified`)

1. In the valley at the Flagon's door: the prompt reads `[E] Enter the Sunken Flagon`. Settings, Controls: move
   Interact to G, close: the prompt reads G without stepping away. Touch the pad's d-pad: it reads X; touch a key: G.
2. A station's floating sign (Label3D) does the same; the waypost pill reads `WAYPOST · ... [F7]`, and `[...]` of
   the pad's button when Open Travel has one.
3. Talk to Marta: the panel's hint reads `[1]–[9] choose · [Esc] leave` on keys, `[A] choose · [B] leave` on the pad.
4. Settings, Accessibility: Text size to 1.75; Display: UI scale 2.0 on a 2560x1440 window. Title, New Journey (both
   pages, Advanced), the creator's four pages, the Realm Ledger (a chapter with many tabs, the Workshop page): no word
   cut, no "...", tabs wrap or scroll. Then the Settings Controls tab: the clipped binding labels of section 3.
5. The local map window with a famine hamlet: the cross and the word.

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
- **In-world pages at the largest text**: done, 0 cut words, any cut now fails (no baseline). See "In-world pages" below.
  The World Codex keeps its own text cap of 1.30, the hub's tab names and header buttons one of 1.10, the arrival card's
  sentence one of 1.35, the HUD clusters one of 1.35. Names drawn on the valley map's sketch (`_draw_valley_map`) are
  drawn at a fixed size and are not measured (the audit reads controls, not `draw_string`).
- `HOW_TO_PLAY.txt` (a printed guide, not drawn by the game) names the default keys and pad buttons and says how to
  change them; `tools/release_pkg/tests` checks every one of them against `data/input/actions.json`.
- `UiKeyCap.marker_cap` returns the raw marker for an unbound action; the HUD now asks `InputPrompt.key_for` in that
  case. Suggested for the keycap's owner: return `""` there so every caller falls back the same way.

### In-world pages (`test_text_fit_in_world`, `test_text_fit_world_cards`)

**The canvas.** Until 2026-12-22 `test_text_fit_in_world` put the valley in the headless root window. Headless ignores
`root.size` and its visible rect is 2x2, so the UI kit fell back to its 1600x900 design canvas and the test compared that
layout with 1280x720: the "64 cut words" were not real numbers. `game/tests/ui/text_fit_host.gd` now holds the valley in
a 1280x720 `SubViewport` (a 2560x1440 window at UI scale 2.0), pad events enter at the root and are handed on, and
the canvas is checked at the start and with every page open; the old host is the planted fault (TC2).
`test_text_fit_largest` already used a `SubViewport` of the right size; it now checks that too.

Cut words at text 1.75, 1280x720, seed 42 (base `8d9c498f` measured with the old audit on the real canvas):

| Page | old test (2x2) | base, real canvas | now |
|---|---|---|---|
| pause menu | 0 | 0 | 0 |
| inventory / map / market / crafting | 5 / 4 / 2 / 5 | 4 / 3 / 1 / 4 | 0 |
| chronicle / character / companions / council / crime / journal | 11 / 2 / 2 / 2 / 2 / 7 | 10 / 0 / 0 / 0 / 1 / 6 | 0 |
| the same pages' own tabs and filters (each opened) | not walked | up to 16 a tab (journal, rumours); factions 1, banking 1 | 0 |
| Chronicle Book, chapters I-IV / Worldline | 21 / 1 | 5, 3, 4, 0 / 0, both set at text 1.0 whatever the player chose | 0, at 1.75 |

The audit is stricter than it was and still finds none: it now follows a `ScrollContainer` up to the window (`box_*`: the
box itself is past the edge, so no scrolling shows the words), a box squeezed below one line (`squeezed`: the Codex contents had no height at all), speeches
(`RichTextLabel`), a field's hint, and the arrow in an option list. Planted faults: TF4. On the same base the stricter audit
counts inventory 11, map 3, market 1, crafting 5, chronicle 25 and the road question 5; and all 52 card states, the talk and the
arrival card stood at text 1.0. On that base the market's "+" was out of the d-pad's reach at 1.75; it is reached now.

What was changed, and why it looks the same at text 1.0:
- `game/ui/kit/word_row.gd` (WordRow): a row that stands as an `HBoxContainer` while its words fit (TF6 compares the two)
  and goes on on a second line when they do not. Used for every page's tab, filter, search, page-turn and act row.
- `Page.wrap_lines`: when a page is wider than its window, its one-line labels and buttons wrap. A page that fits is never
  touched.
- `game/ui/kit/outer_scroll.gd` (OuterScroll): a page taller than its window scrolls as a whole; its own lists keep five lines.
  It follows the pad's focus past the inner lists (the engine's `follow_focus` refuses there). The right stick moves the
  list first, then the page.
- `UiWindow` goes back to its size when its content needs less: a wrapping line asks for one word a line before it knows
  its width, and the valley map stood 1600 px past the screen for it.
- **The player's text size did not reach** the talk panel, any interaction card a world system opened (each sent its own 1.0),
  the Chronicle Book, the Worldline, the valley map and the arrival card. It does now, per slot.
- The interaction card grows to 1.3 times its width with the text; its title takes the lines it needs (was two, the rest cut).
- The road question scrolls between its title and its keys when it is taller than the screen; the d-pad shows the lit
  plaque before it moves on, so none is passed over unseen.

`test_text_fit_world_cards` opens, in the valley: a talk (pad X, every kind of thing said, the longest real words with nine
choices), a stall (pad X), stations, road meetings, wild places, granary, board, rest, stable, sellswords, muster, needs, water, craft
benches and what each says after a choice, one card with the longest real words, every Realm Ledger page in play, the smith's and
the market's trade window, a chest, the road question, the arrival card, the valley map, the Codex and the notice
board. Systems that share the one card (realm arrivals, villains, stories, wayside, town life, wild encounters, homes)
are held by the longest-words card, not opened one by one. TW4 walks every hub page with the d-pad at text 1.75.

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
   In the valley at the same size: the hub (every page; inventory with a weapon chosen; journal, Rumours; character,
   Factions; council, Banking; chronicle), the Chronicle Book, a talk with Marta, the Quarry Outcrop's card (the longest
   title), the smith's trade window, New Journey's road question. Then text 1.0: the same pages as before, no row moved.
5. The local map window with a famine hamlet: the cross and the word.

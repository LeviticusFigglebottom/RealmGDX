# UI track: evidence and gates

Branch `claude/overhaul-ui`. Everything here was measured on that branch on 2026-12-15, Godot 4.8-beta5, Windows,
AMD Radeon RX 9070 XT, Forward+.

## The images

`before/` is the baseline at `4dcd033`. `after/` is this branch. A file with the same name in both folders is the same
screen. All images are 256-colour PNGs made with `tools/ui_art/quantize_shots.py` (median cut, no dithering); they
show layout, type and contrast, not exact colour.

| Files | What | Captured with |
|---|---|---|
| `01`, `02a`-`02f`, `03`, `12` | Contact-sheet shots: title, pause column, the five settings tabs, HUD with a caption, safe zone | `game/tools/visual_audit/capture_contact_sheet.gd -- only=01,02,03,12 extras=ui` |
| `x10_hub_*` | The ten hub pages | same run |
| `x20`-`x26` | Codex, notice board, atlas, waystone card, station card, road-encounter card, wilderness-site card | same run |
| `x30_pause_dark_place` | Pause in a dark place (after only) | pause menu with `set_dark_place(true)` |
| `x71`-`x75` | Title and its sub-screens at 1920x1080 | `game/scenes/menu/tools/capture_title_screens.gd` |
| `t06`, `t12`, `t13`, `w*` | Empty load screen, Realm Tools, pseudo-localised title, and the title sub-screens at 2560x1080 (after only) | same tool |

Resolutions: 1920x1080 and 2560x1080 for every contact-sheet shot, and 1280x720 as well for `02*` and `03`, which is
what the sheet asks. The extras are 1920x1080.

Pairs that changed shape: the old six-step New Journey is now two steps and an Advanced window, so
`x73_new_journey_step1` is "Your realm", `step4` is "Where you begin", `step2` is Advanced > World Rules and `step3`
is Advanced > History. Seven baseline images with no screen to pair with were removed (old theme step, duplicate
steps, title codex, first frame after Continue).

`02f_pause_settings_accessibility` has no baseline: the old settings had no such tab.

## Judgement against the art direction

"Whimsical, but not cartoony; serious and dark fantasy in some places, beautiful and regal in others."

Every image in `after/` was opened and looked at.

- **Regal:** title, New Journey, Load, Settings, Credits, Co-op, pause. Oxblood leather, gilt frame, small caps. This
  reads as intended at all three resolutions.
- **Dark fantasy:** station, road-encounter, wilderness-site and waystone cards, Arms & Standing, Forge and Anvil,
  Satchel and Belt (riveted iron, ember accent), and the cold-iron pause arch in dark places.
- **Whimsical, not cartoony:** the manuscript pages (journal, chronicle, map, notice board, codex, atlas) with a
  painted vine border and wax seals. No rounded toy shapes, no outlines, no saturated primaries.

Where it falls short:

- **Codex content** still reads like a tool: "I. ARCH (132)", "M9", "VOXEL FOOTPRINT 144x156x128 vox". The window,
  type sizes and contrast are fixed; the words and the ten-tab strip are not.
- **Atlas** has a navy astronomy strip and coloured pin buttons that belong to no material in the kit.
- **Empty hub pages** (companions, council, crime, an empty satchel) are large blank panels with one line of text.
- **Market slate** is a near-black panel inside a parchment page; the two materials meet without a frame.
- **Credits** names repository paths and file names (the text is `CREDITS.md`, outside this track).
- **Safe-zone shot `12`** shows the developer performance panel on purpose; it is not player UI.

## Gates

| Gate | Result | Number |
|---|---|---|
| `ui_layout` static scan | pass | 0 rotated text, 0 full-rect surfaces outside the allow list (7 allowed), 0 unbounded autowrap labels, 58 files |
| `ui_layout` probe, runtime findings | **fail as shipped: 232** | 0 after the two probe fixes below, over 2283 visible rects in 76 runs |
| Safe-zone walk at 1280x720, 1920x1080, 2560x1080, 3840x2160 | pass with the probe fixes | 0 rects within 20 px of an edge |
| Caption at 1080p | pass | 1 line, pill 44.4 px tall (limit 48) |
| All text upright | pass | 0 rotated in the static scan and in the probe |
| WCAG 4.5:1, skins | pass | 13 skins, in `test_ui_skin.gd` |
| WCAG 4.5:1, kit | pass | 220 text/background pairs over 4 materials, worst 4.93:1 |
| Minimum text size | pass | smallest text on the 19 valley screens is 12 canvas units = 14.4 px at 1080p (525 texts) |
| `test_ui_skin.gd` | pass | 362/362 |
| `tools/ui_art/gen_ui_art.py --check` | pass | 111 textures match the generator |

### The layout probe

`game/tests/overhaul_checks/ui_layout_probe.gd` was run windowed under the render lock. It sets the window to the
target's aspect ratio at a size that fits the monitor and scales every rect to the target's pixels (the project
stretches `canvas_items` / `keep_height`, so layout depends only on aspect). 3840x2160 is therefore the 16:9 layout
scaled, not a native 4K window. It opens 19 screens at each of 4 resolutions: HUD, pause, ten hub pages, and through
the scene's probe hook the codex, atlas, notice board, station, road encounter, wilderness site and waystone.

As shipped the check reports 232 runtime findings. None is a visible fault:

- **218** are rows of a scrolled list that lie below their ScrollContainer (codex index and entry text, notice-board
  writs). The probe records a control's full rect and does not clip it to the scroll area, so rows that are not drawn
  are reported as "within 20 px of the edge".
- **14** are rounding. The probe snaps rects to 0.1 px and the check flags any sibling overlap above 4 px2, so two
  stacked labels 1075 px wide that touch are "overlap by 107 px2", and a window inside its scrim is flagged when
  rounding makes the overlap a hair smaller than the window.

With a copy of the probe that clips to scroll areas, and an overlap test that ignores strips under 0.5 px, the same
build gives **0 findings**. The probe and the check belong to another track; both fixes are requested in the UI
requests file (items 15 and 16). Until they land, `overhaul_checks_ci.sh` fails on this gate when given the probe
output.

### What the measurements do not cover

- Text sizes were read from Label, Button, LineEdit and RichTextLabel theme sizes. Text drawn by hand on a canvas
  (the notice-board clue web, the map) is set to 12 or more in code but was not measured by the probe.
- Kit contrast is computed from each material's ink and the fill colour of the art behind it. The `hud_iron` wash is
  see-through, so text on it also depends on the world behind; cards no longer use it.
- Disabled and placeholder text is below 4.5:1 by design and is listed as exempt in the skin suite.
- The title screens are not in the layout probe (it loads the valley). They were checked by eye at 1920x1080 and
  2560x1080.

## Tests changed to the new design

No test was deleted. These assertions described the old design and were rewritten:

| Test | Was | Now |
|---|---|---|
| `tests/test_unified_playable_audit.gd` MENU_UX | Continue always shown, quick-entry buttons on the title | Continue hidden without a save, Credits as a text link, quick entries inside Realm Tools |
| `tests/wave8_hud_wiring/test_wave8_hud_perf_l10n.gd` W8D-19 | World preview card, full-screen panel margins | Nav column inside the stage by 26 px or more, no preview card, window margin 26 px or more |
| `tests/wave7_valley/test_wave7_valley_stations.gd` W7-05 | Waystone opens the codex | Waystone opens its card; the codex opens from the card's choice |
| `tests/wave5/test_playable_wave5_integrated.gd`, `tests/grand_audit/test_grand_full_game_e2e.gd` | same | Press the card's choice before checking the codex |
| `tests/wave8_encounters/test_wave8_valley_encounters.gd` W8-06, W8-20, W8-28 | Waystone codex; four action buttons; panel size in fixed pixels | Waystone card; three choices; card size scaled to the viewport |
| `tests/wave9_wilderness/test_wave9_wilderness_sites.gd` W9-06, W9-27, W9-30 | Waystone codex; fixed pixels; quick-switcher tabs | Waystone card; scaled size; opening another site replaces what the one card shows |
| `scenes/valley/tests/test_valley_polish.gd` INPUT | Shift+W opens the worldline for anyone | A player's Shift+W opens nothing; with the developer flag it opens. Still fails: see below |
| `audio/soundscape/tests/test_soundscape_integrated.gd` | Three sound captions on screen at once | One shown, one waiting; the earlier line is let run out |
| `polish/accessibility_verifier.gd` (used by the M14 suite) | Subtitle and bark both on screen | One on screen and one waiting counts as both delivered |

## Wider suites

Headless, one process per suite. "Base" is `4dcd033`. "Integration" is `30aea9c`, the commit merged into this branch.

SUITE_TABLE

## CI scripts

CI_TABLE

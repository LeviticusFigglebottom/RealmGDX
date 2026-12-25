# Cloud art report (branch `claude/cloud-ui-art`)

Worker run on 2026-12-15, no Godot. It continued a stopped earlier worker's WIP commit (`f4ee6e8`). That commit had
rewritten `gen_ui_art.py`, added `art_common.py`, `ui_compose.py`, `contact_sheets.py`, `render_plates.py`, and revised the
plates, but **had not regenerated the PNGs in `game/ui/textures`** (115 of 123 textures differed from what the generator
now produced) and had no contrast checker, tests, or report.

## Art

- Regenerated all textures from the current generator (`python -I -B tools/ui_art/gen_ui_art.py`, needs Pillow, numpy and
  **scipy**). The generator is deterministic (integer-hash noise, no clock); a test builds it twice and compares hashes.
- Kit pieces added in all four materials (hud_iron, forge_iron, menu_gilt, manuscript): `card`, `card_selected`, `link`,
  `link_hover` (64x64 du cards with margin 20; 64x28 du links with margin 16/0/16/8). menu_gilt's four were already
  checked in; the other twelve are new files.
- Material character in the generator: hammered iron with rivets, worn edges and gadroon edging; gilt with pearl line and
  corner scrollwork on velvet; vellum with fibre, foxing and a painted vine bar; one light direction (top-left) in `metal()`.
- This run: `hud_iron/link` and `link_hover` wash made denser (alpha 0.94, tighter fade) so link words hold 4.5:1 over a
  bright sky. That was the only contrast failure.
- Sheets (assembled panels at several sizes, sample text, mid-tone world stand-in): 
  - before (textures as checked in at `f4ee6e8`): `docs/visual-audit/ui/art/before/*.png`
  - after: `docs/visual-audit/ui/art/after/*.png`
  - sheets: `menu_gilt`, `menu_gilt_parts`, `forge_iron`, `manuscript`, `hud_iron`, `culture_skins`, `scaling` (720p/1080p/2160p and
    below-corner sizes), `grounds` (tiled, shows seams), `pieces`. Rebuild with `python -I -B tools/ui_art/contact_sheets.py --out <dir>`.
  - Note: the "before" sheets use the older PNGs in git, which lack the new card/link pieces in three materials, so those
    sheet cells are blank or fall back there.
- I looked at the after sheets for the four materials. The seams, corner scaling and light direction read cleanly. Known
  rough spots: on the `manuscript` sheet a leftover link sample overlaps the right-hand page cell (sheet layout, not art);
  the forge `link_hover` glow is clipped by its own box edge when the link sits flush against a panel edge.

## Contrast

`tools/ui_art/contrast_check.py` (Pillow + numpy) composites every declared text colour over the actual texture pixels
(nine-slice assembled, ground tile and culture detail overlay laid in as the game does) and takes the worst word-sized
window, not the average. Text colours are parsed from `game/ui/kit/ui_art.gd` and the skin JSON. Report:
`docs/visual-audit/ui/contrast.md`.

- 139 pairs (100 kit, 39 culture skins): **0 under 4.5:1**; lowest passing 4.68:1 (canopy_kin accent).
- 2 disabled-state pairs are under 4.5 and exempt (WCAG inactive component): forge button disabled 3.83, manuscript button disabled 2.54.
- One fix: hud_iron link and link_hover (2.48 and 2.67 before) now pass.
- Assumption: HUD pieces are translucent, so they are tested over a bright sky (#c8d2de).

## Names, sizes, margins

No file removed, renamed or resized; no nine-slice margin or content rect changed. `ui_art.json` changes:
12 new entries (above), and `ground_inset` changed on `forge_iron/recess`, `hud_iron/slate`, `manuscript/leaf`,
`manuscript/page`, `menu_gilt/leaf` (it is read from the JSON by `ui_art.gd`; check these frames in the running game).

## Plates

Nine plates in `docs/ui-mockups/` (journey, pause, hud, character, crafting, map, codex, plus new `title.html` and
`newjourney.html`) follow spec section 7: pause column, one tabbed settings window, interaction card at the right, one-line
caption pill, title with five plaques, two-step New Journey plus Advanced. They use the real textures through
`plates-art.css` (generated from `ui_art.json` by `render_plates.py`). Rendered with headless Chrome to
`docs/ui-mockups/renders/*.png`; I viewed pause, title, newjourney and hud. I did not re-read the character,
crafting, map, codex and journey renders in detail this run. The hub plate set was not re-audited against spec section 7
beyond what the earlier worker did.

## CI

`bash tools/ci/data_tools_ci.sh`: **52/52 gates passed** (after adding two gates: `ui_art tests` and `ui_art contrast`).
The ui_art determinism test skips itself if scipy is not installed; scipy is not in any requirements file, so a CI
box without it skips that test (the other 23 tests run).

## Still to check in the running game

- Nine-slice rendering of `card`/`card_selected`/`link`/`link_hover` in all four materials (never loaded in Godot).
- `ground_inset` changes: no vellum or slate edge gap or double border on page, leaf, recess, slate.
- Link hover glow clipping beside panel edges; HUD link legibility over snow and noon sand.
- Whether the new gilt link and forge/HUD link should be wired by `ui_art.gd` (it already references them).
- Corners at 1280x720 (0.8 px/du) and 4K, against the scaling sheet.

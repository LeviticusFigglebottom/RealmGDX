# UI_SCALE: the interface scale is limited by the canvas, and Settings says so

Cloud T, branch `claude/cloud-t-uiscale`, 2026-12-22. Headless Linux only (Godot 4.8-beta5; window sizes also read
under Xvfb with llvmpipe / NOT GPU-verified).

## What a player sees

Settings > Display & Graphics > Interface Scale goes from 75% to 200% as before, and the choice is saved as chosen. When
words would no longer fit, the interface is shown at the largest scale at which they do, and a line under the slider
says so: "Shown at 125%: at 200% some words would not fit on the screen. Your choice is kept. A larger window makes
everything in it bigger." It is worked out again when the window is resized or goes full screen, when the text size
changes, and when the choice changes; on the Title and in every world. When smaller text would allow more, the line
says at which text size and how much; in full screen the larger window is not mentioned.

## The limit is by canvas, not by window size

The order asked for a limit by the window's size. Measured with real windows, the size does not matter: the project's
stretch (`canvas_items`, `keep_height`, 1600x900) gives the pages a canvas of 1600x900 divided by the scale in every
window, and stretches it to the window.

| Window | canvas at 1.0 | at 1.25 | at 2.0 |
|---|---|---|---|
| 1280x720, 1600x900, 1920x1080, 2560x1440, 3840x2160 | 1600x900 | 1280x720 | 800x450 |
| 1024x768, 900x1200 (bars above and below) | 1600x900 | 1280x720 | 800x450 |
| 3440x1440 | 2150x900 | 1720x720 | 1075x450 |

So 200% is 800x450 on a 4K screen too, and a bigger window can never bring it back; it makes everything in it bigger at
the same scale (one unit is 2 pixels at 125% in 2560x1440, 3 in 3840x2160). The notice therefore does not promise it.
The code reads the canvas from the window, so if the stretch ever changes, a larger window does bring the choice back
(`test_ui_scale_limit` UL4 proves that on a window without stretch).

What changing the stretch would buy and cost (not done; `docs/UI_GODOT_AUDIT_SPEC.md` says keep it): with the canvas
growing with the window (stretch off, or a base size that follows the window) a 2560x1440 window would have
2560x1440 units and could show 200% on 1280x720. The cost: at 100% every page, the HUD and all text would be drawn 1.6
times smaller than now at 2560x1440 and 2.4 times smaller at 4K, for every player who never touched the setting, unless
the default scale followed the screen, which gives the same 1280x720 floor back as a different number. Every photo
approved on a large screen would have to be taken again. It buys no page a smaller canvas; only pages that fit less
room do that.

## Measured: cut words by text size and scale

`TextFitAudit` findings. "Title side" is `test_text_fit_largest` (Title, New Journey, Load, Credits, World Codex, Co-op,
Settings, Mod Manager, creator, Realm Ledger). "World" is `game/tests/ui/ui_scale_grid.gd` (pause menu, ten hub pages,
Chronicle Book, Worldline) in the real valley, in a window node with a size of its own. `-` was not measured.

| Scale (canvas) | text 1.0: Title / World | text 1.25 | text 1.5 | text 1.75 |
|---|---|---|---|---|
| 1.00 (1600x900) | - / 7 | - / 8 | - / 20 | - / 29 |
| 1.25 (1280x720) | 0 / 6 | - / 12 | - / 25 | 0 / 34 |
| 1.30 (1230x692) | - / 7 | - / 14 | 0 / 26 | 8 / 36 |
| 1.35 (1185x666) | 0 / - | - | - | 17 / - |
| 1.40 (1142x642) | - / 13 | 4 / 30 | 13 / 34 | - / 51 |
| 1.50 (1066x600) | 0 / 25 | 13 / 43 | - / 51 | 45 / 60 |
| 1.60 (1000x562) | 26 / 43 | - / 50 | - / 54 | - / 85 |
| 1.75 (914x514) | 55 / 50 | - / 75 | - / 87 | 93 / 97 |
| 2.00 (800x450) | 97 / 80 | - / 94 | - / 113 | 114 / 113 |

Read from it:

- The Title side alone would allow 1.50 at text 1.0, 1.25 at text 1.25 (4 cuts at 1.40; 1.30 not measured), 1.30 at text 1.5
  and 1.25 at text 1.75.
- The world's pages cut words at every scale, 1.0 included: a scale limit cannot mend those (another part fixes the
  pages at 1280x720). What the scale adds starts under 1280x720 at every text size: up to 1.25 the count at text 1.0
  does not rise (7, 6), at 1.40 it doubles (13). At text 1.25 to 1.75 the step from 1.0 to 1.25 adds 4 to 5, three of
  them the Chronicle Book's page-turn row below the window's edge.
- So today the limit is 1280x720 at every text size: 125%. The numbers do not support a larger one for smaller text
  until the world's pages fit a smaller canvas.

## The one table, and how to loosen it

`AccessibilityLive.SMALLEST_CANVAS` (`game/polish/accessibility_live.gd`): one row per text size, smallest canvas its
pages keep their words on. A text size between two rows uses the larger one's. Everything else (the limit, the notice, the
offer of smaller text, the page gate) follows the table. Once the hub pages are fixed:

1. `godot --headless --path game --script res://tests/ui/ui_scale_grid.gd` (~10 min): the World column again.
2. `TEXT_FIT_ROW="1.0 1066x600"` in the environment of `test_text_fit_largest`: the Title column for one row.
3. Change the row; run `test_text_fit_largest` (it measures every row) and `test_ui_scale_limit`.

Up to 1.50 at text 1.0 is there to be won: the notice then offers it by itself ("With Text Size at 100% it can be shown
at 150%").

## Proof

- `test_ui_scale_limit` (18): Title in a real Window node with the project's stretch, Settings by key presses: 200% at the
  largest text, the notice, the choice on disk, six window sizes, room gained and lost, text size both ways (with a
  planted table of two different rows, since today's are equal), slot 1 untouched. Planted: a scale put on without the
  limit; a window that does not follow its size.
- `test_accessibility_live_reach` A6b: 200% by pad in the valley's pause menu: shown at 1.25, told why.
- `test_text_fit_largest` (66): every row of the table, 0 cut.

A headless root window has no size (`root.size = ...` is ignored; it stays 0x0), and with the stretch switched off it is
a 2x2 canvas. A test that measures a page must put it in a Window or SubViewport with a size.

## For the PC to photograph

1. Settings > Display & Graphics at 1600x900, Interface Scale at 200%, Text Size 100% and 175%: the line under the slider.
2. The same in full screen at 2560x1440 or 4K: same scale, everything bigger, no word of a larger window.
3. The valley's HUD, a hub page and the pause menu with 200% chosen.

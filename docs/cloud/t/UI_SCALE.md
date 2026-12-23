# UI_SCALE: the interface scale is limited by the canvas, and Settings says so

Cloud T, branches `claude/cloud-t-uiscale` and `claude/cloud-t-text175`, 2026-12-22. Headless Linux only (Godot 4.8-beta5; window sizes also read
under Xvfb with llvmpipe / NOT GPU-verified).

## What a player sees

Settings > Display & Graphics > Interface Scale goes from 75% to 200% as before, and the choice is saved as chosen. When
words would no longer fit, the interface is shown at the largest scale at which they do, and a line under the slider
says so: "Shown at 175%: at 200% some words would not fit on the screen. Your choice is kept. For larger words, turn up
Text Size: every page keeps its words up to 175%. A larger window makes everything in it bigger." It is worked out again when the window is resized or goes full screen, when the text size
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

`TextFitAudit` findings, in its strict form (a scroll box past its window, a box squeezed under one line, speeches, field
hints and option arrows count too). "Title side" is `test_text_fit_largest` (Title, New Journey, Load, Credits, World Codex, Co-op,
Settings, Mod Manager, creator, Realm Ledger). "Hub" is `ui_scale_grid.gd`: pause menu, ten hub pages and every tab of their
own, Chronicle Book, Worldline, in the real valley on `TextFitHost`'s screen. Title side / Hub, measured on the commit
before the one that set the table to 914x514 for good (`8749e515`):

| Scale (canvas) | text 1.0 | text 1.25 | text 1.5 | text 1.75 |
|---|---|---|---|---|
| 1.00 (1600x900) | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 |
| 1.25 (1280x720) | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 |
| 1.40 (1142x642) | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 |
| 1.50 (1066x600) | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 |
| 1.60 (1000x562) | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 |
| 1.75 (914x514) | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 |

The world's own windows (`test_text_fit_world_cards`: talk, every kind of card, trade, chest, ledger in play, road question,
arrival card, valley map, Codex, notice board) and the inn's talk (`test_text_fit_inn_talk`): 0 on 914x514 at all four text
sizes. So the limit is 914x514 at every text size: 175%. It was 1280x720 (125%), then 1066x600 (150%). 2.00 (800x450) was not
measured again.

**Text 1.0 at 100% looks as it did.** Every Label and Button of the hub's ten pages, the Chronicle Book, the valley map, a card, the
ledger, the trade window and the pause menu was compared by place and size at 1600x900 with the tree before this work
(`127ed6ae`). The first form of the wrapping rows had moved things there (the hub's header stood on two lines on seven pages, the
quick bar on two, the trade window lost a column); that is mended and TF6 holds the header's case. What still differs: the
journal's Rumours tab, whose name was cut before (up to 14 units), crafting's two act buttons (13), and the Chronicle Book, whose
first leaf now scrolls 15 units instead of making its window that much taller.

What gives way on a small canvas, so that words need not: tab, filter and foot rows go on on a second line; a page taller than
its window scrolls as a whole; the pack stands in three to six columns and the maker's tag, the forge's tag and the ledger's index go over or under their
neighbours when even that is too wide and the trade window's heaps in two to five; the
paper doll, the creator's figure, the Codex plate and the valley map's sketch get smaller; the realm cards stand two a row. There
is no second layout for any page: the same row wraps.

**Layout that answers itself.** At text 1.75 on 1000x562 a card fitted itself back and forth in deferred calls until the
engine's message queue was full and the game crashed. `game/ui/kit/layout_guard.gd` holds such work to eight calls a frame;
use it wherever `minimum_size_changed` leads to a deferred fit (TF7).

## The one table, and how to loosen it

`AccessibilityLive.SMALLEST_CANVAS` (`game/polish/accessibility_live.gd`): one row per text size (1.0, 1.25, 1.5 and 1.75; the
middle ones are there because a page can cut a word at 1.25 that it wraps at 1.75, as the Codex chapters did), smallest canvas its
pages keep their words on. A text size between two rows uses the larger one's. Everything else (the limit, the notice, the
offer of smaller text, the page gate) follows the table. To loosen a row:

1. `TEXT_FIT_ROW="1.0 1000x562,1.75 1000x562"` in the environment of `tests/ui/ui_scale_grid.gd` (the hub, ~5 s a page), of
   `test_text_fit_largest` (the Title side) and of `test_text_fit_world_cards` (the world's windows): any rows, in one run.
2. Change the row; run `test_text_fit_largest`, `test_text_fit_in_world` (with the d-pad's reach), `test_text_fit_world_cards`,
   `test_text_fit_inn_talk` (each walks every row of the table) and `test_ui_scale_limit`.

A larger scale at smaller text is offered by the notice by itself as soon as the table has one ("With Text Size at 100% it
can be shown at 185%").

## Proof

- `test_ui_scale_limit` (18): Title in a real Window node with the project's stretch, Settings by key presses: 200% at the
  largest text, the notice, the choice on disk, six window sizes, room gained and lost, text size both ways (with a
  planted table of two different rows, since today's are equal), slot 1 untouched. Planted: a scale put on without the
  limit; a window that does not follow its size.
- `test_accessibility_live_reach` A6b: 200% by pad in the valley's pause menu: shown at 1.75, told why.
- `test_text_fit_largest`, `test_text_fit_in_world`, `test_text_fit_world_cards`, `test_text_fit_inn_talk`: every row of the table, 0 cut.

A headless root window has no size (`root.size = ...` is ignored; it stays 0x0), and with the stretch switched off it is
a 2x2 canvas. A test that measures a page must put it in a Window or SubViewport with a size.

## For the PC to photograph

1. Settings > Display & Graphics at 1600x900, Interface Scale at 200%, Text Size 100% and 175%: the line under the slider.
2. The same in full screen at 2560x1440 or 4K: same scale, everything bigger, no word of a larger window.
3. The valley's HUD, a hub page and the pause menu with 200% chosen.

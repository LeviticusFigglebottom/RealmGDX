# Which page cannot be done by mouse alone (cloud T, 31 December)

Order of the lead, 31 December: every page, card and board, read and driven by `InputEventMouse`. Base `claude/cloud-z-b11`
fab4e31a8e with INTERFACE's `prod-pointer` 1ac1c48b11; the table says what stood on fab4e31a8e, and what cures it.

## 1. What a player with only a mouse could not do

| # | Page | On fab4e31a8e | Now |
| --- | --- | --- | --- |
| 1 | **Every shared card in the valley**: rest, waystones, trades and businesses, court, council hall, companions, meetings on the road, places, stories, war | The pointer stayed caught, only keys answered. Seen in a real window (X11) on three of three | Cured: INTERFACE's one rule (`MouseCaptureOwner`, prod-pointer) |
| 2 | **A shop's boards** | The pointer chose each ware it passed on the way to "Buy": he pressed a linen hood and got a quarterstaff | Cured (`exchange_window.gd`, carried by prod-pointer; INTERFACE's new trade window follows) |
| 3 | **The map, "mark this place"** | The five signs stepped 24 px away from under the pointer each frame: none could be clicked | Cured (`map_screen.gd`) |
| 4 | **The start choice**, a newcomer's first page | "Decide later" was the Esc key alone | Cured: a button (`road_choice_panel.gd`) |
| 5 | **Photo mode** | Only the wheel did something: no picture, no turning, no way out | Cured: four buttons, a drag turns, a click brings the hidden card back (`photo_mode.gd`) |
| 6 | **The Chronicle Book** | No button to close it | INTERFACE has it (`prod-interface-p4`) |
| 7 | **An empty chest** | A thing dragged onto it is not taken; a click on the thing lays it in | Open, small: INTERFACE (`exchange_window.gd`, the well takes no drop while it holds nothing) |

## 2. What needs a key by its nature
- **A name to write** (creator, own place, save's label): the letters. Each has a button to take it or leave it.
- **Settings, Controls:** the new key itself.
- **From the world to a page:** E at a thing, or Esc. From the pause menu every page is a click away: journal and map, codex, ledger, almanac, settings, save, photo mode.
- **The anvil** (hands, no page): left button strikes, right button pumps; quenching (E) and stepping back are keys. For whoever has the forge: a line on the screen names them, a click does neither.
- **Digging and building** (hands): the left button sets a piece; turning, changing and taking up are keys.

## 3. What was driven
All in `game/tests/ui/`; the audit is `mouse_reach_audit.gd`. Asked of each page: is the pointer free; does it get hold of
everything that can be worked, the wheel turned to it; does a click put the page away.

| Suite | What | Result |
| --- | --- | --- |
| `test_mouse_title_screens` | Title, New Journey, Advanced, Load, Credits, Codex, Co-op, Settings, Mods, creator | 40 of 40 |
| `test_mouse_every_card` | every lane's card, 1600x900 and the largest text on 914x514 | 180 different cards, each at both sizes: 1458 of 1458 |
| `test_mouse_every_page` | 124 valley windows: hub, ledger, stations, meetings, sites, waystones, shops, chest, talk, rest, start choice, photo mode, Settings | whole at normal text but for the Chronicle Book (row 6), which stays red until INTERFACE's Close is joined; section 4 for the largest |
| `test_mouse_every_page_hamlet`, `_inn`, `_vault` | their stations, tables, talks, pause menus, the altar and its seals | inn: all green; Vault: 91 of 91; hamlet: 75 of 75 (alone on the box: it wants 5 GB and more) |
| `test_mouse_business` | thirteen pieces of business from beginning to end, the pointer moved as a hand moves it | 56 rows green on the cures |
| `mouse_window_probe.gd` (by hand, needs a display) | the system's own pointer over seven kinds of page | free on 7 of 7 with the cure, on 4 of 7 before |

**Not seen:** pictures, Windows, a second screen, a pad and a mouse together. A page is "whole" here when everything on it can
be clicked; whether a newcomer understands it is QA's question.

## 4. The largest text on the smallest screen (1.75 on 914x514)
- **Settings opened from the pause menu ran off the right edge:** Back and every switch stood at x 996 of 914. Nobody could
  leave it or set anything by mouse. Cured in `ui_window.gd`: the window goes over the pause column instead.
- **Lists that are very long there, for INTERFACE to judge:** the smith's patterns are 12,400 px high in a window of 80 px
  one can see, some 430 turns of the wheel; Settings, Controls some 290. Reached, but nobody will do it. Tabs by kind, or
  one scroll box instead of three inside each other, would help.
- **Settings, Controls:** the line that explains a row stands below it there and goes with the pointer, so the page shifts
  by its height once as he comes to the next row. He has to aim twice. Small; INTERFACE.
- Everything else is whole. The wheel turns the inner list first and the page only when the list is at its end: right, but
  with three boxes one has to hold the pointer beside the list to move the page.

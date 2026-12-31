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
| `test_mouse_title_screens` | Title, New Journey, Advanced, Load, Credits, Codex, Co-op, Settings, Mods, creator | RES_TITLE |
| `test_mouse_every_card` | every lane's card, 1600x900 and the largest text on 914x514 | RES_CARDS |
| `test_mouse_every_page` | 124 valley windows: hub, ledger, stations, meetings, sites, waystones, shops, chest, talk, rest, start choice, photo mode, Settings | RES_VALLEY |
| `test_mouse_every_page_hamlet`, `_inn`, `_vault` | their stations, tables, talks, pause menus, the altar and its seals | RES_PLACES |
| `test_mouse_business` | thirteen pieces of business from beginning to end, the pointer moved as a hand moves it | RES_BUSINESS |
| `mouse_window_probe.gd` (by hand, needs a display) | the system's own pointer over seven kinds of page | free on 7 of 7 with the cure, on 4 of 7 before |

**Not seen:** pictures, Windows, a second screen, a pad and a mouse together. A page is "whole" here when everything on it can
be clicked; whether a newcomer understands it is QA's question.

## 4. The largest text on the smallest screen (1.75 on 914x514)
RES_LARGE

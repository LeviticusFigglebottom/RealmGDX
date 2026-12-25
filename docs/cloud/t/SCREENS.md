# Every page, panel and card a player can open (cloud T, slice row 15)

Tree: `claude/cloud-t-one` 75508c53 and later, walked by reading the code of every lane (each `InteractionCardPresenter`,
each `ModalCard`, each `UiWindow`, each `CanvasLayer` of the game), 23 December 2026.

**How the tests are named in the table** (all in `game/tests/ui/`)

| Mark | Suite | What it asks |
| --- | --- | --- |
| P1 | `test_pad_reach_all_screens` | title side and ledger: opened, every control reached, stepped and left by pad |
| P2 | `test_pad_reach_in_world` | pause menu, hub, Chronicle Book, Worldline by pad in the valley |
| T1 | `test_text_fit_largest` | title side and ledger: no cut words, five text sizes on their smallest canvas |
| T2 | `test_text_fit_in_world` | pause menu, hub with every tab of its own, Book, Worldline: words and pad reach |
| T3 | `test_text_fit_world_cards` | talk, cards, trade windows, ledger in play, map, codex, board, road choice, arrival: words |
| C | `test_every_card` (new) | every lane's card in the valley: opens, words, shape, focus seen, pad reach, the hero stands, B and he walks |
| L | `test_every_place_page` (new) | the launcher's folio, valley windows, hamlet, inn and Vault: the same, and the player's text size |
| Z | `ui/tests/test_ui_safe_zone` | title side, pause, HUD, caption, one card at 16:9, 21:9 and 16:10 against the edges |

C and L measure 1600x900 and 2100x900 (16:9 and 21:9) at text 1.0 and the largest text on its smallest canvas. The rule of
shape is `polish/page_shape_audit.gd`: the safe margin kept, inside the middle 16:9 frame where the HUD stands, no strip,
no running text of more than 120 letters a line.

## 1. Before the world

| Page | Opened by | Pad | Words | Shape |
| --- | --- | --- | --- | --- |
| Title | the start | P1 | T1 | Z |
| New Journey: your realm, where you begin | Title | P1 | T1 | Z |
| New Journey: Advanced (world rules, history) | New Journey | P1 | T1 | Z |
| Character creator (five pages) | New Journey | P1 | T1 | T1 at 16:9, 21:9 (words) |
| Load Journey, Credits, Co-op | Title | P1 | T1 | Z |
| World Codex on the title | Title | P1 | T1 | T1 at 16:9, 21:9 (words) |
| Settings, five tabs, Controls page | Title, pause | P1, `test_controls_remap_page` | T1 | Z |
| Mod Manager | Title | P1 | T1 | T1 at 16:9, 21:9 (words) |
| Loading veil, arrival card | a journey, a long wait | nothing to press | T3 | T3 |
| Road choice, way to begin | the first minute | T3, `test_pad_first_hour` | T3 | T3 |

## 2. Windows in the valley

| Page | Opened by (keys / pad) | Pad | Words | Shape |
| --- | --- | --- | --- | --- |
| Pause menu and its Settings | Esc / Start | P2 | T2 | Z, L |
| Hub: inventory, map, journal, market, crafting, character, companions, council, crime, chronicle | I M J ; ' K P O U L / View and its layer | P2 | T2 | L |
| Realm Ledger, every page | \\ / View + R3 | P1 | T1, T3 | L |
| Chronicle Book, Worldline | F11, F8 / View + X, View + Y | P2 | T2 | L |
| Valley map | hub map, station | L | T3 | L |
| World Codex | hub header, waystone | L | T3 | L |
| Atlas | hub map, waystone | L | L | L |
| Notice board's window | board | L | T3 | L |
| Travel folio | F7 / View + L3, wayposts | L | L | L |
| Trade window (smith, market), chest | a stall's "wares", a chest | T3 | T3 | T3 |
| Talk with a townsperson | E / X | T3, `test_pad_first_hour` | T3 | T3 |
| Controls help (F1) | F1 / View + B | nothing to press | Z | Z |
| Photo mode | minus / RB + Start | `test_photo_mode` | hidden HUD | full screen |

## 3. Cards in the valley (one shared card, `ui/interaction_card.gd`)

Every one is opened by walking up and pressing E / X unless said. All of them: C (and T3 where marked).

| Lane | Cards |
| --- | --- |
| Stations, road, wild sites | the 6 activity stations, 7 road meetings, 4 wilderness sites (T3) |
| Town | notice board, granary, five stalls, watch, inn bed, waiting (N / RB + L3), stable, saddle (T3) |
| Town life (CT) | one card for each kind of business in a town's buildings (T3: four of them) |
| Homes | house for sale (T3), own home, chest, home taken for tax |
| Homestead, needs | door, table, hatch, healer, the well and river (T3) |
| Family | the dice table (T3), the stage, stray, pet, wedding |
| Land (N) | strip, pen, mill race, quarry, hunting ground, buyer |
| Craft | forge, kitchen, bench (T3) |
| Law | lock-up, assize, fence (T3), verdict, back alley |
| Court (CT) | magistrate's bench, a case, the judgment, the stocks |
| Council hall | hall, motions, whom to win over, vote, members' room |
| Lord's works (W) | tax notice, levy, scaffold, rampart |
| Realm | tax collector, bridge-warden, refugee; muster field, sellswords, war band (T3) |
| War (U, MQ) | terms of peace, the allies' answer, march, crown lost, peace dictated; siege |
| Companions | asks to join (six), his question, companion's card, his gear |
| Skills | drill-master, choice by the fire |
| Stories (MQ) | every stage of every great story; the singer |
| Villains, wild (Y) | board, lair, patrol, contact; every kind of meeting on the way; wild places, nests, hunting grounds |
| Road (U, W) | every kind of traveller and his trade; wayside scenes (T3); caravan; waypost, counting house, ferry, news of the road |
| Waystones | the five posts |
| Second theme | the theme's own places (`world/theme_sites`) |

## 4. Other places

| Place | Pages | Pad | Words | Shape |
| --- | --- | --- | --- | --- |
| Hamlet | pause menu, every station, every event, a villager's talk, folio | L | L | L |
| Inn | pause menu, hearth tables, tale tables, a patron's talk, folio | L, `test_text_fit_inn_talk` | L | L |
| Sunken Vault | pause menu, altar and its five seals, trap, Warden, alcove, folio | L | L | L |
| Barrow, generated dungeons | prompts and the HUD only; no page of their own | - | - | - |


## 5. The joined tree's reds, repaired (lane T fix)

| What a player met | Cause | Now | Checked by |
| --- | --- | --- | --- |
| Return to Title with play unsaved: the question ran below the screen at every size (1016 high on 900), and after Stay the pad had no focus | the question stood under the buttons' list, which kept its height | question and buttons share the arch's scroll; Stay gives the focus back to the button that asked | `test_every_place_page*`, "leave?" rows, PF2 |
| Inn, text 1.75 on 914x514: the pause menu was 761 high | no scroll | the buttons scroll in the arch | `test_every_place_page_inn` |
| Vault: the pause menu's line was cut in half at every size | one line, clipped | it wraps; on the lowest canvas the small words over the name give way | `test_every_place_page_vault` |
| Vault, 1.75 on 914x514: the prompt lay over the vitals | the prompt is wider than its column there | it stands over the bottom plates when it would touch them | `test_every_place_page_vault`, HUD rows |
| Travel folio at 1.75: over the edge, wider with every realm seen | lines measured without the page's left border; the seen realms on one line | measured inside the frame; the realms wrap | `test_every_place_page`, `_inn` |
| Atlas at 1.75: pins without any height, the foot cut; a second pin at 1.0 cut the foot | the pin list scrolled inside a page that scrolls; the page's height was taken before the last rows | the whole atlas scrolls, and grows with its rows | `test_every_place_page` |
| Hub at 1.75: the d-pad passed over the button beside the focused one, or the focused row stood out of sight | the engine takes the shortest gap (a long button above wins); the outer scroll was asked before the inner list had moved | a `WordRow` links the buttons of a line; the outer scroll waits for the inner | `test_every_place_page`, PF3 |

A look at one page: `PLACE_ONLY="the atlas,the hub / map" PLACE_TEXT=1.75` with any of the four suites (its count of pages then stays red).

# Who writes the Chronicle (order G025)

`GAME_PLAN.md` 4.2 asks for "chronicle books written by a biased chronicler whose traits colour the text". The F11 book now
has a writer, and a second book on the same years, by a writer of the other side, is sold in the market and by the innkeeper.

## What a player meets

- **F11.** Under the title: who writes, their trade and home, their leaning, whom they hold with and whom they do not love;
  on the first leaf their own opening words. The great matters come first (the realm's wars and seats, the player's deeds),
  then what is nearer home. The last leaf says how many matters the book passes over.
- **Ask why** (a button of the page: arrows and Enter, the pad, the mouse) turns the leaf into the town's plain record of the
  same matters with their causes, exactly the page as it was before there was a writer. What the writer left out is marked.
- **The other book.** A kept market stall has it for 14 coppers, and so has Marta when he talks to her out of doors. It lies beside the town's own: a button of the
  page turns from one to the other and stays at the same matter. It is written out on the day it is sold and never changes;
  after 60 days there is a newer one.
- **The people** (chapter IV) are judged too: "loyal" in one book is "somebody's dog" in the other.
- **The writer dies.** Another living person takes over, and the first leaf says so.

One event, two books (old_empire, seed 11):

> The Empire of Caeliabrook burned Rosiaholt. It was war, and Rosiaholt knew that it was.
>
> The Empire of Caeliabrook burned Rosiaholt. There is a word for people who do that, and it is not 'realm'.

## Rules

| | |
| --- | --- |
| Facts | Names, places, numbers, dates and outcomes are captured from the Chronicle's sentence and put back whole. A line that lost one falls back to the plain sentence. Remarks are opinions or words about the writer, never a new fact. |
| The writer | `ChroniclerShelf.pick_home`: a living, grown person of the Chronicle; the town's own first, then its realm's; by trade (scholar, priest, official, entertainer, noble, merchant ...), then the lowest id. Never a player. Kept until that person dies. |
| The other side | `pick_other`: the realm the town's realm fights, broke from or lost; else the greatest other realm; else, when one realm holds all, another town. Of another temper than the town's writer. |
| Temper | The strongest trait, with what the trade adds, picks one of 13 voices (`voices` in the data). |
| Side | own / foe / none by the subject of the event (a realm, or the realm that holds the place). Each of 89 kinds of event has words for each. |
| Weight | `interest` = base + side + what the voice dwells on + the player's deed + importance - what it skims, times temper, times the knob. Above three marks: the word set, a remark, somebody to blame. |
| Blame | Only somebody who stands in the event, in its true causes (`why`), or the realm that holds the place. |
| Left out | At most 15 in a hundred matters at the default (5 at most): own shame (only voices that hide it), the same small thing a third time, what the voice skims. Never a player's deed. |
| `history.chronicler_bias` | 0: no writer, no second book for sale, the page as it was. 1: default. 2: strongest. |
| Draws | `RealmRng`, `STREAM_CNT_TEXT`, over (world seed, event, writer). No line twice in one book; when a kind's words are spent it is said plainly. |

## Where it lives

- `data/themes/<theme>/chronicle/chroniclers.json`: every word, the weights, the price. The prehistoric theme's copy is a
  layer (`over_default`) that changes the lines with pages, coin and farmland; its writers tell by a fire.
- `game/world/chroniclers/chronicler_voice.gd`: a row, a writer and a knob in, a telling out; `breaks()` is the judge of facts.
- `game/world/chroniclers/chronicler_shelf.gd`: who writes, the books bought, the save (`PLYR`, `chroniclers`).
- `game/ui/chronicle_book.gd`: `hands_source`, `hands`, "Ask why". Without a source the control is what it was.

**To add a line:** put it in a pool. `test_chroniclers` CR1 checks every line of both themes: it must keep every slot of its
kind and match one of the kind's `truth` patterns, so that a line cannot turn a defeat into a victory. `{a}` is a name in the
middle of a sentence, `{A}` at its start, `{a1}` the same person a second time; `{us}` / `{them}` in kinds with two equal sides.

## Proof

`game/tests/chroniclers/test_chroniclers.gd` (three real Chronicles, one of 300 years; planted faults) and
`test_chroniclers_play.gd` (New Journey, keys only). The other readers of the Chronicle (the journal's page, the Worldline,
`ChronicleViewerScreen`, `export_plain_text`) still speak in the plain voice.

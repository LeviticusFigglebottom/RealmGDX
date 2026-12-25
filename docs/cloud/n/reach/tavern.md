# Lane N: evenings at the Flagon

Ledger A107 (dice and cards, cheating, the owner's greed) and A108 (a ballad's subject). Branch `claude/cloud-n-tavern`, on
`claude/cloud-n-living`. Linux headless; NOT GPU-verified.

## What a player meets

**The table** by the Flagon's door has two games now: the bone dice as before, and **one-and-twenty**: two cards each from the
faces one to ten, one of the house's shown; another card or hold; past twenty-one is lost; the house draws to seventeen. Esc in
mid-hand holds. Both count for the night's eight rounds and hundred copper.

**The house keeps a share of a win**, five in the hundred and more or less by the keeper's greed. The card says it.

**He may cheat.** One row: "Play it straight" or "Cheat this round". At dice he turns one of his two dice over, if that helps
him. At cards he sees the next card. Whether anyone sees it depends on the folk near the table, the stake, how often he tried
tonight, and his roguery; the row says in words how it stands. Seen, the stake is gone, the table is shut to him for four days, and
those who saw it think less of him and tell it on (a Lie before witnesses: no crime, no fine).

**The barrel.** "Sing a ballad" asks which. Three a night, out of the town's own matters:

| Song | What it does |
| --- | --- |
| an old one | nobody minds it |
| praise of the ruler, or mockery (turn about by the night) | the guard likes the one and not the other; the folk the reverse when times are hard |
| the town's own trouble (siege, hunger, fire, ruins, war, tyrant, unrest, a good harvest), or how the town began | fewer coppers, more goodwill |
| his own deed (the crag's captain or his men, grain brought, somebody rescued...) | word of it goes to whoever had not heard; who dislikes him likes him less |

A song they heard within two nights brings little and moves nobody.

## Bounds

A night at the barrel stays under 14 copper. A beginner's best night of cheating is reckoned at under a third of an honest day
(`test_n_tavern_unit` BOUND). Rolls: `RealmRng`, `STREAM_PLR_GAMBLE`, by the round's id: a reload deals the same cards.

## Proof

| Test | What | Planted |
| --- | --- | --- |
| `test_n_tavern_unit` | the sums of dice, cards, the cut and the cheat over 6000 rounds each | `N_TAVERN_PLANT=cut`, `blind` |
| `test_n_tavern_e2e` | New Journey, the interact key and the cards' rows | `N_TAVERN_PLANT=blind`, `deaf` |

## Saved

Nothing new: a round carries `sleight`, a performance `subject`, in the family's saved ledgers (TRVL `livelihoods_json`). Older
saves have neither and read as straight play and no song.

## Shared files

`game/livelihoods/family_heir_pets.gd` (the cards, the cut, the turned die: optional table rules, other callers unchanged),
`livelihoods_session.gd` (`tavern_gamble` with `target_call` "cards"). No edit in `game/ui`, `game/rig` or `living_valley.gd`.

## For the PC to photograph

New Journey, 18:30, the dice table left of the Flagon's door: the card with its nine rows (does it fit at 16:9 and 21:9?); a hand of
cards in play. 19:00, the barrel: "Sing a ballad", the three titles and their hints.

## Not done

No cards or dice are seen on the table while playing; the card tells it. The other players at the table have no names.

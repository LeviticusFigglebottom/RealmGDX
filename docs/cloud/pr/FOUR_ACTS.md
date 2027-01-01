# Four acts of politics: what he sees and hears within three days

PR, 1 January 2027, for the lead's letter of 11:00 UTC, point 2. Branch `claude/cloud-pr-acts`. **Before** is read in the code of the joined tree (and, where it says so, heard in the older session's sixty days); **now** is proved as the last column says.

**One reader for all** (`RealmNews`, words in `data/surfacing/realm_news.json`): the herald, the crier, the clerk at the realm's hall and whoever one asks on the road read the same event, so they agree on what happened, how, and whose name.

| Act | Town, before | Town, now | Court, before | Court, now | Road, before | Road, now |
|---|---|---|---|---|---|---|
| **A ruler killed** (by his hand, the Crown's plot, a battle, the rope, a rising) | The herald said "{old} is no more" of every change of ruler, **also of one who was voted out and lives**. Country towns: the Chronicle's raw sentence | The herald and the crier say how: killed, fallen, hanged, died, thrown out, out-claimed, voted out. At the hall the realm's colours are **black for three days** | nothing | The clerk says it, and looks at him a moment longer if it was he | nothing | Some of those asked tell it, each in words of their own, then it is talked out; "a stranger had a hand in it. About your height" |
| **A lesser lord killed, hanged, or fallen with the host** | one or two townsfolk, or nobody | cried once, the day after | nothing | the clerk | nothing | as above |
| **An heir or a ruler married** | one person, days later; in the sixty days, of a wedding in his own town: "The carters brought it" | cried once, the day after; where two realms are bound by it, that is said and not the wedding twice; who was wed here is no longer brought by carters | nothing | the clerk, with forty-one candlesticks | nothing | as above |
| **A town's petition: the risen town heard or not** | told in the town and the next ones (batch 14) | also cried in the realm: "Grain is on the road", or "None was sent" | nothing | the clerk | nothing | as above |
| **A petition before the home council** | cried and posted (older work) | the same | the hall's card (older work) | the same | nothing | what was asked, and whether they got it |
| **A claim pressed at a succession** | herald, in the home town; **country towns silent till the crown fell** | the crier has it too | nothing | the clerk has two letters open | nothing | as above |
| **Another realm claims ours by blood** | one resident perhaps | cried | nothing | the clerk has the family tree out | nothing | as above |

**Few and clear.** The herald cries at most two such things a day, the gravest first, each once in a journey, also after a load. On the road about 60 in 100 know of it, for ten days. In ten years of the Old Empire (seed 12) the three realms together had one such matter, in the Shattered Provinces (seed 21) seven: it is rare, so it must not be missed when it comes.

## What is proved, and how
- `test_realm_news`: every kind from its event, with another realm's, a secret one, an old one and a raiders' captain planted and not told; a real ruler killed by the deed the crown story uses; the board, the crier, the clerk, the road, a load; ten years of a real world in whole sentences.
- `test_realm_news_e2e`, by keys from New Journey: only the killing itself and the passing of the days are done by code.

## What is not
- **Only the killed ruler is played by keys.** The wedding, the claim and the petition are proved by test on hand-made events and by what the Chronicle made itself, not met in a play.
- Nobody has seen the black banner in the game: only the prop tool's own preview, NOT GPU-verified.
- The second theme has no words of its own for any of this (it gets these).
- A country town's people do not mourn a ruler; villages do, for one of their own.
- **Cannot happen at all:** the player marrying into a ruling house; a ruler granting what is put into the box for petitions on the square (it answers in two days and never grants). Both would be new things, so I ask before I build.

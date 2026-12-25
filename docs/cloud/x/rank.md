# From nobody to a man of rank (cloud X)

One reading, `ValleyRegard` (`game/scenes/valley/valley_regard.gd`), says what a player is to the people where he stands. Talk, the
street, what people ask and the doors all read it. Words and numbers: `data/progression/regard.json`. What must be remembered is one row
in `ValleyRankVerbs` (PLYR `rank_verbs`, key `regard`, optional in old saves).

| Regard | When |
| --- | --- |
| nobody | no rank and little standing, or a wanted man under his hood. The town greets him as before |
| born | New Journey took up the life of somebody of this place, without a rank (a merchant, a farmer). A noble begins as Elder, the ruler as Councillor, a guard or a soldier as Sworn |
| known | Initiate, or no rank and a standing of 50 |
| sworn, warden, elder, councillor | the rank, while the standing holds it |
| ruler | the realm's own ruler, in his realm |
| fallen | the title is kept, the standing is below what it asks |
| wanted | the one wanted record (`ValleyLaw.record`), before any rank |

**How they speak.** The opening line of a talk and a word in passing are picked by regard and by who speaks (common, trader, guard, child,
old). Somebody whose own opinion is -20 or lower speaks as he pleases, whatever the rank. Six lines a pool, through `LineMemory`; when a
pool is spent for the day the grammar's greeting serves. Family, open enemies and a guard come to arrest are greeted as before. After a
rise, a fall or a recovery the first adult spoken to says so, once. The grammar's own forms of address know
the title too, and that a life taken up here is no newcomer's: nobody asks who he is, no lord calls him commoner (QA, 04:20).

**What they ask** (one a talk, two a day, never in the first hour, never of a wanted or fallen man). Yes and no are both in the menu; a no
costs some of the asker's good opinion, a yes earns some.
- Known and up: anybody may bring the board's work, which goes into the journal as from the clerk.
- Sworn and up: speak for a motion before the council: the next councillor who has not heard him is lobbied (a Councillor's vote stays at the hall).
- Elder and up: put a motion. Traders ask for the tariff, guards for the watch. It is put (`ValleyCouncil.propose`), and the council sits on it.
- Warden, Elder: a guard asks for a shift at the checkpoint by tomorrow night. It is in the journal; a paid shift keeps it, none breaks it.

**Doors.** Rank opened before: paid shift (Initiate); members' rooms, lobbying, the yard's weapon, a manor (Sworn); war band, levy (Warden);
motions, decrees, the court (Elder); the vote (Councillor). Added:
- **The Flagon's room** at half price for a Warden and up in good standing; said on the door's card and by Marta.
- **The realm's bread** at the hall: a loaf a day from Initiate on. The reeve also speaks to a ruler, a fallen member and a wanted man as such.

**Gap 4 closed.** Page K (and the ledger's "Seek a higher rank") no longer raises anybody: it says where the hall is, what it asks and the
dues. K's REQUISITION button is gone; the op itself now gives the real loaf, once a day. A fall below the rank's standing and the way back
are each told once, on the day's turn (never two within three days).

**Test.** `game/tests/life/test_life_regard.gd` (RG0 to RG16). Standing, the warrant and one man's dislike are set by code; the rest is played.
`test_life_regard_station.gd` (RS1 to RS7): four journeys begun as a ruler, a noble, a guard and a merchant of the place.

**Not here.** The Flagon's inside (its people have their own greetings; only the room's price and Marta's word follow rank). Lobbying for a
motion is for the player's own, since nobody else puts one yet. Children never tell the news. Hamlets' people do not read regard.

## For the PC's camera
1. Belorgard by day, as Initiate, Warden, then Elder (`ValleyRankVerbs`): the talk panel with the same resident (Old Wendel), one shot each: does the longest line fit?
2. The same with a guard on the square who asks for a shift: the answers "I'll stand it." and "Find somebody else." in the menu at 16:9 and 21:9.
3. A word over a passer-by's head for a Warden, within six metres, on the square about noon.
4. The hall's card (north-east cottage by the square, E) as an Elder: up to seven buttons with "Draw your bread": does the card hold them?
5. The hall's card for a fallen member (standing below the rank's).
6. The Flagon's door after 18:00 as a Warden: the line about the price.
7. Page K, factions, after "Ask for a higher rank": the hall's words wrap inside the page.
8. A journey begun as a noble ("Rule a Realm"): Ser Aldric's and Lyra's first words.
9. The notice of a fall, the morning after standing drops.

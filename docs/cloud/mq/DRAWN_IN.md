# The world draws him in (cloud MQ, order of 2026-12-22 20:40 ET)

The aim: a man with no rank learns what the place quarrels about by living in it, and can take a hand. No marker, no list.

Read by code (three surveys of `cloud-z-nextfix` 90b5e9c4 + the quest lines), measured where it says so.

## 1. What is true round one town in thirty days

`game/tests/matters/probe_what_is_true.gd`, 9 worlds (old_empire, shattered_provinces, frontier_colonies; seeds 7, 11, 13), nobody touching the world.

| | worlds of 9 |
| --- | --- |
| The realm is at war at any time in the thirty days | 1 |
| A situation (threat, shortage) opens at the town | 3, for 7 to 9 days |
| A succession, crisis, siege, levy or famine at the town | 0 |
| Grain is worthless (`glut`) all thirty days / dear (`scarce`) all thirty | 6 / 3 |
| Timber dear all thirty days | 8 |
| Iron and tools dear all thirty / worthless | 5 / 4 |

**So the great events cannot carry it.** A town that waits for a war says nothing for a month. What is always there is a lasting state somebody gains by and somebody
loses by: a price, the tax, what the council should pay for. The great events come on top when they come.
The bands hardly move in thirty days, so a price alone would be the same talk all month: a matter must move by what people (and he) do, and end.

## 2. Each kind of event: who would know, how he meets it, what he can do

"Unmet" = it exists and play does not bring him to it. Stages: **N** nobody, **K** known man (Sworn, or thought well of), **R** man of rank (Elder, Councillor, officer).

| Event | Who near him knows | How he meets it today | N / K / R today | Verdict |
| --- | --- | --- | --- | --- |
| War declared | Torwald, the guards, Tessa from the road | toast and board; the great line "The War"; **Garren and Vela have it out** (`war_goes_on`), and the grain for it is a matter | enlist, a word / a watch's shift / muster, seek peace, terms: on the same card | **argued** |
| Levy | the guards who leave | board, toast, they are gone | enlist / band / levy | exists |
| Host on the road | travellers, Tessa | board and toast within 1.2 km; **Tessa (the road open) and Torwald (the road shut)** | a word / the watch's shift / muster | **met by talk** |
| Siege | everybody | camp, prices, both sides hire | defend or join / same / treat | exists, the one place with work for both sides |
| Peace, terms | Rowan | toast, board; **Edyth is glad, Garren loses the double pay**; while it lasts Vela wants terms | a word / - / terms, on Vela's card | **met by talk** |
| Succession, ruler's death | Rowan, Aldric | toast, board; **Ser Aldric (a day's quiet) and Maelis (trade on)**; two claimants: the same two | a word / - / plot | **met by talk** |
| A claimant on the wanted board | everybody who is asked | the board; **Dain would welcome it, Rowan fears it** (`usurper`), at the hall the evening before | pay the party, or write down what he sees: evidence the board takes / the same / back, join or expose by R's plot desk, where it lets him | **a matter** |
| Plot | few | nothing, by design | expose or join / lead at standing 2 / seat himself | hidden rightly |
| Decree | Rowan, the crier's post | post and board. Only the player's own: **no ruler of the world decrees anything** | - / - / issues | half missing |
| Tax | Vela, Harl, Rowan | the collector comes every seven days | pay, plead, refuse / - / rate | exists; no one says what it is for |
| Famine, shortage | Marta, Edyth, Dain | news, barks, board work; **dear bread has two sides, in a famine too**; people on the road: Edyth (let them in) and Wendel (count the measures) | carry grain, stand at the door / - / lower the taxes | **both sides** |
| Glut | Wendel, Dain | the matter `cheap_grain` | buy, or lie / - / lower the taxes | **a matter** |
| Caravan late or lost | Tessa, Maelis | news at midnight, board; **Maelis (send men) and Garren (not one)** | escort, raid, a word / the watch's shift / - | **met by talk** |
| The trades' quarrel | Orin, Marta, Lyra | **three want the guild seat on the realm's council** (`guild_seat`, spec G047) | a word, a paper, a round at the Flagon: an errand in the journal / heard at the hall / the same | **a matter**; feuds between two notables still cannot be finished by a deed |
| Bandits | Torwald, Harl | board, villains, the road | fight, join, expose | exists |
| Feast | Odile, Marta | longer hours; "Join the feast" once inside; **a day or two before, Marta (tables) and Odile (bowls)** | give to either, join | **announced** |
| Trial | Rowan, Torwald | his own assize; the lord's bench | is tried / reads the roll / judges | exists |
| New building | - | tier and rebuilding only | - | missing, small |
| **The council's motions** | Vela and Maelis (tariff), Torwald (the watch) | the matters `tariff` and `watch_pay`, the hearing | a paper, a word / takes a councillor aside, for or against / votes | **a matter** |

**What the surveys found missing altogether:** two people speaking with each other (every line is a single bark); anyone who walks to the player with news (only a guard with a warrant does);
work for one thing offered by both sides (outside a siege and the great lines); a trade of his that moves the town's own store, but for grain given to the granary or burnt.

## 3. The answer: matters

One small engine, `TownMatters` (GameSession subsystem, saved, no draw but `RealmRng`), and one provider on `ValleyLife`. A **matter** is one true thing with two sides:

`{ground: what must be true, sides: [two residents and what each wants], talk: the exchange, stages, ends}`

1. **Heard.** The two stand together and speak, line and answer, three to five lines, when he comes near. Nothing pops up. He may walk on.
2. **Joined.** While they stand there he may put in a word for either or ask what it is about. That is all a nobody needs to be in it.
3. **Worked.** Each side has something to do for it, and doing one shuts the other: carry, buy up, ask signatures, stand guard.
4. **Decided.** By a day that both name: at the market by what was done, at the hall by the council's own sitting. He may attend; what he may do there grows with his rank.
5. **Named.** A week later the winner and the loser each have a word about it, and it is his name if it was his doing.
6. **Fetched.** Who has a stake in it is told in person: a runner finds him where he is.

**The first five**, each on a ground measured above:

| Matter | True when | Sides | Decided |
| --- | --- | --- | --- |
| Cheap grain | grain `glut` | Wendel cannot sell his harvest / Dain buys it up for nothing | at the market: a fair price, or Dain's barn |
| Dear bread | grain `scarce` or a shortage | Edyth wants the store opened / Dain sits on his sacks | the granary's real stock |
| Whose iron | iron or tools `scarce` | Orin needs it for ploughs / Torwald for blades | by who gets the next load |
| The tariff or the watch | the council has a motion, or is to have one | Vela wants the stalls eased / Torwald wants the watch paid | the council's own vote |
| The war's price | the realm at war | Torwald wants men / Edyth wants them home | what the town sends |

**Bounds.** One matter at a time in the town and one resting after it (five days); an exchange at most once a day; nothing in the first evening; the stories, the villains and the road keep their own places.
A side's work moves only what is real (the granary, the purse, the council's votes, `ValleyDeeds.record`, standing); where the world does not move, the words do not say it does.

**As built** (`game/world/matters/town_matters.gd` the rules, `valley_matters.gd` the half he sees, `data/matters/matters.json` every word and number):

| Step | How it is met | Bounds |
| --- | --- | --- |
| Heard | the two leave their day, walk to within a few steps of him (or to the square's own places when he is beside them) and speak | from his second day, 9 to 17 o'clock, at most twice a matter and two days apart; they go home after half a minute, and never stand through a wait or a night |
| Asked | whoever he talks to names both, what it is over and whom they hold with (the same person holds with the same side all the matter long); a line in passing now and then | brought up once a person; afterwards only if he asks |
| Joined | the interact key beside them: what it is about, a word for either, a work for either | one word a matter, one side's work; the other's is shut |
| The paper | names asked in the town's own talk; each signs only for the side he holds with | three names, then the councillors lean that way |
| The hearing | the evening before the council's vote both stand at the hall's door; he may speak there, a councillor votes there | 17 to 22 o'clock |
| Fetched | somebody of the town runs up to him with the day of the sitting, and with the outcome | only if he put himself in (the sitting also if he only heard of it); three tries, then it is called out as a notice |
| Named | both sides a week later, in their talk, or at their stall by the interact key | once each |

The sixth matter is the grain for the war (Torwald / Edyth), when the realm is at war.

## 3b. Part two (2026-12-23)

**The guild seat (three sides, spec G047).** The town's guild has one seat on the realm's council for a voice of the trades. It is real: `FactionLedger.seat_delegate` puts its holder among the
councillors for six weeks, who votes as was promised for the seat (`mandate`) on every motion, is counted in "which way they lean", can be taken aside at the hall, and stays when the council is read again
from the Chronicle. Orin would pay the watch and lower the toll; Marta would lower the toll and pay the watch no more; Lyra would pay the watch and leave the toll.
It is the first quarrel of a new journey, and comes again: after `seat_days` (42) the holder's time is up, the seat falls vacant and may be fought over anew. Seven of the trades write a name; his word and the
names he brings are counted with them; the day is said by all three, the book is read that day.
Whoever he takes it up for is an errand in the journal ("Lyra and the guild seat": what is left to do, when it is read), closed as done or failed that day; the losers think less of him, the one he stood by
better, won or lost (`PersonStore.nudge_rel`). When the people lane's `PeopleAmbitions` is in the build it is told instead, once a claimant (`settle(store, holder, template, won, deed event)`),
and writes the event, the mood and the opinions itself.
Asked about themselves, the three have whole lines (`seat_lines`: empty, held, another's, and the day while it is on); everybody else wants something of his own (`ambitions`, which the people lane reads too).
The valley's quest director no longer draws an `ambition_blocked` with nobody behind it (`real_wishes_only`); chronicle/ is untouched.

*Two sessions built this seat side by side; this is the join (2026-12-23).* The play is part two's. From the other: the names `seat` and `seat_until` in the save, the seat falling vacant again, the `ambitions` block.
Given up of the other: scales for Orin, the two who quarrel of the three, prices at the stalls by who holds it (the holder's vote moves the real toll and the real pay instead), forty days (now the six weeks the words say).
Saves of either form load: the matter's older name `trades_seat`, and the seat as one dictionary (`TownMatters.load_shared_dict`, TM20).

**The claimant.** While the wanted board names somebody after the ruler's chair, whoever is asked knows the name, for or against. Dain and Rowan argue it as a matter. Paying the party feeds it, evidence written down opens the
board's own "Expose"; the end adds to the claimant's followers or to the hunt for them (`VillainRoll`). A plot nobody has made public is never mentioned: the plot desk's rows appear only when the desk lets him know, and only about the very person on the board.

**The great events** (`"event": true` in matters.json) are short: two people with opposite stakes, one exchange, one word he may say to either, whatever his rank lets him do, and a word back a week later from the one he agreed with.
True because the herald has just cried it (`RealmWatch.log`), the town's own calendar has the feast, or the Chronicle lost the caravan.
Bounds: none in the first two days, at most two in seven days and three days apart, each once, a feast at most once in a fortnight; and **one exchange a day, whatever it is** (the event before the quarrel).

**Rank.** `acts` in the data name verbs that exist: `decree:<id>` and `terms` (DirectiveDesk), `plot:<act>` (PlotDesk), `watch_shift` (ValleyRankVerbs), pay, give. They stand on the same card, shut with the desk's own reason when refused, and count for their side.
At the hall the sworn may take a councillor aside, for or against. Whoever is Sworn or more is sent for by a runner when a matter begins.

**One strong voice a day.** A quarrel, a great event and a runner each count as the town coming to him of itself (`TownMatters.came`), and it comes once a day: two at odds or a runner, not both. On a day of his own great
line, or when a sign by the road has come to him while a line is open, it does not come at all (`OneVoice`). Two things do not wait: the word that the matter he is in is settled tomorrow, and that evening's hearing; on that day nobody else has anything out before him.
What is held back comes another day (a runner's word within `news_days`); who has already heard the quarrel out is not asked to any more.

**One runner at a time.** While cloud U's `WarMessenger` has a word for him (`WarMessenger.afoot`) nobody of the town sets out; one of the town's who is on his way already finishes, and the war's man waits for him (`ValleyMatters.runner_out`).

**Who is not there.** A matter or an event whose people marched with the levy, or fell with it (`RealmWatch.absent_keys`), does not begin (found in the thirty days: Rowan was away for a whole quarrel of his, and nobody heard a word of it).

**What QA's blind play asked for (2026-12-23).** Whoever is asked says who has the paper and what to do with it (or that a hand is wanted there); asked again he does not repeat himself but says how it stands, who would sign, and where he may be heard.
The rows about the matter stand among the first of the talk's list, with a number key. A keeper who is a side (or who may be asked for a name on the paper he carries) has "A word with ..." on the stall's card.
Full barns are not praised while bread is short or dear in the town, or while the notice board tells of hunger (`ValleyDeeds.bread_short`).

## 4. Proof: thirty days by keys

`game/tests/matters/play_thirty_days.gd`: New Journey by its buttons, then a man with no rank who waits for midday, stands on the green, greets whoever is near, sleeps. Nothing arranged; the board, the journal and the quest pages never opened.
Linux headless, on `claude/one` 53349156 with this branch (llvmpipe / NOT GPU-verified).

| | A Land at War (shattered_provinces), seed 11 | sandbox (the default world), seed 7 |
| --- | --- | --- |
| The quarrels | the stall toll (day 2), the iron (day 11), the watch's pay (day 22) | dear bread (day 2), the iron (day 13), the stall toll (day 24) |
| Heard with his own ears | 6 times, 4 lines each | 6 |
| Could step up | 8 times (2 of them at the hall's door) | 7 (1 at the hall) |
| Told by others he greeted | 7 | 12 |
| Somebody ran up to him | 4 | 3 |
| He took a side / did a side's work | 2 / 2 | 2 / 2 |
| What came of it | the toll lowered, as he spoke; the iron to the forge, without him; the watch paid, as he spoke | the bread stayed shut up, and he had stood at that door; the iron to the watch, without him; the toll left, **against** his word |
| Named a week later | 1 (the driver greets one or two people a day, in turn) | 1: "You stood at his door. I saw you. So did they." |
| SCRIPT ERROR | 0 | 0 |

**What a player would have said, and what was changed for it:** the winner sent a runner even to the man who had stood against him (now his own side sends, won or lost); it was Tessa every time (now never the same twice running);
three people in a row began "You'll have heard ..." (six openings, taken in turn); the word a week later was easily missed (its owner now calls him over). The counts above are from before these four.
**Found only by living it:** a situation in the Chronicle broke the day's reading, and two people still stood quarrelling the noon after a night; both have a check now (VM14).

The driver's own part: it carried Vela's paper but asked nobody for a name, so in the three votes only his word counted, and whether it turned any of them was not measured; that names turn a vote is `test_valley_matters_2` VM10 and VM12.

### Part two, the same two journeys (2026-12-23)

The driver now stands about for a great event too, speaks for the first side in every other quarrel and in every event, and goes to the hall whenever the matter is settled the next morning. Same machine, NOT GPU-verified.

| | A Land at War, seed 11 | sandbox, seed 7 |
| --- | --- | --- |
| The quarrels | the guild seat (day 2), the claim on the ruler's chair (day 13), the iron (day 24) | the guild seat (day 2), the claim (day 13), the stall toll (day 24) |
| Great events | Harvest Home (heard on day 3), a second feast a fortnight later | Harvest Home (day 3), the Fortnight Fair (day 23) |
| Heard with his own ears | 6 quarrels and 2 events | 6 and 2 |
| Could step up | 10 times (2 at the hall's door) | 11 (3 at the hall) |
| Told by others he greeted | 11 | 11 |
| Somebody ran up to him | 4 | 6 |
| He took a side / took on a side's work | 4 / 2 | 4 / 2 |
| What came of it | the seat to Marta, **against** his word for Orin (3 names each and the draw); the town shut its doors to the claimant, without him; the iron to the forge, as he worked | the seat to Orin, as he spoke; the doors shut, without him; the toll left, against his word |
| Named a week later | 3, two of them his: "We lost it, you and me. I'd ask you again." | 2, both his: "You spoke for me. I sit there in a clean shirt because of it." |
| In his journal | "Orin and the guild seat": failed | "Orin and the guild seat": completed; "Vela and the stall toll": failed |
| SCRIPT ERROR | 0 | 0 |

### After the join, A Land at War seed 11 again (2026-12-23, Linux headless, NOT GPU-verified)

The same driver, on the seat's join with next4, the market day, the story hooks and QA's mends. It counts now what came to him of itself each day.

| | |
| --- | --- |
| The quarrels | the guild seat (day 2), the iron (day 13), the grain for the war (day 24) |
| Heard with his own ears | 5 quarrels, 1 hearing, 2 great events (Harvest Home, the Fortnight Fair) |
| Could step up / told by others he greeted / somebody ran up to him | 8 / 6 / 4 |
| He took a side / did a side's work | 4 / 2 |
| What came of it | the seat to Orin, as he spoke; the iron to the forge, without him; the sacks sent, as he paid |
| Named a week later | 4, three of them his |
| Strong voices a day | none on 19 days, one on 10, two on one: the runner who calls him to the evening's hearing, and that hearing |
| SCRIPT ERROR | 0 |

The run before it had a feast announced on the day of such a call, and a whole quarrel nobody heard because Rowan was away with the levy: both are mended ("Who is not there", and the call goes before anything else that day; TM22, VM37).

**What this does not show.** In neither world did a host, a peace, a new ruler, a lost caravan or people on the road come within the thirty days (section 1 says how rare they are): only the feasts were lived.
That each of the others is found where the world tells it, and is played out, is `test_valley_matters_4` VM35 and `test_valley_matters_3` VM27 (a host cried by the herald's own code).
The driver takes a paper and asks nobody for a name. Its man has no rank: the acts of rank are `test_valley_matters_4` VM31 to VM34.

Next: QA plays it blind and says in plain words what the realm's quarrel was about.

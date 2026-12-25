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
| War declared | Torwald, the guards, Tessa from the road | toast and board; the great line "The War" | enlist / - / decree, campaign | exists; nobody argues about it |
| Levy | the guards who leave | board, toast, they are gone | enlist / band / levy | exists |
| Host on the road | travellers, Tessa | board and toast within 1.2 km | - / - / command | unmet by talk |
| Siege | everybody | camp, prices, both sides hire | defend or join / same / treat | exists, the one place with work for both sides |
| Peace, terms | Rowan | toast, board | - / - / sets terms | unmet by talk |
| Succession, ruler's death | Rowan, Aldric | toast, board | - / - / plot | unmet by talk |
| Plot | few | nothing, by design | expose or join / lead at standing 2 / seat himself | hidden rightly |
| Decree | Rowan, the crier's post | post and board. Only the player's own: **no ruler of the world decrees anything** | - / - / issues | half missing |
| Tax | Vela, Harl, Rowan | the collector comes every seven days | pay, plead, refuse / - / rate | exists; no one says what it is for |
| Famine, shortage | Marta, Edyth, Dain | news, barks, board work with one giver | carry grain / - / decree | exists, one side only |
| Glut | Wendel, Dain | **no event, only the market page** | - / - / - | **missing** |
| Caravan late or lost | Tessa, Maelis | news at midnight, board | escort, raid / - / - | exists |
| Guild quarrel | Orin, Vela | the Chronicle has the word and never says it; feuds between two notables are real | - | **missing**; the feud's quests cannot be finished by a deed |
| Bandits | Torwald, Harl | board, villains, the road | fight, join, expose | exists |
| Feast | Odile, Marta | longer hours; "Join the feast" once inside | join | unmet: nobody says it is coming |
| Trial | Rowan, Torwald | his own assize; the lord's bench | is tried / reads the roll / judges | exists |
| New building | - | tier and rebuilding only | - | missing, small |
| **The council's motions** | Vela and Maelis (tariff), Torwald (the watch) | a card at the hall's door, for whom goes there | reads / lobbies / proposes, votes | **unmet**: it sits every seven days on real notables, and no one in town speaks of it |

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

The sixth matter is the grain for the war (Torwald / Edyth), when the realm is at war. The lord's messenger is U's (`claude/cloud-u-messenger`).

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
Next: QA plays it blind and says in plain words what the realm's quarrel was about.

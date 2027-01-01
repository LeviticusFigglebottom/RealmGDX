# A first evening in any town

QUESTS, 1 January. A plan that has been agreed; **nothing of it is built**. It is built once Ser Aldric's lesson and the seven lives taken over are READY. It reaches every beginning that is neither the preset (that keeps "Wilkin's Wagon" in Belorgard) nor an existing life (that has X's own morning).

## What is there already
Every generated town has one matter of its own in three beats, picked from true facts of the world (`TownMatter`, `data/themes/fantasy/towns/matters.json`, 11 matters). A village has its own (`HamletBook`). `docs/cloud/z/REACH.md` shows that a village's matter comes up as soon as Wilkin's line lets go of the screen. So there is no second source of quests: **the evening takes the town's matter of the day** and gives it a beginning. One thing goes on at a time.

## What he meets
1. **Arrival.** The goal: "Find a bed in {town}. {inn} is by {place}." The inn's own keeper speaks to him as he comes in. The bed has its price; with an empty purse he pays in the morning. In a town without an inn a neighbour or the temple puts him up.
2. **Somebody who needs something.** The keeper names one person of that town, says what the trouble is, and why it touches the keeper. That person can be walked to and is up at that hour; if not, it is said for the morning, with the hour.
3. **One thing to do, small enough for a newcomer.** Four shapes, chosen by the matter: hear the other side, fetch or carry, find somebody, stand a watch. Where it is dangerous the town's drill master offers his lesson first. A dungeon comes in only where the record has a mouth and the matter leads there.
4. **What came of it.** Whoever asked says it to his face, and something in the town shows it: a price, a shelf, a door that stands open, a sign. The matter's later beats follow on their days.

## Rules
- **An offer, not a rail.** Whoever walks out at the gate, goes to the smith or goes down a dungeon has chosen. Nothing nags; the goal goes quiet after that one evening. What he let lie takes its course, and the town shows it later.
- **Who he is colours who asks, and how.** What he chose in the maker (soldier, healer, thief, trader, poor, of another people) decides which side of the matter he hears first and in what tone. A thief is asked for another thing than a healer.
- **Three tellings of each matter**, and people and land speak in them (fen, clans, empire): another manner, other things named, not only other words.
- **After it he knows three things without a list:** where he sleeps, whom he can turn to, and one line towards something larger in this country: a war, a lord, a place.
- The town's ordinary errands, news and goals are held back for this one evening and no longer.

## Six new matters for quiet towns
Small and human. Each has two true ends, and each leaves a trace that can be seen or heard the week after.

| matter | the two ends | the trace |
|---|---|---|
| the wedding | it is held, or it is called off | a garland on a door, or two houses that do not greet |
| the lost beast | brought home, or found dead or sold | the beast in its yard, or an empty stall and a dearer milk |
| the stall | one keeps the place, or it is shared | who stands there on market day |
| the child who will not come home | goes home, or stays where it is | where the child is seen, and what its mother says |
| a debt at cards | paid, or struck out | a thing of value back on its shelf, or gone |
| a grave without a name | the name is found, or given | the words on the stone |

Ends and traces are a first draft; they may change as they are written.

## How it is bound
One small script, `FirstEvening`. Places by role from `HomePlace` (`HOME_ANYWHERE.md`); until that exists the place is read from `start.place` behind one function, which alone changes later. People by office from the town's cast. Trouble from `TownMatter` or `HamletBook`. In the data each matter gets a part "first": who asks, why, the small task, the ends, by when, the three tellings. A matter without that part never makes a first evening. Goal, mark and journal go through `QuestGoal` and `OneVoice`.

## What I need, and from whom
- **WORLDGEN:** `HomePlace.of`, above all `inn`, `yard`, `square`, `mouth`.
- **PEOPLE:** who holds inn and yard, by building, in every beginning but the preset.
- **N:** a master in the yards of the other towns.
- **X:** nothing changes for an existing life. Tell me if a mood or a matter should be shared.
- **Z:** the first help in `cloud-z-p4-reach` (the line waits in Belorgard) stays until this replaces it.

## Order
1. The evening and the matter, in towns and villages.
2. The drill master's lesson by office and yard, no longer by Ser Aldric's name.
3. Quarrels, runners and signs: the two sides of the town's matter, drawn from its people, meet on that town's square; the runner is somebody of that town; the signs carry its name. Today `ValleyMatters` takes named people of Belorgard.

## Proof
A suite over three worlds, with a village, a town and a city each: every name lives there, every place exists, nobody is asleep or away, no word of Belorgard's people or places stands on the screen, whoever walks away is left in peace, and the three things of the last rule have been said. Planted: a role the town has not got, and an asker who is dead. Then two evenings played in a window and looked at.

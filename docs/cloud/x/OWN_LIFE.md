# Beginning in an existing life (design, for the lead's yes; nothing is built)

X, 31 December 2026. Read in the code of `cloud-z-p4` f4d233cad2 and counted; no game was played for this page. Branch: `claude/cloud-x-own-life`.

## 1. What is so today
- Whoever takes over somebody **walks in from the south lane like a stranger**, the lord of the town too (`ValleyArrival`). Then the panel, one hint, and in the evening one caller (PR's `TownKin`: the one he is wed to, else a neighbour with a debt that is made up).
- **A noble owns next to nothing one could tell him of.** From the first day he has a purse by his rank (ruler 400, noble 220, guard 40, beggar 1 crown), clothes and arms, Bramble the mare (ruler, heir, noble, merchant). **No house, no land, no servant, no debt**; a shop only by "A Merchant's Life", and there a smith gets the general shop. "You keep your household" on the card is not true.
- **True and there to be told:** ruler, heir, realm, its wars and since when, treasury (to a ruler), the town's bread, prices, plague, fire, siege, the last sixty days' troubles with their cause, what ruler and officers think of him, whom he is wed to, who gives a guard his work.
- **He is old.** "A Merchant's Life" takes the oldest merchant of the town, "Serve a Household" the oldest guard: in 18 towns the merchants were 57 to 76, the guards 55 to 85; a guard of 81 is what a player gets in the Dark Age, seed 2. A fault of today, not of this plan: cured by itself on `claude/cloud-x-prime-p4` (somebody in the strength of their years where the town has one).
- **Most mornings nothing is wrong.** Counted over the six worlds, 4 seeds each, 3 towns each, on the menu's first morning (`game/tests/life/count_lives.gd`):

| | found in 72 towns | wed (in the town) | realm at war | trouble in 60 days | bread under 30 days | none of these, no famine |
| --- | --- | --- | --- | --- | --- | --- |
| ruler | 36 | 24 (9) | 8 | 6 | 8 | 27 |
| noble | 68 | **2** (1) | 13 | 14 | 17 | **49** |
| priest | 58 | 0 | 12 | 13 | 12 | 41 |
| merchant | 70 | 0 | 14 | 16 | 17 | 49 |
| smith or other craft | 72 | 0; kin in the house 37 | 14 | 16 | 17 | 51 |
| guard | 65 | 0 | 13 | 14 | 14 | 46 |
| beggar | 72 | 0 | 14 | 16 | 17 | 51 |

Last column: no war, no famine, no trouble told of; bread may still be thin. A sworn official lives in none of the 72, a rival claimant to the realm in two. Matters open near him could not be counted this way (no player stood in those worlds): that is step 1 of the building.

**So:** (a) the noble's steward has to be somebody, and there has to be something to be steward of; (b) the ordinary morning is a quiet one, and must be a good beginning too.

## 2. What it becomes
He wakes where that person would be at that hour. A real person of that life is there or comes, says in three or four sentences what presses today, answers what he asks, and names one matter that truly runs. He says yes or no, and the day goes on. The panel's question goes; "show me the valley" stays as something he can ask that person for.

**First make it true.** Once, on a fresh journey, a life is handed what its rank needs, by the deeds that exist (`ValleyHomes`, `TownOwn`), nothing taken from his purse. What is his he may sell.

| Life | Wakes | Handed over | Who comes (first who lives) | What they can tell, all read from the game | The matter, first that is open |
| --- | --- | --- | --- | --- | --- |
| **Noble, heir** | in his bed, his own house | Orchard End with bed, chest, fire; spare arms and a week's bread in the chest | his **steward**: one of the two people the menu already calls servants of that house, raised to a person of the Chronicle; then the one he is wed to | purse and what the house costs a week; the mare by name; the chest; what the ruler thinks of him; who the heir is; war, bread | a call of the realm at war; a plea of somebody in town; the town's matter |
| **Ruler** | in the hall | the same house, until there is a seat with a bed | a **counsellor**: heir or noble of the town, else the steward | treasury and tax; who fights us and since when; what the officers think; days of bread. Of a plot only if somebody loyal has truly heard | war's terms; claimants; grain for a hungry town; a motion in council |
| **Merchant** | in his shop | a shop of a trader's kind, whatever way he began | his **clerk**, the keeper of that shop | the till, the shelves, what is dear today and why, a caravan lost | a cart lost or late; the tariff; a town short of a good he has |
| **Smith, craft** | at the forge | a workshop **of his own trade** where the town has one; else none, and it is said | his **apprentice**: a grown child or kin of his house (37 of 72), else a hand | iron's price, orders, who pays late | whose iron; an order from the board |
| **Guard, soldier** | at the watch house, before his shift | nothing | his **sergeant**, who gives him his work already (`TownDuty`) | his wage, his round tonight, who is wanted | today's round; a cry of wolves; the watch's pay |
| **Priest** | in the chapel | nothing; he sleeps where his kind does | the **sexton**: a gravedigger or a hand | who died, who is sick, who came for bread | people fled here; a missing person; a feud |
| **Beggar** | on the steps, cold | nothing | the **neighbour on the steps**: the town's other beggar, else the priest who gives alms | who gives, who kicks, where it is warm, what bread costs | an errand paid in bread; something he saw that somebody would pay to know |

Any other life (farmer, miner, hand): boss or kin, by the guard's way. Women and men alike; names, age and address from the Chronicle. The second theme gets the same through its own words, and nothing where it lacks the house.

## 3. How the words are found
- **One table of facts, no introductions by profession.** Each fact: is it so (a function that exists), how hard does it press (0 to 100), for whom, one sentence in two or three wordings. The three that press hardest are said, then the matter. The rest wait behind his questions: "How do I stand?", "The horses?", "Who listens to me?" Four rows at most, PEOPLE's way.
- **The same noble, four mornings:**
  - *Good year:* "Morning, my lord. You slept through the bell. Two hundred and twenty crowns in the chest, and the house eats eighteen coppers a week. Bramble threw a shoe and forgave us." Then a neighbour's plea.
  - *Hunger:* "There's bread for eleven days in this town, my lord, and people have started counting our chimney smoke." The matter is grain.
  - *War:* "The levy's drum went by at six. That's Vessen again, since spring." The matter is the call.
  - *Out of favour:* "The duke's man didn't bow. I thought you'd want to hear it from me."
  These are samples; every name and number comes from the game.
- **Said once.** Afterwards the person is found by day at the house, shop, chapel or steps and can be asked again; purse, house and debts stand on the Character page. The mare and the shop stand on no page today: one line each on the same card, INTERFACE willing.

## 4. No, nobody, and when they die
- **No:** "Then I'll tell them you're not at home." The matter runs on by its own owner's rules: a plea lapses, a town hungers, a war goes on. If it ends badly the same person tells him once what came of it. No punishment is made up.
- **Nobody left** (no servant, no kin, all dead): a letter on the table in a real name, else the empty house: cold hearth, and the first neighbour who greets him tells it.
- **The steward dies:** he is dead, buried as others are, and nobody takes his place by magic.

## 5. What is used, and what is new
Used: PEOPLE's `TalkScenes` (one scene, the person set into it), PR's `KinCaller` (somebody walks up) and `TownDuty`, QUESTS' goal and journal, `ValleyQuestBoard.accept` and each matter's own accept, which also give the mark; the fields of INTERFACE's letter to MQ (aim, who, why, scale, due, if_late, gain, loss). New: the handing over, the table of facts, the picker of the matter, the place of waking, the words.
**PR's evening caller** stays silent in such a life on the first evening, so that one person comes and not two; the made-up debt goes.
**First lessons:** hints at first need (first foe near: block, roll). I look first for what QUESTS and INTERFACE have, and add only a rule that they come to him too.

**Settled since the page was written (31 December, evening):**
- *The scene* runs on QUESTS' `StoryScene` (docs/DIALOGUE.md 5.1): whoever comes calls and speaks, the talk ends by itself, only what nobody said stands on a card. Built from its sha until it is in `cloud-z-p4`.
- *PR:* the evening caller stays silent and the made-up debt goes in such a life; whoever is wed has their evening a day later. The steward is raised once, at the beginning, and his id kept (the list of commoners would name another in his place). What the ruler thinks of him is `realm_standing(..).ruler`; for anybody else `opinion_of`, with PR's new library.
- *PEOPLE:* neighbours never greet him as a stranger; he may ask by name about bonds and household of the town's own store. Kin the Chronicle alone knows are told by whoever comes, through this lane's facts.

## 6. Order and proof
1. Count by a running valley what is open in the first hour. **Done for three worlds (old_empire, dark_age, free_cities), seed 2, a guard and a ruler each: there is no want of matters.** On arrival each of the six had one plea open (a feud, a caravan, a debt, a lost thing), a story of the town, a village's work and two errands on the board; by seven the next morning also the town's own matter (the guild seat, the watch's pay) in all six; the ruler of the Old Empire had terms of war waiting. The guard had his sergeant, but no round yet at ten. So the quiet morning is quiet in the realm and not at his door, and the choice of ONE matter is the work, not the finding (`game/tests/life/count_matters.gd`).
2. Noble and beggar, three seeds, a good year and a year of hunger or war. By keys and by mouse, New Journey to the matter's end and to his no; F5 and F9 in the middle of the talk.
3. Ruler, merchant, smith, guard, priest; then the second theme.

**The test that matters:** every number and name said is read again from the game at that moment, and what he is told is his is walked to, opened, ridden and sold. Planted: a house told of and not handed over; a dead person who comes; the same first sentences in a good year and in hunger.

## 7. For the lead: four words
1. **May a noble be given a house** (Orchard End, 320 coppers, one of the three for sale at home), and a merchant his shop whatever way he began? Without it the steward has nothing true to tell. I advise yes.
2. **He wakes at first light** instead of the afternoon on the lane, when most is open and people are about. A guard before his shift. Yes?
3. **A plot against a ruler:** told on the first morning only if a loyal person truly knows it, which is seldom. Or never on the first day? I advise the first.
4. **The guided start in "Serve a Household"** today runs Marta's road for one who has lived here all his life. I would end that and let the sergeant or boss begin his day. Yes?

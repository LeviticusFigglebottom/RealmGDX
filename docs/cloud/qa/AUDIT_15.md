# QA audit 15 (1 January 2027): who does not follow the line, three existing lives, and the first line to its end

**Tree:** Z's `claude/cloud-z-p4` **cbfbd58e7c** (not the later joins c035ed0593 to 42118f2819), drivers on `claude/cloud-qa-p4c`, `game/tests/qa/pt15/`: `qa_free.gd`, `qa_line.gd`, `qa_mouse.gd`. Linux. Pictures `qa/look15/` are from a software renderer (**NOT GPU-verified**: words and places only). HARNESS marks what my driver did and a player cannot.
**As a player has it:** the town's own hall, one word at the Flagon's door, the arrival's card, the pop-ups' cards. The runs were started by script.
**What my driver still does not see** (the lead's list): the living picture behind the title and most of the New Journey pages (7), every sound (8), the loading card that takes the keys (9), the page for what lies on a body or in a chest (11), `living_valley.gd` 66/69 (13), `launcher.gd` 720/723/1001 (14), bodies and things not drawn without a window (15), the Vault's own session (2). And it sees what a finished game does not show (D).
**The game's errors: none** in the runs that came to their end.

## 1. What to mend first
| | What he meets | Seen | Whose |
| --- | --- | --- | --- |
| **1** | **In the barrow the game sends him out again.** The goal is "Find Wilkin in Hollowbone Barrow." He goes down; the goal line is gone and the compass stands on the stair behind him ("Climb back up"). The boy is 16 m off. My driver climbed up and down till it gave up. By reading: `quest_goal.gd` `_step_place` puts "barrow" on `w.barrow_pos` above ground, for "clear" too; `_from_here` makes of that the way out, and the line rests | worlds 1 and 2, 3 of 3 times down | QUESTS |
| **2** | **The three stalls of the market are one shop.** Vela, Dain and Maelis lay out the same 24 wares, the quarterstaff first, and have the same purse ("Has 500 coppers to spend on you today"). An apple sold to Vela lies at Dain's under "Buy back", his purse says 499, and he says "He has bought 1 piece like it from you this week" (`trade_vela.jpg`, `trade_dain.jpg`). On the card before it the same keeper's "Stall purse" is 1000. "He" is said of Mistress Vela too | world 1, by mouse and by keys | INTERFACE, W |
| **3** | **An existing life is told two lords.** The first page: "You answer to Cedric of Selibrook." The character page: "You answer to Brana of Halenstead", who on the first page is "the merchant". And the ruler: "You rule the Empire of Caelenwyn", on the character page "you hold the rank of councillor" | servant, merchant, ruler; world 1 | QUESTS, PEOPLE |
| **4** | **The ruler has nothing to do.** No goal line, and the journal says "Nothing is owed of you yet. Listen at the hearth or check the gate board." His first page speaks of the War Council Table, a ledger, an heir with "business waiting for you"; nothing on the screen leads to any of them in his first five minutes | ruler, world 1 | QUESTS |
| **5** | **Nobody knows him.** Wendel asks the emperor "Would you carry something for me?", Odile offers him coin for an errand to Edyth. The merchant of the town buys fruit ten paces from home: "They think of you: as a stranger" | ruler, merchant; world 1 | PEOPLE |
| **6** | **Who comes to the crag first is told of strangers as if he knew them.** He never spoke to Marta. Gorm falls: "The task goes on. Wilkin's Wagon. Gorm Ironhand is dead. There is a wagon at the back of the camp." Who Gorm is, whose wagon, why look? The tally and the boy have words for him who comes first (`para.tally_first`, `para.met_first`); `para.gorm` has none | worlds 1 and 2 | QUESTS |
| **7** | **Raw names in braces on the screen.** He says yes to a townsman's errand, and the new task's card reads "Take {wendel_marsh}'s count to {rowan_ash}, and decide what to say about the oats."; later "Ask {wendel_marsh} how old he is, for the levy roll. Then tell {rowan_ash} what to write." | world 1, 2 of 2 errands | QUESTS |

**Before the build goes out, in my judgement: 1 and 7.**

## 2. Smaller
| What | Seen | Whose |
| --- | --- | --- |
| "Behind you a door is barred, and a voice says: Mind the wood at night" while he stands in open country, 360 to 410 m from Belorgard. By reading, `hungry_night.gd` `_tick_wood` says it at the first dark wherever he is | worlds 1 and 2, 21:04 | WE |
| The first words he sees in world 2 are the second half of a sentence: "War: old: 1 battles won, 0 lost. Our host in the field is 318 men strong, theirs 0." (the strip for spoken lines; the first half seems to have gone by before he sees the world). And "1 battles" | world 2, each start without a window; not seen in a window ten seconds later | INTERFACE, X |
| Every keeper "is busy with another customer", at every stall, at every hour I came, while trading with him | worlds 1, 2 and 3 | INTERFACE |
| "Such things are cheap here this week." stands on the staff and on the apple alike; the one book and the one map are at all three stalls | world 1 | W |
| The clothes, food and tools he could use are behind row 6 or 7, "Look over the wares"; by mouse he must turn the wheel to reach it. Rows 1 to 3 are raw goods by the measure | worlds 1 and 3 | INTERFACE |
| Bramble costs 150 and he has 150: who first takes a bed for 7 cannot buy her, and nothing on her card says how else to earn her | worlds 1, 2 and 3 | QUESTS |
| "Find out why the Lamplit Howe has gone dark." The compass stands nowhere (read in the hall), and neither line nor journal says where the Howe is | world 1 | QUESTS |
| In the journal "I told Marta that it is not my business." stays above all that he did afterwards | world 2 | QUESTS |
| The pop-up "Gorm Ironhand is dead. ... Look into the wagon" comes up again some minutes AFTER he has read the tally and is on his way to the barrow | worlds 1 and 2, 2 of 2 | QUESTS, INTERFACE |

**A night in the rain costs him nothing I could see:** 17 hours outside from half past one, soaked from the first; at seven he has 100 of 100 health and the word "Chilled" or "Soaked". The card had warned: "wet through and cold". "Your breath comes back slowly" was said once. Whether that is enough is the lead's taste.

## 3. The newcomer who goes his own way: what is right
- **The evening finds him.** He shuts the card, looks about, and at the bar Marta takes him for Wilkin. Bed, key, morning, "A new task ... Ask Marta what is wrong." He need not have followed anything.
- **Falling and getting well:** "You come to with a lighter purse, dumped well clear of the fight": 144 to 72 coppers, two hours, 25 health; and then **"You are badly hurt. A night in a bed or a healer mends you."** That was the first finding of AUDIT_14: on this fall it was said. (HARNESS: he went in with 22 health, so that he would fall.)
- **F5 and F9** round a fight and round a fall, worlds 1 and 2: place, health, purse, hour, things and quest as before.
- **The words of the key name the right one:** whenever the words had stood for half a second the page was theirs, in every talk so tried. Once, without that wait, "Talk to Wendel Marsh" opened Roisa's page, who was walking by.
- **The trade window by the mouse: whole.** Two stalls: an apple bought, an apple sold, Close. The pointer free each time. The page itself is the clearest in the game. **The bed by the mouse: whole** (it was caught in AUDIT_14).

## 4. A correction of mine: the crag can be won
I wrote to QUESTS (point 9): "The crag in the open, guard and sword, no help: lost every time." That was ONE way to fight, waiting behind the guard. Who goes at them without waiting wins: worlds 1 and 2, full health, his own sword, all three down, with 34 and 25 health left. So it is hard, and not hopeless; but it pays him who attacks and punishes him who does what Ser Aldric has just taught him. That is the finding now.

## 5. The first line to its end (world 1)
Played from its start to the barrow's mouth earlier today; here from the mouth on. HARNESS: the steps before were set as done, his health did not fall under 70, and the way to the boy was the game's own (point 1). One goblin before the door.
**It is the best written hour in the game.** "Who's that? Say something!" through the door; "They tied a rope on me and said fetch the sword. Then somebody up there cut it."; "You got him? The one outside? I've been listening to him breathe. Then I'm running." Marta: "He's eaten a whole loaf and fallen asleep twice. Sit down. No, sit." 100 coppers, and the room is his for good. The old man with the handcart leads on to the Lamplit Howe by cause.
**Not played:** the same hero from arrival to end without help; the refusal to its end; the sergeant who goes himself.

## 6. Three lives: the first five minutes
| | Who am I? | What have I? | What do I do? |
| --- | --- | --- | --- |
| Servant (Katla, labourer) | told well, but two lords (point 3) | 120 coppers, tools, bread: shown | **yes:** "Ask Wendel Marsh for the day's work: in the wheat rows by day, at the market after noon." Played on: see below |
| Merchant (Ulf, artisan) | told well, but two lords | 450 coppers; the shop by name, and who minds it | **yes:** "Look in at The Wide Shelf, which is yours." Not entered by me |
| Ruler (Cedric) | told well, but "councillor" | 4000 coppers, a mare | **no** (points 4 and 5) |

**The servant's first day, played to its end:** Wendel is found at the market, "What is the day's work?" is row 1, water from the well to the drill yard, the buckets are set down, "For an hour. 9 coppers." Every step has its goal line and its flag. On the way Brana comes up by herself: 14 coppers for salt and lamp oil, and the tally is broken. **A day with a shape: who, what, what for, how much.** One flaw: he is told who Brana is only when she asks for the money.

"Brana ... expects to hear from you before the holiday": no day and no matter is given; the map has a mark for her. Each of the three is asked by townsfolk for the same errands as a stranger is.

## 7. Not done
The ten minutes about the town took my driver 80 to 90 seconds, for it has no eye for what is pretty: whether the town holds a looker-about is not answered here. Nothing met him on the road by day in three rides; he was not in the wood by night on foot. Only one fall. No life but these three, each in world 1 only. World 3: the same evening, bed, trade and ride; at the crag two of the three fell, and the archer was not reached (broken off by me).
**The Lamplit Howe, world 2, on this sha:** DB's tool solves both riddles and then stands fast. **Not the game's fault (DB, 07:16 UTC):** the keeper before the king's stair speaks to him, and the tool walked on with the page open; the talk heard out, the king is beaten. By DB's run, not replayed by me.

## 8. 07:15 UTC: a first look at 9c5667d79d (not the AFTER): both faults I held the build for are cured
Linux, without a window, the town's own hall, the arrival and the cards as a player has them, started by script. Worlds 1 and 2, `claude/cloud-qa-p4e`.
- **The barrow: cured.** Below, the line "Find Wilkin in Hollowbone Barrow." stays, and the mark is the boy's door (worlds 1 and 2).
- **The errand's card: cured.** "Take Wendel's count to Rowan, and decide what to say about the oats." No brace in any text of the three runs.
- **The first line from arrival to end by one hero, world 2:** arrival, Marta, Ser Aldric, crag, wagon, barrow, boy, Marta; no step missing and none out of order. HARNESS: the outlaws fell of a blow or two and his health stayed at 70; the way to the boy's door was the game's own. So the fights are not judged.
- **Better than before:** "The Sunken Flagon's door stands open. Go in." at the door; by daylight Marta says when rooms are let; the wagon's words come up at the mark.
- **PEOPLE's menu: Marta had 22 rows, now 3 to 5.** Wendel 4, Ser Aldric 5. What she wants of him stands first, the rest behind "I have some questions."
**Still there:** "Find out why the Lamplit Howe has gone dark." has no mark and no word where the Howe is; my hero stood in the Flagon and gave up. And the half sentence "old: 1 battles won" at the start of world 2.
**I have nothing against this sha so far.** The AFTER, with the mouse and the window, when Z writes me the sha.

## 9. 07:24 UTC: who has slept upstairs in the Flagon gets out (ba75789d9e)
By keys only, nothing sets him anywhere (`pt15/qa_upstairs.gd`, `claude/cloud-qa-p4e`): bed, morning at 07:02, room, passage, stair, taproom, street. **Worlds 1 and 2, two nights each: out of doors after 11 seconds, 4 of 4.** So EW1 is the walker, as far as this shows. **Not shown:** the morning with guests about (0 or 1 in the house at seven), and a walk by a person's eye: my hero knows which floor is free.
Small, for QUESTS: who has paid Marta for the room is offered it at the bar again, "Take a room and sleep until 07:00 (7 coppers)". He is not charged twice; only the words say so.

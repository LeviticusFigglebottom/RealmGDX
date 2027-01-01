# QA audit 16 (1 January 2027): the AFTER

**Tree:** Z's `claude/cloud-z-p4` **d15eaef45f**; drivers on `claude/cloud-qa-p4e` (`game/tests/qa/pt15/`). Rows marked * were played on its forerunner a3292b54da. What came later (5d4dc37139, the bakes, the two small commits still announced) is **not** in it. Linux. The town's own hall, one word at the door, arrival and cards as a player has them; started by script. Pictures in `qa/look16/` from a software renderer (**NOT GPU-verified**). What my driver does not see stands at the head of AUDIT_15; it is the same list.
**The game's errors: none.** (One error in a log is my own old driver's, which asks for a function that is gone.)

## My word
**Nothing I met holds this build.** The two faults I held it for are cured, and a mortal newcomer plays the first line from arrival to end.

## 1. Before and after, row by row (AUDIT_14, section 3)
| | Before (9581ef603f) | After | |
| --- | --- | --- | --- |
| 1 | Nobody tells him how to get well | At 25 health the goal itself says: "You are badly hurt. Go to Matron Edyth for a bandage, or sleep at the Sunken Flagon." The mark is hers, 15 coppers, then "You are well again. Find Wilkin in Hollowbone Barrow." | **gone** |
| 2 | He burns the grain and sells it | not played again here; cured when I played MQ's bba91febd6 | not judged |
| 3 | "Work for willing hands" where there is none | not met | not judged |
| 4 | The guided steps do not cause one another | Marta, Ser Aldric, crag, wagon, leaf, barrow, boy, Marta: each sends him to the next and says why | **gone** |
| 5 | The mare for the asking | he can no longer have her for the asking at the stable's card; Maud's loan not played | changed |
| 6 | The barrow is taken from him on its first step | the goal stays and the mark is the boy's door | **gone** |
| 7 | The row he came for is not the first | with Marta, Wendel and Ser Aldric it is the first; villages not played | **gone** in town |
| 8 | Notices come back too late | "You go down ..." once in two runs. The task's pop-up still comes when he has walked on: the wagon's leaf read at 18:13, the card about it at 18:30 (*) | better |
| 9 | Marta's 22 rows | **3 to 5;** 36 talks, 1 to 6 rows, middle 3. The bare (Charm), (Bribe), (Threaten) are gone | **gone** |
| 10 | In the Flagon the compass points out | it stands on Marta; at the door "The Sunken Flagon's door stands open. Go in." | **gone** |
| 11 | Half the notices are weather | 20 of 68 (world 1, much of it a day in the rain), 1 of 47 (world 3) | better |
**By mouse** (section 4 there): stalls, journal, map, character, talk, bed: all whole, the pointer never caught.

## 2. The first line by a mortal hero, nobody helping
| World | |
| --- | --- |
| 2 (*) | arrival to end in one evening; the crag from behind his guard, 60 health left; home at 21:50 with 49 |
| 3 | the crag leaves him 25; the healer; the barrow; home at night with 89 and 86 coppers more |
In world 1 the same with HARNESS (he does not fall, the outlaws fall of a blow or two). The way to the boy's door my driver takes from the game; the mark now leads there too.
**So my point 9 ("the crag in the open is lost every time") no longer holds.** Those losses were real, behind the guard, on the older e46aa67d65 (worlds 1 and 3). Since cbfbd58e7c a hero with 91 to 100 health has won all five fights I played to their end: three by attack, two from behind his guard, with 25 to 63 health left. Whether the camp was changed between or my hero was luckier I do not know. One more (world 3, by attack) I broke off with two of the three down.
**Who refuses** (*, world 2): "No. Why should it be. The bed is 12 coppers.", and "I'll look for Wilkin after all." is there at once. The refusal to its end, and the sergeant on the 24th, are not played.

## 3. What is still there, and what is new
| What | Seen | Whose |
| --- | --- | --- |
| **"Your horse has stood out in it for hours and is stiff with cold. Walk her a while"** to a man who has no horse; and the page for passing the time says "and your horse stiff" | world 3, twice; world 1 on foot | WE |
| **"Find out why the Lamplit Howe has gone dark."**: no mark, no place; the heroes of worlds 1, 2 and 3 end there, and two of them gave up | all | MQ, next batch, known |
| "Behind you a door is barred" in open country, and on coming up out of the barrow | worlds 1, 2, 3 | WE, known |
| The half sentence "War: old: 1 battles won ..." at the start | world 2 | INTERFACE, known |
| The bar offers the room he has paid for, with its price | worlds 1, 2 | QUESTS, next batch, known |
| The stalls are one shop | | W, INTERFACE, next batch, known |
| To "Will you teach me properly?" Ser Aldric says once more "Come out here, then. Two minutes.", his answer to the question before | worlds 1 and 2 (*) | PEOPLE, QUESTS |

**The picture to show** is `marta_talk.jpg`: the landlady by her candle, two lines, three answers. In it her face is very bright against the room; PEOPLE has that in hand, and my renderer cannot judge it.

## 4. Not done
The line by mouse alone; the villages on this sha; Maud's loan; the refusal to its end; the lens indoors beyond two pictures; sound; anything on a real graphics card.

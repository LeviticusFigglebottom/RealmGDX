# Result 0101_030100_t-player4-sorted-p4_gt9 (FINAL, complete, by GT9)
- branch: claude/cloud-t-as-player-p4 @ b4500646; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 3 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

1 name(s) not on the branch, not run.

**Taken by GT9, 03:02 UTC: test_n_family_e2e, test_news_asked_for, test_life_regard, test_w_travel_live.** What is not named here is free.
test_n_tavern_e2e and test_life_factions: superseded by the last round (7250ded8: 0101_032502 and 0101_032501). What is left here runs on 7250ded8 too; the game is the same.

**test_news_asked_for NA1: not the hall** (GT10 has it red on eb1142ca with REALM_TEST_AS_BEFORE=1 as well). Somebody asked for news answers in five lines where the talk's page holds four, so the last one runs off. Katla's answer begins with "Sit a moment. It's better sitting down.", a line before the news itself; that is the kind of line to look at. The row "base" says whether batch 11 has it.

**test_n_family_e2e: the "Go on" card was not the cause, the same ten rows are red as on eb1142ca (GT6).** One thing makes all ten: he stands in the bandit camp for two minutes and does not fall, so there is no heir, no death and nothing of it in the save. PERFORM and CHILD are green. The base is green (GT6). GT6 has the cause (RES_0101_022200_t-player2-nights-p4_gt6, 03:22 UTC): he stands on a thing 0.44 m high in the middle of the camp, which the two blades cannot climb. Chance of a few decimetres for the test, and an old hole in the game: who steps up there is safe. So no repeat here.

**test_life_regard: stopped at my 3000 seconds, not finished; its red rows are older than T's work.** The base fab4e31a and the menu branch have the same kind (RG3b, RG4, RG5, RG6 to RG9; 1231_224201_people-menu7-p4_gt10 and 1231_212019_people-menu6b2a-p4_gt7). No repeat with the old beginning: it would take most of an hour and the base has said it.

test_news_asked_for is not on fab4e31a, so the base cannot say whose NA1 is.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_n_family_e2e | b4500646 | **FAIL** rc=10 | 449 | 6.6 | 0 |
| test_news_asked_for [--fixed-fps 60] | b4500646 | **FAIL** rc=1 | 118 | 4.9 | 0 |
| test_life_regard | 7250ded8 | **CUT at 3000 s** | 3000 | 5.4 | 0 |
| test_w_travel_live | 7250ded8 | pass | 279 | 5.6 | 0 |
| test_news_asked_for (base_fab4e31a) | fab4e31a | **NOT RUN** | 0 |  | 0 |

**test_n_family_e2e** @ b4500646 (rc=10, 449 s)
```
  [FAIL] DEATH :: standing in the bandit camp the player falls
  [FAIL] DEATH :: the heir takes up the road (generation 2) -- Maren Tanner
  [FAIL] DEATH :: the parent is in the lineage, dead
  [FAIL] DEATH :: the purse passes on less the tax -- tax=-1 purse 90 -> 90
  [FAIL] DEATH :: the heir stands at home on their feet
  [FAIL] DEATH :: a notice remembers the parent
  [FAIL] DEATH :: the last card names parent and heir
  [FAIL] DEATH :: a resident remarks on the parent -- Marta Quillfeather: "Not bad at all."
  [FAIL] SAVE :: the family's records come back the same
  [FAIL] SAVE :: the heir, the lineage, the children and the pet
```

**test_news_asked_for [--fixed-fps 60]** @ b4500646 (rc=1, 118 s)
```
FAIL NA1 five people asked three times each: no answer is longer | 5
```

**test_life_regard** @ 7250ded8 (rc=-9, 3000 s)
```
FAIL RG3 joined: the news said once, then the same resident greets one he knows; nothing asked in the first hour  [news: Someone spoke well of you at this very counter. I didn't argue. | brannoc: There you are. I've heard your name twice this week, and neither time in a curse.]
FAIL RG3b the realm's bread is real, one a day  [12 12 12, ]
FAIL RG5 the Flagon keeps a Warden's room at half, and says so at the door  [7, was 7; A room for the night is 7 copper. You will sleep until first light (07:00).]
FAIL RG4 a Warden is spoken to as one, by each in his own way, and by one who dislikes him as he pleases  [news: I know that face now. It took Belorgard a while, but it gets there. | { "guard": "NOT OF THE POOL: Evening, morning, whatever it is. You\'re one who turns up.", "trader": "NOT OF THE POOL: A face I know. I\'ll skip the speech I give to strangers." } | brannoc: You're the one who lends a hand. Sit, stand, as you like. | sour harl_tenpenny: Is this going to take long?]
FAIL RG6 passing people, a word for the Warden through the bark gate
FAIL RG7 a guard asks the Warden for a shift; a no costs his good opinion  [: You're no trouble. I keep a list, and you're not on it. | 0 -> 0]
FAIL RG8 a promise to the watch: in the journal, broken by two idle nights, whole again after F9, kept by a shift  [, then  (0 -> 0), after F9 false, then  (0)]
FAIL RG9 a townsman asks the Elder for a motion; his yes puts it before the council; two asks a day at most  [: You'll have walked past it on the board, "The Boundary Stone". There's 2 days left to do it in. Ask for Ivo, behind the granary, by day. | motions 0 -> 0 | asks 0]
... last lines:
FAIL RG3 joined: the news said once, then the same resident greets one he knows; nothing asked in the first hour  [news: Someone spoke well of you at this very counter. I didn't argue. | brannoc: There you are. I've heard your name twice this week, and neither time in a curse.]
FAIL RG3b the realm's bread is real, one a day  [12 12 12, ]
FAIL RG5 the Flagon keeps a Warden's room at half, and says so at the door  [7, was 7; A room for the night is 7 copper. You will sleep until first light (07:00).]
  (he reads the card, and goes on)
FAIL RG4 a Warden is spoken to as one, by each in his own way, and by one who dislikes him as he pleases  [news: I know that face now. It took Belorgard a while, but it gets there. | { "guard": "NOT OF THE POOL: Evening, morning, whatever it is. You\'re one who turns up.", "trader": "NOT OF THE POOL: A face I know. I\'ll skip the speech I give to strangers." } | brannoc: You're the one who lends a hand. Sit, stand, as you like. | sour harl_tenpenny: Is this going to take long?]
FAIL RG6 passing people, a word for the Warden through the bark gate
FAIL RG7 a guard asks the Warden for a shift; a no costs his good opinion  [: You're no trouble. I keep a list, and you're not on it. | 0 -> 0]
region settlement hamlet_1 "Halafell" at (160, -680): fish, strand round well_square, 29 buildings, fenfolk, lakeland
region settlement hamlet_2 "Belunford" at (620, 40): timber, street round timber_yard, 13 buildings, fenfolk, deepwood
region settlement hamlet_3 "Beliawyn" at (-500, -520): stone, street round shrine_close, 10 buildings, fenfolk, pine_upland
FAIL RG8 a promise to the watch: in the journal, broken by two idle nights, whole again after F9, kept by a shift  [, then  (0 -> 0), after F9 false, then  (0)]
FAIL RG9 a townsman asks the Elder for a motion; his yes puts it before the council; two asks a day at most  [: You'll have walked past it on the board, "The Boundary Stone". There's 2 days left to do it in. Ask for Ivo, behind the granary, by day. | motions 0 -> 0 | asks 0]
```

**test_news_asked_for (base_fab4e31a)** @ fab4e31a (rc=-2, 0 s)
```
no such suite on this commit
```

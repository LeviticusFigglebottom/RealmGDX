# Result 0101_100325_people-p5-regard-half-an-hour-let-it-run_gt4 (part, 10:25 UTC, 1 to come)
- branch: claude/prod-people-p5; run on fae0f129; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

**test_life_regard on fae0f129: 16 rows green, 3 red (RG10, and RG12 in both halves). With the first line waiting, RG3, RG3b and RG7 to RG9 are green: those were the test's.**
- **RG10:** everything is right but "the way back is told once": told 2. The row counts every line of the journal with "holds a" in it; a villain's "{name} holds a grudge against you" would count as well. Not known yet which it is.
- **RG12 as played:** 12 talks, 2 lines heard twice, both somebody's own request ("You. You go to the Flagon, do you not? ...", "You have an honest face. Can you ask a man for money ...").
- **RG12 by regard alone:** 1 of 12 greetings by his standing, 11 with the old words; the row wants 3 or more.
It runs once more, printing the journal's lines and who says what.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_life_regard | - | RED (exit 3) | 849 | 5.1 | 0 | - | fae0f129 |

test_life_regard, the failing lines:
```
FAIL RG10 a fall is told once and heard in the talk, its door shuts; the way back is told once  [told 1 and 2; room 7; news: It's come round to us that the realm has cooled on you. I'm sorry. It mends, mostly. | brannoc: They haven't struck you out of the book. They've stopped opening it at your page. | hall: The reeve finds your name, and keeps a finger on it. "Elder, it says here. It as]
FAIL RG12 as the player hears it, the menu's own rules on: twelve talks, each opens with a word, none of them said twice  [{ "talks": 12, "known": 9, "repeats": 2, "mute": 0, "twice": ["You. You go to the Flagon, do you not? Come here. Closer. Nobody is to hear.", "You have an honest face. Can you ask a man for money without starting a fight?"] }]
FAIL RG12 no greeting twice in a day; when they are spent the old words serve  [{ "known": 1, "repeats": 0, "grammar": 11 }]
```

test_life_regard, the lines asked for:
```
PASS RG0 New Journey boots the valley
PASS RG1 a stranger is greeted as strangers are, and asked nothing  [brannoc, town: Set your pack down a moment. Keep to the road and the road keeps to you. That's what we tell children. I'm only saying it because I'm generous like that.]
PASS RG2 page K gives no rank: it sends him to the hall, with its dues  [You have earned it. Go to the Hall of the Empire of Osuric, under the banner by the square: the reeve hears your oath, and the dues for Initiate are 5 coppers.]
PASS RG3 joined: the news said once, then the same resident greets one he knows; nothing asked in the first hour  [news: A few dues and an oath. That's how it begins, and I never heard of a better bargain. | brannoc: There you are. I've heard your name twice this week, and neither time in a curse.]
PASS RG3b the realm's bread is real, one a day  [12 13 13, You have had today's bread. Come back tomorrow.]
PASS RG5 the Flagon keeps a Warden's room at half, and says so at the door  [3, was 7; A room for the night is 3 copper. You will sleep until first light (07:00). The room is kept at half the price for a Warden of the realm.]
PASS RG4 a Warden is spoken to as one, by each in his own way, and by one who dislikes him as he pleases  [news: Warden! It was all over Belorgard before you'd left the hall. | { "guard": "Ask me anything but how the dice went.", "trader": "What can I do for you? And it\'s only a question, there\'s nothing under the counter." } | brannoc: I'll not keep you. I know half the watch waits on your word. | sour marta_quillfeather: I remember you before they wrote you up in that book. I'd have left the page blank.]
PASS RG6 passing people, a word for the Warden through the bark gate  [Harl Tenpenny: Warden.]
PASS RG7 a guard asks the Warden for a shift; a no costs his good opinion  [garren_pike: Two of mine are down with a fever. A shift at the checkpoint, before tomorrow's out. I wouldn't ask anyone lower. | 0 -> -40]
PASS RG8 a promise to the watch: in the journal, broken by two idle nights, whole again after F9, kept by a shift  [active, then failed (3 -> -79), after F9 true, then completed (63)]
PASS RG9 a townsman asks the Elder for a motion; his yes puts it before the council; two asks a day at most  [orin_forge: Every cart pays at the gate and every one of us pays for it after. Would you move to lower it? | motions 0 -> 1 | asks 2]
FAIL RG10 a fall is told once and heard in the talk, its door shuts; the way back is told once  [told 1 and 2; room 7; news: It's come round to us that the realm has cooled on you. I'm sorry. It mends, mostly. | brannoc: They haven't struck you out of the book. They've stopped opening it at your page. | hall: The reeve finds your name, and keeps a finger on it. "Elder, it says here. It as]
PASS RG11 an Elder with a warrant out is spoken to as a wanted man, and asked nothing  [brannoc: Whatever you did, don't do it here.]
FAIL RG12 as the player hears it, the menu's own rules on: twelve talks, each opens with a word, none of them said twice  [{ "talks": 12, "known": 9, "repeats": 2, "mute": 0, "twice": ["You. You go to the Flagon, do you not? Come here. Closer. Nobody is to hear.", "You have an honest face. Can you ask a man for money without starting a fight?"] }]
FAIL RG12 no greeting twice in a day; when they are spent the old words serve  [{ "known": 1, "repeats": 0, "grammar": 11 }]
PASS RG15 planted fault: the memory passed by, and RG12 is red  [{ "known": 12, "repeats": 11, "grammar": 0 }]
PASS RG13 the reading, by table  [["nobody", "known", "warden", "fallen", "wanted", "born", "ruler", "councillor"]]
PASS RG14 planted fault: the regard fixed at nobody, and RG4's rule is red  [You missed it. It was over in a moment, but it was very good.]
PASS RG16 no script error, no orphan node  [0 errors, 0 orphans []]
```

To come: test_life_regard (once more, printing what it counts)

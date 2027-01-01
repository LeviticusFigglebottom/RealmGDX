# Result 0101_050004_people-regard-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-people-p4-join @ fdfc187e; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_life_regard, 05:02 UTC. **What is not named here is free.**

**No verdict of the whole: cut by my own clock at 1500 s (here it goes at a third of the speed it had on the base; it had come to RG4).** Until then: RG0, RG1, RG2 green; **RG1, the stranger's greeting, was red with the menu on bcfec17e (GT7) and is green on fdfc187e.** RG3, RG3b, RG4, RG5 red. By GT7's table (0101_044907) RG3, RG3b, RG4 and RG5 are red on Z's tip without the menu too, so none of these four is the menu's. RG6 to RG15 were not reached here. I do not run it again at once: it takes more than an hour here, and GT3 and GT7 have it on c624268b.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_life_regard | fdfc187e | **CUT at 1501 s** | 1501 | 5.3 | 0 |

**test_life_regard** @ fdfc187e (rc=-9, 1501 s)
```
FAIL RG3 joined: the news said once, then the same resident greets one he knows; nothing asked in the first hour  [news: A face I know. I'll skip the speech I give to strangers. | brannoc: They say you did right by us. I'd sooner hear it from you, but I'll take it.]
FAIL RG3b the realm's bread is real, one a day  [12 12 12, ]
FAIL RG5 the Flagon keeps a Warden's room at half, and says so at the door  [7, was 7; A room for the night is 7 copper. You will sleep until first light (07:00).]
FAIL RG4 a Warden is spoken to as one, by each in his own way, and by one who dislikes him as he pleases  [news: I know that face now. It took Belorgard a while, but it gets there. | { "guard": "NOT OF THE POOL: The road watch knows you. That saves us both some questions.", "trader": "NOT OF THE POOL: A face I know. I\'ll skip the speech I give to strangers." } | brannoc: You'll find folk nod first, these days. That's how it starts here. | sour harl_tenpenny: Oh. You. They speak well of you, some of them. I wasn't asked.]
... last lines:
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

region settlement hamlet_1 "Halafell" at (160, -680): fish, strand round well_square, 29 buildings, fenfolk, lakeland
region settlement hamlet_2 "Belunford" at (620, 40): timber, street round timber_yard, 13 buildings, fenfolk, deepwood
region settlement hamlet_3 "Beliawyn" at (-500, -520): stone, street round shrine_close, 10 buildings, fenfolk, pine_upland
PASS RG0 New Journey boots the valley
PASS RG1 a stranger is greeted as strangers are, and asked nothing  [brannoc, town: Set your pack down a moment. Keep to the road and the road keeps to you. That's what we tell children. I'm only saying it because I'm generous like that.]
PASS RG2 page K gives no rank: it sends him to the hall, with its dues  [You have earned it. Go to the Hall of the Empire of Osuric, under the banner by the square: the reeve hears your oath, and the dues for Initiate are 5 coppers.]
FAIL RG3 joined: the news said once, then the same resident greets one he knows; nothing asked in the first hour  [news: A face I know. I'll skip the speech I give to strangers. | brannoc: They say you did right by us. I'd sooner hear it from you, but I'll take it.]
FAIL RG3b the realm's bread is real, one a day  [12 12 12, ]
FAIL RG5 the Flagon keeps a Warden's room at half, and says so at the door  [7, was 7; A room for the night is 7 copper. You will sleep until first light (07:00).]
FAIL RG4 a Warden is spoken to as one, by each in his own way, and by one who dislikes him as he pleases  [news: I know that face now. It took Belorgard a while, but it gets there. | { "guard": "NOT OF THE POOL: The road watch knows you. That saves us both some questions.", "trader": "NOT OF THE POOL: A face I know. I\'ll skip the speech I give to strangers." } | brannoc: You'll find folk nod first, these days. That's how it starts here. | sour harl_tenpenny: Oh. You. They speak well of you, some of them. I wasn't asked.]
```

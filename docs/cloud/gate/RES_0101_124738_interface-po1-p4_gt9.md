# Result 0101_124738_interface-po1-p4_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-interface-p4 @ 1fe3c3e5; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **5 pass, 4 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT9, 12:50 UTC: test_book_head, test_every_script_loads, test_hero_page, test_life_regard, test_m_rank_verbs_live, test_p5_rank_manor_scene, test_ui_strings, test_voice_lines.** What is not named here is free.

**test_sk_sheet_live, seen ahead with a copy of the test whose only change is the arrow** (four times down, then up; test_sk_sheet_live_gt9):
- **SHL2: nothing is out of reach, the test only looks the wrong way.** The first ui_down lands on the last of the three rows (`Skill_riding`, y 499); up from there come Athletics (457) and then the blade, which opens, and SHL2 is green. With the test's own "down only" it cannot pass. Your 00abe216 gives the keys a first place of their own; I run it there.
- **SHL3 and SHL4: after the outlaw's blow the test reads not one line** (he has 64 of 100). *Corrected, 13:20 UTC:* I had written that K brings no page; by the code it closes and opens as it should, but likely opens on the skill's leaf he left, where `YouBox`, which the test reads, does not stand. A probe on 00abe216 has confirmed it (RES_0101_125308).
- **SHL5: the staff-bearer's three best are Athletics, Blades and Riding, each "you have made a start"; the test wants Elements.** Either his Elements is no better than those and the order among equals leaves it out, or it is not counted. For one who "learned to call fire and water with a staff" the page reads oddly either way. The taken-over merchant reads as he should.
they run on the newer 00abe216 (0101_125308_interface-pq1-p4, GT9)

**test_book_head BH4 (both sizes): the test still counts the page this commit leaves out on purpose.** E goes round nine pages and ends at the journal as before; the one missing is Companions, which the host now passes over while he has nobody and no house (player_screens_host.gd, "no page to turn to"). The test wants `seen.size() == 10`. Cure in the test: nine without company and without a house, and, better still, ten once he has either, so that the page coming back is tested too. The file is unchanged on 00abe216, so it will be red there the same. The other rows are green, "Q goes back" too.

**test_life_regard: this branch has the test as it was before PEOPLE's cure, and comes to no end.** Five rows red (RG3, RG3b, RG5, RG4, RG6); after 29 minutes it stood no further than RG6 (the whole suite takes 15 when green), so I ended it by hand (rc -15). On 7250ded8 it ran into its clock of 50 minutes the same way. The rows after RG6 were not reached and have no verdict. fae0f12991 on PEOPLE's side ("test_life_regard is played with the first line waiting") is not in 1fe3c3e5 or 857cab10; with it the whole suite is green in 15 minutes (7b067c0c and b42a4fa4, this runner). So most likely nothing of the Character page's; it clears with the join. I ran no copy to prove it.
runs on 857cab10 (0101_132411)

**test_ui_strings: the words' keys, already mended by the lane.** `sheet.page.deed.Build` and its like have a capital letter, and one entry is empty. 857cab10 ("its keys in lower case, no empty line") is made for it; the suite runs there next (0101_132411).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_book_head | 1fe3c3e5 | **FAIL** rc=2 | 205 | 5.1 | 0 |
| test_every_script_loads | 1fe3c3e5 | pass | 195 | 3.7 | 0 |
| test_hero_page | 1fe3c3e5 | pass | 48 | 3.5 | 0 |
| test_life_regard | 1fe3c3e5 | **FAIL** rc=-15 | 1758 | 5.3 | 0 |
| test_m_rank_verbs_live | 1fe3c3e5 | pass | 48 | 3.7 | 0 |
| test_p5_rank_manor_scene | 1fe3c3e5 | pass | 120 | 4.9 | 0 |
| test_ui_strings | 1fe3c3e5 | **FAIL** rc=1 | 46 | 3.7 | 0 |
| test_voice_lines | 1fe3c3e5 | pass | 145 | 4.9 | 0 |
| test_sk_sheet_live_gt9 (probe_arrows_down_then_up) | 1fe3c3e5 | **FAIL** rc=1 | 345 | 5.2 | 0 |

**test_book_head** @ 1fe3c3e5 (rc=2, 205 s)
```
  FAIL: BH4 1.00 1600x900: E goes through all pages and round: [&"journal", &"inventory", &"map", &"crafting", &"character", &"market", &"council", &"crime", &"books"]
  FAIL: BH4 1.75 914x514: E goes through all pages and round: [&"journal", &"inventory", &"map", &"crafting", &"character", &"market", &"council", &"crime", &"books"]
```

**test_life_regard** @ 1fe3c3e5 (rc=-15, 1758 s)
```
FAIL RG3 joined: the news said once, then the same resident greets one he knows; nothing asked in the first hour  [news: Look all you like. I've stopped watching your hands. | brannoc: They say you did right by us. I'd sooner hear it from you, but I'll take it.]
FAIL RG3b the realm's bread is real, one a day  [12 12 12, ]
FAIL RG5 the Flagon keeps a Warden's room at half, and says so at the door  [7, was 7; A room for the night is 7 copper. You will sleep until first light (07:00).]
FAIL RG4 a Warden is spoken to as one, by each in his own way, and by one who dislikes him as he pleases  [news: Back again? Good. We were running short of useful people. | { "guard": "NOT OF THE POOL: Evening, morning, whatever it is. You\'re one who turns up.", "trader": "NOT OF THE POOL: Look all you like. I\'ve stopped watching your hands." } | brannoc: You'll find folk nod first, these days. That's how it starts here. | sour harl_tenpenny: Oh. You. They speak well of you, some of them. I wasn't asked.]
FAIL RG6 passing people, a word for the Warden through the bark gate
```

**test_ui_strings** @ 1fe3c3e5 (rc=1, 46 s)
```
FAIL [en.audit.ok]: ["invalid key naming \'sheet.page.deed.Build\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Escort\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Extinguish\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Free\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Gift\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Heal\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Mediate\' (expected lowercase dotted key)", "invalid key n
FAIL [en.audit.zero_errors]: ["invalid key naming \'sheet.page.deed.Build\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Escort\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Extinguish\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Free\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Gift\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Heal\' (expected lowercase dotted key)", "invalid key naming \'sheet.page.deed.Mediate\' (expected lowercase dotted key)", "inva
FAIL [en.audit.zero_schema_errors]
FAIL [en.audit.zero_empty_entries]
```

**test_sk_sheet_live_gt9 (probe_arrows_down_then_up)** @ 1fe3c3e5 (rc=1, 345 s)
```
FAIL SHL3 after a real blow the page says he is hurt  [64.0 of 100.0: You are hurt.]
FAIL SHL4 the save gives back what he was  [kept 64.0, now 64.0]
FAIL SHL5 a staff-bearer and a taken-over person read as themselves  [raw: [] []; Corwin of Rosaeholt, a merchant]
sk_sheet_live: 5 checks, 3 failed
```

test_sk_sheet_live_gt9 (probe_arrows_down_then_up) @ 1fe3c3e5, lines asked for:
```
PASS SHL1 K says who he is and what is his, in words  [14 lines, raw: []; planted: 1 lines without]
GT9 focus 0 HeroFigure at [P: (264.0, 215.0), S: (370.0, 577.0)]
GT9 row Skill_blade at [P: (674.0, 205.0), S: (120.0, 38.0)] visible true focus 2
GT9 row Skill_athletics at [P: (674.0, 205.0), S: (120.0, 38.0)] visible true focus 2
GT9 row Skill_riding at [P: (674.0, 205.0), S: (120.0, 38.0)] visible true focus 2
GT9 focus 1 Skill_riding at [P: (674.0, 499.0), S: (276.0, 38.0)]
GT9 focus 2 Skill_riding at [P: (674.0, 499.0), S: (276.0, 38.0)]
GT9 focus 3 Skill_riding at [P: (674.0, 499.0), S: (276.0, 38.0)]
GT9 focus 4 Skill_riding at [P: (674.0, 499.0), S: (276.0, 38.0)]
GT9 focus 5 Skill_athletics at [P: (674.0, 457.0), S: (276.0, 38.0)]
PASS SHL2 the keys open his best skill, and how he fights with it is within reach  [list true, 5 presses of the scroll key; last line 'Time to answer after a parry: 1.25 seconds. Strike the foe you parried within it and the blow lands much harder.']
FAIL SHL3 after a real blow the page says he is hurt  [64.0 of 100.0: You are hurt.]
FAIL SHL4 the save gives back what he was  [kept 64.0, now 64.0]
FAIL SHL5 a staff-bearer and a taken-over person read as themselves  [raw: [] []; Corwin of Rosaeholt, a merchant]
```

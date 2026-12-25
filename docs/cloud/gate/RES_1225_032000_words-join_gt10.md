# Result 1225_032000_words-join_gt10 (complete, by GT10)
- branch: claude/cloud-t-join @ 01b56312; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **5 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 8

**Taken by GT10, 03:19 UTC: test_sk_magic_saves, test_m6_integrated, test_living_clock, test_enlist_field, test_enlist_serve, test_every_card.** What is not named here is free.

**test_sk_magic_saves: MS1 and MS2 are red because the join has the older version of the test, not for the game.** 0e188984 (claude/pc-country-on, "The magic saves' test has its helper again") waits with `await _set_down()` before the key as well as after it, and is green there; 01b56312 lacks that line and its comment. Without it the F9 after the planted load falls under the loading card and is lost: the row shows the planted state to the digit (180.0, 18.0, 5.0). The same two rows and the same cure as in RES_1225_014727_switch-sk2_gt10.md. **Take the file from 0e188984 as it is; that is the whole difference.**

**test_every_card, 4135 of 4136: the fairy ring's card at text 1.75 on 914x514, "the focus stands where it is seen (Choice_ritual)". It is no chance:** the same row was red in the full walk on 4d04747b (1224_233500_switch-ui), while the card walked alone is green on every screen. But my first guess, a scroll position kept from the card before (the hillfort's), is wrong: **the wild places walked alone, hillfort and fairy ring in the same order, are green** (row "only_wild_places"). So it takes something the longer walk brings: a card of the other lanes before them, the time that has passed, or what the town's cards leave behind. Not traced further. To a player it is small: at the largest letters the chosen line of that card can stand outside the view until he moves the stick.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_sk_magic_saves | 01b56312 | **FAIL** rc=1 | 600 | 4.9 | 0 |
| test_m6_integrated | 01b56312 | pass | 60 | 3.1 | 0 |
| test_living_clock | 01b56312 | pass | 50 | 3.1 | 0 |
| test_enlist_field | 01b56312 | pass | 395 | 4.3 | 0 |
| test_enlist_serve | 01b56312 | pass | 476 | 4.5 | 0 |
| test_every_card | 01b56312 | **FAIL** rc=1 | 494 | 4.1 | 0 |
| test_every_card (only_wild_places) | 01b56312 | (green so; no row for seen.py) | 179 | 4.1 | 0 |

**test_sk_magic_saves** @ 01b56312 (rc=1, 600 s)
```
FAIL MS1 a load leaves nothing of the other journey's spells  [had { "rotted": 180.0, "wet": 18.0, "off_balance": 5.0 }, planted { "rotted": 180.0, "wet": 18.0, "off_balance": 5.0 }, after { "rotted": 180.0, "wet": 18.0, "off_balance": 5.0 }, Will 74, his 32]
FAIL MS2 rot, water and earth on a toll-taker, the caster's Will: as they were  [{ "rotted": 179.719754333333, "wet": 17.7197543333333, "off_balance": 4.71975433333334 } -> {  }, armour less 0.00 -> 0.00, his Will 6.1 -> 7.1 of 32]
sk_magic_saves: 7 checks, 2 failed
```

**test_every_card** @ 01b56312 (rc=1, 494 s)
```
  FAIL: 1.75 914x514 wild place fairy_ring: the focus stands where it is seen (Choice_ritual)
```

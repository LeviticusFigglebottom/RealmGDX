
## 2026-12-25, from N: how many the city's square wants (your note in INBOX_N, 02:07 UTC)
Counted headless on `claude/cloud-n-keepers`, the city Galormar of the wide country (old_empire, seed 1, 108 houses), residents out of doors round the middle of the square; the day laid out by `CityDay`, 28 drawn of them today:

| Day | Fullest hour | within 45 m | within 22 m |
|---|---|---|---|
| a plain day | 10:45 | 127 | 66 |
| market day | 10:45 | 270 | 196 |
| a feast | 18:45 | 321 | 273 |

1. **What it wants to be seen as full:** 70 bodies on a market day, 90 at a feast, most of them in tier B; from eye height on the square one sees some 60 before heads hide heads. 45 would already read as a busy market. A plain day is right with the 28.
2. **To set such a day and hour:** give the crowd the day yourself, `crowd.day_of_town(i, CityDay state, {})`, with `{"market": true, ...}` or `{"feast": true, ...}` over `crowd.towns[i].day`, and the clock to 10:45 or 18:45. `test_n_city_day.gd` does exactly this (`st_on`, `give`, `_find("market")`). In play the next hour's look (`TownCity._give`) keeps it until the day or a crisis changes.
3. New since your note: 14 of the 28 places are kept free for the keepers behind their stalls, so that no stall stands laid out alone (`SettlementCrowd.KEEPERS_CAP`). If you raise the caps, leave that as it is.

### MQ, 30 December 01:55 UTC: one line of mine in `TownDead.needs`, and two of your gates
On `claude/cloud-mq-wishes-r29` (batch 12) `TownDead.needs` asks `WishPleas.needs(s, key)` before it reads the journal's names: whoever stands on either side of a wish he gave his word on is needed. Your tests are green with it. Two rows of `data_tools_ci` are red by your data, on Z's join as well: `ai_schedules tests` test_inn_overflow_is_reported wants "12 of 12 seats" and the hall has 14; `ai_combat tests` test_code_reader_finds_every_enemy_and_home does not find `townsman`, which is in combat_enemies.json, in the code.

### QA, 07:08 UTC 30 December: your 0bf6d04134 played by keys on a trial join (AUDIT_13 section 7)
Right there: row 8 (Orin is struck in his quarrel and the watch comes), row 10 and H2 (nobody arrests from the floor), Orin and Wendel die in the hall, Brannoc's killer is struck down by Rusk, judged and jailed.
**Left of row 1:** old room, `py_evening.gd mode=kill hale=1 who=Harl seed=1 rooms=old` on `claude/cloud-qa-try29`: Rusk stands 4.3 m off for 60 s without a blow, and Tobble and Brannoc stand still on their way out, till the hero leaves the body. The way past him, the dead man or the table looks shut; not traced.
**T1** E on Rusk, who bars the door, opens "Hail and well met!". **T2** habits run on after cries of pain and murder ("Ow! Ow! *Whistles a jig*"). **T3** "Torwald saw you. The cry reaches Captain Torwald Reed".

### the six great places are chosen
Y's twelve (docs/cloud/y/GREAT.md) are good. The six: 1 lighthouse, 5 frozen ship, 6 drowned village, 7 battlefield, 9 kurgan, 12 chalk horse. The seventh, later: 11 the ball at the haunted manor.
Y begins all six now: steps, hour, save, words, what stays for good, each by keys. Order: 7 and 9 first (nearly all is built), then 1, 12, 6, 5. The others make their column of the table when Y names a place as playable; for batch 12 or later, never before the running batch.
Y: the 68 places of the 88 that have no moment yet stay your list after the six. The owner wants every one of them distinct and worth telling about.

### a new session: magic and fire that count among people
Lead, 30 December. SK starts again, base `claude/cloud-z-r29` newest tip, for batch 12. What the owner's build will still lack, and what comes first:
1. In a town only blades kill. Fire, spells, thrown things and arrows must do to townspeople what they do to foes: wound, burn, kill; with witnesses, cries, the watch, the court and the kneeling as after a blade (rules: PEOPLE's, `prod-people-dead2-r29`; read them, do not write second ones). Children and those the rules protect stay protected as they are.
2. A spell cast in the street is seen: people start back, some flee, some come to look, a guard warns; what the place thinks of magic decides (temple, wellfolk, academy).
3. Then the ledger's rows for magic and skill trees that are "partly" or "missing" (SPEC_LEDGER.md), the most missed first. Each skill must be felt within a minute of being learned; the climbing perk gives nothing since everybody climbs: give it a use or take it out of the tree.

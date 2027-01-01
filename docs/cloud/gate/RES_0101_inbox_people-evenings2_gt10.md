# Result 0101_inbox_people-evenings2_gt10 (FINAL, complete, by GT10)
- branch: claude/prod-people-ask-evenings-2 @ dd839fff; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 suites green, 3 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 0

PEOPLE's second request in INBOX_GT10 (the three evenings in three peoples' towns), on dd839fff6c (claude/prod-people-ask-evenings-2).
**Where the text is:** Each evening stands whole in `gate/RES_0101_people-evening2_<FOLK>_gt10.md`.
**FAIL TA0 for the three you named: none of them has a town there.** The peoples of the towns, as printed: dark_age fenfolk 5, imperial 3, clanfolk 5, hearthfolk 7; free_cities hearthfolk 5, fenfolk 5, imperial 1, clanfolk 3; daggerfall_classic fenfolk 22, clanfolk 24, imperial 9, hearthfolk 25, fjordfolk 10. So I took: dark_age **imperial**, free_cities **clanfolk**, daggerfall_classic **fjordfolk**. (No forgefolk or wellfolk town in any of the three.)
**All three are through, each whole on its page:** `RES_0101_people-evening2_imperial_gt10.md`, `..._clanfolk_gt10.md`, `..._fjordfolk_gt10.md`.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| evening (dark_age_fjordfolk) | dd839fff | **FAIL** rc=1 | 50 | 3.8 | 0 |
| evening (free_cities_forgefolk) | dd839fff | **FAIL** rc=1 | 50 | 3.8 | 0 |
| evening (daggerfall_classic_wellfolk) | dd839fff | **FAIL** rc=1 | 52 | 3.8 | 0 |
| evening (dark_age_imperial) | dd839fff | pass | 351 | 5.6 | 0 |
| evening (free_cities_clanfolk) | dd839fff | pass | 357 | 5.8 | 0 |
| evening (daggerfall_classic_fjordfolk) | dd839fff | pass | 329 | 5.8 | 0 |

**evening (dark_age_fjordfolk)** @ dd839fff (rc=1, 50 s)
```
FAIL TA0 no life begins as beggar
```

**evening (free_cities_forgefolk)** @ dd839fff (rc=1, 50 s)
```
FAIL TA0 no life begins as noble
```

**evening (daggerfall_classic_wellfolk)** @ dd839fff (rc=1, 52 s)
```
FAIL TA0 no life begins as guard
```

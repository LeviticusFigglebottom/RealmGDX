# Result 0101_inbox_people-evenings_gt10 (FINAL, complete, by GT10)
- branch: claude/prod-people-ask-evenings @ 910d1ebc; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 suites green, 1 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 0

PEOPLE's request in INBOX_GT10 of 1 January (three evenings as plain text, and one planted fault), on 910d1ebcd9 (claude/prod-people-ask-evenings).
**Where the text is:** I may push result pages and my STATUS only, not docs/cloud/people/. So each evening stands whole in `gate/RES_0101_people-evening_<WORLD>_gt10.md`, as soon as it is through; copy it where you want it.
**All three evenings are through: 11 talks each, 0 failed, no script error.** **The planted fault is caught: HL2 is red and names what it found** (145 things he read; the first: "Buy two loads of timber at a stall and bring them to Clerk Rowan Ash").

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| evening (dark_age) | 910d1ebc | pass | 353 | 5.6 | 0 |
| evening (free_cities) | 910d1ebc | pass | 367 | 5.6 | 0 |
| evening (daggerfall_classic) | 910d1ebc | pass | 347 | 5.6 | 0 |
| test_home_cast_live (planted) | 910d1ebc | **FAIL** rc=1 | 365 | 5.6 | 0 |

**test_home_cast_live (planted)** @ 910d1ebc (rc=1, 365 s)
```
  [FAIL] HL2 dark_age, beggar: nothing of the preset's town in 145 things he read -- [["errand guild_timber", "Clerk Rowan Ash", "Buy two loads of timber at a stall and bring them to Clerk Rowan Ash."], ["errand guild_measure", "Orin", "Tell Orin at the forge that the guild wants a new yard measure."], ["errand guild_cloth", "Clerk Rowan Ash", "Buy a bolt of cloth at a stall and bring it to Clerk Rowan Ash."], ["errand temple_fever", "Edyth", "Tell Matron Edyth that the shrine\'s lamp stays lit for the child."], ["errand temple_bread", "Sister Odile Vane", "Buy three measures of grain at a stall and bring them to Sister Odile Vane."], ["errand temple_quarrel", "Harl Tenpenny", "Tell Harl Tenpenny that Sister Odile has forgotten what he said."], ["errand lord_watch", "Captain Torwald Reed", "Tell Captain Torwald Reed that Ser Aldric will inspect the watch."], ["errand lord_iron", "Aldric", "Buy a load of iron at a stall and bring it to Ser Aldric."], ["errand lord_debt", "Marta Quillfeather", "Tell Marta Quillfeather that Ser Aldric\'s bench will be paid for."]]
TEST home_cast_live FAIL (2 of 3)
```

test_home_cast_live (planted) @ 910d1ebc, lines asked for:
```
  [ok] HL1 dark_age, beggar: the journey keeps a cast
  [ok] HL2 dark_age, beggar: he has spoken with somebody
  [FAIL] HL2 dark_age, beggar: nothing of the preset's town in 145 things he read -- [["errand guild_timber", "Clerk Rowan Ash", "Buy two loads of timber at a stall and bring them to Clerk Rowan Ash."], ["errand guild_measure", "Orin", "Tell Orin at the forge that the guild wants a new yard measure."], ["errand guild_cloth", "Clerk Rowan Ash", "Buy a bolt of cloth at a stall and bring it to Clerk Rowan Ash."], ["errand temple_fever", "Edyth", "Tell Matron Edyth that the shrine\'s lamp stays lit for the child."], ["errand temple_bread", "Sister Odile Vane", "Buy three measures of grain at a stall and bring them to Sister Odile Vane."], ["errand temple_quarrel", "Harl Tenpenny", "Tell Harl Tenpenny that Sister Odile has forgotten what he said."], ["errand lord_watch", "Captain Torwald Reed", "Tell Captain Torwald Reed that Ser Aldric will inspect the watch."], ["errand lord_iron", "Aldric", "Buy a load of iron at a stall and bring it to Ser Aldric."], ["errand lord_debt", "Marta Quillfeather", "Tell Marta Quillfeather that Ser Aldric\'s bench will be paid for."]]
TEST home_cast_live FAIL (2 of 3)
```

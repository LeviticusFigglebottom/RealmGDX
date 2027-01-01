# Result 0101_000127_people-menu9-p4_gt10 (part, 2 to come, by GT10)
- branch: claude/prod-people-p4-menu2 @ ea6e93cc; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 suites green, 2 red at the first run, 2 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 1; leak or orphan lines: 1

**Taken by GT10, 00:05 UTC: test_valley_memory_journey, test_life_thief_country.** What is not named here is free.
The repeats run on the newer claude/prod-people-p4-join cf9840d265.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_valley_memory_journey [--fixed-fps 60] | ea6e93cc | **FAIL** rc=1 | 1198 | 6.6 | 1 |
| test_life_thief_country | ea6e93cc | **FAIL** rc=1 | 1160 | 5.5 | 0 |

**test_valley_memory_journey [--fixed-fps 60]** @ ea6e93cc (rc=1, 1198 s)
```
FAIL MJ3 the book opens at the leaf where the same event stands under its year  [The Chronicle of Pellaemund / The Empire of Osuric · 17 Ciderfall, Year 5 · 1,277 souls / The treasury holds 30,790 · taxes at 2 in the hundred · no host in the field · at peace /  / Written by Yvain of Halilwyn, scholar of Pellaemund: hard, and proud of it. Holds with the Empire of Osuric. / 25 Leafshed, Year 2 / The missing caravan at Pellaemund came to nothing. May all our troubles learn from it. / Because of this: Leafshed, Year 2 — A missing caravan reaches Pellaemund / 25 Leafshed, Year 2 / A missing caravan came in at Pellaemund. We had all stopped saying that it would. / Because of this: Leafshed, Year 2 — A missing caravan troubles Pellaemund / 24 Leafshed, Year 2 / At Pellaemund we have a missing caravan ]
FAIL MJ7 Captain Torwald Reed takes the word; marta_quillfeather is not offered it  [met false offered false | ]
SCRIPT ERROR: Invalid access to property or key 'how' on a base object of type 'Dictionary'.
```

**test_life_thief_country** @ ea6e93cc (rc=1, 1160 s)
```
FAIL TH6 a forced shutter is charged, or talked of in the morning without a name  [: seen false, a loss false]
FAIL TH7 the town's own watch keeps its curfew, with a word first  [after 200 s, lost, told ["A door opens down the street, and a lantern comes out of it. Coinneach Drumbane of the watch: \"Who\'s that?\"", "The watchman stops and lowers his lantern. He never saw your face.", "White fog lies over the witchwood ahead."]]
LIFE THIEF COUNTRY: 2 FAILED
SUMMARY 7/9
```

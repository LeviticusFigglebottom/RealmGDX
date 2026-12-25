# Result 1224_233500_switch-mixed-2_gt3 (part, 1 to come, 02:16 UTC, by GT3)
- branch: claude/pc-country-on @ 4d04747b0; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_wayside_journey.** Whoever takes one of these: name it in your RES file, and it leaves this list.

Rows on 4d04747b0 begun after 00:43 UTC use T's mended test files of claude/cloud-t-switch 080afce9 (tests only, among them qa_play_lib.gd); the game itself is 4d04747b0.

- the whole list is GT3's; test_shipped_cache not run (T: the switch does not reach it)

**test_z_belorgard_fit: 8 of 9; one row, by a centimetre.** FIT1 "no two systems share one spot (< 1.0 m)": the weaver's loom (rehost:prop:weavers_loom) and the villains' board (villains:board) stand 0.99 m apart. The tree's own, not the switch's: the same two at the same 0.99 m were red before the switch in 1224_193459_cloud-n-next6 (GT5) and 1224_230524_dungeons-db-bodies6 (GT8); so not run again with REALM_REGION=0. Nothing a player would meet: both give their words, the nearer takes the key.

**Shares:** GT4 (upper eighteen), GT8 and GT9 (lower part) have all the rest; their files name it. GT3 only finishes test_wayside_journey and test_story_play_crown, which were running when they claimed. test_story_play_war and the rest of that part are theirs.

**test_story_anchor_reach: SA1 red, the test's own, no fault of the game and not the switch's** (GT8 has it with REALM_REGION=0 too). At (-43.5, 5.9), on the way to the bridge, the card of the bridge toll opens: "Hold there." Bridge-warden Edwin stands in your way ... Toll 4 coppers (probe_stuck.run2 prints what is open). The walker of qa_play_lib does not go on while a card is open and nobody answers it, so all eleven places after it count as not reached. The mend: `go` answers the toll (pay, or turn round) before it walks on, as it does the road's question.

**test_story_play_crown: P2, P5, P6 red, one cause, the test's own: the same bridge toll.** The line needs the mill (-100, 20) after dark. On four evenings he sets out at 21:00 and stops at (-46, 8) with the warden's card open and unanswered (probe_mill_21h.run2: the same walk at 21:00 from a new journey, the same card), so he never meets Ansel, the line stays open, and a week later nothing has come of it. A player pays 4 coppers and walks on. Every story whose way leads over the bridge (mill, jetty, west) will stop there until `go` in story_play_lib.gd answers the toll. Not run again with REALM_REGION=0: the toll is asked there too (GT8's test_story_anchor_reach, same spot, country off).

**test_wayside_journey is slow with the country, not stuck:** WJ0 to WJ11 are green after 40 minutes (9 before the switch). The test sets him down in land that is not there yet, again and again, and the arrival holds him each time until the ground is live (1,200 such lines so far). It needs a clock of an hour, or steps that wait for the ground first.

9 pass, 3 not; SCRIPT ERROR lines 0; leaks at exit: probe_mill_21h.run2, probe_stuck.run2, test_first_ten_minutes, test_old_deeds_live, test_road_life_journey, test_stories_journey, test_story_anchor_reach, test_story_play_below, test_story_play_crown, test_z_belorgard_fit, test_z_e_rule

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| probe_mill_21h.run2 | PASS | 200 | - | 2 |
| probe_stuck.run2 | PASS | 223 | - | 2 |
| test_first_ten_minutes | PASS | 534 | 5.2 | 1 |
| test_old_deeds_live | PASS | 126 | 3.8 | 2 |
| test_road_life_journey | PASS | 322 | 3.7 | 2 |
| test_stories_journey | PASS | 208 | 3.7 | 1 |
| test_story_anchor_reach | **red** | 343 | 3.8 | 2 |
| test_story_claim | PASS | 52 | 2.5 | 2 |
| test_story_play_below | PASS | 656 | 5.3 | 2 |
| test_story_play_crown | **red** | 904 | 5.3 | 1 |
| test_z_belorgard_fit | **red** | 1281 | 3.8 | 2 |
| test_z_e_rule | PASS | 325 | 3.7 | 2 |

test_story_anchor_reach:
```
FAIL SA1 20 places, each walked to from the green  [["bridge (-65,7): 21.5 m short at (-43.5,5.9), 10 s", "jetty (-61,34): 32.4 m short at (-43.5,5.9), 0 s", "mill (-100,20): 57.7 m short at (-43.5,5.9), 0 s", "cottage (-29,33): 30.7 m short at (-43.5,5.9), 0 s", "deepwood (7,64): 76.6 m short at (-43.5,5.9), 0 s", "terraces (128,48): 176.6 m short at (-43.5,5.9), 0 s", "stones (132,149): 226.4 m 
```

test_story_play_crown:
```
FAIL P2 the line ends as it was played, and the journal settles it  [ending= (of ["crowned"]) journal=active]
FAIL P5 a week later the ending is in the world  [Fulk of Ithaefell dead false; Ansel of Torogard rules []]
FAIL P6 a week later somebody has a word about it
PASS P7 0 SCRIPT ERROR  [[]]
```

test_z_belorgard_fit:
```
FAIL FIT1 no two systems share one spot (< 1.0 m)  [rehost:prop:weavers_loom ~ villains:board: 0.99 m]
```

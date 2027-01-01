# Result 0101_013202_t-player-pages-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/cloud-t-as-player-p4 @ 3260f088; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **7 pass, 3 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_mouse_every_page, test_mouse_every_page_hamlet, test_mouse_every_page_inn, test_mouse_every_page_vault, test_every_place_page, test_every_place_page_hamlet, test_every_place_page_inn, test_every_place_page_vault, 02:05 UTC. **What is not named here is free.**

Every red suite runs once more with REALM_TEST_AS_BEFORE=1 (row "as_before").

**test_mouse_every_page: 492 of 497, five red.** The same test was green on de4f8f32 and 7a2c232a, both in this tree, so the reds came with what was joined since.
- **The map at the largest text (1.75): "Close" cannot be wheeled into view.** INTERFACE has the cure, cf3875d6 "The way out of a book page is always in sight", green there; **it is not in this tree and not in claude/cloud-z-p4 yet.**
- A talk, at both sizes: the test finds no button named Close, Leave, Farewell, Resume, Back, Done or Later on the page ("nothing").
- The start choice: the same at 1.00 ("nothing"); at 1.75 it does not open at all.

What had not begun at 02:25 runs on T's newer eb1142ca (see the commit column).

**02:32 UTC, the answer: the same five rows are red with REALM_TEST_AS_BEFORE=1, so the hall is not the cause. Three of the five are the test's words, one probably follows from them, one is a real want.** A copy that prints the buttons (probe_talk_and_choice) says:
- **A talk (test):** `Goodbye.` is there and seen (1. Who is Wilkin? 2. I need a bed. 3. Goodbye.); `Mouse.way_out` does not know that word. Add "Goodbye" to its list.
- **The start choice (test):** it is now a card with one plaque, `Plaque_told` ("Go on"), and that plaque is the way out; the button has no text of its own, its words are Labels.
- The start choice at 1.75 "it opens": `ask_road_choice` returns false, because something is still open or there is no offer any more; either way it follows a card or talk the test could not put away before. Not proved: to be seen when the two words are in.
- **The map's Close at 1.75 (the game): real, cured by cf3875d6, which cloud-z-p4 does not have yet.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_mouse_every_page | 3260f088 | **FAIL** rc=5 | 620 | 5.1 | 0 |
| test_mouse_every_page_hamlet | 3260f088 | pass | 287 | 8.3 | 0 |
| test_mouse_every_page_inn | 3260f088 | pass | 164 | 5.8 | 0 |
| test_mouse_every_page_vault | 3260f088 | pass | 134 | 5.8 | 0 |
| test_every_place_page | 3260f088 | pass | 237 | 5.4 | 0 |
| test_every_place_page_hamlet | 3260f088 | pass | 259 | 8.2 | 0 |
| test_every_place_page_inn | eb1142ca | pass | 155 | 5.9 | 0 |
| test_every_place_page_vault | eb1142ca | pass | 144 | 5.7 | 0 |
| test_mouse_every_page (as_before) | 3260f088 | **FAIL** rc=5 | 594 | 5.2 | 0 |
| test_mouse_every_page_gt6copy (probe_talk_and_choice) | eb1142ca | **FAIL** rc=4 | 137 | 4.8 | 0 |

**test_mouse_every_page** @ 3260f088 (rc=5, 620 s)
```
  FAIL: 1.00 1600x900 valley / a talk: a click on 'nothing' puts it away (not there)
  FAIL: 1.00 1600x900 valley / the start choice: a click on 'nothing' puts it away (not there)
  FAIL: 1.75 914x514 valley / the hub / map: a click on 'Close' puts it away (the wheel does not bring it into view)
  FAIL: 1.75 914x514 valley / a talk: a click on 'nothing' puts it away (not there)
  FAIL: 1.75 914x514 valley / the start choice: it opens
```

**test_mouse_every_page (as_before)** @ 3260f088 (rc=5, 594 s)
```
  FAIL: 1.00 1600x900 valley / a talk: a click on 'nothing' puts it away (not there)
  FAIL: 1.00 1600x900 valley / the start choice: a click on 'nothing' puts it away (not there)
  FAIL: 1.75 914x514 valley / the hub / map: a click on 'Close' puts it away (the wheel does not bring it into view)
  FAIL: 1.75 914x514 valley / a talk: a click on 'nothing' puts it away (not there)
  FAIL: 1.75 914x514 valley / the start choice: it opens
```

**test_mouse_every_page_gt6copy (probe_talk_and_choice)** @ eb1142ca (rc=4, 137 s)
```
  FAIL: 1.00 1600x900 valley / the start choice: a click on 'nothing' puts it away (not there)
  FAIL: 1.75 914x514 valley / a talk: a click on 'nothing' puts it away (not there)
  FAIL: 1.75 914x514 valley / the start choice: it opens
  FAIL: ALL 3 pages of the valley were walked
```

test_mouse_every_page_gt6copy (probe_talk_and_choice) @ eb1142ca, lines asked for:
```
PROBE 1.00 1600x900 valley / the start choice: ["Plaque_told||[\"Go on\", \"Find a bed for the night at the Sunken Flagon.\"]|vis=true"]
  FAIL: 1.00 1600x900 valley / the start choice: a click on 'nothing' puts it away (not there)
PROBE 1.75 914x514 valley / a talk: ["LeaveButton|Leave|[]|vis=false", "Choice1|1. Who is Wilkin?|[]|vis=true", "Choice2|2. I need a bed.|[]|vis=true", "Choice3|3. Goodbye.|[]|vis=true"]
  FAIL: 1.75 914x514 valley / a talk: a click on 'nothing' puts it away (not there)
  FAIL: 1.75 914x514 valley / the start choice: it opens
  FAIL: ALL 3 pages of the valley were walked
```

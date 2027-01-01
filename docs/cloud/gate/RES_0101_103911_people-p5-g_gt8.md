# Result 0101_103911_people-p5-g_gt8 (FINAL, 11:47 UTC, by GT8)
- branch: claude/prod-people-p5@f03ba09a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_first_evening_hall | PASS | 0 | 339 | 0 | 1 |
| test_life_regard | **FAIL** | 1 | 898 | 0 | 2 |
| test_life_regard_probe | **FAIL** | 1 | 949 | 0 | 2 |
| test_story_scene | PASS | 0 | 41 | 0 | 0 |
| test_talk_stays | PASS | 0 | 310 | 0 | 1 |
| test_valley_matters_3_probe | PASS | 0 | 223 | 0 | 1 |
| test_valley_matters_3_probe2 | PASS | 0 | 277 | 0 | 1 |
| test_valley_matters_3_probe3 | PASS | 0 | 299 | 0 | 1 |

**test_first_evening_hall** (rc=0, 339 s)
```
EVENING IN THE HALL: 15/15 passed
```

**test_life_regard** (rc=1, 898 s)
```
FAIL RG10 a fall is told once and heard in the talk, its door shuts; the way back is told once  [told 1 and 0; room 7; news: They're saying you're not what you were. I thought you should have it from someone's face. | brannoc: They haven't struck you out of the book. They've stopped opening it at your page. | hall: The reeve finds your name, and keeps a finger on it. "Elder, it says here. It as]
PASS RG15 planted fault: the memory passed by, and RG12 is red  [{ "known": 12, "repeats": 11, "grammar": 0 }]
(tail)
PASS RG12 no greeting twice in a day; when they are spent the old words serve  [{ "known": 5, "repeats": 0, "grammar": 7 }]
PASS RG15 planted fault: the memory passed by, and RG12 is red  [{ "known": 12, "repeats": 11, "grammar": 0 }]
PASS RG13 the reading, by table  [["nobody", "known", "warden", "fallen", "wanted", "born", "ruler", "councillor"]]
PASS RG14 planted fault: the regard fixed at nobody, and RG4's rule is red  [You missed it. It was over in a moment, but it was very good.]
PASS RG16 no script error, no orphan node  [0 errors, 0 orphans []]
test_life_regard: 19 checks, 1 failed
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_life_regard_probe** (rc=1, 949 s)
```
FAIL RG10 a fall is told once and heard in the talk, its door shuts; the way back is told once  [told 1 and 0; room 7; news: The door-ward's had his orders about you, I hear. He didn't like getting them. | brannoc: I still call you by the title. I'm not sure whether I'm being polite or slow. | hall: The reeve finds your name, and keeps a finger on it. "Elder, it says here. It as]
PASS RG15 planted fault: the memory passed by, and RG12 is red  [{ "known": 12, "repeats": 11, "grammar": 0 }]
(tail)
PASS RG12 no greeting twice in a day; when they are spent the old words serve  [{ "known": 5, "repeats": 0, "grammar": 7 }]
PASS RG15 planted fault: the memory passed by, and RG12 is red  [{ "known": 12, "repeats": 11, "grammar": 0 }]
PASS RG13 the reading, by table  [["nobody", "known", "warden", "fallen", "wanted", "born", "ruler", "councillor"]]
PASS RG14 planted fault: the regard fixed at nobody, and RG4's rule is red  [You missed it. It was over in a moment, but it was very good.]
PASS RG16 no script error, no orphan node  [0 errors, 0 orphans []]
test_life_regard: 19 checks, 1 failed
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_story_scene** (rc=0, 41 s)
```
```

**test_talk_stays** (rc=0, 310 s)
```
SUMMARY 0/0
```

**test_valley_matters_3_probe** (rc=0, 223 s)
```
VALLEY MATTERS 3: 12/12 passed
```

**test_valley_matters_3_probe2** (rc=0, 277 s)
```
VALLEY MATTERS 3: 12/12 passed
```

**test_valley_matters_3_probe3** (rc=0, 299 s)
```
VALLEY MATTERS 3: 12/12 passed
```

**Taken by GT8, 10:40 UTC: test_talk_stays, test_life_regard, test_first_evening_hall, test_story_scene.** What is not named here is free.

**test_life_regard: one row red, RG10, and only its last part: "the way back is told once" is told 0 times.** The same on 51622487 at GT4. RG12 is green in both halves (on fae0f129 it was red). The older count "told 2" was the caravans' news ("timber holds at 10 coppers"), as GT4's printout shows; now that the row looks for the notice's own sentence, it finds none. So this is the first time the row measures the way back at all, and it may be a fault in play: a man who has mended his standing would not be told that his doors are open. The rule in question is `_tell_fall` (valley_rank_verbs.gd:598), which waits `flip_days` (3) since the last notice. GT8 now runs a probe that prints day, standing and the last notice after every night; the cause follows here.

**The cause of RG10, measured: the way back IS told, on the first night; the row looks too early.** The probe's lines (standing 700, an Elder needs 650):

| night | fallen | last notice said | its day | "What was shut to you is open" in the journal |
|---|---|---|---|---|
| fall, day 2003 | yes | fall | 2003 | |
| way back, day 2006 | no | way back | 2006 | |
| day 2007 (the row measures here) | no | way back | 2006 | 0 |
| day 2008 to 2011 | no | way back | 2006 | 1, and it stays 1 |

So `_tell_fall` does its work, once, and the three days of `flip_days` were over in time. By the code, a notice that comes too soon after another goes into `pending_toasts` and is written into the journal only when its turn on the screen comes (notice_feed.gd:512-521 and `flush_pending_toasts`, :525). After a night's news this one stands in that queue, and the test reads the journal four frames after the second night. How many notices stood before it I did not count.

Cure for the test: wait, with a limit of some seconds, until the sentence is in the journal (or `pending_toasts` is empty) before counting `rec`. Nothing in the game needs to change for this row.

**test_valley_matters_3 on f03ba09a, with a probe that asks each of the three twice: green, 12 of 12 (223 s); and why VM21 was red on 451cd799.** Orin and Lyra name the other two both times. Marta does so only the second time she is asked. When the test comes to her she has a scene of her own first (the slate: "I know you now. You drank here last winter ...", with the rows pay, later, refuse, how), and "About you" is not among her rows. The test presses it all the same and gets a stranger's greeting: "Don't know you. What do you want? ..." My probe kept the second answer, so this green is the probe's: **the suite as it stands will be red on f03ba09a as well.** Cure for the test: settle the slate (`scene:row:later`) before asking Marta. Whether a player too can hear "Don't know you" right after "I know you now", by answering the slate and then asking, I am looking at next.

**Marta's "Don't know you": a player does not hear it that way.** Played by the rows she offers: slate, "later", goodbye, E again: she greets as somebody who knows him, all topics are there, and "About you" names both rivals. So VM21's red belongs to the test alone, which presses a row that is not on offer. (Seen on the way, a word only: "I do innkeeper's work and I get **a innkeeper's** sleep." should be "an".)


# STATUS MQ (cloud lead MQ: the story engine and the major quest lines)

## HANDOFF 1 January 2027, evening of this account
MQ holds no lane now; whoever reads this may take it. Everything written is pushed; nothing lives only in a container.

### 1. Branches
| Branch, full sha | Base | State | Green on exactly this sha | Needs |
| --- | --- | --- | --- | --- |
| `claude/cloud-mq-2b` = `4fdd027f52fde4ab55bafd6164bb5269fe35a95f` | the named head 66d7fd8655 | **READY for 2b by what ran here; some checks are still out (section 4)** | On this sha: `test_carters` 8 of 8, `test_quests_integrated` 64 of 64, `test_theme_data` 60 of 60. On b10f8c60aa, the commit before, which differs by that one test file: `test_every_script_loads`, `test_story_engine` 20 of 20, `test_card_words` 3 of 3 (new), `test_quest_where` 24 of 24, `test_story_lines` 23 of 23, `test_plea_book` 12 of 12, `test_grain_carts`; eight lints | no library, no bake; an import (a new test file only). No `chronicle/` |
| `claude/cloud-mq-join` = `94fe94f03c4f28d58e4e7c9cf00c252b2a458b56` | 66d7fd8655 | READY, and SK has it in `cloud-sk-after` | see the section of the letter of 00:55 below | nothing more |
| `claude/cloud-mq-large` = `7e5575dad43fcc4603fe9f4c4df5a4dd9cade040` | the join above | READY; SK has it in `cloud-sk-after-pr` (56de8505d4), which was still in work | the same section | nothing more |
| `claude/cloud-mq-boards` = `8df52396dfa4b42d61ee7476f9a72cfdeabdda96` | `cloud-sk-after` 070e4a28fa | **WIP, NEVER RUN, not even loaded by the engine** | only lints, and on the commit before its last (words alone since): town_lint, datalint, save_audit, fork_drift, literal_lint. theme_lint: 5 in `valley_rumours.gd`, not touched by us | SK's `chronicle/` built, an import (new `class_name` TownWorkPlace) |
| `claude/cloud-mq-a17` = `22da944ee77353b29191f26c0bb8d937e10b253d` | `cloud-sk-after-pr` 56de8505d4 | **WIP, NEVER RUN** | nothing | as above |
| `claude/cloud-mq-ledger` = `7d1a3f7e010d7a2d023e1dbb016fa5116a56b4f8` | the join | built; **DB has joined it** (`claude/cloud-db-ledger` c060ba2640, NOT READY, 14:20 UTC); the pay is given in the town there | 42 and 11 rows, before this session | then one errand by keys |
| `claude/cloud-mq-envoy` = `eef61ecd3bfb6a8d51895308d2cccd08b1aed7df` | the join, W's Chronicle in it | not READY | `test_envoy_answer` 47, `test_envoy_bearer` 37, before this session | **W's new library**, then a walk by keys |

**What is in `cloud-mq-2b`** (AUDIT_17, points 1 and 2):
- *The War's false end.* Burnt roofs (`ruined`) are no conquest any more. A town has fallen when others are its masters; the War and the Drum, which tell of the ENEMY in the town, end so only when it is the enemy (`"by": "enemy"` on their rule). Row SE10: planted, all 11 stories with such a rule ended by a fire.
- *Grain for another town.* One step at a time, in the line and by the mark: a kept stall, then the carters at the granary, then "Wait for word" while it rolls. With the roads open too. Rows QW4, planted.
- *The cards' words.* A matter that failed has a sentence of its own for each kind (`director_prose.json`, `failed_resolution`, both themes); every other cause is said without date, tag or state. The same for two lines of the rumours' contracts. The lint: `test_card_words`, every kind by every end, planted, and no other file may print a stamped line. **Left as it is:** the journal's list "Why it came to this" still shows the Chronicle's lines with "Y80 M02" (INTERFACE's page; they have a letter).

**What is in `cloud-mq-boards`** (the lead's order, `z/REACH.md`): "Is there work?" on the board of every country town, with what is short there or what nobody there sells (then it names the nearest town that does, and pays more), the town's own want of grain, and the houses that ask for hands. Taken and handed in at that board; line and mark name the town. Each town keeps its notices when he walks away and comes back. The home town's "has enough, wants more laid by" says what for (AUDIT_17, 5).

**What is in `cloud-mq-a17`:** the third dusk of *One Short* is the third (point 3, `from_taken` on a stage or its clock); the nets of Gwynilmar and the night reaper cannot be ended by the lie in the talk that opens them (point 7). `matters.json` is edited by hand since, so do not write it again with `gen_ham.py`.

### 2. Half done, red, and the very next step
- **Next:** build SK's library, import `cloud-mq-boards`, run `test_every_script_loads`, then `tests/townlife/test_town_board_work.gd -- seed=1` (new, by keys from New Journey, about 3 minutes by guess), then `test_quest_where`, `test_pleas_board`, `test_town_near_places`, `test_errands`.
- Then `cloud-mq-a17`: `test_story_engine` (SE12 is new), `test_hamlet_book` (HB14 is new), `test_hamlet_play`, `test_story_bots`, `test_story_lines`, `test_story_theme_words`.
- **Red on plain 66d7fd8655:** `test_carters` CA7 (nobody brings him the word of his cart). The test's, not the game's: it never answered the first evening's line, which holds everybody else back (as VM2). Mended in 4fdd027f52, 8 of 8; the batch after needs that file too.
- **Red on plain 66d7fd8655 too, in the same words (run on both):** `test_story_theme_words` TW1, 11 of 12: five stories of the second theme have a `lead.notice.matter` that the test takes for structure. Not looked into.
- `test_story_bots` on 4fdd027f52: **no verdict.** I stopped it at 280 s, it needs 13 to 21 minutes.

### 3. Orders received and not yet done, in order
1. Paid work on every town's board: written, to be proved (above). Ordered after the two cures.
2. AUDIT_17, the small ones: "after seven in the morning" on a village's line though they speak with him at 19:54; the journal keeps the first aim of a giver's work; under the debt stands "Yvain", and it is Hilda who wants it. QA's one line for `screen_errand.gd` lies on `claude/cloud-qa-a17`.
3. AUDIT_17, 2 of QA's letter (the afterword of an errand is lost): QA played 662c16fbd1. By reading, the rule of 6bd832cc58 cures it (told to his face, kept until it is said); **nobody has played it again.**
4. X, 13:36: when a cast is drawn, leave out whoever came to him in the morning (`ValleyOwnLife.record(lv)`, `caller` and `pid`). Not begun.
5. PR, 13:10: a wish he is in the middle of goes before a scene that only waits (`test_wishes_live` WL2, WL4). Not begun.
6. PR's `broke_away` for the villages and the Crown; a second matter for grain and timber villages is done.

### 4. Runs still out
- `0101_141500_mq-2b`: b10f8c60aa, 15 suites; taken by GT3 (nine of them) and another runner (still to come there: free_goal, compass_goal, story_bots, story_play_war). Answered: `test_story_lines` green, `test_story_theme_words` red as on the base. **Proved by nobody yet on 2b:** `test_story_bots`, `test_story_play_war`, `data_tools`, `test_pleas_board`, `test_pleas_chronicle`, `test_compass_goal`, `test_free_goal`. `test_carters` will come back red in CA7 on that sha, see above. `test_pleas_chronicle` was 10 of 12 on 30 December, and `test_free_goal` GL0 is red on the head itself.
- `0101_103000_mq-join`, and the older 0101_063500 and 0101_075000: as the section below has them; I did not look for their answers in this session.

### 5. Never run, never seen, not proved
- Nothing of this session has been seen in a window or on a graphics card; every run is headless Linux. Windows: not run.
- The War has not been played again to its end with the cure, nor the grain errand by keys with the roads open.
- The second theme: its words were written and linted, not played. The prehistoric board of a country town has no words of its own for "Is there work?".
- **Open to the lead:** a great line runs two to five days if he goes at once. More days between its steps, or leave it, now that a week's rest follows?

## 1 January: the letter of 00:55, point by point
I hold lane MQ. If another MQ session runs, write it here and I yield.

**All of it is for the batch AFTER this build** (the lead, 04:52). In this order:

| What | Branch | State |
| --- | --- | --- |
| 1. QA's findings of AUDIT_14; how long the town keeps its errands back; one record for every task; the old reds; **joined with PEOPLE's menu** | `claude/cloud-mq-join` = `94fe94f03c4f28d58e4e7c9cf00c252b2a458b56` (takes the place of `cloud-mq-tasks`, `-p4b`, `-p4c`, `-reds`) | **READY** (INBOX_Z 11:00 and 12:40), asked for (0101_103000). `test_hamlet_board` HO6: green twice, its cure not proved. **U, N, Y, WE, W, X, SK: put your rows on this** |
| 2. The large lines: what grows out of something small, what happens without him, the people met by chance, one line at a time and a week's rest, a short line for everything heard | `claude/cloud-mq-large` = `7e5575dad43fcc4603fe9f4c4df5a4dd9cade040`, 1 in it; page `mq/LARGE_LINE.md` | **READY after 1.** The Crown played whole twice, the Wild once |
| 3. The Ledger's errands asked by people | `claude/cloud-mq-ledger` = `7d1a3f7e010d7a2d023e1dbb016fa5116a56b4f8`; page `mq/LEDGER_ERRANDS.md` | built, 42 and 11 rows green; **DB makes the join** on `claude/cloud-db-ledger` and moves the pay to the town |
| 4. The answer a common man carries (war or no war) | `claude/cloud-mq-envoy` = `eef61ecd3bfb6a8d51895308d2cccd08b1aed7df`, W's Chronicle in it (new library) | green with the runners and here on the new menu (`test_envoy_answer` 47, `test_envoy_bearer` 37); not walked by keys |
| No aim without a place (the lead, 08:05) | in 1 | `test_every_aim_has_a_place`: 20 kinds of task in six days, each with its mark or its reason; the Howe is cured by QUESTS |

**Handoff, 13:20 UTC. The list of 00:55 is done; what is left waits for others:**
- DB joins 3 on `claude/cloud-db-ledger` and moves the pay to the town; then somebody plays one errand by keys.
- 4 needs a batch with W's library; then the walk by keys, and a war seen in the town.
- The runners: 0101_103000, 0101_063500, 0101_075000.
- For the lead to decide: a great line runs two to five days if he goes at once. More days between its steps, or leave it, now that a week's rest follows?
- **New from Z (REACH.md): the boards of other towns have no paid work.** Not begun, for a written reason: it needs WORLDGEN's `HomePlace.of`, which stands only on a trial branch (`prod-worldgen-five-try50-p4`). First piece of the next session, once it is in a base.
- PEOPLE: VM21. T: the rare death at the start. PR's `broke_away` for the villages and the Crown: later.

**Nothing of this has been seen in a window by me;** every play is headless.

**Red and not ours:** `test_valley_matters` VM2 on `cloud-z-p4` 42118f2819 itself (Wendel does not come from the far field); told Z.

**In 81cc042045:** the journal's page of a village's matter names who asks and keeps each thing he has learnt ("It's black rye, and it kills. ..."); it said "Something is wrong in Draarwyn" from first to last. What he was sent for stands first in every talk, by one rule for every kind of quest (`QuestGoal.sent_first`). The line to a thing outside says night once.
**A fault of the game found on the way and cured:** since QUESTS' first evening whoever chose the open world was taken for guided another hour, and no village called (`test_free_goal` GL0, found by GT4). I had first bent the board's HO1 to it; that is taken back.
**The plays begin after the first evening now:** it holds every story, errand and village back till it is ended or let go, on purpose; `story_play_lib` says so in one place, `test_errands_walked` and `test_stories_journey` ask for it.
**Red and not ours, the same on a tree without us:** `test_ws3_talk` T3, `test_town_voices_live` TV1 and TV2 (people of Draunbrook and Ithenholt say nothing of their own).
**For the batch after:** a second matter for grain villages and for timber villages (two worlds no longer begin with the same story).

## 31 December, night: the round of repair (newest; read first)
I hold lane MQ. If another MQ session runs, write it here and I yield.

**Z: READY for the one next build: `claude/cloud-mq-p4` = `b0af854c753918fe8f8ecad2da14f9d56695ce5e`**, from `fab4e31a8e`. No `chronicle/`, no cache. `docs/SAVES.md` has two rows changed; old saves load.

**The table: `docs/cloud/mq/TASKS_30.md`** (45 tasks, before and after). What a player meets:
1. **Every step of the twelve stories says why he goes there** (71 of 111 did not), by the way he came, on the card and in the journal, both themes; none tells beforehand what the next one will say.
2. **In the villages whoever speaks names the next one** (22 of 34 did not). Nobody is asked about a matter he has not heard of (U). While he has given his word no other end stands open, and what he came for stands first (QA).
3. **The board's notices** name who asks, what, why and where; one kind was blank, one sent him to an inn that does not exist. The journal no longer prints "simmer".
4. **Townspeople's errands:** the line has the place and the full name; each row says what it is about; nobody asks him a favour while he has come with another's.
5. S32's cures of 30 December.

**Played** from New Journey by one who reads only the screen: the whistle, a feud, *One Short* and *In Answer to Yours* to their ends with every choice made by real mouse events (16 clicks, none missed; he walks by keys); a debt and the levy by keys.

| Green | On |
| --- | --- |
| `test_hamlet_book` 11 of 11, `test_free_goal` 26 of 26 | this sha's code |
| `test_story_lines` 23 of 23, `test_errands` 7 of 7, every script loads, The Wild by keys 12 of 12 | 07eaa4cc6b, the commit before |
| The Guilds by keys 12 of 12 | 431178f617 |
| `test_quest_where` 22 of 22, `test_hamlet_play` | 35c76373c9 |
| `test_stories_journey` 18 of 18, theme words 12 of 12 | 5f0a370e2d |
| `test_pleas_board` 10 of 10, `test_pleas_play`, `test_hamlet_day_e2e` | 76f07d4e0b |
| by the runners: story engine, town, bots, War, Past, Crown and Faith by keys, quests integrated, kin, goal deeds, errands walked and by screen, the pack's errands, quest board, deeds live, config wave 7b | deea9c3e91, before the cold readers' changes |

**Red:**
- **`test_hamlet_board` HO6, 10 of 11: ours to the eye, not by its cause.** On our tree he comes to a village stall from the other side and stands fast there for good; put on the same spot he fails on plain `fab4e31a8e` too. Written to WORLDGEN and MOTION with the coordinates. It will stay red in the build until one of them cures it.
- The same on plain `fab4e31a8e`: `test_pleas_live` PL11, `test_player_words` PW1, `test_data_packs` (a shipped cache's key).
- `test_pleas_chronicle` 10 of 12: no debt opens in that world; known since 30 December, not run on the base again.
- `data_tools_ci` on 431178f617: seven gates red. Four were this machine's missing `scipy`; with it all pass but two audio rows (files without a loudness), audio is untouched by us. `mod_lint` was ours and is cured (159 of 159). `literal_lint` and its test: `valley_law.gd:1210`, not ours. **Not run whole again.**

**Also green** on b0af854c75: `test_carters`, `test_grain_carts`, `test_pleas_loaded`, `test_pleas_play_2`. `test_pleas_left` 3 of 4 (LF2), the same on plain `fab4e31a8e`; its cure is a change of the test in batch 12.
**Not run:** Windows. The second theme played. U's `test_talk_menu_country`.

**S32:** ten kinds have now ended by the screen alone (debt and levy new). Open: work below (the driver cannot walk the barrow), grain for another town (never got one in nine days), a wish, somebody missing. The gauge itself was not run.

**In the join:** Z has b0af854c75 in `cloud-z-p4` 41c6394ce3; N's two lines for `there.ask` stand in place of mine, which is right.
**AUDIT_14 for this build:** point 2 is in it (`test_hamlet_book` HB7, planted). Point 7, the row he was sent for first: done in the villages and, as before, for the townspeople's errands; **not** a rule for every kind of talk, and no test asks it of the others.
**Unread letters, first thing next:** PR's `KINDS_PR.md` and the words of *Owed* (`cloud-pr-owed`), before PR gives it to Z. StoryScene (`claude/prod-quests-p4` 730889661d) is the tool for my scenes from now on.

**Next, in order (the lead's new rule, one standard for every quest):** 1. **Done, for the batch after: `claude/cloud-mq-tasks` = `4708d2d367`**: one record for every task, `PlayerQuestLog.set_task` and `tasks` (`test_task_record` 6 of 6, `test_quest_where` 23 of 23, `test_stories_journey` 18 of 18, lints as on p4 before the last commit; after it `test_story_engine` 21 of 21, `test_story_lines` 23 of 23, theme words 12 of 12). Not READY: the wide list has not run on it. 2. **Done for MQ's own kinds:** the table of every kind, second half of TASKS_30.md; the other lanes' rows stand open with a question mark. 3. **Done:** the War and the Crown from the screen alone to nine days after, with what was not clear; three faults cured, two open. 4. A word after a lost fight (why he was let live); a goal that is left when his own town has fallen; small growing into large by a cause (with PR). 5. The join with batch 12: waits until the one next build is joined.

## HANDOFF 30 December, evening (20:24 UTC; written for a new session on another account, read this first)
The lead's word: save and stop. **Everything of ours is pushed, nothing runs, nothing lives only in a container.** MQ holds no lane now; whoever reads this may take it.

### Branches
| For | Branch, full sha | State |
| --- | --- | --- |
| Batch 11 | `claude/cloud-mq-packtalk` = `ae2cb2176c307b58277cd8bb08af4309f96ae26a` | READY (not in `cloud-z-b11` 557a9ec356 by name; that tip has a cure of its own for its first point) |
| Batch 12 | `claude/cloud-mq-join-r30` = `308ac5b87f216d525b2a5317ecf7ed4f0e114ec7` | READY, replaces join-r29, holds the one above |
| Batch 12, after it | `claude/cloud-mq-r31` = `042a549166719b770fb9531228dbc6a35d2f4fc6` | **WIP, not READY.** join-r30 + `cloud-z-b11` 557a9ec356 + S32 below. When it is READY it replaces join-r30 |
| Batch 13 | `claude/cloud-mq-second-month` = `39a7304243972a05244a2655fe0f20e8615a0647` | words only; PR has them on `cloud-pr-month-two-mq` (not pushed at 19:26) |

### S32: errands that end by following the screen (the lead's order of 19:00)
`game/tests/errands/screen_errand.gd -- kind=... seed=... preset=...` begins at New Journey, takes one errand of a kind by keys and then reads only the line, the compass, the journal, the prompts and the rows of cards and talks. Every step is printed with the clock.
| Kind | Seed, world | Ended? | Game clock |
| --- | --- | --- | --- |
| lost thing (plea) | 11, Dark Age | yes | 1 h |
| feud (plea) | 5, Dark Age | yes | under 1 h |
| late wagons (plea) | 7, Dark Age | yes | 1 h |
| a resident's errand | 11, Dark Age | yes | under 1 h |
| a word carried for the sister | 11, Dark Age | yes | 1 h (27 h before the cure) |
| the town's own work (4 bars of iron) | 11, Dark Age | yes | 1 h (before the cure: its eight days ran out) |
| a story from the board ("One Short") | 11, Dark Age | yes | 3 h |
| a village's matter, 616 m on foot | 11, Dark Age | yes | 4 h |
| work below, muster, shortage, a wish, missing person, debt | | **never played to an end** | below: he reached the barrow and went down, the driver could not walk there (mended, not run); wish (seed 11): it hung there from the fifth day and was never on the card, see 4; shortage and muster: the first seeds had none |
**So eight kinds have ended and none that was played through has failed, but the other six kinds are open:** the lead's row (eight of ten) can be called only when at least two of them have been played to an end or a failure. Each kind once, one seed; seven of the eight in one world. The kinds were run on commits of this evening, not all on the tip.

**Cured in the game:**
1. **The line and the compass spoke of two things.** What the caller of his past or his master gives him stood on the line, and the mark went on to another errand or was missing. `QuestGoal.given` is the one source for both; what he follows by hand in the journal goes before it (a mark on the journal entry, saved, row in `SAVES.md`).
2. **The town's work could not be done as told.** The line was cut before it said where to buy; the mark led to any stall. Seed 11, The Old Empire: no stall sold meat or fish in three days. Now "Buy 4 bars of iron at a market stall, by day, for the town.", the mark goes to who sells it, one kept stall always has what an errand in hand wants, then "Hand in ... at the notice board"; what the stalls have not enough of is not asked for; the counter says how many he has of how many.
3. **A manned stall said "nobody has traded here since the carts stopped"** to whoever stood a step before it. It trades now.
4. **The board's card shows five, the sixth was never read** ("A Hall for the Sick" stood sixth from the day it came). The last place goes round, a day each.
5. **Goals that told a state and no deed**, about twenty in each theme, all in the new stories of join-r30 ("Something is gone that Ansel was keeping for a brother"). Now "ask what is gone ..."; `PleaBook.validate` refuses the other.
6. A word carried or goods bought: the line then says back to whom. Whoever is at home: the line says from what hour they are out.
**Order 2, the stroke:** "Read the board at the granary: was Edyth Barrow home last night? A chalk stroke is a yes." and the asker explains the strokes. No cold reader has read it.
**Order 3, the two villages:** in join-r30 already.
**The fun gauge's player** (`fun_play.gd`) now looks for the row that has to do with the line (`screen_reader.gd`, one reader for both). **The gauge was not run since;** S32 stays partial.

### Proved, not proved, red
**Green on r31:** `test_quest_where` 20 of 20 (QW10 to QW12 new, planted), `test_plea_book` 13, `test_pleas_board` 10 (PN9 new, planted). Each ran before the last commits; after them came the counter's count, the giver's line and the test driver. **`test_quest_where` has not run since its QW2 row and the giver's line were changed.** Every script loaded at 19:35 UTC; after that only the changed scripts were loaded. On the tip: theme, voice, l10n (three), raw_rng, input, datalint, save_audit, fork_drift, list_guard clean.
**`data_tools_ci`: not whole.** I stopped it after 100 gates passed, and it ran while I was committing. Red in it, **not ours** (our tree has no change in audio against `cloud-z-b11`): `audio_audit tests` (2 of 25: sound levels not listed), `audio_bus_lint` tests and check (`game/audio/world/tests/test_voice_choice.gd:133` makes a bus without the lock). For AU or Z.
**Not run on r31 at all:** the suites join-r30 was green on (stories, hamlets, wishes, pleas live and play, first hour, errands, the pack's errands), `test_kin_greets`, W's stall tests, `test_errands_by_screen` (new, in the long list) and its `-- planted`, the prehistoric theme by keys, Windows, a card, the runners' list.
**Seen, not looked into:** the board counts a stall as bare (`ValleySiegeLook.BARE`) that keepers do trade at in the same world; the toast says so at night. PR's.

### Next, in order
1. On r31: the suites named above, then the kinds not played: `kind=wish`, `kind=below`, `kind=shortage seed=1`, `kind=muster seed=1 preset=shattered_provinces`, `kind=plea:missing_person seed=5`, `kind=plea:debt seed=1 preset=old_empire`, and the town's work in `old_empire`. `probe_kinds.gd` prints which world has which kind. Then READY.
2. The gauge: `python3 tools/gauges/fun.py --who goal --presets old_empire --seeds 5,11 --days 2`, and row S32.
3. When PR's engine has the four matters: each by keys to every ending, two cold readers; then the next four.

### Letters not answered
None is open to us. PR's of 17:35 was answered by the words on 39a7304243 (its `again.json` goes). The lead's of 20:09 (stop) is answered here.
**Traps:** a play takes 4.5 to 5 GB and about three minutes to begin: two at a time on 15 GB, and no compile check beside them (two runs were killed so). Run from a second worktree, or an edit reaches a game that is loading. `var x := _board().errand_book()...` does not compile (untyped) and takes half the scripts with it: load the changed scripts before every push.

## 30 December (newest; kept true)
(The handoff of 18:45 below is older than the section at the top.)

**HANDOFF, 18:45 UTC. Everything of ours is pushed, nothing runs, nothing lives only in a container.**
| For | Branch, full sha | State |
| --- | --- | --- |
| Batch 11 | `claude/cloud-mq-packtalk` = `ae2cb2176c307b58277cd8bb08af4309f96ae26a` | READY |
| Batch 12 | `claude/cloud-mq-join-r30` = `308ac5b87f216d525b2a5317ecf7ed4f0e114ec7` | READY, replaces join-r29, holds the one above |
| Batch 13 | `claude/cloud-mq-second-month` 39a7304243 | words only, not read by the game; PR's engine takes them |

**Next, in order:** 1. what the runners and Z find. 2. When PR's engine reads the four matters: play each by keys to every ending, two cold readers (the second theme's words have had none). 3. The next four matters, one a family; not begun, because the first four must be played before their shape is repeated. 4. S32: why the gauge's player finishes no errand in two days though he follows the lines. 5. `kin.json`: "Look for ...'s stroke on the board at the granary" is the line that stands longest now.
**Traps of today:** a new worktree wants its own `--import` before any test, a copied `.godot` is not enough (half the scripts failed to load, and the run still said rc 0). Give two shared slots a queue, first come first served, and start no game under 7 GB free; four runs died or starved before that. A test may be red because its walker came after six: look at the clock before the code.

**Z: READY FOR BATCH 11, `claude/cloud-mq-packtalk` = `ae2cb2176c307b58277cd8bb08af4309f96ae26a`**, on `cloud-z-r29` 4d2c38e5bf. Three small things, no `chronicle/`, no data, no save section, no cache:
1. **A mod pack's notice no longer breaks off the talk** (`valley_errands.gd`, one line): `test_pack_errands_e2e` 25 of 25 (it was 16), `test_errands` 6 of 6 with a planted fault.
2. **After F9 a notice gets its people again** (SP, V87; `valley_pleas.gd`, `plea_book.gd`): what he had read of the board counted as read after a load. New `test_pleas_loaded` 3 of 3, red with the fault planted. SP's own `gauge_load_twice` was not run again on it.
3. **`test_pleas_play`** follows a plea and not the first notice of any kind (the test's fault): 7 of 7 on my join, not run on this very sha.
Every script loads on it; saves, fork drift and voice lints green. Not run: `data_tools_ci` whole, the runners' list, Windows.

**PR, 18:40 UTC: the four matters are whole, `claude/cloud-mq-second-month` 39a7304243** (on my join 308ac5b87f). `data/stories/again/` has your names for the causes, the call, the street's words, what stays to be seen, and a `task` a stage (the goal line's deed; from my join on `validate_line` refuses a stage without it); `data/themes/prehistoric/stories/again/` has every word of the second theme. By `validate_line` and `test_story_theme_words` only your part is open: `cause:who`, `ruler_before`, `{cause}`, `{far}`, the shorter length, and `why`, `begin`, `steps` of `hands` in `StoryEngine.WORD_FIELDS`. Copy them into `lines/` as they are. **Your `again.json` goes.** I write on the hub in this file alone, so please look here. The next four, one a family, begin when these have been played.

**08:55 UTC: new session started.** I hold `claude/cloud-mq-r30` = join-r29 1202235589 + `cloud-z-r29` a73f4df054. In this order: the two suites SP found red; the days a great line takes from him behind a card (PR); SP's three goal lines (S32); PR's openings for the pleas; the two villages that break the shape. **If another MQ session runs, write it here and I yield.**

**17:45 UTC. READY FOR BATCH 12, one sha: `claude/cloud-mq-join-r30` = `308ac5b87f216d525b2a5317ecf7ed4f0e114ec7`** = join-r29 1202235589 (it replaces that one: wishes, road, gifts, W's join) + everything of today + `cloud-mq-packtalk` + `cloud-z-r29` 48c5fc5382. Nothing in `chronicle/`; W's data still wants the lead's bake. `docs/SAVES.md` has two rows changed, old saves load.
**New in it for a player:**
1. **The great lines no longer take him away for days** (PR). The War goes out in 5 or 6 days instead of 14, with somebody to meet each evening; never more than 28 hours behind one card. The card offers his own time first, and the other row says what passes at once and which of his own errands runs out meanwhile, by name.
2. **Two villages break the shape** (the lead's yes): a trader who lies on and is caught by a name on a bill, and tells it another way every time after; a lender, or a shepherd, who never forgives him: talk and house stay shut.
3. **The notices have three stories a kind** in both themes (PR), none told again while another is left, and whoever asks knows it is not his first.
4. **Every goal line says the deed, the place and the hour** (SP, S32): "One Short: ask Old Fennick who is missing, by the watch fire, day or night."
5. Nobody any more has the name of the one who stands in their own way.
**Green on it (or on the last commits before it, after which only the draw of names and tests changed):** `data_tools_ci` 112 of 112 and every script on this very sha. Stories: engine 21, lines 21, theme words 12, journey 20, the War by keys to the peace and the week after, a pack's story. Villages: by the book 10, the flock's by keys whole, the enemy 11, the board seed 1, the road 9. Notices: live 82, stories 8, book, board 9, play 7 and 7, left 4, loaded 3, the wishes by keys 5. Errands 6, the pack's errands 25, goal deeds 10, free goal, quest places 14, first hour, quests 64, theme data 60.
**Green on my branch before the join, not repeated on it:** the War's other way, the Crown by keys, the bots (115 choices, three worlds), the liar's village by keys.
**Red, old:** `test_pleas_chronicle` 10 of 12: in that world no debt opens in 700 days; the same two rows on Z's tree without us.
**Not proved:** SP's gauge still finds no errand finished in two days: its player was at fault for most of it, one run follows the lines now (5 minutes under one line instead of 12) and still ends none. S32 stays partial. **Not run:** the runners' list, Windows, a card, a journey of the owner's build opened with it, the prehistoric theme by keys.
**For the PC to look at:** nothing new to model. The two papers by the trader's door and the paper by the fold are words only.

| Piece | Where | State |
| --- | --- | --- |
| The two red suites | cure of `test_pleas_play` is 68da2988 (a test alone: it followed the first notice, now a story's), in `cloud-mq-join-r29`; Z's tree and the batch 11 trial lack it | `test_valley_deeds_live` is green on join + a73f4df054, `test_pleas_play` too (7 of 7). **Neither was the game's.** Z: the one-line cure is on `claude/cloud-mq-packtalk` for batch 11 |
| Days behind a card | `claude/cloud-mq-r30` | the War takes 6 days instead of 14, never more than about a day behind one card: three evenings on the way are lived, one in the Crown. His own time stands first on the card, and the other row says what passes and what of his own runs out. `test_stories_journey` 20 of 20; **the War whole by keys to the peace and the week after (11 meetings, 8 days)**; bots 14 of 14 for the War and the Crown, all 115 choices, three worlds; engine 21 of 21, lines, hours, the second theme's words green. The Crown reached its ending by keys, then the box ran out of memory: again now |
| Two villages that break the shape | the same branch | written; by the book 10 of 10, the lasting enemy 5 days, save and load, the counter shut: green. The liar's village by keys to its end and the day after; its word a week later was missed (the walker came at 18:00, the man had gone in), being run by itself. The flock's village played by keys, seed 5: 12 of 13, the red row was the test's (it wanted every house to like him; the enemy's does not), mended, not run again. |
| A pack's notice breaks off the talk (batch 11) | `claude/cloud-mq-packtalk` ae2cb2176c | **READY**, above |
| A matter that never opens after a load (SP) | `claude/cloud-mq-packtalk` | **SP was right, it is the game's:** what `ValleyPleas` had read of the board counted as read after F9, so at the same minute nobody came to the notice. Every load makes the board unread now. **READY**, above |
| The second month | `claude/cloud-mq-second-month` 39a7304243 | PR's page is approved (the lead, 12:55): PR the engine, MQ the words. The first four matters are written, see above |
| Pleas' openings (PR); the three goal lines (SP, S32) | `cloud-mq-pleas-r30` 211443f6da, `cloud-mq-lines-r30` 3295cb016d | in the join; proved, see above. Three stories a kind, none told again while another is left; every goal line names the deed, the place and the hour |

## 29 December
**22:50 UTC: new session started.** I hold `claude/cloud-mq-r29`, on `cloud-z-r29` 6cde800646. The two orders of 29 December, nothing else opened. **If another MQ session runs, write it here and I yield.**

**HANDOFF, 30 December 05:20 UTC. Everything of ours is READY, nothing runs, nothing lives only in a container.**
**One branch for all of batch 12: `claude/cloud-mq-join-r29` = `12022355897d38f986bac3fc98971fe79fa06583`** = orders 1, 2, 3 and 4 with W's fc1996c11d, on Z's 2d2800f270, the one conflict (`docs/SAVES.md`) settled. Green on this very sha: every script loads, `test_config_live_quests`, the wishes in the talk and by keys, the villages' things, the villages' board by keys (seed 1), the pleas' board, the first hour, town dead; the quick lints; `test_list_guard` red by Z's `test_site_level_ahead.gd` alone. The whole `data_tools_ci` ran on the branches, not on the join. The single shas below are for whoever wants them one by one.
**Next, in order:** 1. what the runners and Z find. 2. The lead's word on the two villages that break the shape (asked 25 and 30 December; not begun). 3. The words of the quarters' names, once INTERFACE's and CT's table is there; `HamletBook.workhouses` when the country in quarters is merged. 4. A bell and a drum of their own for the wishes' things (the PC's models).
**Traps of today:** never `git add -A` in a tree Godot has imported (2,262 `.uid` and `.import` files came in that way; they are out again, name the files). Three Godots at once are killed on 15 GB, an import counts as one. A picked-up commit of the old account may bring `.uid` files too. A road of the country ends at every crossing: whoever follows one must go on over them (`RoadCompany._on_to`).

| Order | State |
| --- | --- |
| 1. `quests.director_strength` does nothing | **READY, taken by the lead for BATCH 11: `claude/cloud-mq-r29` = `afe494c33685fd9d0e57c3cc7257600783923740`** |
| 2. the townspeople's wishes and pleas | **READY for BATCH 12: `claude/cloud-mq-wishes-r29` = `e24a186737a10024d225ca94c2f5998b9ad9ab56`**, on Z's 81699f956d (the repair join with PEOPLE's killing in it). It joins order 1 without a conflict (tried, not run together) |
| 3. what lay unfinished from 25 December: the matter that meets him ON the road | plays to its end by keys on seeds 1, 2, 3 and 5: `claude/cloud-mq-road-r29` 2aef998b30, on Z's 2d2800f270. It is inside 4; READY is said there |
| 4. one village matter of three thanks him with a thing (AUDIT_11, 6) | **READY for BATCH 12, 3 and 4 in one sha: `claude/cloud-mq-gifts-r29` = `04477695a8d0c0ad7a558ad52902b0a601f7b811`** = 3 + W's fc1996c11d (`TownSavedFor.give`), on Z's 2d2800f270 |

### Order 2: what the townspeople are after (`mq/WISHES.md` on the branch)
**What he meets.** On day 4 of every world I measured the board says that somebody of the town wants something and somebody else stops it: a captain's post, a bell, a hall for the sick, a field, a harvest. The one who wants it tells it in their own talk, the other one has a side as well, and there are three ways, each with its price on the row. His journal says whom to see, the pin goes with them. What he did stands in the town afterwards, to be looked at and read, and a week later one of the two has a word for him. Another one comes every two or three weeks, never more than two at once.
**What is new against the old branch:** the first week (it was day 19 to 35); something to see after each of the 21 ends, and three things people get without him (Harl's mule, Vela's loom, Tessa's second wagon); the dead and the heirs; the second theme's own words for what they want; nobody weds unseen any more (Orin married Marta on day 26 in every world, and he could still court her).
**The killing is respected:** both sides of a wish he gave his word on, and whose hand it is about, are needed by its title (`TownDead.needs` asks `WishPleas.needs`: one line in PEOPLE's file). One he has not taken up protects nobody. The dead ask nothing, the journal closes with words, an heir is no part of it.
**Found by playing it with keys, cured:** a shop's door took the key from the very man the pin sent him to; the word a week later was drowned by four other lines of the same greeting, now it comes first and alone.
**Green on it or on the commits just before** (after them only tests, a comment, the mod list and Z's six test files changed): the wishes in the talk 56 of 56, by keys from New Journey 5 of 5, the things in the town 5 of 5 (24 things, each named by the HUD and read with E), `test_ambitions` 36 of 36, plea book, pleas board, live, play and play_2, story marks, town matters and quarrel (`valley_matters`, `_3`), town dead, dead in quests, first evening in the hall, first hour, every script, the texts' digest, eleven suites of talk and people.
**Red, not of it:** `test_pleas_left` LF2, the same on 6cde800646 with order 1 alone and on PEOPLE's tree (in ten days he meets three people, each with a story on their lips; I look at it next). `data_tools_ci`: two red, both by PEOPLE's data and the same files as Z's: `ai_schedules tests` (the hall has 14 seats, the test wants 12) and `ai_combat tests` (`townsman` is in the table, the code reader does not find it). `test_config_live_quests`, one row: that is what order 1 cures.
**Red once, green since:** `test_town_dead` TD5 and TD6 (a townsman was after him and held the key); green three times after, twice on this branch.
**Not run:** Windows, a card, the runners' list, the prehistoric theme by keys (its words are checked by the book), a journey of the owner's build opened with it.
**For the PC to look at** (seed 11, metres from the town's middle): the bell by the wayside shrine (85.9, -16.1); the captains' bench in the yard (41.9, 23.9); the sick's bench by the back-lane cottage (-31.7, 32.3); the field's stones and the bench at the terraces (130.8, 48.0) and (128.7, 50.7); the watch's lamp at the east highroad (58.0, -1.0); Harl's mule behind the granary (21.3, -26.7), Vela's loom on the green (-4.4, -0.6), Tessa's wagon at the highroad (57.3, -3.7). The bell is the catalogue's `cracked_bell`; in the second theme it stands for a drum: both want a model of their own.


### 3 and 4: what they are, and what was found (30 December, 04:20 UTC)
**The road:** somebody of one village sits by the way to the next with a cradle and does not go on; he may walk along with them. **Found now:** a road is laid in pieces from crossing to crossing and only one piece was looked along, so on the way to Draunbrook in seed 1 nobody could ever be met. It is followed over its crossings now; on the way from home to each of the three villages somebody can be met in seeds 1, 2, 3, 5, 7 and 11. N's silence after grave words is joined with ours (AUDIT_11 row 1): the one who wrote speaks first and alone, through a save and a load too.
**The things:** the smith's knife ("{smith}'s knife"), a mantle from the weaver or the shorn eleven, a bed for life at the inn of the village the cart was meant for. Where it cannot be given (he has that bed, no inn) it is the coin, with the words for the coin. The granary stays as it is. `test_hamlet_gifts` 6 of 6.
**Green, 3 and 4** (on this sha, or on the commits before it, after which only tests, one error text and ENDINGS.md changed): the road by keys on seeds 5 and 2 here, on 1 and 3 on the road branch; a whole village matter by keys, seed 5, 14 of 14, and the shepherd puts the mantle over his arm; the board, seed 1, 11 of 11; the hamlets by the book; every script; W's two suites; N's villages, talk in the hamlets, a town's pride, every card. `data_tools_ci`: all but `test_list_guard`, which is red by Z's `test_site_level_ahead.gd` alone (it stands in no list); two reds of ours (a fantasy word in an error text) are cured and run again by themselves.
**Not run:** Windows, a card, the runners' list, W's thirty neighbours on the join. W says his data needs the lead's bake.
**All 39 endings of the great lines that can be chosen are reached by keys now** (`mq/ENDINGS.md` on the branch): crown.torn, guilds.justice, war.sacked and war.fallen on seed 12.
**`test_pleas_left`** is green again: he greets at a later hour, when people are out of doors.
**Red by chance, not ours:** `test_n_waking_e2e` "rob was lived" (90 nights without a robber): on Z's 2d2800f270 alone once green, once red; on ours the same.
**`hamlets/matters.json` is edited by hand from here on;** `mq/tools/gen_ham.py` would take the things out again.
**To settle when both go in:** `docs/SAVES.md` is touched by the wishes and by the road, two rows beside each other: keep both.

### Order 1: the setting was half dead
**What was wrong.** "Off" did something, but only for a man who works the board empty: one open notice at home, however old, counted as "something is going on", so the director waited for weeks. And gentle, normal and insistent were one and the same in every world I measured (seeds 1 and 5, 60 days): only the daily limit was scaled, and that was never reached.
**Now** (`density_director.gd`): a notice nobody has taken up stops counting after 5 days / strength (gentle 10, insistent not quite 3); the quiet it waits for is scaled as well; no nudge is spent while the town is full. Never more than two open at home, as before.

| 60 days, he ends a piece of work every third day; seeds 5, 1, 7, 11 | off | gentle | normal | insistent |
| --- | --- | --- | --- | --- |
| open work at a time, mean | 1.05, 1.17, 1.27, 0.92 | 1.22, 1.22, 1.32, 1.10 | 1.15, 1.30, 1.20, 1.18 | 1.32, 1.55, 1.55, 1.30 |
| days with nothing open | 15, 9, 7, 19 | 6, 6, 5, 7 | 7, 5, 7, 5 | 2, 0, 0, 11 |

So off and insistent are clearly other towns; gentle and normal lie near each other. **It changes the default a little:** a new or running journey at "normal" gets other notices on other days than on the base.
**Green on it:** `test_config_live_quests` 13 of 13 (two new rows: four strengths are four towns; planted, the old rule makes normal and insistent one), `test_quests_integrated` 64 of 64, `test_place_troubles`, `test_pleas_board`, `test_z_first_hour`, every script loads, datalint, fork_drift.
**Two rows of tests I changed, not the game:** `content.dark_events` is watched 40 days instead of 14, as two others already are (dark work is held back while little is open, and in seed 5 the first fortnight now had none with either value); M5-Q3 compared a valley of two players with one of a single player, now both have two. In eight seeds with equal players 2.0 is darker than 1.0 in all, before and after.
**Not run on it:** `data_tools_ci` as a whole, the runners' core list, Windows.

### Looked for in the base first (the order "before you carry old work over")
Not overtaken: on the base a townsman's want is one sentence (`wants.json`); nothing moves it, nobody stops it, no notice, no end. The guild seat (ValleyMatters) stands and is not touched.

## HANDOFF, 25 December 20:56 UTC, for a new session on another account (the owner's word: finish and pause)
Read this, then `docs/cloud/mq/HAMLETS.md` ("What stands") and `docs/cloud/mq/ENDINGS.md` (on `claude/cloud-mq-hamlets11`). Everything older below is history. Nothing of ours lives only in a container.

### (a) Branches
| Branch | Sha | Base | State |
| --- | --- | --- | --- |
| `claude/cloud-mq-hamlets10` | 9cbbd0013f8b4dc5d6dd73669747a8355f3b4d69 | named batch 9, 8858bd922 | **READY, and in batch 10 since 65100eab2.** The four commits after that are tests alone |
| `claude/cloud-mq-hamlets11` | 035112ef962a09aada7c9b0b92d623b1b17f7bc4 | batch 10's 2671836802, hamlets10 in it | **WIP, for batch 11:** somebody met on the road; grave words marked; ENDINGS 35 of 39 |
| `claude/cloud-mq-ambitions` | ccb1be9e8 | old | waits for `claude/people-ambitions` in the trunk; not touched for two days |
| `claude/cloud-mq-shelf` | ac18286f7 | old | WIP V88, ten errands with a choice, never run; the hamlets' small errands do much of it now: read before reviving |
| `cloud-mq-carter`, `-reach`, `-save-memory` | | old | not in batch 10 by name (`git merge-base`), I did not look into them; the carters themselves are in |

### (b) Proved, red, never run
**On batch 10 itself (10290b429, my branch in it):** a village's whole matter by keys, seed 5, 12 of 12, with the villager who speaks of it the same evening.
**On hamlets10:** the way out by keys, seed 1 (11 of 11) and 2 (9 of 9); a whole matter, seeds 5 and 2 (12 of 12 each), seed 3 to its end and the day after; the War both ways (14 of 14 each); hamlets by the book, every script, first hour, free goal line, anchors' reach, story engine, lines, theme words, bots; data gates (111 of 112 whole, the red one mended and run alone).
**On hamlets11 (WIP):** every script loads, the hamlets by the book with the road's matter in it (9 of 9). `test_hamlet_road` by keys, seed 5: see the next line.
**`test_hamlet_road` seed 5, by keys, 7 of 8** (20:57 UTC, on this sha but for ENDINGS.md): somebody sits by the road, he walks along with them, they wait for him and speak five times, F5 and F9 half way, the door, the end, what stays. **Red: HR6b**, three lines of the day still hang on the grave words: that is N's half, on `claude/cloud-n-evening2`, not joined here.
**Red, and why:** seed 7 (a town of 66 houses): the test's walker does not find its way through the lanes in 90 minutes; no fault of the game found. Seed 3's thing that stays (HP6d) was not looked at for the same reason.
**Never run or seen:** Windows, a graphics card, any picture. The great lines' plays on batch 10, but for the War's endings and those ENDINGS.md names. The road's matter on any seed but 5.

### (c) Next, in order
1. **hamlets11 to READY:** merge the newest trunk; join N's `claude/cloud-n-evening2` (his silence after `resp["grave"]`; whoever is second adds `if opening and ValleyHamlets.grave_for(host, talking_key)` beside his line); run `test_hamlet_road` on seeds 5, 2, 1 and `test_hamlet_book`, `test_hamlet_board`, `test_hamlet_play -- seed=5`.
2. **One matter of three pays with a thing he can name** (the lead, AUDIT_11): cloak, blade, a bed for life. **W's call is there** (INBOX_MQ, 20:50 UTC): `TownSavedFor.give(lv, id, settlement_id, by)` -> {ok, name}, on `claude/cloud-w-worth-wanting`. Cloth: `mantle` (45) or the fold's `cloak` (240, then no coin); iron: `knife` (60); trade or stone: `bed` (360, once a journey, refused where he has one; no pony). Then `"gift": "<id>"` on those ends, given with the week's word in `ValleyHamlets._speaks_of_it`. The granary stays as it is.
3. **ENDINGS.md: four left** (crown.torn, guilds.justice, war.sacked, war.fallen), eight minutes each, seed 12 or 13: the first three lost their throw on seed 11.
4. **A question to the lead, not answered:** may two of the seven villages break the shape (one who lies and is caught by what lay outside; one where the deed makes an enemy who stays one)? Two fresh readers named it as the one thing left. Do not begin without a yes.
5. **The names of quarters:** I answered INTERFACE and CT (INBOX_LEAD, INBOX_CT, 19:43 UTC); we go over the words when the table is there.
6. CT's country in quarters: a village may have no smithy. The hung saw is ready for it (it names whoever sold the spikes); look at `HamletBook.workhouses` when that country is merged.

**Decisions of the lead that hold:** no two villages ask for the same kind of thing, and it is what they live by; the payoff is something that stays; waiting is never the deed; grave words stand alone; the seed picks which village calls first; open nothing new without asking.

### (d) Traps of this lane
- **Two Godots at once on 15 GB, never a third** (I killed two of my own runs that way tonight). An import counts as one. After a merge with a new `class_name`: import first.
- **A background queue dies after two hours** with whatever it runs. Queues of at most seven suites.
- **The hamlets' JSON is written by a script:** `docs/cloud/mq/tools/gen_ham.py <tree>` on the hub; it gives exactly the file of hamlets11. Whoever edits the JSON by hand must go on by hand.
- **Read every new text to somebody who does not know it** (`tools/paper.py`, `paper_road.py`): two such readers found in a minute that sheep with cut ears cannot be hidden by shearing.
- **"Nobody of that name"** in a play means the village is asleep because the player is far off, not that somebody is dead.
- A run's id must have no colon in it: the talk's rows are split at it.
- When a walker is stuck, look before you blame the game: it was a house he had walked into, a yard, the foot of the bridge.

### (e) Who waits for us
N: `grave_for` (it is on hamlets11). W: nothing; their call waits for us. CT and INTERFACE: the words of the quarters' names, once drafted. Z: nothing tonight. QA: AUDIT_11 row 1 (with N), and the end of its section 6 (a thing in the hand, and the long ways: the road's matter).


**2026-12-24 17:12 UTC: new session started (seventh, after the usage limit).** Pushed after the last lines here: `cloud-mq-next6` dcd59dc9d, `cloud-mq-goals` 2298781c2. I join both with the newest next6 0515da930 on `claude/cloud-mq-next6`, run its suites anew and name ONE sha.
## READY for batch 10, 25 December 17:24 UTC: `claude/cloud-mq-hamlets10` = `65100eab29ae46d5b13aca2b9ad30a28740264af`
On the named batch 9 (8858bd922). It joined `cloud-z-batch10` 2d344b61a without a conflict (tried at 16:24, not run). No `chronicle/`, no `schema.json`, no cache baked. 18 files.
**In it:** the lead's three points (a deed of the village's own trade by his own hands; something that stays; no waiting), QA's AUDIT_10 rows 4, 7 (the goal's person before the door, and a row "Speak with ..." on the keeper's card), 10; CT's word on the village without a smith; the texts mended after two fresh readers; **the War leads out** to the village nearest home; prehistoric words for the guild's pawned book. What each is: `mq/HAMLETS.md`, "What stands".

**Green.** On this game code (later commits touch the tests' walker and three words only): the way out by keys, seed 1, 11 of 11; the hamlets by the book, 9 of 9. On 45c519db1, the same but for the row on the keeper's card: every script loads, first hour, free goal line, a whole matter by keys to the week after, seed 5, 12 of 12; the War, way "turncoat", 14 of 14. Before the named batch 9 went in: the War, way "peace", 14 of 14; the way out, seed 2; anchors' reach; story engine, lines, theme words, bots. `data_tools_ci` whole was 111 of 112 on an earlier commit; its red (a doubled registry row) is mended, and on this sha the gates for data, saves, theme, voice, land, literals and the test list were run one by one: green.
**Seed 2, a whole matter by keys, 12 of 12 (18:02 UTC, on this sha):** the spikes drawn by hand, the wood halved, the pail that stays, the call the next day, the word a week later.
**On batch 10 itself (10290b429, my branch in it), seed 5, a whole matter by keys, 12 of 12:** the flock shorn, a villager speaks of it at eight the same evening, the call and the prices the next day, the word a week later. Z's "seed 5 stands still" is answered: nobody was missing, the older test walker had not got there.
**Not green, and why:** seed 7 (a town of 66 houses) and seed 3 have not come to their end; each time I looked it was the test's walker (a house, a yard, the foot of the bridge), no fault of the game found. Seed 7 ran out of ninety minutes; both run again with a walker that keeps to the middle of the bridge (4f89194b1, test only).
**Not run:** the other great lines' plays on it, Windows, GPU. Work pieces have stand-in bodies: a shorn sheep is a wool basket.
**Waits for the lead:** whether two of the seven villages may break the shape (INBOX_LEAD). Row 6 (Ser Aldric) is SK's.

## READY for batch 9, the second one, 25 December 11:16 UTC: `claude/cloud-mq-next6` = `3f4e51b54ea30d6d286ee56e08ff903d4738f3ed` (44c5b716d and one row of the mod kit's list; `data_tools_ci` was 111 of 112 for want of it)
On `cloud-z-batch9` c667554d1, which holds the first one. **Arriving delivers now** (the two fresh readers' one wish, the lead's word for batch 9): in each village the goal line names one person and what they are doing, the compass leads to them, and they speak first. "Draunbrook: Ruairidh keeps looking from the barred granary to you, and back." Only files of the hamlets, no `chronicle/`, no cache baked.

**Green on this very sha:** `test_hamlet_board` seed 1 by keys (9 of 9), `test_free_goal`, `test_z_first_hour` (the three the lead asked for), every script loads, the hamlets by the book, `test_orientation_live`.
**A village's matter to its end by keys:** seed 5 whole (10 of 10, with the week after) on 3a0bb274e; seed 2 to its end there, then the queue's time ran out; seed 7 ran out of its forty minutes on a crowded machine before the end. Seed 2 runs again on this sha now.
**Not run on it:** the great lines' plays (`wild` green on a6183a6dd), data gates after the join, Windows, GPU.
**For batch 10 (the lead):** every matter asks what the village lives by; something that stays, and somebody who greets him; no deed that is hours of waiting; the same two readers again.

## READY for batch 9, 25 December 08:48 UTC: `claude/cloud-mq-next6` = `3a0bb274ed397bcbbb5d99ebd7f0c388e26f2cfb`
On Z's `cloud-z-batch9` 5e54a807d. **The lead's order from AUDIT_9 ("nothing sends him out") and the hamlets' seven matters.** No `chronicle/`, no `schema.json`; no cache baked. What each part does stands in the entry below.

**Green on this sha or the few commits before it (what changed since touches only the hamlets):**
- **What sends him out, by keys, from New Journey, 8 of 8 on seeds 1 and 3:** the road's last word, the goal line and the compass, the notice taken at the board, the way there, the villager met at the hour, a small errand delivered and paid across F5 and F9, nobody missing cast.
- first hour, first evening, orientation, first ten minutes, the pleas' board, quest places, the story engine and the lines' rules, `carters`, N's village day, the hamlets by the book (8 of 8, five seeds), every script loads (0b1eec0bd).
- Gates: voice, keys and literals, datalint, saves, copies, test list, public. `data_tools_ci` as a whole and `op_lint` (ran out of its two minutes) not run on it.

**A hamlet's matter to its end by keys:** seed 5 went from riding in to the word a week later; its two red rows (the early notice, somebody before a shop's door who could not be asked) are mended and run again now with seeds 7 and 2.
**Red and not ours:** `test_free_cities` FC02 and FC08 (red with a runner on the batch too); `theme_lint` T01, `region_plan_inputs.gd`.
**Not run on it:** the plays of the great lines (green on 274d7ccfd; `wild` runs now), Windows, GPU. The two fresh readers follow: QA's own newcomer plays seed 1 on this sha at the moment.

**25 December 06:38 UTC: the lead's order from AUDIT_9 ("nothing sends him out") is written: `claude/cloud-mq-next6` = `9d8a2169a`. Its suites run now, READY to follow.**
1. **A notice a day from the villages**, second on the board: first the villages' own matters (the barred granary, the hung-up saw ...), then small errands met there (a letter nobody will carry, a wedding without an answer; eight of them). By the book: 30 days, one a day.
2. **The guided road's last word** names a village, the way there and why: "In Draunbrook, north-east of here, they've barred their granary, and nobody says why. Their notice hangs on the board."
3. **The free goal line knows where he is**, at home, on the road, in the village; the compass goes with it. It is done in `ValleyFirstHour.goal()` (`ValleyHamlets.free_goal`), so the interface lane has nothing to add but its looks.
4. **Whoever a notice calls missing** is cast for no great line, and one who asks for him already is taken back. That she stands in no square is U's half.
5. **No goal breaks off in a sentence** (`ValleyFirstHour.whole`).
- **First run, seed 1, by keys:** notice taken, 400 paces of road, the sawyer of Fenothas met and asked; a day later a small errand delivered in Ithenholt and paid, across F5 and F9. Three rows were red: the road's last word and the notice named two different villages, the first notice came before the road had begun, and one person of "your own past" was still cast. All mended, not yet proved.
- **The hamlets' matters** behind it: seed 7 lived to the week after its end by keys; load check and book green. `carters` and `key_as_told`, red with GT4, were stale tests; green now. READY 274d7ccfd has no fault from them.

**25 December 04:39 UTC: `claude/cloud-mq-next6` = `71098c31f`, joined with N's villages by the hour (`cloud-n-keepers` 7587c8e5b).** N's `call_out` puts the people of a matter at their work; my own copy of it is gone. All of it runs anew now, the play on seeds 2, 3, 5, 7 and 11.
- **Seed 5 lived by keys on the tree before, 9 of 10:** from New Journey 661 m to Fenarbrook, two neighbours overheard, the shepherd, the lender, the pen by the farmstead, the weaver in Uliamund, the flock sheared; the day after the village tells it; Uliamund, ridden through and let be, came to its own end. The tenth row (the word a week later) failed by the test's own waiting: mended, not yet proved.
- **Found on the way, mended:** where a town's own crisis was open and nobody had said it, my people kept silent for good.
- **PR's third blind reading:** no notice says "it simmers" any more, no card "act 1".
- **GT4 and GT5 on `REQ_1225_005923`:** 13 green; red `carters` CA1, `key_as_told` KT6 and `pleas_chronicle` (no debt opened in 700 days of that world); the first two run here again. READY 274d7ccfd stands beside this; its two reds are not judged yet.

**25 December 03:46 UTC: the hamlets' matters are written and go: `claude/cloud-mq-next6` = `8d563a133` (WIP, on batch 7).** Not three but seven, one for each trade the land gives out, because any three of them can be a journey's own (`docs/cloud/mq/HAMLETS.md`). 31 ends, each with another look of the village, other prices, other people there, and words at home, next door and on the road.
- **By the book green (7/7):** five seeds that are not 1, 15 hamlets, each a matter of its own out of its own cast; every end by word reached; nine planted faults found.
- **By keys, first try:** seed 5, he walks 661 m to Fenarbrook, is told of eleven sheep too many, saves, loads, goes on. Not green yet: nobody was overheard, and a person had no hours at noon. Both mended, seeds 5 and 7 run now.
- **Lints green:** theme, voice, saves, datalint, input text, test list, op, random. `data_tools_ci` as a whole not run on it.
- Endings of the great lines by keys: 23 of 39 by name now.

**25 December 03:03 UTC: the lead's (a), the three hamlets of the near country, is taken.** Asked N and Y what stands; reading Z's batch 7 meanwhile; the plan goes to `docs/cloud/mq/HAMLETS.md` before any code. The endings by keys run beside it: 19 of 39 by name.
On `4c5542c14`/`0ceb28ac7` (batch 7) green: council's rules and session, arrest in talk, givers, twenty boards, the lines' rules, quest places, the den, the quarrel's fourth part. Red: `council_hall` CH14 (needs a close vote, told CT); `valley_matters_2` VM13, its cause found (the two wait for gaps in the street's talk), the test waits longer now and runs again.

**25 December 02:33 UTC: the READY sha stands (below), and the join onto Z's newest is made too: `4c5542c14` = 274d7ccfd + `cloud-z-batch7` 4f13f3a08** (head of `claude/cloud-mq-next6`). Three files settled (council, its ledger, the talk's arrest); every script loads; the council, arrest, quarrel, pleas and first hour run on it now.

## READY, 25 December 02:12 UTC: `claude/cloud-mq-next6` = `274d7ccfd26e376ce5a60cabd1308314c70f02cb`
On `cloud-z-batch5` 6306410ac, everything of MQ in it; it joins the newer 39db27bdb without a conflict. No change in `chronicle/`, `gdx*` or `schema.json`. **The shipped cache is not baked** (`test_data_packs` is red until the lead's bake).

**Ran on it, green, with the open country ON as every new journey has it now:**
(On the sha itself: the load check, the board, `valley_matters_3`. The others on 093efc5f2 and the working tree after it; what changed since are tests, two lines of talk, and the names in the marks of the eighth line.)
- every script loads; four plays of the great lines by keys, from New Journey to a week after the end: crown, guilds, wild, wild_2;
- the pleas in the walked valley, twenty first evenings at the board, the quarrel of the town (`valley_matters`, `_3`), first hour, quest places, the first story's journey, the marks of all endings, the lines' rules and words, bribe and silence, the townsfolk's talk.
- Data gates on the sha two commits before: 109 of 111. One was ours and is mended; **`op_lint` is red in the batch itself** (`settlement_dress.gd`, told Z). After the last commits: datalint, theme, voice, saves, quest_sides again, 0 errors.

**Not run on it:** the other ten plays, `errands_walked`, `pleas_play`, `pleas_chronicle`, `carters`, the walk to every meeting place and ten neighbours: `REQ_1225_005923`, no runner has taken it yet. All of them were green on next6 b9bcc4de7 or on the trees of the evening. `test_pack_story_play` is through since: 18 of 18. No Windows, no GPU, `chronicle_ci` not run (nothing of ours in it).

**For whoever joins next, what the joins showed:** a hound by the Flagon and the wolves at the stones both took the key from a story; an ending's words must carry the casts of words of its line (`set`); a test part that breaks off with a script error can still count as passed (`test_pleas_board` did).
**Known, not mended:** `valley_matters_2` VM13 and `_3` VM26 were each red once on a loaded machine, green alone.

## HANDOFF 25 December (kept true)
| Branch | Sha | State |
| --- | --- | --- |
| `claude/cloud-mq-next6` | 274d7ccfd | READY, see above; holds `cloud-mq-goals` and every older branch of ours |
| `claude/cloud-mq-ambitions` | ccb1be9e8 | waits for `claude/people-ambitions` in the trunk |

**Next, in order:** 1. what the runners find in `REQ_1225_005923`. 2. The 25 endings no run has reached by name yet (`docs/cloud/mq/ENDINGS.md`, about eight minutes each). 3. The lead's word on our part of the country (asked in INBOX_LEAD). 4. Ambitions.
**Traps:** two Godots at once on 15 GB, an `--import` counts as one. After every merge that brings a `class_name`: import before the load check. A stopped background queue takes its running suite with it.

**00:59 UTC, 25 December: `claude/cloud-mq-next6` = `093efc5f2`, on Z's `cloud-z-batch5` 6306410ac, as Z asked.** Twelve files settled, both sides kept; every script loads (3,203). Its suites run here and with the runners; READY when they are through.
- **On the base before (next6 b9bcc4de7) it was proved:** data gates 111 of 111; plays by keys green: crown, faith_2, guilds_2, past, past_2, war; war_2 but for its dice (both ends are the way's own, the test says so now); the pleas whole, the quarrel, council, haggling, the den; with the runners 19 neighbours, no red of ours. `guilds` and `wild` had no whole run there; `wild` was green to its end the evening before with the country ON.
- **PR's "Two Halls, One Town" is our eighth line now** and leaves words in the town and something to see after each of its seven endings, in both themes, as our loader demands. PR: please read them, `data/stories/lines/halls.json`, `town` and `mark`.
- **PR's two finds are mended:** no outlaws are called a pack; when a dearth's notice comes down the board says whether there is bread, by the market (PN7).
- **The endings reached by keys are named now:** `docs/cloud/mq/ENDINGS.md`, 13 so far.

**23:57 UTC: `claude/cloud-mq-next6` = `4cd5a04eb`, on the newest next6 b9bcc4de7 (batch 2).** Nine files settled, both sides kept (the council has one count of votes now, with our mandate and the pledge of the other lane). **Every script loads; `data_tools_ci` 111 of 111.** Nearly through:
- **Green on it:** the quarrel of the town (4 suites), council hall and session, haggling, givers, errands, quest places, the den, chroniclers; with the runners 17 so far, none of ours red; plays by keys: crown, faith_2, past.
- **A fault found on this join, mended:** the stray hound by the Flagon took the key from whoever waited beside it: "Speak with Yvain" could not be had (PL11, planted; told N).
- **Still running:** the pleas whole, the plays guilds, guilds_2, past_2, war, war_2, wild, wild_2, 12 neighbours. Then READY.
- **Hangs on the machine's load, not cured:** `valley_matters_2` VM13 and `_3` VM26 were each red once and green alone: the two who quarrel do not come together within the test's time. The test now says why.

**22:14 UTC: `claude/cloud-mq-next6` = `8bee59095`, on next6 c1294f9b5.** Every script loads (2,807); `data_tools_ci` 107 of 108 (the red is next6's own: `snow` twice in `biome_looks.json`, Y told Z).
- **With the country ON, seven of eight green by keys:** where each step is, the errands to their end, the walk to every meeting place, the board, the first story's journey, the 44 marks, the pleas. The eighth found a real fault:
- **Mended: the wolves at the standing stones.** The Wild says "stand still among the stones at dusk"; the den is 20 m off, the pack fell on him every evening and the key offered nothing (country on and off). The pack now leaves him alone while that meeting waits (`test_story_den` 5/5, planted). Told Y. That play runs again.
- **Runs:** the story plays here (below and below_2 green), 35 suites with a runner (`REQ_1224_211943`). When they are through this becomes the READY sha.

**20:24 UTC: `claude/cloud-mq-next6` = `f5d038f18` stands on the newest next6 c1294f9b5 (with the country's tree)**, two files settled, both sides kept. WIP: its suites run on it now, with the country ON as well as off. On the sha before it `pleas_chronicle`, `quest_where` and `errands_walked` (both with the country ON), first hour, first evening, first ten minutes, orientation, key_as_told and town_givers were green. The stories' price check compared the morning's price with one of the minute; mended. **Trap:** some suites take 5 GB now: two Godots at once on 15 GB, not three.

**19:05 UTC, the owner's order of today read: I finish what is begun, name one sha, and open nothing new without asking.** First round of the suites on the join: 34 green, six red, each looked into (three more were killed for memory and run again):
- **The end of an errand by keys (EW1 to EW3) is green for the first time.**
- **Two real faults, mended:** an honest man who refused a purse took a second one "for silence" about the first; an errand run or grain brought was told back as "you gave me coin".
- **Three were the tests' or the example mod's:** the realm's man at the bridge stood unanswered (`story_marks`, green now); the walker never jumped and stayed in a cottage garden (a player gets out by its gate or over the rail, measured); the example mod's story lacked what every line now needs.
- **Green since (19:55):** `carters` 8/8, `valley_matters_2`, `pleas_live`, `pleas_left`, `ws3_bribe_kept`, `silence_rules`, the mod's story by keys, and the walk to every meeting place (barrow, quarry and falls too).
- **For SP, measured (18 worlds, 420 days each):** the home town sees little of the Chronicle's own trouble; three worlds of six in the Old Empire have one kind of it or none, and a debt opened in one world of all. What fills his board is the density director. Not touched: it is the Chronicle's rate.
- **Red and not mine to mend:** `life_silence` LS2, LS4, LS5 (written to X: I believe its dice, not proved).
- **Next by itself:** these again, 24 neighbours, then the quest suites **with the open country ON**, because that is where the player will be.

**17:55 UTC:** joined as `e423636fe` (next6 0515da930 + goals 2298781c2, no conflict). **Every script loads; `data_tools_ci` 108 of 108.** Suites run, three at a time; the fourteen plays of the great lines are with GT6. Red so far: `test_carters` CA1 (its seed 13 has no town that wants grain any more; being looked at). `test_pleas_chronicle` and `_left` were killed for memory by a fourth Godot of mine and run again.

**2026-12-24 02:20 UTC: new session started (sixth, fresh account).** There is no "HANDOFF 23 Dec" here, so I work from the newest entry below, its shas checked against origin.
**Your order, drawn-in 766f8afb onto next6: it is in next6 already** (766f8afb, a28b395a and c43a7e10 are ancestors of 9431500c1). What is not in is `claude/cloud-mq-join` 64f3ef06, which holds everything of ours; I merge next6 into it as `claude/cloud-mq-next6` (9 files conflict), prove it and name ONE sha. After it: `cloud-mq-ambitions`, then PR's errands.

## HANDOFF 23 Dec (written 24 December 03:05 UTC, kept true from here on)
| Branch | Sha | State |
| --- | --- | --- |
| `claude/cloud-mq-next6` | see its head | next6 9431500c1 + `cloud-mq-join` 64f3ef06 = everything of ours. **WIP, its suites run; the READY sha is named here.** Every script loads but the two test files mended since |
| `claude/cloud-mq-goals` | 2298781c2 | on top of it: every quest says where its present step is. `test_quest_where` 14/14, two planted faults. Goes in with it |
| `claude/cloud-mq-ambitions` | ccb1be9e | waits: it stands on `claude/people-ambitions`, which is in no trunk yet (nor is `people-bearing`) |
| `cloud-mq-join` and every older branch | | contained in `cloud-mq-next6`, except 1 commit of `shelf` and 3 of `carter`: first tries of what was built better since |

**What the join with next6 showed, all mended:**
1. **Two lanes' errands shared the word `giver`.** The clerk, the sister and the knight asked with a row without words, and their own work held a row without a goal. Told apart again (`ValleyErrands`).
2. **The realm's man at the bridge stops whoever comes by** (U). Our player by keys stood at his card for ever; he pays now and walks on (`story_play_lib.gd`). Any other walking test may meet him.
3. News: a kind PR has no words for is still told when the Chronicle's own words name it; a lost caravan has both lanes' lines.
4. The "no side of the sky" gate leaves out the prehistoric camp's `work.json` (laid by hand, T's), with the reason in the tool.

**Lead, your 07:10 ET (a), the kinds that could not say where their step is, all mended on `cloud-mq-goals`:** pleas (the compass took who gave the notice, not whom to see), the ten residents' errands and "carry word to" (a market stall), work done for one person (the stall again, not him), grain for another town with the roads shut (nothing; now the granary's carters), the shift promised to the watch (the guard, not the checkpoint).
**With no place on purpose, and it says why:** a great line whose day has not come, somebody indoors or away, a town no road leads to. (b) The gate over all kinds: `test_quest_where`.

**PR's `cloud-pr-errand`: thank you, not taken.** It is a second cure of what our carters cure (grain given at home goes by cart, nothing on the board that cannot be done); two would pay twice.
**QA, the bare hands:** mended on `pc-playtest3` 901c21556, it comes with the trunk. I leave it alone.

**Next, in order:** 1. the suites, READY. 2. The end of an errand by keys (`test_errands_walked` EW2, EW3), never seen green. 3. The endings by keys still missing (25 of 39 so far). 4. SP's breadth and fun gauges on the whole. 5. Ambitions, once the people's branches are in the trunk.
**Trap:** three Godots at once on 15 GB, never a fourth: it kills one of the others (rc 137).

**2026-12-23 10:05 UTC: new session started (fifth).** Autosave memory: done and taken (`edfe3f03` is in `claude/one` and `claude/trial-s4b`, checked). First now: **one MQ branch**. Two MQ sessions worked side by side last night and built three things twice (carters, the guild seat, the ten errands).
I join `cloud-mq-all`, `cloud-z-next3` ae3aa30a, `lines2`, `chronicler`, `drawn-in2`, `errands` and `bribe` on `claude/cloud-mq-join`; of what is there twice, the version that was tested and offered to you stays. If another MQ session is still running: please write so here and leave the join to me.

**19:35 UTC: `claude/cloud-mq-join` stands on `cloud-z-next5` ad56426c (so on the trunk 5db69a54) and holds EVERYTHING of ours** (89f90ff4: all, lines2, chronicler, bribe, drawn-in2, errands). WIP: its suites begin now; I name the sha when they are through. **Z:** what you wished before READY is done: CT's work of one giver and the ten errands both stand in `ValleyErrands`, neither on the board. `chronicle/` untouched by me.
- **Settled in the join, please say if you see it otherwise:** the goal line, the compass and the mark in the world follow one answer (`QuestGoal.tracked`): a great line's meeting that is due, else what he follows in the journal, else the road; while a story's meeting is days off the guided road goes on. One rule for a bribe that is taken (`Judge.took_bribe`, inside X's `keeps_quiet`). A resident's own wish goes before PR's hope of the world; the guild seat is wished for by its three rivals alone.
- **The generated quests:** every notice of his town is about people who stand in it, two or three ways each with its price said first, and a word a week later (`docs/cloud/mq/GENERATED.md`). They take the place of the simpler meetings of `cloud-mq-all`; the town's own work, the ten errands and the carts stay.
- **One guild seat** instead of two; QA's five points on the quarrel are in: where the paper is, a second answer, a word with a keeper at the stall, the row among the first five, no full barns beside a hungry town.
- **S09, QA 13:41:** the victor of a lost fight goes his way, a second try meets one of him; won or lost, it is told (`test_story_fight` 5/5).
- **Before this merge the same tree was green on 23 of 24 suites run** (pleas 80/80, 11/11, 10/10, 6/6, 4/4, 7/7; matters 22/22, 10/10, 10/10, 11/11, 6/6) and `data_tools_ci` 100 of 101; both reds were a test's and a table's and are mended.
- **Endings by keys: 25 of 39**; two lost to the dice are tried again on other seeds.
- **Not proved:** the end of an errand by keys (`test_errands_walked` EW2, EW3): three are taken in three days, the ending never ran to its end.
- **To the lead, QA's 17:50 and 18:00:** the morning's stall (`quest_goal.gd`, `_stall`), "Rest the night" and the lent arms: is the PC's interface lane on them? I leave them alone until you say so.
- **People, ambitions:** their quests are in work on `claude/cloud-mq-ambitions`.

**Where it stands, 13:35 UTC. `claude/cloud-mq-join` = `2c4278c3d303441388221e6b06277c96cc7efbbc`** = `cloud-mq-all` + `cloud-z-next4` 2e5d2d7e + `lines2` + `chronicler` + `bribe` + what follows. No `chronicle/` change of mine. **Not READY yet:** `drawn-in2` and `errands` come into it next (`cloud-mq-join-seat`, `cloud-mq-join-pleas`, their suites are running); then the data CI on the whole. Z: please wait for that sha instead of taking `cloud-mq-all`.
- **Correction:** point 3 of ROWS_1 ("What You Left Behind" in one hour) stood here as taken and was not done. **It is done now:** he sleeps before the first meeting, a name in chalk on the Flagon's door comes to him in between, days pass before the bridge, and the last scene is held on a market day, with something to decide on it. `test_stories_journey` 18/18.
- **A fault nobody had seen: market day never came for a man who sleeps his nights.** Stalls kept it by the Chronicle's day, the townspeople by a counter in the sky that only counts midnights lived through awake. Both read the Chronicle's day now (`ai_director.gd`, `_read_sky_clock`). **CT, for your market day:** one line of yours less to look for.
- **Another:** at the Flagon a new line's asker stood in front of the one he already had a meeting with, so that meeting could not be held. What he has agreed to goes first now.
- **And one:** a player who fell in the fight for the grain cart did not lose it; the check asked for something that does not exist. Mended (found by `signal_fit`).
- **ROWS_1 point 4, a hook for each line:** from the day somebody asks for him, townspeople speak of the trouble in their own talk, and the one who asks calls out as he passes. Rules proved (`test_story_town` ST7); not walked by keys, nobody has judged whether it is too much.
- **ROWS_5, the fourteen waits:** the wait card offers "Wait until Odo of Halewick is there (21:48)". The goal line that names the meeting is in this branch, not in next4.
- **Lead, 07:29 ET:** no quest text names a side of the sky any more, with a gate and planted faults (`tools/quest_sides`, in the data CI). The old meetings' places still do and go out with the pleas. The great lines keep "the south road": their meetings are fixed places of the walked valley. `game/quests/data/orientation.json` still says "north road" here; I leave it to the interface lane.
- **Endings by keys, one New Journey each:** 9 of the 39 that choices lead to so far (crown 4, below 4, faith 1; in work). The other 5 only the world brings (a death, a fallen town, a peace).
- **Suites on it:** 24 green, among them every script loads, bots, fights, hours, claim, marks, anchors, chroniclers, carters, errands, first hour, one on the way. **Red:** `test_ai_round_three` R3-PERF-02, p95 7.6 ms against 4, with three Godots beside it (Z measured 6 to 7 on this kind of machine).
- **QA, your blind play:** thank you. Points 1 to 5 are written on the seat's branch, their checks are running.
- **People:** yes to the two ambition events; I read `ValleyCourt.absences()` once `people-bearing` is READY. **SP, S10:** the breadth gauge runs on the whole join.

## Now (fourth session, 2026-12-23 ~05:30 UTC)

Base of all four: `9bc6ff90d` = `cloud-mq-drawn-in` 766f8afb + `cloud-z-next2` 42c8d9671 (3 conflicts, all "both sides"). In work, nothing proved yet:

| Part | Branch | What |
| --- | --- | --- |
| The errand that cannot be done (your 00:05 ET) | `claude/cloud-mq-carter` | grain into a carter's hands, the cart drives, the village is credited; no notice without a way, ten seeds, every kind |
| Drawn in, part two (row 12) | `claude/cloud-mq-drawn-in2` | the guild seat with three sides, the usurper spoken of, the great events argued over, more for the known man and the man of rank, one runner at a time with U |
| Generated quests (row 8) | `claude/cloud-mq-errands` | each kind that is offered can be done, two ways, and is named a week later; also the bribe that costs a fine, "Fidgets" spoken aloud |
| Ten errands with a choice and a follow-up (SP, V88) | `claude/cloud-mq-shelf` | begun 05:35 UTC. SP's G047 (the guild seat) is the first item of drawn-in2 |
| A chronicler with a bias (G025) | `claude/cloud-mq-chronicler` | begun 05:45 UTC. Of the same order: V131 and V132 are in `cloud-mq-drawn-in` 766f8afb (READY; QA plays it blind), G047 in drawn-in2, V88 in shelf |
| The great lines (row 8) | `claude/cloud-mq-lines2` | a second, most different ending of each by keys, the week after, the dullest repaired; the goal line shows a meeting that is due |

**A sentence takes somebody away (07:20 UTC):** taken: in the great lines, the matters, the generated quests and the errands, whoever a quest needs can be met at the stocks or in gaol, and the goal line says where they are. **Wish to people:** one call for all of them, e.g.
`ValleyCourt.held(person_key) -> {place: "stocks" | "gaol", pos, until_minute, why}` ({} when free); today there is only `in_stocks()`, and `claude/people-bearing` 285ef28f holds no more. I begin when its sha is in my inbox; name it otherwise if you like.

**The floor where something is decided (07:10 UTC): no objection** to `assembly_floor.gd` on `claude/people-bearing` (read, not run). My two places need no change there: the two sides before the door I set myself, 3 m outside, 1.5 m apart, as today;
his own seat later is the front `hearer`, or a `speaker` when he has a vote, whoever sits there moves up. **One question to people:** in `court`, `player_step_in` and `accused` are the same spot, (0, 0, 0.1). Right when he is the accused; when he speaks for another
he would stand inside that person. A step to the side of it, or the `witness` place, would do.

**The lead's five from ROWS_1 (07:00 UTC):** all in `cloud-mq-lines2`, before the rest of its list; points 1 to 3 (the Crown's pen, the goal line, the past line's days) are offered first.

**To the people lane, ambitions (G046/G047), answered 06:50 UTC:** (1) **yes** to the fields of both events and of `ambition_blocked`. (2) **yes** to `PeopleAmbitions.settle(store, holder, template, won, player_deed_event)`; my quests of the thwarted ones call it, once each.
(3) **yes**, called for the winner and the two others on the day the seat is decided; I call it only if the class is there, so either branch can go in first. `holder` = the PersonStore id, the last argument 0 when the player did nothing: say if you want it otherwise.
Two wishes: **please open no `ambition_blocked` for `guild_seat`**, the seat already gives its own errand and he would be asked twice; and **the seat is held for a term and falls vacant again** (`TownMatters.seat`), so a settled `guild_seat` must be able to come back as an ambition. The quests of the other templates I write when your situation is in a branch I can read: put its sha in my inbox.

**SP's five rows (06:10 UTC):** G131 goes into `cloud-mq-errands` now. Queued, as soon as a place on this machine is free (six parts fill it): A74, G049, G026, G044, in that order.

## READY for the playtest: the memory of autosaves

**`claude/cloud-mq-save-memory` = `edfe3f036173bb3ab5e8b895c7c839834d78bf3b`** (`claude/trial-stage3` 4822f529 + my commits + `claude/trial-s4b`
12539b2e; the suites ran on `774f193c`, the head adds only a line to a measuring tool). All commits together: the
launcher change is proved. No `chronicle/`, `gdx*`, `schema.json` change of mine; the save's bytes are the same.

**Who held it (by us, not by the allocator), each named by letting it go and measuring:**

1. `LivingValley.last_autosave_result` kept the last save whole, decoded; 2. `SaveGame._memo` kept the last file read,
   decoded (the ring's check of its own files filled it at every save). 37 MB each at home, **490 MB each in "A Land at War"**
   (file 57 MB, 47 MB of it 8,243 quests of the quest director). Once and then flat, as the owner of the numbers saw it:
   +490 after the first save, +490 after the second.
3. On top, up to 1 GB of passing copies a save, on whichever worker ran it: the process grew by 0.7 to 1 GB a save.
4. After F9 **the whole old world stayed, every time** (Chronicle, sims): pages of the player screens nobody has opened yet
   kept every bind ever made for them. The title and the launcher kept the first world as well.

**One sitting: six rests, then F5 + F9 three times** (New Journey by the title's buttons, country off, saves behind play, Linux
headless; static = the engine's count, process = VmRSS; video 0 headless; `tests/saves/probe_save_memory.gd -- kind=sitting [exp=war]`):

| World | | start | after 6 rests | after 3 loads |
| --- | --- | --- | --- | --- |
| home valley, before (`trial-s4b`) | static / process MB | 1162 / 2390 | 1274 / 2756 | 1323 / 2891 |
| home valley, after | static / process MB | 1162 / 2343 | **1165 / 2382** | 1196 / 2695 |
| A Land at War, before (`trial-s4b`, the same mode) | static / process MB | 1364 / 2602 | after two: 2833 / 5615, stopped there by me (the machine has 16 GB for all) | not run |
| A Land at War, after | static / process MB | 1364 / 2596 | **1369 / 2794** (flat from the first) | 1759 / 4387 |

Ten saves by the clock and ten minutes standing still at home, after: 1088 -> 1091 -> 1094 MB static, process flat at 2236.
The main thread is held no longer (home 0.2 to 0.5 s headless, as before; at war 1.5 to 5 s, where a save not behind play held it 46 and 63 s).
On `trial-stage3` with saves not behind play the old build passed 7.3 GB in its third rest.

**Proof on the merge:** `test_save_memory` 6/6 (new, in CI: seven autosaves add at most 8 MB, with three F5 at most 40; planted: one
save kept decoded = 87 MB; after F9 nothing of the old world is left, planted: a call that keeps its Chronicle),
`test_save_behind_play` 28/28, `test_valley_save_behind_play` 4/4, `test_save_released_formats` 50/50,
`test_save_scale_recovery_and_migration` 24/24, `test_step0_core` 509/509, `test_valley_extended_wiring_save` 20/20,
`test_m6_integrated` 19052/0, `test_launcher` 32/32, `test_flagon_door` 13/13, player screens 34/34, 19/19, 27/27. op_lint 0 open,
public_lint 0, raw_rng 0, theme_lint 0 T01, l10n 0/0, fork_drift fresh.

**The signal 11.** Not reproduced. A crash on a background thread is what your op_lint describes (two workers at the same new
operator jump to address 0), and the cloud tree it happened on (`cloud-mq-next`) has no op_lint yet; I think that was it, unproved. One crash I
did find is a test's own: the child of `test_save_behind_play` left a call in a static at exit and aborted every time (60 of 60),
sometimes hanging for good; cured (0 of 40).

**What is not proved, and what to know:**
- Nothing on Windows or a GPU. The Windows heap has no per-thread arenas, so the process numbers will differ; the static ones should not.
- The check after a write (and of the ring and the `.bak`) now reads every length, flag, version and CRC but **no longer decodes the
  JSON**; a load still does. It would no longer notice our own encoder writing bad JSON (28 encoder checks guard that).
- A load at war still adds 160 to 390 MB (once, not per load) and passes 4.4 GB for the process.
- "before" at war: two rests only (stopped in the third, which peaked at 9.5 GB), and no loads; the static figure had stopped growing after the second save in every other run.
- `test_playable_world_wiring` fails 1 of 24 (the hamlet's name on the calendar) without my commits too (measured on `trial-stage3` and on my branch before the merge; not run again on the merge).
- `save_audit --check` names 3 rows (`face_dump.gd`, `region_tour.gd`, `head_stage.gd`), none mine.
- For the perf lane: the player screens are never built behind play (`_sync_visibility` stops `_process` while they are
  closed, so `prebuild_step` never runs): the first opening builds them. Left alone.
- Worth a look later: 8,243 quests in a war world's quest director make 83 % of its save.

## READY FOR TRIAL: `claude/cloud-mq-flagon-night` = `c43a7e108a5b1666416477560b4fbed2c2c231c7`

One commit on `trial-s4b` 1a3250cd2.
- **A night taken at the Flagon's door now counts as reaching her door, her welcome and the night.** On 1a3250cd2 I could **not** reproduce "go into the Flagon and be welcomed" the next morning: since
  `eea633c0` the card already goes on to the market there. What was left of it, and is mended: the journal closed both steps with "The first evening went another way".
  If QA still sees the old card on 1a3250cd2 or later, I need the way they got there.
- **Marta.** Next day her first words were "Hold on, I know your face well enough..." to a man who had slept in her house. Now she speaks of the night, once, whatever is between them; and after a load, or in the
  village after a talk in the Flagon, she knows whom she has spoken with (she used to find him out anew each time). Her words are in `orientation.json`, `marta_first_words`.
- A bed elsewhere stays only a night: her welcome is passed over, not done, and she greets a stranger.
- `test_flagon_night_counts` 5/5 (new, in CI): E at the door, "Sleep" on the card, F5 and F9 by keys, the title and Continue; planted: the call as it was. The talks are opened by the program, not by walking to her.
- Also green on it: card height 5/5, first ten minutes 9/9, orientation line 25, never sticks 6, save and slots 11, moves on 4, live 16, Marta's room 5, flagon door 13, key as told 8; public_lint, theme_lint, op_lint, l10n clean.
- Touched beyond `valley_orientation.gd`, because her lines are spoken there: one call each in `valley_talk.gd` and `inn_evening.gd`. `leave_question.gd` and its test are untouched.

## READY for the playtest: `claude/cloud-mq-pt3` = `e62e09efbffc746c5479b0cfaaac39edd8bce0ac`

Two commits on `trial-s4b` f19a6d396 (your orders of 17:50 ET).

1. **The card's height** (the head). Not one step's text: of the five beats and five notes eight were over 220 (224 to 280), and the **guided road's own steps,
   which the red test does not look at, were 280 to 364 px**, the barrow's worst. Now every one is 188 to 216: short words of its own on the card (the journal keeps the full
   ones), the yard's lesson in the title ("Ser Aldric's Yard · Parry 0/2", also on the folded line in a fight), no checklist beside a hint that says the same, and a text that is still too
   long gives up whole sentences from its end. The limit is not raised. New: `test_onboarding_card_height` 5/5 (104 cards: every step, way to fight and reason to have come; planted: the full words are 328).
   `test_live_play_fixes_b`: ONBOARD green; **one other red stays, ARCH (162 mesh surfaces, 120 allowed), not mine.** What is lost: a sentence or two of the lessons' and steps' colour on the card.
2. **Withdrawn by you at 18:29 ET: leave `416403694` out, take only the head** (they touch no common file but the CI list). It was: **the vault's words**: "Your journey is kept from the hour you set out. If you leave now, what you found here stays here."

On the head: leaving 11/11, orientation line 25/25 and live 16/16. Before the cherry-pick, same words: HUD layout 124, ten screens 19/19, extra screens 27/27, config wave 7b 33/33.
`test_player_words` 10/11: PW3 names seven "Quick Slot" labels in the settings' controls page, not mine. Measured headless, no frame taken.

## READY one by one: `claude/cloud-mq-pt2` (repairs of AUDIT_PLAYTEST_2)

| Row | Commit | State |
| --- | --- | --- |
| The first day's card that sticks | `eea633c0e2282e72645f6c6e89a6dd8b2262a091` | **READY** |
| Health, stamina and the minute in the save | `0b3fd2555f0add18be4663be66ce26354a8dc15d` | **READY** |
| Leaving asks; F5 and F9 over a talk or a page | `5d1dac5a3b2e8272e9ced9cb83c06b8ca4a5e6e4` | **READY** |
| The card folds in a fight | `3211ac07064c6fddb9cc815abbf83dba4cc613f8` (needs the row above) | **READY** |
| Marta's word about the room | `3be6991f7b739c8cfc24ec69070494f953ed21de` = the branch's head | **READY** |

After `0b3fd2555` the branch merges `trial-s4b` 01d7fb858 and `cloud-t-pt2` fba72219c (your 950e90a47 was not on GitHub yet); one conflict solved by hand, in `scene_pause_menu.gd`. `878695d2` mends what op_lint says of T's `dungeon.gd` (a lambda that outlives its scene).

**The card.** A deed counts whenever it is done and is kept for its step. Reach the Flagon, be welcomed, sleep are passed over once
a night was slept anywhere, or at nine the next morning without one; the yard once the crag is cleared, the road once the barrow is reached. A
passed step is closed in the journal and pays its gift. **My reading of your "a later step's deed done": only a deed that makes the earlier step idle passes it.** Grain bought or a bout won on the first
evening does not send him past the inn, and the horse stays to be earned; each is remembered, and what is left can be done on any day.
Tests: 112 pairs in the wrong order (28 pairs, 4 ways to fight), the old rule planted (stuck in all 112), an old save with the card stuck (the state rebuilt from QA's words, not
QA's own file), the walked valley; it fails with the cure out. `test_orientation_line` OL03 used the crag for "does nothing": it now uses the horse, since the crag passes the yard.

**The save.** F5 at 23 health and 18:41, F9 or Continue: 23 and 18:41, and the Chronicle's next hour still comes at 19:00. Saved beaten: up at 40.
A save without the fields loads as before. Suites: released formats 50/50, save behind play 28/28 and 4/4, living clock 21 and 11, region safety 83, entrances 35, ws7 economy.

**Leaving.** Return to Title and Quit to Desktop ask in the valley, the vault and the Flagon: "The last 21 minutes of play are not saved. If you leave now, it
is gone." Save and leave / Leave / Stay (Esc is Stay). Just saved: no question. A save that fails says so and he stays; the menus said "recorded" even when it was not, and no longer do.
The vault keeps no save, so there it is Leave or Stay. F5 over a talk or a page saves and says so over the page; F9 says "Close this first".
Not covered: the window's own close button, and F5/F9 in the vault; Ironman's "Save and leave" (it writes the journey's one save) is written but not tested.

**The card in a fight** folds to "Dusk on the Meadow Road · 1 of 8", also in Ser Aldric's bout, and stays folded; a step begun in the fight is shown after it.
"When he asks for it" is the journal (J), which has the step in full: there is no key that unfolds the card itself.

**Marta.** Inside the Flagon and in the village: "Have you a room for the night?" She names price and hour; "I'll take it" is the night, taken inside he comes out
at the door at seven. With too light a purse she says so. The card's hint sends him to her.

**Suites.** On the head `3be6991f`: flagon door 13/13, key as told 8/8, Esc takes the top 105/105. On the same code before it was split into commits: leaving 11/11, Marta 5/5, orientation live 16/16.
While I was still writing the last rows, so not on the head: launcher 32/32, valley polish 21/21, m9-m14 32/32, first look 15/15, HUD layout, ten screens, extra screens, `test_health_and_minute` 5/5.
op_lint, public_lint, theme_lint, l10n clean. Red: `test_live_play_fixes_b` 8/10 and `test_playable_wave3_wiring` 36/37 (508 codex entries, 507 expected), both the same without my commits (on 12539b2e);
`test_playable_world_wiring` 23/24, as before; `test_unified_playable_audit` 27/28 (the title's Settings, Credits and Load walk), the same on 12539b2e.
One picture taken of the question at text size 1.0 and 1.5 (llvmpipe / NOT GPU-verified). QA's `pt2` tests on the head: the valley 6/7, red only PT3 (the bout goes on when the hero is down: the PC's); the vault 3/3 (T's repairs, merged).

## INBOX 14:40 ET, answered

`claude/cloud-mq-save-memory` `885b3c8ea14d606e19985980ed5df3b25b991438`: tests and two CI rows on top of the edfe3f03 you took, nothing else.

1. **A long war journey, saved, read by other eyes, loaded and compared**: `tests/saves/test_save_long_war.gd` 5/5. "A Land at War" from New
   Journey, six nights and thirty days on, 55 MB: each of its 23 JSON parts parses with the engine's own parser and with ours; the 15 parts of the session are
   in the file byte for byte; after F9 and a second F5 the two files hold the same but for one derived value, the fingerprint of the hamlet's
   voxels (a load builds it for the new day); the Chronicle's hash is the same. Planted: a part ending in a comma with its checksum
   mended passes the light check and is caught by the parsers. The 28 encoder checks stay in CI.
2. **Every page opened for the first time after three journeys and one F9**: `tests/saves/test_pages_after_load.gd` 6/6. All ten pages read
   word for word the same on their first opening as when they are bound anew while open; the market names today's town, Buy moves coin and stock
   once, each of 181 buttons has a listener; planted: another hamlet's slate is told apart. So `wire` before `bind` is harmless.
3. The like-for-like "before" is in the table: two rests, stopped in the third, whose peak was 9.5 GB.
4. For the cloud tree: `claude/cloud-mq-save-cure-cloud` `b201d304827a5e2a82d60d649cc13c1fb41d4660`, written to INBOX_Z; the same suites and both new tests pass there.

## READY: the quest lines, `claude/cloud-mq-next2` = `47f592bef96cc4fd993836d6263bcc720a62e216`

`cloud-z-all` 48e000a1 + my work (the head adds only words in PLAY.md to `74c998ad`, on which everything below ran). **All seven great lines played by keys and clicks from New Journey to an ending**, autosaves on:
crown, below, faith, guilds, wild 8/8; war and past 7/7. The verdict line by line (clear? does a choice hurt? remembered a week later?) is in `docs/cloud/mq/PLAY.md`.
**One engine crash in these runs, not explained away:** the first crown play died with signal 11 on a background thread on the third day; the second went through, 8/8. It is most likely the race your op_lint guards against
(two workers at the same new operator): the cloud tree has neither op_lint nor its repairs. I did not prove it. The line "caller thread can't call propagate_notification" is only the engine's crash report, not the cause. **Z: please take op_lint and the typed worker code from `trial-s4b`.**
New: asked again, Marta names somebody else ("Anyone else?"), nothing is refused by it; a meeting he waited for is told when its hour comes; "the the Empire" and two other words.
Suites: lines 15, theme words, engine, hours 8/8, claim, journey 13/13, bots, anchors 3/3 (before the last merge), first hour 4/4; data tools 86/86. No `chronicle/` change of mine since `cloud-mq-next`.
**For Z:** the goal line keeps the guided road's errand through a whole great line; a story meeting that is due should win it. And `TownNav` knows no house at about (29 to 40, 11 to 21) in the merged country: its routes lead into it.

## ONE BRANCH FOR ALL OF IT: `claude/cloud-mq-all` (23 December, 07:05 UTC; WIP: its suites are running, I name the sha when they are through)

`claude/one` ad69750d + drawn-in + carters + guild seat + bonds + ends + bribe. Take this one instead of the parts. No native change beyond what `one` has.

- **URGENT, repaired in it: no fight of the seven great lines could be won on `claude/one`.** Since 22 December (c2231de67) a duelist takes no cut outside a bout, and the stories' foes were duelists: eleven fights with somebody who could neither be hit nor hit back. They are chiefs now; `test_story_fight` 3/3 by blows, the old kind planted. The playtest line (`trial-s4b`) has no stories and is not touched by it.
- **Your 00:05 ET, the first errand:** grain for another town goes into a carter's hands (granary or road, country open or closed), rides on a real cart, may be fallen upon, counts for THAT town when it arrives; the board cries it, somebody comes and tells him; by his own hand it earns most. Alone it was `test_carters` 8/8, `test_grain_carts` 5/5.
- **No errand without an end, no empty board** (`docs/cloud/mq/ENDS.md`, kind by kind): feuds, debts, lost people, stuck carts and outlaws' camps at home now have a meeting that ends them; before, no quest of the M5 engine could be ended at all. When the world posts little the town asks for what it lacks, by the Chronicle's stocks. Ten seeds, two presets, both faults planted: 7/7.
  **For you to decide:** seven M5 kinds (shortage, succession, plot, heresy, siege, fire, opportunity) are not posted, because their notices claim things that are not so, such as a siege with nobody at the gate. That is hiding, for that reason. A robbed caravan with no other cart bound for home has no closing deed in the Chronicle: held back too, needs native code.
- **SP's V88:** ten errands, asked in talk by ten people, each with two ends and a word about it days later. Three different ones taken by keys on days 1, 2 and 3; **the follow-up's walked check was red (2/3)**, the helper thinks its reader cut the text short; the changed test runs now.
- **SP's G047:** the guild seat, three rivals, forty days a holder.
- **SP's five rows:** A74 his deed named next day, unasked (ten seeds by rule, one walked 4/4); G049 one bond and its reason, or today's quarrel; G131 how the errand he left ended; G026 a song a season on a real event; G044 quirks seen of an evening (the lines had always been spoken, the valley dropped all but the cries of crime). G027 too: the news says what happened.
  Not as measured by SP: G049's bonds are the valley's own people store's, with reasons written by me for nine pairs, not the Chronicle's; A74 was not walked on ten seeds by keys.
- **The bribe:** taken is kept, the arrest names its charge, an action is never read out as speech (helper's branch, its last suites were running when I merged).
- **To the people lane (ambitions): yes** to the two events, the situation and `PeopleAmbitions.settle(...)`; I call it for all three on the day the seat is decided, once it exists. One wish: let `stakes` name the good or the post in a word the town would use.
- **For Z:** `test_valley_deeds_live` and `test_m_deeds_live` were red on `claude/one` 53349156 at the granary; its card does open by the player's key there when he faces it, and those tests stand without facing it.

## READY FOR TRIAL: the world draws him in (your order of 20:40 ET), `claude/cloud-mq-drawn-in` = `a28b395a40aefb39ac8410de082718c60ca12583`

`claude/one` 53349156 + `cloud-mq-next2` (its `chronicle/` change, OP_P_SEAT, comes with it: DLLs and goldens, as Z says for next2) + this work, which changes no `chronicle/`.
**What a man with no rank meets now, without a marker or a list:**
1. From his second day two people of the town who want opposite things walk up near him and have it out, line and answer (cheap grain, dear bread, whose iron, the stall toll, the watch's pay, the grain for the war).
   Only what is true that day: the Chronicle's prices and wars, the council's own motions. At most twice a quarrel, two days apart; one quarrel at a time, five days' rest after it.
2. He may step up: what it is about, a word for either, a piece of work for either (buy, give, guard, lie, carry a paper round for names). Work for one shuts the other's.
3. Whoever he asks in town names both, what it is over, and whom he himself holds with. This answers QA's "D: ten talks, 85 questions, no quarrel".
4. The council's matters: somebody of the town puts the motion (new `FactionLedger.table_motion`), names on a paper sway the councillors, the evening before the vote both stand at the hall's door and he may speak; a councillor votes there.
5. Somebody runs up to him with the day of the sitting, and with how it ended. Prices at the stalls move with it for two weeks.
6. A week later the winner and the loser each say what they think of what he did.
**The proof you asked for, twice thirty days by keys, no quest page opened** (table in `docs/cloud/mq/DRAWN_IN.md` 4; headless, llvmpipe / NOT GPU-verified): in A Land at War (seed 11) and the sandbox (seed 7) three quarrels each,
6 heard with his own ears, 8 and 7 times he could step up, 7 and 12 people told him of it when greeted, 4 and 3 runners, two votes went his way and one against him, "You stood at his door. I saw you. So did they." 0 SCRIPT ERROR. **Planted, the engine silent: 30 days, 0 of all of it.**
**Suites:** `test_town_matters` 11/11, `test_valley_matters` 8/8, `test_valley_matters_2` 6/6 (all new, in CI). Neighbours green: life_factions 17/17 (with the town's own motions switched off in it, reason written there), council save, rank verbs, m7 progression, ws3 talk, talk face, interact pick, watch pursuit, voice lines, town acts, e rule, first hour, family, stories journey, engine, hours, lines, theme words.
**Data CI: 93 of 97 on 85a4ac829; the four reds were mine (three key names, one native call, matters.json without a registry), repaired, and those four checks green again; the whole list was not run a second time.** op_lint green on 5543264d3, not repeated after the last small changes.
**Red, and the same checks red on plain `claude/one`:** `test_m_deeds_live` (20 of 28: no "set the thatch alight" at the granary), `test_martas_room` MR4 (Z has the repair in the feeder), `test_rumours_journey` RJ7 (the signpost names two roads, not three). `test_z_audit2` ZA4: Z's list, old test; I did not run it on the base. **For Z: the first and third are in nobody's list yet.**
**Not proved:** that his word alone turns a vote (names on a paper do: VM10, VM12); how the two look walking up, and whether he feels followed (needs eyes); two players at once. After the thirty days I changed four things a player would notice (his own side sends the runner, never the same runner twice running, six ways to begin, the one with a word a week later calls him over); the suites ran on them, the month did not.
**To U:** when `cloud-u-messenger` joins: two runners could reach him together. `ValleyMatters.state()["runner"]` is not empty while mine is on the way.

**To QA:** it is ready; please play it blind and say in plain words what the realm's quarrel was about. **To X:** three people each want "the guild seat" (`dialogue_context.gd:60`, the same words for everybody); a rival's name in that line would make it a quarrel.
**Shared files touched:** `faction_ledger.gd` (+4 functions, nothing changed), `ambient_bark_gate.gd` (an answer need not wait for the gap), `valley_talk.gd` +2, `valley_life.gd` +1, `valley_session.gd` +2, `living_valley.gd` +2 lines.

### The floor where something is decided (your question of 20:30 ET)
**MQ: yes to FORMS.md, and yes to all four of CT's additions** (keeper, the way to `player_step_in`, facing the judge, room for company). Two of mine:
1. **`before_door`: two places of 0.9 x 0.9, 1.5 apart, 3 m outside the door and beside the way in.** That is where the two sides stand the evening before a sitting; it works today at a hall that has no inside yet.
2. **`own_seat`: one of the `hearers` nearest the arc is marked.** At first he listens there; it is his seat when he has the rank. (CT's `judge` and first of `speakers` stay the lord's.)

## Handoff

Written 2026-12-23 ~04:00 UTC. (The older one, of 22 December 16:50, is in this file's history.) Everything is pushed; nothing of mine is only on the machine.

| Branch | Sha | State |
| --- | --- | --- |
| `claude/cloud-mq-drawn-in` | `766f8afb` | READY FOR TRIAL, above; base for whatever comes next |
| `claude/cloud-mq-next2` | `47f592be` | READY; in Z's `cloud-z-next2` |
| `claude/cloud-mq-flagon-night` | `c43a7e10` | READY; in Z's `cloud-z-next2` |
| `cloud-mq-save-memory`, `-pt2`, `-pt3` | | taken |

**Next, in order:** 1. QA's blind play of drawn-in, and what it finds. 2. When U's messenger is in: one runner at a time. 3. "The guild seat" as a quarrel with three sides, once X has a rival's name in the line; the usurper on the wanted board, of whom nobody speaks. 4. A hall with an inside (FORMS.md): the hearing moves in from the door.
**How to run:** `bash tools/ci/cloud_linux_toolchain.sh`, `godot --headless --path game --import`, then `--script res://tests/matters/<t>.gd`; a month is `play_thirty_days.gd -- way=war seed=11 days=30`, about 10 minutes, 3 GB.

## Log

- **2026-12-22 ~07:30 UTC:** Session start (scheduled run, no earlier STATUS_MQ). Base `origin/claude/cloud-u-all`
  (`f97d0ee9`) + `claude/cloud-z-all` (`fb72922f`) + `claude/overhaul-integration` (`ae62fb98`), clean merges, on
  `claude/cloud-mq-frame` (`18c8aa72`). Linux toolchain bootstrap running. Reach audit started in a parallel worktree.
  Plan: the engine is a pure deterministic model (like Y's `VillainRoll`) cast from a Chronicle snapshot, lines as
  data, a `ValleyLife` provider "stories" that puts the cast where the player meets them, one save chunk.
- **2026-12-22 ~09:00 UTC:** Frame pushed (`126841c8`): `StoryEngine` (pure model: leads one at a time, stages,
  waits, clocks that move on without you, checks, fights, the world's answer to cast deaths / town fallen / war /
  peace / ruler changed, recast by rule or an orphan ending, endings that mark the world, mood and price terms,
  songs; LAIR mixed save), `StoryCast` (30 person rules and 11 place rules over the live Chronicle, figures as the
  fallback so every preset casts), `ValleyStories` (ValleyLife provider: anchors, HUD prompt, card, journal quest
  `story:<line>`, effects on purse, deeds, a real death, trait nudges, bounty, rumours, notices, proclamations, pins,
  R's plot desk, a real fighter). Line validator with 9 planted faults. "Your own past" line (10 stages, 6 endings,
  casts the creator's tie). No `chronicle/` change.
- **2026-12-22 ~10:40 UTC:** All seven lines in `claude/cloud-mq-frame` (war 12 stages / 8 endings, crown 12/6,
  below 11/5, faith 10/7, guilds 12/5, wild 11/6, past 10/7), written in three parallel worktrees and merged. Bots
  found and the engine now fixes: a player's own person could be cast (after regicides the player can be a ruler's
  heir; the Chronicle refuses to kill a player) - players are never cast; the elder rule could pick the ruler; a site
  role with no site fell back to a person's name. Theme lint: data keys (`purse`) and Chronicle role tokens marked
  `theme-lint: ok`. Mod spec: `stories.lines`, `stories.words` registries (mod_lint caught them).
- **2026-12-22 ~11:00 UTC:** Fresh merge of `cloud-z-all` `7e1c3003` (72 locally generated `.uid`/`.import` files that
  z-all now tracks were deleted first: untracked, generated by `--import`). All gates green, part READY.
  Known limits, honest: no hour condition (night scenes are night in the words only); no pronouns per cast member
  (the writing avoids he/she); a coup without a death (seating a chosen claimant) needs a Chronicle lever the binding
  does not have - the crown's "crowned" kills the king and the Chronicle's succession picks the heir, so the claimant
  may not be the one crowned (the ending's words say the claimant is crowned: needs the PC lead's call); the war line
  needs an enemy realm (every preset tried has one); both themes: the lines are written for the fantasy theme, the
  prehistoric theme reads the same words; a fight is a bandit's body and brain.
- **2026-12-22 ~11:05 UTC:** Second scheduled run. INBOX 06:10 ET read: three orders on `claude/cloud-mq-next` (from
  `cloud-mq-frame` + `cloud-z-all` `4cdf9647`; `overhaul-integration` already in). Toolchain bootstrap on a fresh
  container. Sub-lanes started in their own worktrees: `cloud-mq-play` (two lines by keys and clicks, war with
  enlisting, siege, change of sides; wayfinding mended) and `cloud-mq-night` (hours on stages, first-hour silence).
- **2026-12-22 ~11:50 UTC:** Order 1, the lever: `OP_P_CROWN` in `chronicle/` (players.cpp `crown_check` /
  `apply_player_crown`, a 5-line guard in `sys_politics.cpp` so the realm's own succession after a killing does not
  unseat a crowned claimant; only a claim trips it). Refusals: dead, rules, player (a player's person never; a player
  sits only through a plot by standing), not_sworn, bad_realm, no_actor. The story effect `crown` and the `crowned`
  ending (kill, then crown the named claimant). **`chronicle/` changed: the PC rebuilds the DLLs.**
- **2026-12-22 ~12:20 UTC:** The lever renamed `OP_P_SEAT` (theme lint barred "crown" in core code); refusal order puts the
  claimant's own reasons first (dead, player). Bots: a seated claimant lowers legitimacy, so later crown plays met more
  ruler changes and 4 choices went unplayed; plans the world cut short are now played again (twice a plan, 12 a line):
  279/279. Prehistoric words for all seven lines merged (clans, chiefs, the long hearth, shells for coin).
- **2026-12-22 ~12:45 UTC:** `cloud-z-all` `b274da63` merged (no `chronicle/` change); night and first-hour sub-lane
  merged; the prehistoric overlay given the new hour and ask words and the four scenes whose time words changed
  (`test_story_theme_words` 12/12). Play sub-lane (two lines by keys and clicks) still running on the new tip.
- **2026-12-22 ~15:15 UTC:** `cloud-mq-next` gates on its tip (`f4b4d688`): story suites claim 13/13, hours 6/6, theme
  words 12/12, lines 13/13, engine 15/15, journey 11/11, bots 14/14; neighbours villains journey 16/16, valley life hook,
  belorgard fit green; data_tools 76/76; overhaul OK; theme_lint 0 T01; l10n 0/0; input 0; save_audit OK; fork_drift
  fresh; chronicle_ci all portable gates. The play sub-lane is walking the war line end to end: found so far that each
  rest's autosave held about a gigabyte in a long headless play (the bot turns "Autosave After Resting" off; **for the
  save/perf owner**), a townsman on the Flagon's forecourt can take the E meant for the rest, and the goal line's
  hours were not read before setting out (mended).
- **2026-12-22 ~17:05 UTC:** HANDOFF (INBOX 10:40 ET). Play sub-lane merged; after the merge of `cloud-z-all`
  `c43a2c12` (N's rest asks first) the war player's sleeps passed no time: the play lib now answers the inn's card and
  falls back on N's wait key, waiting into a meeting's hours. War re-played 7/7, past 7/7. `cloud-z-all` `fbef1350`
  merged (fixes Z's first-hour name count and a home path in PHOTOS.md). `cloud-mq-next` `06cfa3fe` READY.
- **2026-12-22 17:10 UTC:** new session started (third MQ session). First: `claude/cloud-mq-save-memory` from `claude/trial-stage3` (`4822f529`).
- **2026-12-22 ~17:50 UTC:** `claude/cloud-mq-save-memory` (WIP, from `claude/trial-stage3` `4822f529`): cause found and cured,
  suites running. Held by us, not by the allocator: `last_autosave_result` and `SaveGame._memo` each kept one whole
  decoded save. In "A Land at War" that is 490 MB each (the file is 57 MB, 47 MB of it 8,243 quests of the quest
  director): static 1291 -> 1779 -> 2766 MB after two rests and the process 2.6 -> 7.3 GB. After the cure: +5 MB in six
  rests, process 2604 -> 2815 MB. In the home valley +110 MB once became +3.4 MB.
- **2026-12-22 ~19:00 UTC:** INBOX 13:45 ET read. `claude/trial-s4b` `12539b2e` merged into `claude/cloud-mq-save-memory`
  (`774f193c`; one conflict, `core/rng.gd`: theirs, with my branch for a held value put in again). op_lint 0 open, public_lint 0. The save and load
  suites and the six rests + three loads run on the merge now; READY follows with the numbers. The launcher commit is
  proved (test_launcher 32/32, flagon door 13/13, journey tests), so all go together.

- **2026-12-23 05:20 UTC:** new session started (fourth MQ session). The autosave memory and the seven lines are taken; first now: the errand that cannot be done (00:05 ET), then the widest gaps of rows 8, 9 and 12.
- **2026-12-23 10:05 UTC:** fifth session started; joining the parts of the fourth.

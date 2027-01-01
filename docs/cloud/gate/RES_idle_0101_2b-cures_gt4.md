# Result idle_0101_2b-cures_gt4 (FINAL)
- branch: claude/cloud-gt4-2b-cures; run on cures; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 11 pass, 2 not green; SCRIPT ERROR 0

**An offer for MQ and Z: MQ's 2b (b10f8c60aa) with its three cures on it, on claude/cloud-gt4-2b-cures, 63c80351bd, two commits, nothing else changed.** Not asked for by anybody; take it, or the lines, or leave it.
1. 98bd7d43ce: MQ's own 6c2de967aa picked onto 2b (GL0: who goes his own way hears of the villages at once; in test_hamlet_board MQ's newer HO1 taken whole).
2. 63c80351bd: a death in a great story is answered once (`StoryEngine._watch`), and "matter" is a word (TW1).

**Eleven of twelve green: story_engine, story_bots (all three countries, 91 s), story_theme_words, hamlet_board, hamlet_book, free_goal, errands_walked, every_script_loads, stories_journey, quest_where, card_words.**
**test_story_play_war: the story plays to its end, one row is red both times, P8 ("the town says something of it"), and I read it as the row's luck and not the cures'.** Three voices share the town's word (stories, matters, onward), and in the week after the war only two or three of them speak at all. On the bare 2b the fourth day fell to "stories" (Edyth's cup, the single sentence the row stands on); here the play begins by going its own way (`own_way`, MQ's line in story_play_lib), its days are dealt otherwise, and that day falls to "matters": "Mind Torwald and Edyth, they're not speaking. The grain for the war." Not proven by a third way. If the town should speak of a great ending for certain in the week after, that is a wish for OneVoice; else the row may ask over more days.
FINAL

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_story_engine | - | PASS | 55 | 3.3 | 0 | - | cures |
| test_story_bots | - | PASS | 91 | 3.5 | 0 | - | cures |
| test_story_theme_words | - | PASS | 55 | 3.3 | 0 | - | cures |
| test_hamlet_board | - | PASS | 1109 | 6.1 | 0 | - | cures |
| test_hamlet_book | - | PASS | 298 | 3.6 | 0 | - | cures |
| test_free_goal | - | PASS | 487 | 6.4 | 0 | 2 | cures |
| test_every_script_loads | - | PASS | 176 | 3.5 | 0 | - | cures |
| test_errands_walked | - | PASS | 536 | 5.1 | 0 | - | cures |
| test_stories_journey | - | PASS | 271 | 5.0 | 0 | 2 | cures |
| test_quest_where | - | PASS | 158 | 4.5 | 0 | - | cures |
| test_card_words | - | PASS | 52 | 3.5 | 0 | - | cures |
| test_story_play_war | - | RED (exit 1) | 1324 | 5.5 | 0 | - | cures |
| test_story_play_war (again) | - | RED (exit 1) | 1305 | 5.5 | 0 | - | cures |

test_story_play_war, the failing lines:
```
FAIL P8 the town says something of it  [[]]
```

test_story_play_war (again), the failing lines:
```
FAIL P8 the town says something of it  [[]]
```

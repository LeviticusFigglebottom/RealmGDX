# Result 1231_192004_people-menu2-p4_gt6 (part, 6 to come, by GT6)
- branch: claude/prod-people-p4-menu @ 2acc5f7c; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 2 red, 6 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 3

1 name(s) not on the branch, not run.

taken by GT6: suites test_talk_menu, test_talk_scenes, test_talk_named, test_martas_room, 19:21 UTC. **What is not named here is free.**

test_talk_named and test_talk_scenes run on the newer 5ac03a81 (1231_192558_people-named2-p4); test_martas_room goes there too.

**test_talk_menu on 2acc5f7c: all 23 checks green** (443 s; 116 talks, 1043 pages).
The "18 rows at most" in its summary is the planted page with the rule switched off; no real page passed six (MU1). The count leaves the planted page in, which reads worse than it is.

**taken by GT6 besides, 21:11 UTC, on 601c9d04, the last commit the lane asked for (the branch is at d5184c24, WIP; the first rows are on 2acc5f7c):** test_save_roundtrip, test_ws3_dialogue_s09, test_z_e_rule, test_inn_town, test_n_known_e2e, test_n_rv_words_e2e. test_ws3_dialogue_s09 and test_z_e_rule ran there; the four others had not begun and run on the newer 6b2a4c5a (1231_212019). **taken by GT6 besides, 22:16 UTC, on 6b2a4c5a:** test_fallen_ruler_told, test_town_voices_live, test_sk_teachers_live, test_sk_schools_live, test_w_saved_for_live. **Still free of this request:** n_family_e2e, n_country_family_e2e, n_weave_e2e, camp_days_e2e, we_house_e2e, errands_walked, pack_errands_e2e, we_poaching_e2e, we_horse_e2e (written without test_, so that free lists still show them).

**There is no test_save_roundtrip on 6b2a4c5a**, so nothing was run for that name. The suites about saves that are there: test_save_behind_play.gd test_save_long_war.gd test_save_memory.gd test_save_released_formats.gd test_save_scale_recovery_and_migration.gd test_saved_for.gd.

**test_inn_town on 6b2a4c5a: 7 of 8, the old red and no other.** IT2 has the same three values ([[], false, true]) as on 86ae5988 and fed5ee5c (RES of 29 December): no foreign name is said; what misses is the middle one, a word none of the regulars says. Not this branch's.

**test_n_known_e2e on 6b2a4c5a: 3 of 7, four red; it passed whole on e7710a3f (30 December).** All four come from TalkMenu's rule "a greeting and one thing more" (`_first_words`, `said_first.rank` in data/dialogue/talk_menu.json). Two of them are a loss, two are the test's:
- **KN4, a loss: he nearly drowned, Osric Wade had him out, and of five neighbours asked the same day nobody has a word about it.** They speak of a ditch, the watch, the slate, a cousin, an errand.
- **KN3, mostly a loss: a house of the village burns, and one of the three counted speaks of it.** (Two more do say something of it, a curfew "for the fire" and "Fire in town", but as `news`, which the row does not count.) Others the same hour offer the feast's thanks or the witch's paper.
  What the neighbours say of the day comes as `place` ("I was on the roof with a wet sack"), rank 70, behind `news` (32), `deed` (9) and all else; and `place` is among the `everyday` kinds, which are not kept for the next talk, so it is lost and not only later. A rank of its own for what befell him or a house today, before `news`, would bring both back.
- KN1, KN2 after F5 and F9: whoever has greeted him that day does not greet him again but tells news. That is the new rule's intent, and nobody takes him for a stranger; the rows ask for a second greeting and should ask only that.
The kinds and ranks are read in the code and in the suite's SAYS lines (whole in no RES; on request).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_talk_menu | 2acc5f7c | pass | 443 | 5.7 | 0 |
| test_martas_room | 5ac03a81 | pass | 167 | 6.2 | 0 |
| test_save_roundtrip | 6b2a4c5a | **NOT RUN** | 0 |  | 0 |
| test_ws3_dialogue_s09 | 601c9d04 | pass | 46 | 3.3 | 0 |
| test_z_e_rule | 601c9d04 | pass | 345 | 5.2 | 0 |
| test_inn_town | 6b2a4c5a | **FAIL** rc=1 | 175 | 6.0 | 0 |
| test_n_known_e2e | 6b2a4c5a | **FAIL** rc=1 | 437 | 5.6 | 0 |

**test_save_roundtrip** @ 6b2a4c5a (rc=-2, 0 s)
```
no such suite on this commit
```

**test_inn_town** @ 6b2a4c5a (rc=1, 175 s)
```
CHECK FAIL IT2 no other town and no other lord [[], false, true, "New in town? Then you\'ve not been told what anything costs. Come here first. / Bloody hell, I\'ll save you asking. A chief who loses a fight isn\'t chief. It keeps them honest. / ...Seven. Always seven. / I\'m an innkeeper. / I\'m just ordinary. Painfully ordinary. / I get up earlier than I need to. That\'s how badly I want a cellar that stays dry. / We follow Yvain of Rosemar. There\'s no paper about it. / Long live Yvain of Rosemar! Free ale on their name day. Gods, I love them. / They look twice at anyone who mutters. Don\'t
CHECK ok   IT7 0 SCRIPT ERROR []
TEST inn_town FAIL (8 checks, 1 failed)
```

**test_n_known_e2e** @ 6b2a4c5a (rc=1, 437 s)
```
  [FAIL] KN4 :: of 5 neighbours asked the same day 0 have heard, no two in the same words -- []
  [FAIL] KN1 :: nor after F5 and F9 -- [["news", "They say the Unhallowed Gall of Belabrook is a blight heart, a hold, and a fair fight for one who knows a blade. Old hands take a mace or a hammer there: what walks below breaks sooner than it bleeds."]]
  [FAIL] KN2 :: after F5 and F9 the same one knows him -- [["news", "They say the Unhallowed Gall of Belabrook is a blight heart, a hold, and a fair fight for one who knows a blade. Old hands take a mace or a hammer there: what walks below breaks sooner than it bleeds."]]
  [FAIL] KN3 :: a house of Beloias burns, and the same day most of the 3 asked who have no trouble of their own speak of it, each in other words -- ["I was on the roof with a wet sack. Me! Thrandkel saw it, you can ask."]
```

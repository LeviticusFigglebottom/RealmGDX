# Result 1231_202827_interface-trade-p4_gt3 (FINAL, 23:40 UTC, by GT3)
- branch: claude/prod-interface-p4 @ cce2f2115; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_talk_menu does not exist on fd14ed76d5** (no such file in the tree; it is of claude/prod-people-p4-menu, where it is asked for and answered). Not run, nothing to wait for.

**test_every_script_loads, test_item_loop and test_ws3_valley_talk_live on fd14ed76d5; test_sk_finesse, test_sk_might, test_sk_magic_tutor, test_orientation_live and test_z_first_hour on the newer 2aac040f03.** test_task_card_live and test_items_valley_live: RES_1231_213120_interface-trade2-p4_gt3.

**test_sk_finesse FIN4 is the old red, and the test's:** the same words on the last build 86ae59887d. valley_mounts.gd adds a second sentence to the toast ("Maud's lads at Harrow's Stable fetch strays ..."), and the row asks for the first alone.
**What runs from 22:25 UTC on runs on 8d2411221, the branch's newest commit (three merges of prod-pointer later); what stands here with an earlier time ran on 2aac040f0.**
**test_z_first_hour: superseded by 1231_231225_interface-notices1-p4 (b19345b26), where GT3 runs it. The other three run on b19345b26 too.**

**Given back 23:41 UTC, free for whoever has room: test_sk_might, test_sk_magic_tutor, test_orientation_live** (on 078869488, claude/prod-interface-build). GT3 has nothing more of this list.

3 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_ws3_valley_talk_live

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | PASS | 117 | 3.1 | 1 |
| test_item_loop | PASS | 39 | 3.3 | 2 |
| test_sk_finesse | **red** | 400 | 5.3 | 2 |
| test_ws3_valley_talk_live | PASS | 100 | 4.5 | 1 |

test_sk_finesse:
```
FAIL FIN4 planted fault (no riding perk): from 233 m the whistle is not heard; ridden, she ran at x1.00  [mode idle toast 'Bramble is too far away to hear you. Maud's lads at Harrow's Stable fetch strays, and so does any town's ostler.']
```

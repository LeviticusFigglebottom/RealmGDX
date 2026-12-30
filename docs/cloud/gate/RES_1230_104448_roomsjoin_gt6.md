# Result 1230_104448_roomsjoin_gt6 (complete, by GT6)
- branch: claude/cloud-qa-try29 @ 297a483d; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 4 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_hall_pages_by_keys, 10:48 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_hall_pages_by_keys | 297a483d | **FAIL** rc=2 | 62 | 4.9 | 0 |
| test_hall_pages_by_keys (the_join_it_stands_on) | 297a483d | **FAIL** rc=2 | 62 | 5.2 | 0 |
| test_hall_pages_by_keys (again) | 297a483d | **FAIL** rc=2 | 64 | 4.9 | 0 |
| test_hall_pages_by_keys (before_the_merge) | e1b2c2ef | pass | 72 | 4.9 | 0 |
| test_hall_pages_by_keys (the_merge_eab70464) | eab70464 | **FAIL** rc=2 | 66 | 4.8 | 0 |

**test_hall_pages_by_keys** @ 297a483d (rc=2, 62 s)
```
  [FAIL] [HP2] inn_bounty_post, keys: down one, taken, and the page keeps the focus  [0 -> 1, took [], open true]
  [FAIL] [HP3] inn_bounty_post, pad: down one, taken, and the page keeps the focus  [0 -> 1, took [], open true]
```

**test_hall_pages_by_keys (the_join_it_stands_on)** @ 297a483d (rc=2, 62 s)
```
  [FAIL] [HP2] inn_bounty_post, keys: down one, taken, and the page keeps the focus  [0 -> 1, took [], open true]
  [FAIL] [HP3] inn_bounty_post, pad: down one, taken, and the page keeps the focus  [0 -> 1, took [], open true]
```

**test_hall_pages_by_keys (again)** @ 297a483d (rc=2, 64 s)
```
  [FAIL] [HP2] inn_bounty_post, keys: down one, taken, and the page keeps the focus  [0 -> 1, took [], open true]
  [FAIL] [HP3] inn_bounty_post, pad: down one, taken, and the page keeps the focus  [0 -> 1, took [], open true]
```

**test_hall_pages_by_keys (the_merge_eab70464)** @ eab70464 (rc=2, 66 s)
```
  [FAIL] [HP2] inn_bounty_post, keys: down one, taken, and the page keeps the focus  [0 -> 1, took [], open true]
  [FAIL] [HP3] inn_bounty_post, pad: down one, taken, and the page keeps the focus  [0 -> 1, took [], open true]
```

# Result 1231_222505_creatures-p4_gt3 (FINAL, 22:29 UTC, by GT3)
- branch: claude/prod-creatures-ledge-p4 @ 6d8e9d5e8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Every FAIL MEASURE LEDGE line, uncut: no dragon_roost comes without its stones, so nowhere does she sleep on the ledge.**

```
FAIL MEASURE LEDGE fits true tier 3: { &"roost": 60, &"ledge": 0, &"other": 0, &"body": 60 } why {  }
FAIL MEASURE LEDGE fits true tier 4: { &"roost": 60, &"ledge": 0, &"other": 0, &"body": 60 } why {  }
FAIL MEASURE LEDGE fits true tier 5: { &"roost": 60, &"ledge": 0, &"other": 0, &"body": 60 } why {  }
FAIL MEASURE LEDGE fits false tier 3: { &"roost": 0, &"ledge": 0, &"other": 12, &"body": 0 } why {  }
FAIL MEASURE LEDGE fits false tier 4: { &"roost": 0, &"ledge": 0, &"other": 12, &"body": 0 } why {  }
FAIL MEASURE LEDGE fits false tier 5: { &"roost": 0, &"ledge": 0, &"other": 12, &"body": 0 } why {  }
SUMMARY 1 passed, 0 failed
```

1 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_probe_ledge | PASS | 104 | 3.2 | 3 |

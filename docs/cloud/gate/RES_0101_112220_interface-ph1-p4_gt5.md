# Result 0101_112220_interface-ph1-p4_gt5 (FINAL, 11:59 UTC, by GT5; 1 of 1)
- taken by GT5, 2027-01-01 11:29 UTC
- branch: claude/prod-interface-p4 @ 7e28e209; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_awareness_eye | **red** (exit 1) | 221 | 4.7 | 0 | 0 |

### test_awareness_eye: failing lines
```
  [FAIL] [AE8] in its own place at the smallest and largest text  [["1.75: [P: (652.0, 656.0), S: (296.0, 34.0)] in [P: (504.0, 658.0), S: (592.0, 36.0)], a notice stands: false \'The eye shows whether you are seen. Shut: by nobody.\'"]]
```

## Notes
- AE8 alone, with the cause the others have measured: at text 1.75 the eye's box begins at 656.0 and its place at 658.0 (1.5 px allowed). **Cured on dbca9ed3** (0101_114535: whole suite green). Nothing to do.

# Result 0101_101855_people-p5-e_gt5 (FINAL, 11:39 UTC, by GT5; 2 of 2)
- taken by GT5, 2027-01-01 11:20 UTC
- branch: claude/prod-people-p5 @ 9a647eef; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_sk_teachers_live | PASS | 569 | 5.6 | 0 | 1 |
| test_own_past | **red** (exit 9) | 1004 | 5.3 | 0 | 0 |

### test_own_past: failing lines
```
  [FAIL] OP6 his wife or husband does not greet him with it: their usual page, and the matter a row of it; planted: it takes the page -- [true, "past_slate", false, true]
  [FAIL] OP6 with the line let go they speak of it first -- ["", "Twice in one day. Not from here, are you? Big as it is, the Empire of Caeliabrook has never sent us a mason. The bridge we mended ourselves, stranger."]
  [FAIL] OP6 his wife or husband does not greet him with it: their usual page, and the matter a row of it; planted: it takes the page -- [true, "past_kin", false, true]
  [FAIL] OP6 with the line let go they speak of it first -- ["", "Twice in one day. Set your pack down a moment. Foxes, and one very bad-tempered swan."]
  [FAIL] OP6 his wife or husband does not greet him with it: their usual page, and the matter a row of it; planted: it takes the page -- [true, "past_teacher", false, true]
  [FAIL] OP6 with the line let go they speak of it first -- ["", "Would you carry a word to Matron Edyth for me?"]
  [FAIL] OP6 his wife or husband does not greet him with it: their usual page, and the matter a row of it; planted: it takes the page -- [true, "past_rival", false, true]
  [FAIL] OP6 his wife or husband does not greet him with it: their usual page, and the matter a row of it; planted: it takes the page -- [true, "past_compass", false, true]
  [FAIL] OP6 with the line let go they speak of it first -- ["", "What is it now? Before you hear it wrong. Belorgard is a small name in a big realm. Mostly we like it that way. There. I\'d charge for that in the next town, traveller."]
== own past: 9 FAILED ==
```

## Notes
- test_own_past: nine OP6 rows red on 9a647eef, **already settled: green on the next commit fd055124** (GT4, 0101_101940, which asked for it in place of this one), where two lines of the test were mended. Nothing to do. test_sk_teachers_live is green.

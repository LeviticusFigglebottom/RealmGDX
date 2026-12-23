# Result 1223_024951_weapons-breath2 (final)
- branch: claude/fix-defeat-breath @ 2b05e7f9; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 1 pass, 0 red; SCRIPT ERROR 0; leaks at exit: 122 objects in 1 runs (122 a world is SoundBank.warm(), in trial-s4b since f24d5a31: RES_1222_193734_lead.md)

Beside it: two other runs. Only the test file differs from 2fbc6d7b (checked); whole output:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [PASS] [BR0] in the barrow, before a goblin
  [PASS] [BR1] he is up with 6.0 s of breath, told 'You get back on your feet. They give you a breath: step away, bind your wounds.'
  [PASS] [BR2] health 100 to 100, it stood 2.1 m off at the nearest while he stood, 2.1 while he walked 7.0 m away, still minding him
  [PASS] [BR3] after it he goes down a second time and gets up
  [PASS] [BR4] 5.7 s left behind his guard, 0.0 after his own blow
  [PASS] [BR5] planted: without the breath he is hurt within its six seconds
  [PASS] [BR6] a bout lost: 1.0 s, health 100, 'You get up, bruised and whole, and catch your breath.'
  [PASS] [BR8] nobody after him: 'You get back on your feet.'
  [PASS] [BR7] in the open: down true, health 100 to 100, 0 ticks of a blow begun
VALLEY_BREATH_SUMMARY: passed=9 failed=0
WARNING: 122 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| test_valley_breath | PASS | 114 | 2.7 |  |

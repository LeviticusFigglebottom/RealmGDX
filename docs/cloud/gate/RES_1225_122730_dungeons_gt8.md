# Result 1225_122730_dungeons_gt8 (final, 16:59 UTC, by GT8)
- branch: claude/prod-places@9c8ba4b5; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| byhand_pure | PASS | 0 | 647 | 0 | 0 |
| byhand_s1_ | **FAIL** | 1 | 1148 | 0 | 0 |

**byhand_pure** (rc=0, 647 s)
```
PASS lines: 23
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 23/23 PASS, 0 FAIL
```

**byhand_s1_** (rc=1, 1148 s)
```
PASS lines: 32
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
    ended stuck; refused: L3 reward:2 (the_mechanism_holds_it) from L3R01
      refused: L4 key:lock0 (the_mechanism_holds_it) from L4R01
      not seen: L5 L5R01 (boss)
      lock lock0 kind=key open=false key=true
      levels seen [0, 1, 2, 3, 4, 5]; reached points ["reward:1", "secret:sec1", "set_piece:L0R03", "trap:trap0"]
      at level 0: grid rooms ["L0R01", "L0R00", "L0R02", "L0R03", "L0R04"]; peeked []; reached links ["K00", "K01", "K06"]; links ["K00->{  }", "K01->{ &\"level\": 1, &\"room\": \"L1R00\", &\"link\": \"K01\" }", "K06->{  }"]
      plan links ["K00:-1->0 surface", "K01:0->1 spiral", "K02:1->2 spiral", "K03:2->3 spiral", "K04:3->4 spiral", "K05:4->5 spiral", "K06:5->0 rope"]
  [FAIL] PH6 s1_site_12 spire: 3 puzzles, 14 rooms, 7 min -- ["lock lock0", "never in L5R01"] [] (43962 ms)
SUMMARY: 32/33 PASS, 1 FAIL
```

**Taken by GT8, 12:31 UTC: test_site_puzzles_by_hand (byhand_pure); its other parts run on f35150f8 under 1225_103351.** What is not named here is not mine.

**byhand_pure 23/23 green: PH1 has no refused plate any more.** The one red left of the by-hand parts is s1_site_12 spire (lock0, L5R01 never seen), seen on f35150f8 by GT3 and GT8.

**s1_ runs again here (it was red on f35150f8), and s2_ and s5_, not yet run there, run here instead.**

**s1_ on 9c8ba4b5: 32/33; s1_site_12 spire is still not to be played through** (lock0 never opens, L5R01 never seen), as on f35150f8. The plate is mended, this one is not.

**s2_ and s5_ are not run on 9c8ba4b5:** 1225_165552 asks the same of the owner's version 8858bd92, and that goes first.


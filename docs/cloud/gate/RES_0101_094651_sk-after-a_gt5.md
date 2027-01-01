# Result 0101_094651_sk-after-a_gt5 (partial, 10:49 UTC, by GT5; 2 of 4)
- taken by GT5, 2027-01-01 09:53 UTC
- branch: claude/cloud-sk-after @ 64174805; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_own_life | PASS | 267 | 4.8 | 0 | 1 |
| test_sk_ways | **red** (exit 2) | 434 | 5.7 | 0 | 1 |

Still to come: test_life_home_country, test_n_family_e2e

### test_sk_ways: failing lines
```
  [FAIL] WY12 with Dain at the war the box is Marta's to offer -- ["I\'ve been trying to remember your name all morning. Don\'t tell me. ... No, tell me. You have an honest face. Can you ask a man for money without starting a fight?", ["scene:keep:past", "scene:keep:wilkin_asked", "scene:keep:ways_marta", "matters:claim", "matters:about", "errand:ask", "topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:ruler", "topic:prices", "topic:reasons", "topic:town", "flagon:room", "family:court", "raised:ask", "attitude:charm", "attitude:bribe", "attitude:threaten", "stories:ask", "rumours:map", "rumours:tales", "rumours:other_side", "teach:charm", "farewell"], "", "", 0, "", ["call", false], "You have an honest face. Can you ask a man for money without starting a fight?"]
  [FAIL] WY9 nobody is sent to the dead -- ["scene:keep:past", "scene:keep:wilkin_asked", "scene:keep:ways_marta", "matters:claim", "matters:about", "errand:ask", "topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:ruler", "topic:prices", "topic:reasons", "topic:town", "flagon:room", "family:court", "raised:ask", "attitude:charm", "attitude:bribe", "attitude:threaten", "stories:ask", "rumours:map", "rumours:tales", "rumours:other_side", "teach:charm", "farewell"]
TEST sk_ways FAIL: 17 of 19
```

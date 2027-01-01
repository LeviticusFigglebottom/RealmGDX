# Result 0101_013208_t-player-keys-p4_gt4 (part, 02:30 UTC, 7 to come)
- branch: claude/cloud-t-as-player-p4; run on 3260f088; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 2 pass, 1 not green; SCRIPT ERROR 0

taken by GT4 again, 02:26 UTC, on eb1142ca: test_z_one_on_the_way, test_z_audit2, test_z_leftovers, test_input_prompt_words, test_leaving_asks.

From 02:25 UTC on the newer eb1142ca (the bed at the bar's end): test_z_one_teacher. The last column says the commit.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_keys_come_back | - | PASS | 315 | 5.8 | 0 | - | 3260f088 |
| test_z_e_rule | - | PASS | 506 | 5.2 | 0 | - | 3260f088 |
| test_no_template_words | - | RED (exit 1) | 363 | 4.7 | 0 | - | 3260f088 |

test_no_template_words, the failing lines:
```
FAIL TW2 the door leads into the Flagon  
```

To come: test_map_stall, test_z_one_teacher, test_z_one_on_the_way, test_z_audit2, test_z_leftovers, test_input_prompt_words, test_leaving_asks

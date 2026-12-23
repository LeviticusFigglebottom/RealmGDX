# Result 1223_055714_perf-u1base (final, 05:58 UTC, by GT5; 1 of 1)
- branch: claude/cloud-qa-pt2 @ 2d92b4e3; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 3 other jobs beside; SCRIPT ERROR 0

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_m2_ux_and_knobs | **red** (exit 1) | 224 | 4.7 | 0 | 0 |

test_m2_ux_and_knobs:
```
  [FAIL] U1 negative control: old close camera offset fails comfortable two-shot distance & head-size gates old_close d_marta=0.62 m ok=false marta_head=18.0%
M2 UX AND KNOBS FAIL 19/20
```

## Notes
- This is the run of 2d92b4e3 that GT5 made at 05:53 UTC for 1223_045829_perf-prompt, before this request came; not repeated.
- Same single red line as on claude/prod-perf-prompt f721f6dd (18.0 % there too, 17.9 % in a second run): **the base has it, the perf-prompt branch did not bring it.** The control asks for a head of more than 20 % of the frame (`TWO_SHOT_SPEAKER_HEAD_FRAC`, inn_evening.gd:2829); the old close camera now gives 18 %.
- Every other line has the same verdict on both (19 pass).

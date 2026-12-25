# Result 1225_101536_motion-join9c_gt4 (final)
- branch: claude/prod-motion-ride; run on 43c53166; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 0 pass, 0 not green; SCRIPT ERROR 0

**The ride brings no lint red of its own.** Only the gates that were asked for were run, not the whole of data_tools:

| gate | 43c531661, with the ride | c667554d1, batch 9's tip |
|---|---|---|
| theme_lint check | green, 12665 findings, as the baseline | green, the same |
| theme_lint branches | green | green |
| theme_lint's own tests | 25 of 25 | 25 of 25 |
| mod_lint fixture, `gen_expected.py --check` | up to date | up to date |
| mod_lint's own tests | 194 of 195 | the same row red (only that row was asked there) |

The red row: `test_spec_covers_every_open_data_file`, themes/fantasy/hamlets/matters.json has no registry in mod_lint's spec. Batch 9's, for MQ or Z.


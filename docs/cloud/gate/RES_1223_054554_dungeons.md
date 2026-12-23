# Result 1223_054554_dungeons (part, 12 to come, by GT6)
- branch: claude/prod-wide-bodies @ c9b28ceb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly unless said
- **0 pass, 0 red, 12 to come**; SCRIPT ERROR lines: 0; leaks at exit: none

In one piece on c9b28ceb `--seeds=2` was not done after 1500 s (it had reached dragon_roost/s2/L2; the same test took under 22 minutes on 5eed965a), and the two plants were stopped at 1100 s. **It has become much slower.** So each of the three runs now goes in four parts, by kinds; together they cover all 25.


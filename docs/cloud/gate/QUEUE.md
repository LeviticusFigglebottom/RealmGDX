# Who runs what (lead, 23 December, 02:10 ET; replaces every older split)

| Runner | Lanes (the word after the time in the request's name) |
|---|---|
| GT4 | lead*, guard, venom, standstill, spider*, hit*, crowns, aldric, weapons* |
| GT3 | motion*, creatures*, worldgen* |
| GT5 | nature*, look*, perf* |
| GT6 | people* |
| GT7 (new) | z*, one*, and every request on `claude/one`, its feeder, `claude/pc-one-*` or a `claude/cloud-*` branch |
| GT8 (new) | dungeons* (what GT6 has begun stays there) |

1. `lead*` on `claude/trial-s4b` first, everywhere: if GT4 has more than four of its suites waiting, the others take rows from the bottom and write "takes rows N to M" in the RES file first.
2. A request is taken by pushing its `RES_` file with "taken by GTn, time". Whoever pushes first has it; if the push is refused, pull and look again.
3. Own group empty: take the oldest open request of any other group.
4. Newest commit of a branch only; older ones get one line, "superseded".
5. Push each suite's verdict as it ends, not at the end of the request.

Waiting at 00:25 ET: 021443_worldgen, 035112_worldgen (GT3); 035826_dungeons, 045734_dungeons, 024748_lead-one, 051559_people (GT6); 045819_perf-gpu, 045829_perf-prompt, 050041_perf-kt9, 050238_nature (GT5); 045455_crowns, 045734_aldric, 050112_hit4 (GT4, after lead and venom). What a runner already has in work stays with it.

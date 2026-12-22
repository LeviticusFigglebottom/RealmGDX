# World loads on claude/trial-s4b b0ed0215 (INBOX_GT3 14:55 ET; 20:29 UTC, by GT3)
- **0 of 40 loads stood still or failed**; SCRIPT ERROR 0
- how: Godot 4.8-beta5 Linux headless (no GPU, dummy renderer), a fresh process and a fresh XDG_DATA_HOME each, one after the other, one other job beside. The real launcher: title, then `MainMenu.launch_new_world()` with its defaults (seed 1 every time), then until the valley's `_ready_done`, the test release_flow_probe.gd uses. The seconds run from the call to there.

| country | runs | loaded | least / middle / most s | every load, s |
|---|---|---|---|---|
| off | 20 of 20 | 20 | 26.7 / 27.7 / 30.3 | 30.3 28.7 28.7 27.0 27.8 28.0 29.1 26.7 27.8 27.2 27.1 27.7 27.1 27.5 27.1 26.7 26.7 26.8 29.8 30.3 |
| on (REALM_REGION=1) | 20 of 20 | 20 | 30.1 / 40.6 / 62.1 | 40.5 35.3 42.7 37.1 37.7 43.1 42.0 40.6 30.1 35.1 35.7 38.8 43.6 38.7 62.1 41.1 41.8 44.5 45.6 39.3 |

- What this cannot see: the dummy renderer makes no shader or pipeline, so a stall between a worker that asks the RenderingServer for one and the main thread would not show itself here.
- One load with the country on took 62.1 s and its whole process 106 s instead of about 72: the box was slow just then, start and end included; it did not stand. During one or two of the loads with the country on a project import ran as a second job beside.
- Every load leaves `122 ObjectDB instances were leaked at exit`, country on or off: GT4's finding in RES_1222_193734_lead.md, 40 of 40 times.
- So 0 of 20 with the country on. A stall as frequent as one in ten would have stayed hidden in 20 runs with a chance of about 12 %. If the PC meets it again, stacks from there are worth more than further loads here.

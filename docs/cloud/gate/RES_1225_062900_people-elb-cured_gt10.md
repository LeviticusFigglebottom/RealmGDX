# Result 1225_062900_people-elb-cured_gt10 (a word beside GT6's rows, by GT10)

GT6 has this request. test_elbows is red there with -inf on everybody because the test's lists stay empty: `(out[...] as PackedVector3Array).append(...)` fills a copy (tried by itself: 0 corners with the cast, 2 without). The repaired copy ran on 68d040db here; its whole rows are in RES_1225_062927_people-elb-1224_gt10.md.

**The cure of 68d040db holds: with the test repaired the sleeve goes into the forearm on 60 of 60 people, by 3.0 cm at least (forgefolk f elder smith), and by 3.7 cm on the 8 drawn by the script.** The rows of the repaired copy (one change: `out[on[i * 4]].append(v[i])` in `_ends`):
- EL1 green, EL2 green, both ways of drawing.
- EL3, the coarser mesh: green by script; red by the native bones at **-0.000 m** (hedgefolk m child commoner, standing, r): there sleeve and forearm just touch, no air to speak of. The row asks for 0.0 or more.
- EL4, the planted rows, do not bite on everybody: with the forearm 9 cm lower somebody still has 3.2 cm of sleeve in it (3.3 by script), and with the sleeve cut 9 cm above the joint somebody has 1.1 cm (by script that one bites). So on some people sleeve and forearm lie over each other by more than 9 cm; the plant has to be longer, or be asked of the least one and not of everybody.

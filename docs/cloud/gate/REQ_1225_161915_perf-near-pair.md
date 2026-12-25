# Request 1225_161915_perf-near-pair
- lane: perf-near-pair
- branch: claude/cloud-z-batch9 and claude/prod-perf-near
- commit: 8858bd9226 (base), 7c43889a09 (near)
- suites: none, only the note
- note: after perf-orphans and perf-load2. test_key_as_told_country on BOTH commits, base first, on the same runner with the same load beside. Its row KC2 counts the spots where the HUD is empty: 50 on an earlier batch 9 (GT4), 35 on my branch (GT9). Is that my branch or the runner? Please write every line of the test's rows ([OK] and [FAIL]) for both, under its own heading.

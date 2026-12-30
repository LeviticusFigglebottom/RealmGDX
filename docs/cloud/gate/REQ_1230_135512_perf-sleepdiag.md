# Request 1230_135512_perf-sleepdiag
- lane: perf-sleepdiag
- branch: claude/prod-perf-wakediag-8
- commit: 1049a830256da4f94a666adb9f42c47dfcc4410b
- suites: test_sleep_diag
- note: A diagnosis, no verdict; for GT5 if it can, since SF1 of test_sleep_frame is red there and not on the PC. Three runs with an environment set: PAIR=ba SLOW=0,0 ; PAIR=bb SLOW=0,0 ; PAIR=ba SLOW=0,120 . For each paste ALL lines that hold SLEEPDIAG, whole.

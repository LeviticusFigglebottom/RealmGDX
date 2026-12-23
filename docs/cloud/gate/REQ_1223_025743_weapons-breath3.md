# Request 1223_025743_weapons-breath3
- lane: weapons-breath3
- branch: claude/pt-barrow-careful
- commit: f16546078bb2521a9f2ae8e6cac811858b5eb1e1
- suites: none, see notes

For GT4, in place of what is left of 022205 part B (please stop those runs: my driver stood nine seconds after every fall and slept through the whole breath, so they measure nothing).
Driver `game/tests/qa/pt2` of THIS commit, copied over (with) 2b05e7f935a0704861ab31391efcb0e624225ec5 and (without) a62d002eb4c4ecdede106f9c1f3b2c5c01c37322, nothing else changed; up to 900 s a run, two or three at a time:
1. `arm=staff bandages=4 still=1`: two with, two without.
2. `arm=staff bandages=4`: two with, two without.
Per run one line (downs, by whom, alive at the end, seconds below) and the CAREFUL line whole (new in it: `after`, one entry per fall). If a run is stopped at 900 s: the number of downs up to then and at 300 s.

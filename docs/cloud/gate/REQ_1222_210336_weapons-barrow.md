# Request 1222_210336_weapons-barrow
- lane: weapons-barrow
- branch: claude/fix-playtest2-fights
- commit: fb787b794fbb348f66d59b075278f904acc54cc8
- suites: 

## For the runner: only a measurement, no suites
A guarding beginner in the barrow, with the new guard and the new spiders together. In a scratch clone only (push nothing of it): check out `claude/fix-playtest2-fights` at fb787b794fbb348f66d59b075278f904acc54cc8 and merge `abf0a0a5d2fae22444ab320d29c18a855c81559e` (claude/prod-dungeon-ends; it merges without conflict). Take the driver with `git checkout origin/claude/cloud-qa-pt2 -- game/tests/qa/pt2`.
Three trees, real time, one at a time beside nothing heavy: (A) b0ed02156, (B) fb787b794 alone, (C) the merge.
On each run `godot --headless --path game --script res://tests/qa/pt2/pt_barrow.gd -- style=guard` three times, and once with `style=mash`.
For every run give the DUELS block, "downs", and for the FIRST room: how many spiders there were, health when he entered it and health when the last of them was dead. A barrow has one spider or two; if this one has only one, say so plainly and name how the driver chooses the place, do not call it the case of two.

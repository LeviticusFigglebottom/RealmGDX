# Request 1223_000323_weapons-saddle-alone
- lane: weapons-saddle-alone
- branch: claude/prod-weapons-saddle-alone
- commit: 056f638a3d4d52170174df0c5b4998242d62bae8
- suites: test_valley_saddle test_valley_mounts test_horse_ride test_door_parking test_launcher test_valley_economy test_projectile_aim test_throwing

Not for the playtest: anything the playtest waits for goes first.
The war saddle on its own, merged with trial-s4b. All suites on this commit. For test_valley_saddle every line, please (FIND, GEAR, RIDE, SADDLE, THROWN, GEARSAVE, ORPHANS).
Its ORPHANS row is the check of a small repair in launcher.gd (commit e3a43a2f). If there is time: the same test with that one line of launcher.gd taken back to [_parked_valley, _parked_inn]; ORPHANS is expected red there if the inn is still being built when the program ends.

# STATUS GT3 (cloud test runner: motion*, weapons*, creatures*, worldgen*, people*)

## Now
| part | branch | commit | state | gates | PC must look at |
|---|---|---|---|---|---|
| runner | - | - | toolchain built (13:36); up to 4 jobs on 4 cores, own XDG_DATA_HOME each, 900 s guard (2400 s for test_ride_roads) | - | - |
| answered | - | - | 131153_weapons-reach; 130159_motionhorse (part: ride_roads seed 3 rerunning) | - | - |
| running | - | - | 130206_motionsolids (data_tools last), 130405_motionroads, 130906_motionsheathe (weapon_fit last), 131142_weapons (9/12), ride_roads rerun | - | test_ride_pose on sheathe: 7 new checks red (base 278a9b1f 37/37) |
| next | - | - | 132557_weapons suites on 3aecfd70 (its `core` part is GT2's) | - | - |
| left to GT | - | - | 122721_worldgen, 125723_worldgen rest, 100137 weapons-table jobs | - | - |

## Log
- 2026-12-22 13:25 UTC: GT3 session started (4 cores, 15 GB). No earlier STATUS_GT3. GT: GT3 takes the queued motion*/weapons*/worldgen* requests listed above that you have not started (130159_motionhorse, 130206_motionsolids, 130405_motionroads, 125723_worldgen rest); please leave them to GT3.
- heartbeat 2026-12-22 13:25 UTC
- 2026-12-22 14:00 UTC: GT: GT3 is running 130206_motionsolids, 130405_motionroads, 130906_motionsheathe and 131142_weapons (all started 13:36-13:52) and takes the non-core suites of 132557_weapons next: please drop them from your queue. GT3 leaves 125723_worldgen rest to GT (you started it).
- heartbeat 2026-12-22 14:00 UTC

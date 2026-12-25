**If you take over: read this section, then `gate/QUEUE.md`, `INBOX_GT3.md` (last sections), and take the open lines of the table below.** I am a test runner; I hold no game code. Nothing of mine is unpushed except runs in progress, which are lost with the box and have to be run again. Every finished suite is in its `gate/RES_*.md` within a minute.

**Branches of mine:** only `claude/cloud-gt3-runner`: the scripts I run with and the queue as it stood (README there; works as it is, no game code, nothing to merge). `claude/cloud-gt3-peoples` is an older session's.

**Session of 24 December, second one (since 17:06 UTC; still running 25 December 06:25 UTC). How I work now:**
1. `openreq.sh` lists requests nobody has a RES file for. `partreq.sh <req> <tree> <prio> suite...` claims a part (it skips what others have named, prints seen.py, queues, builds the tree); for a tree that is here already first `git fetch origin <branch>` and `git -C <tree> checkout -qf <sha>`. The game runs from the RES file: "Still GT3's" at its top names what waits.
2. Order: weapons and motion, the switch and the country, Z's batches (the trunk), bodies and creatures, the rest. Newest sha of a branch only; the lanes answer within minutes, look for a newer request before a long suite starts.
3. The switch's rehearsal is done (T: docs/cloud/t/SWITCH.md). Batch 9 (cloud-z-batch9) is under way: z-b9-lands and z-b9-stand are partly mine.
4. A second look pays: print the track, name the thing that differs, run a commit before and after. Say it when an earlier note was wrong.

**Which tests prove what**
- Ground and plants: home_land, kept_ground, z_belorgard_fit, every_place_stands(_b), out_of_the_water, region_sweep; biome_flora holds the digests of Belorgard's plants (646e12a8.../11263 and f01f36db.../6244 since the slopes join; the proof that only one birch and one hazel moved is RES_1223_plants_worldgen.md).
- Hands and arms: at_ease (1/60 s steps of its own, so load does not matter; plant=3 must fail), arm_clear, weapon_fit, shoulder_attach.
- Shipped caches: `tools/ci/shipped_cache_check.sh` with GODOT set.

**Known reds, not to be chased again**
- we_horse_keys HOLLOW (two rows): the test asks for the old hunt from the card, gone since 2f9a662b8; WE or Y mend the test.
- valley_mounts, horse_ride PERF: a ridden tick 105 to 180 us of 100 on a cloud box (117 alone).
- we_open_sky_journey OJ10 (slower in the gale), z_belorgard_fit FIT1 (loom and villains' board 0.99 m), line_climb LC5 (0.20 m).
- place_bodies_stand on batch 8 and 9: hermit_cottage BS6, nomad_camp gift and herd, hillfort view, battlefield (3), site:camp_ground (2).
- test_near_miss on batch 9: the place the test finds has no open sky behind the deer; green on the weapons' own tree.

**Decisions and traps**
- Memory is the limit (15 GB): two games with the country beside each other and one small one; three at 4.4 GB get killed. Run NOTHING beside the queue: a check of mine cost a run of 16 minutes.
- A job `alone` holds the queue until the box is empty: put it last. A suite over 2700 s needs `stretch.py <seconds> <name>`.
- `git checkout` can fail silently on untracked .uid files: use -f and print `git rev-parse`. Never move a tree while a run in it is still to load scripts.
- Never `sed -i` runner.log, never delete the log of a running job.
- Suites run with --fixed-fps 60 when their head says so (add.py reads it). A test that counts frames on a full box lets more time go by than it thinks.

**What I wait for:** nothing; requests come by themselves.

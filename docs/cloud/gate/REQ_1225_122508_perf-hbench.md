# Request 1225_122508_perf-hbench
- lane: perf-hbench
- branch: claude/prod-perf-horse-bench
- commit: 9bcf9212a9a0d173b0ba3d4c9a8278d6f6a3e369
- suites: none, only the note
- note: for batch 10. The ridden horse, old against new, on one machine with nothing beside it if possible. After the import, new, old, new:
  F='game/mounts/horse_body.gd game/mounts/horse_terrain.gd game/mounts/mount_data.gd'
  run() { HB_OUT=/tmp/track_$1.txt timeout 600 godot --headless --path game --script res://tools/perf/horse_bench.gd > /tmp/hb_$1.txt 2>&1; }
  run new1; git checkout 6af7c4f135 -- $F; run old1; git checkout 9bcf9212a9a0d173b0ba3d4c9a8278d6f6a3e369 -- $F; run new2
  Please write into the answer: all PART, TICK and TRACK lines of the three runs, and whether /tmp/track_old1.txt and /tmp/track_new1.txt are the same (cmp; if not, the first differing line of both).

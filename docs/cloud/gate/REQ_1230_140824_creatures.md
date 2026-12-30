# Request 1230_140824_creatures
- lane: creatures
- branch: claude/prod-creatures-oldlairs
- commit: 8ca6dfc5c2d227c34b8c136ceb78a7ea48ad48f2
- suites: test_old_lairs
- how: this is the RELEASED build with one test added; it is not in the CI list. Run once: godot --headless --path game --script res://ai/tests/test_old_lairs.gd -- write=<absolute path>/old_lairs_2026-12-25.json
- wanted: please commit that file, unchanged, as docs/cloud/gate/old_lairs_2026-12-25.json on claude/cloud-hub, and put its last printed line in the answer. Without write= it is red, as it must be there.

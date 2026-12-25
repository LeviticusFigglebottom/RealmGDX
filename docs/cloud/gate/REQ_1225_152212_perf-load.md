# Request 1225_152212_perf-load
- lane: perf-load
- branch: claude/prod-perf-load-old, claude/prod-perf-load-new, claude/prod-perf-load-room
- commit: 62de8ffc15306733e32f934dbac2a7cde34abab6 (old), 44c05d8839caf388b80d69149fe50f1eb42f5285 (new), 15e53f35d8434f03fa05c08d07d22e53c4903fcc (room)
- suites: none, only the note
- note: the lead's order, for batch 10, beside perf-rides (either first). A new journey takes 20 s longer than yesterday and this says where. All three shas on the SAME runner, nothing beside, each twice in the order old new room old new room; two to four minutes each. After each import (keep the three trees apart or import again after a change of sha), D a FRESH folder for every run, so that nothing found by an earlier run helps:
  mkdir -p $D/s $D/p $D/x
  XDG_DATA_HOME=$D/x REALM_REGION=1 timeout 900 godot --headless --path game --script res://tools/perf/load_names.gd -- normalprio --saves-root=$D/s --prefs-dir=$D/p > $D/log.txt 2>&1
  Please write into the answer, for each of the six runs under its own heading, all lines that begin with LN, LOADING_CARD, INN_TILES_CARD and "region settlement", and the first three SCRIPT ERROR lines if there are any. If the XDG folder keeps the shipped caches from being found (a line about a cache being built), say so.

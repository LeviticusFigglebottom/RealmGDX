# Request 1230_190854_dungeons-king
- lane: dungeons-king
- branch: claude/prod-dungeons-king-k
- commit: 5d45365d32fb0dfbcfb35d850d14c546e17cd730
- suites: by hand, below

AFTER dungeons-z2 and dungeons-walk, which the preview waits for. Two shas, the same measure on both; 5d45365d differs from e92107fb2a54ca82e20d37f497c4a2bc7ddcd1ef in one number only (the king's plain blow at three quarters). One job a seed and sha, seeds 14, 18, 19, 20, 11, 12:
    godot --headless --path game --script res://world/dungeons/tests/test_barrow_road.gd -- --seeds=N --skills=steady,careful
BOT_ROW lines WHOLE, seed and commit named on each. Red is expected.

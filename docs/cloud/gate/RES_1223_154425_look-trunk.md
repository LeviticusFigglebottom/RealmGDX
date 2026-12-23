# Result 1223_154425_look-trunk (part, 1 to come, 15:48 UTC, by GT8)
- branch: commit@818bd4e4; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| test_continue_there | 1 | 91 | 0 | 1 |

**test_continue_there** (rc=1, 91 s)
```
  [FAIL] the map's button takes him to the next village -- Draidor
  [FAIL] Continue is offered
(tail)
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [FAIL] the map's button takes him to the next village -- Draidor
  [PASS] he is at the title
  [FAIL] Continue is offered
CONTINUE THERE: 2 FAILED
WARNING: 122 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**Where the map's button changed, read from the code (818bd4e4, the same on claude/one 022f0390, the compass and the map branch):** `LivingValley._on_map_travel` no longer sets him down through `_on_map_travel_requested`; since 35f788ec4 (22 December, "no trip while the country is off") it returns `ValleyRoadTravel.trip_to(slot, site_id)`. That one refuses, with words but without a card, when
- the country is off (`w.region == null` and not `rebuild_trips`): "roads_shut". The two suites run a valley without the country, which would explain why their button does nothing;
- he is in a dungeon ("map_from_below");
- the id is no village of the country ("no_road_there"): so **the barrow's button takes nobody to the barrow any more**, with the country on as well.

The older line had mended the same button the same day (c1225277c, "it asked the valley with three values where one was taken") with these tests beside it; the join kept the trip and the older tests. So for the villages it looks like tests that ask for the former way (they could set `rebuild_trips`, or run with the country on); whether the barrow's button should lead there is for its owner to say. Not tried out.



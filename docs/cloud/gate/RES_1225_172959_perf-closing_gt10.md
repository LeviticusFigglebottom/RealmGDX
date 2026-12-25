# Result 1225_172959_perf-closing_gt10 (complete, by GT10)
- branch: claude/prod-perf-orphans @ 9a202aef; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 17:35 UTC, whole, three runs.** An import comes first.

**All green; the planted run finds its fault as it should** (CV1, closed after 1 and after 3 s: pages left in the worker pool's allocator).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 9a202aef | pass | 163 | 3.2 | 0 |
| test_closed_in_the_valley | 9a202aef | pass | 443 | 7.2 | 0 |
| test_closed_in_the_valley -- --planted | 9a202aef | **FAIL** rc=2 | 301 | 7.2 | 0 |

**test_closed_in_the_valley -- --planted** @ 9a202aef (rc=2, 301 s)
```
FAIL CV1 closed 1 s after the valley stands: ends with 0, left in the pool ["ERROR: Pages in use exist at exit in PagedAllocator: N16WorkerThreadPool5GroupE"]
FAIL CV1 closed 3 s after the valley stands: ends with 0, left in the pool ["ERROR: Pages in use exist at exit in PagedAllocator: N16WorkerThreadPool5GroupE"]
CLOSED IN THE VALLEY: FAIL (2)
```

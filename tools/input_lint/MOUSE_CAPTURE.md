# Mouse capture lint

Checks the rule in `docs/COMBAT_CONTROLS_AUDIT_SPEC.md` section 3 (PR #31): in live play only
`MouseCaptureOwner` (`game/actors/player/mouse_capture_owner.gd`) may change the OS cursor mode.

```
python3 -I -B tools/input_lint/mouse_capture_lint.py check
python3 -I -B tools/input_lint/mouse_capture_lint.py report --out docs/mouse-capture/WRITERS.md
python3 -I -B tools/input_lint/mouse_capture_lint.py shrink
```

- **What counts as a write:** `Input.mouse_mode = ...`, `Input.set_mouse_mode(...)` and
  `DisplayServer.mouse_set_mode(...)` in `game/**/*.gd`, outside comments and strings. Test files
  (`tests/` folders and `test_*.gd`) and the owner itself are exempt.
- **Baseline:** `mouse_capture_baseline.json` holds today's 45 writes in 14 files, counted per file and
  function. `check` fails (M01) on a write in a function the baseline doesn't list and (M02) when a
  function gains writes. A write that has gone prints M03; run `shrink` to lock that in. `shrink`
  refuses while M01 or M02 errors stand, so the baseline only ever gets smaller.
- **Report:** `docs/mouse-capture/WRITERS.md` lists every write with its function and line, the four
  places that save and restore the old mode (the spec removes these), whether anything handles window
  focus (nothing does yet), and which of the spec 3.4 open and close methods exist on the valley scene
  or the HUD orchestrator (9 of 28 today), so the 3.4 check script knows which wrappers it needs.
- **CI:** the tests run in the existing "input_lint tests" gate of `tools/ci/data_tools_ci.sh`, and one
  of them runs `check` on the repo, so a new stray cursor write fails CI without a change to the script.

When the owner lands, move each scene's writes to `MouseCaptureOwner.push(reason)` / `pop(reason)`,
run `shrink`, and regenerate the report. The goal is an empty baseline.

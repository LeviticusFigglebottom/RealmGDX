# Camera framing calculator

Checks the camera numbers in `docs/COMBAT_CONTROLS_AUDIT_SPEC.md` section 2 (PR #31) before anyone changes
`PlayerController`: where the hero lands in the frame for today's valley camera and each spec profile
(Explore, Locked, Aim, Tight, min and max zoom), how wide each view is at common aspect ratios, and whether
the spec's own framing claims hold.

```
python3 -I -B tools/camera_framing/framing.py check
python3 -I -B tools/camera_framing/framing.py report --out docs/camera-framing
python3 -I -B tools/camera_framing/framing.py solve --head-pct 46 --profile explore
```

- `camera_spec.json` holds the numbers, each profile with its source. Edit it when the spec changes, then
  run `report` to regenerate `docs/camera-framing/` (FRAMING.md, frames.png, side.png).
- `check` exits 1 only on a structural error (F01). A spec claim the geometry doesn't bear out is a warning
  (F02); today the only one is that the crosshair sits "just above the head line" in Explore, when it
  actually sits on the back of the head.
- `solve` finds the one change (look-above tilt, pivot, distance or pitch) that puts the head top at a
  target height in the frame.
- Model: a pinhole camera on a boom from the pivot, pitch shared by boom and camera (as in
  `player_controller.gd`), the hero standing at the pivot. It ignores probe pull-in and follow lag, so it
  shows the settled frame. **VERIFY IN LIVE PLAY** still applies.

Tests: `python3 -B -m pytest -q -p no:cacheprovider tools/camera_framing/tests`.

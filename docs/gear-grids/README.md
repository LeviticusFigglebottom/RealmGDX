# Gear grids preview

`contact_sheet.png`: the 15 weapons and shields from `docs/VOXEL_GEAR_SPEC.md` §4.4, built from `data/combat/voxel_gear_grids.json` at the steel tier and drawn isometric at 9 px per voxel, beside a plain 26-voxel figure for height. Drawn by `tools/gear_grids/gear_grids.py render` in Python, not by Godot: no lighting, shader or mesher. It shows proportions, silhouettes and ramp choices, not the in-game look. Regenerate after editing the grids:

```
python3 tools/gear_grids/gear_grids.py render docs/gear-grids --scale 9
```

(That also writes one PNG per item; only the contact sheet is kept here.)

# Gear grids preview

`contact_sheet.png`: the 12 weapons, the bow's three frames, the arrow and the 3 shields (front and back) from `docs/VOXEL_GEAR_SPEC.md` §4.4, built from `data/combat/voxel_gear_grids.json` at the steel tier and drawn isometric at 9 px per voxel, beside a plain 26-voxel figure for height. `contact_sheet_masterwork_gilt.png` is the same sheet at the masterwork_gilt tier. Drawn by `tools/gear_grids/gear_grids.py render` in Python, not by Godot: no lighting, shader or mesher. It shows proportions, silhouettes and ramp choices, not the in-game look. Regenerate after editing the grids:

```
python3 tools/gear_grids/gear_grids.py render OUT_DIR --scale 9
python3 tools/gear_grids/gear_grids.py render OUT_DIR --scale 9 --tier masterwork_gilt --sheet contact_sheet_masterwork_gilt.png
```

(That also writes one PNG per item, bow frame and shield back; only the two contact sheets are kept here.)

# Gear preview

`contact_sheet.png`: the 12 weapons (flat and edge on), the bow at rest, half and full draw, the arrow, the quiver and the 3 shields (front and back), cut from `data/combat/voxel_gear_forms.json` at the steel tier. `contact_sheet_masterwork_gilt.png` is the same at the masterwork_gilt tier. Drawn by `tools/gear_grids/gear_grids.py render` in Python, not by Godot: it shows proportions, silhouettes and colours, not the light of the game (the game's frames are in `docs/prod/weapons/`). Regenerate after editing the forms:

```
python3 tools/gear_grids/gear_grids.py render docs/gear-grids
python3 tools/gear_grids/gear_grids.py render docs/gear-grids --tier masterwork_gilt --sheet contact_sheet_masterwork_gilt.png
```

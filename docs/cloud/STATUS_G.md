# Cloud G status: ground cover clumps

Cloud G is a cloud thread working from the user's main channel while the lead was paused. It never pushes integration, main or a lane branch.

## Now
Updated 2026-12-17, on integration `5c7e1292`.

| What | Branch | Commit | State | Checks |
|---|---|---|---|---|
| Hamlet ground cover in clumps (ground_confetti gate) | `claude/project-thread-izc7iu` | 4d8c51cd (one commit on `5c7e1292`) | **ready to merge** into integration, after a look at hamlet frames on the PC | below |

## What it fixes
The Phase A audit rehearsal (`OVERHAUL_REPORT.md`) failed `ground_confetti`, owner "world (ground cover)", no lane on it.
Hamlet tufts, weeds, flowers and crops were placed one column at a time.

- `game/world/hamlet/hamlet_stamper.gd`: new `_cover_clump` (plus-shaped clump, all columns must fit or none placed);
  nature cover, yard weeds, gate and shrine flowers use it on a 4-voxel grid (threaded per 4-row band, no shared columns);
  kitchen garden plants per 2x2 block; the terrain max-step pass also flattens lone spike and pit columns.
- `game/world/voxel_palette.gd`: `pick` clamps its index (hash3 can return exactly 1.0; `ppick` already clamps).
  Found when taller cover hit index 3 of a 3-entry group.

No lane branch touches either file (checked all `prod-*` and cloud branches on 5c7e1292).

## Checks (headless Godot 4.8-beta5, cloud)
- ground_confetti, hamlet dump: **0 singles, 0 tiny, 0 bumps** (was 16,215 / 23,919 per audit / 2). Dump byte-identical over two runs.
- Other hamlets: dark_age 2:3 and old_empire 1:4 forest have 0 cover specks; 2 single + 2 tiny bark voxels left
  are oak root-flare tips from `flora.gd` (shared with valley and region), left alone.
- Region dump (RegionBuilder) not changed: still 1,457 singles there.
- Suites: ws9 census hamlet 16/16, talk_face hamlet 14/14, ws3 hamlet talk live 5/5, wave9 hamlet events 36/36
  (digest same over two runs). wave7 hamlet stations 24/30: the same 6 menu fails (W7H-09..12, 21, 25) and the same
  digest with or without this change.
- overhaul_checks pytest 67/67.

## For the lead
- Hamlet looks change: cover now reads as small clumps, not lone tufts. Frames owed on the PC (shots of the hamlet green and gardens).
- Not done: region confetti, flora root tips, `hamlet_realizer.gd` cleared-plot weeds (no specks in the probed hamlets).

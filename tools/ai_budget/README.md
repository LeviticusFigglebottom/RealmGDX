# AI draw-call budget calculator

Models the draw-call and LOD tier capacity arithmetic from `docs/AI_BEHAVIOR_AUDIT_SPEC.md` §6 against
`docs/VOXEL_WORLD_OVERHAUL_SPEC.md` §3.6 (the 350-call budget at 1080p High) and `docs/OVERHAUL_PREWORK.md`.

```
python3 -I -B tools/ai_budget/ai_budget.py check
python3 -I -B tools/ai_budget/ai_budget.py report --out docs/ai-budget
python3 -I -B tools/ai_budget/ai_budget.py solve --rig-calls 1 --budget 60 --shadow-passes 4 --shadow-casters 6
```

- `budget_spec.json` holds the frame budget (350 total = 263 non-character world + 60 character reserve + 27 headroom;
  AI §6.2 target 80), LOD tier caps (Tier A 12 / D-8 fallback 8, Tier B 24, Tier C unlimited at 0 calls), and the five
  rig/batching modes: 15-call legacy `VoxelRig`, 7-call valley compaction, Fallback D-8 (7-call Tier A <= 8 + Tier B
  MultiMesh), Gear G-1 single-draw rig (1 call/person), and G-1 + Tier B MultiMesh.
- `check` validates `budget_spec.json` arithmetic, cross-checks `data/ai/*.json` and `docs/ai-schedules/golden.json`,
  and reports cross-spec budget tensions as warnings (exits 1 only on structural or data-parity errors).
- `report` writes `docs/ai-budget/BUDGET.md` and `docs/ai-budget/budget.json` (use `--check` to verify committed files
  are up to date without writing).
- Shadows are counted per casting mesh and per shadow pass (`shadow_cascades_high` 4, `shadow_passes_max` 5): a caster costs
  1 + passes calls, a non-caster 1. `other_caps.shadow_caster_humanoids` says how many people may cast. `measured` holds
  the draw calls read from the real game.
- `solve` computes exact maximum Tier A and Tier B humanoid counts for any `(rig_calls, budget, shadow passes, casters)`,
  including an optional `--depth-prepass-mult` parameter for live-play counter calibration.

Tests: `python3 -B -m pytest -q -p no:cacheprovider tools/ai_budget/tests`.

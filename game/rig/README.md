# game/rig: the voxel rig (owner: player agent)

Ported from spikes/rig (RIG.md). Presentation only: nothing here mutates simulation state.

| Class | File | Role |
|---|---|---|
| `RigParts` | `rig_parts.gd` | splits builder volumes into 15 bones: `villager(look)`, `figure(archetype, look, variant)` for every inn builder (`innkeeper`, `trader`, `priest`, `prisoner`, `patron` + recipe, `skeleton` slumped/hung) with joint tables, capsule classifiers, `bind` bases and `authored_pose` (reproduces the builder's figure exactly) |
| `VoxelRig` | `voxel_rig.gd` | bone hierarchy + meshes, `set_pose` (bind-aware), `reach` (two-bone IK), sockets, `eye_global` |
| `RigAnimator` | `rig_animator.gd` | gait, air, crouch, sit + seated actions, attack clips from the FSM, stance overlay, authored-pose blend, yield kneel, topple |
| `RigStyle` / `RigStyleDefaults` | | poses + clips as data (`styles/default.tres`, `brute.tres`; attack timings from data/combat/movesets.json). Regenerate: `godot --headless --path game --script res://rig/tools/make_styles.gd` |
| `ViewModel` | `view_model.gd` | 1st-person arm + weapon on render layer 12 (takes the actor) |
| `RigWorld` | `rig_world.gd` | spawn helpers: `spawn_actor`, `spawn_player` (actor + controller), `spawn_dummy`, `style`, `look(i)`, `add_collision` |
| `RigArena` | `rig_arena.gd` | test yard (ledges, stairs, walls, tower); `empty = true` = flat yard for captures |

## Tools and tests
- `rig/tools/rig_capture.gd` (windowed, `--fixed-fps 30`, empty yard): poses, contact frames, figures lineup, fp/tp views.
- `rig/tests/test_figures.gd`: voxel integrity, authored-pose reproduction, neutral limbs hang, for 19 figures.
- `rig/tests/test_swing_contact.gd`: swing-arc sub-stepping + contact-pose hitstop freeze (`<= 0.05 m`, negative control `>= 0.20 m`) and empty-yard pose-sheet capture guard.
- `rig/tests/parse_all.gd`: every script in the four M2 folders compiles.

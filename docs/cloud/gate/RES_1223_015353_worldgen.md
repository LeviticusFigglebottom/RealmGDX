# Result 1223_015353_worldgen (final)
- branch: claude/prod-worldgen-near @ cbc5deff; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 0 pass, 1 red; SCRIPT ERROR 0; leaks at exit: none

- **The commit compiles:** region_pager.gd loads and can be instantiated.
- **test_finished_houses F7 is red, and red every time (two runs): a prop read back from disk has lost its tangents.** `kit.from_disk(k)` is true, but surface 0 has `null` at `Mesh.ARRAY_TANGENT` where the grown one has a PackedFloat32Array; everything else in it is equal. `_pf_put` (voxel_craft_job.gd) writes Vector3, Vector2, Color and Int32 arrays only and gives a Float32 array tag 0, and `pf_read` knows no tag for one. Houses pass F1, so they carry no tangents. Either keep the tangents (one tag more and the slot in PF_SLOTS, with PF_VERSION raised) or leave them out before `props_to_store`, if the props' material needs none.
- The reds of 06fad1b3 in F2 and F4 are gone here.
- `test_loading_veil` is not on this branch and was left out.

test_finished_houses, every line:
```
ok   F1 a grown house goes to disk (2709 KB)
ok   F1 it comes back in 276 ms (grown: 3891) and asks nothing of the card
ok   F1 the same house: surfaces, collision, lights, door and far mesh
ok   F1 its surfaces are held once, where they can be put away
ok   F1 what came from disk is not written again
ok   F2 planted, a file cut short: grown anew, the same house
ok   F2 planted, a file one byte changed: grown anew, the same house
ok   F2 planted, a file empty: grown anew, the same house
ok   F2 planted, a file another version: grown anew, the same house
ok   F4 kept without a far mesh: a town grows it again with one
ok   F5 another build does not find it
ok   F6 two places of one kind and seed told differently are two files
ok   F7 a prop's surfaces are its mesh's, and no mesh stays
ok   F7 planted, not on disk: it stays
ok   F7 it is named once for the disk, and goes there
ok   F7 planted, asked for just now: it stays
ok   F7 idle and on disk: it goes
FAIL F7 asked for again it comes from disk, the same
ok   F3 under its size nothing goes, however many files
ok   F3 over it the longest unused go; the oldest of all stays, this journey uses it
ok   F3 planted, not marked as used: it goes
FINISHED HOUSES: FAIL (20/21)
```

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| test_finished_houses | **FAIL** (exit 1) | 32 | 0.8 |  |

```
test_finished_houses
  FAIL F7 asked for again it comes from disk, the same
  FINISHED HOUSES: FAIL (20/21)
```

# Weapons lane (claude/prod-weapons)

## The convention: how every held thing is built and held

Code: the header of `game/rig/gear/voxel_gear.gd`. Nothing else may turn a weapon: no pose, scene or animation adds a rotation to an item.

**Item space** (every weapon, shield, bow, staff and quiver that `VoxelGear` builds):

| Axis | Weapon | Shield | Bow | Staff |
|---|---|---|---|---|
| origin | the middle of the rear hand's grip | strap point on the back (buckler: the grip bar) | the grip | the grip |
| +Y | pommel to tip | top edge | upper limb | head |
| +Z | leading edge | outward face | where it shoots; the string is on -Z | front |
| +X = Y x Z | flat of the blade | across | thickness | |

A loose arrow flies along +Z, like the bow that shoots it. Markers (`Base`, `Tip`, `GripL`, `ShieldCenter`, `StringNock`) are in item space: `GripL` is on +Y.

**Socket frames** (set once on the socket nodes by `VoxelRig` and `ViewModel`, so an item is added with no rotation):

| Socket | Item +Y goes to | Item +Z goes to |
|---|---|---|
| `weapon_r`, `weapon_l` (`GRIP_FRAME`) | hand bone +z, the thumb side | hand bone -y, out over the knuckles |
| `shield_l` (`FOREARM_FRAME`) | forearm bone +z, the thumb side | forearm bone +x, away from the body |

The palm frame follows: a fist at the socket closes round the item's Y axis, knuckles toward +Z, thumb toward +Y.
A buckler in the left fist therefore faces what the fist punches at, not the fighter's side.

**Scale.** The forms are drawn at life size and exported 1.12 times larger (`scale` in `data/combat/voxel_gear_forms.json`).

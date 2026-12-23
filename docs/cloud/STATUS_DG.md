# STATUS DG: digging, building, a homestead that becomes a hamlet

Linux headless only; any render is `llvmpipe / NOT GPU-verified`. How the parts fit: `docs/cloud/dg/CONTRACT.md` on `claude/cloud-dg-base`.

## Now
| Part | Branch | Commit | State | Gates | What the PC must look at |
|---|---|---|---|---|---|
| base, contract | `claude/cloud-dg-base` | on `claude/one` ad69750d3 | pushed | - | - |
| digging | `claude/cloud-dg-earth` | - | in work | - | - |
| building | `claude/cloud-dg-build` | - | in work | - | - |
| hamlet | `claude/cloud-dg-hamlet` | - | in work | - | - |
| ways it matters, REACH | `claude/cloud-dg-ways` | - | in work | - | - |

## Log
- **2026-12-23 06:00 UTC:** first session started. Found: the walked ground is a height table (0.25 m cells) with one big collision shape for Belorgard and one per 64 m quarter in the country. It cannot hold a tunnel, and `DigMine` works on a `VoxelVolume` that no walked place uses. So digging gets its own layer of edited cells over that ground, on the same grid.

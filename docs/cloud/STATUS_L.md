# Cloud L status: biomes and places of interest

Cloud lead L. Brief: `docs/cloud/CLOUD_BRIEF_L.md`. Inbox read: `INBOX_L.md` 10:44 (Chronicle is the atlas; plans carry their own seed).
Base branch: `claude/cloud-l-lands` (from `claude/overhaul-integration` 2b115976).

## Now

| Part | Branch | Commit | State | Gates | Frames owed |
|---|---|---|---|---|---|
| base: `RegionDesign.biome_weights` / `biome_pick` (dithered, clumped biome draw at any point) | `claude/cloud-l-lands` | 1a6af0b9 | pushed | test_region_plan 71/71 PASS, test_region_pages PASS | - |
| 1. biome looks: ground palette by material class, water, fog/sky/light, weather odds, ambience, fauna, 13 biomes | `claude/cloud-l-looks` | - | starting | - | - |
| 1b. biome flora: distinct tree/shrub/rock silhouettes per biome, scatter by biome | `claude/cloud-l-flora` | - | starting | - | - |
| 2. macro landforms by biome (GDScript + RegionDesignKernel, bit-equal) | `claude/cloud-l-landforms` | - | starting | - | - |
| 3. POI set pieces (15 kinds, layouts x states, story, hooks) | `claude/cloud-l-pois` | - | starting | - | - |
| 0. registry: `olive_terraces` (Mediterranean band 15-20 C, medium rain) + other empty envelope bands on Map v2 (INBOX 11:19) | `claude/cloud-l-registry` | - | starting | - | - |
| 4. roadside life (milestones, signposts, graves, carts, travellers) | `claude/cloud-l-roadside` | - | starting | - | - |

## Log

### 2026-12-18 11:20 UTC
- Session started 10:45. Brief, INBOX_L (10:44 correction: the world layer is Chronicle's Map and SiteDescriptors) read.
- Mapped the region runtime: biomes reach the ground only as 9 numbers per biome (`region_country.json`: forest, tree mix of
  oak/birch/pine/spruce, rock, dry, moss, rough), the ground has one fixed 22-material palette, and the voxel flora bank has 8
  variants shared by every biome. That is why every biome looks alike today.
- Plan: (1) per-biome ground colour by material class through the terrain shader from a biome map (no change to cells or
  meshes, so field digests and the shipped cache stay equal), plus water, fog, sky, weather, ambience, fauna; (1b) new flora
  silhouettes and a per-biome flora table; (2) landforms in the design height, mirrored in RegionDesignKernel (ABI bump: until
  the PC rebuilds the Windows DLL, pages fall back to the GDScript design, which gives the same bits); (3) POI set pieces as
  region sites; (4) roadside life. Five subagents in their own worktrees.
- Linux toolchain building.

### 2026-12-18 11:50 UTC
- Linux toolchain built (both extensions, Godot 4.8-beta5), import OK, native smoke OK.
- Base 1a6af0b9: test_region_plan 71/71 PASS, test_region_pages PASS (bit-equal GDScript/kernel, 0 orphans).
- Real frames are possible here: xvfb + `--rendering-driver opengl3` renders through Mesa llvmpipe (Compatibility renderer, not
  Forward+), so cloud frames are labelled as such; the look is still the PC's to judge on the GPU.
- Five lanes running in parallel worktrees: looks, flora, landforms, pois, roadside.

### 2026-12-18 12:15 UTC
- INBOX_L 11:19 read (Map v2 places registry biomes by envelope; gap at 15-20 C medium rain). Sixth lane `registry` adds
  `olive_terraces` and sweeps the envelopes for other empty bands; looks, flora and landforms lanes told to cover it and to check
  on Map v2 worlds.

# World look lane (prod-look), stage 4

Biome looks, landforms, the country's scale and, since 2026-12-21, all water outdoors. Frames are judged on the PC's
GPU (Vulkan, 1920x1080, High); nothing here is signed off from llvmpipe.

## Tools (all need a window; `REALM_REGION=1`)

| Tool | What it photographs or measures |
|---|---|
| `game/world/region/tools/region_tour.gd` | every biome (`biomes=1`), point of interest (`pois=1`), border (`borders=n`), water (`water=n`), a closed helm (`helm=1`) or a list of places (`shots=file`), at any hour and weather, with any New Journey rule set (`set=knob=value`) |
| `game/world/region/tools/region_journey.gd` | a ride from Belorgard to `stops` settlements and back, nothing teleported: frame times, 1 % lows, draw calls a leg, a picture every `every` metres |
| `game/world/region/tools/look_knob_sheets.gd` | the building rules low, default and high side by side |

## Decisions (one line each)

- Mesa caps lie level in 6 m ledges; landforms ease out on the mountains' shoulders (no 7 m walls); tors break along joints.
- Biome borders: 63 of 64 sampled at seed 1 change over 20 m or more (37 before). `biome_looks.json` "blend".
- Bare rock on the region's pages is cracked bedrock, not courses of brick; Belorgard keeps its own pattern.
- Corner shade is clamped in the shader: MSAA extrapolated it on far terraces into black and blue specks.
- Belorgard has a far ground (`RegionPager.home_far`): from the hills it was a hole down to the sky's green floor. Its
  town mesh is never culled: the town is a landmark.
- All 36 surface biomes and the three made overlays have ground, air, water and flora of their own.
- Overlay biomes come by `0.12 x rate^3` a kind: rare at 1, two or three a valley at 2, none at 0. War scars stay the Chronicle's.
- A knob at its default is never in the generators' hands (`LookKnobs.from` drops it), so default pixels cannot move.
- `content.storeys_max` 3 asks for more full upper floors; no third floor is built.
- `people.uniqueness_strictness` 1 is today's crowd; under it residents share a few faces.
- `combat.helmet_vision` draws the slit of a closed helm (`HelmView`); the menu does not offer it until the hero can wear one.
- Palisade gates on roads are the builder's `road` variant, 3.5 m by 3.6 m, set where the road crosses.
- Water: one flow field, one mesh, one shader (no screen or depth texture, no extra pass), one voice. The millrace leaves
  the river above the mill, runs behind an islet and under the wheel, and meets the pond below.
- The country river's banks lie back 3 to 13 m; its waterline wanders inward only, so bridges keep their span.

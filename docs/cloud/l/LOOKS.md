# Region biome looks (cloud L, lane "looks")

Each biome of the paged country round Belorgard has its own ground colours, rock-face strata, mottling, snowline,
water tint, sky/light/fog tint, weather odds, sounds and fauna. Borders blend over tens of metres in ragged clumps.
Belorgard itself is untouched: its materials never turn the look path on, and the region's ground fades back to
Belorgard's own colours over its first 6-150 m, so the two meet without a seam.

## Files

| File | What |
|---|---|
| `data/themes/fantasy/lands/biome_looks.json` | the look data (below) |
| `game/world/region/region_biome_look.gd` | `RegionBiomeLook`: palette, ground map (workers), materials, CPU mirror, viewer queries |
| `game/shaders/include/region_look.gdshaderinc` | the shader path (uniforms + `look_recolour`, `look_water`) |
| `game/world/grammar/voxel_terrain.gdshader`, `voxel_water.gdshader` | include it; `if (region_look)` at the top of `fragment()` |
| `game/world/region/tests/test_biome_looks.gd` | gates |
| `game/world/region/tools/biome_look_sheets.gd` | the pictures (top-down tiles of real page cells) |
| `docs/cloud/l/looks/` | the sheets |

## Data format (`realm-biome-looks/1`)

```
"blend": {map_cell_m, warp_m, warp_wavelength_m, clump_wavelength_m, clump_gain, sharpen, blur_m,
          belorgard_hold_m, belorgard_fade_m, belorgard_ragged_m, shader_dither, shader_grain_m, far_ring_mix}
"biomes": { "<registry id>": {
   "doc": one line, what it looks like,
   "ground": { "<class>": [3-6 sRGB hex, light -> dark] },   classes: meadow lush dry verge (turf), forest moss (forest
             floor), dirt rut soil mud stubble (earth), sand gravel silt (shore), rock scree, wet.
             Shades 1-4 are the mesher's four shade slots (a 3-shade ramp repeats its last); shade 5 is the light
             mottle patch, shade 6 the dark one (they cover ~20 % each in soft blobs `mottle.scale_m` across).
   "strata": {"mode": "hash" | "layers", "band_m", "hex": [<= 8 rock-face colours], "earth": [3 earth riser colours]}
             hash = scattered courses (the mesher's look); layers = bands by height in order (badlands, desert, ash).
   "mottle": {"scale_m", "contrast"}       brightness swell over the ground, and the patch shades' blob size.
   "snow":   {"line_y", "soft_m", "hex", "on": [classes]}   (optional) snow over those classes above line_y (world m;
             the region's ground runs ~0 m in the vales to ~240 m on the rim, median ~50 m).
   "water":  {"shallow", "deep"}           region water tint (sRGB).
   "atmosphere": {"fog_color", "fog_density" (exponential, per m), "sky_tint", "light_tint"} } }
```

Built work (setts, flags, kerb, yards) is never recoloured. Sounds (`ambience`), fauna (`fauna`) and weather
(`weather.fronts`, `weather.specials`) are read from the biome's registry file (`data/biomes/<id>.json`) by
reference, not duplicated. A biome with no entry draws in Belorgard's own colours (its palette row is the default).

## How it renders

1. `RegionPager.prepare` makes `look = RegionBiomeLook.new(); look.start(design)`. The palette is built at once
   (<10 ms): an RGBA-half image, one row per biome slot of the design (`design.biome_ids`) and Belorgard's own tables as
   the last row; columns 0..87 = material*4+shade (linear, x0.85 as the mesher bakes them), 88.. patch shades, 132..
   strata, 140.. earth, 143/144 water, 145 snow, 146/147 parameters, 148.. riser references.
2. The ground map is built on worker threads (a group task over rows, ~5 s of 4 threads for 640 x 640 texels at 4 m;
   nothing waits on it until the first page material is made). Per texel: the position is domain-warped (two octaves,
   `warp_m`), `design.biome_weights` is read there (averaged over a cross of samples `blur_m` out where the point is
   near a border), the top two biomes a, b are kept, and t = toward b is sharpened and pushed by a clump noise
   (`clump_wavelength_m`) where both are present: tongues and islands of one biome's ground in the other. A = the
   Belorgard weight (1 at its border, a ragged fade over `belorgard_fade_m`).
3. `RegionPager.start` gives the pages `look.page_material(overworld.terrain_material())` and the water
   `look.water_material(...)`: duplicates with `region_look = true`, the two textures and the map rectangle.
4. `voxel_terrain.gdshader`, when `region_look`: for a top face of material `ms`, target = mix(pal[a][ms],
   pal[b][ms], t') per map texel (four texels, bilinear), where t' is t dithered by a 1.5 m grain noise (patchy, never a
   line) and the slot's colour carries its mottle patches, mottle swell and snow; the cell colour becomes
   `COLOR * target / pal[default][ms]` (exactly the target with the mesher's baked AO), then mixed back to `COLOR` by
   the Belorgard weight. Rock risers take the slot's strata (by height band), earth risers its earth, turf lips its
   meadow. The existing setts/turf/pebble patterns then run on the new colour as before.
5. `voxel_water.gdshader`, when `region_look`: shallow/deep colours from the slots' water columns.
6. Far: `RegionPager.far_ground_arrays(..., look)` and the overworld's far ring (`VoxelOverworld.ring_look`) tint
   their band colours by the blended biomes' turf (low bands) or rock (high bands, > 140 m) and snow, so the hue
   agrees at distance.

## Air, weather, sound, fauna (per viewer)

All pure functions of a position, so any number of viewers can ask:
`look.biome_at(pos)`, `weights_at(pos)`, `atmosphere_at(pos)` (blended sky/light/fog colour and fog density),
`weather_odds_at(pos)` (Weather.FRONTS odds + specials, blended), `ambience_at(pos)` (day/night/music/mood tags
weighted), `fauna_at(pos)` (critters/game/birds weighted), `tint_snapshot(snap, pos)`, `viewer_key(pos)`.

Wiring today (local player of this client): `LivingValley.apply_live_weather_to_scene` takes the dominant region biome
at the player as the weather biome (so `WeatherClimateSim` rolls that biome's registry fronts and the soundscape
plays its ambience) and passes the snapshot through `tint_snapshot`; `AtmosphereRig` reads the optional
`biome_fog_density` / `biome_fog_color` keys (absent = exactly as before). `LivingValley._process` re-applies when
`viewer_key` changes (checked every 2 s). For split screen each viewport would call `atmosphere_at` with its own
player and set its Camera3D's environment; the rig is one per world today. **Fauna has no spatial consumer yet**:
`FaunaEcologySim` is keyed by a biome id; `fauna_at` is exposed for a spawner to use.

## Adding a biome

1. Add an entry under `biomes` keyed by its registry id: start every ramp from the registry palette
   (`data/biomes/<id>.json` `palette.groups` / `roles.top`), keep 3-6 shades light -> dark, value near the existing
   region ramps (turf around #5..#8 in its brightest channel; the terrain multiplies by 0.85 and draws at half gain).
   BIOMES.md §5: whimsy in the palette, no global grey; warm accents even in dark biomes.
2. Give it a turf ramp no other biome has (the test checks), a strata mode, mottle, water and atmosphere.
3. Add it to `LISTED` (and `NEXT` neighbours) in the test and the sheet tool; run
   `godot --headless --path game --script res://world/region/tests/test_biome_looks.gd`
   and `... res://world/region/tools/biome_look_sheets.gd -- only=<id>`, look at the sheet.
4. The map holds up to 32 biome slots per region (the plan has 6 by default).

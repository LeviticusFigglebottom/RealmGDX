# RealmGDX: reverse-engineered spec of the REALM fork

Goal: run REALM's `game/` unchanged on **stock Godot 4.8-beta5** plus our GDExtension `realm_voxel`, and get
output identical to the reference fork (`reference/engine`, custom build of upstream `b070e63b1`, 2026-11-18,
which is 108 commits behind 4.8-beta5. Only one rendering file differs upstream:
`render_forward_clustered.cpp`).

The truth is the reference fork's behaviour, recorded by `harness/dump_behaviour.gd` into `dumps/ref/`.
Every claim below is checked bit-exact against those dumps. Status: ✅ verified · 🟡 partial · ⬜ todo.

## Classes the fork adds (from its ClassDB; full signatures in `analysis/api/classdb.json`)
| Class | Base | Methods | Used by game scripts |
|---|---|---|---|
| VoxelVolume | RefCounted | 21 | yes (240 uses) |
| VoxelConditions | RefCounted | 9 | yes |
| VoxelLiquid | RefCounted | 1 | yes |
| MatterSim | RefCounted | 40 (+9 consts) | no (compiled in, unused by shipped scenes) |
| WebView | Control | 30 + 3 signals | HUD only. **Disabled in the reference package itself** (Ultralight DLLs missing), so a stub with `is_available() == false` is 1:1 |

## Noise ✅ (bit-exact on all dumped samples)
```
hash3(x,y,z):  h = x*374761393 + y*668265263 + z*2147483647      (uint32 wrap)
               h = (h ^ (h >> 13)) * 1274126177
               h =  h ^ (h >> 16)
               return float(h) / 4294967296.0f                   (float32 math)
value_noise(x,z,seed):  ix=floor(x), iz=floor(z), tx=x-ix, tz=z-iz      (float32)
               u = tx*tx*(3-2tx), v likewise                      (smoothstep)
               a=hash3(ix,seed,iz) b=hash3(ix+1,seed,iz) c=hash3(ix,seed,iz+1) d=hash3(ix+1,seed,iz+1)
               return a + (b-a)*u + (c-a)*v + (a-b-c+d)*u*v       (this exact expression order)
fbm(x,z,seed,octaves=4):  amp=0.5, fr=1, tot=0
               for o in 0..octaves-1: tot += amp*value_noise(x*fr, z*fr, seed + 17*o); amp*=0.5; fr*=2
               return tot                                          (NOT normalised)
```

## Storage ✅
- 1 byte per voxel (palette id; 0 = air). `get_data()` length = W*H*D.
- Index = `x + W*(z + D*y)` (y-major slabs).
- `fill_box(from,to)` is inclusive on both ends; `fill_column(x,z,y_from,y_to)` is inclusive.
- `get_voxel` out of bounds → 0. `get_column_top` on an empty column → -1.
- `set_data(get_data())` round-trips.

## Everything below is ✅ bit-exact (239/239 dumps), ported from the Ghidra decompile
Implementation: `gdx/src/voxel_volume.cpp`, `voxel_liquid.cpp`, `voxel_conditions.cpp`. Fork object layout (VoxelVolume):
size @0x150 (x,y,z), count @0x160, bytes @0x168, palette @0x170 + id*0x1c {Color rgba, sway f32 @+0x10,
glow u8 @+0x14, surface f32 @+0x18}, occupancy grid @0x1d80/0x1d88, sky grid dims @0x1d70, sky bytes @0x1d90/0x1d98.
`set_palette_surface` stores the surface id as a float. Ids ≥ 256 error out.

### Shape fills
Every fill: `pick_id(ids, t)` → `ids[clamp((int)(n*t), 0, n-1)]` clamped to 0..255; cell centres at +0.5; `only_air` skips solid cells.
- **blob**: bbox floor(c−r)..ceil(c+r); loops y,z,x; inside if `dx²+dy²+dz² < 1 − value_noise(x/4 + y/5, z/4, seed)·roughness`;
  t = `value_noise(x/6 + y·0.13, z/6, seed+3)·0.5 + 0.12 + hash3(x,y,z)·0.22 + dy·0.3`.
- **taper**: capsule from a to b, radius lerp(ra, rb, t) with t = clamped projection; bbox ± max(r)+1; inside if dist² ≤ r²;
  band = (int)(t·len / −4); t_id = hfin(x·P1 + y·P2 + z·P3)·0.35 + hfin((seed+x)·P1 − band·P2 + z·P3)·0.65.
- **cone**: y from floor(base.y) to ceil(h+base.y)−1; rad = lerp(rb, rt, fy); angle = atan2f(dz,dx)+π (UCRT atan2f!);
  inside if dist ≤ (1 − value_noise(angle·2.2 + y·0.11, y·0.21, seed)·roughness)·rad;
  t = (dist/max(rad,1))·0.4 + 0.1 + fy·0.25 + hash3·0.25.

### Sky (bake_sky)
- Grid of 8³ cells, gx = (W+7)/8 etc. On a resize: occupancy = 0, sky = 255.
- Region: from ≥ to on any axis → the whole volume. Occupancy = solid count·255/512 per cell over the region.
- Sky cells are recomputed over the region ±24 cells (y: −24 only).
- For each of 16 rays, i = 0..15: elevation = asin(sqrt(1 − (i+.5)/16)), azimuth = i·2.39996314; dir = (cosθ·cosφ, sinφ, sinθ·cosφ).
- March i = 1..24 while vis > 0.02: p = floor(i·dir + cell + .5); stop if p.y ≥ gy; in bounds → vis ·= 1 − occ·0.92/255.
- sky = clamp((Σvis/16)·255 + .5). Sampler: trilinear over p/8 − .5 with clamped corners, /255; no sky → 1.

### Mesher (build_mesh / chunks)
- Loops y, then z, then x. Faces in the order +X, −X, +Y, −Y, +Z, −Z (table at 0x14619f2d0).
- Culling: ny < 0 → skip. A solid neighbour hides the face unless self is non-sway and the neighbour is sway.
  Out of bounds (sides, top) → emit.
- AO per corner uses the two edge-adjacent cells and the corner cell around the *neighbour* cell (y < 0 counts as solid):
  ao = both sides ? 0 : 3 − s1 − s2 − c; level = {0.5, 0.68, 0.84, 1.0}[ao]. Glow → 1.
- Flip: if ao1 + ao3 < ao0 + ao2 → indices [0,2,1,0,3,2], else [1,3,2,1,0,3].
- Sway ≥ 0.9 stacks: k = run of sway voxels below (≤ 6); uv.x = min((k+1)/4, 1)·sway.
- COLOR = (rgb·ao, sky) with sky sampled at cell + .5 + n·4.5; glow → (rgb, 1).
- UV = (sway, surface); UV2 = ((x+.5+off.x)·s, (z+.5+off.z)·s).
- Surfaces are named "solid", "sway", "glow" and added only when non-empty. Godot derives tangents itself.
- **build_chunks**: chunks in row-major order (x fastest). Only chunks with surfaces are returned.
  Each entry is `{mesh, origin, faces}`; the mesh uses world coordinates.

### Collision
Greedy mesher, per axis d = 0..2 (u = d+1, v = d+2 mod 3), direction −1 then +1, slices ascending.
- Mask = solid non-sway cell whose neighbour in that direction is not solid non-sway (OOB counts as open, so floor faces appear).
- Plane = s (−) or s+1 (+). Rows j, then i: run w along u, grow h along v. Quad vertices: p0 = (u, v), p1 = (u+w, v), p2 = (u+w, v+h), p3 = (u, v+h).
- Triangle order: − → p0 p2 p1 p0 p3 p2; + → p0 p1 p2 p0 p2 p3.

### Height image
FORMAT_RGF, size ≥ 1, else null. r = column_top+1. If water.size ≥ ws.x·ws.y and the water level is in range, ≥ 0 and > r: r = water, g = 1.

### VoxelLiquid (static build_mesh)
1. Flow: on wet cells, ((L(x−1) − L(x+1))/2, (L(z−1) − L(z+1))/2); a dry or out-of-bounds neighbour counts as the cell's own level.
2. Blur the flow twice with a separable radius-8 running box blur (add i+8, then subtract i−9), normalised by the wet count. Dry cells → 0.
3. Shore distance: chamfer (1, √2 = 1.41421), wet = 64, dry = 0; forward and backward passes.
4. Tops are run-merged along x (≤ max_run, equal level).
   - Corners: COLOR.r = min dist over the 4 surrounding cells (OOB = 0)/64; UV2 = mean flow of the wet cells among those 4.
   - UV = (x0, z)–(x1, z+1).
5. Falls: a wall wherever 0 ≤ neighbour < level; UV = (along, lower level)–(along+1, level).
6. Quad indices: [0,2,1,0,3,2]. Surfaces "top" and "fall"; COLOR and UV2 are present only when complete.

### VoxelConditions
- The grid = the volume's sky grid; cell = 8; index (z·gy + y)·gx + x; exposure = sky/255.
- set_water_levels: max level over the cell's footprint ± 4.
  - water = 1 if max ≥ cell bottom; water = 0.6 if bottom − 8 ≤ max < bottom.
- set_rates: rate = 1/max(seconds, 0.01). Defaults are 1/25 (soak), 1/3600 (dry shade) and 1/900 (dry sun).
- step:
  1. Clamp rain and sun to 0..1, wind to 0..2.
  2. v = (w + min(exp·1.4, 1)·rain·soak·dt) − (sun·drySun·exp + dryShade)·(wind·0.8 + 1)·(1 − rain)·dt.
  3. Pull toward half the wetness below at rate min(dt·0.08, 1), then toward water at rate min(dt·0.5, 1). Clamp to 0..1.
  4. The texture is an R8 ImageTexture3D (depth = gz); byte = (int)(w·255 + .5).
- add_wetness: r = max(radius/8, .5); falloff (1 − d/r)·amount. get_wetness: trilinear over p/8 − .5.

### MatterSim (cellular material sim; `gdx/src/matter_sim.*`)
Ported from the decompile (functions 0x14182b..0x14184d). Test: `harness/run_matter.ps1` compares against `dumps/matter_ref`
(226/226 files bit-exact, summary identical). Scenarios m0/m60 (stone = id 0), m2 (import_volume + start/finish_step) and
m3 (gas "air" as id 0: liquid and gas meshes, fire, soak, charge, all 5 fields).
- Grid index (y·sz + z)·sx + x. Bricks are 16³ ((s+15)>>4 per axis), brick index (by·bz + bz)·bx + bx.
- Material struct, with defaults:
  - name `material_%d`, phase (solid/powder/liquid/gas → 0..3), density 1000, viscosity 0, slide .5, heat_capacity 1,
    conductivity .1, spawn/emit_temp NaN, melt/boil/ignite/glow_temp +inf, freeze/condense −inf.
  - fuel 0, burn_temp 0, smoke_rate .3, oxidizer 0, electric 0, power 0, corrosive 0, resist .5, porosity 0,
    hardness 1, brittle 0, sanctity 0, lifetime 0, shades [], color (1,1,1,1), emission 0, style 0.
  - link_materials resolves the `*_into`/flame/smoke/fumes names: ""/"none" → −1, unknown → error, −1.
    burn/corrode/decay_into are clamped to ≥ 0.
- Per-cell arrays: material, shade, temperature, soak, soaked_with, integrity (255), life u16, flags
  (1 burning, 2 fixed, 4 hot, 8 energized), cause, charge, fall counter, move stamp. Material id 0 is "air" for the rules.
- RNG: xorshift32 (13, 17, 5); r = (x & 0xffffff)/2^24. Hash h = z·0x4f9ffb7 ^ x·0x466f45d ^ y·0x127409f, then
  h = (h>>13 ^ h)·0x5bd1e995, h = h>>15 ^ h.
- Tick:
  1. tick++, then the charge solve (dt = 1/rate).
  2. 8 checkerboard passes over bricks, pass p → parity (y, z, x) = (p&1, p>>1&1, p>>2&1), stride 2.
     A brick runs if awake and |focus/16 − (b + .5)| ≤ radius/16 + 1.
  3. Seeds: passSeed = p·0x9e37 + tick·0x9E3779B1; brick k of the pass gets (k·0x85EBCA77 + 1) ^ passSeed, rng = seed | 1.
  - The reference runs a pass on WorkerThreadPool; bricks in a pass are disjoint (±3-cell reach < 16), so sequential = parallel.
- Brick: y, z, x loops, x descending on odd ticks.
  - The first active cell sets busy = id + 1.
  - Light accumulates (x + .5)·w etc. w = emission, or .6 when burning or hot.
    Colour: (1, g·.4 + .35, g·.3·g + .1) with g = clamp((max(T, burning ? 900 : 0) − 400)/900), unless the
    material is a non-gas emitter (then its own colour).
  - End: active → awake 40, else busy 0 and awake−1.
- Cell update, in order:
  1. Conduction with the +x, +y, +z neighbours: |ΔT| ≥ .05; q = (cn·c/(cn + c))·((min(k)·.16)·ΔT).
  2. Air: decay to ambient by 2%/tick, top row pinned; buoyant temperature swap upward (d > 3, rng < .5).
  3. Otherwise:
     - Move stamp (skip, active).
     - emit_temp pull (¼).
     - Soak boil.
     - melt → freeze (rng < .2) → boil (p = clamp((T − b)/30, .04, 1), else T = (T − b)·.6 + b) → condense (.05) →
       shatter (maxΔT > (1 − brittle)·400, .1). Causes 3/4/5/6/17.
     - Burning: needs an oxidizer gas neighbour; ignite life = (r·.6 + .7)·(max(fuel, soakfuel ? 2 : 0)·60) + 1.
       Flame/smoke spawn into air with rng < .3, smoke when rng < smoke_rate.
     - Corrosion/sanctity: amt·.6 chance; dmg = max((int)(amt·40/max(hard, .05)), 1); cost 10 (sanctity 30); fumes .35.
     - Porosity: absorb a liquid neighbour (+160, cap = porosity·255, rng < .15); wick (rng < .2, half the difference).
     - Lifetime decay; charge heating charge·(1 − cond)·.03/max(hc, .05); movement; hot shade refresh.
- Movement:
  - Powder and liquid: fall ≤ min(fall + 1, 4) cells; diagonals (liquid always, powder if rng < slide).
  - Liquid spread (rng ≥ viscosity) up to reach = 1 − (int)((1 − visc)·−3) cells, needing a drop, a liquid above, or a
    liquid below with no liquid under the target.
  - Gas: r < .75 → vertical by buoyancy vs material 0, then a random sideways diagonal; r > (lifetime ? .45 : .93) → sideways.
  - A move swaps every array except charge and stamps both cells; cause built → moved.
- Charge solve:
  1. Clear the last energized cells and arcs.
  2. Seed each live source at clamp((int)power, 1, 255).
  3. Discharges sample 48 random offsets (±6) with rng = tick·0x2c9277b5 + 1 and pick the minimum len − cond·4,
     else heat the cell by power·2.
  4. Bucket flood from 255 down: neighbour level L − (int)((1 − c)·22) − 1 for c ≥ .05.
     - At L ≥ 141, 1/16 chance of a jump of 2..4 cells through gas to c ≥ .3 (L − 30k) with an arc.
     - At L > 60, 1/90 chance of a spark arc into air.
     - Cap at 250000 energized.
- Meshes: quads indexed [b, b+2, b+1, b, b+3, b+2]; UV (−1,−1), (1,−1), (1,1), (−1,1).
  - liquid: per liquid cell, faces toward gas (or another liquid on top). Top 0.82 unless liquid above.
    UV = (emission, clamp((T − amb)/1200)), UV2 = (style, charge/255). Surface "liquid".
  - gas: 2×2×2 blocks; alpha scale clamp(life/(lifetime·60)·1.6, .15, 1). Surfaces "blend" (style ≠ 1,
    alpha min(Σa/8·1.6, 1), UV2.x = (n/8 + 1)·scale·1.6) and "add" (style 1, min(Σa/8·2, 1), (n/8 + .9)·scale·1.5).
    UV2.y = (h & 255)/2550 + mean emission.
  - field: max intensity in each 2×2×2 block, then a quad at the block corner + 1 with UV2 (scale·1.1, 1).
    - temperature: |d| > 8 → min(|d|/600 + .2, 1), heat ramp at clamp(d/2000 + .5).
    - charge: c/255. soak: s/255. integrity: 1 − i/255 + .2.
    - activity: .25 when the brick is awake, the cell is air and (x + y + z) % 16 == 0.
- get_lights: bricks with w > .5, sorted with SortArray (w descending), pos = Σp/w, colour = Σc/w with alpha 1, energy w.
- start_step/finish_step: the reference steps on a worker thread; the port steps synchronously in start_step
  (same results). step_ms is wall-clock and excluded from the dumps.
- Dump note: `dump_matter.gd` writes floats in the summary as exact bits. The fork and stock beta5 print some doubles
  differently: 1075.096923828125 is "…812" vs "…813".

### Transcendentals
The fork uses MSVC UCRT `atan2f`, `sinf`, `cosf` and `asinf`. We call `ucrtbase.dll`'s versions at runtime for bit parity.

## Pixel parity
`harness/parity_batch.py`: for each of the 84 views, 2 reference captures + 1 of ours, all with `--fixed-fps 30`.
- Particles and critters are nondeterministic, so ours is scored against the reference's own run-to-run floor.
- Overview at tod 12: floor 75.2% identical pixels vs ours 76.0% (mean diff 0.70 vs 0.74).

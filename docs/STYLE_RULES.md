# REALM: Living World — Content Style Rules

Every content generator follows these rules: buildings, interiors, dungeons, flora, NPC looks, POIs and dark places.
The rules come from the reference builders (`reference/game/world/*.gd`, `reference/game/shaders/*`), which are the fidelity bar.
Code references use `file:line`. Paths are relative to `reference/game/world/` unless they say otherwise.

**Binding context:** GAME_PLAN §2 (the core bet), §4.11 (content generation) and §8 (owner decisions).
The tone (§8 #3) is **whimsical fantasy visuals with dark-fantasy places and events in contrast**.
- Palettes and builders stay warm and charming.
- Dark content is a **place and event layer**, never a global grimdark filter.
- `content.gore` = `off | low | full`, default `low` (§9).

**The one rule above all.** Generators **choose and combine operations**. They never draw raw voxels.
- An operation is a reference routine lifted unchanged, such as `_wall`, `dress`, `torch` or `bed`, or a new routine written to these rules and reviewed against them.
- A plan is data. Voxels come only out of operations.
- This is how generated output stays at the reference's quality (GAME_PLAN §2).

---

## 0. Determinism and configurability (applies to everything below)

| Rule | Source |
|---|---|
| All variation comes from position or seed hashes (`VoxelVolume.hash3`, `value_noise`, `fbm`) or from `Flora.rnd(s, k)`. No builder calls `randf()`. | `flora.gd:20-21`, `voxel_palette.gd:274-283` |
| Content code draws through `rng.stream(purpose)` and reads distribution parameters through `Knobs.get(key)` (§5.3). Raw `randf/randi` fails CI lint. | GAME_PLAN §5.3 |
| Per-instance variety is keyed off a stable seed, e.g. `s = cx * 92821 + cz * 68917`. The same site and seed must give the same voxels in any load order (chunk-invariance, GAME_PLAN M1 exit). | `region_builder.gd:249` |
| Every random choice listed in this document as "generator-chosen" is a knob with a sane preset. Use `content.variety` as the master jitter scale, plus the specific knobs in §10. | owner decision "everything RNG configurable" |

---

## 1. Scale conventions

**1 voxel = 1/16 m = 6.25 cm** ("Barony scale", `slice_builder.gd:4`). `VOXEL := 1.0 / 16.0` in `actors/voxel_npc.gd:15`, `scenes/dungeon/dungeon.gd:8` and `scenes/dungeon/dungeon_door.gd:8`.
Critters use finer grids: rat 1/64, bat 1/128, bug 1/160 (`actors/critters/critter_models.gd:19-21`).

**Detail follows importance (owner decision, 2026-12-16; replaces "people may not use finer grids").** The owner: "not
every voxel has to be the same size/detail, people and faces should be more detailed/graphically compelling, alongside
weapon models and other important aspects; current weapons look too bulky and awkward, they should retain their stylistic
nature but be more natural and aesthetically pleasing." So:

- 1/16 m stays the grid for buildings, large props and dungeon craft; terrain keeps its 0.25 m macro voxels.
- People, faces, hands, weapons, shields, worn gear, mounts and hero props use finer grids (1/32 to 1/64 m, finer where
  a thing is held near the camera). The exact sizes are chosen from renders in the game and recorded here as they land.
- **Voxels are the base, not a limit (owner decision, 2026-12-16, later the same day).** The owner: "Not everything has to
  be blocky/voxel; things like horses should be more Minecraft akin, and creative liberty should be exercised with this
  concept where ever applicable; the goal is ultimately visual fidelity, enjoyable gameplay, and stylistic graphics on a
  voxel base (but not restricted, like how faces/weapons have finer detail)." Choose the construction per subject:
  - terrain and buildings: coarse voxels, as now;
  - faces, ornament, carved relief: fine voxels, with painted pixel detail where it looks better;
  - horses, deer, wolves, livestock: clean jointed box models with painted pixel coats, of our own design;
  - blades, bows, hafts, curved shields, wheels, hair, cloth, rope: angled, tapered or low-poly forms where a stepped edge
    looks clumsy;
  - water, mist, smoke, flame, sky: whatever shader or form looks best.
- What holds the mix together: one palette and one light, crisp flat or gently graded planes, matte surfaces, painted
  texels on a visible grid with nearest filtering, and even detail between things of the same importance. No photo
  textures, no glossy plastic smoothness. Test: it belongs in the Belorgard square beside a cottage and a villager.
- Where an older rule in this file says voxels only, for a subject listed above, this section wins.
- Finer detail buys truer proportion, silhouette and expression, not noise: large calm areas, detail where the eye goes.
- Real proportion first. A sword blade is about 4 to 6 cm wide and under 1 cm thick, not three 6 cm voxels.
- **Chosen for held gear (weapons lane, 2026-12-17, by eye from `docs/prod/weapons/concept.png`): faceted blades, axe bits,
  hafts, bow limbs, staffs and shield faces, with guards, pommels, bosses and ornament carved in voxels of 1/96 m (shields
  1/64 m); windings, grain and heraldry are texels of the same size.** At 1/32 m a blade is still a plank; at 1/64 and 1/96 m
  voxels alone leave sawn axe edges, beaded bows and ragged staffs at 3 m, where the faceted ones keep a clean line.
  Parts come from `data/combat/voxel_gear_forms.json` (`tools/gear_grids/README.md`).
- Cost stays bounded: one mesh and one material per figure and per held item, and a coarser mesh at distance.

### 1.1 Grids

| Grid | Voxels | Metres | Where |
|---|---|---|---|
| Overworld frame bay (post pitch) | **16** (2-voxel post + 14-voxel bay) | 1.0 | `cottage_builder.gd:19`, `region_structures.gd:7` (dock piles, fence posts) |
| Dungeon bay (one Barony tile) | **32** | 2.0 | `dungeon_builder.gd:13`. Tunnel frames stand one bay apart (`:499-525`). |
| Inn/dungeon half-timber panel | 28–36 | 1.75–2.25 | `dungeon_kit.gd:447` (default 36), `inn_rooms.gd:55` (28) |
| Ceiling beams (dungeon rooms) | every 22–26, 5 × 7 section | ~1.5 | `dungeon_kit.gd:45-50`, `inn_rooms.gd:56, 88` |
| Floor/ceiling boards | 6 wide; runs 30–60 long | 0.375 | `dungeon_builder.gd:207-214, 247-254` |
| Flagstones | rows of 22; slabs 20–33 long | ~1.3 | `dungeon_builder.gd:217-227` |
| Chapel flags | rows of 16 × 18 | 1.0 × 1.1 | `dungeon_chapel.gd:129-139` |
| Overworld ashlar | 3-voxel courses, 6-voxel blocks | 0.19 × 0.375 | `masonry.gd:8-14` |
| Chapel ashlar | 7-voxel courses, 14-voxel blocks, offset 7 | 0.44 × 0.875 | `dungeon_chapel.gd:146-152` |
| Dungeon hearth stone | 8-voxel courses, 12-voxel blocks | 0.5 × 0.75 | `dungeon_kit.gd:65-71` |
| Cobble walls (Voronoi) | cell 11 (walls), 15 (rock ceilings) | ~0.7–0.9 | `dungeon_builder.gd:136-157, 184, 256` |

### 1.2 Storey and opening dimensions (cottage, wall-local `h` above the floor line)

| Element | h range | Height | Source |
|---|---|---|---|
| Stone plinth | −6..6 | 0.8 m (0.44 m above floor) | `cottage_builder.gd:17, 115-119` |
| Sill beam | 7–8 | 2 vox | `:16, 164-165` |
| Lower panel (windows, braces) | 9–23 | 15 vox | `:15` |
| Window glass | 12–23 | 0.75 m; 3 lights, mullions at bay-local u = 4, 9 | `:176-177` |
| Mid rail (window heads) | 24–25 | 2 vox | `:14, 178-179` |
| Upper panel, central stud pair at u = 6, 7 | 26–40 | | `:13, 180-181` |
| Door opening | ~5–32 | **28 vox = 1.75 m**; clear width 12 = 0.75 m between flush jambs | `:116, 170-174` |
| Door head beam | 33–34 | | `:170-171` |
| **Wall plate (storey height)** | **41–42** | `PLATE = 42` = 2.625 m | `:12, 20` |
| Eave overhang / verge / thatch | 7 / 5 / 4 | 0.44 / 0.31 / 0.25 m | `:21-23` |
| Roof pitch | rises 1 per voxel out from the eave (45°), apex = `wall_top − 3 + k` | | `:94-96` |

The reference cottage is **4 × 3 bays** (65 × 49 voxels, `slice_builder.gd:11`).

**Interiors.**
- Inn guest rooms are `HEIGHT = 44` (`inn_rooms.gd:15`).
- Dungeon doors are 20–22 wide × 40 tall (`dungeon_prison.gd:173-175`, `dungeon_inn.gd:260`). The cellar door is 14 × 30 (`dungeon_undercroft.gd:144`). The entrance door is 28 × 40 (`dungeon_builder.gd:536-548`).
- Door leaf thickness is `THICK = 3` (`door_builder.gd:12`).

**Furniture.**

| Piece | Size | Source |
|---|---|---|
| Seat (bench, stool) | top at 8–9 | `dungeon_kit.gd:530-559` |
| Table | top at the caller's `top_h` (~14) | `dungeon_kit.gd:514-527` |
| Bed | mattress top 8, posts 11/18, headboard to 16 | `bedroom_kit.gd:17-52` |
| Single bed | 18 × 32 | `inn_rooms.gd:58` |
| Four-poster | 28 × 34, canopy 44 | `inn_rooms.gd:97`, `bedroom_kit.gd:89` |

**Tunnels and halls.**
- Tunnels are 48 wide × 56 tall (3 × 3.5 m). Crawls are 18 tall (`dungeon_builder.gd:15-19`).
- The reference hall is 240 × 168 × 200 (`:14`).
- Hanging strands stop `HEADROOM = 30` above the floor (`dungeon_life.gd:12`).

### 1.3 Human proportions (Barony "big head, stout body")

The villager grid is **13 W × 26 H × 8 D** (`villager_builder.gd:7, 18`). The parts follow Barony's part sizes (`:3-5`):

| Part | Box (x × y × z) | y-span |
|---|---|---|
| Legs (2) | 3 × 9 × 5 | 0–8 (boots 0–1, cuff 2) |
| Torso | 11 × 11 × 6 | 8–18 (hem 8, belt 9–10) |
| Arms (2) | 2 × 8 × 4, **overlapping the torso's outer column** | 10–17 (hand 10–12, cuff 13) |
| Head | 7 × 8 × 7 | 18–25 |

- The head is **8/26 ≈ 31 %** of standing height (about 3.25 heads tall). That ratio *is* the charm. Generators may jitter parts **±1–2 voxels** (GAME_PLAN §4.11) but must keep head ≥ 28 % of height.
- A standing adult is 26 voxels (1.63 m). Doors are 28–40 tall, so they read as cosy and low, never cavernous.
- Inn rooms are about 1.7 figures tall.
- The "people" builders go further: they are bigger-headed and stouter.
  - Patron head volume: 24³. Head ellipsoid radii: 5.3 × 5.6 × 5.0 × girth (`patron_builder.gd:13-18, 145`).
  - Recipe `girth`: 1.0 normal, 1.2 stout, 0.85 thin (`:7`).
- The figure faces **+z**. The centre line is x = 6. Hands and head are separate parts, so they can animate (`character_kit.gd:1-5`).

---

## 2. Frame-first construction

> "The frame is the design: every wall is a row of 14-voxel bays between 2-voxel posts … Openings are assigned to bays, so every opening is bounded by real timbers." (`cottage_builder.gd:5-7`)
> "Each designed frame-first: a structural grid (posts, bays, courses, ribs) is laid out before any voxel, and every feature is placed on that grid." (`region_structures.gd:3-4`)

**R2.1 Grid before voxels.** Every built thing first declares its structural grid: bay pitch, courses, rib spacing and post lines. Footprints snap to it, and openings and features are placed **by bay index**, never by free coordinates.
- Examples: cottage bays (`cottage_builder.gd:99-100, 108-111`), dock "five 16-voxel bays of piles" (`region_structures.gd:70-79`), fence posts every BAY (`:275-279`), tunnel frames every 32 (`dungeon_builder.gd:509`), crypt pillars every 32 (`dungeon_chapel.gd:565`), chapel tie-beams every 32 (`:45`).

**R2.2 Bay tokens.** A wall is an array of tokens, one per bay: `window | door | brace_l | brace_r | plain` (`cottage_builder.gd:53-58`).
- Generators emit token arrays (the facade solve, GAME_PLAN §4.11). They do not edit cells.
- New tokens such as `oriel`, `shutter`, `boarded`, `arch`, `shopfront` or `burnt` are new cases in `_wall_cell` and must keep the post/sill/rail/plate skeleton.

**R2.3 Every opening is framed.**
- Door: flush jambs, a 2-voxel head beam and an upper stud pair (`cottage_builder.gd:169-174`).
- Window: sill beam, mid-rail head and mullions (`:175-177`).
- Dungeon door: a 3-voxel timber surround whose outer layer steps proud (`dungeon_kit.gd:496-503`).
- Gaol arch: voussoirs and a proud keystone (`dungeon_builder.gd:641-690`, `:664`).
- An unframed hole in a wall is only allowed as **damage** (§6).

**R2.4 Braces near corners.** `brace_l` and `brace_r` sit in the end bays and lean toward the corner posts (`cottage_builder.gd:54, 57-58, 182-186`).
- Inn half-timber braces go in every other panel (`dungeon_kit.gd:470`).
- Tunnel frames get nine-step knee braces (`dungeon_builder.gd:516-518`).

**R2.5 Carve → dress → frame → kit → set pieces → life.** This is the dungeon build order (`dungeon_builder.gd:39-77`).
- Interiors are hollowed first, so walls can recess glass into them (`cottage_builder.gd:48-51`).
- Life (moss, seeps, drips) goes on **last**, on finished stone (`dungeon_builder.gd:77`, `dungeon_life.gd:1-6`).
- Grates that break through ceilings come after everything they cut (`:75`).
- Generators keep this pass order.

**R2.6 Built vs dug.**
- Built masonry is coursed ashlar with recessed joints, big flags and plank or vaulted ceilings (`dungeon_chapel.gd:106-127`).
- Dug rock is cobble walls, trodden dirt floors and rock ceilings (`dungeon_builder.gd:612-636` `finish`).
- An era layer (§7.3) is read through this contrast.

---

## 3. Palette rules

### 3.1 Groups, not colours

- Colours are authored in **sRGB hex**, stored linear (`voxel_palette.gd:5, 250`).
- Content refers only to **groups** (`&"oak"`, `&"plast"`) and **shade indices**, never to an RGB value or a raw id. This makes the 16-bit global-ID migration (GAME_PLAN §2 caveat 2) transparent.
- Each group has **1–6 hand-picked shades**, typically 3–4 (`:56-243`).
  - 1 shade: accents (`mortar`, `ligger`, `lamp`, `chalk`).
  - 5–6 shades: large natural masses (`grass`, `oakleaf`, `pine`, `litter`).
- **New groups follow the same budget.** The per-kit limit was 255 entries (`:3-4`). The global table is 16-bit, but one meshed section must still fit 8 bits.
- **Shade order is part of a group's contract.** The order varies by kit and must be declared.
  - `character`: index 0 = lit, rising toward shadow. CharacterKit and VillagerBuilder index this way (`character_kit.gd:28-31`, `voxel_palette.gd:98`).
  - Dungeon furnishings run dark → light (`voxel_palette.gd:177`).
  - Overworld natural groups are unordered and picked by hash.
  - New ramps must declare `order: lit_to_dark | dark_to_light | unordered` in `materials/*.json`.
- **Append, never insert.** Palette ids are assigned in `_add` order (`:245-252`). Inserting a group renumbers every later id and breaks every golden. New groups go at the end of their kit, or into a new kit.
- NPC colours come **only from curated ramps**, at most about 6 groups per figure (GAME_PLAN §4.11). Skin tone moves *along* the `skin` ramp (index + 1, `patron_builder.gd:147-155`). It is never tinted.

### 3.2 Picking shades

| Function | Use for | Behaviour | Source |
|---|---|---|---|
| `pal.pick(g, x, y, z)` | discrete things: planks, pebbles, cobbles, flora, small items | per-voxel hash | `voxel_palette.gd:274-276` |
| `pal.ppick(g, x, y, z, sc)` | broad surfaces: plaster (sc 8), litter (6), sand (6), mud (5), standing stone (3), shaft rock (4) | value-noise patches + 0.35 per-voxel jitter: painterly | `:280-283`, `cottage_builder.gd:90-91`, `region_builder.gd:209-213` |
| `_timber(x, y, z, vertical)` | frame timber | grain along the member: vertical streaks over 5-voxel runs, horizontal over 5 × 5; 3 shades weighted 25/63/12 % | `cottage_builder.gd:80-83`, `region_structures.gd:39-42` |
| `box(..., &"dtimber"/&"dplank")` | dungeon timber | **each piece its own tone**, grain lines along the long axis, a 2 % knot or check | `dungeon_builder.gd:85-105` |
| `line_shade(along, across, board, seg)` | boards | board-level base shade, grain lines, 1.5 % dark knot | `:114-119` |
| `Masonry.ashlar / voussoir` | coursed stone, arches | running bond, single dark mortar | `masonry.gd:8-22` |
| `cobble(u, v, size)` | rubble walls, rock ceilings | Voronoi stones: (distance to joint, stone id) | `dungeon_builder.gd:136-157` |

**Shade-jitter rules.**
- **J1** Jitter only darker. "Lighter jitter reads as specks" (`villager_builder.gd:43-45`). Random darkening is capped at about 10 % of voxels (hash > 0.9). Stone edges darken (`dungeon_builder.gd:191-192`).
- **J2** Seams, joints and gaps use **one dark accent**: `dark` `#1c140c`, `mortar`, `dmortar` or `lead`. Every 5th wainscot board (`dungeon_kit.gd:38-39`), board seams every 6 (`dungeon_builder.gd:210, 250`), crate bands every 4 (`dungeon_kit.gd:166-167`).
- **J3** Make a deliberate course or line every N. Thatch has a dark course every 5 steps (`cottage_builder.gd:263-266`). Farm rows repeat every 5 (`region_builder.gd:211`). Crop ridges sit at `posmod(z, 5)` (`region_structures.gd:245`).
- **J4** Each piece gets its own tone, so adjacent boards and blocks differ. Never shade a whole surface with per-voxel noise alone.
- **J5** Accents are single voxels in a contrasting group: a brass buckle (`villager_builder.gd:105-106`), ring pull and strap hinges (`cottage_builder.gd:197-201`), the coping stone `ashlar[3]` (`region_structures.gd:225`), a gold book band (`dungeon_kit.gd:332-333`).

### 3.3 Surfaces (the material's reaction to the world)

The surface kind is UV.y in the mesh (`voxel_palette.gd:14-16`): `MATTE, LEAF, STONE, WOOD, METAL, GLASS, SOIL, CLOTH, SKIN, MUD, GRASS, HANG, SEEP`.
- It is set **per group** in `SURFACE` (`:18-50`). Unknown groups default to MATTE.
- It drives wetness response through `WET[13]` (`shaders/voxel.gdshader:33-47`):
  - soil darkens to 0.55 and never shines;
  - stone goes to 0.84 with sheen 0.45;
  - wood goes to 0.70 and stays matte;
  - cloth goes to 0.68.
- HANG swings at the tip (`:56-68`). SEEP gets a creeping water slick (`:121-131`).

**Every new group must declare a surface.** Pick the one that matches the *material*, not the colour: `paint`, `belt` and `boot` are WOOD; `plast` is STONE; `thatch` is CLOTH (`voxel_palette.gd:26-28`). A MatterSim material also maps to its surface.

### 3.4 Sway and glow

- **Sway** is set per group: 1.0 for grass, fern, reed, flower, wheat and tuft; 0.6 crop; 0.5 leaf, oakleaf, birchleaf and autumn; 0.4 bush; 0.35 pine; `HANG_SWAY = 0.95` for hanging moss and roots (`voxel_palette.gd:17, 61-66, 139-160, 221-222`).
  - The mesher weights each voxel by how many swaying voxels stand under it, capped at 4, so feet stay put (`shaders/voxel.gdshader:57-59, 78`).
  - Only plants and hanging strands sway. **Structure, cloth and props never sway.** Banners and laundry need a separate animated mesh, never palette sway.
- **Glow** is unshaded and blooms at night (`shaders/voxel_glow.gdshader:2-9`). The glow groups are `glass, lamp, pane, fungus, ember, elixir, cateye, lens, coldlamp, stained, hot, crystal`.
  - Glow is for **small light-bearing cores**: a 3 × 3 × 4 lantern core inside an iron cage (`dungeon_kit.gd:222-237`), one ember voxel on a candle or torch tip (`:438`, `dungeon_builder.gd:414`), and window panes.
  - Never use glow on large surfaces.
  - A glowing voxel that represents a light source pairs with an **anchor** (§5.2). Decorative glow can go without one, e.g. the 14 % "odd bottle that glows" (`dungeon_kit.gd:421`, `voxel_palette.gd:182`).

---

## 4. Depth, silhouette and wear (why it reads at 1/16 m)

| Rule | Detail | Source |
|---|---|---|
| **D1 Proud timbers** | Frame timbers fill wall layers d = 0 and d = +1, so they stand **one voxel proud** of the plaster | `cottage_builder.gd:6-7, 122-125` |
| **D2 Recessed glass and doors** | The outer layer is air and the pane or leaf sits at d = −1: 2 voxels of relief from timber face to glass | `:128-135` |
| **D3 Flush jambs** | Thin door jambs stay flush (d = 0 only), so the heavy frame reads against a light one | `:126-127` |
| **D4 Proud corners** | Outer corner posts and plinth add a diagonal voxel at each corner | `:59-61` |
| **D5 Projecting sills and boxes** | Window sill projects 2. Flower box projects 3 with planted tops (40 % leaf, 38 % flower, 20 % taller) | `:142-158` |
| **D6 Overhangs** | Eave 7 and verge 5. Rafters show under the eave every half bay. Barge boards sit under the verge. | `:247-276` |
| **D7 Roof crest** | Ridge raised 1–2 with a scalloped lower edge (`x mod 6 < 3`) and crossed hazel liggers | `:277-291` |
| **D8 Profile changes** | Chimney: a wide breast (half 7, depth 8), weathered shoulders that step in, a slim flue, a corbelled cap +1 | `:295-323` |
| **D9 Raked joints** | Cobble joints are carved back one voxel, with mortar behind them. Ashlar joints are recessed the same way. | `dungeon_builder.gd:184-189`, `dungeon_chapel.gd:151-155` |
| **D10 Proud rails and keystones** | Wainscot rail (`dungeon_kit.gd:34-35`); half-timber posts and beams (`:473-474`); keystone (`dungeon_builder.gd:664`); door surround (`dungeon_kit.gd:503`) | |
| **D11 Uneven floors** | 22 % of flagstones sit a voxel proud (`dungeon_builder.gd:226-227`). Tunnel floors have a worn centre path with stones trodden in (`:229-240`). | |
| **D12 Chamfers and rounding** | Pillar corners are chamfered (`ex + ez < 2`, `dungeon_builder.gd:318-319`). Body parts lose their triple-edge corners (`villager_builder.gd:55-59`). The head narrows at the jaw and crown (`:145-150`). | |
| **D13 Organic forms from fills** | Flora and soft goods use `fill_taper`, `fill_blob` and `fill_cone` with noise, never boxes. Blobs are squashed (oak crown y = 0.66 r) and noise-edged (0.28–0.4). | `flora.gd:34-50, 89` |
| **D14 Lean and imperfection** | Tree lean of ±4 (`flora.gd:29`). Stones taper and have a fallen member (`region_structures.gd:450-458`). Boards are staggered a voxel at the ends (`:89-91`). Collapse posts lean in (`dungeon_builder.gd:820-829`). | |
| **D15 Story wear** | Plaster patches fallen to show stone where noise > 0.78 (`dungeon_kit.gd:476-478`). Damp streaks under vaults (`dungeon_chapel.gd:159-160`). A darker plinth course (`:161-162`). Moss rising from the floor where noise·14 − height > 4 (`dungeon_builder.gd:194-197`). | |

**Silhouette test.** Every generated building must break its bounding box on at least three axes in profile, for example roof overhang, chimney, porch, jetty or lean-to, before interior work is accepted. The cottage does it with eave, verge, chimney, steps and lantern bracket.

---

## 5. Lighting and atmosphere conventions

### 5.1 Light kinds (data, pooled)

All sources are data handed to a fixed pool. The pool holds 16 lights, 1 casts shadows, and sources fade out by 70 m (`rendering/light_pool.gd:1-23`).

| Kind | Colour | Energy | Range | Flicker | Day fraction |
|---|---|---|---|---|---|
| FIRE | `#ff8a3a` | 2.6 | 8 | 0.18 | 0.45 |
| LAMP | `#ffc46e` | 1.8 | 6 | 0.04 | 0 |
| WINDOW | `#ffb860` | 0.9 | 4 | 0.02 | 0 |
| TORCH | `#ff9446` | 2.2 | 7.5 | 0.14 | 1 |
| FUNGUS | `#3fe6c4` | 0.7 | 3.5 | 0 | 1 |
| COLD (gaol) | `#a6d9c4` "pale, sickly" | 2.6 | 11 | 0.03 | 1 |
| STAINED | per source | 2.2 | 10 | 0 | 1 |

**L1 Warm means safe; cold or green means wrong.**
- Homes, inns and guardrooms use warm FIRE, LAMP and TORCH light.
- The gaol's cell block switches to COLD (`dungeon_prison.gd:3-5`).
- Fungus is the only natural cool glow.
- New dark places pick COLD, FUNGUS or no light. New warm places pick from the warm kinds. Add new kinds (e.g. `PYRE`, `WITCHFIRE`) to `LOOK`, never as ad-hoc lights.

**L2 Daylight as a set piece.** The hall shaft and the altar crack are both single leaning chimneys of daylight, aimed along `LIGHT_DIR` (`dungeon_builder.gd:26, 268-294`, `dungeon_chapel.gd:209-229`).
- Where the light lands, life grows: moss, ferns and tufts (`dungeon_builder.gd:477-494`). Ledges that see the sky turn green (`:289-292`).
- Use at most 1–2 per dungeon, and place them over something meaningful (an altar or a landing).

**L3 Dungeon base.** Background `#040509`, ambient `#2c3a56` at 0.4, volumetric fog density 0.008 (`scenes/dungeon/dungeon.gd:149-165`). Darkness is blue, never black-brown.

**L4 Overworld.**
- Time-of-day keys run the sky, fog and sun (`rendering/atmosphere.gd:8-29, 209-282`).
- Fog uses aerial perspective 0.75 and a low height mist (`:79-92`).
- Overcast goes "cool teal-grey, **never flat grey**, keeps a hint of the hour's colour" (`:284-290`).
- Motes sparkle only inside light (`shaders/mote.gdshader:2-3`).
- Leaf translucency lights the canopy rims (`shaders/voxel.gdshader:148-155`).
- Biome palettes tint within these systems. They never replace them.

### 5.2 Anchors are the contract with the scene

Builders place voxels **and anchors**, and the scene brings the anchors to life.
- Dungeon anchor keys (`dungeon_builder.gd:35-36`): `torches, braziers, fungus, lamps, candles, hearth, shaft, sky, door, doors[], steam, cold, stained, water, drips, patrons, skeletons, seeps, roosts, rats, webs, flies, bugs` plus NPC slots.
- Overworld anchors: `windows` (a light 6 voxels outside each lit window, `cottage_builder.gd:138-141`), `apex`, `chimney` (smoke), `lamp`, `lamps`, `dock`, `bridge`, `fall_top/base`.

**Rules for generators.**
1. Every light-bearing kit piece appends its anchor: torch (`dungeon_builder.gd:415`), candle (`dungeon_kit.gd:439`), lantern (`:238`) and cold lantern (`:641`).
2. Creatures are anchors, not voxels. Rats (`dungeon_kit.gd:645-646`), webs ≥ 6 keep a spider (`bedroom_kit.gd:546-547`), and skeletons are pose records (`dungeon_chapel.gd:637-641`).
3. Every skeleton or corpse piece anchors flies (`dungeon_kit.gd:695`).

---

## 6. What makes it charming (the whimsy layer)

These are the reference's recurring moves. A generated room or building is **not done** until it has used several of them.

1. **Every room tells a story.** Each inn room is its own story, set by the occupant's wealth and kind: pauper, gilded or adventuring company (`inn_rooms.gd:3-11`). Every cell in the gaol "tells a story" (`dungeon_prison.gd:7`). Generators pick a **story tag** from the occupant's traits and history, and the kit recipe follows from it.
2. **Evidence of someone just here.**
   - A sock left on the bed (`inn_rooms.gd:59`).
   - A card game left mid-hand (`dungeon_prison.gd:3`).
   - A folded note on the penitent's bench (`dungeon_chapel.gd:406`).
   - A chair facing the viewer, a wardrobe left ajar, boots fallen over (`bedroom_kit.gd:210, 321, 608`).
   - "Somebody still lights the candles" (`dungeon_chapel.gd:21-22`).
3. **Small life.** A sleeping cat with a white chin (`dungeon_kit.gd:77-99`), a mouse hole with its mouse (`bedroom_kit.gd:522`), a sleeper with bare feet poking out (`:148-150`), a stuffed bird in a cage (`dungeon_kit.gd:292-297`), and rats, bats and moths as anchors.
4. **Density at hand height.** Shelves are filled with `item()` runs: bottles, jars, books with gold bands, scrolls, skulls, coins, clocks, scales, ledgers and bells (`dungeon_kit.gd:303-417`). Things hang from beams: herbs, garlic, fish, pots and lanterns (`:241-297`). Default `content.clutter` must reproduce this density. Low clutter removes items, never structure.
5. **Things placed slightly wrong.** A knocked-over chalice (`dungeon_chapel.gd:481`), slid pews (`:448-457`), a fallen candlestick (`:420, 425-426`), an axe bitten into the block (`region_structures.gd:383-387`), a gate swung open (`:282-284`), a heap of torn curtain (`dungeon_chapel.gd:402-405`).
6. **Craft details at the 1–2 voxel scale.** Leaded diamond quarries (`cottage_builder.gd:191-194`), strap hinges and a ring pull (`:197-205`), a painted strake on the rowboat (`region_structures.gd:152`), signpost arrows with painted bands (`:422-436`), the stitched patchwork quilt (`bedroom_kit.gd:65-71`), a damask motif (`inn_rooms.gd:151-176`).
7. **Wealth ladder in materials, not size.** Pauper: patchwork, rag rug, chamber pot. Gilded: damask over panelling, silk with a gold hem, a gilt mirror. Company: bare rock shored with timber, kit and loot (`inn_rooms.gd:3-11, 49-115`).
8. **Flowers, moss and green in the stone.** Flower boxes on every window bay (`cottage_builder.gd:142-158`), moss skirts at pillar feet (`dungeon_builder.gd:333-336`), mossy log tops (`flora.gd:180`), berries on 40 % of bushes (`:115-122`), white-spotted red mushroom caps (`:152-153`).
9. **Warm and cold side by side** (§7.1).

---

## 7. The dark-fantasy layer

### 7.1 Contrast rules (derived from the reference)

- **C1 Dark is a place or an event, never a filter.** Overworld palettes stay warm. Dark places use their own kit groups (`dcobble, drock, cstone, dmoss, rag, bone, stain, coldlamp, dwater`, `voxel_palette.gd:163-225`) and their own light kinds (L1).
- **C2 Every dark place keeps one warm, human or funny detail.**
  - A goblin priest reads to his empty pews (`dungeon_chapel.gd:533-536`).
  - A squatter's camp in the crypt (`:614-634`).
  - The warm guardroom before the cold block (`dungeon_prison.gd:3`).
  - A skull candle on a shop shelf (`dungeon_kit.gd:351-366`).
- **C3 Every charming place may hold one sinister note.** The scarecrow has dark-voxel eyes (`region_structures.gd:311-312`). There is garlic on the beam (`dungeon_kit.gd:253`). A fallen standing stone lies by an altar slab (`region_structures.gd:450-471`).
- **C4 Decay and defacement over gore.**
  - The saint's face is chiselled off (`dungeon_chapel.gd:486`). The stained glass is "mostly shards" (`:503-528`).
  - The altar cloth is torn (`:473`). The bricked-up door has been broken open (`:366-384`).
  - Niches hold rag shrouds over bones, sealed plaques, or are broken open (`:648-676`).
- **C5 Implication over display.**
  - Torture is shown by idle instruments: a rack with ropes, a chair with cuffs, irons in the coals (`dungeon_prison.gd:441-492`).
  - The only blood is **dried floor staining**: the `stain` group, 2 shades (`#3a1410`, `#521c14`), laid in noise patches where noise > 0.66, around the rack and drain (`:463-466`).
  - Gibbet cages hang "with something long dead inside" (`:283-289`).
  - Skeletons are slumped or hung by the wrists (`dungeon_kit.gd:667-695`, `skeleton_builder.gd:1-6`).
- **C6 Bones are architecture.** The ossuary wall is a 6 × 6 skull grid with sockets and long-bone courses (`dungeon_chapel.gd:594-612`). Skulls sit in channel alcoves (`:710-711`). They are built with the same grid discipline as masonry.
- **C7 Darkness has a lit route.** The reference's dark places always offer a readable light path: torch pairs at the arch (`dungeon_builder.gd:638-640`), cold lanterns on chains, fungus clusters. "Every join comes out somewhere quiet" (`dungeon_chapel.gd:25-27`). Never leave pitch-black navigation without a stated reason.

### 7.2 `content.gore` levels (binding: §8 #3)

`content.gore` governs voxel content and is the only gore knob; combat reads it for gibs (GAME_PLAN §4.6 was updated in the M0 review to drop the old `combat.gore` name, so no alias is needed). Level `low` is **the reference's own level** and the default.

| Content | `off` | `low` (default = reference) | `full` |
|---|---|---|---|
| Bones, skulls, ossuaries, skeletons (slumped, hung) | yes. They are tone, not gore. | yes | yes |
| Dried stains (`stain`, ≤ 2 shades, noise patches, floors only) | replace with `seep`/`ddirt` darkening | yes, interrogation, gallows foot and battlefield | yes, plus walls and spatter |
| Fresh blood (a new `gore` ramp: 3–4 desaturated deep crimsons, darkest ≈ `#2a0a08`, never pure red, surface SEEP-like wet) | no | no voxels. A combat hit gives a dark puff particle and nothing persists. | yes. Pools in the floor plane, ≤ 1 voxel proud, and they dry into `stain` over game days. |
| Gibbet or cage contents | empty, or a sack and rags | dry remains: bone and rag, no flesh | remains with `NpcLook` clothing and `rag`, flies |
| Gallows | structure and coiled noose. Executions happen off-screen (crowd, then empty rope). | a hanged figure is a hooded or sacked silhouette (`rag`/`canvas`, no face), cut down within a game day | the hanged body keeps its NpcLook (still no face detail beyond the hood) and is left as a deterrent per law |
| Torture rooms | instruments idle, no stains | reference set (C5) | adds fresh stains and a shackled corpse anchor |
| Corpses (battlefield, plague pit, murder scene) | shrouded mounds (`linen`/`rag` blobs) | shrouded or skeletal, crows and flies anchors | open bodies with NpcLook clothing. Voxel gibs on kills (≤ 12 voxels, existing groups + `gore`). Plague pits show limbs. |
| Executions as events | reported in the chronicle only | crowd + scaffold. Camera framing cuts at the drop. | shown |

**Never at any level:** gore on children or child-sized figures; gore in the cosy layer (homes, inns, shops) except as an **event** (a murder scene), which NPCs then clean (event decay, below); saturated red; gore that sways or glows.

**Event decay (remediation, like fire §8).** Event gore is a timed condition. NPCs clean and bury, guards cut down the hanged, crows strip. Each step is visible. Decay rate is `content.gore_decay_days` (preset 3).

### 7.3 Dark POIs and dungeons as first-class generators

- Dark POIs such as gallows, gibbet crossroads, crypts, plague pits, battlefields, cult dens and execution yards are **settlement and biome features**. Each is built frame-first from kit operations and listed in the biome POI tables (§8 #7).
- **Gallows template.** A post-and-beam frame on the 16-grid: 2 posts, a cross-beam, knee braces (R2.4), a platform on the dock's pile/bearer/board pattern (`region_structures.gd:70-94`), steps (cottage step pattern, `cottage_builder.gd:326-335`), a rope via `_line` with sag (`region_structures.gd:52-58`) and a stain patch at the foot (C5). Placement: the market edge or crossroads outside the walls, chosen by law and culture.
- **Dungeon era layers** (GAME_PLAN §4.11). Each layer is dressed in its own style.
  - Built crypt: cstone ashlar, flags, vault ribs (`dungeon_chapel.gd:561-573`).
  - Dug mine: cobble, dirt, plank ceilings, 32-bay frames.
  - Den: squatter camp, bedrolls, fire ring.
  - Joins between layers are visible breaks: a crack widening into a room (`dungeon_chapel.gd:170`), a knocked-through lancet (`:182-207`), a burrow under a collapse (`dungeon_builder.gd:812-819`).

---

## 8. Fire, damage and remediation (owner decision §8 #8)

Damage is a **pass over a finished building**: the ageing and damage pass (GAME_PLAN §4.11, step 6). It applies wear ops, never per-voxel deletion noise.

| State | Ops |
|---|---|
| Scorched | Swap plaster/timber shades toward `char` (matter kit `#1c1612..`). Thatch loses courses from the ridge down. Windows become `dark`. |
| Burnt | Remove infill panels (`plaster` → air), keeping posts and plates as charred `char` (frame-first means **the frame survives**). Roof: thatch gone, rafters remain. An ash floor (`ash`). |
| Collapsed | A rubble kit (cave-in pattern `dungeon_builder.gd:803-818`: `fill_blob` of stone + dirt, one snapped member leaning). |
| Remediation visible | Bucket chains (NPC anchors + `bucket` kit piece), firebreaks (an adjacent building pulled to `Collapsed` deliberately), wetting (VoxelConditions wetness raised; surfaces react via WET, §3.3), scaffolding on rebuilds (a post/rail kit on the bay grid). Rebuilt bays use **fresh** shades (`straw[0]` "fresh-cut", `cottage_builder.gd:259`), so you can read the repair. |

Knobs: `magic.fire_spread_in_towns`, `sim.fire_response` (none/basic/organised) (GAME_PLAN §8 #8).

---

## 9. NPC face, body and clothing construction

**N1 Parts.** Body, head and hands are separate volumes with pivots (`character_kit.gd:1-5`, `patron_builder.gd:13-18`). The head turns, and the hands act.

**N2 Form shading, Barony-style.** Two methods are in use:
- light from `LIGHT = (−0.35, 0.75, 0.55)`, with thresholds dot > 0.5 / > 0.1 / > −0.3 → shades 0..3 (`character_kit.gd:7, 28-31`), used by `_ell` and `_limb`;
- box-face rules (`villager_builder.gd:28-46`): +1 shade for side columns, the back face and the underside, −1 on the central front strip, random only darker.

Both mean **lit from above, front and left**. New parts must use one of them. Flat-shaded parts are rejected.

**N3 Rounding.**
- Drop triple-edge corners (`villager_builder.gd:55-59`).
- Waist taper, rounded shoulder tops and a flared hem (`:91-95`).
- The jaw narrows, the crown rounds and the vertical head edges soften (`:145-150`).
- Fists round off (`:126-127`).

**N4 Face recipe** (villager, front face z = 6, `villager_builder.gd:158-188`):
- a fringe over the brow (hair[1]);
- a brow ridge in skin[2];
- **eyes as white + iris pairs** (`eye[1]`, `eye[0]`), irises inboard;
- a nose bridge skin[1] with a **proud tip one voxel forward** (z = 7, skin[1]/skin[0]: it catches the light);
- a 3-voxel mouth in skin[3];
- beard along the jaw;
- ears at the sides (skin[1..2]).

The patron variant uses a big ellipsoid head: eyes at z = 15 as a 2-tall column plus an inner white, a brow from the hair group, a proud `nose` group (a separate ramp, rosy), a dark 5-voxel mouth, and shut eyes as dark lines (`patron_builder.gd:140-192`).

Generators combine **head parts**: hair_style (`short | long | bald | tied`), beard (`'' | stubble | full | long`), hat (`'' | hood | cap | brim`), eyes (open/shut) and pipe (`patron_builder.gd:7-11`). A uniqueness hash with re-rolls applies per settlement (GAME_PLAN §4.11).

**N5 Clothing as layers of bands.**
- Boots with a cuff (`boot[2]`) and toes reaching forward (`villager_builder.gd:70-83`).
- Trousers, with the inner leg in shadow (`:77-78`).
- Tunic with hem (`tunic[2]`), belt (2 rows, a darker band where the front shows), buckle (iron), cloth folds (two darker columns at the front), an open collar V of skin with a darker trim (`:96-111`).
- Sleeve cuff at the wrist (`:129-130`).

New garments (apron, coat, cloak, armour, robe) add bands and trims in the same way: a darker hem or cuff at each garment edge, and one metal accent.

**N6 Colour budget.** At most about 6 palette groups per figure, all from curated ramps: skin, hair, tunic, trous, boot, belt + iron (`voxel_palette.gd:70-77`). Wealth shows through the material groups (`wool`, `linen`, `plum`, `damask`, `brass`, `gold`), never through new hues.

**N7 Readable silhouette props.** Signature props are allowed and encouraged: a ladle on the belt, a rag in the waistband (`innkeeper_builder.gd:3-6`), a pipe with an ember, a key ring, spectacles, a floppy patched hat (`trader_builder.gd:3-7`). One or two per notable NPC, chosen by job and traits.

---

## 10. Flora and terrain rules

- **Species recipes** (`flora.gd`). Heights are in voxels.

| Species | Height | Form | Source |
|---|---|---|---|
| Oak | 46–72 | flared trunk r 5–6.5 → 3; 4 root flares; 3–4 limbs reaching 17–27; crown blobs r 15–24, y-squash 0.66, noise 0.32 | `:27-50` |
| Birch | 72–108 | two tapered segments; 5–7 spiral clusters | `:54-72` |
| Pine | 92–138 | 6–8 drooping cone tiers narrowing to 18 %; a spire | `:76-90` |
| Dead snag | 50–80 | 4 crooked limbs with a kink | `:94-105` |

  Bush, fern (an arc then a droop), mushrooms, stump with rings, fallen log with a moss top, and boulder with a moss cap follow (`:110-190`). New biomes add **species recipes** in the same style: tapers, blobs and cones with the instance seed `s`. They never place hand-drawn voxels.
- **Placement is a jittered grid, weighted by context.** Trees use cell 21, undergrowth cell 13 and edge hedges cell 9. Probability is gated by a smooth `forest(x, z)` mask. Species weights change with context: plateau pine-heavy, lakeside birch-heavy (`region_builder.gd:225-303`). Forest floor goes in **first**, so trunks land on it (`:226`).
- **Transitions are soft.** `sstep` falloffs keep forest away from paths (5–13), water and glades. A hedge band sits where meadow meets forest, at f between 0.15 and 0.42 (`region_builder.gd:157-173, 293-303`).
- **Terrain materials** are coded per column: grass, path, sand, dirt, stone (slope ≥ 5), litter, pebble, soil rows, mud, beach (`region_builder.gd:176-220`). Each code maps to `pick` or `ppick` in a ground-appropriate group.
- **Water only falls.** Stream levels drop in 3-voxel steps and pool flat, and the biggest drop becomes the waterfall (`region_builder.gd:104-151`). Standing water puts silt beneath (`dungeon_builder.gd:124-128`).
- **Biome contract** (§8 #7: dozens of biomes). Each biome supplies:
  - palette ramps (new groups appended, with surface, sway and order declared);
  - a species table of recipes and weights;
  - a ground material table;
  - POI tables, light/air tints within the atmosphere keys, and quirks.

  Every biome must pass the same rules: jitter darker only, the group budget, glow only on light cores, and the silhouette test for its POIs.

---

## 11. "Lift without change" targets (M1 Track V)

These are each builder's hand-authored decisions. They become **plan fields**: the reference plan reproduces them exactly, and generators vary them. The operations stay byte-identical.

### `cottage_builder.gd` → `CottageBuilder(BuildingPlan)`
| Hand-authored | Where | Plan field |
|---|---|---|
| `BAY 16, PLATE 42, EAVE 7, VERGE 5, THATCH 4` | `:19-23` | `culture.proportions` {bay 14–20, plate 36–50, eave, verge}, `roof.material_thickness` |
| Footprint `HOUSE` 65 × 49 | `slice_builder.gd:11` | `footprint` (bay-snapped) |
| Facade token arrays for front, back, west and east | `:53-58` | `facade[side][bay]` |
| Front = south (+z), "faces the path" | `:53-55` | `orientation` (street side) |
| **Door bay hard-coded to bay 2 in `_door_dressing`** (`a = x0 + 2*BAY + 2`), separately from the token array | `:328` | derive from the `door` token. *The parity plan must give bay 2.* |
| Lantern on the right-hand door post | `:336-344` | `entrance.lamp_side` |
| Gable window at gable-local u 20..29 (assumes 49-deep) | `:226-229, 242-244` | `gable.window_bay` (centre bay) |
| Chimney on the east gable, breast half 7 / depth 8, cap +9 over the apex | `:295-323` | `chimney{side, offset, size}` (over the hearth room) |
| Plinth height 6, steps 4 deep | `:115, 330-335` | `plinth_h`, `steps` |
| Roof material thatch (`straw`, `ridge`, `ligger`) | `:247-291` | `roof.style` thatch → shingle → slate (wealth) |
| Floor: planks over `found` | `:49-50` | `floor.style` |
| Single storey | (implicit) | `storeys`, `jetty` |

### `masonry.gd`
- Course 3, block 6, bond shift 2, mortar group, hash seed 7 (`:8-14`) → `culture.masonry{course, block, bond}`.
- Voussoir 14 segments per π, joint width 0.18 (`:18-22`) → `arch.segments`.

### `voxel_palette.gd`
- Every hex value and every group's kit membership and order (`:56-243`) → `materials/*.json`.
- **The reference kits must produce the same id table** (overworld, dungeon, people, critters, matter).
- `MATTER_SKIP` (`:10-11`) is a kit filter.

### `flora.gd`
- All species constants (heights, radii, limb counts, crown sizes and noise) → `species/*.json` per recipe.
- The `rnd(s, k)` key numbers (k = 1, 2, 3, …) are part of the parity contract, so do not renumber them.

### `region_builder.gd` / `region_structures.gd` / `slice_builder.gd`
| Hand-authored | Where | Plan field |
|---|---|---|
| `RX, RZ, RY, CORE, LAKE_C/R, ISLAND, STREAM[], FALL_X, ROADS[], FARM, CLEARING, STONES, DOCK_ZONE` | `region_builder.gd:13-31` | `RegionPlan` features list (worldgen output) |
| Tree cell 21, undergrowth cell 13, hedge cell 9, species weights | `:245-303` | biome file `flora[]` table (`data/biomes/<id>.json`), `content.flora_density` |
| Fern density 0.022 | `:236` | biome file `ground_cover[].density` |
| Positions of well, cart, signpost, standing-stone count (9), fallen index (6) | `region_structures.gd:26-30, 445-450` | `poi[]` with seeds |
| Dock bays (7 × BAY), bridge radius 8–16, parapet 7–9, ramp slope | `:70-123, 184-233` | `dock{bays}`, `bridge{span, rad}` |
| Farm split, ridge period 5, fence gate position | `:238-290` | `field{crop, rows, gate}` |

### `dungeon_builder.gd` / `dungeon_kit.gd` / `dungeon_chapel.gd` / `inn_rooms.gd` / `bedroom_kit.gd`
| Hand-authored | Where | Plan field |
|---|---|---|
| `HALL, TUNNEL_A/B/C/B2, CRAWL, APPROACH, FLOOR_HOLE, HIGH, GALLERY_*, SHAFT, LIGHT_DIR` | `dungeon_builder.gd:14-26` | `DungeonPlan.rooms[]`, `edges[]`, `set_pieces[]` |
| `dress()` style per room (flag/rock, dirt/plank) | `:45-51` | `room.floor_style`, `room.ceiling_style` (by era layer) |
| Pillar positions, half 11, course 9, block 13 | `:54-55, 310-338` | `room.pillars[]` |
| Torch spacing 56 on the east wall, height FY+42 | `:462-465` | `room.light_rule` |
| Tunnel frame: start `hi − 20`, step BAY, torch alternating at FY+30 | `:509-525` | `tunnel.frame_phase` |
| Build order | `:39-77` | fixed by the pipeline |
| Chapel `NAVE, APSE_*, CRYPT, CELL, CHANNEL_*, LEDGE_*, BEAMS_X, STAIRWELL, COLLAPSE, POOL` | `dungeon_chapel.gd:29-49` | vignette template with sockets (GAME_PLAN §2 caveat 3) |
| Niche kind = `posmod(seed*7, 5)` | `:655` | `niche.kind_weights` |
| Inn `DOOR_X, SPANS, HEIGHT, SECRET_X`; room stories (pauper, gilded, company) | `inn_rooms.gd:13-16, 35-38` | `room.story` from the occupant (§6.1) |
| Wainscot top, half-timber rail and bay, beam step per room | `inn_rooms.gd:54-57, 86-88` | `room_type.recipe` |
| Every kit piece's local offset in a room (`lo.x + 3`, `hi.z − 34` …) | `inn_rooms.gd:59-78, 91-115` | kit recipe slots on walls/corners with clear-path rule ("the right side is a clear walk from the door", `:57`) |

### `character_kit.gd` / `villager_builder.gd` / people builders
| Hand-authored | Where | Plan field |
|---|---|---|
| Villager grid 13 × 26 × 8 and part boxes | `villager_builder.gd:7, 64, 87, 117, 137` | `NpcLook.body` (proportions ± jitter) |
| Groups `boot, trous, tunic, belt, skin, hair, iron, eye` | `:62-188` | `NpcLook.garments`, `skin`, `hair` ramps |
| Face pixel positions | `:159-188` | `NpcLook.head.parts` |
| Patron recipe keys | `patron_builder.gd:7-11` | `NpcLook` superset (merge into `NpcAssembler`) |
| `LIGHT` and thresholds | `character_kit.gd:7, 28-31` | fixed (never a knob) |

**What is never parameterised** (it is the vocabulary): shading functions, grain functions, `cobble()`, `Masonry`, `_pane`, `_door_plank`, the kit pieces' internal geometry, and the order of hash/noise calls inside an operation.

---

## 12. Golden-parity tests that guard these rules

**What exists today** (engine level, `STATUS.md`):
- `harness/run_ours.ps1`: **239/239** dump files bit-exact. These are noise, fills, mesher, chunks, collision, liquid and conditions (`harness/dump_behaviour.gd`).
- `harness/run_matter.ps1`: **226/226**.
- The pixel views are 84 slice and dungeon views (`harness/views.txt`, `harness/parity_batch.py`, `captures/parity/parity.tsv`).

These guard the **operations' engine**. They do not yet guard the builders.

**Required for M1 Track V.** These are new and live under `harness/goldens/`, never in `dumps/` or `captures/parity/`.
- The oracle is the unmodified reference builder running on the stock engine plus our extension. That is valid because the engine is already bit-exact.
- The candidate is the new plan-driven builder fed the reference plan.

| ID | Candidate | Oracle | Compared |
|---|---|---|---|
| G-PAL | `materials/*.json` → palette for kits overworld, dungeon, people, critters, matter | `VoxelPalette.new(kit)` | id → (linear colour, sway, glow, surface) table, byte-exact |
| G-COT | `CottageBuilder(BuildingPlan.reference)` | `CottageBuilder.new(vol, pal, HOUSE, pad_h+1).build()` | volume bytes over the house box + margin (EAVE/VERGE/chimney), `anchors` dict |
| G-VIL | `VillagerBuilder(NpcLook.reference)` | `VillagerBuilder.new(pal).build()` | 13 × 26 × 8 volume bytes |
| G-NPC | `NpcAssembler(recipe)` for every patron recipe in the inn, plus innkeeper, trader, goblin priest, prisoner, skeleton (2 poses) | the respective builders | body/head/hands volumes + pivots |
| G-FLO | each species recipe × 32 seeds | `Flora.oak/birch/pine/dead/bush/fern/mushrooms/stump/fallen_log/boulder` | volume bytes in a scratch volume |
| G-REG | `RegionPlan.reference` | `RegionBuilder.new().build()` | full volume hash (768 × 256 × 704), `water` array, `anchors` |
| G-DUN | `DungeonPlan.reference` (rooms, vignettes for chapel, shop, inn, prison, undercroft) | `DungeonBuilder.new().build()` | full volume hash (640 × 256 × 700), every `anchors` list in order |
| G-KIT | every `DungeonKit` / `BedroomKit` piece × 3 frames (a, d orientations) | the same functions | scratch-volume bytes |
| G-PIX | the game scene using the new builders | the 84 `views.txt` captures | the `parity_batch.py` floor (unchanged) |
| G-CHUNK | a section generated alone, in 3 × 3, or in random order | itself | byte- and mesh-identical (GAME_PLAN M1 exit) |

**Rules.**
- A golden drift fails CI unless it is deliberately re-blessed, with a line in `STATUS.md` naming the rule that changed.
- New content (non-reference plans) is guarded by **style lints** plus **contact sheets** (GAME_PLAN §4.11 knobs; "each knob must change something visible", §5.3).

### Style lints (run on every generated plan or volume)

1. No palette id outside a declared group. No raw RGB in content code.
2. Every new group declares surface, sway, glow and order. Glow groups appear only in ≤ 64-voxel connected blobs.
3. Every opening in a built wall touches timber or stone frame voxels on its sides and head (R2.3).
4. Proud test: in every framed wall, timber voxels stand 1 out from the infill (D1).
5. A light anchor is within 2 voxels of a glow voxel. Each torch, candle and lantern kit piece emits its anchor.
6. NPC: ≤ 6 groups, head ≥ 28 % of height, a face that has eye pairs and a proud nose.
7. Gore: no `gore` group voxels when `content.gore ≠ full`, and no `stain` voxels when it is `off`. No gore inside a home/inn/shop footprint unless an event tag is present.
8. Silhouette: a building's profile breaks its box on ≥ 3 axes.
9. A dark place has ≥ 1 warm detail and a lit route (C2, C7). A cosy interior has ≥ 1 small-life or just-here detail (§6).

---

## 13. Knobs introduced or relied on here (all in `data/config/schema.json`)

Defaults are the schema defaults, which are the Old Empire preset (CONFIG_SCHEMA §8). Ranges are the schema's hard range, tested range in brackets. This table was reconciled with the schema in the M0 review.

| Knob | Default (Old Empire) | Range | Notes |
|---|---|---|---|
| `content.variety` | 1.0 | 0–2 | master scale for all part, bay and recipe jitter |
| `content.clutter` | 1.0 (= reference density) | 0–2 | removes items, never structure; 1.0–2.0 adds only from the same kit tables |
| `content.age_bias` | 0.0 | −1 (fresh) … +1 (ancient, patched) | wear pass strength (D15, §8); 0 = the reference's own wear |
| `content.ruin_frequency` | 1.0 | 0–3 | how many abandoned or ruined sites are kept and built over |
| `content.storeys_max` | 2 | 1–3 (tested 1–2) | 3 is experimental |
| `content.gore` | `low` | off / low / full | §7.2; live |
| `content.gore_decay_days` | 3.0 | 0.5–30 | event remediation speed (§7.2 event decay) |
| `content.dark_places` | 1.0 | 0–3 (tested 0.25–2) | weight on gallows, gibbets, crypts, plague pits per settlement and biome |
| `content.flora_density` | 1.0 | 0–2 | scales every biome `flora[]` density (§10, flora lift) |
| `culture.style_spread` | 1.0 | 0–2 | how far cultures move bay, plate, pitch and motifs from the reference; 0 = every culture builds like the reference |
| `biomes.*` and the biome files | per biome | | flora tables, ground cover, materials, POIs (§10; `docs/BIOMES.md`) |
| `magic.fire_spread_in_towns`, `sim.fire_response` | on, `organised` | | §8 |

Every preset must keep the reference plan reachable: the reference plans (`CottagePlan.reference`, `RegionPlan.reference`, `DungeonPlan.reference`, which carry their own fixed seeds per GAME_PLAN §3.3) built with `content.variety = 0`, `content.age_bias = 0`, `culture.style_spread = 0` must reproduce G-COT, G-REG and G-DUN under any preset.

## 14. Animals (chosen 2026-12-17, lane creatures)

Compared in Belorgard square at player distances: the old stacked-voxel Bramble, a jointed box model with a painted
coat, and the same sculpt in 1/48 m voxels (`docs/prod/creatures/concept.png`). The box model is the rule for every animal:

- **Form.** Few, large, tapering boxes with cut corners on real joints: the silhouette does the work. The fine-voxel version
  broke up into shimmer at 10 m, hid the eye and cost 110,000 triangles against 2,000.
- **Coat.** Painted pixels, 1/32 m on big animals and 1/64 m on those smaller than a fox; matte, nearest filtering.
- **Proportion.** From life: no stubby legs, hooves and paws sized to carry the body, head and neck as long as the real animal's.
- **Symmetry.** Left and right are one shape mirrored, manes and markings too (`test_creatures.gd` MIRROR). Only a pied or spotted
  coat may differ side to side.
- **Tack** is wrapped from the body it lies on, so nothing pokes through (TACK). Seat, stirrups and reins are data points.
- **Motion** is continuous and solved to the ground: a planted foot does not slide (PLANT), and hoofbeats sound as hooves land (BEAT).

## 15. People (chosen 2026-12-17, lane people)
Sheet: `docs/prod/people/concept.png`. People, Bramble and the village are one family: flat planes with clean edges,
matte painted tones. Code: `game/rig/figure/` (what a person is made of) and `gdx_figure/` (the sculptor).

- **Grid 1/64 m.** A body is cut in flat planes: a limb and a trunk have eight sides, one light to a plane. A **head is round**
  (changed 2026-12-21, the owner's creative liberty): skull, cheeks, hair, hats of cloth are true curves that melt into each
  other, lit across the cell; the painted cells stay, so it is still one family. Metal keeps its planes everywhere. Cloth leans up or down less than it turns round the body, and no part of a face looks
  at the ground, so the sun never turns a small facet black. Scraps of plane join the larger one beside them.
- **Faces move** (`face_mesh.gd`, `face_play.gd`). Eyes are balls under lids, brows are strips, lips open on teeth and tongue;
  nothing in a face is swapped, everything flows. Who somebody is comes from bone, not from colour: `figure_faces.gd` has the
  whole faces (jaw, cheek, nose, brow, eyes, mouth, ears in numbers), age and weight bend them, the seed adds what is a
  person's own. **Nobody frowns at rest**; a hard life sets a mouth straight.
- **Hair is locks**: full strands half sunk in the hair below, each ending in a point. Long hair, plaits, beards, veils and cloaks hang from a swaying bone. The marks on it run the
  way it was combed (`FigureOps.HAIR`), and it takes the light of the head, not of each lock.
- **Cloth has a cut of its own**: a yoke and band, side panels or a placket, a hem one tone darker, a few woven texels.
- **Worn things grow from what is under them** (`FigureOps.SHELL`): belt, buckle, badge, brooch, beads, buttons, jerkin.
  Never place one at a fixed depth: it floats on one chest and sinks into another.
- **Dress tells the place** (`figure_garb.gd`, `people/data/garb.json`): every people has a cut, a weave, a trim and hats of its
  own, by rank and calling. Silhouette first (hat, hem, shoulders), then colour, then pattern; ruler, priest, soldier, merchant
  and beggar are told apart at 10 m. Rich dyes, never neon: no ramp above 0.8 saturation.
- **Proportions** are in `game/rig/rig_physique.gd` and nowhere else: 6 to 6.5 heads, legs about 47 % of the height,
  fingertips at mid-thigh, a child's own table. Left and right are the same numbers.
- Hair, skin and cloth are matte (`rig_voxel.gdshader`); metal mirrors the sky.

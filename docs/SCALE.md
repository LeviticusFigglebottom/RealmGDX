# SCALE — human-scale standards (binding for new content)

1 voxel = 1/16 m = 6.25 cm (STYLE_RULES §1). Everything here is measured against the player's capsule.
`game/tools/walkability.gd` checks these standards (docs/WALKABILITY.md). Rule ids (D1, H1, ...) are the ids the harness reports.

**Reference content keeps its exact dimensions.** The goldens hold it byte-exact. Where reference content breaks a rule, the break is listed in §9. The fix lives behind a **v2** flag:
- `BuildingPlan.generate(seed, {v2 = false})` gives the reference-era plan. Generated plans are v2 by default.
- `RegionBuilder.v2` is false by default.

## 0. The body

| | voxels | metres | source |
|---|---|---|---|
| Capsule height (standing) | 26 | 1.63 | rig, STYLE_RULES §1.3 |
| Capsule radius | 4.5 | 0.28 | rig |
| Crouch height | 17 | 1.06 | rig |
| Eye above the floor (first person) | 21.5 | 1.34 | `player_controller.gd` FP_EYE |
| Step-up (walk, no jump) | ≤ 4 | 0.25 | rig |
| Mantle | ≤ 8 | 0.5 | rig |
| Villager height | 25–28 | 1.6–1.75 | `scale_audit.gd people` |

The people are short (Barony proportions), so heights below are given **in voxels first**. Rooms are scaled to the people, not to real metres. A 32-voxel (2.0 m) door is generous for a 26-voxel figure, as a real 2.0 m door is for a 1.7 m adult.

## 1. Doors and thresholds

- **D1. Clear opening:** ≥ 32 tall × ≥ 12 wide (2.0 × 0.75 m).
  - v2 cottages get 32 × 12–14 (the door bay's width minus jambs).
  - Dungeon doors are 20–22 × 40 (STYLE_RULES §1.2).
- **D2. Door leaf:** opens inward against the hinge-side wall. The swing (w × w) is kept free of furniture.
- **D3. Threshold:** flush with the floor inside, reached from outside by steps of ≤ 4 rise and ≥ 4 going. v2 front steps are 2 treads of 6 going (rises 3 + 4 to the threshold); proto2's were 2 deep, and a capsule of radius 4.5 cannot set its step-up on a 2-deep tread, so the door was reached only by jumping. The harness checks the going street → threshold on the door's centre column (D3 in WALKABILITY.md).
- **D4. Keep-clear zone:** 14 deep × (w + 4) wide inside every doorway, on both sides for internal doorways (wing, outshot). No furniture.

## 2. Headroom and ceilings

- **H1. Headroom:** ≥ 32 (2.0 m) clear over every floor, tread and landing a player can stand on. The deck over a staircase is cut back until H1 holds (V7). H1 is measured over the tread under the capsule's centre; the capsule's disc (radius 4.5) also needs it, which S7 (boxed flights) guarantees.
- **H2. Ground-floor ceiling:** ≥ 34 under the deck. v2 raises the wall plate by 5, so ground storeys measure 40–48 clear (2.5–3.0 m).
- **H3. Upper storey:** a full storey keeps H2. A loft (1.5 storeys) gets knee walls +8 and a roof pitch ≥ 1.15, so ≥ 60 % of its floor has H1.
- **H4. Lamps:** a hung lantern's bottom is ≥ 32 over the floor beneath it.

## 3. Stairs (S)

- **S1. Rise:** ≤ 4 per riser (the step-up), uniform within a flight. v2 rounds a multi-storey plan's wall plate up to a multiple of 4 (≤ 52), so every flight is exactly 4.00 per riser (proto2: 3.75–4.0 mixed within a flight).
- **S2. Going:** 4–5 per tread. Prefer 5.
- **S3. Width:** ≥ 12 (0.75 m). Width 10 is no longer generated: the 9-wide capsule cannot walk a 10-wide flight off its centre line.
- **S4. Kinds:**
  - straight flights;
  - quarter-turn (a landing, then a second flight at 90°);
  - ladders: allowed by the standard but not generated yet (every v2 sample found a stair).
- **S5. Placement:**
  - The foot is approached from in front.
  - The arrival lands inside the upper room with ≥ 30 clear.
  - A balustrade (rails at 7 and 13–14) guards the stairwell except at the arrival.
  - The stair may not cut the hall in two: every ground room keeps ≥ 55 % (hall) or 80 % (others) of its open floor.
  - Keep-clear at the foot: 6 either side of the entry line.
  - Layouts whose treads run past window glass (tread to head height) score lower (a tie-breaker: 3 % per tread, so furnishing is not traded away).
- **S7. Boxed flight:** every open side of a v2 flight is closed by a boarded screen from the ground floor to the deck (a boxed cottage stair). The body stays over the treads, where the deck is cut away, so the head and the step-up never meet the deck edge beside the flight (the release controller stalled there walking off-centre). The entry row and its two corners stay open (no newel posts to catch a body coming in off-centre); the arrival stays open. Inside, the capsule has ±1.5 of side play on a 12-wide flight; a player coming in at ±3 meets the screen and steers in (test_houses).
- **S6. Reference dungeon stairs:** the inn and gallery stairs have 6-voxel risers (§9). They climb only by jumping or mantling.

## 4. Windows

- **W1. Ground-floor windows:** sill at floor +12 (0.75 m), head at floor +25 (1.56 m). The head is above the eye (21.5), so you look out, not at a rail. v2 uses wall-cell lines 19 / 32 / rail 33.
- **W2. Upper windows:** sill at +6 over the deck, head at +19.
- **W3. Glazing:** in the wall plane, so the room's first column stays clear.
- **W4. Nothing tall over glass:** a piece 20 or more tall (dresser, shelf, wardrobe, peg rail and its hangings) may not stand in front of window glass. Low pieces (beds, chests, benches) may stand under a window.
- **W5. Sealed eaves:** where an upper storey's wall plate is below the underside of the thatch on the eaves sides, the slot is boarded with a timber eaves plate (2001 showed daylight there).

## 5. Rooms and circulation (R)

- **R1. Standing area:**
  - Every room keeps ≥ 0.75 m² of capsule-centre standing area after furnishing (about 2 m² of free floor).
  - An outshot store keeps ≥ 0.5 m².
  - The hall keeps ≥ 40 % of its open floor.
- **R2. Size:**
  - A v2 household's house is 4–6 bays long × 3–4 bays deep at 16–18 voxels a bay (4.0–6.6 m × 3.0–4.5 m inside).
  - Multi-storey houses are ≥ 5 bays, so a stair, the hearth and the hall all fit.
  - Wings are 2 bays wide; outshots run the gable's full depth.
- **R3. Passages:** ≥ 9 clear between obstacles (the capsule's diameter). 12 is preferred on the route door → hearth → stair → beds.
- **R5. Hearth front:** 10 deep across the hearth's width is kept clear of furniture (a table and bench drawn up against the fire in 2015).
- **R6. Household:** a 5 × 3 bay house with a loft houses at most 3 (its stair takes a third of the loft). A household with no room for its table gets a table for two.
- **R4. Use points:** every piece has a use point 6 in front of it (the bed side, a seat, the chest lid, the hearth). Each use point is reachable from the door to within 8 (0.5 m) (V8).

## 6. Furniture (F) — heights above the floor

| piece | size (w × d × h) | key heights | metres |
|---|---|---|---|
| Seat (bench, stool, chair) | 4–22 × 4 | seat 7 | 0.44 |
| Table | 16–30 × 11 | top 12 | 0.75 |
| Bed, double / single | 22 / 14 × 32 / 30 | mattress 8, head 16–19 | 1.4 / 0.9 × 2.0 / 1.9 m |
| Chest | 14 × 9 × 11 | lid 11 | 0.69 |
| Washstand | 10 × 7 × 20 | basin 13 | 0.81 |
| Dresser / shelf | 16 × 6 × 28 / 14 × 3 × 24 | | |
| Wardrobe | 20 × 11 × 37 | | 2.3 |
| Peg rail | 14 × 3 | rail 25 | 1.56 |
| Workbench / loom / trough | role-dependent | bench top 12–13 | |

**F1.** Pieces are placed by `CottageInterior` (game/world/cottage_interior.gd) by culture, wealth and role. Every placement has to pass the walkability test above, or the piece is dropped and logged in `anchors.interior_log`.

## 7. Paths and forest (P, T)

- **P1. Footpath:** 8 wide (0.5 m earth) inside a 32-wide corridor. No trunk centre within 16 of the centre line, no log, boulder or stump within 30, and no bush within 12.
- **P2. Roads:** these are the reference roads, unchanged.
- **T1. Trunk spacing off the trails:** two v2 trunks stand at least r1 + r2 + 11 apart (trunk radii: oak 7, birch 3, pine 3.5, dead 4; 11 = the capsule's 9 and a voxel each side), never under 17. The species is drawn before the test so the radius is known.
  - A tree that would stand closer becomes a leafy thicket instead. Thickets do not block (swaying voxels have no collision), so the wood stays dense to the eye.
  - Deadfall (fallen logs, boulders, stumps) keeps the same 11 to every trunk and to every other piece of deadfall (logs tested as segments), and none lies on steep ground (more than 6 of rise over 8), so it can always be walked round.
  - Trails: trunk centre ≥ 13 + its radius from the centre line.
- **T2. Canopy:** v2 crowns and limbs start at least 30 over the ground (oak limbs at ≥ 34, the first pine tier at ≥ 32), so the open wood is clear at head height: leaves inside head height (< 26) in 2 % of open forest columns (v1 58 %). Low leaves there are undergrowth, walk-through.

## 8. Steps and terrain

**G1.** Any walk surface rises ≤ 4 per step. Anything taller is a wall, a mantle (≤ 8) or a jump. Plinths, porches and door steps follow D3.

## 9. Recorded reference violations (kept for golden exactness; fixed in v2)

| where | rule | measured | v2 |
|---|---|---|---|
| Reference cottage (slice) | D1 | door 12 × 26 | 12 × 32 |
| Reference cottage | D2 | door drawn closed (no way in) | leaf open, swing kept clear |
| Reference cottage | W1 | window head at +17 (below the eye) | +25 |
| Reference cottage | F1 | hollow shell | furnished by CottageInterior |
| Reference-era generated plans (v1) | D1 / D2 / S1 | doors 10–12 × 26, no stairs, outshots without doorways | v2 |
| Reference region forest | T1 | 184 trunk pairs under the capsule; 31/60 sampled routes passable | v2: 2 pairs, 58/60 routes, 479/479 trail points |
| Dungeon undercroft cellar door | D1 | 14 × 30 | (reference; passable standing, 26 < 30, but under D1) |
| Dungeon inn / gallery stairs | S1 | 6-voxel risers | (reference; needs jump or mantle) |

## 10. People in doorways

**N1.** A villager standing in a doorway or a passage makes way: when the player is within 1.15 m and walking at it, it steps aside (the first clear of left, right, ahead, the diagonals) at walking pace for 1 s (`npc_dummy.gd`, make-way). A doorway is 12 wide and a body 9: two people cannot pass in it.

## 11. Collision streaming (release)

**C1.** The release builds collision for every 64-voxel chunk of the region: the 3 × 3 round the spawn before the player appears, the rest on worker threads, each worker taking the unbuilt chunk nearest the player's current chunk. A player that outruns the build meets an invisible fence 6 voxels short of an unbuilt chunk (it keeps falling, jumping and turning; proto2 froze it in mid-air with its velocity zeroed). A hard hold (physics off, velocity kept and given back) is left only for a teleport into an unbuilt chunk.

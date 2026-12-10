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
- **D3. Threshold:** flush with the floor inside, reached from outside by steps of ≤ 4 rise and ≥ 4 going (v2 plinth steps 4 + 3).
- **D4. Keep-clear zone:** 14 deep × (w + 4) wide inside every doorway, on both sides for internal doorways (wing, outshot). No furniture.

## 2. Headroom and ceilings

- **H1. Headroom:** ≥ 32 (2.0 m) clear over every floor, tread and landing a player can stand on. The deck over a staircase is cut back until H1 holds (V7).
- **H2. Ground-floor ceiling:** ≥ 34 under the deck. v2 raises the wall plate by 5, so ground storeys measure 40–48 clear (2.5–3.0 m).
- **H3. Upper storey:** a full storey keeps H2. A loft (1.5 storeys) gets knee walls +8 and a roof pitch ≥ 1.15, so ≥ 60 % of its floor has H1.
- **H4. Lamps:** a hung lantern's bottom is ≥ 32 over the floor beneath it.

## 3. Stairs (S)

- **S1. Rise:** ≤ 4 per riser (the step-up), uniform within a flight. The flight's risers = ceil(storey / 4); the measured range is 3.75–4.0.
- **S2. Going:** 4–5 per tread. Prefer 5.
- **S3. Width:** ≥ 12 (0.75 m). 10 is allowed where the hall cannot spare 12 (lofts, quarter-turns).
- **S4. Kinds:**
  - straight flights;
  - quarter-turn (a landing, then a second flight at 90°);
  - ladders: allowed by the standard but not generated yet (every v2 sample found a stair).
- **S5. Placement:**
  - The foot is approached from in front.
  - The arrival lands inside the upper room with ≥ 30 clear.
  - A balustrade (rails at 7 and 13–14) guards the stairwell except at the arrival.
  - The stair may not cut the hall in two: every ground room keeps ≥ 55 % (hall) or 80 % (others) of its open floor.
- **S6. Reference dungeon stairs:** the inn and gallery stairs have 6-voxel risers (§9). They climb only by jumping or mantling.

## 4. Windows

- **W1. Ground-floor windows:** sill at floor +12 (0.75 m), head at floor +25 (1.56 m). The head is above the eye (21.5), so you look out, not at a rail. v2 uses wall-cell lines 19 / 32 / rail 33.
- **W2. Upper windows:** sill at +6 over the deck, head at +19.
- **W3. Glazing:** in the wall plane, so the room's first column stays clear.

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
- **T1. Trunk spacing off the trails:** v2 trunk centres are ≥ 17 apart. That leaves gaps of ≈ 9–12, at least the capsule diameter for ≥ 95 % of pairs.
  - A tree that would stand closer becomes a leafy thicket instead. Thickets do not block (swaying voxels have no collision), so the wood stays dense to the eye.
- **T2. Canopy:** leaves inside head height (< 26) are walk-through. The share is reported (v1 58 %, v2 40 %) and is not a failure.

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
| Reference region forest | T1 | 184 trunk pairs under the capsule; 24/60 sampled routes passable | v2: 18 pairs, 40/60 routes, 3 trails all walkable |
| Dungeon undercroft cellar door | D1 | 14 × 30 | (reference; passable standing, 26 < 30, but under D1) |
| Dungeon inn / gallery stairs | S1 | 6-voxel risers | (reference; needs jump or mantle) |

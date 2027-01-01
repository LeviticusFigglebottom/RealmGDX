class_name RigStances
extends RefCounted
## The authored upper-body poses for every weapon kit, as fist targets (RigPoseKit), not Euler guesses.
##
## STANCES: per weapon stance (RigAnimator.WEAPON_STANCES) a `rest` (weapon carried: sprinting, an NPC off
## guard), a `ready` (the guard the fighter stands in) and a `block`. ATTACKS: the key poses of the blade
## (one-handed) and heavy (two-handed) swing clips that RigStyleDefaults times from data/combat/movesets.json.
##
## Frame: the torso's own (voxels; x + = the figure's left, y up from the torso joint at the hem + 3, z
## forward). The body's boxes in this frame (what gear_clearance measures against): torso x +-5.5, y 0..7,
## z -2.5..3.5; head x +-4.5, y 7..15, z -3.5..4.5 (and it turns: its corners reach 6.4 out); a hanging arm
## x +-(4.5..6.5); shoulders at (+-5.5, 6, 0.5). A wrist reaches 4 voxels from its shoulder plus up to
## RigPoseKit.MAX_PROTRACT of shoulder roll; the fist centre is 1.5 beyond the wrist, along -up.
##
## Rules every pose here keeps (VOXEL_GEAR_SPEC 5.7):
##   PR1  the fist centre stays outside the torso and hips boxes; the torso's yaw does a swing's travel;
##   PR2  a two-handed haft crosses the body below the chin and in front of the chest, or passes beside
##        the head, never through the face;
##   PR3  block uses the shield only when the stance has one;
##   PR4  the pommel or butt (everything behind the fist) is part of the weapon: it points away too.
##   PR5  on two-handed weapons the right hand is the rear hand and the left the forward one.
## Extra keys: `hips` (degrees, the stance's side-on turn; the animator moves it into the torso while
## walking), `gear_ik` (see VoxelRig.set_pose).

static func _v(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z)


# Shared pieces. Right arm, one-handed: carried beside the thigh, point down and a little out, the edge (an axe's
# bit) leading forward; the low guard, hand before the right hip, point down-forward and out past the leg, edge
# forward (combat-anim r2, the owner's 12-17 review: the old guard held the blade straight out in front, flat
# and edge-down, "presented", and an axe's bit hung by the knees).
const _R_CARRY := {fist = Vector3(-6.3, 0.85, 1.1), fwd = Vector3(-0.05, -0.64, 0.77), up = Vector3(-0.15, 0.77, 0.60), pole = Vector3(-0.20, -0.10, -1.0), loose = 1.0}
const _R_LOW_GUARD := {fist = Vector3(-6.6, 1.2, 2.4), fwd = Vector3(-0.22, -0.50, 0.84), up = Vector3(-0.12, 0.86, 0.49)}
# Left arm, empty or strapped: hanging; forearm level and forward (a strapped shield then stands upright
# beside the body, face out).
## A one-handed weapon carried at ease (the lead, 12-17, from the front: the hung sword stuck out level with the wrist
## bent back, the mace hung from a dead arm): the elbow bent, the fist before the right hip, the weapon up and forward
## a third of the way to upright and a little out, so its head or blade shows from the front and from behind.
const _R_SWORD_SIDE := {fist = Vector3(-6.3, 0.85, 1.1), fwd = Vector3(-0.05, -0.64, 0.77), up = Vector3(-0.15, 0.77, 0.60), pole = Vector3(-0.20, -0.10, -1.0), loose = 1.0}
const _R_CARRY_UP := {fist = Vector3(-6.80, 2.20, 3.80), fwd = Vector3(-0.25, 0.55, 0.80), up = Vector3(-0.42, 0.68, -0.60), pole = Vector3(-0.60, -0.70, -0.40)}
## Round eleven (the lead: at ease the free fist sat on the hip, akimbo, like a mannequin): the free arm hangs nearly
## straight (elbow about 145 degrees), the hand by the thigh a little forward. It was wrist (6.0, 2.2, 1.2), forearm level.
## 23 December (the owner: "the characters default pose looks stiff (arm on the left)"): the elbow stood out sideways like a
## jug's handle, because the pole sent it there. It bends behind the arm now, a little (about 155 degrees), and the hand is
## by the thigh.
const _L_HANG := {wrist = Vector3(6.15, 1.0, 1.1), out = Vector3(1.0, 0.0, 0.15), pole = Vector3(0.20, -0.10, -1.0)}
const _R_HANG := {wrist = Vector3(-6.15, 1.0, 1.1), out = Vector3(-1.0, 0.0, 0.15), pole = Vector3(-0.20, -0.10, -1.0)}
## Round eleven (the lead: the lone sword's fist sat on the hip at the ready): the fist forward of the right hip, the elbow
## in by the side, the point out at the foe's belly, a little down.
## Round thirteen (the lead: from the front the blade angled down and out to his right): the point turned in at the foe's
## chest, 2 m ahead on his centre line (probe_aim.gd; it lay 15 degrees right of his facing, fwd (-0.12, 0.00, 0.99)).
## Round fourteen (the lead: a guard reads by its point; it still hung down to his right with the elbow out): the hilt at
## the navel just right of his centre line, the elbow down and in under it, the point at the foe's throat (1.5 m at 2 m).
## (aim.py; with these arms and the wrist limit the hilt cannot sit on the navel itself with the elbow under it: the forearm
## would have to run on in the blade's line. Tried: hilt (-1.6, 2.4, 5.0), wrist 120.)
## Stage four (from the lock-on camera he stood square with straight legs, a man holding a stick): the trunk is bladed 14
## degrees further over staggered feet; the fist and the point stay where they were in the world (tools/combat_anim/turn_key.py).
const _R_POINT_FWD := {fist = Vector3(-0.73, 1.77, 5.48), fwd = Vector3(0.49, 0.26, 0.84), up = Vector3(-0.40, 0.91, -0.06), pole = Vector3(-0.46, -1.00, -0.19)}
## 23 December (the lead, from behind him in the Vault: the open palm before him in every frame says "stop"): the free hand
## is at the ready low before the left hip, the elbow bent, palm in, as far forward as the thigh. It wards no more.
const _L_READY := {wrist = Vector3(6.4, 2.5, 2.8), out = Vector3(1.0, 0.05, 0.10), pole = Vector3(0.35, -0.5, -1.0)}
# The free hand on guard: low and easy by the left hip, a little forward (it used to float out at the belt).
const _L_GUARD := {wrist = Vector3(6.0, 2.6, 2.0), out = Vector3(1.0, 0.0, 0.1), pole = Vector3(0.3, -0.3, -1.0)}
const _L_SHIELD_UP := {wrist = Vector3(4.0, 4.4, 4.2), out = Vector3(0.1, 0.0, 1.0), pole = Vector3(1.0, -0.5, 0.3), shoulder = Vector3(0.0, -0.3, 1.4)}
const _TWO_HAND := Vector3(1.0, 0.0, 0.0)
const _STAFF_PLANTED := Vector3(0.0, 0.0, 2.5)
## Sword and shield (the owner's direction, 12-17): out of the fight the sword hangs from a straight arm, point down and
## forward; ready, the fist low by the right hip, point out and a little down.
const _R_HANG_SWORD := {fist = Vector3(-6.4, 0.4, 1.4), fwd = Vector3(-0.08, -0.5, 0.86), up = Vector3(-0.16, 0.86, 0.49), pole = Vector3(-0.70, -0.70, 0.20)}
const _R_SWORD_LOW := {fist = Vector3(-7.6, 2.0, 3.2), fwd = Vector3(-0.05, -0.2, 0.98), up = Vector3(-0.57, 0.81, 0.14), pole = Vector3(-1.00, -0.10, -0.20)}
## Round nine (the lead, 12-17: at the ready the sword could not be seen from behind): the fist at the right hip with the
## elbow drawn back, the blade angled up and out to the right, so that from behind its upper third stands clear of the
## right shoulder; the board forward on the left, its face square to the foe (the body is bladed 32 degrees).
const _R_SWORD_HIP := {fist = Vector3(-7.40, 2.40, 1.20), fwd = Vector3(-0.42, 0.78, 0.46), up = Vector3(-0.14, 0.45, -0.88), pole = Vector3(-0.60, -0.20, -0.80)}
const _L_SHIELD_FORE := {wrist = Vector3(3.6, 4.6, 5.0), out = Vector3(0.5, 0.0, 0.87), pole = Vector3(1.0, -0.6, 0.2), shoulder = Vector3(0.0, -0.3, 1.3)}
## The same in a blow: the board lies closer on the forearm since 23 December (VoxelRig.SHIELD_MOUNT), so the arm holds it as
## much further from him; in the cut from the right it gives the blade way to the left instead, by 9 cm (test_weapon_fit "cross").
const _L_SHIELD_CUT := {wrist = Vector3(4.17, 4.60, 6.00), out = Vector3(0.5, 0.0, 0.87), pole = Vector3(1.0, -0.6, 0.2), shoulder = Vector3(0.0, -0.3, 1.3)}
## Footing (VoxelRig.plant_feet; voxels: x added outward on each side, y the split, left foot forward; z the back foot
## turned out, degrees): about one and a half shoulders wide, the front foot to the foe; a greatsword wider still.
const _FEET_1H := Vector3(1.6, 5.0, 40.0)
const _FEET_LONE := Vector3(1.2, 4.6, 38.0)
const _FEET_GREAT := Vector3(2.2, 6.0, 45.0)
const _FEET_SPEAR := Vector3(1.8, 6.0, 40.0)
const _FEET_DAGGER := Vector3(1.3, 4.6, 35.0)
## Round ten (the lead): the two-handers' ready, the feet staggered front to back, hardly wider (wide feet lowered the body
## so far that a heavy thrust's hit zone dropped to the leg, test_rig hit_zones).
const _FEET_STAGGER := Vector3(0.6, 6.0, 35.0)   # round eleven (the lead): the visible stagger; was 0.4, 4.0, 30
## A two-handed guard across the body: hilt low before the belly, right of centre, point above the left shoulder (the
## hilt by the hip put the left arm through the chest, test_arm_clear).
const _R_CROSS_GUARD := {fist = Vector3(-2.00, 2.80, 7.00), fwd = Vector3(0.55, 0.78, 0.30), up = Vector3(-0.29, 0.52, -0.81), pole = Vector3(-1.00, -0.50, 0.00)}
## Round nine (the lead): the spear couched OUTWARD: the rear fist low and well out to the right behind the hip, the point
## 20 degrees to the right of where he faces and 12 up, so that from behind the whole shaft shows beside the body.
## Round thirteen (the lead: parallel to the facing but 0.5 m out to his right is not aimed at the foe): drawn AT the foe
## (tools/combat_anim/aim.py): the rear fist just before the right hip, the point on the line from it to a target 2 m
## ahead on his centre line at a grown man's chest height (1.35 m; aimed at the hero's own chest, 1.1 m, the third-person
## camera, which stands above his head, saw the point dip toward the ground), so the point converges on the foe and the lead hand rides the haft forward
## near the centre line. probe_aim.gd measures it in the real body. (Was fist (-7.2, 2.0, 1.6), fwd (0.75, 0.28, 0.60).)
## Round fourteen (the lead): the guard's point at the foe's face (1.5 m at 2 m), so that from the raised camera it reads at
## his chest; the thrusts still drive at the chest (1.35 m), where the hit zones are.
const _R_SPEAR_COUCH := {fist = Vector3(-1.06, 2.35, 3.41), fwd = Vector3(0.90, 0.25, 0.35), up = Vector3(-0.34, 0.92, 0.21), pole = Vector3(-1.00, -0.50, 0.00)}
const _R_STAFF := {fist = Vector3(-9.0, 1.4, 3.9), fwd = Vector3(0.0, 1.0, 0.0), up = Vector3(0.0, 0.0, -1.0)}
## A polearm carried under a low lintel or awning (CombatReadiness casts for the room overhead): the haft tipped
## forward 60 degrees from upright, head before him, low enough to pass a door.
const _R_POLE_LOW := {fist = Vector3(-8.6, 2.2, 4.6), fwd = Vector3(0.0, 0.5, 0.866), up = Vector3(0.0, 0.866, -0.5)}

const _R_CARRY_SLING := {fist = Vector3(-6.40, 1.00, 1.30), fwd = Vector3(0.00, 1.00, 0.10), up = Vector3(-0.20, 0.10, -0.97), pole = Vector3(-0.20, -0.10, -1.0)}

const STANCES := {
	&"blade_1h": {
		# Round eleven: carried low at the side as the sword behind a board (_R_CARRY_UP held the fist on the hip).
		rest = {r = _R_SWORD_SIDE, l = _L_HANG},
		ready = {hips = Vector3(0, -14, 0), torso = Vector3(0, -8, 0), head = Vector3(0, 22, 0), hips_offset = Vector3(0, -0.4, -0.3), feet = _FEET_LONE,
			r = _R_POINT_FWD, l = _L_READY},
		# A hanging parry: the blade crosses in front of the face, point high to the left.
		block = {torso = Vector3(0, 10, 0), head = Vector3(0, -10, 0), feet = _FEET_LONE,
			r = {fist = Vector3(-3.2, 6.0, 6.3), fwd = Vector3(0.80, 0.56, 0.22), up = Vector3(-0.20, 0.59, -0.78), pole = Vector3(-1.00, -0.10, -0.20)}, l = _L_GUARD},
	},
	&"shield_guard": {
		# At rest the board hangs by the left side, face turned out and forward over the flank; on guard the
		# forearm comes in front of the left side of the chest and the face turns to the threat (never edge-on).
		# The owner's direction (12-17, third person like Dark Souls): out of the fight the sword hangs at the side, point
		# down and forward, the shield low; ready, side-on with the weight on the back foot and the knees bent, the
		# shield arm forward and bent at chest height, the sword low by the hip, point out and down.
		# 23 December (the owner: "looking raised/blocking by default rather than by the side"): the arm hangs, the elbow a
		# little bent, so the board lies along his thigh, its top edge before him no higher than the belt, the point behind.
		rest = {r = _R_SWORD_SIDE, l = {wrist = Vector3(6.8, 1.25, 1.75), out = Vector3(1.0, 0.0, 0.06), pole = Vector3(0.20, -0.10, -1.0)}},
		ready = {hips = Vector3(0, -22, 0), torso = Vector3(0, -10, 0), head = Vector3(0, 30, 0), hips_offset = Vector3(0, -0.45, -0.4), feet = _FEET_1H,
			r = _R_SWORD_HIP,
			l = _L_SHIELD_FORE},
		# Raised: the forearm comes across the chest, the left shoulder turns in and the board covers chest
		# and chin; the sword waits cocked beside it.
		block = {torso = Vector3(4, -26, 0), head = Vector3(-3, 24, 0), feet = _FEET_1H,
			r = {fist = Vector3(-6.9, 3.0, 2.8), fwd = Vector3(0.15, 0.60, 0.78), up = Vector3(-0.54, 0.71, -0.44), pole = Vector3(-1.00, -0.50, 0.00)}, l = _L_SHIELD_UP},
	},
	# A buckler is held in the left FIST, its face out over the knuckles (the fist's -y; weapons lane 12-17), so it
	# cannot share shield_guard's strapped forearm: at rest it hangs by the thigh face forward, on guard it is
	# carried forward and out to the left, and the block punches it at the threat at chest height.
	# RigAnimator uses these instead of shield_guard's when `buckler` is set.
	&"buckler_guard": {
		rest = {r = _R_SWORD_SIDE, l = {fist = Vector3(6.9, 0.95, 1.6), fwd = Vector3(0.0, 0.95, 0.3), up = Vector3(0.0, 0.3, -0.95), pole = Vector3(0.2, -0.1, -1.0)}},
		ready = {hips = Vector3(0, -8, 0), torso = Vector3(0, -8, 0), head = Vector3(0, 16, 0), hips_offset = Vector3(0, -0.4, -0.3), feet = _FEET_LONE, r = _R_LOW_GUARD,
			l = {fist = Vector3(6.6, 3.2, 5.6), fwd = Vector3(0.0, 1.0, 0.0), up = Vector3(-0.2, 0.0, -0.98), pole = Vector3(0.2, -1.0, 0.1)}},
		block = {torso = Vector3(4, -20, 0), head = Vector3(-3, 18, 0), feet = _FEET_LONE,
			r = {fist = Vector3(-6.9, 3.0, 2.8), fwd = Vector3(0.15, 0.60, 0.78), up = Vector3(-0.54, 0.71, -0.44), pole = Vector3(-1.00, -0.50, 0.00)},
			l = {fist = Vector3(3.8, 5.0, 7.4), fwd = Vector3(0.0, 1.0, 0.0), up = Vector3(0.0, 0.0, -1.0), pole = Vector3(1.0, -0.5, 0.0)}},
	},
	&"blade_2h": {
		# Longsword: hands before the belt, point up and across to the left.
		# The owner's direction (12-17): out of the fight the blade rests on the right shoulder, the hand before the chest;
		# ready, both hands low before the right hip, the point back and down past it, left side toward the foe, knees bent
		# (behind the hip the left arm on the grip lay through the chest, test_arm_clear).
		# (29 December: over the shoulder in one hand, the left arm hung there idle at a walk, a run and in a jump.) Both hands on the
		# hilt, held low before the belt, the point up and out to the left.
		rest = {gear_ik = _TWO_HAND, r = {fist = Vector3(-1.90, 1.30, 5.00), fwd = Vector3(0.62, 0.62, 0.48), up = Vector3(-0.45, 0.55, -0.70), pole = Vector3(-1.00, -0.50, 0.00)}},
		ready = {gear_ik = _TWO_HAND, hips = Vector3(0, -30, 0), torso = Vector3(0, -8, 0), head = Vector3(0, 38, 0), hips_offset = Vector3(0, -0.5, -0.3), feet = _FEET_GREAT,
			r = {fist = Vector3(-2.00, 2.40, 6.40), fwd = Vector3(-0.45, -0.25, -0.86), up = Vector3(-0.12, 0.97, -0.22), pole = Vector3(-1.00, -0.10, -0.20)}},
		# Guard: across the body, the hilt by the right hip and the point above the left shoulder (reads from behind).
		# Round ten (the lead: across the body the blade hid behind him from the game camera): a high guard at the right, the
		# hilt before the right breast and the blade upright and tipped at the foe, so it stands above the right shoulder.
		block = {gear_ik = _TWO_HAND, hips = Vector3(0, -20, 0), torso = Vector3(0, 6, 0), head = Vector3(0, 14, 0), feet = _FEET_GREAT,
			r = {fist = Vector3(-2.60, 4.60, 6.60), fwd = Vector3(0.00, 0.90, 0.43), up = Vector3(-0.69, 0.31, -0.66), pole = Vector3(-1.00, -0.50, 0.00)}},
	},
	&"heavy_2h": {
		# Port arms: haft across the body below the chin, head high off the left shoulder. The guard is held low
		# (rear fist at the belt, haft at a shallow slope): with the fist at 2.8 and the haft steeper the forward
		# (left) hand sat before the chin and crossed the lower face from the front at a standing eye, and every
		# heavy wind-up began from there (rig/tests/test_windup_pose_face.gd, polish-r4).
		# Out of a fight (12-17, the lead): carried upright in the right hand like a walking staff, butt by the
		# foot, head up with the blade's face to the side; the level two-handed hold is for guard and combat.
		# Round ten (the lead: "two-handers on the shoulder" out of a fight): carried as the longsword rests, the haft over the
		# right shoulder, head up behind it, the fist before the chest (rest_low under a lintel is unchanged).
		# 29 December (the lead): in one hand over the shoulder the left arm hung idle, walking, running and in a jump. Now both hands
		# are on the haft whenever it is out: low across the hips, the head up past the left side.
		rest = {gear_ik = _TWO_HAND, r = {fist = Vector3(-2.40, 0.40, 5.40), fwd = Vector3(0.84, 0.50, 0.20), up = Vector3(-0.45, 0.61, -0.65), pole = Vector3(-1.00, -0.50, 0.00)}},
		rest_low = {gear_ik = _STAFF_PLANTED, r = _R_POLE_LOW, l = _L_HANG},   # under a low lintel: tipped forward
		ready = {gear_ik = _TWO_HAND, hips = Vector3(0, -16, 0), torso = Vector3(2, -10, 0), head = Vector3(-2, 24, 0), feet = _FEET_STAGGER,
			# Port arms (the lead, 12-17: level across the hips it read as a stick): the rear fist before the right hip, the
			# haft rising across the body at 45 degrees, the head out past the left shoulder where it shows from both sides
			# (drawn to the turned body: aimed across a square chest, the head stood before the face and hid from behind).
			# (Lowered to 35 degrees, round nine: at 44 the haft hand stood so high that the blend into the overhead and right
			# wind-ups carried it across the face, test_windup_pose_face.)
			r = {fist = Vector3(-2.00, 1.20, 5.80), fwd = Vector3(0.85, 0.52, -0.10), up = Vector3(-0.45, 0.61, -0.65), pole = Vector3(-1.00, -0.50, 0.00)}},
		# Round nine (the lead: the haft lay level to the left in guard and read as a spear): port arms raised and pushed out,
		# the haft rising 40 degrees across the chest so the head stands above the left shoulder.
		block = {gear_ik = _TWO_HAND, torso = Vector3(0, 6, 0), feet = _FEET_GREAT,
			r = {fist = Vector3(-1.60, 3.80, 6.40), fwd = Vector3(0.77, 0.63, 0.10), up = Vector3(-0.29, 0.49, -0.82), pole = Vector3(-1.00, -0.50, 0.00)}},
	},
	&"polearm": {
		# Side-on, the point levelled at the foe across the forward hand.
		rest = {gear_ik = _STAFF_PLANTED, r = _R_STAFF, l = _L_HANG},   # upright, as heavy_2h rest
		rest_low = {gear_ik = _STAFF_PLANTED, r = _R_POLE_LOW, l = _L_HANG},   # under a low lintel: tipped forward
		# Ready (the owner's direction, 12-17; the lead's ruling the same night): both hands, side-on, knees bent and the
		# weight back, couched along the right flank, the rear fist behind the right hip and the point forward, a little out
		# and up, so that from behind the shaft runs past the body's right side.
		ready = {gear_ik = _TWO_HAND, hips = Vector3(0, -38, 0), torso = Vector3(0, -22, 0), head = Vector3(0, 58, 0), hips_offset = Vector3(0, -0.45, -0.4), feet = _FEET_SPEAR,
			r = _R_SPEAR_COUCH},
		block = {gear_ik = _TWO_HAND, hips = Vector3(0, -20, 0), torso = Vector3(0, 6, 0), head = Vector3(0, 14, 0), feet = _FEET_SPEAR,
			r = _R_CROSS_GUARD},
	},
	&"dagger": {
		rest = {r = _R_CARRY, l = _L_HANG},
		# Round nine (the owner's direction: low and forward, knees deep): crouched over wide feet, the trunk leaning in, the
		# dagger out before the right hip with its point up at the foe's belly, the empty hand forward as a ward.
		# (First drawn with the dagger before the belly: from behind both elbows stood out and no blade showed. Now the
		# body is bladed and the dagger held out past the right hip, point up and forward; the elbows hang down, not out.)
		# (Later: he stands. The camera looks down on him from behind and the tunic hides the knees, so the deep crouch over wide
		# feet read as kneeling, seen in the Sunken Vault. The hips came up from -1.1 to -0.5 and the feet in from 1.8 to 1.3.)
		ready = {hips = Vector3(0, -24, 0), torso = Vector3(9, -10, 0), head = Vector3(-6, 34, 0), hips_offset = Vector3(0, -0.5, -0.2), feet = _FEET_DAGGER,
			# Round ten (the lead: the blade pointed sideways from the front, the free hand lay across the belly): the point in at the
			# foe, the free hand up and forward at the breast, warding.
			# Round eleven (the lead: from the front the blade still read sideways): the wrist turned in, the point at the foe
			# (the trunk is turned 34 degrees; fwd was (0.15, 0.55, 0.82)).
			# Round twelve (the lead: from the front the blade was foreshortened to a dot): about 30 degrees right of the foe
			# and 20 up, so its length shows (probe_facing: weapon yaw was +5).
			r = {fist = Vector3(-7.80, 2.40, 3.00), fwd = Vector3(0.05, 0.35, 0.94), up = Vector3(-0.20, 0.92, -0.33), pole = Vector3(-0.60, -0.60, -0.50)},
			l = _L_READY},
		block = {torso = Vector3(0, 10, 0), head = Vector3(0, -10, 0), feet = _FEET_LONE,
			r = {fist = Vector3(-3.6, 6.0, 6.2), fwd = Vector3(0.82, 0.52, 0.22), up = Vector3(-0.15, 0.58, -0.80), pole = Vector3(-1.00, -0.10, -0.20)}, l = _L_GUARD},
	},
	# Bare hands (stage four, round five; a beggar starts with nothing else): a fighter's guard, left side to the foe, the lead
	# fist out before the chin, the other by the cheek, elbows down. At rest the arms are left to the walk (RigAnimator._stance).
	&"fists": {
		rest = {r = _R_HANG, l = _L_HANG},
		ready = {hips = Vector3(0, -20, 0), torso = Vector3(6, -14, 0), head = Vector3(-4, 32, 0), hips_offset = Vector3(0, -0.6, -0.2), feet = _FEET_LONE,
			r = {fist = Vector3(-2.90, 5.70, 5.00), fwd = Vector3(0.25, 0.45, -0.86), up = Vector3(-0.35, -0.80, -0.49), pole = Vector3(-0.70, -1.00, -0.20)},
			l = {fist = Vector3(2.40, 6.10, 7.40), fwd = Vector3(-0.25, 0.55, -0.79), up = Vector3(0.35, -0.75, -0.56), pole = Vector3(0.70, -1.00, -0.20)}},
		# Covered: both forearms up before the face, the chin down behind them.
		block = {torso = Vector3(12, -8, 0), head = Vector3(10, 8, 0), hips_offset = Vector3(0, -0.7, -0.3), feet = _FEET_LONE,
			r = {fist = Vector3(-1.90, 7.60, 5.80), fwd = Vector3(0.35, 0.14, -0.93), up = Vector3(-0.15, -0.97, -0.20), pole = Vector3(-0.60, -1.00, 0.20)},
			l = {fist = Vector3(1.90, 7.60, 6.20), fwd = Vector3(-0.35, 0.14, -0.93), up = Vector3(0.15, -0.97, -0.20), pole = Vector3(0.60, -1.00, 0.20)}},
	},
	# A crossbow (the bow's clock, RigAnimator._shooter_spec): the stock by the trigger hand, the other under the tiller; shouldered
	# to shoot, the cheek down to it; wound standing in its stirrup, both hands hauling the string up.
	&"crossbow": {
		rest = {torso = Vector3(2, 6, 0),
			r = {fist = Vector3(-5.40, 1.60, 3.60), fwd = Vector3(0.19, 0.77, 0.61), up = Vector3(-0.42, 0.62, -0.66), pole = Vector3(-0.90, -0.80, -0.40)},
			l = {fist = Vector3(-3.66, -0.40, 6.51), fwd = Vector3(0.42, -0.62, 0.66), up = Vector3(0.34, -0.57, -0.75), pole = Vector3(0.50, -1.00, 0.10)}},
		ready = {hips = Vector3(0, -16, 0), torso = Vector3(4, -10, 0), head = Vector3(-2, 26, 0), hips_offset = Vector3(0, -0.4, -0.2), feet = _FEET_LONE,
			r = {fist = Vector3(-3.80, 2.60, 3.60), fwd = Vector3(0.04, 1.00, 0.07), up = Vector3(-0.46, 0.08, -0.88), pole = Vector3(-0.90, -0.80, -0.40)},
			l = {fist = Vector3(-1.98, 2.84, 7.08), fwd = Vector3(0.46, -0.08, 0.88), up = Vector3(0.50, -0.80, -0.33), pole = Vector3(0.50, -1.00, 0.10)}},
		block = {torso = Vector3(4, 0, 0), feet = _FEET_LONE,
			r = {fist = Vector3(-3.40, 4.40, 4.60), fwd = Vector3(-0.40, 0.89, -0.20), up = Vector3(-0.80, -0.45, -0.40), pole = Vector3(-0.90, -0.80, -0.40)},
			l = {fist = Vector3(-0.50, 6.64, 6.05), fwd = Vector3(0.80, 0.45, 0.40), up = Vector3(0.58, -0.76, -0.29), pole = Vector3(0.50, -1.00, 0.10)}},
		drawn = {hips = Vector3(0, -24, 0), torso = Vector3(4, -16, 0), head = Vector3(6, 40, -8), hips_offset = Vector3(0, -0.4, 0.0), feet = _FEET_LONE,
			r = {fist = Vector3(-3.10, 5.90, 3.80), fwd = Vector3(0.00, 1.00, 0.00), up = Vector3(-0.62, -0.00, -0.78), pole = Vector3(-0.90, -0.80, -0.40)},
			l = {fist = Vector3(-0.67, 6.45, 6.85), fwd = Vector3(0.62, 0.00, 0.78), up = Vector3(0.47, -0.80, -0.37), pole = Vector3(0.50, -1.00, 0.10)}},
		loosed = {hips = Vector3(0, -24, 0), torso = Vector3(-1, -18, 0), head = Vector3(3, 42, -6), hips_offset = Vector3(0, -0.4, -0.5), feet = _FEET_LONE,
			r = {fist = Vector3(-3.30, 6.30, 3.20), fwd = Vector3(-0.10, 0.99, -0.13), up = Vector3(-0.60, -0.16, -0.78), pole = Vector3(-0.90, -0.80, -0.40)},
			l = {fist = Vector3(-1.01, 7.47, 6.18), fwd = Vector3(0.60, 0.16, 0.78), up = Vector3(0.55, -0.79, -0.26), pole = Vector3(0.50, -1.00, 0.10)}},
		wind = {hips_offset = Vector3(0, -1.8, -0.6), torso = Vector3(38, 0, 0), head = Vector3(-12, 0, 0), feet = _FEET_LONE,
			r = {fist = Vector3(-1.40, 1.60, 5.80), fwd = Vector3(0.10, 0.39, 0.92), up = Vector3(-0.10, 0.92, -0.38), pole = Vector3(-1.00, 0.30, -0.40)},
			l = {fist = Vector3(1.30, -0.80, 7.40), fwd = Vector3(-0.95, 0.00, 0.31), up = Vector3(0.24, 0.64, -0.73), pole = Vector3(1.00, 0.30, -0.40)}},
		wound = {hips_offset = Vector3(0, -0.4, -0.4), torso = Vector3(12, 0, 0), head = Vector3(8, 0, 0), feet = _FEET_LONE,
			r = {fist = Vector3(-1.40, 2.40, 5.20), fwd = Vector3(0.10, 0.39, 0.92), up = Vector3(-0.10, 0.92, -0.38), pole = Vector3(-1.00, 0.10, -0.60)},
			l = {fist = Vector3(1.20, 2.60, 6.00), fwd = Vector3(-0.95, 0.00, 0.31), up = Vector3(0.24, 0.56, -0.79), pole = Vector3(1.00, 0.10, -0.60)}},
	},
	# A sling: the cords doubled hanging from the right hand; whirled over the head (RigActor turns the cords), let go at the foe.
	&"sling": {
		rest = {r = _R_CARRY_SLING, l = _L_HANG},
		ready = {hips = Vector3(0, -24, 0), torso = Vector3(2, -10, 0), head = Vector3(0, 34, 0), hips_offset = Vector3(0, -0.4, -0.2), feet = _FEET_LONE,
			r = {fist = Vector3(-6.60, 2.60, 2.60), fwd = Vector3(0.10, 0.99, 0.10), up = Vector3(-0.20, 0.12, -0.97), pole = Vector3(-0.70, -0.60, -0.60)},
			l = _L_READY},
		block = {torso = Vector3(6, 4, 0), feet = _FEET_LONE,
			r = {fist = Vector3(-5.60, 4.60, 4.40), fwd = Vector3(0.10, 0.99, 0.10), up = Vector3(-0.30, 0.13, -0.95), pole = Vector3(-0.80, -0.80, -0.20)}, l = _L_GUARD},
		drawn = {hips = Vector3(0, -30, 0), torso = Vector3(-6, -14, 0), head = Vector3(4, 44, 0), hips_offset = Vector3(0, -0.4, -0.4), feet = _FEET_LONE,
			r = {fist = Vector3(-6.60, 10.60, 1.60), fwd = Vector3(0.00, 0.35, 0.94), up = Vector3(0.10, -0.94, 0.33), pole = Vector3(-1.00, -0.20, 0.20)},
			l = {wrist = Vector3(5.6, 4.6, 5.8), out = Vector3(0.3, 0.9, 0.2), pole = Vector3(0.5, -1.0, 0.1)}},
		loosed = {hips = Vector3(0, 6, 0), torso = Vector3(16, 18, 0), head = Vector3(-10, -20, 0), hips_offset = Vector3(0, -0.6, 1.0), feet = _FEET_LONE,
			r = {fist = Vector3(-3.60, 7.00, 8.40), fwd = Vector3(0.10, 0.97, 0.20), up = Vector3(-0.05, 0.21, -0.98), pole = Vector3(-0.90, -0.60, 0.00)}, l = _L_GUARD},
	},
	&"staff_channel": {
		# A walking staff at rest; channelling, it is planted forward and the free hand is raised to cast.
		# Upright at the right side, butt on the ground, the hand choked up the haft (gear_ik.z, voxels):
		# a hanging arm ends above where the staff's own grip would let the butt reach the ground. Ready is
		# the same planted staff with the free hand raised. Only the block brings it across the body.
		rest = {gear_ik = _STAFF_PLANTED, r = _R_STAFF, l = _L_HANG},
		# Round nine (the lead: no stiff arms out): ready, the staff leaves the ground and is carried at the right hip, its
		# head forward and up toward the foe, the body a little side-on and the free hand easy by the left hip (it used to
		# stand planted at arm's length with the other hand held up and out, a scarecrow from behind).
		ready = {hips = Vector3(0, -14, 0), torso = Vector3(0, -6, 0), head = Vector3(0, 20, 0), hips_offset = Vector3(0, -0.3, -0.2), feet = _FEET_LONE,
			r = {fist = Vector3(-7.00, 2.60, 3.40), fwd = Vector3(0.20, 0.70, 0.68), up = Vector3(-0.46, 0.68, -0.57), pole = Vector3(-1.00, -0.50, 0.00)},
			l = _L_GUARD},
		block = {torso = Vector3(0, 6, 0), feet = _FEET_LONE,
			r = {fist = Vector3(-6.0, 4.5, 6.0), fwd = Vector3(0.35, 0.90, 0.25), up = Vector3(0.0, 0.2, -1.0)},
			l = {fist = Vector3(7.4, 5.0, 4.6), fwd = Vector3(0.0, 1.0, 0.15), up = Vector3(-0.25, 0.0, -1.0), out = Vector3(1.0, 0.0, 0.2)}},
	},
	&"bow_draw": {
		# Bow low in the left hand, arrow hand easy. Ready, the stave is canted out to the left and forward,
		# its upper limb below the chin: it never stands in front of the face.
		# The stave stands near upright in the fist, belly and string toward the archer (combat-anim r2: it lay
		# across the forearm with the limbs curling under it).
		rest = {l = {fist = Vector3(6.9, 1.0, 1.6), pole = Vector3(0.2, -0.1, -1.0), fwd = Vector3(0.10, 0.95, 0.30), up = Vector3(-0.31, 0.38, -0.87), out = Vector3(1.0, 0.0, 0.0)}, r = _R_HANG},
		# Round nine (the owner's direction: the bow low across the body; the lead: no stiff arms out): the bow hand low before
		# the left hip, the stave leaning in across the body (a steeper cant bent the wrist past its limit on the way up to the draw); the string hand hangs
		# easy by the right hip (the stave used to stand out at arm's length to the left).
		ready = {hips = Vector3(0, -30, 0), torso = Vector3(0, -22, 0), head = Vector3(0, 46, 0),
			l = {fist = Vector3(6.40, 1.80, 4.40), fwd = Vector3(-0.20, 0.90, 0.40), up = Vector3(0.36, 0.44, -0.82), pole = Vector3(1.00, -0.30, -0.30)},
			r = {wrist = Vector3(-6.0, 2.6, 2.0), out = Vector3(-1.0, 0.0, 0.1), pole = Vector3(-0.3, -0.3, -1.0)}},   # round ten: _L_GUARD mirrored (it stood out stiffly)
		block = {torso = Vector3(0, 6, 0),
			l = {fist = Vector3(8.0, 4.6, 3.8), fwd = Vector3(0.0, 1.0, 0.1), up = Vector3(-0.95, 0.0, 0.3), out = Vector3(1.0, 0.0, 0.0)},
			r = {fist = Vector3(-6.8, 2.2, 3.4), fwd = Vector3(0.2, 0.3, 0.93), up = Vector3(0.0, 1.0, -0.3)}},
	},
}

## Guards by side (combat.style = directional): where the weapon or the shield goes to meet a blow from that side of him.
## `left` stops what comes at his left. One hand and two hands with their own fists; a shield is moved from its raised
## place: [wrist added, degrees its face turns to his left, degrees it tips up, degrees the trunk turns].
const SIDE_GUARDS := {
	&"one": {
		&"left": {torso = Vector3(0, 14, 0), head = Vector3(0, -14, 0), r = {fist = Vector3(0.60, 3.40, 6.60), fwd = Vector3(0.35, 0.92, 0.15), up = Vector3(-0.47, 0.31, -0.83), pole = Vector3(-0.60, -0.20, -0.80)}},
		&"right": {torso = Vector3(0, -14, 0), head = Vector3(0, 14, 0), r = {fist = Vector3(-6.40, 3.60, 5.20), fwd = Vector3(-0.12, 0.96, 0.25), up = Vector3(-0.52, 0.15, -0.84), pole = Vector3(-1.00, -0.10, -0.20)}},
		&"overhead": {torso = Vector3(-4, 6, 0), head = Vector3(4, -6, 0), r = {fist = Vector3(-5.20, 8.60, 6.20), fwd = Vector3(0.93, 0.20, 0.30), up = Vector3(0.34, -0.75, -0.56), pole = Vector3(-0.40, -1.00, -0.20)}},
		&"thrust": {torso = Vector3(6, 6, 0), head = Vector3(-6, -6, 0), r = {fist = Vector3(-3.60, 4.40, 6.20), fwd = Vector3(0.62, -0.62, 0.48), up = Vector3(-0.19, -0.71, -0.68), pole = Vector3(-0.60, -0.20, -0.80)}},
	},
	&"two": {
		&"left": {gear_ik = _TWO_HAND, torso = Vector3(0, 14, 0), head = Vector3(0, -14, 0), r = {fist = Vector3(-1.20, 3.00, 7.00), fwd = Vector3(0.58, 0.80, 0.14), up = Vector3(-0.42, 0.44, -0.79), pole = Vector3(-1.00, -0.10, -0.20)}},
		&"right": {gear_ik = _TWO_HAND, torso = Vector3(0, -14, 0), head = Vector3(0, 14, 0), r = {fist = Vector3(-3.60, 3.60, 6.60), fwd = Vector3(-0.22, 0.93, 0.30), up = Vector3(-0.50, 0.16, -0.85), pole = Vector3(-0.60, -0.20, -0.80)}},
		&"overhead": {gear_ik = _TWO_HAND, torso = Vector3(-4, 4, 0), head = Vector3(4, -4, 0), r = {fist = Vector3(-4.60, 7.60, 6.80), fwd = Vector3(0.94, 0.22, 0.25), up = Vector3(0.33, -0.56, -0.76), pole = Vector3(-0.40, -1.00, -0.20)}},
		&"thrust": {gear_ik = _TWO_HAND, torso = Vector3(6, 4, 0), head = Vector3(-6, -4, 0), r = {fist = Vector3(-2.40, 4.20, 6.40), fwd = Vector3(0.86, -0.32, 0.40), up = Vector3(0.18, -0.54, -0.82), pole = Vector3(-0.40, -1.00, -0.20)}},
	},
	&"shield": {&"left": [Vector3(2.0, -0.2, -0.6), 28.0, 0.0, 16.0], &"right": [Vector3(-2.6, 0.2, 0.4), -24.0, 0.0, -14.0],
		&"overhead": [Vector3(0.0, 2.8, 0.0), 0.0, 34.0, 0.0], &"thrust": [Vector3(0.0, -1.8, 0.6), 0.0, -8.0, 0.0]},
}


## The guard of `stance` turned to meet a blow from `side`, as blendable targets; the stance's own block where there is none.
static func side_guard(stance: StringName, side: StringName) -> Dictionary:
	var base := stance_spec(stance, &"block")
	if stance == &"staff_channel" or stance == &"bow_draw" or base.is_empty():
		return base
	var key := StringName("side/%s/%s" % [stance, side])
	if _cache.has(key):
		return _cache[key]
	var out := base.duplicate(true)
	if stance == &"shield_guard" or stance == &"buckler_guard":
		var row: Array = (SIDE_GUARDS[&"shield"] as Dictionary).get(side, [])
		if not row.is_empty():
			var l: Dictionary = out["l"]
			l.fist = (l.fist as Vector3) + (row[0] as Vector3)
			var turn := Basis(Vector3.UP, deg_to_rad(float(row[1]))) * Basis(Vector3.RIGHT, -deg_to_rad(float(row[2])))
			for d: String in ["fwd", "up", "out"]:
				l[d] = turn * (l[d] as Vector3)
			out["torso"] = (out.get("torso", Vector3.ZERO) as Vector3) + Vector3(0, float(row[3]), 0)
			out["head"] = (out.get("head", Vector3.ZERO) as Vector3) - Vector3(0, float(row[3]), 0)
	else:
		var rows: Dictionary = SIDE_GUARDS[&"two" if stance in [&"blade_2h", &"heavy_2h", &"polearm"] else &"one"]
		if rows.has(side):
			out.merge(RigPoseKit.canon(rows[side]), true)
	_cache[key] = out
	return out


## Full draw (bow_draw_weight 1): side-on from the feet, the bow arm all but straight toward the mark, the string hand at the
## corner of the mouth, the stave a little canted. RigAim turns the whole of it along the shot. The right
## arm here is only what a hand WITHOUT a string does (the rig's gear_ik takes the string when a bow is
## held): a salute beside the head that keeps any other item clear of it.
const BOW_DRAWN := {hips = Vector3(0, -78, 0), torso = Vector3(0, -6, 0), head = Vector3(0, 84, 0),
	l = {fist = Vector3(14.7, 6.81, 3.1), fwd = Vector3(-0.013, 0.990, 0.119), up = Vector3(-0.995, 0.0, -0.105), pole = Vector3(0.2, -1.0, -0.4), shoulder = Vector3(-1.11, -0.03, -0.74)},
	r = {fist = Vector3(-7.2, 6.8, 2.4), fwd = Vector3(-0.25, 0.93, -0.28), up = Vector3(-0.5, 0.0, -0.87)}}

## The nock (bow wind-up, before the draw): the string hand goes back to the quiver at the right hip, the body
## still in its ready turn (combat-anim; RigAnimator._bow_spec), the bow before his breast, clear of his face: it comes up
## to the eye with the arrow on it.
const BOW_NOCK := {hips = Vector3(0, -48, 0), torso = Vector3(0, -18, 0), head = Vector3(0, 62, 0),
	l = {fist = Vector3(11.5, 3.2, 5.6), fwd = Vector3(-0.013, 0.990, 0.119), up = Vector3(-0.995, 0.0, -0.105), pole = Vector3(0.2, -1.0, -0.4)},
	r = {wrist = Vector3(-6.6, 3.0, -0.8), out = Vector3(-1.0, 0.0, 0.0), pole = Vector3(-0.6, -0.4, 0.6)}}

## The loose: the string hand flies back past the right ear, open; the bow hand punches through and sags; the
## body stays side-on (the follow-through).
const BOW_LOOSED := {hips = Vector3(0, -78, 0), torso = Vector3(0, -6, 0), head = Vector3(0, 84, 0),
	l = {fist = Vector3(14.9, 6.3, 3.3), fwd = Vector3(-0.013, 0.990, 0.119), up = Vector3(-0.995, 0.0, -0.105), pole = Vector3(0.2, -1.0, -0.4), shoulder = Vector3(-1.11, -0.03, -0.74)},
	r = {wrist = Vector3(-8.2, 6.3, -0.4), out = Vector3(0.0, 0.0, 1.0), pole = Vector3(-0.8, -0.3, -0.5)}}

## Riding (combat-anim round two; RigAnimator._ride_pose): the rein fists low before the belt over the pommel,
## close together, knuckles forward. What the right hand holds is carried low along her off shoulder, point
## down and out, clear of her neck and of the rider's face; a staff is carried upright like a lance, a bow in
## the left fist canted up and out. The animator nods the fists with her head and lowers them in the forward seat.
const RIDE := {
	r = {fist = Vector3(-1.9, 1.5, 4.4), fwd = Vector3(-0.55, -0.45, 0.70), up = Vector3(-0.3, 0.9, 0.3)},
	l = {fist = Vector3(1.9, 1.5, 4.4), fwd = Vector3(0.55, -0.45, 0.70), up = Vector3(0.3, 0.9, 0.3)},
	# A drawn one-handed weapon is carried outward and up, the fist off the pommel to the right: held as the rein hand it
	# lay along her neck and passed into her shoulder at the gallop (the lead, 12-17; test_ride_pose SWORD).
	blade_r = {fist = Vector3(-3.6, 2.6, 4.0), fwd = Vector3(-0.45, 0.8, 0.4), up = Vector3(-0.19, 0.35, -0.92)},
	staff_r = {fist = Vector3(-2.4, 1.7, 4.4), fwd = Vector3(-0.22, 0.96, 0.18), up = Vector3(0.0, 0.18, -0.98)},
	bow_l = {fist = Vector3(2.2, 1.7, 4.4), fwd = Vector3(0.40, 0.62, 0.68), up = Vector3(-0.2, 0.75, -0.62)},
	# A long haft stands upright by his right hip, the butt outside his boot, as in a lance bucket: held as the rein hand it hung
	# point down past her knee (the lead, 12-22).
	haft_r = {fist = Vector3(-7.6, 2.2, 2.6), fwd = Vector3(-0.10, 0.97, 0.20), up = Vector3(0.0, 0.2, -0.97), pole = Vector3(-0.8, -0.3, -0.6)},
}

## The right hand at the hilt on the left hip, and over the right shoulder (RigAnimator._reach_layer).
const REACH_BELT := {fist = Vector3(2.9, -0.6, 4.0), fwd = Vector3(0.30, -0.72, -0.62), up = Vector3(-0.75, 0.25, -0.6), pole = Vector3(-1.0, -0.6, 0.2)}
const REACH_BACK := {fist = Vector3(-4.8, 7.8, -2.4), fwd = Vector3(0.1, 0.95, -0.3), up = Vector3(0.2, -0.3, -0.93), pole = Vector3(-0.8, 0.5, 0.4)}
## Fighting from the saddle (stage four, round six; SaddleFight, RigAnimator._ride_fight). The seat and the legs are the
## ride's; here is what the trunk adds to it and where the weapon hand goes. One hand cuts, whatever the weapon: the other
## has the reins (`l` is given only where it leaves them). Trunk degrees: x + forward, y + to his left, z + tips to his right.
##   right   up behind the right ear, down past her shoulder, away behind the boot, the trunk leaning out over it
##   left    up at the right, across over her mane and down on the near side, the trunk turned after it
##   jab     a haft under the arm, drawn back and thrust down at a man before her shoulder (`aim`: it points at him)
##   lance   couched under the arm (`aim`), braced: the trunk behind it
const RIDE_FIGHT := {
	&"right_wind": {torso = Vector3(-8, -26, 6), head = Vector3(6, 4, -4),
		r = {fist = Vector3(-9.4, 10.2, -0.6), fwd = Vector3(-0.20, 0.78, -0.59), up = Vector3(0.0, -0.60, -0.80), pole = Vector3(-1.0, 0.1, -0.4)}},
	&"right_mid": {torso = Vector3(8, 0, 22), head = Vector3(4, -22, -12),
		r = {fist = Vector3(-10.8, 4.6, 5.6), fwd = Vector3(-0.60, -0.30, 0.74), up = Vector3(-0.19, 0.95, 0.24), pole = Vector3(-0.9, 0.2, -0.5)}},
	&"right_end": {torso = Vector3(14, -14, 26), head = Vector3(0, -16, -14),
		r = {fist = Vector3(-11.0, 2.0, 1.6), fwd = Vector3(-0.50, -0.80, -0.33), up = Vector3(-0.42, 0.55, -0.72), pole = Vector3(-0.9, 0.1, -0.5)}},
	&"left_wind": {torso = Vector3(-6, -14, 3), head = Vector3(4, 32, 0),
		r = {fist = Vector3(-8.0, 11.4, 1.0), fwd = Vector3(-0.35, 0.80, -0.49), up = Vector3(-0.60, -0.55, -0.58), pole = Vector3(-1.0, 0.2, -0.2)}},
	&"left_mid": {torso = Vector3(14, 34, -15), head = Vector3(0, 12, 4),
		r = {fist = Vector3(-0.6, 5.4, 8.4), fwd = Vector3(0.46, 0.02, 0.89), up = Vector3(-0.70, 0.62, 0.35), pole = Vector3(-0.9, -0.2, 0.2)}},
	&"left_end": {torso = Vector3(18, 52, -21), head = Vector3(-4, 4, 8),
		r = {fist = Vector3(4.8, 2.6, 7.2), fwd = Vector3(0.80, -0.55, 0.25), up = Vector3(-0.52, -0.83, -0.18), pole = Vector3(-0.7, -0.2, 0.4)}},
	&"jab_wind": {aim = 1.0, torso = Vector3(-2, -16, 2), head = Vector3(6, 14, 0),
		r = {fist = Vector3(-7.6, 5.4, -1.6), up = Vector3(0.0, 1.0, 0.0), pole = Vector3(-0.7, 0.1, -1.0)}},
	&"jab_mid": {aim = 1.0, torso = Vector3(16, 8, 5), head = Vector3(-2, -6, 0),
		r = {fist = Vector3(-6.2, 5.0, 6.4), up = Vector3(0.0, 1.0, 0.0), pole = Vector3(-0.8, -0.2, -0.6)}},
	&"jab_end": {aim = 1.0, torso = Vector3(20, 12, 6), head = Vector3(-4, -8, 0),
		r = {fist = Vector3(-5.8, 4.8, 7.6), up = Vector3(0.0, 1.0, 0.0), pole = Vector3(-0.8, -0.2, -0.6)}},
	&"lance": {aim = 1.0, torso = Vector3(10, -12, 3), head = Vector3(-4, 10, 0),
		r = {fist = Vector3(-6.4, 3.8, 1.8), up = Vector3(0.0, 1.0, 0.0), pole = Vector3(-0.6, -0.1, -1.0)}},
	&"lance_braced": {aim = 1.0, torso = Vector3(24, -6, 3), head = Vector3(-18, 5, 0),
		r = {fist = Vector3(-6.2, 4.0, 3.0), up = Vector3(0.0, 1.0, 0.0), pole = Vector3(-0.6, -0.1, -1.0)}},
	&"lance_struck": {aim = 1.0, torso = Vector3(-14, -30, 6), head = Vector3(12, 22, 0),
		r = {fist = Vector3(-7.4, 4.6, -2.2), up = Vector3(0.0, 1.0, 0.0), pole = Vector3(-0.7, 0.1, -1.0)}},
}


static func ride_fight(name: StringName) -> Dictionary:
	return RIDE_FIGHT.get(name, {})

## Swing keys. blade = one hand; the left arm is left out, so it stays where the stance holds it (a shield
## stays up through a cut). heavy = two hands: the right is the rear hand and the left follows the haft
## (gear_ik); with arms this short a two-handed weapon cannot point across to the fighter's right or
## straight ahead, so these swings travel on the body's turn (PR1) and fall from high to low-left.
const ATTACKS := {
	&"blade_right_wind": {torso = Vector3(4, -40, 0), head = Vector3(0, 30, 0),
		r = {fist = Vector3(-10.6, 6.6, 0.2), fwd = Vector3(-0.25, 0.65, -0.72), up = Vector3(0.41, -0.60, -0.69)}},
	&"blade_right_mid": {torso = Vector3(6, 0, 0), head = Vector3(-6, 0, 0),
		r = {fist = Vector3(-6.6, 5.2, 5.4), fwd = Vector3(0.05, 0.05, 1.0), up = Vector3(-1.0, 0.0, 0.0)}},
	# The cut falls through to low left: the blade points down and across, so the pommel rises in front of
	# the right shoulder instead of folding back through the upper arm (gear clearance, per hero kit).
	&"blade_right_end": {torso = Vector3(0, 38, 0), head = Vector3(0, -28, 0),
		r = {fist = Vector3(-3.38, 4.64, 5.39), fwd = Vector3(0.55, -0.54, 0.63), up = Vector3(-0.76, -0.02, 0.65), pole = Vector3(-1.41, -0.36, -0.17)}},
	# The backhand is cocked low across the body, the fist under the chin: at shoulder height (6.0) the forearm
	# lay across the lower face from the front and both front three-quarters (rig/tests/test_windup_pose_face.gd).
	# The free or shield arm draws back to the hip, out of the backhand's path (test_weapon_fit "cross").
	# Round eight: the blade is cocked up and back over the left shoulder with the forearm straight behind the fist (the
	# old key laid it level across the chest, which no wrist allows: the solver lifted the elbow before the chin instead).
	&"blade_left_wind": {torso = Vector3(4, 38, 0), head = Vector3(0, -28, 0),
		r = {fist = Vector3(-1.5, 3.6, 5.8), fwd = Vector3(0.75, 0.60, -0.28), up = Vector3(-0.52, 0.27, -0.81), pole = Vector3(-1.00, -0.50, 0.00)},
		l = {wrist = Vector3(7.4, 1.6, -0.8), out = Vector3(1.0, 0.0, 0.0), pole = Vector3(0.3, -0.3, -1.0)}},
	&"blade_left_mid": {torso = Vector3(10, 4, 0), head = Vector3(-8, 0, 0),
		r = {fist = Vector3(-4.50, 5.20, 6.00), fwd = Vector3(0.00, 0.00, 1.00), up = Vector3(0.99, 0.13, 0.00)},
		l = {wrist = Vector3(7.4, 1.8, -0.6), out = Vector3(1.0, 0.0, 0.0), pole = Vector3(0.3, -0.3, -1.0)}},
	&"blade_left_end": {torso = Vector3(0, -35, 0), head = Vector3(0, 25, 0),
		# Round twelve (the lead: a true backhand that keeps its leading edge forward, so the edge need not flip): the arm
		# out at the right at shoulder height, the blade 20 degrees right of the trunk's front and level, the hand turned so
		# the edge that led through the cut still faces the sweep (right and back). It was fist (-8.4, 4.6, 3.0), the blade
		# 49 degrees right and the TRAILING edge forward (up (-0.64, -0.13, -0.76)), which made the edge roll change edge at t19.
		r = {fist = Vector3(-9.00, 5.60, 3.00), fwd = Vector3(-0.34, 0.00, 0.94), up = Vector3(0.94, 0.00, 0.34), pole = Vector3(-1.09, -0.57, 0.07)}},
	# Raised beside the head, a voxel further out and back than the cut's own line, the face turned away from
	# the fist: from the front three-quarter the arm frames the face instead of lying across it (AI round 3).
	# The empty guard hand drops out and down for balance while the sword goes up (combat-anim, lead 12-16: left
	# at the guard it came up before the face as the head counter-turned).
	&"blade_overhead_wind": {torso = Vector3(-12, -10, 0), head = Vector3(8, 18, 0),
		# Round ten (the lead: from behind the blade pointed at the camera, a stub): the point stands up and back, 58 degrees.
		r = {fist = Vector3(-8.20, 10.40, 1.60), fwd = Vector3(-0.40, 0.85, -0.35), up = Vector3(-0.53, -0.52, -0.66)},
		l = {wrist = Vector3(7.2, 1.8, 1.8), out = Vector3(1.0, 0.0, 0.2)}},
	# Round thirteen: the lone sword's own overhead wind-up (CLASS_SWINGS "lone"). Its ready points in at the foe, and the
	# family's wind-up, reached from there, carried the fist across the face from his right (windup face): the fist is
	# drawn further out and back on its way up, the point the same. (Round fourteen: further still, from the hilt at
	# his centre; was fist (-8.8, 10.2, 0.4).)
	&"lone_overhead_wind": {torso = Vector3(-12, -10, 0), head = Vector3(8, 27, 0),   # round fourteen: the head turned further from the rising fist (was 18; 30 met the left forearm)
		r = {fist = Vector3(-10.60, 10.90, -0.75), fwd = Vector3(-0.42, 0.83, -0.36), up = Vector3(-0.54, -0.54, -0.65), pole = Vector3(-0.50, -0.97, -0.73)},
		l = {wrist = Vector3(7.14, 1.88, 1.60), out = Vector3(0.98, -0.02, 0.21), pole = Vector3(0.16, -0.51, -0.49)}},
	# Throws (Throwing): a javelin over the shoulder, level and pointing at the mark, the whole side drawn back from it; an axe,
	# a knife or a stone from behind the ear. The mid key is where it leaves the hand. The off hand reaches out before him
	# and is pulled in as the arm comes over.
	&"throw_javelin_wind": {hips = Vector3(0, -34, 0), torso = Vector3(-3, -30, 4), head = Vector3(4, 60, 0), hips_offset = Vector3(0, -0.4, -1.0), feet = Vector3(0, -1.2, 0),
		r = {fist = Vector3(-10.4, 8.6, 0.6), fwd = Vector3(0.80, 0.05, 0.60), up = Vector3(-0.04, 1.0, -0.03), pole = Vector3(-0.9, -0.3, -0.4)},
		l = {wrist = Vector3(9.2, 3.8, 3.4), out = Vector3(0.3, 1.0, 0.0), pole = Vector3(0.6, -0.6, 0.2)}},
	&"throw_javelin_mid": {hips = Vector3(0, -6, 0), torso = Vector3(12, 6, 0), head = Vector3(-8, 0, 0), hips_offset = Vector3(0, -0.3, 1.4), feet = Vector3(0.2, 3.4, 0),
		r = {fist = Vector3(-5.4, 9.4, 6.2), fwd = Vector3(0.0, 0.04, 1.0), up = Vector3(0.0, 1.0, -0.04), pole = Vector3(-0.9, 0.0, -0.2)},
		l = {wrist = Vector3(6.6, 2.6, 1.6), out = Vector3(1.0, 0.0, 0.0), pole = Vector3(0.5, -0.5, -0.8)}},
	&"throw_javelin_end": {hips = Vector3(0, 16, 0), torso = Vector3(26, 26, 0), head = Vector3(-18, -34, 0), hips_offset = Vector3(0, -0.6, 1.8), feet = Vector3(0.4, 4.2, 0),
		r = {fist = Vector3(-1.2, 2.4, 7.2), fwd = Vector3(0.45, -0.40, 0.80), up = Vector3(0.0, 0.9, 0.43), pole = Vector3(-0.8, -0.3, 0.2)},
		l = {wrist = Vector3(7.2, 1.4, -1.4), out = Vector3(1.0, 0.0, 0.0), pole = Vector3(0.4, -0.3, -1.0)}},
	&"throw_hand_wind": {hips = Vector3(0, -22, 0), torso = Vector3(2, -28, 3), head = Vector3(4, 46, 0), hips_offset = Vector3(0, -0.3, -0.8), feet = Vector3(0, -1.0, 0),
		r = {fist = Vector3(-8.6, 9.6, -1.4), fwd = Vector3(-0.15, 0.72, -0.68), up = Vector3(0.0, -0.69, -0.73), pole = Vector3(-1.0, 0.0, -0.3)},
		l = {wrist = Vector3(8.8, 3.6, 3.6), out = Vector3(0.3, 1.0, 0.0), pole = Vector3(0.6, -0.6, 0.2)}},
	&"throw_hand_mid": {hips = Vector3(0, -4, 0), torso = Vector3(12, 6, 0), head = Vector3(-8, 0, 0), hips_offset = Vector3(0, -0.3, 1.2), feet = Vector3(0.2, 3.2, 0),
		r = {fist = Vector3(-5.2, 9.2, 6.4), fwd = Vector3(0.0, 0.55, 0.84), up = Vector3(0.0, 0.84, -0.55), pole = Vector3(-0.9, 0.0, -0.2)},
		l = {wrist = Vector3(6.6, 2.4, 1.2), out = Vector3(1.0, 0.0, 0.0), pole = Vector3(0.5, -0.5, -0.8)}},
	&"throw_hand_end": {hips = Vector3(0, 16, 0), torso = Vector3(24, 28, 0), head = Vector3(-16, -34, 0), hips_offset = Vector3(0, -0.5, 1.6), feet = Vector3(0.4, 4.0, 0),
		r = {fist = Vector3(0.4, 2.6, 7.0), fwd = Vector3(0.40, -0.66, 0.64), up = Vector3(0.1, 0.72, 0.68), pole = Vector3(-0.8, -0.3, 0.2)},
		l = {wrist = Vector3(7.2, 1.4, -1.4), out = Vector3(1.0, 0.0, 0.0), pole = Vector3(0.4, -0.3, -1.0)}},
	&"blade_overhead_mid": {torso = Vector3(0, 10, 0),
		r = {fist = Vector3(-6.6, 9.0, 5.0), fwd = Vector3(-0.10, 0.70, 0.70), up = Vector3(0.0, 0.7, -0.7)}},
	&"blade_overhead_end": {torso = Vector3(22, 12, 0), head = Vector3(-15, -10, 0),
		r = {fist = Vector3(-5.6, 5.3, 6.0), fwd = Vector3(0.10, -0.02, 0.99), up = Vector3(0.0, 1.0, 0.02)}},
	# The thrust is a lunge, not a twist: the fist drives along the blade's own line (a turning chest swings a
	# long point sideways faster than the arm drives it, test_weapon_fit "thrust").
	&"blade_thrust_wind": {grip = "thrust", torso = Vector3(0, -10, 0), head = Vector3(0, 9, 0),
		r = {fist = Vector3(-7.6, 2.8, -0.6), fwd = Vector3(0.30, 0.06, 0.95), up = Vector3(-0.60, 0.79, 0.14), pole = Vector3(-1.00, -0.50, 0.00)}},
	&"blade_thrust_mid": {grip = "thrust", hips_offset = Vector3(0, -0.1, 0.6), torso = Vector3(2, -7, 0), head = Vector3(-1, 6, 0),
		r = {fist = Vector3(-5.4, 4.9, 3.8), fwd = Vector3(0.30, 0.05, 0.95), up = Vector3(0.0, 1.0, 0.0)}},
	&"blade_thrust_end": {grip = "thrust", hips_offset = Vector3(0, -0.2, 1.4), torso = Vector3(5, -4, 0), head = Vector3(-3, 3, 0),
		r = {fist = Vector3(-4.0, 5.2, 7.0), fwd = Vector3(0.30, 0.04, 0.95), up = Vector3(0.04, 1.00, -0.05), pole = Vector3(-0.80, -0.50, -0.30)}},
	# Shove: the left forearm (and whatever is strapped to it) drives forward, face on.
	&"blade_shove_wind": {torso = Vector3(0, 18, 0), head = Vector3(0, -15, 0), r = _R_LOW_GUARD, l = _L_SHIELD_UP},
	&"blade_shove_hit": {torso = Vector3(8, -12, 0), head = Vector3(0, 10, 0), r = _R_LOW_GUARD,
		l = {wrist = Vector3(3.8, 4.8, 5.6), out = Vector3(0.1, 0.0, 1.0), pole = Vector3(1.0, -0.5, 0.3), shoulder = Vector3(0.0, -0.3, 1.5)}},
	# The staff is swung in one hand whatever the direction asked: drawn back upright, then thrown forward.
	&"staff_wind": {torso = Vector3(0, -20, 0), head = Vector3(0, 16, 0),
		r = {fist = Vector3(-7.4, 4.6, 1.6), fwd = Vector3(0.0, 0.98, -0.2), up = Vector3(0.0, 0.0, -1.0)}},
	&"staff_mid": {torso = Vector3(2, 0, 0),
		r = {fist = Vector3(-7.2, 5.0, 3.6), fwd = Vector3(0.0, 1.0, 0.1), up = Vector3(0.0, 0.0, -1.0)}},
	&"staff_end": {torso = Vector3(6, 14, 0), head = Vector3(-4, -10, 0),
		r = {fist = Vector3(-6.8, 5.2, 5.6), fwd = Vector3(0.08, 0.80, 0.60), up = Vector3(-0.54, 0.54, -0.64), pole = Vector3(-1.00, -0.10, -0.20)}},
	&"staff_hit": {torso = Vector3(6, 14, 0), head = Vector3(-4, -10, 0),
		r = {fist = Vector3(-6.8, 5.2, 5.6), fwd = Vector3(0.08, 0.80, 0.60), up = Vector3(0.0, 0.6, -0.8)}},
	# Spell gestures (combat-anim): the staff's cast per spell, both hands. RigAnimator picks
	# staff_<spell_gesture>_<wind|mid|end>; the wind-up is held while the charge fills.
	# Flame: a thrust. Drawn back at the hip with the free palm out to kindle it, then driven at the foe while the
	# palm pulls back to the chest.
	&"staff_flame_wind": {torso = Vector3(-2, -6, 0), head = Vector3(0, 5, 0),
		r = {fist = Vector3(-7.0, 3.0, -0.4), fwd = Vector3(0.18, 0.10, 0.98), up = Vector3(-0.67, 0.74, 0.05), pole = Vector3(-1.00, -0.50, 0.00)},
		l = {wrist = Vector3(7.0, 2.4, 3.4), out = Vector3(0.2, 0.0, 1.0)}},
	&"staff_flame_mid": {grip = "thrust", torso = Vector3(2, -4, 0), head = Vector3(-2, 4, 0),
		r = {fist = Vector3(-5.8, 4.6, 5.6), fwd = Vector3(0.18, 0.10, 0.98), up = Vector3(0.0, 0.99, -0.10)},
		l = {wrist = Vector3(6.2, 4.4, 2.8), out = Vector3(1.0, 0.0, 0.2)}},
	&"staff_flame_end": {grip = "thrust", hips_offset = Vector3(0, -0.4, 1.0), torso = Vector3(8, 0, 0), head = Vector3(-5, 0, 0),
		r = {fist = Vector3(-5.2, 4.8, 6.8), fwd = Vector3(0.18, 0.10, 0.98), up = Vector3(0.57, 0.80, -0.19), pole = Vector3(-1.00, -0.10, -0.20)},
		l = {wrist = Vector3(6.4, 3.8, 1.8), out = Vector3(1.0, 0.0, 0.0)}},
	# Tide: a sweep. Swung out low to the right with the body wound, then carried across at the waist to the left,
	# the free hand sweeping out with it.
	&"staff_tide_wind": {torso = Vector3(2, -30, 0), head = Vector3(0, 24, 0),
		r = {fist = Vector3(-8.4, 2.6, 2.0), fwd = Vector3(-0.5, 0.35, 0.79), up = Vector3(-0.38, 0.73, -0.56), pole = Vector3(-1.00, -0.50, 0.00)},
		l = {wrist = Vector3(5.0, 3.6, 4.4), out = Vector3(0.0, -1.0, 0.2)}},
	&"staff_tide_mid": {torso = Vector3(4, 0, 0), head = Vector3(-2, 0, 0),
		r = {fist = Vector3(-4.5, 3.4, 6.2), fwd = Vector3(0.25, 0.2, 0.95), up = Vector3(0.0, 1.0, -0.2)},
		l = {wrist = Vector3(6.6, 3.8, 3.2), out = Vector3(1.0, 0.0, 0.2)}},
	&"staff_tide_end": {torso = Vector3(4, 30, 0), head = Vector3(0, -22, 0),
		r = {fist = Vector3(-1.0, 3.6, 6.4), fwd = Vector3(0.8, 0.25, 0.55), up = Vector3(0.08, 0.86, -0.50), pole = Vector3(-1.00, -0.10, -0.20)},
		l = {wrist = Vector3(7.6, 4.2, 0.8), out = Vector3(1.0, 0.0, -0.2)}},
	# Storm: the staff raised. Lifted high beside the head with the free hand up and the chest arched to the sky,
	# then brought down to point at the foe.
	&"staff_storm_wind": {torso = Vector3(-12, -8, 0), head = Vector3(-8, 6, 0),
		r = {fist = Vector3(-8.4, 10.4, -1.6), fwd = Vector3(0.1, 0.75, 0.65), up = Vector3(-0.40, -0.57, 0.72), pole = Vector3(-1.0, -0.5, 0.0)},
		l = {wrist = Vector3(8.0, 3.0, -0.4), out = Vector3(0.0, -0.3, 1.0)}},
	&"staff_storm_mid": {torso = Vector3(0, 4, 0),
		r = {fist = Vector3(-6.6, 9.0, 5.0), fwd = Vector3(-0.10, 0.70, 0.70), up = Vector3(0.0, 0.7, -0.7)},
		l = {wrist = Vector3(6.8, 6.2, 4.0), out = Vector3(1.0, 0.0, 0.2)}},
	&"staff_storm_end": {torso = Vector3(16, 8, 0), head = Vector3(-10, -6, 0),
		r = {fist = Vector3(-5.6, 4.5, 6.2), fwd = Vector3(0.1, 0.2, 0.97), up = Vector3(0.0, 0.97, -0.2)},
		l = {wrist = Vector3(6.6, 4.0, 2.4), out = Vector3(1.0, 0.0, 0.0)}},

	# Cocked back over the right shoulder, the rear fist at the right hip and the haft up behind it (combat-anim:
	# with the fist before the chest and the haft upright the forward hand rose past the chin on the way up).
	&"heavy_right_wind": {hips = Vector3(0, -24, 0), torso = Vector3(0, -34, 0), head = Vector3(0, 26, 0),
		# (Stage four, round five: nearer the body, the haft steeper: the forward hand hung 12 cm off it at the end of the wind-up.)
		r = {fist = Vector3(-6.25, 2.72, 5.18), fwd = Vector3(-0.51, 0.80, -0.31), up = Vector3(-0.29, -0.50, -0.81), pole = Vector3(-0.09, -1.17, -1.98)}},
	# The heavy cut from the right at its top (the lead: "a deep twist with the back turned to the foe and the weapon low and far
	# behind"): the trunk wound right round, the hands before the belly, the haft trailing behind him and down; and its end: carried
	# round by the weight.
	&"heavy_right_low": {hips = Vector3(0, -44, 0), torso = Vector3(10, -54, 0), head = Vector3(-6, 84, 0), hips_offset = Vector3(0, -1.6, -0.5),
		r = {fist = Vector3(-0.04, 2.80, 4.95), fwd = Vector3(-0.88, -0.44, 0.18), up = Vector3(-0.44, 0.63, -0.64), pole = Vector3(-1.26, 0.35, -0.32)}},
	&"heavy_right_round": {hips = Vector3(0, 20, 0), torso = Vector3(12, 48, 0), head = Vector3(-8, -52, 0), hips_offset = Vector3(0, -0.8, 0.6),
		r = {fist = Vector3(-2.8, 3.6, 5.4), fwd = Vector3(0.86, -0.25, 0.45), up = Vector3(-0.3, 0.0, -0.95)}},
	&"heavy_left_low": {hips = Vector3(0, 40, 0), torso = Vector3(12, 56, 0), head = Vector3(-8, -84, 0), hips_offset = Vector3(0, -1.7, -0.5),
		r = {fist = Vector3(-1.14, 2.38, 5.75), fwd = Vector3(0.86, -0.37, 0.35), up = Vector3(0.26, -0.27, -0.93), pole = Vector3(-1.23, -0.22, -0.03)}},
	&"heavy_left_round": {hips = Vector3(0, -26, 0), torso = Vector3(10, -52, 0), head = Vector3(-8, 60, 0), hips_offset = Vector3(0, -0.8, 0.6),
		r = {fist = Vector3(-2.8, 3.6, 5.4), fwd = Vector3(0.90, -0.08, 0.43), up = Vector3(-0.3, 0.0, -0.95)}},
	&"heavy_right_mid": {hips = Vector3(0, -20, 0), torso = Vector3(8, -44, 0), head = Vector3(-8, 40, 0),
		r = {fist = Vector3(-1.8, 3.2, 6.0), fwd = Vector3(0.80, 0.16, 0.57), up = Vector3(-0.3, 0.0, -0.95)}},
	&"heavy_right_end": {torso = Vector3(14, 28, 0), head = Vector3(-10, -22, 0),
		r = {fist = Vector3(-2.8, 3.6, 5.4), fwd = Vector3(0.86, -0.25, 0.45), up = Vector3(-0.3, 0.0, -0.95)}},
	# The backhand is cocked over the LEFT shoulder, the hands low before the belly and the haft back past the
	# shoulder (combat-anim: the old key held both fists up before the face, polish README).
	&"heavy_left_wind": {torso = Vector3(4, 44, 0), head = Vector3(0, -34, 0),
		r = {fist = Vector3(0.8, 2.8, 6.8), fwd = Vector3(0.85, 0.48, -0.15), up = Vector3(0.0, 0.0, -1.0)}},
	&"heavy_left_mid": {torso = Vector3(10, 0, 0), head = Vector3(-8, 0, 0),
		r = {fist = Vector3(-3.0, 4.2, 5.4), fwd = Vector3(0.90, 0.15, 0.40), up = Vector3(0.0, 0.0, -1.0)}},
	&"heavy_left_end": {hips = Vector3(0, -12, 0), torso = Vector3(8, -40, 0), head = Vector3(-6, 36, 0),
		r = {fist = Vector3(-2.8, 3.6, 5.4), fwd = Vector3(0.90, -0.08, 0.43), up = Vector3(-0.3, 0.0, -0.95)}},
	# A two-handed overhead is wound up in BOTH hands (stage four, round five; the lead: "the left hand has let go and reaches
	# forward"): the fists by the right shoulder below the chin, the haft standing up past the right ear with the head high and
	# back, the trunk wound to the right and leaning away, so that the left arm reaches; the forward hand slides down the haft to
	# the other as it is hoisted (`slide_l`) and up again as the blow falls. With arms this short the fists cannot go above
	# the head without crossing the face; the weapon goes up instead.
	&"heavy_overhead_wind": {slide_l = 1.0, hips = Vector3(0, -16, 0), torso = Vector3(-9, -31, 0), head = Vector3(9, 41, 0),
		r = {fist = Vector3(-7.50, 3.60, 4.50), fwd = Vector3(-0.10, 0.97, -0.20), up = Vector3(0.02, -0.20, -0.98), pole = Vector3(-1.16, -0.22, -0.28)}},
	# The heavy overhead at its top (the lead: "hands above the helmet, the head of the weapon high and behind, chest open, weight on
	# the back foot"): the body stands nearly side-on to the foe, so that both arms reach up before the chest and beside the face,
	# not across it; the weapon's head hangs high behind him.
	&"heavy_overhead_high": {slide_l = 1.0, hips = Vector3(0, -44, 0), torso = Vector3(-10, -33, 0), head = Vector3(10, 70, 0), hips_offset = Vector3(0, -0.5, -0.6),
		r = {fist = Vector3(-3.37, 8.71, 5.87), fwd = Vector3(-0.37, 0.89, -0.28), up = Vector3(-0.13, -0.35, -0.93), pole = Vector3(-1.07, -0.42, -0.82)}},
	&"heavy_overhead_mid": {hips = Vector3(0, -6, 0), torso = Vector3(4, -32, 0), head = Vector3(-2, 32, 0),
		r = {fist = Vector3(-2.01, 3.95, 5.73), fwd = Vector3(0.76, 0.54, 0.35), up = Vector3(-0.46, 0.07, -0.88), pole = Vector3(-0.99, -0.79, -0.01)}},
	&"heavy_overhead_end": {hips_offset = Vector3(0, -1.0, 0.5), hips = Vector3(0, -6, 0), torso = Vector3(12, -34, 0), head = Vector3(-8, 34, 0),
		r = {fist = Vector3(-3.60, 4.93, 6.63), fwd = Vector3(0.95, -0.10, 0.29), up = Vector3(0.22, -0.45, -0.87), pole = Vector3(-0.30, -0.90, -0.30)}},
	# The language of the blows (test_blow_reach): what may be parried comes from above, what may not comes low. A great weapon's wide
	# cut that may be parried is drawn up over the shoulder and falls slanting, round and down; one that breaks any guard is drawn low
	# behind a back turned to the foe and hewn up before him.
	&"heavy_slant_wind": {slide_l = 1.0, hips = Vector3(0, -44, 0), torso = Vector3(-10, -33, 0), head = Vector3(10, 70, 0), hips_offset = Vector3(0, -0.5, -0.6),
		r = {fist = Vector3(-3.37, 8.71, 5.87), fwd = Vector3(-0.37, 0.89, -0.28), up = Vector3(-0.13, -0.35, -0.93), pole = Vector3(-1.07, -0.42, -0.82)}},
	&"heavy_slant_mid": {hips = Vector3(0, -12, 0), torso = Vector3(8, -30, 0), head = Vector3(-6, 34, 0),
		r = {fist = Vector3(-2.0, 4.2, 6.0), fwd = Vector3(0.74, 0.34, 0.58), up = Vector3(-0.34, 0.03, -0.94)}},
	&"heavy_slant_end": {hips = Vector3(0, 20, 0), torso = Vector3(14, 44, 0), head = Vector3(-10, -50, 0), hips_offset = Vector3(0, -1.0, 0.6),
		r = {fist = Vector3(-2.8, 3.2, 5.6), fwd = Vector3(0.80, -0.45, 0.40), up = Vector3(-0.3, 0.0, -0.95)}},
	&"heavy_under_wind": {hips = Vector3(0, -44, 0), torso = Vector3(16, -54, 0), head = Vector3(-12, 84, 0), hips_offset = Vector3(0, -3.0, -0.6),
		r = {fist = Vector3(-0.04, 2.60, 4.95), fwd = Vector3(-0.84, -0.52, 0.16), up = Vector3(-0.49, 0.62, -0.61), pole = Vector3(-1.26, 0.35, -0.32)}},
	&"heavy_under_mid": {hips = Vector3(0, -14, 0), torso = Vector3(14, -24, 0), head = Vector3(-12, 32, 0), hips_offset = Vector3(0, -2.2, 0.8),
		r = {fist = Vector3(-2.4, 2.4, 6.2), fwd = Vector3(0.42, -0.24, 0.87), up = Vector3(-0.04, 0.96, 0.28), pole = Vector3(-0.60, -0.70, -0.40)}},
	&"heavy_under_end": {hips = Vector3(0, 6, 0), torso = Vector3(-4, -6, 0), head = Vector3(2, 2, 0), hips_offset = Vector3(0, -0.4, 1.0),
		r = {fist = Vector3(-2.4, 6.2, 6.2), fwd = Vector3(0.3, 0.76, 0.57), up = Vector3(-0.37, 0.65, -0.67), pole = Vector3(-0.60, -0.70, -0.40)}},
	# The same with a sword in one hand: drawn back low beside a bent knee, and round at the height of the knees and hips.
	&"blade_low_wind": {hips = Vector3(0, -26, 0), torso = Vector3(14, -44, 0), head = Vector3(-10, 62, 0), hips_offset = Vector3(0, -2.8, -0.6),
		r = {fist = Vector3(-6.8, 1.2, -0.6), fwd = Vector3(-0.62, -0.42, -0.66), up = Vector3(-0.25, 0.91, -0.34)}},
	&"blade_low_mid": {hips = Vector3(0, -6, 0), torso = Vector3(14, -14, 0), head = Vector3(-10, 18, 0), hips_offset = Vector3(0, -2.6, 0.6),
		r = {fist = Vector3(-5.0, 1.8, 6.0), fwd = Vector3(0.2, -0.16, 0.97), up = Vector3(0.22, 0.97, 0.12)}},
	&"blade_low_end": {hips = Vector3(0, 14, 0), torso = Vector3(12, 36, 0), head = Vector3(-8, -42, 0), hips_offset = Vector3(0, -1.6, 0.6),
		r = {fist = Vector3(1.0, 3.2, 6.2), fwd = Vector3(0.95, 0.02, 0.3), up = Vector3(0.22, 0.65, -0.73)}},
	&"heavy_thrust_wind": {grip = "thrust", hips = Vector3(0, -18, 0), torso = Vector3(0, -38, 0), head = Vector3(0, 48, 0),
		r = {fist = Vector3(-5.2, 4.0, 5.0), fwd = Vector3(0.985, 0.08, 0.15), up = Vector3(0.0, 1.0, 0.0)}},   # round eleven: fist 0.4 higher (was 3.6; at 4.8 the haft hand crossed the face, test_windup_pose_face)
	&"heavy_thrust_mid": {grip = "thrust", hips = Vector3(0, -18, 0), torso = Vector3(4, -36, 0), head = Vector3(-2, 46, 0),
		r = {fist = Vector3(-3.2, 6.9, 5.4), fwd = Vector3(0.985, 0.08, 0.15), up = Vector3(-0.1, 0.8, -0.6)}},   # round eleven: fist 1.4 higher (was 5.5) and the blade on the wind-up's line (fwd y was -0.06), over the front thigh: the visible stagger lowers the body (test_rig hit_zones)
	&"heavy_thrust_end": {grip = "thrust", hips_offset = Vector3(0, -0.5, 1.2), hips = Vector3(0, -18, 0), torso = Vector3(8, -34, 0), head = Vector3(-6, 44, 0),
		r = {fist = Vector3(-1.0, 7.1, 5.6), fwd = Vector3(0.985, 0.08, 0.15), up = Vector3(-0.1, 0.6, -0.8)}},   # (fist y was 5.7)
	&"heavy_shove_wind": {torso = Vector3(0, 8, 0),
		r = {fist = Vector3(-3.4, 5.0, 5.4), fwd = Vector3(0.98, 0.18, 0.05), up = Vector3(0.14, -0.53, -0.84), pole = Vector3(-0.30, -0.90, -0.30)}},
	&"heavy_shove_hit": {torso = Vector3(10, 0, 0),
		r = {fist = Vector3(-3.2, 5.4, 6.4), fwd = Vector3(0.98, 0.18, 0.05), up = Vector3(0.0, 0.0, -1.0)}},
}

## Keys a two-handed HEAVY blow plays in place of the light one's ("<dir>_<part>" -> the key's own tail): RigAnimator._key_spec.
const HEAVY_KEYS := {"overhead_wind": "overhead_high", "right_wind": "right_low", "left_wind": "left_low", "right_end": "right_round", "left_end": "left_round"}

## `grip = "thrust"` on a swing key (the lead's ruling, 12-17): the weapon hand holds the handle in the thrust grip there,
## laid diagonally across the palm, so that blade and forearm can stand 150 to 170 degrees apart (the hammer grip, 90
## degrees plus the slant plus the wrist, ends at 136). RigAnimator.thrust_grip gives its weight per tick; the hand
## that does it is the weapons lane's. Reach is not changed by it.

## Stances that swing their own way: stance -> key prefix in ATTACKS ("<prefix>_wind|mid|end|hit").
const STANCE_SWINGS := {&"staff_channel": "staff"}

## Blows drawn per weapon class (the owner's direction, 12-17: Dark Souls weight). A stance here looks up
## "<prefix>_<dir>_<part>" first and falls back to its family's key; the timing stays the moveset's.
const CLASS_SWINGS := {&"shield_guard": "shield", &"blade_2h": "great", &"polearm": "spear", &"blade_1h": "lone", &"fists": "fist"}

## The class blows. Every hand's `up` (the way its forearm leaves the wrist) points back toward its own shoulder, so the
## wrist is near straight and the elbow free (the lead's wrist limit, 12-17); the edge is turned to lead by the live
## frames' roll (RigActor._edge_roll), as far as the wrist lets it. Anticipation: the hips turn first, then the shoulders, the weapon last (wind); the strike drags the
## body after it with a step onto the front foot (mid, the contact); the mass carries on well past the target (end, the
## follow-through); the recovery is the clip's return to the stance.
const CLASS_ATTACKS := {
	# Bare hands: the straight right (right), the LEFT hook (left; RigActor._segment and ViewModel strike with that hand too),
	# the uppercut (overhead) and the straight right to the body (thrust). The other fist stays home by the cheek.
	&"fist_right_wind": {hips = Vector3(0, -26, 0), torso = Vector3(4, -26, 0), head = Vector3(-2, 48, 0), hips_offset = Vector3(0, -0.6, -0.6),
		r = {fist = Vector3(-4.60, 5.00, 2.80), fwd = Vector3(0.30, 0.62, -0.72), up = Vector3(-0.25, -0.68, -0.69), pole = Vector3(-0.90, -0.90, -0.40)},
		l = {fist = Vector3(2.40, 6.10, 7.40), fwd = Vector3(-0.25, 0.55, -0.79), up = Vector3(0.35, -0.75, -0.56), pole = Vector3(0.70, -1.00, -0.20)}},
	&"fist_right_mid": {hips = Vector3(0, 2, 0), torso = Vector3(8, 10, 0), head = Vector3(-6, -8, 0), hips_offset = Vector3(0, -0.6, 0.9),
		r = {fist = Vector3(-2.60, 5.50, 8.80), fwd = Vector3(0.80, 0.60, 0.00), up = Vector3(-0.14, -0.08, -0.99), pole = Vector3(-0.90, -0.80, 0.00)},
		l = {fist = Vector3(3.00, 6.20, 5.00), fwd = Vector3(-0.25, 0.45, -0.86), up = Vector3(0.35, -0.80, -0.49), pole = Vector3(0.70, -1.00, -0.20)}},
	&"fist_right_end": {hips = Vector3(0, 10, 0), torso = Vector3(10, 24, 0), head = Vector3(-8, -28, 0), hips_offset = Vector3(0, -0.7, 1.3),
		r = {fist = Vector3(-2.00, 5.40, 10.00), fwd = Vector3(0.90, 0.42, 0.10), up = Vector3(-0.16, -0.06, -0.98), pole = Vector3(-0.90, -0.80, 0.00)},
		l = {fist = Vector3(3.00, 6.20, 5.00), fwd = Vector3(-0.25, 0.45, -0.86), up = Vector3(0.35, -0.80, -0.49), pole = Vector3(0.70, -1.00, -0.20)}},
	&"fist_left_wind": {hips = Vector3(0, 8, 0), torso = Vector3(6, 26, 0), head = Vector3(-4, -26, 0), hips_offset = Vector3(0, -0.8, -0.3),
		r = {fist = Vector3(-2.90, 5.70, 5.00), fwd = Vector3(0.25, 0.45, -0.86), up = Vector3(-0.35, -0.80, -0.49), pole = Vector3(-0.70, -1.00, -0.20)},
		l = {fist = Vector3(6.40, 4.60, 4.40), fwd = Vector3(-0.30, 0.80, -0.52), up = Vector3(0.55, -0.30, -0.78), pole = Vector3(1.20, -0.30, -0.60)}},
	&"fist_left_mid": {hips = Vector3(0, -8, 0), torso = Vector3(8, -4, 0), head = Vector3(-6, 10, 0), hips_offset = Vector3(0, -0.7, 0.8),
		r = {fist = Vector3(-2.90, 5.70, 5.00), fwd = Vector3(0.25, 0.45, -0.86), up = Vector3(-0.35, -0.80, -0.49), pole = Vector3(-0.70, -1.00, -0.20)},
		l = {fist = Vector3(3.20, 5.80, 8.40), fwd = Vector3(-0.20, 0.97, -0.14), up = Vector3(0.78, 0.07, -0.62), pole = Vector3(1.40, 0.10, 0.00)}},
	&"fist_left_end": {hips = Vector3(0, -22, 0), torso = Vector3(6, -30, 0), head = Vector3(-4, 48, 0), hips_offset = Vector3(0, -0.6, 0.9),
		r = {fist = Vector3(-2.90, 5.70, 5.00), fwd = Vector3(0.25, 0.45, -0.86), up = Vector3(-0.35, -0.80, -0.49), pole = Vector3(-0.70, -1.00, -0.20)},
		l = {fist = Vector3(0.80, 6.00, 8.00), fwd = Vector3(-0.10, 0.99, -0.10), up = Vector3(0.88, 0.04, -0.47), pole = Vector3(1.40, 0.10, 0.00)}},
	&"fist_overhead_wind": {hips = Vector3(0, -20, 0), torso = Vector3(16, -26, 0), head = Vector3(-14, 44, 0), hips_offset = Vector3(0, -1.6, -0.2),
		r = {fist = Vector3(-5.00, 1.80, 4.20), fwd = Vector3(-0.60, 0.79, 0.06), up = Vector3(-0.30, -0.16, -0.94), pole = Vector3(-0.80, -0.40, -1.00)},
		l = {fist = Vector3(2.40, 6.10, 7.40), fwd = Vector3(-0.25, 0.55, -0.79), up = Vector3(0.35, -0.75, -0.56), pole = Vector3(0.70, -1.00, -0.20)}},
	&"fist_overhead_mid": {hips = Vector3(0, 0, 0), torso = Vector3(4, 8, 0), head = Vector3(-4, -8, 0), hips_offset = Vector3(0, -0.4, 0.8),
		r = {fist = Vector3(-2.40, 5.20, 8.00), fwd = Vector3(-0.95, 0.10, 0.28), up = Vector3(-0.10, -0.80, -0.59), pole = Vector3(-0.60, -1.00, -0.20)},
		l = {fist = Vector3(3.00, 6.20, 5.00), fwd = Vector3(-0.25, 0.45, -0.86), up = Vector3(0.35, -0.80, -0.49), pole = Vector3(0.70, -1.00, -0.20)}},
	&"fist_overhead_end": {hips = Vector3(0, 10, 0), torso = Vector3(-6, 22, 0), head = Vector3(6, -30, 0), hips_offset = Vector3(0, 0.3, 1.0),
		r = {fist = Vector3(-1.80, 9.00, 7.00), fwd = Vector3(-0.96, 0.22, 0.17), up = Vector3(-0.24, -0.93, -0.28), pole = Vector3(-0.60, -1.00, -0.20)},
		l = {fist = Vector3(3.00, 6.20, 5.00), fwd = Vector3(-0.25, 0.45, -0.86), up = Vector3(0.35, -0.80, -0.49), pole = Vector3(0.70, -1.00, -0.20)}},
	&"fist_thrust_wind": {hips = Vector3(0, -26, 0), torso = Vector3(14, -26, 0), head = Vector3(-12, 48, 0), hips_offset = Vector3(0, -1.8, -0.6),
		r = {fist = Vector3(-4.80, 3.60, 3.00), fwd = Vector3(0.30, 0.70, -0.65), up = Vector3(-0.25, -0.58, -0.78), pole = Vector3(-0.90, -0.80, -0.60)},
		l = {fist = Vector3(2.40, 6.10, 7.40), fwd = Vector3(-0.25, 0.55, -0.79), up = Vector3(0.35, -0.75, -0.56), pole = Vector3(0.70, -1.00, -0.20)}},
	&"fist_thrust_mid": {hips = Vector3(0, 2, 0), torso = Vector3(14, 10, 0), head = Vector3(-12, -8, 0), hips_offset = Vector3(0, -1.8, 1.0),
		r = {fist = Vector3(-2.60, 4.60, 8.90), fwd = Vector3(0.80, 0.60, -0.05), up = Vector3(-0.14, 0.05, -0.99), pole = Vector3(-0.90, -0.80, 0.00)},
		l = {fist = Vector3(3.00, 6.20, 5.00), fwd = Vector3(-0.25, 0.45, -0.86), up = Vector3(0.35, -0.80, -0.49), pole = Vector3(0.70, -1.00, -0.20)}},
	&"fist_thrust_end": {hips = Vector3(0, 10, 0), torso = Vector3(16, 24, 0), head = Vector3(-14, -28, 0), hips_offset = Vector3(0, -1.8, 1.4),
		r = {fist = Vector3(-2.00, 4.60, 10.00), fwd = Vector3(0.90, 0.42, 0.10), up = Vector3(-0.16, 0.05, -0.98), pole = Vector3(-0.90, -0.80, 0.00)},
		l = {fist = Vector3(3.00, 6.20, 5.00), fwd = Vector3(-0.25, 0.45, -0.86), up = Vector3(0.35, -0.80, -0.49), pole = Vector3(0.70, -1.00, -0.20)}},
	# The lone sword's backhand: the warding hand gives way outward and stays up (it folded back to the hip through a bent wrist).
	&"lone_left_wind": {torso = Vector3(4, 38, 0), head = Vector3(0, -28, 0),
		r = {fist = Vector3(-1.5, 3.6, 5.8), fwd = Vector3(0.75, 0.60, -0.28), up = Vector3(-0.52, 0.27, -0.81), pole = Vector3(-1.00, -0.50, 0.00)},
		l = {wrist = Vector3(7.6, 2.4, 3.6), out = Vector3(0.45, 0.89, 0.0), cock = 52.0, pole = Vector3(0.60, -1.00, -0.20)}},
	&"lone_left_mid": {torso = Vector3(10, 4, 0), head = Vector3(-8, 0, 0),
		r = {fist = Vector3(-4.50, 5.20, 6.00), fwd = Vector3(0.00, 0.00, 1.00), up = Vector3(0.99, 0.13, 0.00)},
		l = {wrist = Vector3(7.6, 2.4, 3.0), out = Vector3(0.55, 0.83, 0.0), cock = 46.0, pole = Vector3(0.60, -1.00, -0.30)}},
	# A buckler in the fist: the lone sword's backhand, the buckler carried out to the left with its face to the foe (the
	# family's free hand hangs palm down there, and the buckler lay flat in it like a tray).
	&"buckler_left_wind": {torso = Vector3(4, 38, 0), head = Vector3(0, -28, 0),
		r = {fist = Vector3(-1.5, 3.6, 5.8), fwd = Vector3(0.75, 0.60, -0.28), up = Vector3(-0.52, 0.27, -0.81), pole = Vector3(-1.00, -0.50, 0.00)},
		l = {fist = Vector3(8.40, 2.60, 2.40), fwd = Vector3(0.00, 1.00, 0.10), up = Vector3(0.45, 0.10, -0.89), pole = Vector3(0.40, -0.80, -0.60)}},
	&"buckler_left_mid": {torso = Vector3(10, 4, 0), head = Vector3(-8, 0, 0),
		r = {fist = Vector3(-4.5, 5.2, 6.0), fwd = Vector3(0.0, 0.0, 1.0), up = Vector3(0.99, 0.13, 0.0)},
		l = {fist = Vector3(8.00, 2.80, 3.20), fwd = Vector3(0.00, 1.00, 0.10), up = Vector3(0.10, 0.10, -0.99), pole = Vector3(0.40, -0.80, -0.60)}},
	# (its overhead likewise: the buckler stays before the left breast, face to the foe)
	&"buckler_overhead_wind": {torso = Vector3(-12, -10, 0), head = Vector3(8, 27, 0),
		r = {fist = Vector3(-10.60, 10.90, -0.75), fwd = Vector3(-0.42, 0.83, -0.36), up = Vector3(-0.54, -0.54, -0.65), pole = Vector3(-0.50, -0.97, -0.73)},
		l = {fist = Vector3(6.79, 2.57, 4.88), fwd = Vector3(0.00, 1.00, 0.10), up = Vector3(-0.35, 0.10, -0.93), pole = Vector3(0.40, -0.90, -0.20)}},
	&"buckler_overhead_mid": {torso = Vector3(0, 10, 0),
		r = {fist = Vector3(-6.6, 9.0, 5.0), fwd = Vector3(-0.10, 0.70, 0.70), up = Vector3(0.0, 0.7, -0.7)},
		l = {fist = Vector3(6.80, 2.80, 4.60), fwd = Vector3(0.00, 1.00, 0.10), up = Vector3(0.00, 0.10, -0.99), pole = Vector3(0.40, -0.90, -0.20)}},
	# Sword and shield, the cut from the right: drawn back past the right shoulder with the weight back, cut through
	# level at chest height stepping in, carried round to low left.
	# Round nine (the lead: "the shield flies out wide left with the body"): the board stays before the body. The trunk
	# turns less (54 degrees right in the wind-up, 22 left at the end; it was 78 and 54 with the body's own share, which
	# RigAnimator now scales for this class, SHIELD_YAW_K), and the shield arm turns against what is left (the `l` keys:
	# the stance's forearm carried round the spine the other way), so the board is within about 25 cm of its guard place
	# on every key. The end key's fist is the old one carried round the spine by the 30 degrees the trunk no longer
	# turns: the cut ends where it ended, low to the left before the board.
	&"shield_right_wind": {hips = Vector3(0, -30, 0), torso = Vector3(4, -24, 0), head = Vector3(0, 46, 0), hips_offset = Vector3(0, -0.2, -0.6), feet = Vector3(0, -1.0, 0),
		r = {fist = Vector3(-10.6, 6.8, 0.4), fwd = Vector3(-0.45, 0.80, -0.40), up = Vector3(0.39, -0.23, -0.89), pole = Vector3(-0.60, -0.20, -0.80)},
		l = {wrist = Vector3(6.82, 4.60, 4.85), out = Vector3(0.74, 0.0, 0.67), pole = Vector3(1.0, -0.6, 0.2), shoulder = Vector3(0.0, -0.3, 1.3)}},
	&"shield_right_mid": {hips = Vector3(0, -4, 0), torso = Vector3(6, 4.5, 0), head = Vector3(-6, -2, 0), hips_offset = Vector3(0, -0.15, 0.7), feet = Vector3(0.2, 2.6, 0),
		r = {fist = Vector3(-2.0, 5.0, 5.8), fwd = Vector3(0.2, 0.0, 0.98), up = Vector3(-0.9, 0.39, 0.18)},
		l = {wrist = Vector3(5.25, 4.79, 4.29), out = Vector3(0.49, 0.00, 0.87), pole = Vector3(1.96, -0.76, 0.11), shoulder = Vector3(0.00, -0.30, 1.30)}},
	&"shield_right_end": {hips = Vector3(0, 4, 0), torso = Vector3(4, 10, 0), head = Vector3(0, -16, 0), hips_offset = Vector3(0, -0.2, 0.9), feet = Vector3(0.3, 3.4, 0),
		r = {fist = Vector3(-1.30, 0.99, 9.65), fwd = Vector3(0.95, -0.32, 0.02), up = Vector3(0.10, 0.24, -0.97), pole = Vector3(-0.48, -1.44, -0.05)},
		l = {wrist = Vector3(2.80, 4.80, 3.40), out = Vector3(0.00, 0.00, 1.00), pole = Vector3(1.00, -0.60, 0.00), shoulder = Vector3(0.00, -0.30, 1.30)}},
	# The way home (a `_back` key, RigAnimator._sample_targets): the blade is drawn back low on the right of the board,
	# point still forward, before it rises to the hip guard (straight from the end to the guard it swept up through
	# the board, test_weapon_fit "cross").
	&"shield_right_back": {hips = Vector3(0, -12, 0), torso = Vector3(2, -4, 0), head = Vector3(0, 14, 0), hips_offset = Vector3(0, -0.3, 0.3), feet = Vector3(0.2, 2.0, 0),
		r = {fist = Vector3(-4.50, 1.82, 5.72), fwd = Vector3(0.48, -0.32, 0.82), up = Vector3(0.62, 0.78, -0.06), pole = Vector3(-1.30, 0.72, 0.17)},
		l = {wrist = Vector3(4.90, 4.90, 3.80), out = Vector3(0.20, 0.00, 1.00), pole = Vector3(1.00, -0.60, 0.00), shoulder = Vector3(0.00, -0.30, 1.30)}},
	# Sword and shield, the backhand (round nine). A backhand cannot be wound up across a board held before the chest: the
	# forearm would pass through it. The board gives way down and to the left, by the hip, face still forward (about 40 cm
	# from its guard place: the one blow where it leaves the 25 cm), the fist comes to the left breast with the blade back
	# over the left shoulder, and the trunk turns 29 degrees left (it was 51). The cut's end is the family's: the trunk
	# back to the right, the board in its guard place again.
	&"shield_left_wind": {hips = Vector3(0, 6, 0), torso = Vector3(4, 18, 0), head = Vector3(0, -20, 0), hips_offset = Vector3(0, -0.2, -0.5), feet = Vector3(0, -1.0, 0),
		r = {fist = Vector3(1.20, 4.60, 5.60), fwd = Vector3(0.55, 0.62, -0.56), up = Vector3(-0.73, 0.03, -0.68), pole = Vector3(-1.00, -0.50, 0.00)},
		l = {wrist = Vector3(5.86, 2.80, 4.76), out = Vector3(0.75, 0.0, 0.66), pole = Vector3(1.0, -0.4, -0.3)}},
	&"shield_left_mid": {hips = Vector3(0, 0, 0), torso = Vector3(10, 2, 0), head = Vector3(-8, 0, 0), hips_offset = Vector3(0, -0.15, 0.7), feet = Vector3(0.2, 2.6, 0),
		r = {fist = Vector3(-4.65, 5.27, 6.05), fwd = Vector3(-0.01, -0.03, 1.00), up = Vector3(0.99, 0.13, 0.02), pole = Vector3(-1.20, -1.18, -0.10)},
		l = {wrist = Vector3(5.29, 3.80, 4.52), out = Vector3(0.6, 0.0, 0.8), pole = Vector3(1.0, -0.6, 0.2)}},
	&"shield_left_end": {hips = Vector3(0, -10, 0), torso = Vector3(0, -24, 0), head = Vector3(0, 28, 0), hips_offset = Vector3(0, -0.2, 0.9), feet = Vector3(0.3, 3.4, 0),
		r = {fist = Vector3(-8.33, 4.65, 2.95), fwd = Vector3(-0.77, -0.13, 0.62), up = Vector3(-0.62, -0.06, -0.78), pole = Vector3(-0.63, -0.09, -0.95)},
		l = _L_SHIELD_CUT},
	# Greatsword, the diagonal from the right: hauled up over the right shoulder from the low guard, brought down
	# through the chest-high line to the left, and on into the ground by the left foot.
	&"great_right_wind": {hips = Vector3(-1.72, -34.63, 0.00), torso = Vector3(-9.46, -30.77, 0.00), head = Vector3(4, 54, 0), hips_offset = Vector3(0, -0.36, -0.5), feet = Vector3(0, -1.0, 0),
		r = {fist = Vector3(-4.71, 4.54, 6.86), fwd = Vector3(-0.55, 0.71, -0.44), up = Vector3(-0.12, -0.59, -0.80), pole = Vector3(-2.31, -0.85, 0.34)}},
	&"great_right_mid": {hips = Vector3(0, -6, 0), torso = Vector3(8, -4, 0), head = Vector3(-6, 8, 0), hips_offset = Vector3(0, -0.25, 0.8), feet = Vector3(0.2, 3.0, 0),
		r = {fist = Vector3(-2.87, 5.61, 6.22), fwd = Vector3(0.64, -0.04, 0.77), up = Vector3(0.23, 0.96, -0.15), pole = Vector3(0.10, -0.98, -0.25)}},
	&"great_right_end": {hips = Vector3(0, 18, 0), torso = Vector3(14, 30, 0), head = Vector3(-8, -42, 0), hips_offset = Vector3(0, -0.35, 1.0), feet = Vector3(0.4, 3.8, 0),
		r = {fist = Vector3(1.08, 3.12, 6.15), fwd = Vector3(0.77, -0.14, 0.62), up = Vector3(0.55, -0.33, -0.77), pole = Vector3(-0.66, -0.95, 0.02)}},
	# The longsword's own blows (the lead, 12-17): both hands stay before the chest, never across it (test_arm_clear: the
	# left hand rides the grip, so wherever the right fist goes the left arm follows): wound up in front of the shoulder,
	# not behind it, and driven through with the body's turn and a step.
	&"great_left_wind": {hips = Vector3(5.29, 22.53, 0.00), torso = Vector3(-2.78, 24.53, 0.00), head = Vector3(2, -40, 0), hips_offset = Vector3(0, -0.3, -0.5), feet = Vector3(0, -1.0, 0),
		r = {fist = Vector3(-0.34, 6.13, 7.25), fwd = Vector3(0.62, 0.38, -0.68), up = Vector3(-0.40, -0.59, -0.70), pole = Vector3(-0.97, 0.49, -0.29)}},
	&"great_left_mid": {hips = Vector3(0, 0, 0), torso = Vector3(8, 0, 0), head = Vector3(-6, 0, 0), hips_offset = Vector3(0, -0.25, 0.8), feet = Vector3(0.2, 3.0, 0),
		r = {fist = Vector3(-1.54, 5.57, 5.94), fwd = Vector3(-0.26, 0.08, 0.96), up = Vector3(-0.57, -0.81, -0.10), pole = Vector3(-0.28, -0.62, -0.41)}},
	&"great_left_end": {hips = Vector3(0, -20, 0), torso = Vector3(10, -34, 0), head = Vector3(-6, 40, 0), hips_offset = Vector3(0, -0.35, 1.0), feet = Vector3(0.4, 3.8, 0),
		r = {fist = Vector3(-3.4, 3.8, 5.6), fwd = Vector3(-0.81, -0.3, 0.51), up = Vector3(-0.58, 0.3, -0.75)}},
	&"great_overhead_wind": {hips = Vector3(0, -16, 0), torso = Vector3(-8, -33, 0), head = Vector3(8, 42, 0), hips_offset = Vector3(0, -0.2, -0.5), feet = Vector3(0, -1.0, 0),
		# Both hands by the right shoulder, the blade high beside the head and leaning back (see heavy_overhead_wind).
		r = {fist = Vector3(-6.91, 4.10, 5.60), fwd = Vector3(-0.19, 0.90, -0.39), up = Vector3(0.17, -0.36, -0.92), pole = Vector3(-1.25, -0.30, -0.22)}},
	&"great_overhead_mid": {hips = Vector3(0, -6, 0), torso = Vector3(6, -6, 0), head = Vector3(-4, 8, 0), hips_offset = Vector3(0, -0.25, 0.8), feet = Vector3(0.2, 3.0, 0),
		r = {fist = Vector3(-1.69, 6.69, 6.49), fwd = Vector3(0.37, 0.37, 0.85), up = Vector3(-0.72, 0.70, 0.01), pole = Vector3(-0.50, -0.59, -0.97)}},
	&"great_overhead_end": {hips = Vector3(0, -6, 0), torso = Vector3(6, -6, 0), head = Vector3(-10, 8, 0), hips_offset = Vector3(0, -0.35, 1.0), feet = Vector3(0.4, 3.8, 0),
		r = {fist = Vector3(-1.80, 4.60, 6.40), fwd = Vector3(0.26, 0.21, 0.94), up = Vector3(-0.44, 0.89, -0.07), pole = Vector3(-1.17, -0.32, -0.06)}},
	&"great_thrust_wind": {grip = "thrust", hips = Vector3(0, -26, 0), torso = Vector3(2, -12, 0), head = Vector3(0, 36, 0), hips_offset = Vector3(0, -0.3, -0.7), feet = Vector3(0, -1.0, 0),
		r = {fist = Vector3(-3.40, 4.00, 3.60), fwd = Vector3(0.38, 0.17, 0.91), up = Vector3(-0.90, 0.28, 0.33), pole = Vector3(-1.00, -0.10, -0.20)}},
	&"great_thrust_mid": {grip = "thrust", hips = Vector3(0, -26, 0), torso = Vector3(2, -12, 0), head = Vector3(-2, 36, 0), hips_offset = Vector3(0, -0.3, 1.0), feet = Vector3(0.2, 3.4, 0),
		r = {fist = Vector3(-2.26, 4.51, 6.33), fwd = Vector3(0.38, 0.17, 0.91), up = Vector3(-0.32, 0.95, -0.04)}},
	&"great_thrust_end": {grip = "thrust", hips = Vector3(0, -26, 0), torso = Vector3(2, -12, 0), head = Vector3(-4, 36, 0), hips_offset = Vector3(0, -0.35, 1.4), feet = Vector3(0.3, 4.2, 0),
		r = {fist = Vector3(-2.45, 4.56, 6.72), fwd = Vector3(0.35, 0.25, 0.90), up = Vector3(-0.20, 0.96, -0.19), pole = Vector3(-1.05, -0.14, -0.40)}},
	# The spear's and halberd's overhead, both hands on the haft as heavy_overhead_wind.
	&"spear_overhead_wind": {slide_l = 1.0, hips = Vector3(0, -16, 0), torso = Vector3(-7, -32, 0), head = Vector3(8, 42, 0),
		r = {fist = Vector3(-7.45, 2.95, 4.65), fwd = Vector3(-0.08, 0.97, -0.22), up = Vector3(-0.10, -0.22, -0.97), pole = Vector3(-0.80, -0.54, 0.06)}},
	# Round thirteen: the overhead's way home. From the chop's end, low and to the left, the haft is hauled back onto the
	# guard's line with the point low at the foe's knees, then rises to the guard (it swept up across the body before).
	&"spear_overhead_back": {hips = Vector3(0, -34, 0), torso = Vector3(0, -20, 0), head = Vector3(0, 50, 0), hips_offset = Vector3(0, -0.45, 0.3), feet = Vector3(0.1, 2.0, 0),
		r = {fist = Vector3(-2.62, 1.96, 3.30), fwd = Vector3(0.89, -0.16, 0.43), up = Vector3(-0.02, 0.92, 0.39), pole = Vector3(-1.00, -0.50, 0.00)}},
	# Spear, the thrust: drawn back with the weight on the back foot, then driven along its own line with a long step,
	# the body behind it, and held out at full stretch before it is drawn back to the guard.
	# Round thirteen: the thrust is drawn on the guard's own line at the foe (aim.py), so the point never leaves him: drawn back
	# along the line with the trunk wound and the weight back, driven along it with the trunk squaring up and a long step,
	# held out at full stretch, and drawn back along the line to the guard. The rear fist stays right of the centre line
	# (the old thrust ran it across the belly and the haft hand into it, test_arm_clear).
	# (Stage four, round five: held, it stood 24 cm behind its own feet like a man hauling a rope; the key now gives back most
	# of what the body's coil takes, RigCombatMotion.BODY thrust, and the weight goes down onto the back foot.)
	&"spear_thrust_wind": {grip = "thrust", hips = Vector3(0, -44, 0), torso = Vector3(4, -26, 0), head = Vector3(-4, 66, 0), hips_offset = Vector3(0, -0.60, 0.9), feet = Vector3(0, -1.0, 0),
		r = {fist = Vector3(-2.56, 2.15, 3.80), fwd = Vector3(0.97, 0.18, 0.17), up = Vector3(-0.16, 0.98, -0.10), pole = Vector3(-1.00, -0.50, 0.00)}},
	&"spear_thrust_mid": {grip = "thrust", hips = Vector3(0, -32, 0), torso = Vector3(2, -16, 0), head = Vector3(-2, 46, 0), hips_offset = Vector3(0, -0.45, 1.4), feet = Vector3(0.2, 4.0, 0),
		r = {fist = Vector3(0.61, 2.91, 3.75), fwd = Vector3(0.82, 0.18, 0.54), up = Vector3(-0.44, 0.81, 0.40), pole = Vector3(-1.00, -0.50, 0.00)}},
	&"spear_thrust_end": {grip = "thrust", hips = Vector3(0, -28, 0), torso = Vector3(6, -12, 0), head = Vector3(-6, 38, 0), hips_offset = Vector3(0, -0.4, 1.6), feet = Vector3(0.3, 5.0, 0),
		r = {fist = Vector3(1.98, 3.11, 4.88), fwd = Vector3(0.74, 0.18, 0.65), up = Vector3(-0.30, 0.95, 0.08), pole = Vector3(-1.00, -0.50, 0.00)}},
	# The thrust's way home: drawn back along its own line, the point still on the foe (the lead, 12-17).
	&"spear_thrust_back": {grip = "thrust", hips = Vector3(0, -40, 0), torso = Vector3(0, -24, 0), head = Vector3(0, 62, 0), hips_offset = Vector3(0, -0.45, 0.1), feet = Vector3(0.1, 2.0, 0),
		r = {fist = Vector3(-2.85, 2.45, 3.17), fwd = Vector3(0.94, 0.17, 0.28), up = Vector3(-0.23, 0.95, 0.20), pole = Vector3(-1.00, -0.50, 0.00)}},
}

static var _cache := {}
static var let_go := {}          # key name -> 0..1: test_hand_grip plants its fault here (a key's own `free_l` otherwise; none uses it now)


## The solved pose (Euler degrees + shoulders, see RigPoseKit.pose) of a stance layer:
## kind = &"rest" | &"ready" | &"block". Empty when the stance is unknown.
static func stance_pose(stance: StringName, kind: StringName) -> Dictionary:
	var key := StringName("%s/%s" % [stance, kind])
	if not _cache.has(key):
		var st: Dictionary = STANCES.get(stance, {})
		_cache[key] = RigPoseKit.pose(st[kind]) if st.has(kind) else {}
	return _cache[key]


## A stance layer as blendable targets (RigPoseKit.canon): kind = &"rest" | &"ready" | &"block" | &"drawn"
## (the bow at full draw). Empty when the stance is unknown.
## An empty right hand at rest beside a board or a scabbard: it hangs, and does not hold the air.
static func hanging_r() -> Dictionary:
	if not _cache.has(&"spec/hanging_r"):
		_cache[&"spec/hanging_r"] = RigPoseKit.canon({r = _R_HANG})
	return (_cache[&"spec/hanging_r"] as Dictionary)["r"]


static func stance_spec(stance: StringName, kind: StringName) -> Dictionary:
	var key := StringName("spec/%s/%s" % [stance, kind])
	if not _cache.has(key):
		var st: Dictionary = STANCES.get(stance, {})
		if st.has(kind):
			_cache[key] = RigPoseKit.canon(st[kind])                      # (crossbow and sling bring their own)
		elif kind == &"drawn":
			_cache[key] = RigPoseKit.canon(BOW_DRAWN)
		elif kind == &"nock":
			_cache[key] = RigPoseKit.canon(BOW_NOCK)
		elif kind == &"loosed":
			_cache[key] = RigPoseKit.canon(BOW_LOOSED)
		else:
			_cache[key] = {}
	return _cache[key]


## A swing key as blendable targets; empty when `name` is not one of ATTACKS.
static func attack_spec(name: StringName) -> Dictionary:
	var key := StringName("spec/" + String(name))
	if not _cache.has(key):
		var src: Dictionary = ATTACKS.get(name, CLASS_ATTACKS.get(name, {}))
		_cache[key] = RigPoseKit.canon(src) if not src.is_empty() else {}
	return _cache[key]


static func bow_drawn_pose() -> Dictionary:
	if not _cache.has(&"bow_drawn"):
		_cache[&"bow_drawn"] = RigPoseKit.pose(BOW_DRAWN)
	return _cache[&"bow_drawn"]


## The solved attack key poses, for RigStyleDefaults (style poses: hips_offset in voxels, like the others).
## Within a swing the keys are unwrapped in order (wind -> mid -> end), so blends never spin a limb.
static func attack_poses() -> Dictionary:
	var out := {}
	for fam: String in ["blade", "heavy"]:
		var ready := stance_pose(&"blade_1h" if fam == "blade" else &"heavy_2h", &"ready")
		for dir: String in ["right", "left", "overhead", "thrust", "shove", "slant", "under", "low"]:
			var prev := ready
			for part: String in (["wind", "hit"] if dir == "shove" else ["wind", "mid", "end"]):
				var name := StringName("%s_%s_%s" % [fam, dir, part])
				if not ATTACKS.has(name):
					continue
				var p := RigPoseKit.unwrap(prev, RigPoseKit.pose(ATTACKS[name]))
				out[name] = p
				prev = p
	return out


static func clear_cache() -> void:
	_cache.clear()

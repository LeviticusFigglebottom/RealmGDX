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
const _R_CARRY := {fist = Vector3(-6.4, 0.8, 1.8), fwd = Vector3(-0.20, -0.60, 0.77), up = Vector3(-0.39, 0.77, 0.50), pole = Vector3(-0.70, -0.70, 0.20)}
const _R_LOW_GUARD := {fist = Vector3(-6.6, 1.2, 2.4), fwd = Vector3(-0.22, -0.50, 0.84), up = Vector3(-0.12, 0.86, 0.49)}
# Left arm, empty or strapped: hanging; forearm level and forward (a strapped shield then stands upright
# beside the body, face out).
const _L_HANG := {wrist = Vector3(6.0, 2.2, 1.2), out = Vector3(1.0, 0.0, 0.0)}
# The free hand on guard: low and easy by the left hip, a little forward (it used to float out at the belt).
const _L_GUARD := {wrist = Vector3(6.0, 2.6, 2.0), out = Vector3(1.0, 0.0, 0.1), pole = Vector3(0.3, -0.3, -1.0)}
const _L_SHIELD_UP := {wrist = Vector3(4.0, 4.4, 4.2), out = Vector3(0.1, 0.0, 1.0), pole = Vector3(1.0, -0.5, 0.3), shoulder = Vector3(0.0, -0.3, 1.4)}
const _TWO_HAND := Vector3(1.0, 0.0, 0.0)
const _STAFF_PLANTED := Vector3(0.0, 0.0, 2.5)
## Sword and shield (the owner's direction, 12-17): out of the fight the sword hangs from a straight arm, point down and
## forward; ready, the fist low by the right hip, point out and a little down.
const _R_HANG_SWORD := {fist = Vector3(-6.4, 0.4, 1.4), fwd = Vector3(-0.08, -0.5, 0.86), up = Vector3(-0.16, 0.86, 0.49), pole = Vector3(-0.70, -0.70, 0.20)}
const _R_SWORD_LOW := {fist = Vector3(-7.6, 2.0, 3.2), fwd = Vector3(-0.05, -0.2, 0.98), up = Vector3(-0.57, 0.81, 0.14), pole = Vector3(-1.00, -0.10, -0.20)}
## Footing (VoxelRig.plant_feet; voxels: x added outward on each side, y the split, left foot forward; z the back foot
## turned out, degrees): about one and a half shoulders wide, the front foot to the foe; a greatsword wider still.
const _FEET_1H := Vector3(1.6, 5.0, 40.0)
const _FEET_GREAT := Vector3(2.2, 6.0, 45.0)
const _FEET_SPEAR := Vector3(1.8, 6.0, 40.0)
## A two-handed guard across the body: hilt low before the belly, right of centre, point above the left shoulder (the
## hilt by the hip put the left arm through the chest, test_arm_clear).
const _R_CROSS_GUARD := {fist = Vector3(-2.00, 2.80, 7.00), fwd = Vector3(0.55, 0.78, 0.30), up = Vector3(-0.29, 0.52, -0.81), pole = Vector3(-1.00, -0.50, 0.00)}
const _R_STAFF := {fist = Vector3(-9.0, 1.4, 3.9), fwd = Vector3(0.0, 1.0, 0.0), up = Vector3(0.0, 0.0, -1.0)}
## A polearm carried under a low lintel or awning (CombatReadiness casts for the room overhead): the haft tipped
## forward 60 degrees from upright, head before him, low enough to pass a door.
const _R_POLE_LOW := {fist = Vector3(-8.6, 2.2, 4.6), fwd = Vector3(0.0, 0.5, 0.866), up = Vector3(0.0, 0.866, -0.5)}

const STANCES := {
	&"blade_1h": {
		rest = {r = _R_CARRY, l = _L_HANG},
		ready = {torso = Vector3(0, -8, 0), head = Vector3(0, 8, 0), r = _R_LOW_GUARD, l = _L_GUARD},
		# A hanging parry: the blade crosses in front of the face, point high to the left.
		block = {torso = Vector3(0, 10, 0), head = Vector3(0, -10, 0),
			r = {fist = Vector3(-3.2, 6.0, 6.3), fwd = Vector3(0.80, 0.56, 0.22), up = Vector3(-0.20, 0.59, -0.78), pole = Vector3(-1.00, -0.10, -0.20)}, l = _L_GUARD},
	},
	&"shield_guard": {
		# At rest the board hangs by the left side, face turned out and forward over the flank; on guard the
		# forearm comes in front of the left side of the chest and the face turns to the threat (never edge-on).
		# The owner's direction (12-17, third person like Dark Souls): out of the fight the sword hangs at the side, point
		# down and forward, the shield low; ready, side-on with the weight on the back foot and the knees bent, the
		# shield arm forward and bent at chest height, the sword low by the hip, point out and down.
		rest = {r = _R_HANG_SWORD, l = {wrist = Vector3(6.2, 1.6, 1.6), out = Vector3(0.45, 0.0, 0.89), pole = Vector3(0.3, -0.3, -1.0)}},
		ready = {hips = Vector3(0, -22, 0), torso = Vector3(0, -10, 0), head = Vector3(0, 30, 0), hips_offset = Vector3(0, -0.45, -0.4), feet = _FEET_1H,
			r = _R_SWORD_LOW,
			l = {wrist = Vector3(3.4, 4.2, 5.0), out = Vector3(0.15, 0.0, 1.0), pole = Vector3(1.0, -0.6, 0.2), shoulder = Vector3(0.0, -0.3, 1.3)}},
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
		rest = {r = _R_CARRY, l = {fist = Vector3(7.0, 1.4, 2.8), fwd = Vector3(0.0, 0.95, 0.3), up = Vector3(0.0, 0.3, -0.95), pole = Vector3(0.3, -0.3, -1.0)}},
		ready = {torso = Vector3(0, -12, 0), head = Vector3(0, 12, 0), r = _R_LOW_GUARD,
			l = {fist = Vector3(6.6, 3.2, 5.6), fwd = Vector3(0.0, 1.0, 0.0), up = Vector3(-0.2, 0.0, -0.98), pole = Vector3(0.2, -1.0, 0.1)}},
		block = {torso = Vector3(4, -20, 0), head = Vector3(-3, 18, 0),
			r = {fist = Vector3(-6.9, 3.0, 2.8), fwd = Vector3(0.15, 0.60, 0.78), up = Vector3(-0.54, 0.71, -0.44), pole = Vector3(-1.00, -0.50, 0.00)},
			l = {fist = Vector3(3.8, 5.0, 7.4), fwd = Vector3(0.0, 1.0, 0.0), up = Vector3(0.0, 0.0, -1.0), pole = Vector3(1.0, -0.5, 0.0)}},
	},
	&"blade_2h": {
		# Longsword: hands before the belt, point up and across to the left.
		# The owner's direction (12-17): out of the fight the blade rests on the right shoulder, the hand before the chest;
		# ready, both hands low before the right hip, the point back and down past it, left side toward the foe, knees bent
		# (behind the hip the left arm on the grip lay through the chest, test_arm_clear).
		rest = {r = {fist = Vector3(-4.6, 4.4, 3.4), fwd = Vector3(-0.12, 0.62, -0.78), up = Vector3(-0.25, -0.75, -0.6)}, l = _L_HANG},
		ready = {gear_ik = _TWO_HAND, hips = Vector3(0, -30, 0), torso = Vector3(0, -8, 0), head = Vector3(0, 38, 0), hips_offset = Vector3(0, -0.5, -0.3), feet = _FEET_GREAT,
			r = {fist = Vector3(-2.00, 2.40, 6.40), fwd = Vector3(-0.45, -0.25, -0.86), up = Vector3(-0.12, 0.97, -0.22), pole = Vector3(-1.00, -0.10, -0.20)}},
		# Guard: across the body, the hilt by the right hip and the point above the left shoulder (reads from behind).
		block = {gear_ik = _TWO_HAND, hips = Vector3(0, -20, 0), torso = Vector3(0, 6, 0), head = Vector3(0, 14, 0), feet = _FEET_GREAT,
			r = _R_CROSS_GUARD},
	},
	&"heavy_2h": {
		# Port arms: haft across the body below the chin, head high off the left shoulder. The guard is held low
		# (rear fist at the belt, haft at a shallow slope): with the fist at 2.8 and the haft steeper the forward
		# (left) hand sat before the chin and crossed the lower face from the front at a standing eye, and every
		# heavy wind-up began from there (rig/tests/test_windup_pose_face.gd, polish-r4).
		# Out of a fight (12-17, the lead): carried upright in the right hand like a walking staff, butt by the
		# foot, head up with the blade's face to the side; the level two-handed hold is for guard and combat.
		rest = {gear_ik = _STAFF_PLANTED, r = _R_STAFF, l = _L_HANG},
		rest_low = {gear_ik = _STAFF_PLANTED, r = _R_POLE_LOW, l = _L_HANG},   # under a low lintel: tipped forward
		ready = {gear_ik = _TWO_HAND, hips = Vector3(0, -16, 0), torso = Vector3(2, -10, 0), head = Vector3(-2, 24, 0),
			r = {fist = Vector3(-2.6, 1.2, 6.0), fwd = Vector3(0.95, 0.25, 0.17), up = Vector3(-0.08, 0.75, -0.66), pole = Vector3(-1.00, -0.50, 0.00)}},
		block = {gear_ik = _TWO_HAND, torso = Vector3(0, 6, 0),
			r = {fist = Vector3(-3.4, 5.8, 6.2), fwd = Vector3(0.98, 0.18, 0.08), up = Vector3(0.16, -0.52, -0.84), pole = Vector3(-0.30, -0.90, -0.30)}},
	},
	&"polearm": {
		# Side-on, the point levelled at the foe across the forward hand.
		rest = {gear_ik = _STAFF_PLANTED, r = _R_STAFF, l = _L_HANG},   # upright, as heavy_2h rest
		rest_low = {gear_ik = _STAFF_PLANTED, r = _R_POLE_LOW, l = _L_HANG},   # under a low lintel: tipped forward
		# Ready (the owner's direction, 12-17; the lead's ruling the same night): both hands, side-on, knees bent and the
		# weight back, couched along the right flank, the rear fist behind the right hip and the point forward, a little out
		# and up, so that from behind the shaft runs past the body's right side.
		ready = {gear_ik = _TWO_HAND, hips = Vector3(0, -38, 0), torso = Vector3(0, -22, 0), head = Vector3(0, 58, 0), hips_offset = Vector3(0, -0.45, -0.4), feet = _FEET_SPEAR,
			r = {fist = Vector3(-6.60, 2.20, 1.60), fwd = Vector3(0.74, 0.15, 0.66), up = Vector3(-0.23, 0.97, 0.03), pole = Vector3(-1.00, -0.50, 0.00)}},
		block = {gear_ik = _TWO_HAND, hips = Vector3(0, -20, 0), torso = Vector3(0, 6, 0), head = Vector3(0, 14, 0), feet = _FEET_SPEAR,
			r = _R_CROSS_GUARD},
	},
	&"dagger": {
		rest = {r = _R_CARRY, l = _L_HANG},
		ready = {torso = Vector3(8, -12, 0), head = Vector3(-6, 12, 0),
			r = {fist = Vector3(-6.8, 3.8, 5.0), fwd = Vector3(0.10, 0.95, 0.30), up = Vector3(-0.39, 0.32, -0.86)},
			l = {wrist = Vector3(6.2, 4.6, 3.6), out = Vector3(1.0, 0.0, 0.3), pole = Vector3(0.3, -0.3, -1.0)}},
		block = {torso = Vector3(0, 10, 0), head = Vector3(0, -10, 0),
			r = {fist = Vector3(-3.6, 6.0, 6.2), fwd = Vector3(0.82, 0.52, 0.22), up = Vector3(-0.15, 0.58, -0.80), pole = Vector3(-1.00, -0.10, -0.20)}, l = _L_GUARD},
	},
	&"staff_channel": {
		# A walking staff at rest; channelling, it is planted forward and the free hand is raised to cast.
		# Upright at the right side, butt on the ground, the hand choked up the haft (gear_ik.z, voxels):
		# a hanging arm ends above where the staff's own grip would let the butt reach the ground. Ready is
		# the same planted staff with the free hand raised. Only the block brings it across the body.
		rest = {gear_ik = _STAFF_PLANTED, r = _R_STAFF, l = _L_HANG},
		ready = {gear_ik = _STAFF_PLANTED, torso = Vector3(0, -6, 0), head = Vector3(0, 6, 0), r = _R_STAFF,
			l = {fist = Vector3(8.2, 4.4, 4.6), fwd = Vector3(0.0, 1.0, 0.15), up = Vector3(-0.25, 0.0, -1.0), out = Vector3(1.0, 0.0, 0.2)}},
		block = {torso = Vector3(0, 6, 0),
			r = {fist = Vector3(-6.0, 4.5, 6.0), fwd = Vector3(0.35, 0.90, 0.25), up = Vector3(0.0, 0.2, -1.0)},
			l = {fist = Vector3(7.4, 5.0, 4.6), fwd = Vector3(0.0, 1.0, 0.15), up = Vector3(-0.25, 0.0, -1.0), out = Vector3(1.0, 0.0, 0.2)}},
	},
	&"bow_draw": {
		# Bow low in the left hand, arrow hand easy. Ready, the stave is canted out to the left and forward,
		# its upper limb below the chin: it never stands in front of the face.
		# The stave stands near upright in the fist, belly and string toward the archer (combat-anim r2: it lay
		# across the forearm with the limbs curling under it).
		rest = {l = {fist = Vector3(8.0, 1.2, 2.4), fwd = Vector3(0.10, 0.95, 0.30), up = Vector3(-0.31, 0.38, -0.87), out = Vector3(1.0, 0.0, 0.0)}, r = _R_CARRY},
		ready = {hips = Vector3(0, -30, 0), torso = Vector3(0, -22, 0), head = Vector3(0, 46, 0),
			l = {fist = Vector3(8.8, 1.8, 3.6), fwd = Vector3(0.25, 0.90, 0.35), up = Vector3(-0.31, 0.44, -0.89), out = Vector3(1.0, 0.0, 0.0)},
			r = {fist = Vector3(-6.8, 2.2, 3.4), fwd = Vector3(0.2, 0.3, 0.93), up = Vector3(0.0, 1.0, -0.3)}},
		block = {torso = Vector3(0, 6, 0),
			l = {fist = Vector3(8.0, 4.6, 3.8), fwd = Vector3(0.0, 1.0, 0.1), up = Vector3(-0.95, 0.0, 0.3), out = Vector3(1.0, 0.0, 0.0)},
			r = {fist = Vector3(-6.8, 2.2, 3.4), fwd = Vector3(0.2, 0.3, 0.93), up = Vector3(0.0, 1.0, -0.3)}},
	},
}

## Full draw (bow_draw_weight 1): side-on, bow arm out toward the foe, string hand at the chin. The right
## arm here is only what a hand WITHOUT a string does (the rig's gear_ik takes the string when a bow is
## held): a salute beside the head that keeps any other item clear of it.
const BOW_DRAWN := {hips = Vector3(0, -44, 0), torso = Vector3(0, -30, 0), head = Vector3(0, 66, 0),
	l = {fist = Vector3(8.6, 7.0, 4.6), fwd = Vector3(0.0, 1.0, 0.0), up = Vector3(-0.961, 0.0, -0.276), out = Vector3(1.0, 0.0, 0.0)},
	r = {fist = Vector3(-7.2, 6.8, 2.4), fwd = Vector3(-0.25, 0.93, -0.28), up = Vector3(-0.5, 0.0, -0.87)}}

## The nock (bow wind-up, before the draw): the string hand goes back to the quiver at the right hip, the body
## still in its ready turn (combat-anim; RigAnimator._bow_spec).
const BOW_NOCK := {hips = Vector3(0, -30, 0), torso = Vector3(0, -26, 0), head = Vector3(0, 50, 0),
	r = {wrist = Vector3(-6.6, 3.0, -0.8), out = Vector3(-1.0, 0.0, 0.0), pole = Vector3(-0.6, -0.4, 0.6)}}

## The loose: the string hand flies back past the right ear, open; the bow hand punches through and sags; the
## body stays side-on (the follow-through).
const BOW_LOOSED := {hips = Vector3(0, -44, 0), torso = Vector3(0, -30, 0), head = Vector3(0, 66, 0),
	l = {fist = Vector3(8.4, 6.3, 4.9), fwd = Vector3(0.0, 1.0, 0.0), up = Vector3(-0.961, 0.0, -0.276), out = Vector3(1.0, 0.0, 0.0)},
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
}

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
		r = {fist = Vector3(-3.6, 4.6, 5.6), fwd = Vector3(0.55, -0.55, 0.62), up = Vector3(-0.05, -0.77, -0.64), pole = Vector3(-0.30, -0.90, -0.30)}},
	# The backhand is cocked low across the body, the fist under the chin: at shoulder height (6.0) the forearm
	# lay across the lower face from the front and both front three-quarters (rig/tests/test_windup_pose_face.gd).
	# The free or shield arm draws back to the hip, out of the backhand's path (test_weapon_fit "cross").
	# Round eight: the blade is cocked up and back over the left shoulder with the forearm straight behind the fist (the
	# old key laid it level across the chest, which no wrist allows: the solver lifted the elbow before the chin instead).
	&"blade_left_wind": {torso = Vector3(4, 38, 0), head = Vector3(0, -28, 0),
		r = {fist = Vector3(-1.5, 3.6, 5.8), fwd = Vector3(0.75, 0.60, -0.28), up = Vector3(-0.52, 0.27, -0.81), pole = Vector3(-1.00, -0.50, 0.00)},
		l = {wrist = Vector3(7.4, 1.6, -0.8), out = Vector3(1.0, 0.0, 0.0), pole = Vector3(0.3, -0.3, -1.0)}},
	&"blade_left_mid": {torso = Vector3(10, 4, 0), head = Vector3(-8, 0, 0),
		r = {fist = Vector3(-4.5, 5.2, 6.0), fwd = Vector3(0.0, 0.0, 1.0), up = Vector3(1.0, 0.0, 0.0)},
		l = {wrist = Vector3(7.4, 1.8, -0.6), out = Vector3(1.0, 0.0, 0.0), pole = Vector3(0.3, -0.3, -1.0)}},
	&"blade_left_end": {torso = Vector3(0, -35, 0), head = Vector3(0, 25, 0),
		r = {fist = Vector3(-8.4, 4.6, 3.0), fwd = Vector3(-0.75, -0.10, 0.65), up = Vector3(-0.64, -0.13, -0.76), pole = Vector3(-1.00, -0.50, 0.00)}},
	# Raised beside the head, a voxel further out and back than the cut's own line, the face turned away from
	# the fist: from the front three-quarter the arm frames the face instead of lying across it (AI round 3).
	# The empty guard hand drops out and down for balance while the sword goes up (combat-anim, lead 12-16: left
	# at the guard it came up before the face as the head counter-turned).
	&"blade_overhead_wind": {torso = Vector3(-12, -10, 0), head = Vector3(8, 18, 0),
		r = {fist = Vector3(-8.2, 10.4, 1.6), fwd = Vector3(-0.3, 0.6, -0.74), up = Vector3(-0.23, -0.8, -0.56)},
		l = {wrist = Vector3(7.2, 1.8, 1.8), out = Vector3(1.0, 0.0, 0.2)}},
	&"blade_overhead_mid": {torso = Vector3(0, 10, 0),
		r = {fist = Vector3(-6.6, 9.0, 5.0), fwd = Vector3(-0.10, 0.70, 0.70), up = Vector3(0.0, 0.7, -0.7)}},
	&"blade_overhead_end": {torso = Vector3(22, 12, 0), head = Vector3(-15, -10, 0),
		r = {fist = Vector3(-5.6, 5.3, 6.0), fwd = Vector3(0.10, -0.02, 0.99), up = Vector3(0.0, 1.0, 0.02)}},
	# The thrust is a lunge, not a twist: the fist drives along the blade's own line (a turning chest swings a
	# long point sideways faster than the arm drives it, test_weapon_fit "thrust").
	&"blade_thrust_wind": {torso = Vector3(0, -10, 0), head = Vector3(0, 9, 0),
		r = {fist = Vector3(-7.6, 2.8, -0.6), fwd = Vector3(0.30, 0.06, 0.95), up = Vector3(-0.60, 0.79, 0.14), pole = Vector3(-1.00, -0.50, 0.00)}},
	&"blade_thrust_mid": {hips_offset = Vector3(0, -0.1, 0.6), torso = Vector3(2, -7, 0), head = Vector3(-1, 6, 0),
		r = {fist = Vector3(-5.4, 4.9, 3.8), fwd = Vector3(0.30, 0.05, 0.95), up = Vector3(0.0, 1.0, 0.0)}},
	&"blade_thrust_end": {hips_offset = Vector3(0, -0.2, 1.4), torso = Vector3(5, -4, 0), head = Vector3(-3, 3, 0),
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
	&"staff_flame_mid": {torso = Vector3(2, -4, 0), head = Vector3(-2, 4, 0),
		r = {fist = Vector3(-5.8, 4.6, 5.6), fwd = Vector3(0.18, 0.10, 0.98), up = Vector3(0.0, 0.99, -0.10)},
		l = {wrist = Vector3(6.2, 4.4, 2.8), out = Vector3(1.0, 0.0, 0.2)}},
	&"staff_flame_end": {hips_offset = Vector3(0, -0.4, 1.0), torso = Vector3(8, 0, 0), head = Vector3(-5, 0, 0),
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
	&"heavy_right_wind": {hips = Vector3(0, -20, 0), torso = Vector3(0, -34, 0), head = Vector3(0, 26, 0),
		r = {fist = Vector3(-6.2, 1.6, 6.6), fwd = Vector3(-0.72, 0.58, -0.38), up = Vector3(0.58, 0.21, -0.79), pole = Vector3(-0.30, -0.90, -0.30)}},
	&"heavy_right_mid": {hips = Vector3(0, -20, 0), torso = Vector3(8, -44, 0), head = Vector3(-8, 40, 0),
		r = {fist = Vector3(-1.8, 3.2, 6.0), fwd = Vector3(0.80, 0.16, 0.57), up = Vector3(-0.3, 0.0, -0.95)}},
	&"heavy_right_end": {torso = Vector3(14, 28, 0), head = Vector3(-10, -22, 0),
		r = {fist = Vector3(-2.8, 3.6, 5.4), fwd = Vector3(0.86, -0.25, 0.45), up = Vector3(0.29, -0.50, -0.82), pole = Vector3(-0.30, -0.90, -0.30)}},
	# The backhand is cocked over the LEFT shoulder, the hands low before the belly and the haft back past the
	# shoulder (combat-anim: the old key held both fists up before the face, polish README).
	&"heavy_left_wind": {torso = Vector3(4, 44, 0), head = Vector3(0, -34, 0),
		r = {fist = Vector3(0.8, 2.8, 6.8), fwd = Vector3(0.85, 0.48, -0.15), up = Vector3(0.0, 0.0, -1.0)}},
	&"heavy_left_mid": {torso = Vector3(10, 0, 0), head = Vector3(-8, 0, 0),
		r = {fist = Vector3(-3.0, 4.2, 5.4), fwd = Vector3(0.90, 0.15, 0.40), up = Vector3(0.0, 0.0, -1.0)}},
	&"heavy_left_end": {hips = Vector3(0, -12, 0), torso = Vector3(8, -40, 0), head = Vector3(-6, 36, 0),
		r = {fist = Vector3(-2.8, 3.6, 5.4), fwd = Vector3(0.90, -0.08, 0.43), up = Vector3(-0.3, 0.0, -0.95)}},
	# A two-handed overhead is hoisted over the right shoulder in the rear hand, the axe behind the head, the off
	# hand off the haft and out for balance (free_l: no gear IK); it takes the haft again as the blow comes down.
	# With arms this short no two-handed grip can be raised clear of the face (combat-anim; the old key held the
	# fists before the chin and crossed the face from the left three-quarter).
	&"heavy_overhead_wind": {hips = Vector3(0, -10, 0), torso = Vector3(-12, -24, 0), head = Vector3(8, 24, 0), free_l = 1.0,
		r = {fist = Vector3(-11.0, 9.0, -2.0), fwd = Vector3(-0.45, 0.85, 0.27), up = Vector3(-0.28, -0.42, 0.86), pole = Vector3(-1.00, -0.50, 0.00)},
		l = {wrist = Vector3(9.4, 0.6, 2.8), out = Vector3(1.0, 0.0, 0.3), pole = Vector3(1.0, -0.4, 0.2)}},
	&"heavy_overhead_mid": {hips = Vector3(0, -6, 0), torso = Vector3(4, -32, 0), head = Vector3(-2, 32, 0),
		r = {fist = Vector3(-2.0, 4.6, 6.2), fwd = Vector3(0.72, 0.62, 0.30), up = Vector3(-0.5, 0.0, -0.87)}},
	&"heavy_overhead_end": {hips_offset = Vector3(0, -1.0, 0.5), hips = Vector3(0, -6, 0), torso = Vector3(12, -34, 0), head = Vector3(-8, 34, 0),
		r = {fist = Vector3(-3.4, 4.4, 6.4), fwd = Vector3(0.94, -0.10, 0.30), up = Vector3(0.24, -0.40, -0.88), pole = Vector3(-0.30, -0.90, -0.30)}},
	&"heavy_thrust_wind": {hips = Vector3(0, -18, 0), torso = Vector3(0, -38, 0), head = Vector3(0, 48, 0),
		r = {fist = Vector3(-5.2, 3.6, 5.0), fwd = Vector3(0.985, 0.08, 0.15), up = Vector3(0.17, -0.26, -0.95), pole = Vector3(-0.30, -0.90, -0.30)}},
	&"heavy_thrust_mid": {hips = Vector3(0, -18, 0), torso = Vector3(4, -36, 0), head = Vector3(-2, 46, 0),
		r = {fist = Vector3(-3.2, 5.5, 5.4), fwd = Vector3(0.985, -0.06, 0.15), up = Vector3(-0.1, 0.8, -0.6)}},
	&"heavy_thrust_end": {hips_offset = Vector3(0, -0.5, 1.2), hips = Vector3(0, -18, 0), torso = Vector3(8, -34, 0), head = Vector3(-6, 44, 0),
		r = {fist = Vector3(-1.0, 5.7, 5.6), fwd = Vector3(0.985, -0.06, 0.15), up = Vector3(0.07, -0.66, -0.75), pole = Vector3(-0.30, -0.90, -0.30)}},
	&"heavy_shove_wind": {torso = Vector3(0, 8, 0),
		r = {fist = Vector3(-3.4, 5.0, 5.4), fwd = Vector3(0.98, 0.18, 0.05), up = Vector3(0.14, -0.53, -0.84), pole = Vector3(-0.30, -0.90, -0.30)}},
	&"heavy_shove_hit": {torso = Vector3(10, 0, 0),
		r = {fist = Vector3(-3.2, 5.4, 6.4), fwd = Vector3(0.98, 0.18, 0.05), up = Vector3(0.0, 0.0, -1.0)}},
}

## Stances that swing their own way: stance -> key prefix in ATTACKS ("<prefix>_wind|mid|end|hit").
const STANCE_SWINGS := {&"staff_channel": "staff"}

## Blows drawn per weapon class (the owner's direction, 12-17: Dark Souls weight). A stance here looks up
## "<prefix>_<dir>_<part>" first and falls back to its family's key; the timing stays the moveset's.
const CLASS_SWINGS := {&"shield_guard": "shield", &"blade_2h": "great", &"polearm": "spear"}

## The class blows. Every hand's `up` (the way its forearm leaves the wrist) points back toward its own shoulder, so the
## wrist is near straight and the elbow free (the lead's wrist limit, 12-17); the edge is turned to lead by the live
## frames' roll (RigActor._edge_roll), as far as the wrist lets it. Anticipation: the hips turn first, then the shoulders, the weapon last (wind); the strike drags the
## body after it with a step onto the front foot (mid, the contact); the mass carries on well past the target (end, the
## follow-through); the recovery is the clip's return to the stance.
const CLASS_ATTACKS := {
	# Sword and shield, the cut from the right: drawn back past the right shoulder with the weight back, cut through
	# level at chest height stepping in, carried round to low left; the shield stays up (no l key).
	&"shield_right_wind": {hips = Vector3(0, -30, 0), torso = Vector3(4, -34, 0), head = Vector3(0, 52, 0), hips_offset = Vector3(0, -0.2, -0.6), feet = Vector3(0, -1.0, 0),
		r = {fist = Vector3(-10.6, 6.8, 0.4), fwd = Vector3(-0.45, 0.80, -0.40), up = Vector3(0.39, -0.23, -0.89), pole = Vector3(-0.60, -0.20, -0.80)}},
	&"shield_right_mid": {hips = Vector3(0, -4, 0), torso = Vector3(6, 2, 0), head = Vector3(-6, 0, 0), hips_offset = Vector3(0, -0.15, 0.7), feet = Vector3(0.2, 2.6, 0),
		r = {fist = Vector3(-2.0, 5.0, 5.8), fwd = Vector3(0.2, 0.0, 0.98), up = Vector3(-0.9, 0.39, 0.18)}},
	&"shield_right_end": {hips = Vector3(0, 8, 0), torso = Vector3(4, 22, 0), head = Vector3(0, -34, 0), hips_offset = Vector3(0, -0.2, 0.9), feet = Vector3(0.3, 3.4, 0),
		r = {fist = Vector3(-2.6, 3.4, 5.8), fwd = Vector3(0.7, -0.45, 0.55), up = Vector3(0.24, -0.57, -0.78), pole = Vector3(-0.30, -0.90, -0.30)}},
	# Greatsword, the diagonal from the right: hauled up over the right shoulder from the low guard, brought down
	# through the chest-high line to the left, and on into the ground by the left foot.
	&"great_right_wind": {hips = Vector3(0, -34, 0), torso = Vector3(-6, -30, 0), head = Vector3(4, 54, 0), hips_offset = Vector3(0, -0.36, -0.5), feet = Vector3(0, -1.0, 0),
		r = {fist = Vector3(-3.60, 6.80, 6.40), fwd = Vector3(-0.45, 0.85, -0.27), up = Vector3(-0.18, -0.38, -0.90)}},
	&"great_right_mid": {hips = Vector3(0, -6, 0), torso = Vector3(8, -4, 0), head = Vector3(-6, 8, 0), hips_offset = Vector3(0, -0.25, 0.8), feet = Vector3(0.2, 3.0, 0),
		r = {fist = Vector3(-2.60, 5.60, 5.60), fwd = Vector3(0.55, 0.10, 0.83), up = Vector3(0.26, 0.92, -0.29)}},
	&"great_right_end": {hips = Vector3(0, 18, 0), torso = Vector3(14, 30, 0), head = Vector3(-8, -42, 0), hips_offset = Vector3(0, -0.35, 1.0), feet = Vector3(0.4, 3.8, 0),
		r = {fist = Vector3(0.60, 3.40, 6.00), fwd = Vector3(0.75, -0.30, 0.58), up = Vector3(0.52, -0.26, -0.81), pole = Vector3(-0.30, -0.90, -0.30)}},
	# The longsword's own blows (the lead, 12-17): both hands stay before the chest, never across it (test_arm_clear: the
	# left hand rides the grip, so wherever the right fist goes the left arm follows): wound up in front of the shoulder,
	# not behind it, and driven through with the body's turn and a step.
	&"great_left_wind": {hips = Vector3(0, 20, 0), torso = Vector3(-4, 30, 0), head = Vector3(2, -40, 0), hips_offset = Vector3(0, -0.3, -0.5), feet = Vector3(0, -1.0, 0),
		r = {fist = Vector3(0.00, 6.00, 7.40), fwd = Vector3(0.55, 0.70, -0.45), up = Vector3(-0.58, -0.06, -0.81), pole = Vector3(-1.00, -0.10, -0.20)}},
	&"great_left_mid": {hips = Vector3(0, 0, 0), torso = Vector3(8, 0, 0), head = Vector3(-6, 0, 0), hips_offset = Vector3(0, -0.25, 0.8), feet = Vector3(0.2, 3.0, 0),
		r = {fist = Vector3(-1.80, 5.20, 6.20), fwd = Vector3(-0.25, 0.05, 0.97), up = Vector3(-0.57, -0.81, -0.11)}},
	&"great_left_end": {hips = Vector3(0, -20, 0), torso = Vector3(10, -34, 0), head = Vector3(-6, 40, 0), hips_offset = Vector3(0, -0.35, 1.0), feet = Vector3(0.4, 3.8, 0),
		r = {fist = Vector3(-3.4, 3.8, 5.6), fwd = Vector3(-0.81, -0.3, 0.51), up = Vector3(-0.58, 0.3, -0.75)}},
	&"great_overhead_wind": {hips = Vector3(0, -12, 0), torso = Vector3(-10, -10, 0), head = Vector3(8, 14, 0), hips_offset = Vector3(0, -0.2, -0.5), feet = Vector3(0, -1.0, 0),
		r = {fist = Vector3(-0.80, 7.80, 6.60), fwd = Vector3(-0.10, 0.55, -0.83), up = Vector3(-0.60, -0.70, -0.39)}},
	&"great_overhead_mid": {hips = Vector3(0, -6, 0), torso = Vector3(6, -6, 0), head = Vector3(-4, 8, 0), hips_offset = Vector3(0, -0.25, 0.8), feet = Vector3(0.2, 3.0, 0),
		r = {fist = Vector3(-1.8, 6.8, 6.4), fwd = Vector3(0, 0.6, 0.8), up = Vector3(-0.79, 0.49, -0.37)}},
	&"great_overhead_end": {hips = Vector3(0, -6, 0), torso = Vector3(6, -6, 0), head = Vector3(-10, 8, 0), hips_offset = Vector3(0, -0.35, 1.0), feet = Vector3(0.4, 3.8, 0),
		r = {fist = Vector3(-1.80, 4.60, 6.40), fwd = Vector3(0.30, 0.20, 0.93), up = Vector3(-0.45, 0.89, -0.05), pole = Vector3(-1.00, -0.50, 0.00)}},
	&"great_thrust_wind": {hips = Vector3(0, -26, 0), torso = Vector3(2, -12, 0), head = Vector3(0, 36, 0), hips_offset = Vector3(0, -0.3, -0.7), feet = Vector3(0, -1.0, 0),
		r = {fist = Vector3(-3.40, 4.00, 3.60), fwd = Vector3(0.38, 0.17, 0.91), up = Vector3(-0.90, 0.28, 0.33), pole = Vector3(-1.00, -0.10, -0.20)}},
	&"great_thrust_mid": {hips = Vector3(0, -26, 0), torso = Vector3(2, -12, 0), head = Vector3(-2, 36, 0), hips_offset = Vector3(0, -0.3, 1.0), feet = Vector3(0.2, 3.4, 0),
		r = {fist = Vector3(-2.26, 4.51, 6.33), fwd = Vector3(0.38, 0.17, 0.91), up = Vector3(-0.32, 0.95, -0.04)}},
	&"great_thrust_end": {hips = Vector3(0, -26, 0), torso = Vector3(2, -12, 0), head = Vector3(-4, 36, 0), hips_offset = Vector3(0, -0.35, 1.4), feet = Vector3(0.3, 4.2, 0),
		r = {fist = Vector3(-1.69, 4.76, 7.69), fwd = Vector3(0.38, 0.17, 0.91), up = Vector3(-0.25, 0.97, -0.08), pole = Vector3(-1.00, -0.10, -0.20)}},
	# Spear, the thrust: drawn back with the weight on the back foot, then driven along its own line with a long step,
	# the body behind it, and held out at full stretch before it is drawn back to the guard.
	&"spear_thrust_wind": {hips = Vector3(0, -44, 0), torso = Vector3(0, -26, 0), head = Vector3(0, 66, 0), hips_offset = Vector3(0, -0.45, -0.9), feet = Vector3(0, -1.0, 0),
		r = {fist = Vector3(-6.6, 2.2, -0.2), fwd = Vector3(0.93, -0.08, 0.36), up = Vector3(-0.16, 0.79, 0.59), pole = Vector3(-0.70, -0.70, 0.20)}},
	&"spear_thrust_mid": {hips = Vector3(0, -38, 0), torso = Vector3(2, -22, 0), head = Vector3(-2, 58, 0), hips_offset = Vector3(0, -0.45, 1.4), feet = Vector3(0.2, 4.0, 0),
		r = {fist = Vector3(-3.0, 3.0, 5.0), fwd = Vector3(0.88, 0.0, 0.47), up = Vector3(0.4, 0.67, -0.63)}},
	&"spear_thrust_end": {hips = Vector3(0, -36, 0), torso = Vector3(6, -20, 0), head = Vector3(-6, 56, 0), hips_offset = Vector3(0, -0.4, 1.6), feet = Vector3(0.3, 5.0, 0),
		r = {fist = Vector3(-1.2, 3.2, 6.8), fwd = Vector3(0.88, 0.02, 0.47), up = Vector3(0.43, 0.35, -0.83), pole = Vector3(-0.30, -0.90, -0.30)}},
}

static var _cache := {}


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
static func stance_spec(stance: StringName, kind: StringName) -> Dictionary:
	var key := StringName("spec/%s/%s" % [stance, kind])
	if not _cache.has(key):
		var st: Dictionary = STANCES.get(stance, {})
		if kind == &"drawn":
			_cache[key] = RigPoseKit.canon(BOW_DRAWN)
		elif kind == &"nock":
			_cache[key] = RigPoseKit.canon(BOW_NOCK)
		elif kind == &"loosed":
			_cache[key] = RigPoseKit.canon(BOW_LOOSED)
		else:
			_cache[key] = RigPoseKit.canon(st[kind]) if st.has(kind) else {}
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
		for dir: String in ["right", "left", "overhead", "thrust", "shove"]:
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

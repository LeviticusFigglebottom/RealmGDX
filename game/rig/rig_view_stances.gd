class_name ViewStances
extends RefCounted
## First-person holds and swings: what ViewModel plays (the body's own stances are in rig_stances.gd).
##
## The owner's direction of 2026-12-17: near, large, in from the edges of the screen; the fist at or below the bottom
## edge; a shield that is a wall; cuts that cross the whole view. Positions are therefore written as they are SEEN:
## `fist` and `tip` are [u, v, depth] and [u, v], fractions of the width and height of a 16:9 view from its top left
## corner (outside 0..1 = out of the view), depth in metres before ViewModel's scale. lay() turns them into space; the
## weapon's own length decides how far off its tip is, so one row serves every weapon of a kind.
##
##   fist    where the right fist is
##   tip     where the weapon's end is seen        or  blade: its direction (x right, y up, -z ahead)
##   edge    where the edge (or the axe's bit) looks; a hand turns on a round haft to allow it
##   fore    from the fist to the elbow: the sleeve follows it
## Shields: `centre` as `fist`; `roll` degrees clockwise, `pitch` top toward the eye, `yaw` right side toward the eye.

const TY := 0.6009                  # half the view's height at depth 1 (ViewModel.VM_FOV 62)
const TX := TY * 16.0 / 9.0

const FORE := Vector3(0.42, -0.62, 0.66)
const FORE_L := Vector3(-0.42, -0.70, 0.58)

## ready: in the hand; relaxed: out of a fight; block: on guard; lowered: driven back, dodging.
const THROWN := {
	# His guard broken: the weapon is knocked aside and up, his fist still on it and in the picture.
	&"one": {fist = [0.84, 0.80, 0.54], tip = [1.03, 0.34], fore = Vector3(0.42, -0.72, 0.55)},
	&"two": {fist = [0.74, 0.78, 0.66], tip = [1.04, 0.34], edge = Vector3(-0.85, 0.50, 0.0), fore = Vector3(0.50, -0.72, 0.46)},
}


const HOLDS := {
	&"one_hand": {
		ready = {fist = [0.91, 1.20, 0.56], tip = [0.68, 0.42], fore = FORE},
		sprint = {fist = [0.93, 1.03, 0.50], tip = [0.56, 0.74], edge = Vector3(0.55, 0.83, 0.0), fore = FORE},
		relaxed = {fist = [0.94, 1.30, 0.58], tip = [0.72, 0.55], fore = FORE},
		block = {fist = [0.83, 0.80, 0.60], tip = [0.16, 0.56], fore = Vector3(0.45, -0.70, 0.55)},
		lowered = {fist = [0.97, 1.36, 0.55], tip = [0.75, 0.70], fore = FORE},
	},
	&"shield": {
		ready = {fist = [0.91, 1.20, 0.56], tip = [0.68, 0.42], fore = FORE},
		sprint = {fist = [0.93, 1.03, 0.50], tip = [0.56, 0.74], edge = Vector3(0.55, 0.83, 0.0), fore = FORE},
		relaxed = {fist = [0.94, 1.30, 0.58], tip = [0.72, 0.55], fore = FORE},
		block = {fist = [0.93, 1.00, 0.50], tip = [0.83, 0.28], fore = FORE},
		lowered = {fist = [0.97, 1.36, 0.55], tip = [0.75, 0.70], fore = FORE},
	},
	&"dagger": {
		ready = {fist = [0.80, 0.97, 0.48], tip = [0.67, 0.55], fore = FORE},
		sprint = {fist = [0.88, 1.00, 0.48], tip = [0.62, 0.84], edge = Vector3(0.45, 0.89, 0.0), fore = FORE},
		relaxed = {fist = [0.84, 1.06, 0.50], tip = [0.72, 0.68], fore = FORE},
		block = {fist = [0.74, 0.80, 0.50], tip = [0.40, 0.66], fore = Vector3(0.45, -0.70, 0.55)},
		lowered = {fist = [0.90, 1.15, 0.50], tip = [0.76, 0.80], fore = FORE},
	},
	&"two_hand": {
		ready = {fist = [0.64, 0.90, 0.52], tip = [0.965, 0.06], edge = Vector3(-0.85, 0.50, 0.0), fore = Vector3(0.50, -0.72, 0.46)},
		sprint = {fist = [0.80, 1.00, 0.52], tip = [0.62, 0.36], edge = Vector3(-0.80, -0.30, 0.0), fore = Vector3(0.50, -0.72, 0.46)},
		relaxed = {fist = [0.70, 1.00, 0.54], tip = [0.985, 0.18], edge = Vector3(-0.85, 0.50, 0.0), fore = Vector3(0.50, -0.72, 0.46)},
		block = {fist = [0.66, 0.80, 0.56], blade = Vector3(-0.94, 0.30, -0.16), edge = Vector3(0.30, 0.90, -0.30), fore = Vector3(0.45, -0.72, 0.50)},
		lowered = {fist = [0.74, 1.12, 0.52], tip = [1.00, 0.34], edge = Vector3(-0.85, 0.50, 0.0), fore = Vector3(0.50, -0.72, 0.46)},
	},
	# A great haft lies slantwise across the lower right, the head out at the right, so that both fists are seen on it.
	&"great": {
		ready = {fist = [0.64, 0.77, 0.72], tip = [0.95, 0.40], edge = Vector3(-0.85, 0.50, 0.0), fore = Vector3(0.50, -0.72, 0.46)},
		sprint = {fist = [0.74, 0.92, 0.66], tip = [0.66, 0.44], edge = Vector3(-0.80, -0.30, 0.0), fore = Vector3(0.50, -0.72, 0.46)},
		relaxed = {fist = [0.68, 0.84, 0.72], tip = [0.98, 0.50], edge = Vector3(-0.85, 0.50, 0.0), fore = Vector3(0.50, -0.72, 0.46)},
		block = {fist = [0.66, 0.78, 0.60], blade = Vector3(-0.94, 0.30, -0.16), edge = Vector3(0.30, 0.90, -0.30), fore = Vector3(0.45, -0.72, 0.50)},
		lowered = {fist = [0.74, 1.08, 0.60], tip = [1.00, 0.60], edge = Vector3(-0.85, 0.50, 0.0), fore = Vector3(0.50, -0.72, 0.46)},
	},
	# (a leaf's flat is seen when its edge lies across the shaft as the eye sees it)
	&"polearm": {
		ready = {fist = [0.86, 0.92, 0.42], tip = [0.60, 0.40], edge = Vector3(0.75, 0.66, 0.0), fore = Vector3(0.50, -0.62, 0.60)},
		sprint = {fist = [0.88, 0.96, 0.44], tip = [0.54, 0.64], edge = Vector3(0.47, 0.88, 0.0), fore = Vector3(0.50, -0.62, 0.60)},
		relaxed = {fist = [0.92, 0.99, 0.44], tip = [0.72, 0.34], edge = Vector3(0.87, 0.48, 0.0), fore = Vector3(0.50, -0.62, 0.60)},
		block = {fist = [0.64, 0.82, 0.60], blade = Vector3(-0.93, 0.33, -0.15), edge = Vector3(0.30, 0.90, -0.30), fore = Vector3(0.45, -0.72, 0.50)},
		lowered = {fist = [0.80, 1.10, 0.55], tip = [0.70, 0.75], edge = Vector3(0.87, 0.48, 0.0), fore = Vector3(0.50, -0.62, 0.60)},
	},
	&"staff": {
		ready = {fist = [0.78, 0.92, 0.62], tip = [0.87, 0.02], fore = Vector3(0.45, -0.70, 0.55)},
		sprint = {fist = [0.84, 1.02, 0.60], tip = [0.72, 0.36], fore = Vector3(0.45, -0.70, 0.55)},
		relaxed = {fist = [0.82, 1.02, 0.62], tip = [0.90, 0.12], fore = Vector3(0.45, -0.70, 0.55)},
		block = {fist = [0.70, 0.84, 0.62], tip = [0.42, 0.20], fore = Vector3(0.45, -0.70, 0.55)},
		lowered = {fist = [0.86, 1.12, 0.62], tip = [0.92, 0.25], fore = Vector3(0.45, -0.70, 0.55)},
	},
	# Bare hands: both fists low in the corners, up before the lens on guard, away when there is no fight.
	&"fists": {
		ready = {fist = [0.74, 0.91, 0.50], blade = Vector3(-0.86, 0.50, -0.06), fore = Vector3(0.42, -0.70, 0.58)},
		sprint = {fist = [0.80, 1.04, 0.50], blade = Vector3(-0.42, 0.86, -0.28), fore = Vector3(0.42, -0.70, 0.58)},
		relaxed = {fist = [0.86, 1.40, 0.52], blade = Vector3(-0.42, 0.86, -0.28), fore = Vector3(0.42, -0.70, 0.58)},
		block = {fist = [0.65, 0.72, 0.44], blade = Vector3(-0.95, 0.24, 0.18), fore = Vector3(0.22, -0.92, 0.32)},
		lowered = {fist = [0.80, 1.16, 0.50], blade = Vector3(-0.42, 0.86, -0.28), fore = Vector3(0.42, -0.70, 0.58)},
	},
	# the string hand, waiting below the view; drawn, it is on the string (ViewModel)
	&"bow": {
		ready = {fist = [0.88, 1.35, 0.60], blade = Vector3(-0.25, 0.25, -0.94), fore = FORE},
	},
}
## On guard without a shield, a short haft is held across the view as a long one is: the head at the left, the fist closed
## round the haft with the back of the hand to the eye (the blade's row looks into the hollow of the fist).
const GUARDS := {
	&"chopper": {fist = [0.72, 0.90, 0.58], blade = Vector3(-0.95, 0.26, -0.16), fore = Vector3(0.45, -0.72, 0.50)},      # (broad: held as the sword is, it hid the aim point)
	&"battle_axe": {fist = [0.70, 0.86, 0.58], blade = Vector3(-0.95, 0.26, -0.16), fore = Vector3(0.45, -0.72, 0.50)},
	&"flanged_mace": {fist = [0.70, 0.86, 0.58], blade = Vector3(-0.95, 0.26, -0.16), fore = Vector3(0.45, -0.72, 0.50)},
}
## Directional style: the guard turned to the side it meets (RigStances.SIDE_GUARDS through his own eyes). `shield`: how far
## the raised board moves [across, down] in fractions of the view, and its added roll, pitch and yaw.
const SIDE_GUARDS := {
	&"one": {
		&"left": {fist = [0.52, 0.90, 0.58], tip = [0.24, 0.10], fore = Vector3(0.55, -0.62, 0.55)},
		&"right": {fist = [0.84, 0.92, 0.56], tip = [0.84, 0.08], fore = FORE},
		&"overhead": {fist = [0.88, 0.40, 0.58], tip = [0.14, 0.20], fore = Vector3(0.45, -0.70, 0.55)},
		&"thrust": {fist = [0.80, 0.66, 0.58], blade = Vector3(-0.80, -0.42, -0.42), fore = Vector3(0.45, -0.70, 0.55)},
	},
	&"two": {
		&"left": {fist = [0.44, 0.92, 0.56], blade = Vector3(-0.30, 0.93, -0.20), fore = Vector3(0.50, -0.70, 0.50)},
		&"right": {fist = [0.78, 0.92, 0.56], blade = Vector3(0.14, 0.96, -0.24), fore = Vector3(0.45, -0.72, 0.50)},
		&"overhead": {fist = [0.80, 0.36, 0.58], blade = Vector3(-0.96, 0.18, -0.20), fore = Vector3(0.45, -0.72, 0.50)},
		&"thrust": {fist = [0.74, 0.66, 0.58], blade = Vector3(-0.84, -0.36, -0.40), fore = Vector3(0.45, -0.72, 0.50)},
	},
	&"shield": {&"left": [-0.16, 0.0, 0.0, 0.0, 10.0], &"right": [0.10, 0.05, 0.0, 0.0, -8.0], &"overhead": [-0.16, -0.18, 6.0, 6.0, 0.0], &"thrust": [0.04, 0.10, 0.0, -6.0, 0.0]},
}
static func choke(item: Node) -> float:
	return float(CHOKE.get(StringName(GearHolds.model(item)), CHOKE.get(StringName(String(item.get_meta(&"archetype", ""))), 0.0)))


## Models that are not seen as their archetype is: the little things thrown stay in the hand's own low corner.
const KIT_OF := {"throwing_axe": &"dagger", "sling_stone": &"dagger", "oil_flask": &"dagger", "casting_net": &"dagger", "throwing_knife": &"dagger",
	"crossbow": &"crossbow", "sling": &"sling"}
## A crossbow and a sling through his own eyes, by the body's clock (RigAnimator: bow_draw_weight, wind_w).
const SHOOTERS := {
	&"crossbow": {
		ready = {fist = [0.70, 1.04, 0.46], blade = Vector3(-0.10, 0.97, -0.20), edge = Vector3(-0.30, 0.16, -0.94), fore = Vector3(0.34, -0.46, 0.82)},
		relaxed = {fist = [0.76, 1.16, 0.48], blade = Vector3(-0.30, 0.90, -0.30), edge = Vector3(-0.62, -0.10, -0.78), fore = Vector3(0.40, -0.56, 0.72)},
		block = {fist = [0.62, 0.96, 0.46], blade = Vector3(-0.30, 0.60, -0.74), edge = Vector3(-0.88, 0.30, 0.36), fore = Vector3(0.45, -0.70, 0.55)},
		drawn = {fist = [0.555, 0.92, 0.36], blade = Vector3(0.0, 1.0, 0.05), edge = Vector3(-0.05, 0.10, -1.0), fore = Vector3(0.36, -0.40, 0.84)},
		loosed = {fist = [0.565, 0.88, 0.33], blade = Vector3(0.0, 0.97, 0.22), edge = Vector3(-0.05, 0.26, -0.96), fore = Vector3(0.36, -0.40, 0.84)},
		wind = {fist = [0.60, 1.10, 0.40], blade = Vector3(-0.05, 0.42, -0.90), edge = Vector3(-0.06, -0.92, -0.38), fore = Vector3(0.40, 0.10, 0.90)},
	},
	&"sling": {
		ready = {fist = [0.80, 0.93, 0.50], blade = Vector3(0.0, 1.0, -0.10), fore = Vector3(0.42, -0.50, 0.75)},
		relaxed = {fist = [0.86, 1.00, 0.52], blade = Vector3(0.0, 1.0, -0.10), fore = Vector3(0.42, -0.50, 0.75)},
		block = {fist = [0.72, 0.84, 0.50], blade = Vector3(0.0, 1.0, -0.10), fore = Vector3(0.42, -0.60, 0.68)},
		drawn = {fist = [0.86, 0.16, 0.50], blade = Vector3(0.0, 0.10, 1.0), fore = Vector3(0.20, -0.95, 0.24)},
		loosed = {fist = [0.56, 0.54, 0.80], blade = Vector3(0.0, 0.30, 0.95), fore = Vector3(0.36, -0.50, 0.79)},
	},
}
## Weapons that are carried like another kind: a halberd is an axe on a long haft.
const HOLD_AS := {&"halberd": &"great", &"great_dane_axe": &"great", &"lucerne_warhammer": &"great"}

## Where the edge (or the beak) of a weapon with one working side looks in every hold: away from the player, into the world,
## turned just enough off the line of sight that the head keeps its shape (the Dane axe 30 degrees: at 0 its broad head was
## seen edge on and read as a blade, audit shot 13b). In a cut the edge leads the motion (ViewModel).
const AWAY := {
	&"battle_axe": Vector3(-0.38, 0.0, -1.0), &"great_dane_axe": Vector3(-0.50, 0.0, -0.87), &"halberd": Vector3(0.05, 0.0, -1.0),
	&"lucerne_warhammer": Vector3(0.05, 0.0, -1.0), &"falchion": Vector3(-0.60, 0.0, -0.80), &"chopper": Vector3(-0.60, 0.0, -0.80),
}

## How much further up the haft than the body's upper hand the fist is (m): the head comes near, as a long axe is carried.
## The spear and halberd: the body's forward hand (GripL) went up to 0.58 m for the guard (combat-anim round 14); the
## first-person fist stays where it was (spear 0.375 m, halberd 0.6175 m up from the item's origin), so these step back.
## (A model of its own length comes before its archetype.)
const CHOKE := {&"woodaxe": 0.0, &"maul": 0.06, &"warhammer": 0.11, &"quarterstaff": 0.0, &"pitchfork": -0.205, &"boar_spear": -0.205,
	&"javelin": 0.0, &"hatchet": 0.06, &"throwing_axe": 0.0, &"sling_stone": 0.0, &"oil_flask": 0.0, &"casting_net": 0.0, &"club": 0.06, &"flail": 0.06,
	&"great_dane_axe": 0.20, &"lucerne_warhammer": 0.14, &"halberd": 0.0375, &"battle_axe": 0.12, &"flanged_mace": 0.08,
	&"ash_spear": -0.205}

## Where a weapon comes from when it is drawn: a blade from the left hip, a long haft from over the right shoulder.
const DRAW_T := 0.45
const DRAWS := {
	&"hip": {fist = [0.42, 1.30, 0.50], blade = Vector3(-0.45, -0.72, 0.53), fore = Vector3(0.55, -0.50, 0.67)},
	&"back": {fist = [0.98, 0.10, 0.40], blade = Vector3(0.10, 0.62, 0.78), fore = Vector3(0.35, -0.85, 0.40)},
}

## Swing keys. One-handed: out past the edge, across the whole view close to the eye, out at the other side. The middle key
## is the moment of contact. Two-handed: the fists rise into view, the head falls through it.
const SWINGS := {
	&"one": {
		&"right_wind": {fist = [0.98, 0.46, 0.52], blade = Vector3(0.62, 0.74, 0.10), fore = Vector3(0.55, -0.60, 0.58)},
		&"right_mid": {fist = [0.74, 0.78, 0.50], blade = Vector3(-0.64, 0.38, -0.67), fore = Vector3(0.45, -0.70, 0.55)},
		&"right_end": {fist = [0.05, 0.90, 0.50], blade = Vector3(-0.90, -0.10, -0.42), fore = Vector3(0.50, -0.70, 0.50)},
		&"left_wind": {fist = [0.11, 0.86, 0.58], blade = Vector3(-0.30, 0.88, 0.36), fore = Vector3(0.74, -0.60, 0.30)},
		# (^ stage four, round five: at half height the forearm stood in the view's left edge like a post. The fist is cocked low
		# at the left, the arm comes to it across the bottom from his right shoulder, the blade leans back past the left edge.)
		&"left_mid": {fist = [0.34, 0.80, 0.50], blade = Vector3(0.62, 0.38, -0.69), fore = Vector3(0.35, -0.75, 0.56)},
		&"left_end": {fist = [0.95, 0.90, 0.50], blade = Vector3(0.90, -0.10, -0.42), fore = Vector3(0.35, -0.75, 0.56)},
		# (round 8 film: raised to the top edge the coil showed a fist and a pommel and no blade, the held heavy for half a
		# second; the fist stays below the edge, hilt and crossguard seen)
		&"overhead_wind": {fist = [0.74, 0.26, 0.48], blade = Vector3(0.18, 0.86, 0.48), fore = Vector3(0.45, -0.66, 0.60)},
		&"overhead_mid": {fist = [0.66, 0.62, 0.48], blade = Vector3(-0.30, 0.52, -0.80), fore = Vector3(0.32, -0.80, 0.50)},
		# the blade follows through out across the lower left, its flat seen: pointed down the road it ended as a small cross
		&"overhead_end": {fist = [0.42, 0.92, 0.50], blade = Vector3(-0.62, -0.45, -0.64), fore = Vector3(0.40, -0.60, 0.69)},
		&"thrust_wind": {fist = [0.84, 1.05, 0.36], blade = Vector3(-0.17, 0.05, -0.98), fore = Vector3(0.40, -0.42, 0.81)},
		&"thrust_mid": {fist = [0.62, 0.74, 0.74], blade = Vector3(-0.17, 0.05, -0.98), fore = Vector3(0.40, -0.42, 0.81)},
		&"thrust_end": {fist = [0.55, 0.655, 1.15], blade = Vector3(-0.17, 0.05, -0.98), fore = Vector3(0.40, -0.42, 0.81)},
		&"shove_wind": {fist = [0.86, 1.00, 0.50], blade = Vector3(-0.10, 0.80, -0.60), fore = FORE},
		&"shove_hit": {fist = [0.74, 0.86, 0.85], blade = Vector3(-0.10, 0.85, -0.52), fore = FORE},
	},
	&"two": {
		&"right_wind": {fist = [0.90, 0.30, 0.50], blade = Vector3(0.50, 0.80, 0.34), fore = Vector3(0.50, -0.70, 0.50)},
		&"right_mid": {fist = [0.68, 0.84, 0.46], blade = Vector3(-0.58, 0.46, -0.67), fore = Vector3(0.40, -0.80, 0.45)},
		# the head carries on out past the side edge, near, instead of coming to rest small at the bottom corner
		&"right_end": {fist = [0.12, 0.95, 0.46], blade = Vector3(-0.92, -0.05, -0.38), fore = Vector3(0.45, -0.75, 0.48)},
		&"left_wind": {fist = [0.17, 0.76, 0.56], blade = Vector3(-0.48, 0.84, 0.24), fore = Vector3(0.74, -0.60, 0.30)},
		&"left_mid": {fist = [0.38, 0.84, 0.46], blade = Vector3(0.56, 0.46, -0.69), fore = Vector3(0.35, -0.82, 0.45)},
		&"left_end": {fist = [0.90, 0.95, 0.46], blade = Vector3(0.92, -0.05, -0.38), fore = Vector3(0.35, -0.78, 0.52)},
		&"overhead_wind": {fist = [0.84, 0.17, 0.48], blade = Vector3(0.12, 0.80, 0.58), fore = Vector3(0.42, -0.78, 0.46)},      # (further right and steeper: the butt hand hung before the foe)
		&"overhead_mid": {fist = [0.62, 0.62, 0.46], blade = Vector3(-0.32, 0.56, -0.76), fore = Vector3(0.32, -0.82, 0.47)},
		# the head falls on out through the bottom edge and does not shrink away to the middle of the road; the haft stays
		# ahead of the eye (a steeper end swept the forward hand across the lens)
		&"overhead_end": {fist = [0.50, 1.00, 0.50], blade = Vector3(-0.15, -0.55, -0.82), fore = Vector3(0.40, -0.62, 0.68)},
		&"thrust_wind": {fist = [0.80, 1.08, 0.34], blade = Vector3(-0.17, 0.05, -0.98), fore = Vector3(0.40, -0.42, 0.81)},
		&"thrust_mid": {fist = [0.62, 0.76, 0.70], blade = Vector3(-0.17, 0.05, -0.98), fore = Vector3(0.40, -0.42, 0.81)},
		&"thrust_end": {fist = [0.56, 0.67, 1.05], blade = Vector3(-0.17, 0.05, -0.98), fore = Vector3(0.40, -0.42, 0.81)},
		&"shove_wind": {fist = [0.74, 0.92, 0.46], blade = Vector3(-0.80, 0.55, -0.20), fore = FORE},
		&"shove_hit": {fist = [0.66, 0.78, 0.80], blade = Vector3(-0.85, 0.50, -0.20), fore = FORE},
	},
	# Bare hands, all written for the right; the left hook is played mirrored by the left (ViewModel).
	&"fists": {
		&"right_wind": {fist = [0.86, 0.90, 0.40], blade = Vector3(-0.50, 0.80, -0.30), fore = Vector3(0.40, -0.55, 0.73)},
		&"right_mid": {fist = [0.60, 0.66, 0.78], blade = Vector3(-0.86, 0.50, 0.00), fore = Vector3(0.34, -0.36, 0.87)},
		&"right_end": {fist = [0.53, 0.60, 0.92], blade = Vector3(-0.92, 0.38, 0.00), fore = Vector3(0.32, -0.34, 0.88)},
		&"left_wind": {fist = [0.98, 0.76, 0.42], blade = Vector3(-0.45, 0.84, -0.30), fore = Vector3(0.62, -0.50, 0.60)},
		&"left_mid": {fist = [0.66, 0.60, 0.66], blade = Vector3(-0.10, 0.97, 0.10), fore = Vector3(0.88, -0.24, 0.40)},
		&"left_end": {fist = [0.36, 0.60, 0.66], blade = Vector3(-0.05, 0.98, 0.10), fore = Vector3(0.92, -0.26, 0.28)},
		&"overhead_wind": {fist = [0.80, 1.14, 0.46], blade = Vector3(0.80, 0.50, -0.20), fore = Vector3(0.34, -0.70, 0.62)},
		&"overhead_mid": {fist = [0.60, 0.72, 0.62], blade = Vector3(0.93, 0.18, 0.20), fore = Vector3(0.22, -0.88, 0.42)},
		&"overhead_end": {fist = [0.56, 0.30, 0.62], blade = Vector3(0.94, 0.14, 0.20), fore = Vector3(0.20, -0.95, 0.26)},
		&"thrust_wind": {fist = [0.86, 1.04, 0.40], blade = Vector3(-0.50, 0.80, -0.30), fore = Vector3(0.40, -0.55, 0.73)},
		&"thrust_mid": {fist = [0.60, 0.80, 0.78], blade = Vector3(-0.86, 0.50, 0.00), fore = Vector3(0.34, -0.36, 0.87)},
		&"thrust_end": {fist = [0.54, 0.76, 0.92], blade = Vector3(-0.92, 0.38, 0.00), fore = Vector3(0.32, -0.34, 0.88)},
	},
	# The staff's held casting coils (combat-anim r2): the charge is held here while the glow fills, in sight.
	&"staff": {
		&"thrust_mid": {fist = [0.70, 0.84, 0.66], blade = Vector3(-0.34, 0.34, -0.88), fore = Vector3(0.62, -0.66, 0.42)},
		&"thrust_end": {fist = [0.64, 0.78, 0.80], blade = Vector3(-0.28, 0.24, -0.93), fore = Vector3(0.62, -0.66, 0.42)},
		&"thrust_wind": {fist = [0.80, 0.84, 0.60], blade = Vector3(-0.38, 0.50, -0.78), fore = FORE},
		&"right_wind": {fist = [0.84, 0.76, 0.70], blade = Vector3(0.22, 0.88, -0.40), fore = FORE},
		&"left_wind": {fist = [0.34, 0.76, 0.70], blade = Vector3(-0.22, 0.88, -0.40), fore = FORE},
		&"overhead_wind": {fist = [0.66, 0.46, 0.70], blade = Vector3(-0.05, 0.85, -0.50), fore = FORE},
	},
}

## Swing keys of single weapons. The overhead of the war hammer and of the halberd comes down from the right and not
## straight at the eye: their heads are narrow from in front, and only across the view can hammer, beak and blade be told apart.
const FROM_THE_RIGHT := {
		&"overhead_wind": {fist = [0.88, 0.18, 0.47], blade = Vector3(0.22, 0.80, 0.56), fore = Vector3(0.42, -0.78, 0.46)},
		&"overhead_mid": {fist = [0.74, 0.62, 0.46], blade = Vector3(-0.46, 0.50, -0.73), fore = Vector3(0.32, -0.82, 0.47)},
		# the head follows through out past the lower left edge, near and large, instead of settling small on the road ahead
		&"overhead_end": {fist = [0.40, 1.00, 0.50], blade = Vector3(-0.76, -0.52, -0.39), fore = Vector3(0.40, -0.62, 0.68)},
}
## A dagger is too short to reach into the view from a fist beyond its edge, as a sword does: its fist stays in view.
const SHORT := {
		&"right_wind": {fist = [0.93, 0.44, 0.52], blade = Vector3(0.62, 0.74, 0.10), fore = Vector3(0.55, -0.60, 0.58)},
		&"left_wind": {fist = [0.14, 0.82, 0.54], blade = Vector3(-0.34, 0.92, 0.18), fore = Vector3(0.74, -0.60, 0.30)},
		# The ends stay up in the view with the blade across and the forearm running in behind the fist: a dagger's end
		# pointed away from the eye left only a pommel and a knuckle floating at the bottom edge.
		&"right_end": {fist = [0.14, 0.80, 0.48], blade = Vector3(-0.85, 0.05, -0.52), fore = Vector3(0.60, -0.55, 0.58)},
		&"left_end": {fist = [0.86, 0.80, 0.48], blade = Vector3(0.85, 0.05, -0.52), fore = Vector3(0.40, -0.65, 0.64)},
		&"overhead_end": {fist = [0.50, 0.84, 0.48], blade = Vector3(-0.35, 0.25, -0.90), fore = Vector3(0.40, -0.60, 0.69)},
}
## The longsword is raised beside the head and no higher: hilt and crossguard stay in the frame, where higher hands
## left nothing to see but two sleeves.
const HILT_IN_VIEW := {
		&"overhead_wind": {fist = [0.90, 0.40, 0.48], blade = Vector3(0.06, 0.90, 0.43), fore = Vector3(0.58, -0.64, 0.50)},
}
## Throws through his own eyes (Throwing): the javelin beside the right eye, its shaft running out to the crosshair, so the aim is
## read along it; the axe, the knife and the stone up behind the ear, at the edge of the view.
const JAVELIN := {
		&"overhead_wind": {fist = [0.86, 0.34, 0.40], tip = [0.53, 0.49], fore = Vector3(0.45, -0.70, 0.55)},
		&"overhead_mid": {fist = [0.66, 0.44, 0.72], tip = [0.51, 0.49], fore = Vector3(0.30, -0.45, 0.84)},
		&"overhead_end": {fist = [0.44, 1.02, 0.60], blade = Vector3(-0.30, -0.55, -0.78), fore = Vector3(0.45, -0.60, 0.66)},
}
const FROM_THE_EAR := {
		&"overhead_wind": {fist = [0.88, 0.26, 0.42], blade = Vector3(0.10, 0.86, 0.50), fore = Vector3(0.40, -0.78, 0.48)},
		&"overhead_mid": {fist = [0.62, 0.46, 0.72], blade = Vector3(-0.05, 0.55, -0.83), fore = Vector3(0.30, -0.45, 0.84)},
		&"overhead_end": {fist = [0.42, 1.02, 0.58], blade = Vector3(-0.35, -0.60, -0.72), fore = Vector3(0.45, -0.60, 0.66)},
}
## The knife held up beside the eye, hand and steel in sight as long as he aims.
const KNIFE := {
		&"overhead_wind": {fist = [0.76, 0.56, 0.52], blade = Vector3(-0.22, 0.90, 0.38), fore = Vector3(0.45, -0.72, 0.52)},
		&"overhead_mid": {fist = [0.60, 0.48, 0.72], blade = Vector3(-0.05, 0.55, -0.83), fore = Vector3(0.30, -0.45, 0.84)},
		&"overhead_end": {fist = [0.42, 1.02, 0.58], blade = Vector3(-0.35, -0.60, -0.72), fore = Vector3(0.45, -0.60, 0.66)},
}
const ITEM_SWINGS := {&"javelin": JAVELIN, &"throwing_axe": FROM_THE_EAR, &"throwing_knife": KNIFE, &"sling_stone": FROM_THE_EAR, &"casting_net": FROM_THE_EAR, &"oil_flask": FROM_THE_EAR, &"lucerne_warhammer": FROM_THE_RIGHT, &"halberd": FROM_THE_RIGHT, &"rondel_dagger": SHORT, &"bastard_longsword": HILT_IN_VIEW}

## The lowest place of the way back to the hold: the fist sinks out of the view and the point leads up into the hold from the
## lower right. (Stage four: brought home along the bottom with the point hanging, the last thing seen of every cut was a butt
## cap or a pommel standing before the eye.)
const HOMEWARD := {
	one = {fist = [0.92, 1.26, 0.54], blade = Vector3(-0.22, 0.30, -0.93), fore = FORE},
	two = {fist = [0.74, 1.22, 0.50], blade = Vector3(0.30, 0.42, -0.86), fore = Vector3(0.50, -0.72, 0.46)},
	# a dagger comes home point up and the fist high enough that the forearm is seen behind it, not a pommel alone
	dagger = {fist = [0.82, 0.86, 0.48], blade = Vector3(-0.20, 0.45, -0.87), fore = Vector3(0.45, -0.55, 0.70)},
}

## The off hand. `grip` the fist, `up` the hand's +z (a bow's upper limb), `elbow` the way the forearm leaves the fist, `aim`
## where a bow shoots or the palm's far side looks.
const OFF := {
	# Out of the view unless it casts beside a staff: an empty hand that only balances a cut is not shown.
	&"empty": {
		ready = {fist = [0.16, 1.45, 0.80], up = Vector3(0.45, 0.85, -0.25), elbow = Vector3(-0.35, -0.42, 0.84)},
		block = {fist = [0.16, 1.40, 0.80], up = Vector3(0.45, 0.85, -0.25), elbow = Vector3(-0.35, -0.52, 0.78)},
		cast = {fist = [0.27, 0.80, 0.80], up = Vector3(0.25, 0.45, -0.86), elbow = Vector3(-0.30, -0.75, 0.60)},
	},
	# Held: canted nearly flat across the lower third, the limbs out to both sides, an arrow laid on it.
	# Drawn: canted, the upper limb to the upper right, the arrow from the lower right to the aim point.
	&"bow": {
		ready = {fist = [0.45, 0.83, 0.62], up = Vector3(0.955, 0.29, -0.04), elbow = Vector3(-0.34, -0.50, 0.80), aim = Vector3(0.02, 0.0, -1.0)},
		relaxed = {fist = [0.45, 0.93, 0.62], up = Vector3(0.965, 0.26, -0.04), elbow = Vector3(-0.34, -0.50, 0.80), aim = Vector3(0.02, -0.04, -1.0)},
		lowered = {fist = [0.42, 1.08, 0.60], up = Vector3(0.975, 0.21, -0.06), elbow = Vector3(-0.28, -0.52, 0.80), aim = Vector3(0.02, -0.08, -0.99)},
		drawn = {fist = [0.56, 0.69, 0.80], up = Vector3(0.50, 0.866, 0.0), elbow = Vector3(-0.40, -0.45, 0.80), aim = Vector3(-0.03, 0.05, -1.0)},
	},
}

## Shields, seen almost flat from behind: the board's right end near the middle of the view, its left and bottom outside.
## Raised, a strapped board is a wall across the lower left whose rim falls away to the right, so that a foe two metres off is
## read down to his belt (test_viewmodel_coverage "foe"; it hid everything below his helmet). Relaxed, it hangs at his side:
## no more than its rim comes into the picture.
const SHIELDS := {
	&"heater_shield": {
		ready = {centre = [0.16, 1.43, 0.42], roll = 4.0, pitch = -8.0, yaw = 6.0},
		relaxed = {centre = [0.13, 1.70, 0.42], roll = 5.0, pitch = -8.0, yaw = 8.0},
		block = {centre = [0.31, 1.60, 0.34], roll = 7.0, pitch = -4.0, yaw = 3.0},
		swing = {centre = [0.11, 1.52, 0.42], roll = 8.0, pitch = -8.0, yaw = 10.0},
		lowered = {centre = [0.18, 1.68, 0.40], roll = 8.0, pitch = -8.0, yaw = 10.0},
	},
	&"kite_shield": {
		ready = {centre = [0.12, 1.56, 0.45], roll = 4.0, pitch = -8.0, yaw = 6.0},
		relaxed = {centre = [0.10, 1.85, 0.45], roll = 5.0, pitch = -8.0, yaw = 8.0},
		block = {centre = [0.28, 1.84, 0.36], roll = 7.0, pitch = -4.0, yaw = 3.0},
		swing = {centre = [0.07, 1.63, 0.44], roll = 8.0, pitch = -8.0, yaw = 10.0},
		lowered = {centre = [0.10, 1.70, 0.42], roll = 8.0, pitch = -8.0, yaw = 10.0},
	},
	&"buckler": {
		ready = {centre = [0.16, 0.97, 0.50], roll = 0.0, pitch = -8.0, yaw = 12.0},
		relaxed = {centre = [0.13, 1.24, 0.50], roll = 0.0, pitch = -10.0, yaw = 14.0},
		block = {centre = [0.24, 0.86, 0.44], roll = 0.0, pitch = -4.0, yaw = 4.0},
		swing = {centre = [0.11, 0.93, 0.46], roll = 0.0, pitch = -8.0, yaw = 12.0},
		lowered = {centre = [0.14, 1.16, 0.46], roll = 0.0, pitch = -10.0, yaw = 14.0},
	},
	# Boards with a model of their own (WeaponMeshFactory.SHIELD_MODEL_OF): a taller one is held lower, or its rim stands over
	# the foe's head (the tower shield went by the kite's rows and hid all but his helmet).
	&"round_shield": {
		ready = {centre = [0.13, 1.40, 0.42], roll = 4.0, pitch = -8.0, yaw = 6.0},
		relaxed = {centre = [0.11, 1.67, 0.42], roll = 5.0, pitch = -8.0, yaw = 8.0},
		block = {centre = [0.18, 1.46, 0.36], roll = 14.0, pitch = -4.0, yaw = 3.0},
		swing = {centre = [0.09, 1.50, 0.42], roll = 8.0, pitch = -8.0, yaw = 10.0},
		lowered = {centre = [0.14, 1.64, 0.40], roll = 8.0, pitch = -8.0, yaw = 10.0},
	},
	&"tower_shield": {
		ready = {centre = [0.08, 1.88, 0.45], roll = 4.0, pitch = -8.0, yaw = 6.0},
		relaxed = {centre = [0.07, 2.15, 0.45], roll = 5.0, pitch = -8.0, yaw = 8.0},
		block = {centre = [0.12, 1.98, 0.36], roll = 12.0, pitch = -4.0, yaw = 3.0},
		swing = {centre = [0.04, 1.96, 0.44], roll = 8.0, pitch = -8.0, yaw = 10.0},
		lowered = {centre = [0.07, 2.02, 0.42], roll = 8.0, pitch = -8.0, yaw = 10.0},
	},
	&"barrel_lid": {
		ready = {centre = [0.15, 1.20, 0.44], roll = 4.0, pitch = -8.0, yaw = 6.0},
		relaxed = {centre = [0.12, 1.48, 0.44], roll = 5.0, pitch = -8.0, yaw = 8.0},
		block = {centre = [0.24, 1.22, 0.38], roll = 10.0, pitch = -4.0, yaw = 3.0},
		swing = {centre = [0.10, 1.28, 0.44], roll = 8.0, pitch = -8.0, yaw = 10.0},
		lowered = {centre = [0.14, 1.44, 0.42], roll = 8.0, pitch = -8.0, yaw = 10.0},
	},
	&"plank_door": {
		ready = {centre = [0.07, 2.02, 0.45], roll = 4.0, pitch = -8.0, yaw = 6.0},
		relaxed = {centre = [0.06, 2.29, 0.45], roll = 5.0, pitch = -8.0, yaw = 8.0},
		block = {centre = [0.10, 2.18, 0.36], roll = 12.0, pitch = -4.0, yaw = 3.0},
		swing = {centre = [0.03, 2.10, 0.44], roll = 8.0, pitch = -8.0, yaw = 10.0},
		lowered = {centre = [0.06, 2.16, 0.42], roll = 8.0, pitch = -8.0, yaw = 10.0},
	},
}

## The reins: both fists low and close before the body, the weapon carried low.
## A couched lance through his own eyes: the fist low at the right, the shaft running out over her ears to the crosshair.
const LANCE := {fist = [0.80, 0.94, 0.56], tip = [0.555, 0.60], fore = Vector3(0.40, -0.55, 0.72)}
const RIDE_R := {grip = Vector3(0.24, -0.42, -0.85), blade = Vector3(0.45, -0.50, -0.74), fore = Vector3(0.42, -0.70, 0.58)}
## A shaft (a tail longer than RIDE_TAIL_M behind the fist) is carried upright at his right: laid down as a sword is, its butt
## stood before his eyes.
const RIDE_HAFT := {grip = Vector3(0.42, -0.44, -0.82), blade = Vector3(0.08, 0.95, -0.30), fore = Vector3(0.42, -0.70, 0.58)}
const RIDE_TAIL_M := 0.15
const RIDE_L := {grip = Vector3(-0.24, -0.42, -0.85), up = Vector3(-0.30, 0.30, -0.90), elbow = Vector3(-0.35, -0.70, 0.62)}

## The view's share of a swing per direction (degrees: pitch, yaw, roll) for [coil, drive, follow-through].
const VIEW_SWAY := {
	&"right": [Vector3(0.8, -2.6, -1.4), Vector3(-1.4, 3.4, 2.0), Vector3(-0.8, 1.2, 0.8)],
	&"left": [Vector3(0.8, 2.6, 1.4), Vector3(-1.4, -3.4, -2.0), Vector3(-0.8, -1.2, -0.8)],
	&"overhead": [Vector3(1.8, 0.0, 0.4), Vector3(-3.4, 0.0, -0.4), Vector3(-1.4, 0.0, 0.0)],
	&"thrust": [Vector3(0.8, -1.0, 0.0), Vector3(-1.8, 0.8, 0.0), Vector3(-0.6, 0.2, 0.0)],
}


## A place in the view -> anchor space.
static func at(p: Array) -> Vector3:
	var d := float(p[2])
	return Vector3((2.0 * float(p[0]) - 1.0) * TX * d, (1.0 - 2.0 * float(p[1])) * TY * d, -d)


## A row -> {grip, blade, edge, fore}. `length`: from the fist to the weapon's end (m).
static func lay(row: Dictionary, length: float) -> Dictionary:
	var grip := at(row.fist)
	var blade: Vector3
	if row.has("tip"):
		# the far crossing of the sight line through `tip` with the sphere the weapon's end can reach
		var ray := at([row.tip[0], row.tip[1], 1.0])
		var a := ray.length_squared()
		var b := ray.dot(grip)
		var disc := b * b - a * (grip.length_squared() - length * length)
		var d := (b + sqrt(maxf(disc, 0.0))) / a
		blade = ray * d - grip
	else:
		blade = row.blade
	return {grip = grip, blade = blade.normalized(), edge = row.get("edge", Vector3.ZERO), fore = (row.get("fore", FORE) as Vector3).normalized()}


static func hold(kit: StringName, item: StringName, state: StringName, length: float, side := &"") -> Dictionary:
	var rows: Dictionary = SHOOTERS.get(kit, HOLDS.get(HOLD_AS.get(item, kit), HOLDS[&"one_hand"]))
	var row: Dictionary = rows.get(state, rows.ready)
	if state == &"block" and kit == &"one_hand" and GUARDS.has(item):
		row = GUARDS[item]
	if state == &"block" and side != &"" and kit in [&"one_hand", &"dagger", &"two_hand", &"polearm"]:
		row = ((SIDE_GUARDS[&"two" if kit in [&"two_hand", &"polearm"] else &"one"]) as Dictionary).get(side, row)
	var out := lay(row, length)
	if SHOOTERS.has(kit):
		return out
	out.edge = AWAY.get(item, out.edge)
	if state == &"sprint" and item == &"falchion":
		out.edge = row.get("edge", out.edge)     # a blade: tipped as the sword is, its flat to the eye
	elif state == &"sprint" and AWAY.has(item):
		out.edge = Vector3(-0.5, 0.0, -0.9)      # carried across the body: the head's flat stays readable
	elif state == &"block" and AWAY.has(item):
		out.edge = Vector3(0.1, 0.9, -0.5)       # held across, its flat to the eye: the edge up and forward
	return out


## A swing's key by its tail ("right_wind"), for a kit; {} where the name is no swing key.
## `face`: -1 turns the other working side forward (the war hammer's heavy blows land with the beak, behind its hammer).
static func key(kit: StringName, tail: StringName, length: float, item := &"", face := 1.0) -> Dictionary:
	var two := kit in [&"two_hand", &"polearm", &"staff"]
	var row: Dictionary = (SWINGS[kit] as Dictionary).get(tail, {}) if kit in [&"staff", &"fists"] else {}
	if row.is_empty():
		row = (SWINGS.two if two else SWINGS.one).get(tail, {})
	if row.is_empty():
		return {}
	row = (ITEM_SWINGS.get(item, {}) as Dictionary).get(tail, row)
	var out := lay(row, length)
	if AWAY.has(item) and not row.has("edge"):
		# one working side: it goes first, from the coil to the end of the arc
		var t := String(tail)
		out.edge = Vector3(-1.0, -0.2, 0.0) if t.begins_with("right") else Vector3(1.0, -0.2, 0.0) if t.begins_with("left") else Vector3(-0.45, -1.0, -0.4)
		out.edge *= face
	return out


static func drawn_from(kit: StringName) -> Dictionary:
	return lay(DRAWS.back if kit in [&"two_hand", &"polearm", &"staff"] else DRAWS.hip, 1.0)


static func off(kit: StringName, state: StringName) -> Dictionary:
	var rows: Dictionary = OFF.get(kit, OFF.empty)
	var out: Dictionary = (rows.get(state, rows.ready) as Dictionary).duplicate()
	out["grip"] = at(out.fist)
	out.erase("fist")
	return out


## A shield's place: {centre: Vector3, turn: Vector3 (degrees: pitch, yaw, roll)}.
static func board(kind: StringName, state: StringName, side := &"") -> Dictionary:
	var rows: Dictionary = SHIELDS.get(kind, SHIELDS[&"heater_shield"])
	var r: Dictionary = rows.get(state, rows.ready)
	var g: Array = (SIDE_GUARDS[&"shield"] as Dictionary).get(side, []) if state == &"block" else []
	if g.is_empty():
		return {centre = at(r.centre), turn = Vector3(r.pitch, r.yaw, r.roll)}
	var c: Array = r.centre
	return {centre = at([float(c[0]) + float(g[0]), float(c[1]) + float(g[1]), c[2]]), turn = Vector3(float(r.pitch) + float(g[3]), float(r.yaw) + float(g[4]), float(r.roll) + float(g[2]))}


## The turn of a shield whose back looks at the eye.
static func board_basis(turn: Vector3) -> Basis:
	return Basis(Vector3.BACK, -deg_to_rad(turn.z)) * Basis(Vector3.UP, -deg_to_rad(turn.y)) * Basis(Vector3.RIGHT, deg_to_rad(turn.x)) \
		* Basis(Vector3.LEFT, Vector3.UP, Vector3.FORWARD)

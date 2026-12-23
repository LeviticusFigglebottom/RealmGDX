class_name WalkStyle
extends RefCounted
## How a person walks (lane prod-motion): the numbers RigAnimator.walk reads, from who they are. One place, so an old
## woman, a boy, a watchman and a smith are told apart by their going before their faces can be seen.
##   stride  the length of a step for the speed   bounce  how the body rises      arm   the swing of the arms (and trunk)
##   sway    over the standing foot               lift    how high the feet come  lean  degrees forward    head  degrees down

const AGE := {
	&"child": {stride = 0.95, bounce = 1.3, arm = 1.35, sway = 0.8, lift = 1.5, lean = 2.0, head = -2.0},
	&"youth": {stride = 1.02, bounce = 1.2, arm = 1.15, sway = 0.9, lift = 1.1, lean = 1.0, head = 0.0},
	&"adult": {stride = 1.0, bounce = 1.0, arm = 1.0, sway = 1.0, lift = 1.0, lean = 1.5, head = 0.0},
	&"elder": {stride = 0.8, bounce = 0.55, arm = 0.55, sway = 1.45, lift = 0.65, lean = 5.0, head = 3.0},
}
## By trade: factors on the numbers of the age, degrees added.
const TRADE := {
	&"guard": {stride = 1.05, bounce = 0.8, arm = 1.05, sway = 0.75, lean = -1.5},
	&"soldier": {stride = 1.05, bounce = 0.8, arm = 1.05, sway = 0.75, lean = -1.5},
	&"smith": {arm = 0.9, sway = 1.35, bounce = 0.85, lean = 2.0},
	&"farmer": {sway = 1.25, lift = 1.2, lean = 2.0},
	&"labourer": {sway = 1.25, lean = 2.5},
	&"hunter": {stride = 1.08, bounce = 0.6, lift = 1.25, arm = 0.75, lean = 2.5},
	&"merchant": {stride = 0.95, sway = 1.15, lean = -1.0},
	&"innkeeper": {stride = 0.92, sway = 1.25, bounce = 1.1},
	&"priest": {stride = 0.88, arm = 0.35, bounce = 0.6, sway = 0.8, head = 3.0},
	&"noble": {stride = 0.95, arm = 0.7, bounce = 0.7, sway = 0.85, lean = -2.5, head = -2.0},
	&"ruler": {stride = 0.92, arm = 0.65, bounce = 0.6, sway = 0.85, lean = -2.5, head = -2.0},
	&"beggar": {stride = 0.82, arm = 0.6, lift = 0.6, sway = 1.3, lean = 4.0, head = 6.0},
}
## By people, over the trade: two or three quiet signs each, never one loud one. Sailors roll, desert folk go smoothly with
## quiet arms, hill folk stride and lift their feet, riders sway. The hearthfolk are the measure and have no row.
const FOLK := {
	&"fjordfolk": {stride = 1.03, sway = 1.2, arm = 1.08, lean = -0.5},
	&"wellfolk": {stride = 0.97, bounce = 0.8, arm = 0.8, lean = -1.2, head = -0.8},
	&"fenfolk": {bounce = 0.86, arm = 0.84, lean = 1.2, head = 1.2},
	&"canopy_kin": {stride = 0.97, bounce = 1.12, lift = 1.18, arm = 1.06},
	&"forgefolk": {stride = 0.95, bounce = 0.88, sway = 1.2, lean = 1.2},
	&"imperial": {bounce = 0.84, arm = 0.86, sway = 0.84, lean = -1.6, head = -1.2},
	&"clanfolk": {stride = 1.06, lift = 1.12, arm = 1.1},
	&"hedgefolk": {stride = 0.94, bounce = 1.1, lean = 2.2, head = 1.6},
	&"steppe_riders": {stride = 0.96, bounce = 0.88, sway = 1.25, lean = -0.8},
}
## What age, trade, people, garb, mood and one's own tenth may come to together, whoever he is (lane motion). A shorter stride
## would make the feet run at the speed that is given; a child lifts its feet as high as it likes.
const BOUNDS := {"stride": [0.6, 9.0], "sway": [0.0, 1.5], "lift": [0.0, 1.4], "lean": [-2.5, 9.0]}
const ADDED := [&"lean", &"head"]


## `mood` -100 (broken) .. 100 (glad). `person` tells two of the same kind apart.
static func of(look: NpcLook, person: int, mood := 0.0) -> Dictionary:
	var age := &"adult"
	var role := &"commoner"
	var garb := &"tunic"
	if look != null:
		age = StringName(String(look.recipe.get(&"age_band", &"adult")))
		role = StringName(String(look.recipe.get(&"role", &"commoner")))
		garb = StringName(String(look.acc(&"garb", &"tunic")))
	var out: Dictionary = (AGE.get(age, AGE[&"adult"]) as Dictionary).duplicate()
	_lay(out, TRADE.get(role, {}))
	if look != null and age != &"child":
		_lay(out, FOLK.get(StringName(String(look.recipe.get(&"culture", &""))), {}))
	if garb in [&"robe", &"dress"]:
		_lay(out, {stride = 0.68, lift = 0.7, arm = 0.85})       # steps the skirt has room for
	if mood < -10.0:
		var k := clampf(-mood / 60.0, 0.0, 1.0)
		_lay(out, {stride = 1.0 - 0.1 * k, bounce = 1.0 - 0.4 * k, arm = 1.0 - 0.45 * k, lean = 3.0 * k, head = 9.0 * k})
	elif mood > 10.0:
		var k := clampf(mood / 60.0, 0.0, 1.0)
		_lay(out, {bounce = 1.0 + 0.35 * k, arm = 1.0 + 0.2 * k, lean = -1.0 * k, head = -3.0 * k})
	var i := 0
	for key: Variant in out.keys():
		var r := float(posmod(hash([person, i]), 1000)) / 999.0 - 0.5     # their own going: a tenth either way
		out[key] = float(out[key]) + r * 2.0 if StringName(str(key)) in ADDED else float(out[key]) * (1.0 + 0.2 * r)
		i += 1
	for key: String in BOUNDS:
		if key != "lift" or age != &"child":
			out[key] = clampf(float(out[key]), float(BOUNDS[key][0]), float(BOUNDS[key][1]))
	return out


static func _lay(out: Dictionary, over: Dictionary) -> void:
	for key: Variant in over.keys():
		out[key] = float(out[key]) + float(over[key]) if StringName(str(key)) in ADDED else float(out[key]) * float(over[key])

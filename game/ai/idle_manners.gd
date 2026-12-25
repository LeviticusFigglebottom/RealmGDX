class_name IdleManners
extends RefCounted
## How somebody stands when he has nothing to do: arms folded, hands on hips, a chin stroked, a purse weighed, a hand on
## an aching back. Which habits a person has comes from the calling, the age and the seed; when they come, from the
## person's own clock, so a crowd never moves together. Looks only, a pure function of its arguments, laid over the
## animator's idle by those who pose standing people (residents, settlement crowds). Arms that hold something are left alone.

const D := PI / 180.0
## Wrists in body voxels in the trunk's frame, for the left arm; the right one is mirrored. `l` / `r` name the arms used.
## [wrist, elbow's way, and (one hand) which way its back looks]. trunk and head in degrees. soft: the fingers are bent, not laid out flat.
## An arm raised to the head goes up in front, its elbow forward: lifted out to the side it leaves the shoulder (SG7).
const HABITS := {
	&"hips": {both = [Vector3(3.5, -0.3, 0.4), Vector3(1.0, -0.1, -0.5)]},
	&"hip_one": {l = [Vector3(3.5, -0.3, 0.4), Vector3(1.0, -0.1, -0.5)], trunk = Vector3(0, 0, 3.0)},
	&"folded": {r = [Vector3(1.1, 2.2, 3.1), Vector3(-1.0, -0.7, 0.2)], l = [Vector3(-0.8, 1.6, 3.7), Vector3(1.0, -0.8, 0.2)], soft = true},
	&"behind": {both = [Vector3(1.3, -1.7, -2.9), Vector3(1.0, 0.0, -0.8)], trunk = Vector3(-2.5, 0, 0), soft = true},
	&"clasped": {both = [Vector3(1.0, -1.5, 3.1), Vector3(1.0, -0.6, -0.2)], soft = true},
	&"sleeves": {r = [Vector3(0.5, 0.3, 3.3), Vector3(-0.8, -1.0, 0.0)], l = [Vector3(-0.5, 0.0, 3.8), Vector3(0.8, -1.0, 0.0)], soft = true},
	&"prayer": {both = [Vector3(0.75, 2.4, 3.6), Vector3(1.0, -0.8, 0.1)], head = Vector3(14, 0, 0)},
	&"chin": {r = [Vector3(-0.7, 4.1, 3.6), Vector3(-0.6, -1.0, 0.2)], l = [Vector3(-1.4, 1.0, 3.2), Vector3(1.0, -0.8, 0.1)], head = Vector3(6, 6, 3), soft = true},
	&"brow": {r = [Vector3(-1.9, 8.7, 3.6), Vector3(-1.0, 0.1, 0.4)], head = Vector3(-4, 0, 0)},
	&"head": {r = [Vector3(-2.7, 7.9, 1.2), Vector3(-0.35, -0.4, 1.0)], head = Vector3(8, 0, -5)},
	&"belt": {r = [Vector3(-2.1, -0.5, 2.9), Vector3(-1.0, -0.3, -0.5)], l = [Vector3(2.1, -0.5, 2.9), Vector3(1.0, -0.3, -0.5)], trunk = Vector3(-3, 0, 0), soft = true},
	&"back": {both = [Vector3(2.0, -0.4, -2.6), Vector3(1.0, 0.0, -0.9)], trunk = Vector3(-9, 0, 0), head = Vector3(-8, 0, 0)},
	&"purse": {r = [Vector3(-1.5, 1.2, 4.3), Vector3(-0.8, -1.0, -0.2)], head = Vector3(13, -9, 0), beat = 0.35, soft = true},
	&"breast": {r = [Vector3(-0.5, 2.2, 3.3), Vector3(-1.0, -0.6, 0.1), Vector3(0, 0, 1)], trunk = Vector3(-2.5, 0, 0), head = Vector3(-4, 0, 0)},
	&"beg": {r = [Vector3(-1.4, 1.7, 5.6), Vector3(-0.8, -1.0, 0.0)], l = [Vector3(1.0, 0.6, 4.4), Vector3(1.0, -0.8, 0.0)], trunk = Vector3(13, 0, 0), head = Vector3(-4, 0, 6)},
	&"rub": {both = [Vector3(0.75, 0.9, 4.0), Vector3(1.0, -0.7, 0.0)], beat = 0.3, soft = true},
	&"look": {head = Vector3(0, 34, 0), trunk = Vector3(0, 9, 0)},
	&"look_far": {r = [Vector3(-3.3, 7.4, 3.9), Vector3(-1.0, -0.4, 0.3), Vector3(-0.4, 1.0, 0.3)], flat = true, head = Vector3(-3, 22, 0), trunk = Vector3(4, 8, 0)},
	&"rock": {trunk = Vector3(-4, 0, 0), both = [Vector3(1.3, -1.7, -2.9), Vector3(1.0, 0.0, -0.8)], sway = 5.0},
	&"stretch": {both = [Vector3(2.2, 9.5, 5.6), Vector3(1.0, 0.0, 0.2)], trunk = Vector3(-8, 0, 0), head = Vector3(-14, 0, 0)},
	&"droop": {trunk = Vector3(5, 0, 2), head = Vector3(12, 0, 4)},
	&"regal": {trunk = Vector3(-4, 0, 0), head = Vector3(-5, 0, 0), l = [Vector3(1.0, 0.2, 3.3), Vector3(1.0, -0.6, 0.0)], soft = true},
}
const BY_ROLE := {
	"guard": [&"belt", &"look", &"behind", &"look_far", &"folded"],
	"priest": [&"clasped", &"prayer", &"clasped", &"breast"],
	"merchant": [&"purse", &"rub", &"belt", &"chin", &"look"],
	"noble": [&"regal", &"behind", &"breast", &"chin", &"look"],
	"ruler": [&"regal", &"regal", &"breast", &"behind"],
	"beggar": [&"beg", &"beg", &"droop", &"rub"],
	"scholar": [&"chin", &"behind", &"clasped", &"head"],
	"official": [&"behind", &"clasped", &"chin", &"look"],
	"smith": [&"hips", &"brow", &"back", &"folded"], "miner": [&"hips", &"brow", &"back"],
	"farmer": [&"hips", &"brow", &"back", &"look_far", &"stretch"], "herder": [&"look_far", &"folded", &"brow"],
	"fisher": [&"hip_one", &"look_far", &"rub"], "hunter": [&"look_far", &"folded", &"look"],
	"innkeeper": [&"hips", &"rub", &"look", &"belt"], "baker": [&"brow", &"hips", &"rub"], "bard": [&"breast", &"hip_one", &"look", &"chin"],
	"child": [&"rock", &"look", &"head", &"behind", &"stretch"], "elder": [&"back", &"clasped", &"chin", &"droop", &"look"],
	"": [&"hips", &"folded", &"look", &"behind", &"hip_one", &"head", &"clasped", &"chin", &"stretch", &"look_far"],
}
## How a people stands: `stand` the trunk's and the head's set (degrees), `ways` the habits it has before all others.
## The valley's own people are the measure and have none.
const BY_FOLK := {
	"fjordfolk": {stand = [Vector3(-2.0, 0, 0), Vector3(-1.0, 0, 0)], ways = [&"folded", &"belt", &"look_far"]},
	"wellfolk": {stand = [Vector3(-1.5, 0, 0), Vector3(-1.0, 0, 0)], ways = [&"sleeves", &"clasped", &"behind"]},
	"fenfolk": {stand = [Vector3(1.0, 0, 0), Vector3(2.0, 0, 0)], ways = [&"clasped", &"behind", &"folded"]},
	"canopy_kin": {stand = [Vector3(0.0, 0, 2.5), Vector3(-1.0, 0, -2.0)], ways = [&"hip_one", &"head", &"stretch"]},
	"forgefolk": {stand = [Vector3(2.0, 0, 0), Vector3(-2.0, 0, 0)], ways = [&"hips", &"folded", &"rub"]},
	"imperial": {stand = [Vector3(-2.5, 0, 0), Vector3(-2.0, 0, 0)], ways = [&"regal", &"behind", &"chin"]},
	"clanfolk": {stand = [Vector3(-1.0, 0, 0), Vector3(-1.0, 0, 0)], ways = [&"hips", &"belt", &"look_far"]},
	"hedgefolk": {stand = [Vector3(4.0, 0, 1.5), Vector3(-2.0, 0, 5.0)], ways = [&"rub", &"chin", &"head"]},
	"steppe_riders": {stand = [Vector3(-2.5, 0, 0), Vector3(0.0, 0, 0)], ways = [&"behind", &"look_far", &"belt"]},
}
const EASE_S := 0.75
## What a line on the panel says the speaker does (SaidGestures), written as the habits are. `things`: what comes into the
## hands for it. `stroke`, `rate`: how the right hand works, to and fro. `up`: another place for the right hand, `head_up`
## for the head, where they go every `every` seconds for `share` of the time. `tremble`: degrees.
const SAID := {
	&"whittle": {r = [Vector3(-0.9, 1.9, 4.3), Vector3(-1.0, -0.8, 0.0)], l = [Vector3(1.0, 1.3, 4.7), Vector3(1.0, -0.8, 0.0)], head = Vector3(18, -4, 0),
		things = {r = &"knife_small", l = &"carving"}, stroke = Vector3(0.25, -0.35, 0.55), rate = 3.4},
	&"drink": {r = [Vector3(-1.7, 1.3, 3.9), Vector3(-1.0, -0.8, 0.0)], up = [Vector3(-0.6, 6.4, 4.2), Vector3(-1.0, -0.5, 0.2)], head_up = Vector3(-17, 0, 0),
		every = 6.0, share = 0.36, things = {r = &"flask"}},
	&"cards": {r = [Vector3(-0.75, 1.9, 4.1), Vector3(-1.0, -0.8, 0.0)], l = [Vector3(0.95, 1.5, 4.1), Vector3(1.0, -0.8, 0.0)], head = Vector3(13, 0, 0),
		things = {l = &"cards"}, stroke = Vector3(0.0, 0.45, 0.0), rate = 8.0, soft = true},
	&"candle": {l = [Vector3(1.9, 2.0, 4.6), Vector3(1.0, -0.8, 0.0)], r = [Vector3(-1.7, 3.5, 4.8), Vector3(-1.0, -0.7, 0.0)], head = Vector3(9, 5, 0),
		things = {l = &"candle"}, soft = true},
	&"munch": {r = [Vector3(-1.7, 1.5, 3.7), Vector3(-1.0, -0.8, 0.0)], up = [Vector3(-0.7, 6.5, 3.2), Vector3(-1.0, -0.6, 0.2)], every = 3.6, share = 0.42,
		things = {r = &"morsel"}},
	&"cough": {r = [Vector3(-1.4, 2.6, 4.0), Vector3(-1.0, -0.8, 0.0)], up = [Vector3(-0.6, 6.0, 3.9), Vector3(-1.0, -0.6, 0.2)], trunk = Vector3(4, 0, 0), head_up = Vector3(12, 0, 0),
		every = 2.4, share = 0.5, first = 0.1},
	&"count": {l = [Vector3(1.0, 2.0, 4.3), Vector3(1.0, -0.8, 0.0)], r = [Vector3(-0.7, 2.5, 4.4), Vector3(-1.0, -0.8, 0.0)], head = Vector3(15, 0, 0),
		stroke = Vector3(0.4, 0.15, 0.0), rate = 4.0, soft = true},
	&"fiddle": {both = [Vector3(0.75, 0.9, 4.0), Vector3(1.0, -0.7, 0.0)], stroke = Vector3(0.15, 0.3, 0.0), rate = 6.0, head = Vector3(5, 0, 0), soft = true},
	&"pocket": {r = [Vector3(-2.5, -0.9, 2.2), Vector3(-1.0, -0.2, -0.6)], stroke = Vector3(0.0, 0.3, 0.1), rate = 7.0, soft = true},
	&"glance": {head_up = Vector3(2, 46, 0), every = 3.8, share = 0.34, first = 0.3},
	&"shudder": {r = [Vector3(1.1, 2.2, 3.1), Vector3(-1.0, -0.7, 0.2)], l = [Vector3(-0.8, 1.6, 3.7), Vector3(1.0, -0.8, 0.2)], trunk = Vector3(7, 0, 0),
		head = Vector3(8, 0, 0), tremble = 0.9, soft = true},
	&"hair": {r = [Vector3(-2.7, 7.6, 1.3), Vector3(-0.35, -0.5, 1.0)], head = Vector3(5, 6, -7), stroke = Vector3(0.0, 0.2, -0.4), rate = 3.0},
	&"wrist": {r = [Vector3(0.5, 1.4, 4.0), Vector3(-1.0, -0.8, 0.0)], l = [Vector3(1.4, 0.9, 4.2), Vector3(1.0, -0.8, 0.0)], head = Vector3(15, -4, 0), soft = true},
	&"sniff": {head = Vector3(-11, 0, 0), head_up = Vector3(-3, 20, 0), every = 2.6, share = 0.45},
	&"spit": {head_up = Vector3(20, -38, 0), every = 9.0, share = 0.13, first = 0.4},
	&"peer": {trunk = Vector3(11, 0, 0), head = Vector3(9, 0, 0), head_up = Vector3(3, 14, 4), every = 3.0, share = 0.4},
	&"coins": {both = [Vector3(0.7, 0.6, 3.9), Vector3(1.0, -0.7, 0.0)], stroke = Vector3(0.3, 0.25, 0.0), rate = 5.0, head = Vector3(20, 0, 0), soft = true},
	&"dice": {r = [Vector3(-1.4, 2.4, 4.4), Vector3(-1.0, -0.7, 0.0)], things = {r = &"tankard"}, stroke = Vector3(0.1, 0.45, 0.1), rate = 13.0},
	&"hilt": {l = [Vector3(2.4, -0.9, 2.2), Vector3(1.0, -0.2, -0.6)], head = Vector3(-3, 0, 0), soft = true},
	&"sip": {r = [Vector3(-1.7, 1.3, 4.1), Vector3(-1.0, -0.8, 0.0)], up = [Vector3(-0.9, 5.4, 4.4), Vector3(-1.0, -0.5, 0.2)], head_up = Vector3(-14, 0, 0),
		every = 6.0, share = 0.34, things = {r = &"tankard"}},
	&"still": {},
}


## `t` the person's own seconds; `right`, `left`: that hand is free. Changes `p` in place. `rig`: whose body it is; while a
## line of his says what he does, he does that and nothing of his own.
static func apply(p: Dictionary, look: NpcLook, t: float, right := true, left := true, rig: VoxelRig = null) -> Dictionary:
	if look == null or p.has(&"rest_r") or float((p.get(&"plant", Vector3.ZERO) as Vector3).x) < 0.5:
		return p                                # he walks, sits or fights
	if rig != null:
		var said := rig.said_now()
		if not said.is_empty():
			_said(p, look, rig, said[0], said[1])
			return p
	var sd := absi(look.seed)
	var age := String(look.recipe.get(&"age_band", "adult"))
	var role := String(look.recipe.get(&"role", ""))
	var list: Array = BY_ROLE.get(age if age == "child" or (age == "elder" and not role in ["ruler", "priest", "guard", "beggar"]) else role, BY_ROLE[""])
	var beat := 6.0 + FigureFaces.roll(sd, 801) * 4.0
	var at := t + FigureFaces.roll(sd, 802) * 40.0
	var turn := int(at / beat)
	var u := at - turn * beat
	# weight goes from one leg to the other, always
	var lean := sin(at * 0.31) * 1.6
	_plus(p, &"torso", Vector3(0, 0, lean))
	_plus(p, &"head", Vector3(0, 0, -lean * 0.7))
	var folk: Dictionary = BY_FOLK.get(String(look.recipe.get(&"culture", "")), {}) if age != "child" else {}
	if not folk.is_empty():
		_plus(p, &"torso", (folk.stand as Array)[0])
		_plus(p, &"head", (folk.stand as Array)[1])
	if rig != null and Trouble.any() and rig.is_inside_tree():
		var bad := Trouble.near(rig.global_position)
		if not bad.is_empty():               # he stands and looks that way
			var to := rig.global_transform.affine_inverse() * (bad.at as Vector3)
			var yaw := clampf(rad_to_deg(atan2(to.x, to.z)), -68.0, 68.0)
			_plus(p, &"torso", Vector3(0, yaw * 0.3, 0))
			_plus(p, &"head", Vector3(clampf(8.0 - Vector2(to.x, to.z).length(), 0.0, 8.0) * 1.6 if bad.kind == Trouble.CORPSE else 0.0, yaw * 0.7, 0))
			return p
	var pick := FigureFaces.roll(sd + turn * 7919, 803)
	if pick < (0.12 if role in ["beggar", "ruler", "priest"] else 0.34):
		return p
	# a habit is a person's own: of the calling's, three or so
	var mine := list.size() if list.size() <= 3 else 3
	var h: Dictionary = HABITS[list[(int(pick * 97.0) % mine + sd) % list.size()]]
	if not folk.is_empty() and FigureFaces.roll(sd + turn * 6151, 804) < (0.6 if list == BY_ROLE[""] else 0.35):
		h = HABITS[(folk.ways as Array)[int(FigureFaces.roll(sd + turn * 4099, 805) * 2.999)]]
	var w := smoothstep(0.0, EASE_S, u) * (1.0 - smoothstep(beat - EASE_S, beat, u))
	lay(p, h, look, u, w, right, left, 1.0 if turn % 2 == 0 or not h.has("l") else 0.8)
	return p


## One habit over a pose, `u` seconds into it, by the share `w`.
static func lay(p: Dictionary, h: Dictionary, look: NpcLook, u := 0.0, w := 1.0, right := true, left := true, nod := 1.0) -> void:
	_plus(p, &"torso", (h.get("trunk", Vector3.ZERO) as Vector3) * w)
	_plus(p, &"head", (h.get("head", Vector3.ZERO) as Vector3) * w * nod)
	if h.get("soft", false) and w > 0.5:
		p[&"soft_hands"] = Vector3.ONE            # fingers bent round the other arm, a belt, a chin (VoxelRig._hands_step)
	if h.has("sway"):
		_plus(p, &"torso", Vector3(0, float(h.sway) * sin(u * 2.4), 0) * w)
	var belly := 0.9 if bool(look.dim(&"belly", false)) else 0.0
	for side: int in [-1, 1]:
		if not (right if side < 0 else left):
			continue
		var key := "r" if side < 0 else "l"
		var e: Array = h.get(key, h.get("both", []))
		if e.is_empty():
			continue
		var wr: Vector3 = e[0]
		var pole: Vector3 = e[1]
		if h.has("both") and side < 0:
			wr.x = -wr.x
			pole.x = -pole.x
		if wr.z > 2.0:
			wr.z += belly
		wr.y += float(h.get("beat", 0.0)) * sin(u * 5.0 + (0.0 if side < 0 else PI))
		_arm(p, side, wr, pole, w, e[2] if e.size() > 2 else Vector3.ZERO)


## A gesture row (Greetings, Assembly: written as the habits are, with `then`: where the hands go in the `second` half) over
## any pose by the share `w`, `u` seconds in: trunk, head and the free hands.
static func hands(p: Dictionary, h: Dictionary, look: NpcLook, u: float, w: float, right := true, left := true, second := 0.0, rig: VoxelRig = null) -> void:
	if h.is_empty() or w <= 0.0:
		return
	_plus(p, &"torso", (h.get("trunk", Vector3.ZERO) as Vector3) * w)
	_plus(p, &"head", (h.get("head", Vector3.ZERO) as Vector3) * w)
	if w > 0.5:
		if h.get("flat", false):
			p.erase(&"soft_hands")
		elif h.get("soft", false):
			p[&"soft_hands"] = Vector3.ONE
	var belly := 0.9 if look != null and bool(look.dim(&"belly", false)) else 0.0
	for side: int in [-1, 1]:
		var k := "r" if side < 0 else "l"
		var e: Array = h.get(k, h.get("both", []))
		if e.is_empty() or not (right if side < 0 else left):
			continue
		var wr: Vector3 = e[0]
		var pole: Vector3 = e[1]
		var then: Array = (h.get("then", {}) as Dictionary).get(k, [])
		if not then.is_empty():
			wr = wr.lerp(then[0], second)
			pole = pole.lerp(then[1], second)
		if h.has("both") and side < 0:
			wr.x = -wr.x
			pole.x = -pole.x
		if side < 0 or not h.has("r"):
			wr += (h.get("stroke", Vector3.ZERO) as Vector3) * sin(u * float(h.get("rate", 0.0)))
		if e.size() > 3:                       # laid on the body: a hand's thickness off the cloth, whoever wears it
			wr.z = lerpf(float(e[3]) + (rig.figure.sculpt.front_at(wr.y) if rig != null and rig.figure != null and rig.figure.sculpt != null else 2.5 + belly), wr.z, second if not then.is_empty() else 0.0)
		elif wr.z > 2.0 and wr.y < 5.0:
			wr.z += belly
		var turn: Vector3 = e[2] if e.size() > 2 else Vector3.ZERO
		if h.has("both") and side < 0:
			turn.x = -turn.x
		_arm(p, side, wr, pole, w, turn)
		var rest: StringName = &"rest_r" if side < 0 else &"rest_l"
		if p.has(rest):
			p[rest] = (p[rest] as Vector3) * (1.0 - w)


## Only what his line or a sentence about him says he does, over a pose of its own (an inn regular on his bench).
static func gesture(p: Dictionary, look: NpcLook, rig: VoxelRig) -> void:
	var said := rig.said_now()
	if not said.is_empty():
		_said(p, look, rig, said[0], said[1])


## The gesture on the panel, `u` seconds in.
static func _said(p: Dictionary, look: NpcLook, rig: VoxelRig, habit: StringName, u: float) -> void:
	var h: Dictionary = SAID.get(habit, {})
	rig.take_out(h.get("things", {}) as Dictionary)
	var w := smoothstep(0.0, EASE_S, u)
	var up := 0.0
	if h.has("every"):
		var every := float(h.every)
		var share := float(h.share)
		var at := fposmod(u - float(h.get("first", 1.0)), every) / every if u > float(h.get("first", 1.0)) else 1.0
		up = smoothstep(0.0, share * 0.3, at) * (1.0 - smoothstep(share * 0.7, share, at))
	_plus(p, &"torso", (h.get("trunk", Vector3.ZERO) as Vector3) * w + Vector3(0, 0, float(h.get("tremble", 0.0)) * sin(u * 41.0) * w))
	_plus(p, &"head", ((h.get("head", Vector3.ZERO) as Vector3) + (h.get("head_up", Vector3.ZERO) as Vector3) * up) * w)
	if h.get("soft", false) and w > 0.5:
		p[&"soft_hands"] = Vector3.ONE
	var belly := 0.9 if look != null and bool(look.dim(&"belly", false)) else 0.0
	for side: int in [-1, 1]:
		var e: Array = h.get("r" if side < 0 else "l", h.get("both", []))
		if e.is_empty() or not rig.hand_free(&"weapon_r" if side < 0 else &"weapon_l"):
			continue
		var wr: Vector3 = e[0]
		var pole: Vector3 = e[1]
		if h.has("both") and side < 0:
			wr.x = -wr.x
			pole.x = -pole.x
		if side < 0:
			if h.has("up"):
				wr = wr.lerp((h.up as Array)[0], up)
				pole = pole.lerp((h.up as Array)[1], up)
			wr += (h.get("stroke", Vector3.ZERO) as Vector3) * sin(u * float(h.get("rate", 0.0)))
		if wr.z > 2.0:
			wr.z += belly * (1.0 - up)
		var turn: Vector3 = e[2] if e.size() > 2 else Vector3.ZERO
		if h.has("both") and side < 0:
			turn.x = -turn.x
		_arm(p, side, wr, pole, w, turn)
		var rest: StringName = &"rest_r" if side < 0 else &"rest_l"
		if p.has(rest):
			p[rest] = (p[rest] as Vector3) * (1.0 - w)         # it leaves the board or the knee for this


static func _plus(p: Dictionary, bone: StringName, deg: Vector3) -> void:
	p[bone] = (p.get(bone, Vector3.ZERO) as Vector3) + deg * D


## One arm part of the way (w) from where the pose has it to a wrist's place. The hand goes there on a way of its own, in
## front of the body: joints turned straight from one pose into the other would swing it out to the side. `out`: which way
## the back of the hand looks.
## The solved arms are kept: a crowd asks for the same few dozen again and again.
static var _solved := {}


static func _arm(p: Dictionary, side: int, wrist: Vector3, pole: Vector3, w: float, out := Vector3.ZERO) -> void:
	if w <= 0.0:
		return
	var back := Vector3(side, 0.0, 0.2) if out == Vector3.ZERO else out
	var a: Dictionary
	var share := 1.0
	if w < 1.0:
		var k := "_r" if side < 0 else "_l"
		var sh := Vector3(RigPoseKit.SHOULDER.x * float(side), RigPoseKit.SHOULDER.y, RigPoseKit.SHOULDER.z)
		var up := Basis.from_euler(p.get(StringName("upper_arm" + k), Vector3.ZERO))
		var low := up * Basis.from_euler(p.get(StringName("lower_arm" + k), Vector3.ZERO))
		var elbow := sh - up.y * RigPoseKit.UPPER
		var was := elbow - low.y * RigPoseKit.LOWER
		var bend := elbow - (sh + was) * 0.5
		var pole0 := bend.normalized() if bend.length() > 0.6 else Vector3(0.3 * float(side), -0.3, -0.9)
		var at := was.lerp(wrist, w)
		at.z += sin(PI * w) * clampf((wrist.y - was.y) * 0.22, 0.0, 2.2)
		a = RigPoseKit.arm(side, {wrist = RigPoseKit.to_board(at), out = (low.x * float(side)).lerp(back.normalized(), w), pole = pole0.lerp(pole.normalized(), w)}, 0.5)
		share = smoothstep(0.0, 0.3, w)
	else:
		var at := wrist.snapped(Vector3.ONE * 0.02)              # a millimetre and a quarter
		var key := [side, at, pole, back]
		a = _solved.get(key, {})
		if a.is_empty():
			a = RigPoseKit.arm(side, {wrist = RigPoseKit.to_board(at), out = back, pole = pole}, 0.5)
			if _solved.size() > 4000:
				_solved.clear()
			_solved[key] = a
	# An arm lifted over the shoulder: the sleeve's ball lies under the joint while the arm hangs, and would swing out over
	# it, a hand's breadth off the body. The shoulder comes in and down by as much, so the ball stays where it was.
	if wrist.y > 8.0:
		var ball := Vector3(-0.6 * float(side), -1.1, -0.2)
		var up_b := Basis.from_euler((a[StringName("upper_arm" + ("_r" if side < 0 else "_l"))] as Vector3) * D)
		var sk := StringName("shoulder" + ("_r" if side < 0 else "_l"))
		p[sk] = (p.get(sk, Vector3.ZERO) as Vector3) + (ball - up_b * ball) / 16.0 * w
	for b: StringName in a:
		var n := String(b)
		if n.begins_with("upper_arm") or n.begins_with("lower_arm") or n.begins_with("hand"):
			var from := Quaternion(Basis.from_euler(p.get(b, Vector3.ZERO)))
			var to := Quaternion(Basis.from_euler((a[b] as Vector3) * D))
			p[b] = Basis(from.slerp(to, share)).get_euler()

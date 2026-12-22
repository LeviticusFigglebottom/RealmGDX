class_name IdleManners
extends RefCounted
## How somebody stands when he has nothing to do: arms folded, hands on hips, a chin stroked, a purse weighed, a hand on
## an aching back. Which habits a person has comes from the calling, the age and the seed; when they come, from the
## person's own clock, so a crowd never moves together. Looks only, a pure function of its arguments, laid over the
## animator's idle by those who pose standing people (residents, settlement crowds). Arms that hold something are left alone.

const D := PI / 180.0
## Wrists in body voxels in the trunk's frame, for the left arm; the right one is mirrored. `l` / `r` name the arms used.
## [wrist, elbow's way]. trunk and head in degrees. soft: the fingers are bent, not laid out flat.
const HABITS := {
	&"hips": {both = [Vector3(3.5, -0.3, 0.4), Vector3(1.0, -0.1, -0.5)]},
	&"hip_one": {l = [Vector3(3.5, -0.3, 0.4), Vector3(1.0, -0.1, -0.5)], trunk = Vector3(0, 0, 3.0)},
	&"folded": {r = [Vector3(1.1, 2.2, 3.1), Vector3(-1.0, -0.7, 0.2)], l = [Vector3(-0.8, 1.6, 3.7), Vector3(1.0, -0.8, 0.2)], soft = true},
	&"behind": {both = [Vector3(1.3, -1.7, -2.9), Vector3(1.0, 0.0, -0.8)], trunk = Vector3(-2.5, 0, 0), soft = true},
	&"clasped": {both = [Vector3(1.0, -1.5, 3.1), Vector3(1.0, -0.6, -0.2)], soft = true},
	&"prayer": {both = [Vector3(0.75, 2.4, 3.6), Vector3(1.0, -0.8, 0.1)], head = Vector3(14, 0, 0)},
	&"chin": {r = [Vector3(-0.7, 4.1, 3.6), Vector3(-0.6, -1.0, 0.2)], l = [Vector3(-1.4, 1.0, 3.2), Vector3(1.0, -0.8, 0.1)], head = Vector3(6, 6, 3), soft = true},
	&"brow": {r = [Vector3(-1.9, 8.7, 3.6), Vector3(-1.0, 0.1, 0.4)], head = Vector3(-4, 0, 0)},
	&"head": {r = [Vector3(-2.9, 8.4, 0.9), Vector3(-1.0, 0.6, 0.1)], head = Vector3(8, 0, -5)},
	&"belt": {r = [Vector3(-2.1, -0.5, 2.9), Vector3(-1.0, -0.3, -0.5)], l = [Vector3(2.1, -0.5, 2.9), Vector3(1.0, -0.3, -0.5)], trunk = Vector3(-3, 0, 0), soft = true},
	&"back": {both = [Vector3(2.0, -0.4, -2.6), Vector3(1.0, 0.0, -0.9)], trunk = Vector3(-9, 0, 0), head = Vector3(-8, 0, 0)},
	&"purse": {r = [Vector3(-1.5, 1.2, 4.3), Vector3(-0.8, -1.0, -0.2)], head = Vector3(13, -9, 0), beat = 0.35, soft = true},
	&"breast": {r = [Vector3(0.7, 2.7, 3.2), Vector3(-1.0, -0.6, 0.1)], trunk = Vector3(-2.5, 0, 0), head = Vector3(-4, 0, 0)},
	&"beg": {r = [Vector3(-1.4, 1.7, 5.6), Vector3(-0.8, -1.0, 0.0)], l = [Vector3(1.0, 0.6, 4.4), Vector3(1.0, -0.8, 0.0)], trunk = Vector3(13, 0, 0), head = Vector3(-4, 0, 6)},
	&"rub": {both = [Vector3(0.75, 0.9, 4.0), Vector3(1.0, -0.7, 0.0)], beat = 0.3, soft = true},
	&"look": {head = Vector3(0, 34, 0), trunk = Vector3(0, 9, 0)},
	&"look_far": {r = [Vector3(-1.8, 8.8, 3.8), Vector3(-1.0, 0.1, 0.5)], head = Vector3(-3, 22, 0), trunk = Vector3(4, 8, 0)},
	&"rock": {trunk = Vector3(-4, 0, 0), both = [Vector3(1.3, -1.7, -2.9), Vector3(1.0, 0.0, -0.8)], sway = 5.0},
	&"stretch": {both = [Vector3(3.9, 9.0, 0.2), Vector3(1.0, 0.4, -0.4)], trunk = Vector3(-8, 0, 0), head = Vector3(-14, 0, 0)},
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
const EASE_S := 0.75


## `t` the person's own seconds; `right`, `left`: that hand is free. Changes `p` in place.
static func apply(p: Dictionary, look: NpcLook, t: float, right := true, left := true) -> Dictionary:
	if look == null or float((p.get(&"plant", Vector3.ZERO) as Vector3).x) < 0.5:
		return p                                # he walks, sits or fights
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
	var pick := FigureFaces.roll(sd + turn * 7919, 803)
	if pick < (0.12 if role in ["beggar", "ruler", "priest"] else 0.34):
		return p
	# a habit is a person's own: of the calling's, three or so
	var mine := list.size() if list.size() <= 3 else 3
	var h: Dictionary = HABITS[list[(int(pick * 97.0) % mine + sd) % list.size()]]
	var w := smoothstep(0.0, EASE_S, u) * (1.0 - smoothstep(beat - EASE_S, beat, u))
	_plus(p, &"torso", (h.get("trunk", Vector3.ZERO) as Vector3) * w)
	_plus(p, &"head", (h.get("head", Vector3.ZERO) as Vector3) * w * (1.0 if turn % 2 == 0 or not h.has("l") else 0.8))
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
		_arm(p, side, wr, pole, w)
	return p


static func _plus(p: Dictionary, bone: StringName, deg: Vector3) -> void:
	p[bone] = (p.get(bone, Vector3.ZERO) as Vector3) + deg * D


## One arm part of the way from where the pose has it to a wrist's place.
## The solved arms are kept: a crowd asks for the same few dozen again and again.
static var _solved := {}


static func _arm(p: Dictionary, side: int, wrist: Vector3, pole: Vector3, w: float) -> void:
	var at := wrist.snapped(Vector3.ONE * 0.02)              # a millimetre and a quarter
	var key := [side, at, pole]
	var a: Dictionary = _solved.get(key, {})
	if a.is_empty():
		a = RigPoseKit.arm(side, {wrist = RigPoseKit.to_board(at), out = Vector3(side, 0.0, 0.2), pole = pole}, 0.5)
		if _solved.size() > 4000:
			_solved.clear()
		_solved[key] = a
	for b: StringName in a:
		var n := String(b)
		if n.begins_with("upper_arm") or n.begins_with("lower_arm") or n.begins_with("hand"):
			var from := Quaternion(Basis.from_euler(p.get(b, Vector3.ZERO)))
			var to := Quaternion(Basis.from_euler((a[b] as Vector3) * D))
			p[b] = Basis(from.slerp(to, w)).get_euler()

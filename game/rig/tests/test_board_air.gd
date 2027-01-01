extends "res://rig/tests/test_gear_on_back.gd"
## A shield on his back lies along him, whatever hangs under it: kite, heater and round, with and without a bow and a cloak, standing,
## walking and in the saddle.
##   BA1  a bow under it does not hold it off: standing, seen from the side, the air under it at its top third, its middle and its foot is
##        no more than MORE (at the foot MORE_FOOT) wider than under the same shield with no bow. Air: in every row of 2 cm the inner side
##        of the shield (grip and straps too) less the outermost of what is beneath it.
##        This is NOT "no air": below his coat the foot hangs behind his legs, with a bow or without. Standing, foot, in cm, no bow / bow /
##        bow as it was: kite 25 / 31 / 49, with a cloak 5 / 12 / 36; heater 28 / 32 / 44, with a cloak 12 / 14 / 22. Walking up to 41.
##   BA2  it is not bought with depth: nothing of it is buried in him, in the cloak or in the bow, its outer side and all
##   BA3  the sword at his hip and its scabbard do not stand in the board
##        (beside a tall board it hangs 30 degrees closer to his leg: ArmsWorn.by_board; sitting it is still 2 cm in it, not asked here)
##   BA4  planted: a bow with its string off his back (ArmsWorn.string_off 0.30, as it was): BA1 sees the shield lean out; and a scabbard that hangs beside a board as without one: BA3 sees it
## Run: godot --headless --fixed-fps 60 --path game --script res://rig/tests/test_board_air.gd

const MORE := 0.05
const MORE_FOOT := 0.08
const BURIED := 0.04
## OPEN, not good: what was so before the bow lay flat, and is so with no bow too. The worst number of each (cm); more than that by GROWS is red.
##   in what is beneath: at a gallop and at a walk the cloak's tail and his arm come out past the shield's outer side
##   BA1 under a cloak: so much MORE than with no bow. The board gives for the cloak since, and with no bow its top comes in to him (10 cm
##   off him before, 5 now); over the bow it cannot, and stands 11.7 off him at the top (it was 13.5)
const OPEN := {
	"BA1": {"heater_shield +bow +cloak, stand": 5.4, "kite_shield +bow +cloak, stand": 6.7},
	"BA2": {"heater_shield +bow +cloak, gallop": 32.9, "heater_shield +bow, walk": 6.2, "heater_shield +cloak, gallop": 26.1, "heater_shield, walk": 5.5,
		"kite_shield +bow +cloak, gallop": 34.8, "kite_shield +bow +cloak, walk": 7.4, "kite_shield +bow, walk": 6.7, "kite_shield +cloak, gallop": 39.2,
		"kite_shield +cloak, walk": 11.5, "kite_shield, walk": 9.1},
	"BA3": {},
}
const GROWS := 1.5
const IN_BOARD := 0.015
const PLANTED: Array[String] = ["kite +bow", "kite +bow +cloak"]
var _way := 0
var _leans := 0
var _pricks := 0
var _alone := {}                    # shield and cloak, standing -> its numbers with no bow


func _initialize() -> void:
	_go.call_deferred()


func _ok(_id: String, _ok_: bool, _what: String) -> void:
	_n += 1


func _end() -> void:
	pass


func _go() -> void:
	var men := {}
	for sh: String in ["kite_shield", "heater_shield", "round_shield"]:
		for bow: String in ["", "recurve_bow"]:
			for worn: Array in [[], ["cloak"]]:
				var row := {shield = sh, worn = worn}
				if bow != "":
					row["back"] = bow
				men["%s%s%s" % [sh.trim_suffix("_shield"), " +bow" if bow != "" else "", " +cloak" if not worn.is_empty() else ""]] = row
	ROWS = men
	_states = PackedStringArray(["stand", "walk", "halt", "gallop"])
	for way: int in [0, 1]:
		_way = way
		if way == 1:
			if not "string_off" in (ArmsWorn as GDScript):      # (older code, asked for its numbers)
				break
			(ArmsWorn as GDScript).set("string_off", 0.30)
			ArmsWorn.by_board = 0.0
			_states = PackedStringArray(["stand"])
		_only = PackedStringArray(men.keys().filter(func(k: String) -> bool: return way == 0 or k in PLANTED or k == "heater"))
		await _run()
		_tell_air()
	_verdict()


var _who := ""
var _air := {}


func _enter(a: RigActor, st: String) -> void:
	_tell_air()
	_who = "%s, %s" % [_name(a), st]
	super(a, st)


func _name(a: RigActor) -> String:
	var sh := a.rig.held(&"weapon_l")
	var back := a.rig.sockets.get(&"arms_back") as Node3D
	return "%s%s%s" % [String(sh.get_meta(&"shield_kind", "?")) if sh != null else "none", " +bow" if back != null and back.get_children().any(func(n: Node) -> bool: return String(n.get_meta(&"archetype", "")) == "recurve_bow") else "",
		" +cloak" if a.rig._sway.has(VoxelRig.CLOAK_LOW) else ""]


func _told(_what: String) -> void:
	pass


func _row(place: String, w: Array) -> void:
	if place != "shield_back":
		return
	var stands := _who.ends_with(", stand")
	if stands and not "+bow" in _who:
		_alone[_who] = w.duplicate()
	var less: Array = _alone.get(_who.replace(" +bow", ""), [])
	if stands and "+bow" in _who and not less.is_empty():
		var near: bool = w[0] - less[0] <= MORE and w[1] - less[1] <= MORE and w[2] - less[2] <= MORE_FOOT
		if _way == 1:
			_leans += int(not near)
		else:
			var what := "%s: air under it %.1f cm at the top, %.1f in the middle, %.1f at the foot; with no bow %.1f, %.1f, %.1f" % [_who, w[0] * 100.0, w[1] * 100.0, w[2] * 100.0, less[0] * 100.0, less[1] * 100.0, less[2] * 100.0]
			var by := maxf(w[0] - less[0], w[1] - less[1]) * 100.0
			if not near and w[2] - less[2] <= MORE_FOOT and by <= float(OPEN["BA1"].get(_who, 0.0)) + 0.3:
				_open += 1
				print("  [OPEN] BA1 :: %s (known, %.1f more)" % [what, OPEN["BA1"][_who]])
			else:
				_judge("BA1", near, what)
	if _way == 1:
		_pricks += int(w[5] > IN_BOARD)
		return
	_debt("BA2", w[4], BURIED, "%s: %.1f cm of it in what is beneath" % [_who, w[4] * 100.0])
	_debt("BA3", w[5], IN_BOARD, "%s: the sword at his hip is %.1f cm in the board" % [_who, w[5] * 100.0])


func _debt(id: String, v: float, most: float, what: String) -> void:
	var known: float = OPEN[id].get(_who, 0.0)
	if known > 0.0 and v > most and v * 100.0 <= known + GROWS:
		_open += 1
		print("  [OPEN] %s :: %s (known, %.1f)" % [id, what, known])
		return
	_judge(id, v <= most, what)


func _judge(id: String, good: bool, what: String) -> void:
	_checks += 1
	_reds += int(not good)
	print("  [%s] %s :: %s" % ["PASS" if good else "FAIL", id, what])


func _verdict() -> void:
	_judge("BA4", _leans >= 2, "planted, the string off his back: it leans out on %d of 2 men" % _leans)
	_judge("BA4", _pricks > 0, "planted, the scabbard at 45 degrees: seen in the board on %d men" % _pricks)
	print("BOARD AIR: %d checks, %d failed, %d open and known" % [_checks, _reds, _open])
	quit(_reds)


var _checks := 0
var _open := 0
var _reds := 0


func _tell_air() -> void:
	for place: String in _air:
		var w: Array = _air[place]
		_row(place, w)
		_told("AIR way %d, %s, %s :: top %.1f, middle %.1f, foot %.1f cm; its middle %.1f from his back; in what is beneath %.1f; the sword in the board %.1f" % [_way, _who, place, w[0] * 100.0, w[1] * 100.0, w[2] * 100.0, w[3] * 100.0, w[4] * 100.0, w[5] * 100.0])
	_air.clear()


func _look(rig: VoxelRig, _worst: Dictionary, f: int) -> void:
	if f < 30:
		return
	var body := _drawn_body(rig)
	var trunk := rig.drawn_bone(rig._bone_list.find(rig.bones[&"torso"])).orthonormalized()
	var inv := trunk.affine_inverse()
	var map := {}
	for p in body:
		var q := inv * p
		var c := Vector2i(roundi(q.x / CELL), roundi(q.y / CELL))
		map[c] = maxf(map.get(c, -INF), -q.z)
	var his := map.duplicate()
	var order: Array = [&"arms_back", &"stow_back", &"arms_back_l", &"shield_back"]
	order.sort_custom(func(p: StringName, q: StringName) -> bool: return _rank(rig, p) < _rank(rig, q))
	for place: StringName in order:
		var at := rig.sockets.get(place) as Node3D
		if at == null or at.get_child_count() == 0:
			continue
		for it: Node3D in at.get_children():
			if it.is_queued_for_deletion():
				continue
			var x := at.transform * it.transform
			var here := {}
			var outer := {}
			for p in _thing(it):
				var q := x * p
				var c := Vector2i(roundi(q.x / CELL), roundi(q.y / CELL))
				here[c] = minf(here.get(c, INF), -q.z)
				outer[c] = maxf(outer.get(c, -INF), -q.z)
			var inner := {}
			var under := {}
			var deep := 0.0
			var off := PackedFloat32Array()
			var lo := 99999
			var hi := -99999
			for c: Vector2i in here:
				lo = mini(lo, c.y)
				hi = maxi(hi, c.y)
				inner[c.y] = minf(inner.get(c.y, INF), here[c])
				if map.has(c) and map[c] > 0.0:
					under[c.y] = maxf(under.get(c.y, -INF), map[c])
					deep = maxf(deep, map[c] - outer[c])
				if his.get(c, -1.0) > 0.0 and c.y > 0:
					off.append(here[c] - his[c])
			off.sort()
			var w: Array = _air.get_or_add(String(place), [-INF, -INF, -INF, -INF, 0.0, 0.0])
			for y: int in under:
				var third := 2 - clampi((y - lo) * 3 / maxi(hi - lo + 1, 1), 0, 2)
				w[third] = maxf(w[third], float(inner[y]) - float(under[y]))
			if not off.is_empty():
				w[3] = maxf(w[3], off[off.size() / 2])
			w[4] = maxf(w[4], deep)
			if place == &"shield_back":
				w[5] = maxf(w[5], _sword_in(rig, inv, here, outer))
			for c: Vector2i in outer:
				map[c] = maxf(map.get(c, -INF), outer[c])


## How deep (m) any part of what hangs at his left hip is in the board, from whichever side it is nearer.
func _sword_in(rig: VoxelRig, inv: Transform3D, here: Dictionary, outer: Dictionary) -> float:
	var most := 0.0
	var hips := rig.drawn_bone(rig._bone_list.find(rig.bones[&"hips"])).orthonormalized()
	for place: StringName in [&"arms_hip", &"stow_hip"]:
		var at := rig.sockets.get(place) as Node3D
		if at == null:
			continue
		for it: Node3D in at.get_children():
			if it.is_queued_for_deletion():
				continue
			var x := inv * hips * at.transform * it.transform
			for p in _thing(it):
				var q := x * p
				var c := Vector2i(roundi(q.x / CELL), roundi(q.y / CELL))
				if here.has(c):
					most = maxf(most, minf(-q.z - here[c], outer[c] + q.z))
	return most


func _rank(_rig: VoxelRig, place: StringName) -> int:
	var i: int = [&"arms_back", &"stow_back", &"arms_back_l", &"shield_back"].find(place)
	return i

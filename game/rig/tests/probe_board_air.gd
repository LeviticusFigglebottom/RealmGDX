extends "res://rig/tests/test_gear_on_back.gd"
## The air between a shield on his back and what lies under it, as one sees it from the side: in every row of 2 cm the inner side of the
## shield (grip and straps too) less the outermost of what is beneath. Top third, middle, foot; and how deep it is in what is beneath.
## Every shield with and without a bow and a cloak; by every way the bow can lie (ArmsWorn.bow_way, where there is one).
## Numbers, no verdict (FAIL lines). Run: godot --headless --fixed-fps 60 --path game --script res://rig/tests/probe_board_air.gd

var _way := 0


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
	var gd := ArmsWorn as GDScript
	var can := "bow_way" in gd
	for way: int in ([0, 1, 2] if can else [0]):
		_way = way
		if can:
			gd.set("bow_way", way)
		_only = PackedStringArray(men.keys().filter(func(k: String) -> bool: return way == 0 or "+bow" in k))
		await _run()
	quit(1)


var _who := ""
var _air := {}


func _enter(a: RigActor, st: String) -> void:
	_tell_air()
	_who = "%s, %s" % [_name(a), st]
	super(a, st)


func _get_off(a: RigActor) -> void:
	super(a)


func _name(a: RigActor) -> String:
	var sh := a.rig.held(&"weapon_l")
	var back := a.rig.sockets.get(&"arms_back") as Node3D
	var over := ArmsWorn.on_his_back(a.rig)
	return "%s%s%s" % [String(sh.get_meta(&"shield_kind", "?")) if sh != null else "none", " +bow" if back != null and back.get_children().any(func(n: Node) -> bool: return String(n.get_meta(&"archetype", "")) == "recurve_bow") else "",
		" +cloak" if a.rig._sway.has(VoxelRig.CLOAK_LOW) else ""]


func _tell_air() -> void:
	for place: String in _air:
		var w: Array = _air[place]
		print("  [FAIL] AIR way %d, %s, %s :: top %.1f, middle %.1f, foot %.1f cm; its middle %.1f from his back; in what is beneath %.1f" % [_way, _who, place, w[0] * 100.0, w[1] * 100.0, w[2] * 100.0, w[3] * 100.0, w[4] * 100.0])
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
					deep = maxf(deep, map[c] - here[c])
				if his.get(c, -1.0) > 0.0 and c.y > 0:
					off.append(here[c] - his[c])
			off.sort()
			var w: Array = _air.get_or_add(String(place), [-INF, -INF, -INF, -INF, 0.0])
			for y: int in under:
				var third := 2 - clampi((y - lo) * 3 / maxi(hi - lo + 1, 1), 0, 2)
				w[third] = maxf(w[third], float(inner[y]) - float(under[y]))
			if not off.is_empty():
				w[3] = maxf(w[3], off[off.size() / 2])
			w[4] = maxf(w[4], deep)
			for c: Vector2i in outer:
				map[c] = maxf(map.get(c, -INF), outer[c])


func _rank(rig: VoxelRig, place: StringName) -> int:
	var i: int = [&"arms_back", &"stow_back", &"arms_back_l", &"shield_back"].find(place)
	return 10 if _way == 2 and place != &"shield_back" and rig.sockets.get(place) != null and (rig.sockets[place] as Node3D).get_child_count() > 0 else i

extends "res://ai/tests/test_valley_soak.gd"
## P1 perf (SOAK-07 hunt): the valley soak, plus a scan of every physics body every 5 physics frames. A body whose
## global origin is not finite or is farther than 1e6 m is printed once (path, class, origin, owner chain), so the
## "Object went too far away" errors get a name.
##   Godot --headless --path game --script res://tools/visual_audit/soak_far_probe.gd

var _seen := {}
var _n := 0


func _initialize() -> void:
	physics_frame.connect(_scan)
	super._initialize()


var _ring := []
var _dumped := false


func _scan() -> void:
	_n += 1
	_watch_rigs()
	if _n % 5 != 0:
		return
	for c: Node in root.find_children("*", "CollisionObject3D", true, false):
		var b := c as CollisionObject3D
		if not b.is_inside_tree():
			continue
		var o := b.global_transform.origin
		var bad := not o.is_finite() or o.length() > 1.0e6
		if not bad:
			var bas := b.global_transform.basis
			bad = not (bas.x.is_finite() and bas.y.is_finite() and bas.z.is_finite())
		if bad and not _seen.has(b.get_instance_id()):
			_seen[b.get_instance_id()] = true
			var chain: Array[String] = []
			var p: Node = b
			while p != null and chain.size() < 8:
				chain.append("%s(%s)" % [p.name, p.get_class()])
				p = p.get_parent()
			print("FAR_PROBE frame %d t=%.1f %s %s origin=%s script=%s chain=%s" % [_n, Time.get_ticks_msec() / 1000.0,
				b.get_path(), b.get_class(), o, b.get_script().resource_path if b.get_script() != null else "-",
				" < ".join(chain)])


## Every physics frame: each actor's Rig/Body/hips/torso local transforms; the first time a hurtbox is more than
## 20 m from its actor, the last six frames of that actor are printed.
func _watch_rigs() -> void:
	if _dumped:
		return
	var lv := root.get_node_or_null("LivingValley")
	if lv == null:
		return
	for a: Node in lv.find_children("Actor*", "CharacterBody3D", true, false):
		var act := a as Node3D
		var rig := act.get_node_or_null("Rig") as Node3D
		if rig == null:
			continue
		var body := rig.get_node_or_null("Body") as Node3D
		var hips := body.get_node_or_null("hips") as Node3D if body != null else null
		var torso := hips.get_node_or_null("torso") as Node3D if hips != null else null
		var row := "f%d %s pos=%s rig=%s body=%s hips=%s torso=%s state=%s" % [_n, act.name, act.global_position,
			rig.transform, body.transform if body else "-", hips.transform if hips else "-",
			torso.transform if torso else "-", str(act.get("state")) if "state" in act else "?"]
		_ring.append(row)
		if torso != null and torso.global_position.distance_to(act.global_position) > 20.0:
			_dumped = true
			print("RIG_DUMP first far at f%d %s torso_g=%s" % [_n, act.name, torso.global_position])
			var mine := _ring.filter(func(r: String) -> bool: return (" %s " % act.name) in r)
			for r: String in mine.slice(maxi(mine.size() - 8, 0)):
				print("RIG_DUMP ", r)
			return
	if _ring.size() > 400:
		_ring = _ring.slice(_ring.size() - 200)

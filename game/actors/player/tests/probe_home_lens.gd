extends "res://actors/player/tests/test_room_lens_places.gd"
## The lens in the house of the walked town, tick by tick: numbers, no verdict (every line is a FAIL line).
## Run: godot --headless --path game --fixed-fps 60 --script res://actors/player/tests/probe_home_lens.gd


func _run() -> void:
	_args.merge({"kinds": "home", "pics": "0", "home": "cottage_nw", "view": "tp", "brief": "1", "both": "1", "notes": "1"}, true)
	root.size = Vector2i(960, 540)
	await _valley()
	for name: String in _sum:
		var s: Dictionary = _sum[name]
		print("  [FAIL] HOME %s :: forward %.1f off, %d ticks, own eyes %d, between %d, blind %d, bare %d, wall %d, cut %d, changes %d, wall at %s" % [name, rad_to_deg(s.askew), s.n, s.out, s.between, s.blind, s.bare, s.wall, s.cut, s.changes, s.wall_at])
	quit(1)


func _count(name: String) -> void:
	super(name)
	var n: int = _sum[name].n
	var l: RefCounted = _pc.room_lens
	if n % 5 != 0 or not (l.out or l.at_his_head or l.room_m < 0.6):
		return
	var space := root.get_world_3d().direct_space_state
	var head := (_pc.actor.rig.bones[&"head"] as Node3D).global_position
	var away := func(d: Vector3) -> float:
		var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(head, head + d * 4.0, 1, [_pc.actor.get_rid()]))
		return 4.0 if h.is_empty() else head.distance_to(h["position"])
	var b := Basis(Vector3.UP, _pc.cam_yaw)
	var p := _pc.actor.global_position - _from
	print("  [FAIL] %s T%04d %.1f/%.1f/%.1f yaw %.0f :: %s arm %.2f of %.2f hid %s side %.1f>%.0f wide %.1f raise %.2f>%.2f hall %.1f narrow %.1f beside %.1f mix %.1f own %.1f; free back %.2f r %.2f l %.2f ahead %.2f up %.2f, head %.2f lens %.2f up" % [name, n, p.x, p.y, p.z, rad_to_deg(_pc.cam_yaw),
		"OUT" if l.out else "room", l.arm, l.room_m, l.at_his_head, l.side, l._want_side, l._wide, l._raise, l._want_raise, l._hall, l._narrow, l._beside, _pc._mix, _pc.own_view_t,
		away.call(b.z), away.call(b.x), away.call(-b.x), away.call(-b.z), away.call(Vector3.UP), head.y - _pc.actor.global_position.y, _pc.cam.global_position.y - _pc.actor.global_position.y])

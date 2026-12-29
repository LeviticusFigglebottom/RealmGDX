extends "res://world/pois/bodies/tools/body_studio.gd"
## The studio's light and land, with the camera where a row of data/surfacing/bodies/dg_looks.json puts it: in a room, on a terrace.
## Needs a display, as the studio does:
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path game --script res://world/pois/bodies/dg/tests/look_dg_bodies.gd
##     -- kinds=cliff_dwellings out=<dir> [n=2] [lands=badlands:wellfolk] [state=ruined] [hours=day,dusk]
## A picture from Mesa's llvmpipe is NOT GPU-verified: say so where you show it.


## A hook's place by its name, the n-th of it with `#n`.
static func hook_at(made: Dictionary, word: String) -> Vector3:
	var got: Array = (made["hooks"] as Array).filter(func(h: Dictionary) -> bool: return String(h["kind"]) == word.get_slice("#", 0))
	return got[mini(int(word.get_slice("#", 1)) if word.contains("#") else 0, got.size() - 1)]["pos"] if not got.is_empty() else Vector3.INF


static func added(p: Vector3, add: Array, mirror: bool) -> Vector3:
	return p + Vector3(float(add[0]) * (signf(p.x) if mirror else 1.0), float(add[1]), float(add[2]))


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		_a[s.get_slice("=", 0)] = s.get_slice("=", 1)
	var out := String(_a.get("out", ProjectSettings.globalize_path("user://bodies")))
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1280, 720)
	var rig := AtmosphereRig.new()
	root.add_child(rig)
	rig.apply_snapshot({"weather_state": "clear", "season": "Summer", "hour": 10, "minute": 0, "cloud_coverage_bps": 1200, "visibility_m": 2000, "world_seed": 1})
	_label = Label.new()
	_label.position = Vector2(12, 6)
	root.add_child(_label)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.make_current()
	var ow := VoxelOverworld.new()
	PoiBody.warm()
	var looks: Dictionary = PoiStyle._json("surfacing/bodies/dg_looks.json")["looks"]
	var only := String(_a.get("kinds", "")).split(",", false)
	for kind: String in looks:
		if not only.is_empty() and kind not in only:
			continue
		var lands := _own_lands(kind) if String(_a.get("lands", "own")) == "own" else String(_a["lands"]).split(",")
		for i in int(_a.get("n", "2")):
			var land := String(lands[i % lands.size()])
			var spec := PoiBody.spec_of(kind, hash([kind, 101 + i]) & 0xFFFFF, land.get_slice(":", 0), land.get_slice(":", 1), {"state": String(_a.get("state", "ruined"))})
			spec["relief"] = PoiBody.relief(kind, Vector2.ZERO, 0.0, 0.0, func(_x: float, _z: float) -> float: return 0.0)
			var made := PoiBody.make(spec)
			var u := PoiBodyStand.build(made, true, ow.material(), ow.glow_material(), PoiBody.seen_m(kind), ow.tree_material())
			var node: Node3D = u["node"]
			root.add_child(node)
			node.position.y = PoiBodyStand.LIFT_M
			_ground(node, spec, 0.0, PoiBody.half_of(kind))
			for hour: String in String(_a.get("hours", "day")).split(",", false):
				_light(rig, ow, u, hour)
				for l: Dictionary in looks[kind]:
					var m := bool(l.get("mirror", false))
					_label.text = "%s  %s  %s  %s" % [kind, l["name"], land, hour]
					await _shot(cam, float(l.get("fov", 70.0)), added(hook_at(made, String(l["from"])), l["add"], m), added(hook_at(made, String(l["to"])), l["to_add"], m), out.path_join("%s_%d_%s_%s.jpg" % [kind, i, l["name"], hour]))
			node.queue_free()
			await process_frame
	ow.free()
	quit()

extends "res://tools/visual_audit/first_look.gd"
## Under the small crowns, as a player meets them: a new journey, then past the trees with the lowest leaves near the
## arrival, on foot and in the saddle, with the move key, the lens behind him at a level and a steep pitch.
##   REALM_REGION=0 godot --path game --script res://world/nature/tools/crown_look.gd -- out=<dir> only=arrival,choice,yard [trees=4] [near=x,z] [foot=0] [fight=0] [ride=0]
##       [low=1] [cost=High,Low] [old=<name>,.. shaders=<dir>]   (each old shader pair: <dir>/<name>_tree.gdshader, <name>_plant.gdshader)
## A picture as he passes each bole. Prints "CROWN" lines: how near he and the lens came, and whether he stuck.


## The `yard` part of first_look, taken over: the trees instead of the training yard.
func _yard(v: LivingValley) -> void:
	v.atmosphere_rig.set_hour(12.0)
	var trees := _low_crowns(v)
	var n := mini(int(_a.get("trees", "4")), trees.size())
	print("CROWN %d trees with leaves under 6 m within 70 m" % trees.size())
	for i in n:
		for pitch: float in ([-0.2, -0.6] if _a.get("foot", "1") != "0" else []):
			await _pass(v, trees[i], pitch, "70_foot_%d_%s" % [i, "level" if pitch > -0.4 else "steep"], null)
	if _a.get("low", "0") != "0":
		await _low_lens(v)
	if _a.has("cost"):
		await _leaf_cost(v, trees[0])
	if _a.get("fight", "1") != "0":
		for i in n:
			await _fight(v, trees[i], i)
	if _a.get("ride", "1") == "0":
		return
	var vm := ValleyMounts.of(v)
	vm.grant_horse(0)
	for i in n:
		await _pass(v, trees[i], -0.25, "71_ride_%d" % i, vm)


## Trees near the arrival by their lowest crown box: [foot, bottom over the ground, kind of way through].
func _low_crowns(v: LivingValley) -> Array:
	var at := Vector3(float(String(_a.get("near", "-22,-15")).get_slice(",", 0)), 0.0, float(String(_a.get("near", "-22,-15")).get_slice(",", 1)))      # the same trees every time
	var posts: Array[Vector3] = []
	var low: Array = []
	for b: StaticBody3D in v.world.overworld.get_node(^"FloraCollision").get_children():
		for o: int in b.get_shape_owners():
			var p := b.shape_owner_get_transform(o).origin
			if Vector2(p.x - at.x, p.z - at.z).length() > 70.0:
				continue
			var s := (b.shape_owner_get_shape(o, 0) as BoxShape3D).size
			var g := v.world.ground_y_at(p.x, p.z)
			var bot := p.y - s.y * 0.5 - g
			if bot < 0.6 and s.y > 2.0:
				posts.append(Vector3(p.x, g, p.z))
			elif bot > 1.8 and bot < 6.0:
				low.append([p, bot, s])
	var out: Array = []
	for t: Vector3 in posts:
		var best := INF
		for l: Array in low:
			var p: Vector3 = l[0]
			if Vector2(p.x - t.x, p.z - t.z).length() < 1.6:
				best = minf(best, float(l[1]))
		if best < INF and _way(v, t) != Vector3.ZERO:
			out.append([t, best])
	out.sort_custom(func(x: Array, y: Array) -> bool: return x[1] < y[1])
	return out


## A direction in which a rider has 7 m of open, level ground on both sides of the bole, 1.3 m beside it; ZERO if none.
func _way(v: LivingValley, t: Vector3) -> Vector3:
	var space := v.get_world_3d().direct_space_state
	for k in 8:
		var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 8.0)
		var s := t + d.cross(Vector3.UP) * 1.3
		var a := s - d * 7.0
		var b := s + d * 7.0
		a.y = v.world.ground_y_at(a.x, a.z)
		b.y = v.world.ground_y_at(b.x, b.z)
		if absf(a.y - t.y) > 1.2 or absf(b.y - t.y) > 1.2:
			continue
		var clear := true
		for h: float in [0.9, 1.6]:
			for side: float in [-0.5, 0.0, 0.5]:
				var o := d.cross(Vector3.UP) * side + Vector3.UP * h
				clear = clear and space.intersect_ray(PhysicsRayQueryParameters3D.create(a + o, b + o, 1)).is_empty()
		if clear:
			return d
	return Vector3.ZERO


func _pass(v: LivingValley, tree: Array, pitch: float, shot: String, vm: ValleyMounts) -> void:
	var t: Vector3 = tree[0]
	var d := _way(v, t)
	if d == Vector3.ZERO:
		print("CROWN %s: no way through" % shot)
		return
	var from := t + d.cross(Vector3.UP) * 1.3 - d * 7.0
	await _stand(v, from, from + d * 10.0, pitch, 0.6)
	var who: Node3D = v.player_actor
	if vm != null:
		var hb := vm.body(0)
		hb.mode = &"idle"
		hb.place(Vector3(from.x, v.world.ground_y_at(from.x, from.z), from.z), atan2(d.x, d.z))
		await _seconds(0.3)
		var r := vm.mount(0)
		await _seconds(1.6)
		who = hb
		if not vm.is_mounted(0):
			print("CROWN %s: could not mount %s" % [shot, r])
			return
	var lens := v.player_ctrl.cam
	var t0 := Time.get_ticks_msec()
	var short := INF
	var done := {}
	var along := -7.0
	while Time.get_ticks_msec() - t0 < 9000 and along < 6.0:
		v.player_ctrl.cam_yaw = atan2(-d.x, -d.z)
		v.player_ctrl.cam_pitch = pitch
		Input.action_press(&"move_forward")
		await process_frame
		along = (who.global_position - t).dot(d)
		short = minf(short, lens.global_position.distance_to(v.player_actor.global_position + Vector3.UP * 1.4))
		# As he passes the bole, and when the lens itself is under the crown.
		for m: float in [0.0, 2.8]:
			if along >= m and not done.has(m):
				done[m] = true
				var told: Vector4 = (v.world.overworld.tree_material().get_shader_parameter(&"players") as Array)[0]
				print("CROWN the leaves clear the view to a point %.2f m from his head" % Vector3(told.x, told.y, told.z).distance_to((v.player_actor.rig.bones[&"head"] as Node3D).global_position))
				await _save("%s_%s" % [shot, "bole" if m == 0.0 else "after"], "lens %.2f m over the ground" % (lens.global_position.y - v.world.ground_y_at(lens.global_position.x, lens.global_position.z)))
	Input.action_release(&"move_forward")
	print("CROWN %s: tree (%.1f, %.1f), its leaf boxes from %.2f m; came %.1f of 6 m past the bole%s; shortest boom %.2f m" % [shot, t.x, t.z, tree[1], along, "" if along >= 6.0 else " STUCK", short])
	await _seconds(0.3)
	if vm != null and vm.is_mounted(0):
		vm.dismount(0, true)
		await _seconds(0.8)


## A foe on the other side of the bole, standing still and knowing of him: in both views, with the crown's cut held off
## and then as the game has it. Prints what the frame's look for foes costs.
func _fight(v: LivingValley, tree: Array, i: int) -> void:
	var t: Vector3 = tree[0]
	var d := _way(v, t)
	if d == Vector3.ZERO:
		return
	var s := t + d.cross(Vector3.UP) * 1.3
	var at := s + d * 1.5
	at.y = v.world.ground_y_at(at.x, at.z)
	var id := "crown_foe_%d" % i
	var f: Dictionary = v.combat_encounters.spawn_battle_fighter({"id": id, "brain_id": "bandit_skirmisher", "display_name": "Bandit", "kind": "soldier", "faction": "bandits", "role": &"guard",
		"archetype": "arming_sword", "pos": at, "gear_kit": &"outlaw", "move_speed": 0.0, "hp": 500.0, "side": "b", "hostile": true})
	var live := v.world.fight_ctrl_fn
	for view: StringName in [&"tp", &"fp"]:
		v.player_ctrl.set_view(view)
		for pitch: float in ([-0.15, -0.55] if view == &"tp" else [0.0]):
			await _stand(v, s - d * 4.5, at, pitch, 0.6)
			for on: bool in [false, true]:
				v.world.fight_ctrl_fn = live if on else Callable()
				if not on:
					v.world.canopy_fade.follow([v.world.overworld.tree_material()], Vector3.ZERO, [], false, 0.0)
				f["aggro"] = true
				f["pos"] = at
				await _seconds(0.6)
				f["aggro"] = true
				f["pos"] = at
				await _frames(3)
				await _save("72_fight_%d_%s%s_%s" % [i, view, "_steep" if pitch < -0.4 else "", "cut" if on else "whole"],
					"cut %.2f, foes %d, tree (%.1f, %.1f)" % [v.world.canopy_fade.cut, v.world.canopy_fade.foes.size(), t.x, t.z])
	var t0 := Time.get_ticks_usec()
	for k in 200:
		v.world.call("_clear_fight", 0.0)
	print("CROWN the look for foes: %.1f us a frame with a foe in reach" % ((Time.get_ticks_usec() - t0) / 200.0))
	v.player_ctrl.set_view(&"tp")
	v.combat_encounters.remove_battle_fighter(id)


## The plants' and trees' shaders as they are ("new") and as the old files named in `old` have them.
func _shader_pairs(v: LivingValley) -> Dictionary:
	var out := {"new": [v.world.overworld.tree_material().shader, (v.world.ground_carpet.get(&"_mat") as ShaderMaterial).shader]}
	for n: String in String(_a.get("old", "")).split(",", false):
		var pair: Array = []
		for k: String in ["tree", "plant"]:
			var sh := Shader.new()
			sh.code = FileAccess.get_file_as_string("%s/%s_%s.gdshader" % [_a.shaders, n, k])
			pair.append(sh)
		out[n] = pair
	return out


func _wear(v: LivingValley, pair: Array) -> void:
	v.world.overworld.tree_material().shader = pair[0]
	(v.world.ground_carpet.get(&"_mat") as ShaderMaterial).shader = pair[1]


## A lens low behind him, among bushes and blades: the falls, a meadow, the river path.
func _low_lens(v: LivingValley) -> void:
	var pairs := _shader_pairs(v)
	v.atmosphere_rig.set_hour(9.0)
	for s: Array in [["falls", Vector3(-75.5, 0, -157.5), v.world.waterfall_pos], ["meadow", Vector3(-60, 0, 20), Vector3(-90, 0, 60)],
			["river", Vector3(-84.8, 0, 8.9), Vector3(-93.2, 0, 13.8)]]:
		for pitch: float in [0.12, -0.05]:
			await _stand(v, s[1], s[2], pitch, 1.2)
			for n: String in pairs:
				_wear(v, pairs[n])
				await _seconds(0.5)
				await _save("73_low_%s_%s_%s" % [s[0], "up" if pitch > 0.0 else "level", n])
	_wear(v, pairs["new"])


## The frame under a willow with each shader in turn, ten rounds: the median of the card's time a frame.
func _leaf_cost(v: LivingValley, tree: Array) -> void:
	var pairs := _shader_pairs(v)
	var t: Vector3 = tree[0]
	var d := _way(v, t)
	var s := t + d.cross(Vector3.UP) * 1.3
	var vp := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	for preset: String in String(_a.cost).split(","):
		load("res://polish/graphics_quality.gd").call("apply_preset", preset, v, root)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
		await _stand(v, s + d * 1.0, s + d * 9.0, -0.3, 3.0)
		var ms := {}
		for n: String in pairs:
			ms[n] = []
		for r in 10:
			for n: String in pairs:
				_wear(v, pairs[n])
				await _frames(20)
				for k in 60:
					await process_frame
					(ms[n] as Array).append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		for n: String in pairs:
			var a: Array = ms[n]
			a.sort()
			print("CROWN cost %s %s: median %.3f ms, quarter %.3f, three quarters %.3f of %d frames" % [preset, n, a[a.size() / 2], a[a.size() / 4], a[a.size() * 3 / 4], a.size()])
	_wear(v, pairs["new"])

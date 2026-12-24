extends "res://tools/visual_audit/first_look.gd"
## Under the small crowns, as a player meets them: a new journey, then past the trees with the lowest leaves near the
## arrival, on foot and in the saddle, with the move key, the lens behind him at a level and a steep pitch.
##   REALM_REGION=0 godot --path game --script res://world/nature/tools/crown_look.gd -- out=<dir> only=arrival,choice,yard [trees=4] [near=x,z] [foot=0] [fight=0] [ride=0]
##       [woods=1: only the woods from three fixed places, for old against new]
##       [whose=1: what draws in the lower left at the falls] [boles=1 kinds=oak_a,beech limb=old: trunks and boughs near and at 20 m, at noon and at dusk]
##       [slopes=x,z>x,z;.. : slopes seen from a place, each at 10 and 17 h, and the frame's time there; REALM_CLIMB=0 for the slopes as they were]
##       [shrubs=hazel,briar,deadfall: on foot straight through the nearest of each, pictures as he stands in it and as the lens does]
##       [low=1] [cost=High,Low] [old=<name>,.. shaders=<dir>]   (each old shader pair: <dir>/<name>_tree.gdshader, <name>_plant.gdshader)
## A picture as he passes each bole. Prints "CROWN" lines: how near he and the lens came, and whether he stuck.


## limb=old: FineMesh.limb's normals as they were before gate N11 (their two halves cancelled), for before and after.
func _run() -> void:
	if _a.get("limb", "") == "old":
		var scr := load("res://world/nature/fine_mesh.gd") as GDScript
		var now := "(f - e).cross(f - b)"
		if not scr.source_code.contains(now):
			push_error("crown_look: limb=old finds no formula to turn back")
		scr.source_code = scr.source_code.replace(now, "(f - b).cross(f - e)")
		print("CROWN limb=old: reload %d" % scr.reload(true))
	var m: RefCounted = load("res://world/nature/fine_flora.gd").new()
	m.call(&"set_groups", {"bark": ["#806040"]})
	m.call(&"limb", PackedVector3Array([Vector3.ZERO, Vector3(0.0, 0.0, 1.0)]), PackedFloat32Array([0.1, 0.1]), "bark", 6)
	var worst := 1.0
	for i in (m.get(&"v") as PackedVector3Array).size():
		var o: Vector3 = m.get(&"v")[i]
		worst = minf(worst, (m.get(&"n")[i] as Vector3).dot(Vector3(o.x, o.y, 0.0).normalized()))
	print("CROWN an even limb's sides face outward by %.2f at worst" % worst)
	await super._run()


## The `yard` part of first_look, taken over: the trees instead of the training yard.
func _yard(v: LivingValley) -> void:
	v.atmosphere_rig.set_hour(12.0)
	var trees := _low_crowns(v)
	var n := mini(int(_a.get("trees", "4")), trees.size())
	print("CROWN %d trees with leaves under 6 m within 70 m" % trees.size())
	for i in n:
		for pitch: float in ([-0.2, -0.6] if _a.get("foot", "1") != "0" else []):
			await _pass(v, trees[i], pitch, "70_foot_%d_%s" % [i, "level" if pitch > -0.4 else "steep"], null)
	if _a.get("whose", "0") != "0":
		await _whose(v)
	if _a.get("boles", "0") != "0":
		await _boles(v)
		return
	if _a.has("slopes"):
		await _slopes(v)
		return
	if _a.has("shrubs"):
		await _shrubs(v)
		return
	if _a.get("woods", "0") != "0":
		await _woods(v)
		return
	if _a.get("low", "0") != "0":
		await _low_lens(v)
	if _a.has("cost"):
		await _leaf_cost(v, trees[0])
	if _a.get("fight", "1") != "0":
		for i in n:
			await _fight(v, trees[i], i)
		await _real_foes(v)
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
			var s := VoxelOverworld.Bank.size_of(b.shape_owner_get_shape(o, 0))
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


func _shrubs(v: LivingValley) -> void:
	var cells: Dictionary = v.world.overworld.field_nodes.get(&"_cells")
	for kind: String in String(_a["shrubs"]).split(","):
		var feet: Array[Vector3] = []
		for ck: Vector2i in cells.get(kind, {}):
			for buf: PackedFloat32Array in cells[kind][ck]:
				for o in range(0, buf.size(), FloraField.STRIDE):
					feet.append(Vector3(buf[o + 3], buf[o + 7], buf[o + 11]))
		var at: Vector3 = v.player_actor.global_position
		feet.sort_custom(func(x: Vector3, y: Vector3) -> bool: return x.distance_squared_to(at) < y.distance_squared_to(at))
		print("CROWN %s: %d stand here" % [kind, feet.size()])
		for t: Vector3 in feet.slice(0, 40):
			var d := Vector3.ZERO
			for k in 8:
				var e := Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 8.0)
				var space := v.get_world_3d().direct_space_state
				var a := t - e * 5.0
				var b := t + e * 5.0
				var free := absf(v.world.ground_y_at(a.x, a.z) - t.y) < 0.8 and absf(v.world.ground_y_at(b.x, b.z) - t.y) < 0.8
				if free and space.intersect_ray(PhysicsRayQueryParameters3D.create(a + Vector3.UP * 1.5, b + Vector3.UP * 1.5, 1)).is_empty():
					d = e
					break
			if d == Vector3.ZERO:
				continue
			await _stand(v, t - d * 4.0, t, -0.2, 0.8)
			var t0 := Time.get_ticks_msec()
			var done := {}
			var along := -4.0
			while Time.get_ticks_msec() - t0 < 7000 and along < 4.5:
				v.player_ctrl.cam_yaw = atan2(-d.x, -d.z)
				v.player_ctrl.cam_pitch = -0.2
				Input.action_press(&"move_forward")
				if kind == "deadfall" and along > -1.2 and along < 0.0 and v.player_actor.is_on_floor():
					Input.action_press(&"jump")
				else:
					Input.action_release(&"jump")
				await process_frame
				along = (v.player_actor.global_position - t).dot(d)
				var lens := (v.player_ctrl.cam.global_position - t).dot(d)
				for m: Array in [["1_before", along > -1.6], ["2_in", along > -0.1], ["3_lens_behind", lens > -1.4], ["4_lens_in", lens > -0.1]]:
					if bool(m[1]) and not done.has(m[0]):
						done[m[0]] = true
						await _save("75_%s_%s" % [kind, m[0]], "he %.1f m, lens %.1f m along; lens %.2f m from its foot" % [along, lens, v.player_ctrl.cam.global_position.distance_to(t)])
			Input.action_release(&"move_forward")
			Input.action_release(&"jump")
			print("CROWN %s at (%.1f, %.1f): he came %.1f m past its middle%s" % [kind, t.x, t.z, along, "" if along >= 4.5 else " STUCK"])
			break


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


## A foe under the crown on the other side, a step to the side of the line over the hero's shoulder, standing still and knowing of
## him: in both views, with the crown's cut held off and then as the game has it. Then a real one: a bandit of the camp.
func _fight(v: LivingValley, tree: Array, i: int) -> void:
	var t: Vector3 = tree[0]
	var d := _way(v, t)
	if d == Vector3.ZERO:
		return
	var side := d.cross(Vector3.UP)
	var from := t + side * 1.3 - d * 4.5
	var at := t - side * 0.9 + d * 1.2
	at.y = v.world.ground_y_at(at.x, at.z)
	var id := "crown_foe_%d" % i
	var f: Dictionary = v.combat_encounters.spawn_battle_fighter({"id": id, "brain_id": "bandit_skirmisher", "display_name": "Bandit", "kind": "soldier", "faction": "bandits", "role": &"guard",
		"archetype": "arming_sword", "pos": at, "gear_kit": &"outlaw", "move_speed": 0.0, "hp": 500.0, "side": "b", "hostile": true})
	f["aggro"] = true                       # he has seen the hero; his state is left to the encounters
	var live := v.world.fight_ctrl_fn
	for view: StringName in [&"tp", &"fp"]:
		v.player_ctrl.set_view(view)
		for pitch: float in ([-0.15, -0.55] if view == &"tp" else [0.0]):
			await _stand(v, from, at if view == &"fp" else from + d * 9.0, pitch, 0.6)
			for on: bool in [false, true]:
				v.world.fight_ctrl_fn = live if on else Callable()
				if not on:
					v.world.canopy_fade.follow([v.world.overworld.tree_material()], Vector3.ZERO, [], false, 0.0)
				await _seconds(0.8)
				f["pos"] = at
				await _frames(3)
				await _save("72_fight_%d_%s%s_%s" % [i, view, "_steep" if pitch < -0.4 else "", "cut" if on else "whole"],
					"cut %.2f, foes %d, tree (%.1f, %.1f)" % [v.world.canopy_fade.cut, v.world.canopy_fade.foes.size(), t.x, t.z])
	if i == 1:
		await _strip(v, f, at, d, from)
		await _crowd(v, t)
	var t0 := Time.get_ticks_usec()
	for k in 200:
		v.world.call("_clear_fight", 0.06)
	print("CROWN one look for foes: %.1f us (20 a second) with %d foes in reach" % [(Time.get_ticks_usec() - t0) / 200.0, v.world.canopy_fade.foes.size()])
	v.player_ctrl.set_view(&"tp")
	v.combat_encounters.remove_battle_fighter(id)


## The foe runs out of the crowns' reach and comes back while a second one keeps the fight on: six frames of each, 0.08 s
## apart, to see the leaves close and open.
func _strip(v: LivingValley, f: Dictionary, at: Vector3, d: Vector3, from: Vector3) -> void:
	v.player_ctrl.set_view(&"tp")
	await _stand(v, from, from + d * 9.0, -0.55, 0.6)
	var other: Dictionary = v.combat_encounters.spawn_battle_fighter({"id": "crown_foe_b", "brain_id": "bandit_skirmisher", "display_name": "Bandit", "kind": "soldier", "faction": "bandits",
		"role": &"guard", "archetype": "arming_sword", "pos": from - d * 5.0, "gear_kit": &"outlaw", "move_speed": 0.0, "hp": 500.0, "side": "b", "hostile": true})
	other["aggro"] = true
	var home: Vector3 = from - d * 5.0
	home.y = v.world.ground_y_at(home.x, home.z)
	Engine.time_scale = 0.1                      # writing a picture takes longer than the gap takes to close
	for way: String in ["goes", "comes"]:
		var t0 := Time.get_ticks_msec()
		var shot := 0
		while shot < 6:
			var t := float(Time.get_ticks_msec() - t0) / 1000.0 * Engine.time_scale
			f["aggro"] = way == "comes"               # he forgets him, and sees him again: his gap alone closes and opens
			f["pos"] = at
			other["pos"] = home
			if t >= 0.08 * float(shot):
				await _save("77_soft_%s_%d" % [way, shot], "t %.2f, open %s" % [t, v.world.canopy_fade.open])
				shot += 1
			await process_frame
	Engine.time_scale = 1.0
	v.combat_encounters.remove_battle_fighter("crown_foe_b")


## Twelve foes round one tree: what a look for them costs, and a frame between two looks.
func _crowd(v: LivingValley, t: Vector3) -> void:
	for k in 12:
		var at := t + Vector3(cos(TAU * k / 12.0), 0.0, sin(TAU * k / 12.0)) * 3.5
		at.y = v.world.ground_y_at(at.x, at.z)
		var o: Dictionary = v.combat_encounters.spawn_battle_fighter({"id": "crowd_%d" % k, "brain_id": "bandit_skirmisher", "display_name": "Bandit", "kind": "soldier", "faction": "bandits",
			"role": &"guard", "archetype": "arming_sword", "pos": at, "gear_kit": &"outlaw", "move_speed": 0.0, "hp": 500.0, "side": "b", "hostile": true})
		o["aggro"] = true
	await _frames(20)
	for dt: float in [0.06, 0.001]:
		var t0 := Time.get_ticks_usec()
		for k in 40:
			v.world.call("_clear_fight", dt)
		print("CROWN twelve foes round a tree, %s: %.1f us, %d of them cut to" % ["a look (20 a second)" if dt > 0.05 else "a frame between", (Time.get_ticks_usec() - t0) / 40.0, v.world.canopy_fade.foes.size()])
	for k in 12:
		v.combat_encounters.remove_battle_fighter("crowd_%d" % k)


## A camp's own bandit and the wolves, met as a player meets them: how many foes the crowns make way for.
func _real_foes(v: LivingValley) -> void:
	for a: String in ["watchtower_bandit_camp", "deepwood_wolf_pack"]:
		var c: Vector3 = v.world.get_combat_anchors()[a]["center"]
		await _stand(v, c + Vector3(7.0, 0.0, 3.0), c, -0.2, 0.2)
		var most := 0
		var top := 0.0
		for k in 80:
			await _seconds(0.05)
			most = maxi(most, v.world.canopy_fade.foes.size())
			top = maxf(top, v.world.canopy_fade.cut)
			if k == 50:
				await _save("76_real_%s" % a, "cut %.2f, foes %d" % [v.world.canopy_fade.cut, v.world.canopy_fade.foes.size()])
		print("CROWN %s: %d foes counted, the cut reached %.2f" % [a, most, top])


## What the lens sees of each thing at a place: every node that draws under the world is hidden in turn, and the ones that change the
## lower left of the picture are named.
func _whose(v: LivingValley) -> void:
	v.atmosphere_rig.set_hour(9.0)
	v.hud_orchestrator.visible = false
	await _stand(v, Vector3(-75.5, 0, -157.5), v.world.waterfall_pos, 0.12, 3.0)
	var lens := v.player_ctrl.cam.global_position
	print("CROWN lens at %s, ground there %.2f, hero %s" % [lens, v.world.ground_y_at(lens.x, lens.z), v.player_actor.global_position])
	var grab := func() -> Image:
		await RenderingServer.frame_post_draw
		var im := root.get_texture().get_image()
		im.resize(192, 108)
		return im
	var ids: Array[Node3D] = []
	for n: Node in v.find_children("*", "GeometryInstance3D", true, false):
		if (n as Node3D).is_visible_in_tree():
			ids.append(n)
	paused = true
	await _frames(4)
	var differ := func(a: Image, b: Image) -> float:
		var sum := 0.0
		for y in range(74, 108):
			for x in range(0, 120):
				var p := a.get_pixel(x, y)
				var q := b.get_pixel(x, y)
				sum += absf(p.r - q.r) + absf(p.g - q.g) + absf(p.b - q.b)
		return sum
	var parts: Array = [ids]
	while not parts.is_empty():
		var some: Array = parts.pop_back()
		var base: Image = await grab.call()
		for n2: Node3D in some:
			n2.visible = false
		await _frames(2)
		var gone: Image = await grab.call()
		for n3: Node3D in some:
			n3.visible = true
		await _frames(2)
		var by: float = differ.call(base, gone)
		if by < 25.0:
			continue
		if some.size() == 1:
			print("CROWN whose: %.0f %s" % [by, (some[0] as Node).get_path()])
			var img := gone.duplicate() as Image
			img.save_png("%s/whose_%s.png" % [_a.out, String((some[0] as Node).name).validate_filename()])
		else:
			parts.append(some.slice(0, some.size() / 2))
			parts.append(some.slice(some.size() / 2))
	paused = false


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
	for s: Array in [["falls", Vector3(-75.5, 0, -157.5), v.world.waterfall_pos], ["meadow", Vector3(-88.2, 0, -22.6), Vector3(-88.2, 0, -40)],
			["river", Vector3(-84.8, 0, 8.9), Vector3(-93.2, 0, 13.8)]]:
		if not String(_a.low) in ["1", s[0]]:
			continue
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


## The woods from three fixed places with nobody in the picture: across the valley, along the road west, in the deep wood. The
## same three with REALM_BIOME_FLORA=0 REALM_FINE_FLORA=0 REALM_CARPET=0 are the first voxel woods.
func _woods(v: LivingValley) -> void:
	v.hud_orchestrator.visible = false
	v.player_ctrl.input_enabled = false
	var deep: Vector3 = v.world.get_combat_anchors()["deepwood_wolf_pack"]["center"]
	for s: Array in [["valley", Vector3(-22, 14, -15), Vector3(-120, 0, -110)], ["road", Vector3(-84, 3.0, 9), Vector3(-160, 2, 40)], ["deep", deep + Vector3(0, 1.8, 0), Vector3(deep.x * 1.2, 1.8, deep.z * 1.2)]]:
		var at: Vector3 = s[1]
		var g := v.world.ground_y_at(at.x, at.z)
		await _stand(v, Vector3(at.x, 0, at.z), s[2], 0.0, 3.0)
		v.player_actor.visible = false
		var cam := Camera3D.new()
		v.add_child(cam)
		cam.far = GraphicsQuality.VIEW_FAR_M
		cam.fov = 60.0
		cam.global_position = Vector3(at.x, g + (at.y if s[0] != "deep" else 1.8), at.z)
		var to: Vector3 = s[2]
		cam.look_at(Vector3(to.x, v.world.ground_y_at(to.x, to.z) + 3.0, to.z))
		cam.make_current()
		await _seconds(3.0)
		print("CROWN the year stands at %s" % v.world.overworld.tree_material().get_shader_parameter(&"year"))
		await _save("74_woods_%s" % s[0], "at %s" % cam.global_position)
		cam.queue_free()


## Slopes from fixed places at a walker's eye (`slopes=x,z>x,z;...`: where he stands > what he looks at), nobody in the picture; then 400
## frames of each with the machine let run: the median of the whole frame and of the card's part.
func _slopes(v: LivingValley) -> void:
	v.hud_orchestrator.visible = false
	v.player_ctrl.input_enabled = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var vp := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var cam := Camera3D.new()
	v.add_child(cam)
	cam.far = GraphicsQuality.VIEW_FAR_M
	cam.fov = 60.0
	var k := 0
	for part: String in String(_a.slopes).split(";", false):
		var a := part.get_slice(">", 0).split_floats(",")
		var b := part.get_slice(">", 1).split_floats(",")
		await _stand(v, Vector3(a[0], 0, a[1]), Vector3(b[0], 0, b[1]), 0.0, 3.0)
		v.player_actor.visible = false
		cam.global_position = Vector3(a[0], v.world.ground_y_at(a[0], a[1]) + 1.7, a[1])
		cam.look_at(Vector3(b[0], v.world.ground_y_at(b[0], b[1]) + 3.0, b[1]))
		cam.make_current()
		for hour: float in [10.0, 17.0]:
			v.atmosphere_rig.set_hour(hour)
			await _seconds(2.0)
			await _save("78_slope_%d_%02d" % [k, int(hour)], "from %s to %s" % [a, b])
		var whole: Array[float] = []
		var card: Array[float] = []
		await _frames(60)
		var t0 := Time.get_ticks_usec()
		for i in 400:
			await process_frame
			var t1 := Time.get_ticks_usec()
			whole.append((t1 - t0) / 1000.0)
			t0 = t1
			card.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		whole.sort()
		card.sort()
		print("CROWN slope %d: frame median %.2f ms, slowest twentieth %.2f; card median %.2f ms; %d draw calls, %d triangles" % [k, whole[200], whole[380], card[200],
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		k += 1
	cam.queue_free()


## Trunks and boughs of four kinds, from 2.5 m, from under the crown and from 20 m, at noon and at dusk.
func _boles(v: LivingValley) -> void:
	v.hud_orchestrator.visible = false
	v.player_ctrl.input_enabled = false
	var buckets := {}
	v.world.overworld._scatter_flora(buckets, Rect2i(0, 0, int(512.0 / VoxelOverworld.SCATTER_M), int(512.0 / VoxelOverworld.SCATTER_M)), Rect2(-253.0, -253.0, 506.0, 506.0))
	var cam := Camera3D.new()
	v.add_child(cam)
	cam.far = GraphicsQuality.VIEW_FAR_M
	cam.fov = 55.0
	var home := Vector3(-22, 0, -15)
	for kind: String in String(_a.get("kinds", "oak_a,beech,scots_pine,birch_a")).split(","):
		var at := Vector3.INF
		for key: String in buckets:
			if key.get_slice("|", 2) == kind:
				for x: Transform3D in buckets[key]:
					if at == Vector3.INF or x.origin.distance_to(home) < at.distance_to(home):
						at = x.origin
		if at == Vector3.INF:
			print("CROWN no %s" % kind)
			continue
		var d := Vector3(1, 0, 0.6).normalized()
		await _stand(v, at + d * 6.0, at, 0.0, 2.0)
		v.player_actor.visible = false
		for hour: float in [12.0, 18.0]:
			v.atmosphere_rig.set_hour(hour)
			for s: Array in [["near", 2.5, 1.6, 1.4], ["under", 1.8, 1.2, 6.0], ["20m", 20.0, 2.0, 4.0]]:
				var p := at + d * float(s[1])
				cam.global_position = Vector3(p.x, v.world.ground_y_at(p.x, p.z) + float(s[2]), p.z)
				cam.look_at(at + Vector3(0.0, float(s[3]), 0.0))
				cam.make_current()
				await _seconds(1.2)
				await _save("75_bole_%s_%s_%02d" % [kind, s[0], int(hour)], "at %s" % at)
	cam.queue_free()

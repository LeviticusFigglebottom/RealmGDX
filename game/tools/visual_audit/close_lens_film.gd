extends SceneTree
## The third-person lens in small rooms: the hero goes in by the door, to the far end, up the stair if there is one, into the tightest
## corner, and looks round there; a picture every `every` ticks, as it is and (old=1) as it was before PlayerController's rule.
##   godot --path game --fixed-fps 60 --script res://tools/visual_audit/close_lens_film.gd -- out=C:/dir kinds=tavern_hall,cottage,flagon [view=tp|fp] [old=1] [every=6]
## `delve=1`: after the Flagon the first rooms and corridors of that delve of the valley (its level).
## `home=cottage_nw`: before it that house of the walked town (homes.json). `brief=1`: fewer ways, quicker looks round.
## `kinds=home home=cottage_nw`: that house alone. Beside every picture its line in views.txt: third person or his own eyes, how far the lens is.
## `hand=1`: that house as somebody plays it, by key and mouse: to everything worth a look, looks about him, opens it, goes on (both=1: that too).
## `arms=ash_spear,heater_shield`: he carries these; with `second=1` on his back, another weapon is his first.
## `hour=20.5`: the Flagon at that hour, with its guests.
## `most=500`: no more ticks than that in a place (the Flagon has three times as many).
## It counts every tick and says so at the end (LENS ...). `pics=0`: only counts (headless).
## `flagon`: the Flagon of the valley itself, by its own door. The others: the prefabs the country draws, by daylight.

## Says when everybody has had his _process: the lens stands where this frame is drawn from. (At process_frame it is still where it was
## a tick ago, while he has gone on.)
class Late extends Node:
	signal done

	func _init() -> void:
		process_priority = 1000000

	func _process(_dt: float) -> void:
		done.emit()


const CELL := 0.3
const STEP := 0.42

var _args := {"kinds": "tavern_hall", "view": "tp", "every": "6"}
var _out := ""
var _pc: PlayerController
var _n := 0
var _shot := 0
var _host: Node3D
var _late: Late


func _initialize() -> void:
	for s: String in OS.get_cmdline_user_args():
		_args[s.get_slice("=", 0)] = s.substr(s.find("=") + 1)
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	_out = String(_args.get("out", OS.get_user_data_dir()))
	DirAccess.make_dir_recursive_absolute(_out)
	root.size = Vector2i(960, 540)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	PlayerController.whole_or_gone = not _args.has("old")
	for kind: String in String(_args.kinds).split(","):
		_shot = 0
		if kind in ["flagon", "home"]:
			await _valley()
		else:
			await _prefab(kind)
	_tell()
	print("film done, %d pictures" % _n)
	OS.kill(OS.get_process_id())


func _prefab(kind: String) -> void:
	_host = Node3D.new()
	root.add_child(_host)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.72, 0.84)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.86, 0.86, 0.9)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	_host.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.75, 0.6, 0.0)
	sun.shadow_enabled = true
	_host.add_child(sun)
	var ow := VoxelOverworld.new()
	var part := {"kind": "prop" if kind == "tavern_hall" else "structure", "type": kind, "seed": 11 if kind == "tavern_hall" else 1, "rooms": 1}
	if kind != "tavern_hall":
		part["style"] = {"culture": "hearthfolk", "biome": "mixed_forest", "wealth": 1}
	var pf: Dictionary = RegionSites.new().prefab(part)
	var dw := SettlementDoors.doorway_of(pf)
	if dw.is_empty() or pf.get("mesh") == null:
		print("NO DOOR ", kind)
		_host.queue_free()
		return
	var mi := MeshInstance3D.new()
	mi.mesh = pf["mesh"]
	for si in mi.mesh.get_surface_count():
		mi.set_surface_override_material(si, ow.glow_material() if (mi.mesh as ArrayMesh).surface_get_name(si) == "glow" else ow.material())
	_host.add_child(mi)
	for l: Dictionary in pf.get("lights", []):
		var ol := OmniLight3D.new()
		ol.light_color = l["color"]
		ol.light_energy = float(l["energy"])
		ol.omni_range = float(l["range"])
		ol.position = l["pos"]
		_host.add_child(ol)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var con := ConcavePolygonShape3D.new()
	con.backface_collision = true
	con.set_faces(pf["col"])
	cs.shape = con
	body.add_child(cs)
	_host.add_child(body)
	for i in 4:
		await physics_frame
	var n := (dw["n"] as Vector3).normalized()
	var at: Vector3 = (dw["at"] as Vector3) - n * 0.6
	at.y = _floor(at + Vector3.UP * 1.4)
	_pc = RigWorld.spawn_player(_host, at + Vector3.UP * 0.05, atan2(-n.x, -n.z), RigBake.material(), RigBake.material(), null)
	for i in 60:
		await physics_frame
	await _walk(kind, at, -n)
	_pc.actor.queue_free()
	_host.queue_free()
	await process_frame


func _valley() -> void:
	var lv := (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	var tmp := OS.get_user_data_dir().path_join("close_lens")
	DirAccess.make_dir_recursive_absolute(tmp)
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	for i in 40:
		await physics_frame
	load("res://polish/graphics_quality.gd").call("apply_preset", "High", lv, root)
	lv.set_live_weather("clear")
	if lv.atmosphere_rig != null:
		lv.atmosphere_rig.call("set_hour", 12.0, true)
	_pc = lv.player_ctrl
	_new_hall = lv.session.rooms_rev >= RoomsSwitch.FIRST_PASS and RoomsSwitch.at()
	var e: Dictionary = lv.world.landscape.tavern_entry
	lv.world.teleport_player(lv.player_actor, (e["outside"] as Vector3) + Vector3.UP * 0.1)
	for i in 7200:
		var card := lv.get_node_or_null(^"ArrivalCard")
		if not lv.world.is_held(lv.player_actor) and (card == null or not bool(card.veil.is_up())) and i > 60:
			break
		await physics_frame
	for cl: Node in lv.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false
	for i in 60:
		await physics_frame
	if _args.has("arms"):                    # arms=ash_spear,heater_shield: what he carries
		lv.action_equip_weapon_in_slot(1, String(_args.arms).get_slice(",", 0), "steel", "")
		if "," in String(_args.arms):
			lv.weapon_loadout.equip_shield(1, String(_args.arms).get_slice(",", 1))
		if _args.has("second"):
			lv.action_equip_weapon_in_slot(2, "arming_sword", "steel", "")
		lv.action_select_weapon_slot(2)
		await process_frame
		if not _args.has("second"):
			lv.action_select_weapon_slot(1)
	if _args.has("home"):
		var h: Dictionary = {}
		for i in 1200:
			h = lv.world.home_inside(String(_args.home))
			if not h.is_empty():
				break
			await physics_frame
		if h.is_empty():
			print("NO HOUSE ", _args.home)
		else:
			var out := h["out"] as Vector3
			lv.world.teleport_player(lv.player_actor, (h["door"] as Vector3) - out * 0.9 + Vector3.UP * 0.1)
			for i in 90:
				await physics_frame
			if not _args.has("hand"):
				await _walk("home", lv.player_actor.global_position, -out)
			if _args.has("hand") or _args.has("both"):
				_shot = 0
				lv.world.teleport_player(lv.player_actor, (h["door"] as Vector3) - out * 0.9 + Vector3.UP * 0.1)
				for i in 30:
					await physics_frame
				await _by_hand("home by hand", h, out)
			_tell()
			_shot = 0
			if String(_args.kinds) == "home":
				return
			lv.world.teleport_player(lv.player_actor, (e["outside"] as Vector3) + Vector3.UP * 0.1)
			for i in 90:
				await physics_frame
	if _args.has("hour"):                    # an evening: the guests on the benches and about the hall
		var hour := float(_args.hour)
		if lv.atmosphere_rig != null:
			lv.atmosphere_rig.call("set_hour", hour, true)
		lv.ai_director.set_hour(hour)
		for i in 240:
			await physics_frame
	if _args.has("posts"):
		await _past_posts(e)
		return
	if not _args.has("delve") or not _args.has("alone"):
		await _walk("flagon", e["inside"], -(e["out_dir"] as Vector3).normalized(), e["outside"])
	if _args.has("stands"):
		PlayerController.RoomLens.before = 64               # (the fault of before, to see that the row sees it)
		await _stands(e)
		_stood_before = _stood.duplicate(true)
		PlayerController.RoomLens.before = 0
		await _stands(e)
	if _args.has("delve"):
		_shot = 0
		lv.action_toggle_dungeon()
		for i in 7200:
			if i > 60 and not lv.world.is_held(lv.player_actor):
				break
			await physics_frame
		for i in 120:
			await physics_frame
		await _walk("delve", lv.player_actor.global_position, Vector3(sin(lv.player_actor.face_yaw), 0, cos(lv.player_actor.face_yaw)))
	lv.queue_free()
	await process_frame


## Past what stands thin and free in the hall at the height of his head (a post, a rail's end): along it, the lens behind him and straight
## ahead, there and back, and once looking across. `turned` in the lines "POST": the most the lens goes round him in a tick, beside what he turns himself.
func _past_posts(e: Dictionary) -> void:
	var out := (e["out_dir"] as Vector3).normalized()
	var at: Vector3 = e["inside"]
	_pc.actor.global_position = at + Vector3.UP * 0.05
	_pc.set_view(&"tp")
	_pc.cam.make_current()
	_pc.cam_pitch = -0.15
	_from = at
	await _film("posts", 30)
	var got := _flood(at, -out)
	var space := root.get_world_3d().direct_space_state
	var thin: Array[Vector3] = []
	for c: Vector3i in got:
		var p := Vector3(at.x + c.x * CELL, float(got[c][0]) + 1.55, at.z + c.z * CELL)
		for i in 12:
			var d := Vector3(sin(i * TAU / 12.0), 0, cos(i * TAU / 12.0))
			var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + d * 1.2, 1, [_pc.actor.get_rid()]))
			if h.is_empty():
				continue
			var hit: Vector3 = h["position"]
			var side := d.cross(Vector3.UP)
			var free := true
			for s: float in [0.4, -0.4]:
				free = free and space.intersect_ray(PhysicsRayQueryParameters3D.create(hit + side * s - d * 0.2, hit + side * s + d * 0.8, 1)).is_empty()
			if free and thin.all(func(q: Vector3) -> bool: return q.distance_to(hit) > 0.6):
				thin.append(hit)
	print("POSTS: %d thin things: %s" % [thin.size(), thin.map(func(q: Vector3) -> String: return str((q - at).snappedf(0.1)))])
	for post: Vector3 in thin.slice(0, 4):
		for cross_: float in [0.0, PI * 0.5]:
			var best: Array = []
			for i in 8:                       # the longest free line by it
				var d := Vector3(sin(i * TAU / 8.0), 0, cos(i * TAU / 8.0))
				var line := PackedVector3Array()
				for k in range(-7, 8):
					var want := post + d.cross(Vector3.UP) * 0.65 + d * (k * CELL)
					var c := Vector3i(roundi((want.x - at.x) / CELL), roundi((post.y - 1.55 - at.y) / 1.5), roundi((want.z - at.z) / CELL))
					if got.has(c):
						line.append(Vector3(at.x + c.x * CELL, got[c][0], at.z + c.z * CELL))
				if best.is_empty() or line.size() > (best[0] as PackedVector3Array).size():
					best = [line, d]
			var way: PackedVector3Array = best[0]
			if way.size() < 6:
				print("POST at %s: no way by it" % str((post - at).snappedf(0.1)))
				continue
			_pc.actor.global_position = way[0] + Vector3.UP * 0.05
			_pc.cam_yaw = atan2((best[1] as Vector3).x, (best[1] as Vector3).z) + PI + cross_
			await _film("posts", 40)
			var most := 0.0
			var swings := 0
			var side_was: float = _pc.room_lens._want_side
			for back in 2:
				for p in way:
					for i in 30:
						var d := Vector3(p.x - _pc.actor.global_position.x, 0, p.z - _pc.actor.global_position.z)
						if d.length() < 0.2:
							break
						_pc.actor.command(&"move", {"dir": d.normalized(), "sprint": false})
						var was := _pc.cam.global_position - _pc.actor.global_position
						await _film("posts", 1)
						var now := _pc.cam.global_position - _pc.actor.global_position
						most = maxf(most, absf(Vector2(was.x, was.z).angle_to(Vector2(now.x, now.z))))
						if _pc.room_lens._want_side != side_was:
							side_was = _pc.room_lens._want_side
							swings += 1
				way.reverse()
			_pc.actor.command(&"move", {"dir": Vector3.ZERO, "sprint": false})
			print("  [FAIL] POST at %s looking %s :: %d steps there and back, the lens goes round him at most %.1f degrees in a tick, %d changes of shoulder" % [str((post - at).snappedf(0.1)), "ahead" if cross_ == 0.0 else "across", way.size(), rad_to_deg(most), swings])


## Tight places of the Flagon where somebody stops (the hall's own metres, +z to its door): between the settle and the back window by the
## hearth, and behind the settle.
const STANDS := {"between the settle and the window": Vector3(2.55, 0, -3.95), "behind the settle": Vector3(4.2, 0, -3.5)}
var _stood_before := {}
var _stood := {}                    # place -> [looks, of them without him, where]


## He stands still there and looks twelve ways: is he to be seen, a second after he has turned?
func _stands(e: Dictionary) -> void:
	var out := (e["out_dir"] as Vector3).normalized()
	var got := _flood(e["inside"], -out)
	for name: String in STANDS:
		var to: Vector3 = (e["room_center"] as Vector3) + out * (STANDS[name] as Vector3).z + Vector3.UP.cross(out) * (STANDS[name] as Vector3).x
		var best := Vector3.INF
		for c: Vector3i in got:
			var p := Vector3((e["inside"] as Vector3).x + c.x * CELL, got[c][0], (e["inside"] as Vector3).z + c.z * CELL)
			if absf(p.y - to.y) < 0.3 and p.distance_to(to) < best.distance_to(to):
				best = p
		_pc.actor.command(&"move", {"dir": Vector3.ZERO, "sprint": false})
		_pc.actor.global_position = best + Vector3.UP * 0.05
		_pc.actor.velocity = Vector3.ZERO
		_from = e["inside"]
		await _film("stands", 30)
		var row := [0, 0, PackedStringArray()]
		for look in 12:
			for i in 20:
				_pc.cam_yaw += TAU / 12.0 / 20.0
				await _film("stands", 1)
			await _film("stands", 60)
			var without := 0
			for i in 20:
				await _film("stands", 1)
				without += int(_pc.own_view_t > 0.0 or _pc.actor.rig.fade >= 0.5)
			row[0] += 1
			row[1] += int(without > 0)
			if without > 0:
				row[2].append("yaw %.0f %d ticks %s arm %.2f of %.2f raise %.2f stopped by %d, %s" % [rad_to_deg(_pc.cam_yaw - atan2(out.x, out.z)), without, "own eyes" if _pc.room_lens.out else "at his head", _pc.room_lens.arm, _pc.room_lens.room_m, _pc.room_lens._raise, _pc.room_lens.stopped_by, _pc.room_lens._stop])
		row[2].append("he stood %.2f m from there, room %.1f" % [Vector2(_pc.actor.global_position.x - to.x, _pc.actor.global_position.z - to.z).length(), _room(_pc.actor.global_position)])
		_stood[name] = row


func _floor(from: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 4.0, 1)
	if _pc != null and is_instance_valid(_pc) and _pc.actor != null:
		q.exclude = [_pc.actor.get_rid()]
	var h := root.get_world_3d().direct_space_state.intersect_ray(q)
	return (h["position"] as Vector3).y if not h.is_empty() else -INF


## Where he can go from `at`: cell -> [floor, the cell he comes from, steps].
func _flood(at: Vector3, ahead := Vector3.ZERO) -> Dictionary:
	var cap := CapsuleShape3D.new()
	cap.radius = 0.27
	cap.height = 1.1
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.collision_mask = 1
	if _pc != null and _pc.actor != null:
		q.exclude = [_pc.actor.get_rid()]
	var space := root.get_world_3d().direct_space_state
	var out := {Vector3i.ZERO: [at.y, null, 0]}
	var todo: Array[Vector3i] = [Vector3i.ZERO]
	while not todo.is_empty() and out.size() < 5000:
		var c: Vector3i = todo.pop_front()
		var y: float = out[c][0]
		for w: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var p := Vector3(at.x + (c.x + w.x) * CELL, y + 0.9, at.z + (c.z + w.y) * CELL)
			if ahead != Vector3.ZERO and (p - at).dot(ahead) < -0.4:
				continue                                  # not out at the door he came in by
			var fy := _floor(p)
			if absf(fy - y) > STEP:
				continue
			var d := Vector3i(c.x + w.x, roundi((fy - at.y) / 1.5), c.z + w.y)
			if out.has(d):
				continue
			q.transform = Transform3D(Basis.IDENTITY, Vector3(p.x, fy + STEP + 0.6, p.z))
			if not space.intersect_shape(q, 1).is_empty():
				continue
			out[d] = [fy, c, int(out[c][2]) + 1]
			todo.append(d)
	return out


func _way(got: Dictionary, to: Variant, at: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	var c: Variant = to
	while c != null:
		out.append(Vector3(at.x + (c as Vector3i).x * CELL, got[c][0], at.z + (c as Vector3i).z * CELL))
		c = got[c][1]
	out.reverse()
	return out


## How much room is about a place: the four nearest of twelve level rays.
func _room(p: Vector3) -> float:
	var ds: Array[float] = []
	for i in 12:
		var d := Vector3(sin(i * TAU / 12.0), 0, cos(i * TAU / 12.0)) * 6.0
		var h := root.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.3, p + Vector3.UP * 1.3 + d, 1))
		ds.append(6.0 if h.is_empty() else (p + Vector3.UP * 1.3).distance_to(h["position"]))
	ds.sort()
	return ds[0] + ds[1] + ds[2] + ds[3]


func _walk(name: String, at: Vector3, ahead: Vector3, from := Vector3.INF) -> void:
	var a := _pc.actor
	a.anim.ready = false
	_from = at
	_pc.set_view(StringName(String(_args.view)))
	_pc.cam.make_current()
	_pc.cam_yaw = atan2(ahead.x, ahead.z) + PI
	_pc.cam_pitch = -0.15
	await _film(name, 20)
	if from.is_finite():
		await _along(name, PackedVector3Array([from, at]))
	var got := _flood(at, ahead if name != "delve" else Vector3.ZERO)
	var top: Variant = null
	var low: Variant = null
	var far: Variant = null
	var tight: Variant = null
	var least := INF
	for c: Vector3i in got:
		var p := Vector3(at.x + c.x * CELL, got[c][0], at.z + c.z * CELL)
		if absf(p.y - at.y) < 0.5 and (p - at).dot(ahead) > 0.5:
			if far == null or int(got[c][2]) > int(got[far][2]):
				far = c
			if int(got[c][2]) > 4 and _room(p) < least:
				least = _room(p)
				tight = c
		if got[c][0] > at.y + 1.8 and (top == null or int(got[c][2]) > int(got[top][2])):
			top = c
		if got[c][0] < at.y - 1.8 and (low == null or int(got[c][2]) > int(got[low][2])):
			low = c
	print("%s: %d places to stand, far %s, tight %s (%.2f), up %s, down %s" % [name, got.size(), far, tight, least, top, low])
	var brief := _args.has("brief")
	var before: Variant = null                 # three metres and a half into the room (the bar), then the stair's foot, then its head
	var foot: Variant = null
	if brief and top != null:
		var c: Variant = top
		while c != null:
			if absf(float(got[c][0]) - at.y) < 0.1:
				foot = c
				break
			c = got[c][1]
	for c: Vector3i in got:
		var p := Vector3(at.x + c.x * CELL, got[c][0], at.z + c.z * CELL)
		if absf(p.y - at.y) < 0.3 and (before == null or p.distance_to(at + ahead * 3.5) < Vector3(at.x + before.x * CELL, got[before][0], at.z + before.z * CELL).distance_to(at + ahead * 3.5)):
			before = c
	for to: Variant in (([before, foot, top] if top != null else [tight, far]) if brief else [far, tight, top, low]):
		if to == null:
			continue
		var here: Vector3 = a.global_position
		var back := Vector3i(roundi((here.x - at.x) / CELL), roundi((here.y - at.y) / 1.5), roundi((here.z - at.z) / CELL))
		if got.has(back) and back != Vector3i.ZERO:
			var w := _way(got, back, at)
			w.reverse()
			await _along(name, w, brief or to != far)
		await _along(name, _way(got, to, at))
		var slow := 110 if brief else 200
		for i in slow:                                         # looks round there
			_pc.cam_yaw += TAU / slow
			await _film(name, 1)
		_tell()


## As somebody plays: he turns with the mouse in strokes, holds "forward" while he looks where he goes, uses what stands there and looks
## about him with his back to it.
func _by_hand(name: String, h: Dictionary, out: Vector3) -> void:
	_pc.actor.anim.ready = false
	_from = _pc.actor.global_position
	_pc.set_view(StringName(String(_args.view)))
	_pc.cam.make_current()
	_pc.cam_yaw = atan2(-out.x, -out.z) + PI
	_pc.cam_pitch = -0.15
	await _film(name, 20)
	var at := _pc.actor.global_position
	var got := _flood(at, -out)
	for l: Dictionary in h["looks"]:
		if String(l["floor"]) != "g":
			continue
		var to: Variant = null
		var near := 0.6
		for cell: Vector3i in got:
			var d := Vector3(at.x + cell.x * CELL, got[cell][0], at.z + cell.z * CELL).distance_to(l["pos"])
			if d < near:
				near = d
				to = cell
		if to == null:
			continue
		var here := _pc.actor.global_position
		var back := Vector3i(roundi((here.x - at.x) / CELL), roundi((here.y - at.y) / 1.5), roundi((here.z - at.z) / CELL))
		if got.has(back) and back != Vector3i.ZERO:
			var w := _way(got, back, at)
			w.reverse()
			await _hand_along(name, w)
		await _hand_along(name, _way(got, to, at))
		print("%s: at the %s" % [name, l["kind"]])
		await _press(&"interact")
		await _film(name, 50)
		await _press(&"ui_cancel")
		for stroke: float in [0.9, 0.9, 0.0, 1.2, 0.0, -2.0, -1.0]:      # looks about him, in strokes
			var goal := _pc.cam_yaw + stroke
			for i in 22:
				_mouse(goal)
				await _film(name, 1)
	_tell()


func _mouse(goal: float) -> void:
	var m := InputEventMouseMotion.new()
	m.relative = Vector2(-clampf(angle_difference(_pc.cam_yaw, goal) * 0.25, -0.09, 0.09) / (PlayerController.SENS * clampf(_pc.mouse_sensitivity, 0.2, 4.0)), 0.0)
	_pc._apply_mouse_motion(m)


func _press(what: StringName) -> void:
	for down: bool in [true, false]:
		var ev := InputEventAction.new()
		ev.action = what
		ev.pressed = down
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
		await process_frame
		await process_frame


func _hand_along(name: String, way: PackedVector3Array) -> void:
	for i in range(0, way.size()):
		if i % 3 != 0 and i != way.size() - 1:
			continue
		for k in 90:
			var d := way[i] - _pc.actor.global_position
			d.y = 0.0
			if d.length() < 0.25:
				break
			var goal := atan2(d.x, d.z) + PI
			_mouse(goal)
			if absf(angle_difference(_pc.cam_yaw, goal)) < 0.5:
				Input.action_press(&"move_forward")
			else:
				Input.action_release(&"move_forward")
			await _film(name, 1)
	Input.action_release(&"move_forward")


func _along(name: String, way: PackedVector3Array, quiet := false) -> void:
	var a := _pc.actor
	for p in way:
		if _args.has("most") and _shot > int(_args.most) * (3 if name == "flagon" else 1):
			break
		for i in 60:
			var d := Vector3(p.x - a.global_position.x, 0, p.z - a.global_position.z)
			if d.length() < 0.2:
				break
			d = d.normalized()
			_pc.cam_yaw = lerp_angle(_pc.cam_yaw, atan2(d.x, d.z) + PI, 0.06)
			a.command(&"move", {"dir": d, "sprint": false})
			if quiet:
				await physics_frame
				await process_frame
			else:
				await _film(name, 1)
	a.command(&"move", {"dir": Vector3.ZERO, "sprint": false})


## Whether a lens at `lens` is in a wall or past one, asked from over his head: a wall is what is thicker than a post, or as thin as you like and
## without an end within 0.35 m to both sides, or above and below. (An own sum, not RoomLens's.)
static func in_a_wall(space: PhysicsDirectSpaceState3D, from: Vector3, lens: Vector3, excl: Array[RID]) -> bool:
	var ray := func(a: Vector3, b: Vector3) -> Dictionary: return space.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1, excl))
	var h: Dictionary = ray.call(from, lens)
	if h.is_empty():
		return false
	var way := from.direction_to(lens)
	var at: Vector3 = h["position"]
	var b: Dictionary = ray.call(at + way * 1.0, at)
	if b.is_empty() or at.distance_to(b["position"]) > 0.33:
		return true
	var side := way.cross(Vector3.UP).normalized()
	for e: Vector3 in [side, side.cross(way).normalized()]:
		var ends := 0
		for k: float in [0.35, -0.35]:
			ends += int((ray.call(at + e * k - way * 0.1, at + e * k + way * 0.4) as Dictionary).is_empty())
		if ends == 2:
			return false
	return true


## Neither from his head nor from over it is there a clear line to the lens: his head where it is drawn (on a stair his body is lifted step by step).
static func past_a_wall(pc: PlayerController) -> bool:
	for up: float in [0.1, 0.25]:
		if not in_a_wall(pc.actor.get_world_3d().direct_space_state, (pc.actor.rig.bones[&"head"] as Node3D).global_position + Vector3(0.0, up * pc.body_scale, 0.0), pc.cam.global_position, [pc.actor.get_rid()]):
			return false
	return true


## What stands there: how far from his crown, which way it looks, how thick, and whether the lens's own line, from `begins`, meets it too.
func _what_wall() -> String:
	var space := root.get_world_3d().direct_space_state
	var out := ""
	for from: Vector3 in [(_pc.actor.rig.bones[&"head"] as Node3D).global_position + Vector3(0.0, 0.1, 0.0), _pc.room_lens.begins]:
		var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, _pc.cam.global_position, 1, [_pc.actor.get_rid()]))
		if h.is_empty():
			out += "clear "
			continue
		var way := from.direction_to(_pc.cam.global_position)
		var b := space.intersect_ray(PhysicsRayQueryParameters3D.create((h["position"] as Vector3) + way, h["position"], 1, [_pc.actor.get_rid()]))
		out += "%.2f of %.2f n %s deep %.2f " % [from.distance_to(h["position"]), from.distance_to(_pc.cam.global_position), (h["normal"] as Vector3).snappedf(0.1), 1.0 if b.is_empty() else (h["position"] as Vector3).distance_to(b["position"])]
	return out + "up %.2f" % (_pc.cam.global_position.y - _pc.actor.global_position.y)


var _new_hall := false             # (not the room behind the door of older journeys)
var _sum := {}
var _from := Vector3.ZERO


## Of every tick: ROOM, his own eyes (OUT), on the way from one to the other, cut above the hips; how often it changed; the wall nearest the lens.
func _count(name: String) -> void:
	if not _sum.has(name):
		_sum[name] = {"n": 0, "room": 0, "out": 0, "between": 0, "cut": 0, "changes": 0, "was": -1, "near": INF, "bare": 0, "wall": 0, "wall_at": "", "blind": 0, "askew": 0.0, "ghosts": 0, "gone": 0, "people": 0}
	var s: Dictionary = _sum[name]
	var cam := _pc.cam
	var is_out := _pc.own_view_t >= 1.0
	var there := _pc.own_view_t <= 0.0 and _pc.actor.rig.fade < 0.5
	if _pc.actor.is_down():               # (laid on the ground he has no belt to show)
		return
	s.n += 1
	var kind: String = "out" if is_out else ("room" if there else "between")
	s[kind] += 1
	var y := 0.0
	var x := 0.0
	if there:
		var hips := cam.global_transform.affine_inverse() * (_pc.actor.rig.bones[&"torso"] as Node3D).global_position
		var half := tan(deg_to_rad(cam.fov) * 0.5) * maxf(-hips.z, 0.01)
		y = hips.y / half
		x = hips.x / (half * 16.0 / 9.0)
		if hips.z > 0.0 or absf(hips.y) > half or absf(hips.x) > half * 16.0 / 9.0:
			s.cut += 1
			kind = "cut"
	if kind != String(s.get("kind", "room")):           # where it goes from one to another
		if not s.has("notes"):
			s["notes"] = PackedStringArray()
		if (s["notes"] as PackedStringArray).size() < 80:
			var mid := _pc.actor.global_position - _from
			s["notes"].append("%d %s at %.1f/%.1f/%.1f yaw %.0f %s arm %.2f of %.2f hips %.2f/%.2f own %.1f mix %.1f, pitch %.2f of %.2f, fov %.0f of +%.0f, belt %.2f of %.2f up, lens %.2f up, %.2f off" % [s.n, kind, mid.x, mid.y, mid.z, rad_to_deg(_pc.cam_yaw),
				"R" if _pc._in_room else "O", _pc.cam_hit_distance, _pc.room_lens.room_m, x, y, _pc.own_view_t, _pc._mix, cam.global_rotation.x, _pc.cam_pitch, cam.fov, _pc.room_lens.fov_add,
				(_pc.actor.rig.bones[&"torso"] as Node3D).global_position.y - _pc.actor.global_position.y, _pc.room_lens._belt_y, cam.global_position.y - _pc.actor.global_position.y, -(cam.global_transform.affine_inverse() * (_pc.actor.rig.bones[&"torso"] as Node3D).global_position).z])
	s["kind"] = kind
	if past_a_wall(_pc):
		s.wall += 1
		if String(s.wall_at).length() < 900:
			var w := _pc.actor.global_position - _from
			s.wall_at += "%d at %.1f/%.1f/%.1f arm %.2f own %.1f mix %.1f %s, %s; " % [s.n, w.x, w.y, w.z, _pc.cam_hit_distance, _pc.own_view_t, _pc._mix, "R" if _pc._in_room else "O", _what_wall()]
	var gone := 0
	var half_gone := false
	for g: Node in get_nodes_in_group(VoxelRig.GROUP):
		var rig := g as VoxelRig
		if rig != null and rig != _pc.actor.rig and rig.is_visible_in_tree() and rig.global_position.distance_to(cam.global_position) < 6.0:
			s.people = maxi(s.people, 1)
			gone += int(rig.fade > 0.98)
			half_gone = half_gone or rig.fade > 0.05 and rig.fade < 0.98
	s.gone += int(gone > 1)
	s.ghosts += int(half_gone)
	var state := 1 if is_out else (0 if there else int(s.was))
	s.changes += int(state != int(s.was) and int(s.was) >= 0)
	s.was = state
	var q := PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position - cam.global_basis.z * 6.0, 1, [_pc.actor.get_rid()])
	q.hit_back_faces = false              # (from within a wall its own face is not drawn)
	# where the key "forward" goes, beside the middle of the picture (his own head moves a little with his step). With a foe on him
	# the lens looks across his line, and they cross at the foe: test_fight_axis asks that.
	if _pc._mix <= 0.0 and absf(_pc._fight_turn) < 0.02:
		s.askew = maxf(s.askew, absf(angle_difference(_pc.steps_yaw(), atan2(cam.global_basis.z.x, cam.global_basis.z.z))))
	# a wall all over the picture, whoever's eyes it is: at its middle and near its corners
	var half_y := tan(deg_to_rad(cam.fov) * 0.5) * 0.75
	var all := not there
	for to: Vector2 in [Vector2.ZERO, Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		if all:
			var way := cam.global_basis * Vector3(to.x * half_y * 16.0 / 9.0, to.y * half_y, -1.0)
			q.to = cam.global_position + way * 1.0
			all = not root.get_world_3d().direct_space_state.intersect_ray(q).is_empty()
	s.blind += int(all)
	q.to = cam.global_position - cam.global_basis.z * 6.0
	var h := root.get_world_3d().direct_space_state.intersect_ray(q)
	if not h.is_empty():
		var d := cam.global_position.distance_to(h["position"])
		s.near = minf(s.near, d if not is_out else INF)
		s.bare += int(d < 0.8 and not is_out)              # (with his own eyes he may look at a wall)


func _tell() -> void:
	for name: String in _sum:
		var s: Dictionary = _sum[name]
		var n := maxf(s.n, 1) / 100.0
		print("LENS %s: %d ticks, ROOM %.0f %%, OUT %.0f %%, between %.1f %%, cut above the hips %.1f %%, %d changes; nearest wall before the lens %.2f m, nearer than 0.8 m %.1f %%; in or behind a wall %d ticks %s; people half gone %d ticks, more than one gone %d; he is not there and a wall is all the picture %d ticks; \"forward\" at most %.1f degrees beside the middle" % [
			name, s.n, s.room / n, s.out / n, s.between / n, s.cut / n, s.changes, s.near, s.bare / n, s.wall, s.wall_at, s.ghosts, s.gone, s.blind, rad_to_deg(s.askew)])
		if _args.has("notes"):
			print("NOTES %s: %s" % [name, "\n   ".join(s.get("notes", PackedStringArray()))])


func _film(name: String, ticks: int) -> void:
	for i in ticks:
		if _args.has("most") and _shot > int(_args.most) * (3 if name == "flagon" else 1):
			return
		await physics_frame
		if _late == null:
			_late = Late.new()
			root.add_child(_late)
		await _late.done
		_shot += 1
		_pc.actor.hp = maxf(_pc.actor.hp, 100.0)          # (the delve's own people do not end the walk)
		_count(name)
		if _shot % int(_args.every) == 0 and String(_args.get("pics", "1")) == "1":
			await RenderingServer.frame_post_draw
			var im := root.get_texture().get_image()
			im.resize(640, 360, Image.INTERPOLATE_BILINEAR)
			var f := FileAccess.open("%s/views.txt" % _out, FileAccess.READ_WRITE if _n > 0 else FileAccess.WRITE)
			f.seek_end()
			f.store_line("%s_%04d %s %.2f m" % [name, _shot, "own eyes" if _pc.own_view_t >= 1.0 else ("third, he is not drawn" if _pc.actor.rig.fade >= 0.5 else "third"),
				_pc.cam.global_position.distance_to((_pc.actor.rig.bones[&"head"] as Node3D).global_position)])
			f.close()
			im.save_jpg("%s/%s_%04d.jpg" % [_out, name, _shot], 0.82)
			_n += 1

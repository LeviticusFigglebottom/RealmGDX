extends SceneTree
## QA AUDIT_8, the lead's order of 24 December 12:35 ET: every wild place of the country LOOKED AT and USED. He is set down 26 m from
## it (HARNESS), walks up by keys, reads the words on the HUD, presses E, reads the card, and presses its first choices one after
## the other as a player would. For each: can it be reached, do words come, how many choices, what does each do, how much is
## drawn there (boxes of meshes within 14 m that are no ground and no plant), does it hold him. part=0/2 kinds=a,b n=N out=<dir>:
## with a folder and a window, two pictures of each (llvmpipe, NOT GPU-verified).  REALM_REGION=1 in the environment.
const Plan_ := preload("res://world/region/region_plan.gd")
const PT := preload("res://tests/qa/pt2/pt_lib.gd")
var p: PT
var part := Vector2i(0, 1)
var kinds: PackedStringArray = []
var n_max := 999
var out := ""
var vp: SubViewport
var cam: Camera3D
const NOT := ["leave", "farewell"]


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		match kv[0]:
			"part": part = Vector2i(int(kv[1].get_slice("/", 0)), int(kv[1].get_slice("/", 1)))
			"kinds": kinds = kv[1].split(",", false)
			"n": n_max = int(kv[1])
			"out": out = kv[1]
	p = PT.new(self, "places%d" % part.x)
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
		root.scaling_3d_scale = 0.3
	if not await p.boot_clicks("sandbox", 1):
		quit(1)
		return
	await p.idle(3.0)
	await p.key("ENTER")
	await p.idle(1.0)
	await p.close_all()
	if out != "":
		RenderingServer.render_loop_enabled = false
		root.disable_3d = true
		vp = SubViewport.new()
		vp.size = Vector2i(960, 600)
		vp.world_3d = root.world_3d
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		root.add_child(vp)
		cam = Camera3D.new()
		cam.far = 500.0
		vp.add_child(cam)
		cam.current = true
	var pls := ValleyLife.of(p.v).provider("places") as ValleyPlaces
	pls.ensure_plan(p.v)
	var by_kind := {}
	for r: Dictionary in pls.plan_list:
		by_kind[String(r.poi)] = int(by_kind.get(String(r.poi), 0)) + 1
	print("[place] %d places of %d kinds, %d nests and grounds: %s" % [pls.plan_list.size(), by_kind.size(), pls.nest_list.size(), JSON.stringify(by_kind)])
	var todo: Array = []
	var seen := {}
	for r: Dictionary in pls.country_list:                       # one of each kind is enough
		if not seen.has(String(r.poi)) and (kinds.is_empty() or kinds.has(String(r.poi))):
			seen[String(r.poi)] = true
			todo.append(r)
	var done := 0
	for i in todo.size():
		if i % part.y != part.x or done >= n_max:
			continue
		done += 1
		await one(pls, todo[i])
	print("[place] %d looked at; errors %d %s" % [done, p.trap.count, str(p.trap.lines).left(1500)])
	quit(0)


## Boxes of what is drawn near by, ground, water and plants left out: is there a body at all?
func drawn(at: Vector3) -> Array:
	var got: Array = []
	for g: Node in p.v.find_children("*", "GeometryInstance3D", true, false):
		var n := g as GeometryInstance3D
		if not n.is_visible_in_tree() or p.v.player_actor.is_ancestor_of(n):
			continue
		var box := n.global_transform * n.get_aabb()
		if box.size.x > 40.0 or box.size.z > 40.0 or box.size.y < 0.25:
			continue
		var c := box.get_center()
		if Vector2(c.x - at.x, c.z - at.z).length() > 14.0:
			continue
		var nm := "%s/%s" % [n.get_parent().name, n.name]
		got.append([nm, snappedf(box.size.y, 0.1), snappedf(maxf(box.size.x, box.size.z), 0.1)])
	return got


func one(pls: ValleyPlaces, r: Dictionary) -> void:
	var at: Vector3 = r.pos
	var id := String(r.id)
	var from := Vector3.INF
	var w := p.v.world
	for k in 8:                                                   # the side with even ground to stand on
		var q := at + Vector3(sin(k * TAU / 8.0), 0, cos(k * TAU / 8.0)) * 26.0
		if from == Vector3.INF or absf(w.ground_y_at(q.x, q.z) - at.y) < absf(w.ground_y_at(from.x, from.z) - at.y):
			from = q
	var t := Time.get_ticks_msec()
	var hr := float(p.v.atmosphere_rig.get_hour())
	if OS.get_cmdline_user_args().has("day=1") and (hr < 9.0 or hr > 15.5):       # HARNESS: by daylight, or half of it cannot be judged
		ValleyOrientation.pass_minutes(p.v, int(fposmod(10.0 - hr, 24.0) * 60.0))
		await p.idle(1.0)
	await set_down(from)
	while p.v.world.is_held(p.v.player_actor):
		await process_frame
	await wait_body(at, String(r.poi))
	while w.is_held(p.v.player_actor) and Time.get_ticks_msec() - t < 90000:
		await process_frame
	var wait := Time.get_ticks_msec() - t
	await p.idle(1.5)
	p.look_at(at)
	var dr := drawn(at)
	if out != "":
		await shots(id, at, from)
	var reach := pls.reach_of(id)
	var left := await p.walk_keys(at, minf(maxf(1.2, reach * 0.5), 3.0), 25.0)
	await p.idle(0.8)
	var hud := p.hud_prompt()
	var blocked := p._what_blocks(at).left(150) if left > reach else ""
	if hud == "" and left > reach:
		await set_down(at + (from - at).normalized() * minf(reach * 0.6, 3.0))          # HARNESS: he could not walk there
		p.look_at(at)
		await p.idle(0.8)
		hud = p.hud_prompt()
	var acts: Array = []
	var card := ""
	if hud != "":
		await p.key("E")
		await p.idle(0.7)
		card = p.card_text()
		var ids := p.card_ids()
		for c: String in ids:
			if NOT.any(func(x: String) -> bool: return c.contains(x)) or acts.size() >= 5:
				continue
			if p.card_ids().is_empty():                                # the card has closed: again
				await p.close_all()
				await p.idle(0.4)
				await p.key("E")
				await p.idle(0.6)
			if not p.card_ids().has(c):
				continue
			var n_t := p.toasts.size()
			var hp0: Variant = p.state().hp
			var pu0 := p.purse()
			var m0 := p.tick()
			pls.last_outcome = {}
			await p.press_card(c)
			await p.idle(0.9)
			acts.append({"do": c, "says": str(pls.last_outcome.get("text", "")).left(200), "min": p.tick() - m0, "purse": p.purse() - pu0, "hp": "%s>%s" % [str(hp0), str(p.state().hp)], "told": p.toasts.slice(n_t).map(func(x: Dictionary) -> String: return String(x.text).left(90))})
	await p.close_all()
	print("[place] %s | %s | %s | %s | ground came in %d ms | walked to %.1f of 26 m%s | words '%s' | (my counter, blind to merged bodies: %d %s) | card: %s" % [r.poi, id, land(at), String(r.get("how", "")), wait, left, (" BLOCKED " + blocked) if blocked != "" else "", hud, dr.size(), JSON.stringify(dr.slice(0, 6)), card.left(420)])
	for x: Dictionary in acts:
		print("[place]      %s" % JSON.stringify(x))


func land(at: Vector3) -> String:
	return Plan_.dominant_biome_at(p.v.world.region.design.plan, at.x, at.z)


func shots(id: String, at: Vector3, from: Vector3) -> void:
	var ims: Array = []
	var w := p.v.world
	for k: Array in [[from, 2.0, 60.0], [at + (from - at).normalized() * 9.0, 2.2, 65.0]]:
		var e: Vector3 = k[0]
		var eye := Vector3(e.x, w.ground_y_at(e.x, e.z) + float(k[1]), e.z)
		cam.fov = k[2]
		cam.global_transform = Transform3D(Basis.looking_at(at + Vector3(0, 1.2, 0) - eye), eye)
		cam.force_update_transform()
		RenderingServer.camera_set_transform(cam.get_camera_rid(), cam.global_transform)
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		RenderingServer.force_draw(false)
		var im := vp.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		ims.append(im)
	var s := Image.create(1920, 600, false, Image.FORMAT_RGB8)
	s.blit_rect(ims[0], Rect2i(0, 0, 960, 600), Vector2i.ZERO)
	s.blit_rect(ims[1], Rect2i(0, 0, 960, 600), Vector2i(960, 0))
	s.save_jpg(out.path_join(id.replace(":", "_") + ".jpg"), 0.85)


## On the country's own ground (LifeJourney.stand asks Belorgard's landscape, which out here lies up to 100 m too deep: the first
## run fell through the world four times by my own hand).
## The body of the place stands (HARNESS: this renderer is slower than the walk; in play it stands 0 to 3 s after the ground).
func wait_body(at: Vector3, kind: String) -> void:
	if not PoiBody.has_body(kind):
		return
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 90000:
		for n: Node in root.find_children("Walls", "", true, false):
			if n is Node3D and Vector2((n as Node3D).global_position.x - at.x, (n as Node3D).global_position.z - at.z).length() < 30.0:
				await p.idle(3.0)
				return
		await p.idle(0.5)
	print("[place] %s: no body after 90 s" % kind)


func set_down(to: Vector3) -> void:
	var w := p.v.world
	w.teleport_player(p.v.player_actor, Vector3(to.x, w.ground_y_at(to.x, to.z) + 0.1, to.z))
	p.v.player_actor.velocity = Vector3.ZERO
	await p.frames(3)

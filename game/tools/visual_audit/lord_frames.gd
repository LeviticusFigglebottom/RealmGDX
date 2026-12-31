extends "res://tools/visual_audit/dungeon_kind_frames.gd"
## The lords of the halls (data/creatures/boss_*.json) in their own hall and its light, beside a man, at every moment that
## matters: standing, each tell, struck, staggered, dying, and through a man's own eyes from behind his shield.
##   godot --path game --script res://tools/visual_audit/lord_frames.gd -- out=<dir> kinds=barrow,cave tier=3 [lords=a,b] [only=rear,dead]

const LORDS := {"barrow": "boss_barrow_king", "cave": "boss_pillar_troll", "lair": "boss_roost_dragon", "catacomb": "boss_bone_lich", "warren": "boss_goblin_warchief",
	"delve_hold": "boss_forge_thrall", "lava_depth": "boss_obsidian_warden", "sunken_temple": "boss_deep_serpent",
	"beast_nest": "boss_den_mother", "fey_hollow": "boss_bog_hag", "flooded_depth": "boss_naga_oracle"}
## strip=rear,strike films those clips from in front and through his own eyes. body=<id> puts another lord into the hall (a hall has more than one that may hold it); body_<kind>=<id> for each of several kinds).
## at=pillar:0,rise:.5,dead:1:6 films just these moments (the third number: seconds since it ended), what he carries in his hand; baked=0 builds the bodies from their files (after a change, before the bake).


func _kind(kind: String) -> void:
	if kind == "lair":
		((SiteDungeonPlanner.theme_kinds().kinds as Dictionary)[kind] as Dictionary)["last_style"] = "roost"
	await super._kind(kind)


func _level(kind: String, lv: int, nl: int, _want: Array, _seen: Dictionary) -> void:
	if lv < nl - 1:
		return
	CreatureLibrary.use_baked = String(_args.get("baked", "1")) != "0"
	var st := _lv.world.site_dungeons.state(SLOT)
	var b: Dictionary = st.built
	var best: DungeonBestiary = st.bestiary
	var id := String(_args.get("body_" + kind, _args.get("body", LORDS.get(kind, ""))))
	var room := ""
	for r: Dictionary in (st.plan.levels[lv] as Dictionary).rooms.values():
		if String(r.role) == "boss":
			room = String(r.id)
	best.occupants.clear()                       # nobody else in it
	best.visible = false
	var sp := CreatureLibrary.spec_of(id)
	var tall := float(sp["stature"]["height"])
	var off := float(sp["stature"]["radius"]) + (2.3 if tall < 5.0 else 12.5)
	var rm: Dictionary = b.rooms[room]
	var fy := float((rm.lo as Vector3i).y)
	# he stands where there is most room round him, and looks the way it is longest
	var at := Vector3.ZERO
	var yaw := 0.0
	var most := -1.0
	for z in range(rm.lo.z + 16, rm.hi.z - 15, 12):
		for x in range(rm.lo.x + 16, rm.hi.x - 15, 12):
			var c := Vector3(x, fy + 14.0, z)
			if not _open(b, c) or _open(b, Vector3(x, fy - 2.0, z)):
				continue
			var rays: Array[float] = []
			for i in 16:
				var d := 0.0
				while d < 160.0 and _open(b, c + Vector3(sin(TAU * i / 16.0), 0.0, cos(TAU * i / 16.0)) * d):
					d += 4.0
				rays.append(d)
			var s := minf(float(rays.min()), 70.0) * 3.0 + float(rays.max())
			if s > most:
				most = s
				at = Vector3(x, fy, z)
				yaw = TAU * rays.find(rays.max()) / 16.0
	var here := _w(b, at)
	var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
	var side := Vector3(fwd.z, 0.0, -fwd.x)
	print("LORD %s in %s: at %s, room to %.0f" % [id, room, here, most])
	var crowd := CreatureCrowd.make("Lord", id, [], 1, true)
	crowd.layers |= InteriorView.BODY_LAYER
	best.get_parent().add_child(crowd)
	var play := CreatureCrowd.Play.new()
	var show := func(clip: String, phase: float, coat := 0, over := 0.0) -> void:
		play.clip = int((crowd.motion_clips[clip] as Dictionary)["i"])
		play.phase = phase
		play.fade = 0.0
		play.over = over
		play.blood = float(_args.get("blood", "0"))
		crowd.begin()
		crowd.add(Transform3D(Basis(Vector3.UP, yaw), crowd.to_local(here)), play, coat)
		crowd.finish()
	var a := _lv.player_actor
	_args["hero"] = "1"
	var man := here + fwd * 0.2 + side * -(float(sp["stature"]["radius"]) + 1.3)      # to his right
	_lv.world.teleport_player(a, man + Vector3(0, 0.1, 0))
	a.face_yaw = yaw
	a.rotation.y = yaw
	await _frames(4)
	var far := off + 0.9 + tall * 0.42
	_cam.fov = 52.0 if tall < 5.0 else 70.0
	var eye := here + fwd * far + side * 0.8 + Vector3(0, 1.75, 0)
	if tall >= 5.0:                             # from the front it is a tower: from its shoulder one sees what it is
		eye = here + fwd * (far * 0.86) + side * far * 0.62 + Vector3(0, 2.4, 0)
	var look := here + Vector3(0, minf(tall * 0.5, 5.0), 0)
	var only: Array = Array(String(_args.only).split(",")) if _args.has("only") else []
	var feint_t := float((sp.get("feint", {}) as Dictionary).get("turn", 0.5))
	var shots := [["stand", 0.0], ["rear", 1.0], ["strike", 0.58], ["rear2", 1.0], ["strike2", 0.55], ["blow", 0.5], ["feint", feint_t], ["gaze", 0.6], ["signature", 0.4], ["hurt", 0.35], ["reel", 0.5], ["rest", 0.0], ["dead", 0.25], ["dead", 0.45], ["dead", 0.65], ["dead", 1.0]]
	if _args.has("at"):
		only = ["at"]
		var fire: Node3D = null
		if sp.has("fire"):
			fire = (load("res://creatures/lord_fire.gd") as GDScript).new()
			best.get_parent().add_child(fire)
			fire.call("build", sp)
		var with_it := maxi(0, (sp.get("coats", {}) as Dictionary).keys().find("carries"))
		for m: String in String(_args.at).split(",", false):
			var clip := m.get_slice(":", 0)
			var ph := m.get_slice(":", 1).to_float()
			if not (sp["clips"] as Dictionary).has(clip):
				print("LORD %s has no clip %s" % [id, clip])
				continue
			show.call(clip, minf(ph, 0.999), with_it if clip.ends_with("_c") or (clip == "tear" and ph >= float(sp.get("tears", 2.0))) else 0, m.get_slice(":", 2).to_float() if m.count(":") > 1 else 0.0)
			if fire != null:
				var blows := clip == String(sp["fire"]["clip"])
				var s := float((sp["clips"] as Dictionary)[clip].get("cycle_s", 2.5))
				var open := func(dir: Vector3, far_m: float) -> float:
					var d := 0.0
					while d < far_m and _open(b, at + Vector3(0, 17, 0) + dir * d * 16.0):
						d += 0.0625
					return d
				fire.call("blow", crowd.global_transform * Transform3D(Basis(Vector3.UP, yaw), crowd.to_local(here)), {"from": 0.0, "s": s} if blows else {}, ph * s + (m.get_slice(":", 2).to_float() if m.count(":") > 1 else 0.0) if blows else 1e6, open)
			await _shoot(eye, look, "%s_%s_%02d%s" % [id, clip, roundi(ph * 100.0), "_after%s" % m.get_slice(":", 2).replace(".", "") if m.count(":") > 1 else ""])
	for q: Array in shots:
		if (not only.is_empty() and not only.has(q[0])) or not (sp["clips"] as Dictionary).has(q[0]):
			continue
		show.call(q[0], q[1])
		await _shoot(eye, look, "%s_%s_%02d" % [id, q[0], roundi(float(q[1]) * 100.0)])
	# and in motion: every stroke from the first moment to the last, small, for a strip (strip=rear,strike,...)
	for q: String in Array(String(_args.get("strip", "")).split(",", false)):
		if not (sp["clips"] as Dictionary).has(q):
			continue
		for i in 10:
			show.call(q, minf(i / 9.0, 0.999))
			await _shoot(eye, look, "strip_%s_%s_%02d" % [id, q, i])
	if only.is_empty() or only.has("dead"):
		var body := here + fwd * tall * 0.3
		show.call("dead", 1.0)
		await _shoot(body + fwd * (tall * 0.9 + 0.8) + side * 0.9 + Vector3(0, 1.75 + tall * 0.1, 0), body, id + "_end_lit")
		show.call("dead", 1.0, 0, 5.0)
		await _shoot(body + fwd * (tall * 0.9 + 0.8) + side * 0.9 + Vector3(0, 1.75 + tall * 0.1, 0), body, id + "_end_out")
		show.call("dead", 1.0, LordShow.coat(sp, 0, true, false), 5.0)
		await _shoot(body + fwd * (tall * 0.9 + 0.8) + side * 0.9 + Vector3(0, 1.75 + tall * 0.1, 0), body, id + "_end_taken")
	if not only.is_empty() and not only.has("fp"):
		crowd.queue_free()
		return
	# through his eyes, the shield up
	_lv.call("action_equip_weapon_in_slot", 1, "arming_sword", "steel", "heater_shield")
	_lv.call("action_select_weapon_slot", 1)
	_lv.world.teleport_player(a, here + fwd * off + Vector3(0, 0.1, 0))
	a.face_yaw = yaw + PI
	a.rotation.y = a.face_yaw
	_lv.player_ctrl.set_view(&"fp")
	_lv.player_ctrl.set("cam_yaw", wrapf(a.face_yaw + PI, -PI, PI))
	_lv.player_ctrl.set("cam_pitch", 0.0 if tall < 5.0 else 0.16)
	await _frames(30)
	a.get("fsm").call("set_block", true)
	for q: Array in [["stand", 0.0], ["rear", 1.0], ["rear2", 1.0], ["blow", 0.5], ["feint", feint_t], ["gaze", 0.6]]:
		if not (sp["clips"] as Dictionary).has(q[0]):
			continue
		show.call(q[0], q[1])
		await _hero_shot("%s_fp_%s" % [id, q[0]], 24)
	for q: String in Array(String(_args.get("strip", "")).split(",", false)):
		if not (sp["clips"] as Dictionary).has(q):
			continue
		for i in 6:
			show.call(q, minf(i / 5.0, 0.999))
			await _hero_shot("strip_fp_%s_%s_%02d" % [id, q, i], 3)
	# and with every lamp of the hall out: what is left is the outline and its own light
	var lamps := _lv.find_children("*", "Light3D", true, false).filter(func(l: Node) -> bool: return (l as Light3D).visible)
	for l: Light3D in lamps:
		l.visible = false
	for q: Array in [["rear", 1.0], ["rear2", 1.0]]:
		show.call(q[0], q[1])
		await _hero_shot("%s_dark_%s" % [id, q[0]], 24)
	for l: Light3D in lamps:
		l.visible = true
	a.get("fsm").call("set_block", false)
	_lv.player_ctrl.set_view(&"tp")
	crowd.queue_free()

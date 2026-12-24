extends "res://rig/figure/tools/trade_sheet.gd"
## The people lane's sheets on the real renderer: everybody is a CrowdRig as the villages make them, with the animator, the
## idle manners and the living face running, in the light of trade_sheet's stage. One run, all kinds asked for.
## godot --path game --script res://rig/figure/tools/people_sheet.gd -- out=<dir> only=faces,moods,bodies,cultures,crowd,walk
##   faces     every face of FigureFaces.TYPES, front and three-quarter, at talk distance
##   moods     strips: six people through the moods, and one through a second of speech
##   bodies    a row of grown people, children and old ones side by side, as tall as they are
##   cultures  the ten peoples: poor, common, rich, ruler (man and woman), and priest, soldier, merchant, beggar
##   ten       the ten peoples: two common, smith, farmer, baker, soldier, noble man and woman, priest
##   greet     the ten peoples' greetings: the common one and the one for the honoured, from two sides
##   pair      a film's pictures of two peoples side by side (who=wellfolk,fjordfolk): they stand, walk up, greet (frames/)
##   gait      the peoples whose walk is pushed furthest, walking: old rider with a sack, canopy farmer, forge smith, robe in a hurry
##   meet      a council (talk, a hot word, a vote) and a court (an oath, silence, the judgement), as Assembly moves them
##   rise      how a hand gets there: six moments of a greeting's and a habit's first half second
##   twenty    twenty villagers of common means side by side, by trade (who=<people>)
##   crowd     a market crowd of one people after another (who=hearthfolk,wellfolk), from 10 m and from among them
##   shawl     a clanfolk miner in a shawl over rolled sleeves (test_cover's stranger 1003), arms down and wound up to strike
##   stocks    six people of every build in the town's stocks, from before, aslant, the side and behind
##   walk      cloaks, hair, skirts and scarves in a walk and a turn, eight moments

const FACE := Vector2i(300, 330)
const MOODS: Array[StringName] = [&"rest", &"joy", &"laugh", &"surprised", &"afraid", &"sad", &"grief", &"angry", &"pain", &"sly", &"bored", &"disgust", &"drunk", &"asleep"]
const FOLKS: Array[String] = ["hearthfolk", "fjordfolk", "wellfolk", "fenfolk", "canopy_kin", "forgefolk", "imperial", "clanfolk", "hedgefolk", "steppe_riders"]

var _who: PackedStringArray = []


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("who="):
			_who = a.substr(4).split(",")
	DirAccess.make_dir_recursive_absolute(_out)
	DisplayServer.window_set_size(WINDOW)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 60                         # cloth goes by the real clock: faster frames would blow the skirts up
	var stage := _stage()
	var cam := Camera3D.new()
	cam.fov = 40.0
	stage.add_child(cam)
	cam.make_current()
	for k: String in _only.split(","):
		var t0 := Time.get_ticks_msec()
		match k:
			"faces": await _faces(stage, cam)
			"moods": await _moods(stage, cam)
			"bodies": await _bodies(stage, cam)
			"cultures": await _cultures(stage, cam)
			"twenty": await _twenty(stage, cam)
			"ten": await _ten(stage, cam)
			"greet": await _greet(stage, cam)
			"pair": await _pair(stage, cam)
			"gait": await _gait(stage, cam)
			"meet": await _meet(stage, cam)
			"backs": await _backs(stage, cam)
			"stocks": await _stocks(stage, cam)
			"rise": await _rise(stage, cam)
			"crowd": await _crowd(stage, cam)
			"walk": await _walk(stage, cam)
			"shawl": await _shawl(stage, cam)
			"habit": await _habit(stage, cam)
		print("people sheet ", k, " ", Time.get_ticks_msec() - t0, " ms")
	stage.queue_free()
	await process_frame
	quit()


func _person(p: Dictionary, sculpt := {}) -> CrowdRig:
	var d := {person_seed = 1, role = &"commoner", wealth = &"common", age_band = &"adult"}
	d.merge(p, true)
	if not d.has("lineage_seed"):
		d["lineage_seed"] = d.person_seed
	var look := NpcAssembler.look_for(d, {culture = d.get("culture", &"hearthfolk"), wealth = d.wealth, variety = 1.0, gore = "low"})
	if not sculpt.is_empty():
		look.face[&"sculpt"] = sculpt
	var rd := NpcAssembler.build_rig_desc(look)
	rd["figure_model"] = FigureModel.make(rd, true)
	var rig := CrowdRig.from_desc(rd, null, null)
	rig.set_meta(&"look", look)
	return rig


func _stand(rig: CrowdRig, t: float, speed := 0.0, kind := &"", over := Callable()) -> void:
	var anim: RigAnimator = rig.get_meta(&"anim") if rig.has_meta(&"anim") else null
	if anim == null:
		anim = RigAnimator.new(ResourceLoader.load("res://rig/styles/default.tres") as RigStyle)
		anim.on_floor = true
		rig.set_meta(&"anim", anim)
		for i in 20:
			anim.evaluate(DT)
	anim.speed = speed
	anim.local_vel = Vector3(0, 0, speed)
	var look := rig.get_meta(&"look") as NpcLook
	var pose := NpcAssembler.apply_posture(anim.evaluate(DT), look, false, 7.0)
	if kind != &"":
		ResidentPoses.apply(pose, kind, maxf(t, 0.0), rig.leg_drop_m)
	if speed == 0.0 and t >= 0.0:
		IdleManners.apply(pose, look, t)
	Greetings.lay(pose, rig, look, DT, rig.position, rig.rotation.y)
	if over.is_valid():
		over.call(pose)
	rig.set_pose(pose)


func _shot() -> Image:
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	return im


func _near(rig: VoxelRig) -> void:
	for k in 300:
		if rig._full and rig._face_of != null:
			return
		await process_frame


## A grid of cut-outs from the middle of the window.
func _grid(name: String, cells: Array, cols: int) -> void:
	if cells.is_empty():
		return
	var sz := (cells[0][0] as Image).get_size()
	var rows := (cells.size() + cols - 1) / cols
	var all := Image.create(sz.x * cols, (sz.y + HEAD) * rows, false, Image.FORMAT_RGB8)
	all.fill(Color(0.07, 0.07, 0.09))
	for i in cells.size():
		var at := Vector2i((i % cols) * sz.x, (i / cols) * (sz.y + HEAD))
		all.blit_rect(cells[i][0], Rect2i(Vector2i.ZERO, sz), at + Vector2i(0, HEAD))
		_label(all, String(cells[i][1]), at + Vector2i(4, 3))
	await _save([all] as Array[Image], name)


func _head_shot(cam: Camera3D, rig: VoxelRig, yaw: float, dist := 2.6, size := FACE) -> Image:
	var hd := (rig.bones[&"head"] as Node3D).global_position + Vector3(0, 0.155, 0)
	var dir := Vector3(0, 0.05, 1).normalized().rotated(Vector3.UP, rig.rotation.y + deg_to_rad(yaw))
	cam.look_at_from_position(hd + dir * dist, hd)
	for k in 3:
		await process_frame
	for k in 90:
		if rig.face.blink < 0.05:
			break
		await process_frame
	var im: Image = await _shot()
	var out := Image.create(size.x, size.y, false, Image.FORMAT_RGB8)
	out.blit_rect(im, Rect2i((im.get_size() - size) / 2, size), Vector2i.ZERO)
	return out


func _faces(stage: Node3D, cam: Camera3D) -> void:
	cam.fov = 26.0
	var cells: Array = []
	var i := 0
	for t: String in FigureFaces.TYPES:
		var s := String(FigureFaces.TYPES[t].s)
		var old := i % 5 == 3 and s != "c"
		var rig := _person({person_seed = 300 + i * 41, sex = &"f" if s == "f" or (s == "c" and i % 2 == 0) else &"m", culture = FOLKS[i % 10],
			age_band = &"child" if s == "c" else (&"elder" if old else &"adult")}, {"type": t, "hat": "", "beard": ""} if i % 2 == 0 else {"type": t, "hat": ""})
		stage.add_child(rig)
		_stand(rig, -1.0)
		await _near(rig)
		for yaw: float in [0.0, 38.0]:
			cells.append([await _head_shot(cam, rig, yaw, 2.5), t + (", old" if old else "") if yaw == 0.0 else ""])
		rig.queue_free()
		i += 1
	await _grid("faces", cells, 12)


func _moods(stage: Node3D, cam: Camera3D) -> void:
	cam.fov = 26.0
	var cells: Array = []
	var cast := [["squire", 11, "hearthfolk", &"m", &"adult"], ["cat", 23, "wellfolk", &"f", &"adult"], ["hound", 37, "fjordfolk", &"m", &"elder"], ["apple", 41, "hedgefolk", &"f", &"adult"], ["bear", 59, "forgefolk", &"m", &"adult"], ["imp", 61, "canopy_kin", &"m", &"child"]]
	for e: Array in cast:
		var rig := _person({person_seed = e[1], culture = e[2], sex = e[3], age_band = e[4]}, {"type": e[0], "hat": ""})
		stage.add_child(rig)
		_stand(rig, -1.0)
		await _near(rig)
		for m: StringName in MOODS:
			rig.set_mood(m)
			for k in 14:
				await process_frame
				OS.delay_msec(35)
			cells.append([await _head_shot(cam, rig, 12.0, 2.5, Vector2i(230, 290)), String(m)])
		rig.queue_free()
	await _grid("moods", cells, MOODS.size())
	cells.clear()
	for e: Array in [cast[0], cast[1]]:
		var rig := _person({person_seed = e[1], culture = e[2], sex = e[3], age_band = e[4]}, {"type": e[0], "hat": ""})
		stage.add_child(rig)
		_stand(rig, -1.0)
		await _near(rig)
		rig.talk(20.0)
		for i in MOODS.size():
			OS.delay_msec(70)
			await process_frame
			rig.glance((rig.bones[&"head"] as Node3D).global_position + Vector3(sin(i * 0.5) * 1.6, 0.1, 2.0), 1.0)
			cells.append([await _head_shot(cam, rig, 12.0, 2.5, Vector2i(230, 290)), "speech"])
		rig.queue_free()
	await _grid("speech", cells, MOODS.size())


func _bodies(stage: Node3D, cam: Camera3D) -> void:
	var cells: Array = []
	cam.fov = 30.0
	for row in 4:
		var rigs: Array = []
		for i in 10:
			var rig := _person({person_seed = 7000 + row * 211 + i * 17, sex = &"m" if (i + row) % 2 == 0 else &"f", culture = FOLKS[(row * 3 + i) % 10],
				role = [&"commoner", &"farmer", &"smith", &"innkeeper", &"beggar", &"merchant", &"scholar", &"commoner", &"noble", &"guard", &"commoner"][i],
				wealth = &"noble" if i == 8 else &"common", age_band = [&"adult", &"adult", &"adult", &"adult", &"adult", &"adult", &"elder", &"child", &"adult", &"adult", &"elder" if row % 2 == 0 else &"child"][i]})
			stage.add_child(rig)
			rig.position = Vector3(-3.4 + i * 0.76, 0, 0)
			rigs.append(rig)
		for k in 30:
			for j in rigs.size():
				_stand(rigs[j], 20.0 + row * 13.0 + j * 5.0 + k * DT)
			await process_frame
		cam.look_at_from_position(Vector3(0, 1.15, 8.2), Vector3(0, 0.88, 0))
		for k in 8:
			await process_frame
		var im: Image = await _shot()
		cells.append([im.get_region(Rect2i(0, 270, 1920, 590)), "bodies, row %d: commoner, farmer, smith, innkeeper, beggar, merchant, scholar, child, noble, guard" % (row + 1)])
		for r: Node in rigs:
			r.queue_free()
		await process_frame
	await _grid("bodies", cells, 1)


func _cultures(stage: Node3D, cam: Camera3D) -> void:
	cam.fov = 30.0
	var cells: Array = []
	var cast := [["poor", {wealth = &"poor"}, 2], ["common", {wealth = &"common"}, 2], ["rich", {wealth = &"wealthy"}, 2], ["ruler", {role = &"ruler", wealth = &"noble"}, 2],
		["priest", {role = &"priest"}, 1], ["soldier", {role = &"guard"}, 1], ["merchant", {role = &"merchant", wealth = &"wealthy"}, 1], ["beggar", {role = &"beggar", wealth = &"poor"}, 1]]
	for f in FOLKS.size():
		if not _who.is_empty() and not FOLKS[f] in _who:
			continue
		var rigs: Array = []
		var x := 0
		for e: Array in cast:
			for i in int(e[2]):
				var p: Dictionary = (e[1] as Dictionary).duplicate()
				p.merge({person_seed = 900 + f * 331 + x * 29, culture = FOLKS[f], sex = &"m" if i == 0 else &"f"})
				var rig := _person(p)
				stage.add_child(rig)
				rig.position = Vector3(-4.18 + x * 0.76, 0, 0)
				rig.rotation.y = -0.25 + 0.05 * (x - 5)
				rigs.append(rig)
				x += 1
		for k in 24:
			for j in rigs.size():
				_stand(rigs[j], -1.0)
			await process_frame
		cam.look_at_from_position(Vector3(0, 1.25, 10.0), Vector3(0, 0.98, 0))
		for k in 8:
			await process_frame
		var im: Image = await _shot()
		cells.append([im.get_region(Rect2i(0, 270, 1920, 550)), FOLKS[f] + ": poor, common, rich, ruler (man, woman); priest, soldier, merchant, beggar"])
		for r: Node in rigs:
			r.queue_free()
		await process_frame
	await _grid("cultures", cells, 1)


func _ten(stage: Node3D, cam: Camera3D) -> void:
	cam.fov = 30.0
	var cells: Array = []
	var cast := [["common", {}, &"m"], ["common", {}, &"f"], ["smith", {role = &"smith"}, &"m"], ["farmer", {role = &"farmer"}, &"f"], ["baker", {role = &"baker"}, &"m"],
		["soldier", {role = &"guard"}, &"m"], ["noble", {role = &"noble", wealth = &"noble"}, &"m"], ["noble", {role = &"noble", wealth = &"noble"}, &"f"], ["priest", {role = &"priest"}, &"m"]]
	for f in FOLKS.size():
		if not _who.is_empty() and not FOLKS[f] in _who:
			continue
		var rigs: Array = []
		for x in cast.size():
			var rig := _person((cast[x][1] as Dictionary).merged({person_seed = 1900 + f * 331 + x * 29, culture = FOLKS[f], sex = cast[x][2]}))
			stage.add_child(rig)
			rig.position = Vector3(-4.0 + x * 1.0, 0, 0)
			rig.rotation.y = -0.2 + 0.05 * (x - 4)
			rigs.append(rig)
		for k in 40:
			for j in rigs.size():
				_stand(rigs[j], 40.0 + f * 11.0 + j * 7.3 + k * DT)
			await process_frame
		cam.look_at_from_position(Vector3(0, 1.25, 10.0), Vector3(0, 0.98, 0))
		for k in 8:
			await process_frame
		var im: Image = await _shot()
		cells.append([im.get_region(Rect2i(0, 270, 1920, 550)), FOLKS[f] + ": " + ", ".join(cast.map(func(c: Array) -> String: return c[0]))])
		for r: Node in rigs:
			r.queue_free()
		await process_frame
	await _grid("ten", cells, 1)


func _greet(stage: Node3D, cam: Camera3D) -> void:
	cam.fov = 30.0
	var cells: Array = []
	for f in FOLKS.size():
		var row: Dictionary = Greetings.FOLK[FOLKS[f]]
		for g: StringName in [row.g, row.high]:
			var rig := _person({person_seed = 2600 + f * 37, culture = FOLKS[f], sex = &"m" if f % 2 == 0 else &"f"})
			stage.add_child(rig)
			await _near(rig)
			for k in 6:
				_stand(rig, -1.0)
			Greetings.begin(rig, g, Vector3(0, 0, 4))
			for k in int(Greetings.HOLD_S * 0.62 / DT):
				_stand(rig, -1.0)
			for yaw: float in [18.0, 80.0]:
				var c := rig.position + Vector3(0, 1.0, 0)
				cam.look_at_from_position(c + Vector3(0, 0.15, 4.2).rotated(Vector3.UP, deg_to_rad(-yaw)), c)
				for k in 4:
					await process_frame
				var im: Image = await _shot()
				cells.append([im.get_region(Rect2i(690, 60, 540, 960)), "%s: %s" % [FOLKS[f], g] if yaw < 40.0 else ""])
			rig.queue_free()
	await _grid("greet", cells, 8)


## Two peoples side by side: three of each stand about, one of each walks up from behind, then each people greets the lens.
func _pair(stage: Node3D, cam: Camera3D) -> void:
	cam.fov = 38.0
	var two: PackedStringArray = _who if _who.size() == 2 else PackedStringArray(["wellfolk", "fjordfolk"])
	var rigs: Array = []
	for side in 2:
		for i in 4:
			var rig := _person({person_seed = 3100 + side * 57 + i * 211, culture = two[side], sex = &"f" if i == 1 else &"m", role = &"commoner" if i != 2 else &"merchant",
				wealth = &"common" if i != 2 else &"wealthy"})
			stage.add_child(rig)
			var sx := -1.0 if side == 0 else 1.0
			rig.position = Vector3(sx * [0.75, 1.65, 2.5, 1.2][i], 0, [0.4, -0.3, 0.3, -7.5][i])
			rig.rotation.y = 0.0 if i == 3 else -sx * [0.15, 0.3, 0.45][i]
			rigs.append(rig)
	cam.look_at_from_position(Vector3(0, 1.45, 5.6), Vector3(0, 0.95, 0))
	for r: CrowdRig in rigs:
		await _near(r)
	DirAccess.make_dir_recursive_absolute(_out.path_join("frames"))
	var frames := 0
	for k in int(17.0 / DT):
		var t := k * DT
		for j in rigs.size():
			var r: CrowdRig = rigs[j]
			var go := j % 4 == 3 and t > 1.0 and r.position.z < 1.6
			if go:
				r.position.z += 1.25 * DT
			for e: Array in [[8.6, 0], [10.6, 4], [12.4, 1], [14.0, 6]]:
				if j == int(e[1]) and k == int(float(e[0]) / DT):
					Greetings.begin(r, (Greetings.FOLK[two[j / 4]] as Dictionary)[&"g" if float(e[0]) < 12.0 else &"high"], cam.position)
			_stand(r, 11.0 + j * 7.7 + t, 1.25 if go else 0.0)
		await process_frame
		if k % 2 == 0:
			var im: Image = await _shot()
			im.save_jpg(_out.path_join("frames/%04d.jpg" % frames), 0.88)
			frames += 1
	for r: Node in rigs:
		r.queue_free()


func _twenty(stage: Node3D, cam: Camera3D) -> void:
	cam.fov = 30.0
	var cells: Array = []
	var roles := [&"farmer", &"commoner", &"smith", &"farmer", &"baker", &"commoner", &"miner", &"farmer", &"innkeeper", &"commoner",
		&"woodcutter", &"farmer", &"commoner", &"herder", &"smith", &"commoner", &"artisan", &"farmer", &"fisher", &"commoner"]
	for folk: String in (_who if not _who.is_empty() else PackedStringArray(["hearthfolk"])):
		for row in 2:
			var rigs: Array = []
			for x in 10:
				var i: int = row * 10 + x
				var rig := _person({person_seed = 3000 + i * 631, culture = folk, role = roles[i], sex = &"m" if i % 3 != 1 else &"f", age_band = &"elder" if i % 7 == 6 else &"adult"})
				stage.add_child(rig)
				rig.position = Vector3(-4.0 + x * 0.89, 0, 0)
				rig.rotation.y = -0.25 + 0.05 * (x - 5)
				rigs.append(rig)
			for k in 24:
				for r: CrowdRig in rigs:
					_stand(r, -1.0)
				await process_frame
			cam.look_at_from_position(Vector3(0, 1.25, 10.0), Vector3(0, 0.98, 0))
			for k in 8:
				await process_frame
			var im: Image = await _shot()
			cells.append([im.get_region(Rect2i(0, 270, 1920, 550)), folk + ": " + ", ".join(roles.slice(row * 10, row * 10 + 10))])
			for r: Node in rigs:
				r.queue_free()
			await process_frame
	await _grid("twenty", cells, 1)


## People about their business in an open place: knots that talk, some who walk through, sellers behind their boards.
func _crowd(stage: Node3D, cam: Camera3D) -> void:
	var cells: Array = []
	for folk: String in (_who if not _who.is_empty() else PackedStringArray(["hearthfolk", "wellfolk", "hedgefolk"])):
		var rigs: Array = []
		var walkers: Array = []
		for i in 34:
			var r1 := FigureFaces.roll(i + 5, 901)
			var role: StringName = [&"merchant", &"farmer", &"commoner", &"commoner", &"guard", &"priest", &"beggar", &"noble", &"smith", &"commoner", &"commoner", &"baker"][i % 12]
			var rig := _person({person_seed = 5000 + i * 101 + folk.length() * 7, culture = folk, role = role, sex = &"m" if FigureFaces.roll(i, 902) < 0.5 else &"f",
				wealth = [&"poor", &"common", &"common", &"wealthy"][int(r1 * 4.0) % 4], age_band = [&"adult", &"adult", &"adult", &"adult", &"elder", &"child", &"youth"][int(FigureFaces.roll(i, 903) * 7.0) % 7]})
			stage.add_child(rig)
			var knot := i / 3
			var c := Vector3((knot % 4 - 1.5) * 2.7 + sin(knot * 2.1) * 0.6, 0, -(knot / 4) * 2.6 + cos(knot * 1.7) * 0.6)
			var a := TAU * (i % 3) / 3.0 + knot
			rig.position = c + Vector3(sin(a), 0, cos(a)) * 0.62
			rig.rotation.y = a + PI + 0.3
			if i % 7 == 6:
				rig.rotation.y = 1.3 if i % 2 == 0 else -1.7
				walkers.append(rig)
			rig.set_mood([&"rest", &"pleased", &"joy", &"rest", &"sly", &"rest", &"curious"][i % 7])
			rigs.append(rig)
		var stalls := _stalls(folk)
		stage.add_child(stalls)
		for k in 50:
			for j in rigs.size():
				_stand(rigs[j], 30.0 + j * 7.3 + k * DT, 1.2 if rigs[j] in walkers else 0.0)
			await process_frame
		for v: Array in [[Vector3(0.5, 2.3, 7.0), Vector3(0, 0.75, -2.5), 40.0, "from 10 m"], [Vector3(-0.4, 1.6, 1.6), Vector3(0.4, 1.25, -3.0), 55.0, "from among them"]]:
			cam.fov = v[2]
			cam.look_at_from_position(v[0], v[1])
			for k in 40:
				for j in rigs.size():
					_stand(rigs[j], 31.0 + j * 7.3 + k * DT, 1.2 if rigs[j] in walkers else 0.0)
				await process_frame
			cells.append([await _shot(), folk + ", " + String(v[3])])
		stalls.queue_free()
		for r: Node in rigs:
			r.queue_free()
		await process_frame
	await _grid("crowd", cells, 2)


## Boards on trestles under an awning, with wares: plain boxes, only so that a market has something to stand round.
func _stalls(folk: String) -> Node3D:
	var out := Node3D.new()
	var h := folk.length()
	for i in 3:
		var st := Node3D.new()
		st.position = Vector3(-4.4 + i * 4.2, 0, -7.4 + (i % 2) * 0.5)
		out.add_child(st)
		var parts: Array = [[Vector3(0, 0.82, 0), Vector3(2.4, 0.06, 0.8), Color(0.42, 0.3, 0.2)]]
		for sx: float in [-1.15, 1.15]:
			for sz: float in [-0.7, 0.4]:
				parts.append([Vector3(sx, 1.1, sz), Vector3(0.07, 2.2, 0.07), Color(0.34, 0.24, 0.16)])
		for q in 8:
			parts.append([Vector3(-1.15 + q * 0.328, 2.22, -0.1), Vector3(0.33, 0.04, 1.5), [Color(0.62, 0.2, 0.16), Color(0.16, 0.42, 0.42), Color(0.3, 0.42, 0.2)][(i + h) % 3] if q % 2 == 0 else Color(0.82, 0.78, 0.66)])
			parts.append([Vector3(-1.0 + q * 0.28, 0.93, 0.08 * (q % 3) - 0.1), Vector3(0.2, 0.16, 0.3), [Color(0.75, 0.55, 0.25), Color(0.6, 0.2, 0.15), Color(0.35, 0.5, 0.2)][(q + i) % 3]])
		for p: Array in parts:
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = p[1]
			var mt := StandardMaterial3D.new()
			mt.albedo_color = p[2]
			mt.roughness = 0.95
			bm.material = mt
			mi.mesh = bm
			mi.position = p[0]
			st.add_child(mi)
	return out


func _gait(stage: Node3D, cam: Camera3D) -> void:
	cam.fov = 30.0
	var cells: Array = []
	for e: Array in [["old rider with a sack", {culture = &"steppe_riders", age_band = &"elder", role = &"farmer"}, 1.1, &"sack"], ["canopy farmer", {culture = &"canopy_kin", role = &"farmer"}, 1.44, &""],
			["forge smith", {culture = &"forgefolk", role = &"smith"}, 1.44, &""], ["wellfolk in a hurry", {culture = &"wellfolk", sex = &"f"}, 2.1, &""]]:
		var rig := _person((e[1] as Dictionary).merged({person_seed = 91, sex = &"m"}))
		stage.add_child(rig)
		await _near(rig)
		if e[3] != &"":
			rig.hold(&"weapon_r", AiProps.make_prop(e[3]))
		_stand(rig, -1.0)
		var anim: RigAnimator = rig.get_meta(&"anim")
		anim.walk = WalkStyle.of(rig.get_meta(&"look"), 7)
		for shot in 8:
			for k in 9:
				rig.rotation.y = 0.9
				rig.position += Vector3(sin(0.9), 0, cos(0.9)) * float(e[2]) * DT
				_stand(rig, -1.0, float(e[2]), e[3])
				var c := rig.position + Vector3(0, 0.95, 0)
				cam.look_at_from_position(c + Vector3(-0.8, 0.2, 4.4), c)
				await process_frame
			var im: Image = await _shot()
			cells.append([im.get_region(Rect2i(690, 60, 540, 960)), str(e[0]) if shot == 0 else ""])
		rig.queue_free()
	await _grid("gait", cells, 8)


func _rise(stage: Node3D, cam: Camera3D) -> void:
	cam.fov = 30.0
	var cells: Array = []
	for e: Array in [["hearthfolk", "brim"], ["wellfolk", "heart"], ["fjordfolk", "palm"], ["clanfolk", "wave"], ["hearthfolk", "look_far"], ["wellfolk", "sleeves"], ["canopy_kin", "stretch"]]:
		var rig := _person({person_seed = 5150, culture = StringName(e[0]), sex = &"m"})
		stage.add_child(rig)
		await _near(rig)
		rig.rotation.y = 0.35
		var h: Dictionary = Greetings.GESTURES.get(StringName(e[1]), IdleManners.HABITS.get(StringName(e[1]), {}))
		cam.look_at_from_position(Vector3(0, 1.3, 4.6), Vector3(0, 1.15, 0))
		for i in 6:
			var w := smoothstep(0.0, 1.0, [0.15, 0.3, 0.45, 0.6, 0.8, 1.0][i])
			for k in 3:
				_stand(rig, -1.0, 0.0, &"", func(p: Dictionary) -> void: IdleManners.hands(p, h, rig.get_meta(&"look"), 0.0, w, true, true, 0.0, rig))
				await process_frame
			cells.append([(await _shot()).get_region(Rect2i(640, 60, 640, 900)), "%s: %s" % e if i == 0 else ""])
		rig.queue_free()
	await _grid("rise", cells, 6)


func _box(stage: Node3D, size: Vector3, at: Vector3, yaw: float, col: Color, round_it := false) -> Node3D:
	var m := MeshInstance3D.new()
	if round_it:
		var c := CylinderMesh.new()
		c.top_radius = size.x * 0.5
		c.bottom_radius = size.x * 0.56
		c.height = size.y
		m.mesh = c
	else:
		var b := BoxMesh.new()
		b.size = size
		m.mesh = b
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	m.material_override = mat
	stage.add_child(m)
	m.position = at + Vector3(0, size.y * 0.5, 0)
	m.rotation.y = yaw
	return m


## Stand-ins for a hall's furniture: only so that nobody sits on air here. The halls have their own.
func _floor(stage: Node3D, plan: Dictionary, folk: String) -> Array:
	var things: Array = []
	var under := String((AssemblyFloor.SEATS[folk] as Array)[1])
	for r: Dictionary in plan.rows:
		if r.pos.y > 0.0:
			things.append(_box(stage, Vector3(2.0, r.pos.y, 1.5), Vector3(r.pos.x, 0, r.pos.z), 0.0, Color("#7a6248")))
		if r.sit == &"sit":
			var stone := under in ["stone", "boulder"]
			things.append(_box(stage, Vector3(0.62, 0.43, 0.42), r.pos, r.yaw, Color("#8b8a84") if stone else Color("#7c5a38"), under in ["boulder", "stump"]))
		elif r.sit == &"sit_cross":
			things.append(_box(stage, Vector3(0.95, 0.025, 0.95), r.pos, r.yaw, Color("#9a3f34") if under == "carpet" else Color("#a68a62")))
	if plan.rail:
		for sd: int in [-1, 1]:
			things.append(_box(stage, Vector3(2.4, 0.07, 0.07), Vector3(sd * (AssemblyFloor.GAP + 1.2), 0.88, AssemblyFloor.RAIL_Z), 0.0, Color("#6d4c2f")))
			for k in 3:
				things.append(_box(stage, Vector3(0.09, 0.95, 0.09), Vector3(sd * (AssemblyFloor.GAP + 0.05 + 1.15 * k), 0, AssemblyFloor.RAIL_Z), 0.0, Color("#5c3f27")))
	else:
		things.append(_box(stage, Vector3(0.8, 0.12, 0.8), plan.mid, 0.0, Color("#5a5753"), true))      # the fire
	return things


## A council and a court, each in the hall-less places of AssemblyFloor: the moments one has to be able to read from the back.
func _meet(stage: Node3D, cam: Camera3D) -> void:
	cam.fov = 42.0
	for row: Array in [["council", "hearthfolk"], ["council", "steppe_riders"], ["court", "hearthfolk"]]:
		var kind := String(row[0])
		var folk := String(row[1])
		var a := Assembly.new(kind, 5)
		var plan := AssemblyFloor.places(kind, folk)
		var things := _floor(stage, plan, folk)
		var ids := {}
		var rigs := {}
		for i in (plan.rows as Array).size():
			var r: Dictionary = plan.rows[i]
			var id := "%s%d" % [r.place, (ids.get(r.place, []) as Array).size()]
			ids[r.place] = (ids.get(r.place, []) as Array) + [id]
			var role: StringName = {"judge": &"ruler" if kind == "council" else &"official", "clerk": &"official", "guard": &"guard", "accused": &"beggar", "wronged": &"merchant", "witness": &"farmer",
				"speaker": [&"merchant", &"smith", &"farmer", &"official", &"priest", &"innkeeper"][i % 6], "hearer": &"commoner"}[r.place]
			var rig := _person({person_seed = 4100 + i * 173, culture = StringName(folk), sex = &"f" if i % 3 == 2 and r.place != "guard" else &"m", role = role,
				age_band = &"elder" if kind == "council" and r.place == "speaker" and i % 3 == 0 else &"adult", wealth = &"wealthy" if role in [&"ruler", &"official", &"merchant"] else &"common"})
			stage.add_child(rig)
			rigs[id] = rig
			if r.place == "judge":
				rig.hold(&"weapon_r", AiProps.make_prop(&"staff"))
		a.fill(plan, ids)
		for id: String in rigs:
			(rigs[id] as Node3D).position = a.stand(id).pos
		cam.look_at_from_position(Vector3(3.9, 4.1, 6.6) if kind == "council" else Vector3(0.35, 2.3, 6.0), Vector3(0, 0.95, -0.4))      # the player's own eye, in the gap
		for id: String in rigs:
			await _near(rigs[id])
		var cells: Array = []
		var calls: Array = [["quiet talk", "speak", "speaker0", 0.2, "", [1.6, 3.0]], ["another answers, hotly", "speak", "speaker1", 0.95, "", [2.4, 3.6]], ["a vote", "vote", "", 0.0, "", [1.2, 2.0]], ["silence", "hush", "", 0.0, "", [1.15, 3.0]]] if kind == "council" else \
				[["a witness swears", "oath", "witness0", 0.0, "", [2.2]], ["the wronged one accuses", "speak", "wronged0", 0.9, "", [2.4]], ["silence", "hush", "", 0.0, "", [1.15]],
				["guilty", "verdict", "accused0", 0.0, "guilty", [3.4, 2.0, 3.0]], ["set free", "verdict", "accused0", 0.0, "free", [3.8, 2.6, 2.6]]]
		for c: Array in calls:
			if c[4] == "free":                    # from the beginning again
				a = Assembly.new(kind, 5)
				a.fill(plan, ids)
			if c[1] == "speak":
				a.floor_to(c[2], 12.0, c[3], "accused0" if kind == "court" else "")
			else:
				a.call_for(c[1], 14.0, c[2], c[4])
			for wait: float in c[5]:
				for k in int(wait / DT):
					a.tick(DT)
					for id: String in rigs:
						var rig: CrowdRig = rigs[id]
						var st := a.stand(id)
						rig.visible = not st.gone
						rig.position = st.pos
						rig.rotation.y = st.yaw
						if rig.has_meta(&"anim"):
							(rig.get_meta(&"anim") as RigAnimator).sit = st.sit
						_stand(rig, -1.0, st.speed, &"", func(p: Dictionary) -> void: a.pose(id, p, rig.get_meta(&"look"), rig))
					if k % 4 == 0:
						await process_frame
				var im: Image = await _shot()
				im.resize(im.get_width() * 2 / 3, im.get_height() * 2 / 3, Image.INTERPOLATE_LANCZOS)
				cells.append([im, "%s, %s: %s" % [kind, folk, c[0]]])
		await _grid("%s_%s" % [kind, folk], cells, 2)
		for id: String in rigs:
			(rigs[id] as Node).queue_free()
		for m: Node in things:
			m.queue_free()


## The hearers of the court one by one, close: from behind, aslant, from the side, from before; and two on their knees.
func _backs(stage: Node3D, cam: Camera3D) -> void:
	cam.fov = 26.0
	var cells: Array = []
	var rows: Array = AssemblyFloor.places("court", "hearthfolk").rows
	for i in rows.size():
		if not rows[i].place in ["hearer", "accused"]:
			continue
		var knees: bool = rows[i].place == "accused"
		var rig := _person({person_seed = 4100 + i * 173, culture = &"hearthfolk", sex = &"f" if i % 3 == 2 else &"m", role = &"beggar" if knees else &"commoner"})
		stage.add_child(rig)
		await _near(rig)
		for yaw: float in [PI, PI * 0.75, PI * 0.5, 0.3]:
			rig.rotation.y = yaw
			for k in 20:
				_stand(rig, -1.0, 0.0, &"", func(p: Dictionary) -> void:
					if knees:
						ResidentPoses.apply(p, &"kneel", 0.0, rig.leg_drop_m))
				await process_frame
			cam.look_at_from_position(Vector3(0, 1.7, 4.0), Vector3(0, 0.95, 0))
			var im: Image = await _shot()
			var w := im.get_height() * 7 / 10
			cells.append([im.get_region(Rect2i((im.get_width() - w) / 2, 0, w, im.get_height())), "%d %s" % [i, "kneeling" if knees else ""]])
			cells.back()[0].resize(w / 2, im.get_height() / 2, Image.INTERPOLATE_LANCZOS)
		rig.queue_free()
	await _grid("backs", cells, 8)


func _stocks(stage: Node3D, cam: Camera3D) -> void:
	cam.fov = 26.0
	var prop := AiVoxelModels.make("stocks")
	stage.add_child(prop)
	var cells: Array = []
	for i in 6:
		var rig := _person({person_seed = 4100 + i * 173, lineage_seed = 7 + i, culture = &"hearthfolk", sex = [&"m", &"f"][i % 2], age_band = [&"adult", &"adult", &"old"][i % 3], bare_head = i != 5, role = &"woodcutter" if i % 2 == 0 else &"commoner"})
		stage.add_child(rig)
		await _near(rig)
		rig.position = InStocks.place(Vector3.ZERO)
		for from: Vector3 in [Vector3(0.0, 1.5, 3.6), Vector3(2.4, 1.6, 2.6), Vector3(3.2, 1.3, -1.7), Vector3(-1.6, 1.9, -3.0)]:
			for k in 20:
				_stand(rig, 0.0, 0.0, &"", func(p: Dictionary) -> void: InStocks.pose(p, rig, 0.0))
				InStocks.arms(rig, 0.0)
				await process_frame
			cam.look_at_from_position(from, Vector3(0, 0.75, -0.1))
			var im: Image = await _shot()
			var w := im.get_height()
			cells.append([im.get_region(Rect2i((im.get_width() - w) / 2, 0, w, w)), "%d %s" % [i, "with a hat" if i == 5 else ""]])
			cells.back()[0].resize(640, 640, Image.INTERPOLATE_LANCZOS)
		rig.queue_free()
	prop.queue_free()
	await _grid("stocks", cells, 4)


func _walk(stage: Node3D, cam: Camera3D) -> void:
	cam.fov = 30.0
	var cells: Array = []
	for e: Array in [[{role = &"ruler", wealth = &"noble", culture = &"fjordfolk"}, {}], [{sex = &"f", culture = &"hearthfolk", wealth = &"wealthy"}, {"hair_style": "braid", "hat": ""}], [{sex = &"f", culture = &"wellfolk"}, {}], [{sex = &"m", culture = &"forgefolk"}, {"beard": "long", "hair_style": "long", "hat": ""}]]:
		var p: Dictionary = (e[0] as Dictionary).merged({person_seed = 77, sex = &"m"})
		var rig := _person(p, e[1])
		stage.add_child(rig)
		await _near(rig)
		var yaw := 0.6
		for shot in 8:
			for k in 16:
				if shot >= 3 and shot < 5:
					yaw += 0.09
				rig.rotation.y = yaw
				rig.position += Vector3(sin(yaw), 0, cos(yaw)) * 1.5 * DT * 2.0
				_stand(rig, -1.0, 1.5)
				_stand(rig, -1.0, 1.5)
				var c := rig.position + Vector3(0, 0.95, 0)
				cam.look_at_from_position(c + Vector3(-0.8, 0.2, 4.4), c)
				await process_frame
				OS.delay_msec(12)
			var im: Image = await _shot()
			cells.append([im.get_region(Rect2i(720, 90, 480, 900)), "walk, turn" if shot in [3, 4, 5] else "walk"])
		rig.queue_free()
	await _grid("walk", cells, 8)


## The habits of `who=` (IdleManners.HABITS), full on, from before, aslant and the side of the hand.
func _habit(stage: Node3D, cam: Camera3D) -> void:
	cam.fov = 30.0
	var cells: Array = []
	for h: String in _who:
		for i in 2:
			var rig := _person({person_seed = 2600 + i * 37, culture = FOLKS[i], sex = [&"m", &"f"][i]})
			stage.add_child(rig)
			await _near(rig)
			var look := rig.get_meta(&"look") as NpcLook
			for k in 30:
				_stand(rig, -1.0, 0.0, &"", func(p: Dictionary) -> void: IdleManners.lay(p, IdleManners.HABITS[StringName(h)], look, 1.0))
			for yaw: float in [0.0, 40.0, 90.0]:
				var c := rig.position + Vector3(0, 1.35, 0)
				cam.look_at_from_position(c + Vector3(0, 0.1, 2.6).rotated(Vector3.UP, deg_to_rad(-yaw)), c)
				for k in 4:
					await process_frame
				var im: Image = await _shot()
				cells.append([im.get_region(Rect2i(510, 90, 900, 900)), h if yaw == 0.0 else ""])
			rig.queue_free()
	await _grid("habit", cells, 6)


func _shawl(stage: Node3D, cam: Camera3D) -> void:
	cam.fov = 30.0
	var cells: Array = []
	var test := load("res://rig/figure/tests/test_cover.gd") as GDScript
	var style := ResourceLoader.load("res://rig/styles/default.tres") as RigStyle
	for e: Array in test.crowd(6, 1):
		if not String(e[0]).contains("1003"):
			continue
		var rd: Dictionary = e[1]
		rd["figure_model"] = FigureModel.make(rd, true)
		var rig := CrowdRig.from_desc(rd, null, null)
		stage.add_child(rig)
		await _near(rig)
		for pose: StringName in [&"stand", &"blade_right_wind"]:
			rig.set_pose({} if pose == &"stand" else test._pose(style.poses[pose]))
			for yaw: float in [0.0, 40.0, 90.0, 180.0]:
				var c := rig.position + Vector3(0, 1.1, 0)
				cam.look_at_from_position(c + Vector3(0, 0.25, 2.2).rotated(Vector3.UP, deg_to_rad(yaw)), c)
				for k in 6:
					await process_frame
				var im: Image = await _shot()
				cells.append([im.get_region(Rect2i(600, 90, 720, 900)), "%s, %s" % [String(e[0]).get_slice(" ", 2), String(pose)]])
		rig.queue_free()
	await _grid("shawl", cells, 4)

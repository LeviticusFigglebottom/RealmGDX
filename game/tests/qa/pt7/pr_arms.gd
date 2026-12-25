extends "res://tests/qa/pt2/pt_look.gd"
## QA AUDIT_7, the lead's order of 23 December 19:30 ET: every weapon in hand, LOOKED at: out and waiting, on guard, at full draw
## (the button held) and in the blow, from behind, right, front and left at chest height and through his own lens. One sheet for
## each weapon, a row for each state. The world runs without being drawn at a fixed 60 frames a second and stands still for the
## pictures, so nothing here is timed wrong by the slow renderer. The keys are the mouse's; HARNESS: the weapon is put in his pack
## and his hand, and he is set down on the east road.
##   xvfb-run -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --fixed-fps 60 --path game --script res://tests/qa/pt7/pr_arms.gd -- out=<dir> [only=bow,arming] [part=0/2]
## llvmpipe, NOT GPU-verified: shapes and stance only.
## Beside each picture of something that shoots: how far the arrow (or the tiller) as DRAWN stands from the way he aims, in degrees.
const ARMS := ["wpn.blade.arming+shd.heater", "wpn.blade.arming+shd.buckler", "wpn.blade.curved+shd.kite", "wpn.polearm.spear+shd.round", "wpn.blunt.mace+shd.tower",
	"wpn.blade.arming", "wpn.blade.chopper", "wpn.blade.long", "wpn.blade.great", "wpn.blade.thin", "wpn.blunt.club", "wpn.blunt.flail",
	"wpn.blunt.maul", "wpn.blunt.staff", "wpn.blunt.staff!focus", "wpn.blunt.warhammer", "wpn.heavy.axe", "wpn.heavy.great_axe", "wpn.heavy.hatchet",
	"wpn.heavy.war_pick", "wpn.heavy.woodaxe", "wpn.polearm.billhook", "wpn.polearm.boar_spear", "wpn.polearm.glaive", "wpn.polearm.halberd",
	"wpn.polearm.lucerne", "wpn.polearm.pitchfork", "wpn.polearm.spear", "wpn.pole.lance", "wpn.ranged.shortbow", "wpn.ranged.longbow", "wpn.ranged.crossbow",
	"wpn.ranged.sling", "wpn.short.dagger", "wpn.short.knife", "wpn.short.parrying", "wpn.short.sickle", "wpn.short.stiletto", "wpn.thrown.axe",
	"wpn.thrown.javelin", "wpn.thrown.knife", "wpn.thrown.net", "wpn.thrown.flask", "wpn.thrown.rock", "wpn.unarmed.fists", "wpn.unarmed.knuckles"]
const W := 400
const H := 460
var only: PackedStringArray = []
var part := Vector2i(0, 1)
var vp: SubViewport
var cam: Camera3D
var cells: Array = []
var plain := false       # plain=1: the skin's bones set the game's own way; no air, no socket
var pics := true          # pics=0: only the numbers, without a window (fit for CI): godot --headless --fixed-fps 60 ...
var worst := {}
var kit := ""


func sim(sec: float) -> void:
	for _i in int(sec * 60.0):
		await physics_frame


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("out="):
			out = s.trim_prefix("out=")
		elif s == "pics=0":
			pics = false
		elif s.begins_with("only="):
			only = s.trim_prefix("only=").split(",", false)
		elif s.begins_with("part="):
			part = Vector2i(int(s.trim_prefix("part=").get_slice("/", 0)), int(s.trim_prefix("part=").get_slice("/", 1)))
	DirAccess.make_dir_recursive_absolute(out)
	root.scaling_3d_scale = 0.3
	plain = OS.get_cmdline_user_args().has("plain=1")
	VoxelRig.by_hand = not plain                                  # where the skin's bones are drawn can be asked (air())
	VoxelRig.use_bones = plain
	FigureModel.enabled = true                               # (without a window nobody is made a figure otherwise)
	p = PT.new(self, "arms%d" % part.x)
	var tmp := OS.get_user_data_dir().path_join("arms%d" % part.x)
	DirAccess.make_dir_recursive_absolute(tmp)
	var la: RealmLauncher = FD.make_launcher(self, tmp, "arms")
	for _i in 30:
		await process_frame
	(la.menu_node.find_child("NewGameButton", true, false) as Button).pressed.emit()
	for _i in 20:
		await process_frame
	(la.menu_node.find_child("SeedSpin", true, false) as SpinBox).value = 1
	(la.menu_node.find_child("WizardQuickBeginButton", true, false) as Button).pressed.emit()
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 400000:            # the wall's clock: with a window the world is made behind the curtain
		await process_frame
		if la.active_world is LivingValley and (la.active_world as LivingValley)._ready_done and not la.is_veiled() and not la.loading_veil().visible:
			break
	p.v = la.active_world as LivingValley
	if p.v == null:
		print("[arms] no valley")
		quit(1)
		return
	p.j = {"ok": true, "launcher": la, "v": p.v, "tmp": tmp}
	p.t0_tick = p.tick()
	print("[arms] in the valley after %d ms" % (Time.get_ticks_msec() - t))
	RenderingServer.render_loop_enabled = false          # (making the world waits for drawn frames; from here none is drawn)
	ValleyOrientation.of(p.v).ask_road_choice()
	await sim(1.0)
	await p.key("ENTER")
	await sim(0.5)
	await p.close_all()
	await p.teleport(Vector3(13.5, 0, -0.6))
	p.v.player_ctrl.cam_yaw = -PI * 0.5
	await sim(2.0)
	root.disable_3d = true
	vp = SubViewport.new()
	vp.size = Vector2i(W, H)
	vp.world_3d = root.world_3d
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	vp.msaa_3d = Viewport.MSAA_2X
	root.add_child(vp)
	cam = Camera3D.new()
	cam.far = 90.0
	vp.add_child(cam)
	cam.current = true
	var list := ARMS.duplicate()
	if not only.is_empty():
		list = list.filter(func(a: String) -> bool: return Array(only).any(func(o: String) -> bool: return a.contains(o)))
	for i in list.size():
		if i % part.y == part.x:
			await one(list[i])
	print("[arms] WORST of all: %s" % str(worst))
	print("[arms] errors %d %s" % [p.trap.count, str(p.trap.lines).left(900)])
	quit(0)


func hold_it(id: String) -> bool:
	var g := p.v.valley_gear.gear
	var ids := id.split("+")
	for w: String in ["off_hand", "main_hand"]:
		if g.worn(w) != null:
			g.unequip(w)
	for x: String in ids:
		var it := GearMaker.make(g.ledger.data, x.get_slice("!", 0), GearMaker.context(p.v.session, 0, "middling", 700), {"tier": "steel", "focus": x.contains("!focus")})
		if it == null:
			print("[arms] %s cannot be made" % x)
			return false
		var r := g.ledger.add_item(0, it)
		var e := g.equip(int(r.get("item_id", 0)))
		if not bool(e.get("ok", false)):
			print("[arms] %s cannot be held: %s" % [x, str(e)])
			return false
	await sim(1.5)
	return true


func one(id: String) -> void:
	if not await hold_it(id):
		return
	cells.clear()
	kit = id
	var a := p.v.player_actor
	var pc := p.v.player_ctrl
	var shoots := id.contains("ranged") or id.contains("thrown") or id.contains("focus")
	var y0 := -PI * 0.5
	pc.cam_yaw = y0
	pc.cam_pitch = -0.1
	await p.click_left()                             # the first blow brings it out
	await sim(1.6)
	if id.contains("thrown"):                          # the first blow threw the only one: another
		await hold_it(id)
	print("[arms] %s: in hand '%s' (%s), stowed %s" % [id, p.v._active_archetype(), GearHolds.model(p.v._equipped_world_weapon), str(a.rig.stowed)])
	await row("ready")
	p.mouse(MOUSE_BUTTON_RIGHT, true)
	await sim(0.8)
	await row("guard")
	p.mouse(MOUSE_BUTTON_RIGHT, false)
	await sim(0.7)
	if shoots:
		for k: Array in [["drawn level", 0.0, 0.0], ["drawn up", 0.45, 0.0], ["drawn, turned right", 0.0, -1.3]]:
			pc.cam_yaw = y0
			pc.cam_pitch = float(k[1])
			await sim(0.4)
			p.mouse(MOUSE_BUTTON_LEFT, true)
			await sim(0.9)
			pc.cam_yaw = y0 + float(k[2])
			await sim(0.7)
			await row(k[0])
			p.mouse(MOUSE_BUTTON_LEFT, false)
			await sim(3.2 if id.contains("crossbow") else 1.6)
			if id.contains("thrown"):
				await hold_it(id)
		pc.cam_yaw = y0
		pc.cam_pitch = -0.1
	else:
		for heavy: bool in [false, true]:
			p.mouse(MOUSE_BUTTON_LEFT, true)
			if heavy:
				await sim(0.75)
				await row("heavy, held back")
			else:
				await sim(0.05)
			p.mouse(MOUSE_BUTTON_LEFT, false)
			for _i in 90:
				await physics_frame
				if a.fsm.state == ActionFSM.State.ACTIVE:
					break
			await physics_frame
			await row("heavy blow" if heavy else "quick blow")
			await sim(1.4)
	sheet(id)


## The arrow on the string, or the crossbow's tiller, against the way he aims.
func off_aim() -> String:
	var w: Variant = p.v._equipped_world_weapon
	if w == null or not is_instance_valid(w):
		return ""
	var d := Vector3.ZERO
	var arrow: Variant = w.get(&"arrow_node")
	if arrow is Node3D and (arrow as Node3D).visible:
		d = (arrow as Node3D).global_basis.z.normalized()
	elif GearHolds.model(w) == "crossbow":
		d = ((w as Node3D).get_node("Tip") as Node3D).global_position - ((w as Node3D).get_node("Base") as Node3D).global_position
		d = d.normalized()                           # by the model's own marks: its tiller lies along +Z, not +Y (pr_tiller.gd)
	if d == Vector3.ZERO:
		return ""
	var f: Vector3 = p.v._player_aim_ray()["forward"]
	if p.v.has_method(&"_hero_shot_way"):                  # where it would fly: not quite the lens, which looks over his shoulder
		f = (p.v.call(&"_hero_shot_way") as Vector3).normalized()
	return "%.0f deg off the aim (sideways %.0f, up %.0f)" % [rad_to_deg(d.angle_to(f)), rad_to_deg(angle_difference(atan2(f.x, f.z), atan2(d.x, d.z))), rad_to_deg(asin(d.y) - asin(f.y))]


## The drawn air at each joint of the arms, in centimetres: the least distance between any corner of the outer part's skin and any
## of the inner part's, near the joint, as the skin is drawn now. Two parts that meet have 0 to 1 (measured at rest: 0.1 to 0.7);
## more, and nothing at all joins them: the limb floats. It does not see a gap that is open on one side only.
const AIR_CM := 1.5
const JOINTS := {"shoulder_r": [1, 3], "elbow_r": [3, 4], "wrist_r": [4, 5], "shoulder_l": [1, 6], "elbow_l": [6, 7], "wrist_l": [7, 8]}


func air(rig: VoxelRig) -> Dictionary:
	rig.sync_skin(0.0)
	var on_of := {}                                  # a bone of the skin -> the limb it is part of (hands are parts put on theirs)
	for i in 15:
		on_of[i] = i
	for part: StringName in rig._shown:
		if rig._shown[part] != &"":
			on_of[FigureOps.bone_index(rig._shown[part])] = FigureOps.bone_index(FigureSculpt.parent_of(rig._shown[part]))
	var pts := {}
	for l in [1, 3, 4, 5, 6, 7, 8]:
		pts[l] = []
	for sk in rig.skins:
		var ar := sk.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
		var b: PackedInt32Array = ar[Mesh.ARRAY_BONES]
		var w: PackedFloat32Array = ar[Mesh.ARRAY_WEIGHTS]
		for i in v.size():
			var l: int = on_of.get(b[i * 4], -1)
			if not pts.has(l):
				continue
			var at := Vector3.ZERO
			for q in 4:
				if w[i * 4 + q] > 0.0:
					at += (rig._put.get(b[i * 4 + q], Transform3D.IDENTITY) as Transform3D) * v[i] * w[i * 4 + q]
			(pts[l] as Array).append(at)
	var r := {}
	for j: String in JOINTS:
		var pa: int = JOINTS[j][0]
		var ch: int = JOINTS[j][1]
		var o := rig.drawn_bone(ch).origin
		var cells := {}
		for q: Vector3 in pts[pa]:
			if q.distance_to(o) < 0.3:
				var c := Vector3i((q / 0.03).floor())
				if not cells.has(c):
					cells[c] = []
				(cells[c] as Array).append(q)
		var best := 0.15
		for q: Vector3 in pts[ch]:
			if q.distance_to(o) > 0.3:
				continue
			var c := Vector3i((q / 0.03).floor())
			var ring := ceili(best / 0.03)
			for x in range(-ring, ring + 1):
				for y in range(-ring, ring + 1):
					for z in range(-ring, ring + 1):
						for t: Vector3 in cells.get(c + Vector3i(x, y, z), []):
							best = minf(best, q.distance_to(t))
			if best < 0.004:
				break
		r[j] = snappedf(best * 100.0, 0.1)
	return r


## How far the round head of each upper arm, as it is drawn, stands from its socket in the trunk, in centimetres. This is what
## sees an arm that hangs on by one corner, which air() does not. Where ShoulderJoint draws the arm from its socket this is 0 by
## construction: it guards the cure, it does not judge it (that the pictures do, and test_shoulder_closed).
const SOCKET_CM := 2.0
const HERO_HEADS: PackedVector3Array = [Vector3(0.05106, -0.05177, -0.01612), Vector3(0.01075, -0.275, 0.0), Vector3(-0.05106, -0.05177, -0.01612), Vector3(-0.01075, -0.275, 0.0)]   # the hero of seed 1, for a tree without heads()
var heads := PackedVector3Array()          # right head, right elbow, left head, left elbow, on their own bones


func socket(rig: VoxelRig) -> Dictionary:
	if heads.is_empty():
		heads = rig.figure.sculpt.call(&"heads") if rig.figure.sculpt.has_method(&"heads") else HERO_HEADS
	var r := {}
	for n: Array in [["head_r", 3, &"upper_arm_r", 0], ["head_l", 6, &"upper_arm_l", 2]]:
		if not rig._put.has(n[1]):
			continue
		var h := heads[n[3]]
		var now := ((rig._put[1] as Transform3D).affine_inverse() * (rig._put[n[1]] as Transform3D)) * h
		var home := Transform3D((rig.bind.get(&"torso", Basis.IDENTITY) as Basis) * (rig._bind_inv.get(n[2], Basis.IDENTITY) as Basis), rig.rest[n[2]]) * h
		r[n[0]] = snappedf(now.distance_to(home) * 100.0, 0.1)
	return r


func row(state: String) -> void:
	await process_frame
	if plain and state.begins_with("drawn"):
		var tr: Array = []
		for _i in 6:
			await physics_frame
			tr.append("tick " + off_aim().get_slice(" ", 0))
			await process_frame
			tr.append("frame " + off_aim().get_slice(" ", 0))
		print("[arms]   degrees off, tick by tick: %s" % ", ".join(tr))
	var a := p.v.player_actor
	var st := str(ActionFSM.State.keys()[a.fsm.state])
	var o := off_aim()
	var g := air(a.rig) if not plain else {}
	var so := socket(a.rig) if not plain else {}
	for k: String in so:
		if float(so[k]) > float((worst.get(k, [0.0]) as Array)[0]):
			worst[k] = [so[k], kit, state]
	for k: String in g:
		if float(g[k]) > float((worst.get(k, [0.0]) as Array)[0]):
			worst[k] = [g[k], kit, state]
	print("[arms]   %s | %s | %s | air %s | head out of its socket %s%s" % [state, st, o, str(g), str(so), "  <<< FLOATS" if g.values().any(func(x: float) -> bool: return x > AIR_CM) or so.values().any(func(x: float) -> bool: return x > SOCKET_CM) else ""])
	if not pics:
		return
	var at := a.global_position + Vector3(0, 1.0, 0)
	var f := -Basis(Vector3.UP, p.v.player_ctrl.cam_yaw).z          # where he looks
	var r := f.cross(Vector3.UP)
	var imgs: Array = []
	for d: Vector3 in [-f, r, f, -r]:
		var eye := at + d * 3.1 + Vector3(0, 0.35, 0)
		imgs.append(grab(Transform3D(Basis.looking_at(at - eye), eye), 42.0))
	var lens := root.get_camera_3d()
	imgs.append(grab(lens.global_transform, lens.fov))
	cells.append([state + ("  " + o if o != "" else ""), imgs])


func grab(t: Transform3D, fov: float) -> Image:
	cam.fov = fov
	cam.global_transform = t
	cam.force_update_transform()
	RenderingServer.camera_set_transform(cam.get_camera_rid(), t)
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	RenderingServer.force_draw(false)
	return vp.get_texture().get_image()


func sheet(id: String) -> void:
	if not pics:
		return
	var im := Image.create(W * 5, H * cells.size(), false, Image.FORMAT_RGB8)
	for y in cells.size():
		for x in 5:
			var c: Image = cells[y][1][x]
			c.convert(Image.FORMAT_RGB8)
			im.blit_rect(c, Rect2i(0, 0, W, H), Vector2i(x * W, y * H))
	var f := out.path_join(id.replace("wpn.", "").replace("shd.", "").replace("!", "_") + ".jpg")
	im.save_jpg(f, 0.85)
	print("[arms] sheet %s: %s" % [f.get_file(), " / ".join(cells.map(func(c: Array) -> String: return c[0]))])

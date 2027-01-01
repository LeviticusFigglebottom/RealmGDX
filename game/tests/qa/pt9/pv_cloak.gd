extends "res://tests/qa/pt7/pr_arms.gd"
## QA AUDIT_8 section 10, the lead's order of 24 December, 17:26 ET: a hero in a wool cloak through what the first hour asks of him,
## in the real valley, by keys: walking, running, turning about, crouching, jumping, rolling, guard and blows, the bout with Ser Aldric,
## bow and crossbow drawn, up on the horse, walking, galloping, turning, sword, bow and crossbow from the saddle, down again.
## Every frame is measured by the numbers of rig/tests/test_cloak_falls.gd (its limits): the hem's way in one frame of 1/60 s, how
## often it swings back by more than 10 cm in ten seconds, how far it is short of what is under it (that is: in him or in the saddle).
##   godot --headless --fixed-fps 60 --path game --script res://tests/qa/pt9/pv_cloak.gd -- pics=0 [planted=1: the flapping cloak, the control]
##   with a window: out=<dir>: a sheet for each thing he does
## HARNESS: the cloak, the arms and the horse are given; he is set down on the east road.
const HEM_FRAME := 0.045
const HEM_TURN := 0.10
var now_does := ""
var book := {}
var _was := NAN
var _end := NAN
var _dir := 0
var _mark := ""
var told := 0


func begins(what: String) -> void:
	now_does = what


func rec() -> Dictionary:
	if not book.has(now_does):
		book[now_does] = {"n": 0, "unlaid": 0, "most": 0.0, "over": 0, "turns": 0, "short": 0.0, "short_n": 0, "lo": INF, "hi": 0.0, "bad": 0, "eye": 0.0}
	return book[now_does]


func watch() -> void:
	if now_does == "" or p == null or p.v == null or not is_instance_valid(p.v):
		return
	var a := p.v.player_actor
	if a == null or not is_instance_valid(a) or a.rig == null:
		return
	var r: VoxelRig = a.rig
	var b := rec()
	b.n += 1
	b.eye = maxf(b.eye, r._eye_m)
	var hem: float = r._cloak_off.x
	if hem < 0.0:
		b.unlaid += 1
		_was = NAN
		return
	if not (is_finite(hem) and is_finite(r._cloak_off.y)) or not a.global_position.is_finite():
		b.bad += 1
		return
	if not is_nan(_was) and _mark == now_does:
		b.most = maxf(b.most, absf(hem - _was))
		b.over += int(absf(hem - _was) > HEM_FRAME)
		if absf(hem - _was) > HEM_FRAME and told < 40:
			told += 1
			print("[cloak]    %s, frame %d: hem %.0f -> %.0f mm, asked for %.0f, he goes %.1f m/s, blow %.2f aim %.2f, stowed %s, %s" % [now_does, b.n, _was * 1000.0, hem * 1000.0, r._cloak_want.x * 1000.0, a.velocity.length(), r._blow, r._aim.z, r.stowed, ActionFSM.State.keys()[a.fsm.state]])
	b.lo = minf(b.lo, hem)
	b.hi = maxf(b.hi, hem)
	var short := r._cloak_want.x - hem
	b.short = maxf(b.short, short)
	b.short_n += int(short > 0.0005)
	if is_nan(_end) or _mark != now_does:
		_end = hem
		_dir = 0
	var by := hem - _end
	if _dir == 0 or signf(by) == _dir:
		if _dir != 0 or absf(by) > HEM_TURN:
			_dir = int(signf(by))
			_end = hem
	elif absf(by) > HEM_TURN:
		b.turns += 1
		_dir = -_dir
		_end = hem
	_was = hem
	_mark = now_does
	if b.n % 15 == 0 and pics:
		var th := through(r)
		b.looked = int(b.get("looked", 0)) + 1
		b.out_n = int(b.get("out_n", 0)) + int(th > 1.0)
		b.out_cm = maxf(float(b.get("out_cm", 0.0)), th)


## By the skin itself, not by the cloak's own sums: how far (cm) anything of his hips and legs, as drawn now, stands out behind the
## outermost of the cloak at the same place (cells of 3 cm in the trunk's own space). 0: nothing of him shows through it.
var _cv: Array = []          # [skin mesh, cloak corners, body corners], each corner [place, bones, weights]
var _cv_of: Object = null


func through(rig: VoxelRig) -> float:
	if _cv_of != rig.figure:
		_cv_of = rig.figure
		_cv = [[], []]
		for sk in rig.skins:
			var ar := sk.mesh.surface_get_arrays(0)
			var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
			var bo: PackedInt32Array = ar[Mesh.ARRAY_BONES]
			var we: PackedFloat32Array = ar[Mesh.ARRAY_WEIGHTS]
			for i in v.size():
				var cloth := 0.0
				var legs := 0.0
				for q in 4:
					if bo[i * 4 + q] == VoxelRig.CLOAK_LOW:
						cloth += we[i * 4 + q]
					elif bo[i * 4 + q] in [0, 9, 10, 11, 12, 13, 14]:
						legs += we[i * 4 + q]
				if cloth > 0.0 or (legs > 0.6 and i % 3 == 0):
					(_cv[0 if cloth > 0.0 else 1] as Array).append([v[i], bo.slice(i * 4, i * 4 + 4), we.slice(i * 4, i * 4 + 4)])
		print("[cloak] the skin: %d corners of the cloak, %d of hips and legs looked at" % [_cv[0].size(), _cv[1].size()])
	var inv := rig.drawn_bone(1).affine_inverse()
	var xf := {}
	for i in FigureOps.bone_count():                # from the renderer: the cloak's bone is only handed to it (_cloak_hangs)
		xf[i] = inv * RenderingServer.skeleton_bone_get_transform(rig._skeleton, i)
	var back := {}
	for c: Array in _cv[0]:
		var at := skinned(c, xf)
		var k := Vector2i(floori(at.x / 0.03), floori(at.y / 0.03))
		back[k] = minf(float(back.get(k, INF)), at.z)
	var worst_z := 0.0
	for c: Array in _cv[1]:
		var at := skinned(c, xf)
		var k := Vector2i(floori(at.x / 0.03), floori(at.y / 0.03))
		if back.has(k):
			worst_z = maxf(worst_z, float(back[k]) - at.z)
	return worst_z * 100.0


func skinned(c: Array, xf: Dictionary) -> Vector3:
	var at := Vector3.ZERO
	for q in 4:
		if c[2][q] > 0.0:
			at += (xf.get(c[1][q], Transform3D.IDENTITY) as Transform3D) * (c[0] as Vector3) * c[2][q]
	return at


func look(what: String) -> void:
	if not pics:
		return
	var from := now_does
	now_does = ""
	kit = "cloak"
	await row(what)
	now_does = from


## Holds actions for so long, the camera turning by `turn` radians a second.
func holds(acts: Array, sec: float, turn := 0.0) -> void:
	for x: StringName in acts:
		Input.action_press(x)
	for _i in int(sec * 60.0):
		p.v.player_ctrl.cam_yaw += turn / 60.0
		await physics_frame
	for x: StringName in acts:
		Input.action_release(x)


func blows(n: int) -> void:
	for i in n:
		p.mouse(MOUSE_BUTTON_LEFT, true)
		await sim(0.05 if i % 2 == 0 else 0.8)
		p.mouse(MOUSE_BUTTON_LEFT, false)
		await sim(1.0)


func one(id: String) -> void:
	process_frame.connect(watch)
	if OS.get_cmdline_user_args().has("planted=1"):
		VoxelRig.cloak_flaps = true
	var a := p.v.player_actor
	var pc := p.v.player_ctrl
	var g := p.v.valley_gear.gear
	var ck := GearMaker.make(g.ledger.data, "clo.cloak", GearMaker.context(p.v.session, 0, "middling", 700))
	print("[cloak] put on: %s" % str(g.equip(int(g.ledger.add_item(0, ck).get("item_id", 0)))).left(200))
	for _i in 1800:
		await process_frame
		if a.rig._full and a.rig._job == null and a.rig._sway.has(VoxelRig.CLOAK_LOW):
			break
	await sim(1.0)
	if not a.rig._skeleton.is_valid():
		a.rig._skeleton = root.get_world_3d().space       # (as test_cloak_falls: nothing is drawn here, any id will do)
	print("[cloak] near body %s, the cloak on it %s, bones known %s, eye %.1f m" % [a.rig._full, a.rig._sway.has(VoxelRig.CLOAK_LOW), a.rig._skeleton.is_valid(), a.rig._eye_m])
	if OS.get_cmdline_user_args().has("bare=1"):             # nothing at his belt or on his back
		for w: String in ["off_hand", "main_hand"]:
			if g.worn(w) != null:
				g.unequip(w)
		for q in 10:
			g.set_quick(q, {})
		await sim(2.0)
	pc.cam_yaw = -PI * 0.5
	begins("stands")
	await sim(3.0)
	await look("stands")
	begins("walks")
	await holds([&"move_forward"], 5.0)
	begins("walks, turning about")
	await holds([&"move_forward"], 6.0, 1.6)
	await look("walks")
	begins("runs")
	pc.cam_yaw = -PI * 0.5
	await holds([&"move_forward", &"sprint"], 4.0)
	begins("runs, turning about")
	await holds([&"move_forward", &"sprint"], 6.0, 1.6)
	await look("runs")
	begins("goes backward and sideways")
	await holds([&"move_back"], 2.0)
	await holds([&"move_right"], 2.0)
	await holds([&"move_left"], 2.0)
	for k: Array in [["jumps", KEY_SPACE], ["crouches", KEY_C], ["rolls", KEY_ALT]]:
		begins(k[0])
		for _i in 3:
			p.raw_key(KEY_W, true)
			await sim(0.4)
			p.raw_key(k[1], true)
			await sim(0.1)
			p.raw_key(k[1], false)
			await sim(1.0)
			p.raw_key(KEY_W, false)
		await sim(0.5)
		await look(k[0])
	if OS.get_cmdline_user_args().has("foot=1"):
		tell()
		return
	begins("")
	await hold_it("wpn.blade.arming+shd.heater")
	begins("sword: blows")
	await blows(6)
	await look("after the blows")
	begins("sword: guard, and walks in it")
	p.mouse(MOUSE_BUTTON_RIGHT, true)
	await sim(1.0)
	await holds([&"move_forward"], 2.0)
	await look("on guard")
	p.mouse(MOUSE_BUTTON_RIGHT, false)
	await sim(1.0)
	for w: String in ["longbow", "crossbow"]:
		begins("")
		await hold_it("wpn.ranged." + w)
		await p.click_left()
		await sim(3.0)
		begins(w + ", on foot")
		await shots()
	begins("")
	await hold_it("wpn.blade.arming+shd.heater")
	await ride()
	tell()


func tell() -> void:
	var a := p.v.player_actor
	begins("")
	process_frame.disconnect(watch)
	print("[cloak] === %s" % ("PLANTED, the control" if VoxelRig.cloak_flaps else "as it is"))
	for k2: String in book:
		var b: Dictionary = book[k2]
		print("[cloak] %-34s %5d frames | hem at most %3.0f mm a frame, over 45 mm %2d times | swings back %2d times (%.1f in 10 s) | in him by %4.1f mm at most, %d frames | hangs %3.0f to %3.0f mm out | legs seen through it: %d of %d looks, %.1f cm | not worked out %d | not a number %d | eye %.0f m" % [k2, b.n, b.most * 1000.0, b.over,
			b.turns, b.turns * 600.0 / maxf(1.0, b.n), b.short * 1000.0, b.short_n, b.lo * 1000.0 if b.lo < INF else -1.0, b.hi * 1000.0, b.get("out_n", 0), b.get("looked", 0), b.get("out_cm", 0.0), b.unlaid, b.bad, b.eye])
	if pics:
		sheet("cloak")
	if DisplayServer.get_name() == "headless":
		a.rig._skeleton = RID()


## Drawn level, up, and turned by a right angle while drawn; loosed.
func shots() -> void:
	var pc := p.v.player_ctrl
	for k: Array in [["level", 0.0, 0.0], ["up", 0.45, 0.0], ["turned", 0.0, -1.3]]:
		pc.cam_pitch = k[1]
		p.mouse(MOUSE_BUTTON_LEFT, true)
		await sim(0.8)
		for _i in 30:
			pc.cam_yaw += float(k[2]) / 30.0
			await physics_frame
		await sim(0.6)
		await look("%s, drawn %s" % [now_does, k[0]])
		p.mouse(MOUSE_BUTTON_LEFT, false)
		await sim(3.4)
	pc.cam_pitch = -0.1


func ride() -> void:
	var m := ValleyMounts.of(p.v)
	m.grant_horse(0, "bramble", "earned")
	m.saddle_horse(0)
	await p.teleport(Vector3(6, 0, 34))
	await p.key("H")
	for _i in 40:
		await sim(0.5)
		if p.hud_prompt().containsn("mount") or p.hud_prompt().containsn("ride"):
			break
	begins("gets on")
	await p.key("E")
	await sim(3.0)
	print("[cloak] mounted %s, '%s'" % [m.is_mounted(0), p.hud_prompt()])
	if not m.is_mounted(0):
		return
	begins("sits the horse")
	await sim(2.0)
	await look("sits the horse")
	begins("rides at a walk")
	await holds([&"move_forward"], 5.0, 0.5)
	await look("rides at a walk")
	begins("gallops, turning")
	await holds([&"move_forward", &"sprint"], 8.0, 0.8)
	await look("gallops")
	begins("sword from the saddle")
	await blows(4)
	await holds([&"move_forward"], 1.0)
	await blows(2)
	await look("sword from the saddle")
	for w: String in ["longbow", "crossbow"]:
		begins("")
		await hold_it("wpn.ranged." + w)
		print("[cloak] in the saddle with the %s: mounted %s, in hand '%s', says %s" % [w, m.is_mounted(0), p.v._active_archetype(), str(p.toasts.slice(-2).map(func(x: Dictionary) -> String: return String(x.text)))])
		begins(w + ", in the saddle")
		await shots()
		begins(w + ", in the saddle, riding")
		Input.action_press(&"move_forward")
		await shots()
		Input.action_release(&"move_forward")
	begins("gets down")
	await holds([], 1.0)
	await p.key("E")
	await sim(3.0)
	print("[cloak] down again: mounted %s" % m.is_mounted(0))
	begins("on foot again")
	await holds([&"move_forward"], 4.0)
	await look("on foot again")

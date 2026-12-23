extends SceneTree
## Lane play-review: the real game from New Journey, windowed, driven by a short text script of player commands, with
## pictures and film strips. One batch = one script file = one short windowed run.
##   godot --path game --script res://tools/visual_audit/play_review.gd -- script=<file.txt> out=<dir>
##     [res=1920x1080] [seed=11] [preset=old_empire] [family=market_craft] [quit_s=280]
## A script is one command a line (# = comment):
##   hour H [hold]             the sky clock to H (hold: it stands still)
##   at X Z TX TZ [pitch] [s]  the hero stands at X,Z and looks at TX,TZ (staging: a teleport, always logged)
##   go NAME [dist] [pitch]    as `at`, in front of a named place (see _places)
##   walk X Z [max_s]          walks there with the move key (real controller, real collision)
##   key ACTION                one press of an input action
##   hold ACTION S             the action held for S seconds
##   pick ID                   presses the open card's choice with that id ("pick a|b": the first one there)
##   shot NAME                 a picture; the log line carries the prompt, the card and the purse
##   film NAME N DT            N pictures, DT seconds apart
##   cam X H Z TX TH TZ [fov]  a free camera (heights above the ground); `cam off` gives the player's back
##   hud on|off, wait S, view  the HUD, a pause, the first/third person key
##   do EXPR                   an expression with v (LivingValley), s (session), a (the hero's body); printed
##   coin N                    puts N copper in the purse (staging, logged)
##   people R                  prints who and what stands within R m of the hero

const LJ := preload("res://tests/life/life_journey.gd")
const DoorTest := preload("res://tests/slice_ws2/test_flagon_door.gd")

var _a := {"script": "", "out": "user://play_review", "res": "1920x1080", "seed": "11", "preset": "old_empire",
	"family": "market_craft", "quit_s": "280", "start": "0"}
var v: LivingValley = null
var _launcher: Node = null
var _cam: Camera3D = null
var _t0 := 0
var _n := 0
var _dry := false                # headless: every step, prompt and card in the log, no pictures


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			_a[kv[0]] = kv[1]
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _seconds(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _over() -> bool:
	return Time.get_ticks_msec() - _t0 > int(float(String(_a.quit_s)) * 1000.0)


func _run() -> void:
	_t0 = Time.get_ticks_msec()
	_dry = DisplayServer.get_name() == "headless" and String(_a.get("dry", "")) == "1"
	if DisplayServer.get_name() == "headless" and not _dry:
		push_error("play_review: needs a real window (dry=1: the steps and the log only)")
		quit(2)
		return
	var f := FileAccess.open(String(_a.script), FileAccess.READ)
	if f == null:
		push_error("play_review: no script %s" % String(_a.script))
		quit(2)
		return
	var lines := f.get_as_text().split("\n")
	DirAccess.make_dir_recursive_absolute(String(_a.out))
	var wh := String(_a.res).split("x")
	root.mode = Window.MODE_WINDOWED
	root.borderless = true
	root.size = Vector2i(int(wh[0]), int(wh[1]))
	root.position = Vector2i.ZERO
	await _frames(4)
	var tmp := OS.get_user_data_dir().path_join("play_review_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(tmp)
	_launcher = DoorTest.make_launcher(self, tmp, "play")
	await _frames(3)
	if String(_a.get("exp", "")) != "":
		(_launcher.get("menu_node") as MainMenu).select_experience(String(_a.exp))
	var j: Dictionary = DoorTest.wizard_journey(_launcher as RealmLauncher, String(_a.preset), int(String(_a.seed)), int(String(_a.start)), String(_a.family))
	await _frames(4)
	v = _launcher.get("active_world") as LivingValley
	if v != null and _a.has("adopt"):                  # live as a lord of the valley's realm (the take-over start)
		v = await _as_lord(v, tmp)
	if not bool(j.get("ok", false)) or v == null:
		push_error("play_review: no valley: %s" % String(j.get("error", "")))
		quit(1)
		return
	var veil: CanvasLayer = _launcher.call(&"loading_veil") if is_instance_valid(_launcher) else null
	while veil != null and veil.visible and Time.get_ticks_msec() - _t0 < 90000:
		await process_frame
	print("play_review: in the valley after %.1f s, hour %.2f at %s" % [(Time.get_ticks_msec() - _t0) / 1000.0, v.atmosphere_rig.get_hour(), v.player_actor.global_position])
	var t_ask := Time.get_ticks_msec()                 # the arrival's question comes a few seconds in: "I know these roads"
	while not ValleyOrientation.is_asking(v) and Time.get_ticks_msec() - t_ask < 14000:
		await process_frame
	if ValleyOrientation.is_asking(v):
		await _seconds(0.5)
		await _act(&"dialogue_choice_2")
		await _seconds(1.0)
		if ValleyOrientation.is_asking(v):             # an experience's own card has the one answer
			await _act(&"dialogue_choice_1")
			await _seconds(1.0)
	print("play_review: arrival question answered=%s after %.1f s" % [not ValleyOrientation.is_asking(v), (Time.get_ticks_msec() - t_ask) / 1000.0])
	for raw: String in lines:
		var ln := raw.strip_edges()
		if ln == "" or ln.begins_with("#"):
			continue
		if _over():
			print("play_review: OUT OF TIME at '%s'" % ln)
			break
		await _do(ln)
	print("play_review: done, %d pictures in %.0f s" % [_n, (Time.get_ticks_msec() - _t0) / 1000.0])
	DoorTest._rm_tree(tmp)
	OS.kill(OS.get_process_id())


func _act(action: StringName) -> void:
	for down: bool in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = down
		ev.strength = 1.0 if down else 0.0
		Input.parse_input_event(ev)
		await _frames(3)


func _do(ln: String) -> void:
	var w := ln.split(" ", false)
	match w[0]:
		"hour":
			v.atmosphere_rig.set_hour(float(w[1]), w.size() > 2)
			await _seconds(1.5)
		"at":
			await _stand(Vector3(float(w[1]), 0, float(w[2])), Vector3(float(w[3]), 0, float(w[4])), float(w[5]) if w.size() > 5 else -0.14, float(w[6]) if w.size() > 6 else 0.8)
		"go":
			var pl: Array = _place(w[1])
			if pl.is_empty():
				print("play_review: no place %s" % w[1])
				return
			var p: Vector3 = pl[0]
			var out: Vector3 = pl[1]
			await _stand(p + out * (float(w[2]) if w.size() > 2 else 1.4), p, float(w[3]) if w.size() > 3 else -0.14)
		"walk":
			await _walk(Vector3(float(w[1]), 0, float(w[2])), float(w[3]) if w.size() > 3 else 25.0)
		"key":
			await _act(StringName(w[1]))
			await _seconds(0.7)
		"hold":
			Input.action_press(StringName(w[1]))
			await _seconds(float(w[2]))
			Input.action_release(StringName(w[1]))
		"pick":
			var ids: PackedStringArray = []
			var ok := false
			for b: Button in _choices():
				ids.append(String(b.get_meta(&"choice_id")) + ("(off)" if b.disabled else ""))
			for id: String in w[1].split("|"):
				for b: Button in _choices():
					if not ok and not b.disabled and _fits(String(b.get_meta(&"choice_id")), id):
						b.pressed.emit()
						ok = true
				if ok:
					break
			print("play_review: pick %s -> %s of %s" % [w[1], ok, ",".join(ids)])
			await _seconds(0.8)
		"shot":
			await _shot(w[1])
		"film":
			for i in int(w[2]):
				await _shot("%s_%02d" % [w[1], i], i == 0)
				await _seconds(float(w[3]))
		"cam":
			if w[1] == "off":
				if _cam != null:
					_cam.queue_free()
					_cam = null
				v.player_ctrl.cam.make_current()
				return
			if _cam == null:
				_cam = Camera3D.new()
				v.add_child(_cam)
				_cam.far = GraphicsQuality.VIEW_FAR_M
			_cam.fov = float(w[7]) if w.size() > 7 else 55.0
			var c := _gp(float(w[1]), float(w[3]), float(w[2]))
			_cam.look_at_from_position(c, _gp(float(w[4]), float(w[6]), float(w[5])))
			_cam.make_current()
			await _seconds(1.2)
		"hud":
			v.hud.visible = w[1] == "on"
			if v.hud_orchestrator != null:
				v.hud_orchestrator.visible = w[1] == "on"
		"wait":
			await _seconds(float(w[1]))
		"view":
			v.toggle_camera_view()
			await _seconds(0.6)
		"coin":
			v.session.surfaces.credit_coin(v.local_slot, int(w[1]))
			print("play_review: STAGED %s copper, purse %d" % [w[1], _purse()])
		"do":
			var e := Expression.new()
			var src := ln.substr(3)
			if e.parse(src, ["v", "s", "a", "life", "tool"]) != OK:
				print("play_review: do: %s" % e.get_error_text())
				return
			var r: Variant = e.execute([v, v.session, v.player_actor, ValleyLife.of(v), self], self, true)
			print("play_review: do %s = %s" % [src, str(r).left(600)])
			await _frames(2)
		"hours":                                       # the living clock run on, an hour at a time
			for _h in int(w[1]):
				(v.living_clock as LivingClock).advance_minutes(60)
				(v.living_clock as LivingClock).flush_jobs()
				await _frames(1)
		"tosiege":                                     # W[1] metres townward of the siege lines, looking at the camp
			var vs := ValleySiege.of(v)
			var front := vs.lines_pos()
			await _stand(front - vs.dir() * float(w[1]), vs.camp_pos() if float(w[1]) > 6.0 else front)
		"siege":
			await _to_siege(int(w[1]) if w.size() > 1 else 60)
		"stage":
			_stage(w[1])
			await _seconds(1.2)
		"unstage":
			var wi := ValleyLife.of(v).provider("wild") as WildEncounters
			if wi._live.has(v.local_slot):
				wi._clear_bodies(wi._live[v.local_slot])
				wi._live.erase(v.local_slot)
		"land":                                        # W[1]: a livelihood place (data/ai/land.json), W[2] metres off it, on its dry side
			var pl: Dictionary = ValleyLand.of(v).places.get(w[1], {})
			if pl.is_empty():
				print("play_review: no land place %s of %s" % [w[1], ValleyLand.of(v).places.keys()])
				return
			var lp: Vector3 = pl["pos"]
			var best := lp
			var bs := INF
			for k in 16:
				var q := lp + Vector3(sin(TAU * k / 16.0), 0, cos(TAU * k / 16.0)) * float(w[2])
				var s := absf(float(v.world.ground_y_at(q.x, q.z)) - lp.y)
				if s < bs:
					bs = s
					best = q
			await _stand(best, lp)
		"thieve":                                      # lifts from one kept stall after another until somebody names the thief
			for i in 9:
				await _to_stall(i * 3)
				await _act(&"interact")
				await _seconds(0.5)
				await _do("pick steal")
				if ValleyLaw.of(v.session).bounty(v.local_slot) > 0:
					break
				v.atmosphere_rig.set_hour(v.atmosphere_rig.get_hour() + 0.35)
			print("play_review: bounty %d" % ValleyLaw.of(v.session).bounty(v.local_slot))
		"until":                                       # W[1] seconds at most, until a choice W[2] is on offer
			var t_u := Time.get_ticks_msec()
			while Time.get_ticks_msec() - t_u < int(float(w[1]) * 1000.0):
				var there := false
				for b: Button in _choices():
					there = there or String(b.get_meta(&"choice_id")).begins_with(w[2])
				if there:
					break
				await _frames(10)
			print("play_review: waited %.0f s for %s" % [(Time.get_ticks_msec() - t_u) / 1000.0, w[2]])
		"stall":
			await _to_stall()
		"talk":
			await _to_person(w[1], float(w[2]) if w.size() > 2 else 1.7)
		"people":
			_people(float(w[1]))
		_:
			print("play_review: unknown '%s'" % ln)


func _gp(x: float, z: float, up: float) -> Vector3:
	return Vector3(x, float(v.world.ground_y_at(x, z)) + up, z)


func _purse() -> int:
	var h := ValleyHomes.of(v.session)
	return h.purse_of(v.local_slot) if h != null else -1


## "fight" fits "fight", "fight:x" and "lair:fight".
static func _fits(id: String, want: String) -> bool:
	return id.begins_with(want) or id.get_slice(":", 1).begins_with(want)


## Leaves whatever card is open, by its own button.
func _leave_card() -> void:
	for want: String in ["close", "leave", "home_leave", "farewell", "back"]:
		for b: Button in _choices():
			if String(b.get_meta(&"choice_id")) == want and not b.disabled:
				b.pressed.emit()
				await _frames(4)
				return
	for n: Node in root.find_children("*", "Button", true, false):      # a card without its own way out: the corner's Leave
		if (n as Button).is_visible_in_tree() and (n as Button).text.to_lower() == "leave" and not _choices().is_empty():
			(n as Button).pressed.emit()
			await _frames(4)
			return


## At a stall someone keeps now, on the customer's side.
func _to_stall(skip := 0) -> void:
	var dp: Object = v.call(&"_deeds_presenter")
	for tries in 6:
		var obs: Array = dp.call(&"observers")
		for i in obs.size():
			var o: Dictionary = obs[(i + skip) % obs.size()]
			for k in 8:
				var ang := TAU * float(k) / 8.0
				var p: Vector3 = (o.pos as Vector3) + Vector3(sin(ang), 0, cos(ang)) * 1.7
				if Vector2(p.x, p.z).length() > 30.0:
					continue
				v.world.teleport_player(v.player_actor, _gp(p.x, p.z, 0.1))
				LJ.face(v, o.pos as Vector3)
				if String(v.interact_target().get("kind", "")) == "deeds_stall":
					await _stand(p, o.pos as Vector3)
					print("play_review: at a kept stall, %s" % v.interact_prompt())
					return
		await _seconds(4.0)
	print("play_review: no stall is kept now")


func _stand(p: Vector3, look: Vector3, pitch := -0.14, settle := 0.8) -> void:
	await _leave_card()
	v.world.teleport_player(v.player_actor, _gp(p.x, p.z, 0.1))
	v.player_actor.velocity = Vector3.ZERO
	var d := look - p
	var yaw := atan2(-d.x, -d.z)
	v.player_actor.face_yaw = yaw + PI
	v.player_actor.rotation.y = yaw + PI
	v.player_ctrl.cam_yaw = yaw
	v.player_ctrl.cam_pitch = pitch
	await _seconds(settle)


func _walk(to: Vector3, max_s: float) -> void:
	var t := Time.get_ticks_msec()
	Input.action_press(&"move_forward")
	var d := INF
	while Time.get_ticks_msec() - t < int(max_s * 1000.0):
		var q := v.player_actor.global_position
		d = Vector2(to.x - q.x, to.z - q.z).length()
		if d < 0.8:
			break
		v.player_ctrl.cam_yaw = atan2(-(to.x - q.x), -(to.z - q.z))
		await process_frame
	Input.action_release(&"move_forward")
	await _seconds(0.3)
	print("play_review: walked %.1f s, %.1f m short" % [(Time.get_ticks_msec() - t) / 1000.0, d])


## Named places: [point, the way out of it (unit, flat)].
func _place(n: String) -> Array:
	var homes := ValleyHomes.of(v.session)
	if homes != null and not homes.house(n).is_empty():
		var h := homes.house(n)
		return [h["door"], h["out"]]
	match n:
		"hall":
			var hall := ValleyLife.of(v).provider("factions") as ValleyFactionHall
			var at := hall.hall_pos(v)
			for b: Dictionary in v.world.landscape.building_records:
				if String(b.get("name", "")) == String((ValleyCouncil.data().get("hall", {}) as Dictionary).get("door", "")):
					var c: Vector3 = b["pos"]
					return [at, Vector3(at.x - c.x, 0, at.z - c.z).normalized()]
		"flagon":
			return [v.world.world_pos(Vector3(v.world.anchors.tavern_door)), Vector3(0, 0, 1)]
		"smithy":
			return [v.world.smithy_pos, Vector3(-1, 0, 0)]
		"board":
			return [ValleyDeeds.NOTICE_BOARD_POS, Vector3(0, 0, 1)]
	for part: String in ["law"]:
		var pr: Object = ValleyLife.of(v).provider(part)
		if pr != null and pr.has_method(&"places"):
			var d: Variant = pr.call(&"places", v)
			if d is Dictionary and (d as Dictionary).get(n) is Vector3:
				var at2: Vector3 = (d as Dictionary)[n]
				return [at2, Vector3(-at2.x, 0, -at2.z).normalized()]
	return []


func _people(r: float) -> void:
	var at := v.player_actor.global_position
	for n: Node in root.find_children("*", "Node3D", true, false):
		var g := n as Node3D
		if (g is CrowdRig or g is RigActor or String(g.name).begins_with("Prop") or g.get_parent() == v) and g.is_visible_in_tree() and g.global_position.distance_to(at) < r:
			print("play_review: near %.1f m %s %s" % [g.global_position.distance_to(at), g.name, g.global_position.snappedf(0.1)])


## The hero's health and every spawned fighter's state, place, health and distance.
func _fight_line() -> String:
	var out := "hero %.0f at %s" % [v.player_actor.vitals.hp, v.player_actor.global_position.snappedf(0.1)]
	for f: Dictionary in v.combat_encounters.get(&"_fighters"):
		if f.has("side") and bool(f.get("alive", true)):
			out += " | %s %s hp %.0f d %.1f" % [String(f.id), String(f.get("state", "")), float(f.get("hp", -1.0)), (f.pos as Vector3).distance_to(v.player_actor.global_position)]
	return out


## The open card's buttons, whichever card it is.
func _choices() -> Array:
	var out: Array = []
	for n: Node in root.find_children("*", "Button", true, false):
		if n.has_meta(&"choice_id") and (n as Button).is_visible_in_tree():
			out.append(n)
	return out


## Title, words and choices of the open card, as the log keeps them.
func _card_line() -> String:
	var ids: PackedStringArray = []
	for b: Button in _choices():
		ids.append("%s%s=%s" % [String(b.get_meta(&"choice_id")), "(off)" if b.disabled else "", b.text.replace("\n", " ").left(70)])
	return " | ".join(ids)


## Puts a road encounter of `kind` ahead of the hero as the director would have (staging: which kind is ours).
func _stage(kind: String) -> void:
	var wi := ValleyLife.of(v).provider("wild") as WildEncounters
	var pos := v.player_actor.global_position
	var place := wi.place_info(v, pos)
	wi._track_direction(v.local_slot, place)
	var e := wi._make(v, kind, wi.read_world(v, place), place, {}, _n + 1, wi.now_min(v))
	if e.is_empty():
		print("play_review: stage %s: nothing to cast here now" % kind)
		return
	var f := Vector3(sin(v.player_actor.face_yaw), 0, cos(v.player_actor.face_yaw))
	e["pos"] = _gp(pos.x + f.x * 7.0, pos.z + f.z * 7.0, 0.0)
	wi._live[v.local_slot] = e
	wi._build_bodies(v, e)
	print("play_review: STAGED %s cast=%s" % [kind, str(e["cast"])])


## The world lives on until a town two days off or nearer is besieged, and the hero rides there by the atlas.
func _to_siege(max_days: int) -> void:
	var atlas := preload("res://ui/models/atlas_travel_model.gd")
	for d in max_days:
		for st: Dictionary in v.session.chronicle.call(&"get_settlements"):
			if not bool(st.get("besieged", false)):
				continue
			var plan: Dictionary = v.session.plan_settlement_travel(v.local_slot, int(st.id), "trot")
			if bool(plan.get("ok", false)) and int(plan.get("travel_days", 99)) <= 2:
				var trip: Dictionary = atlas.new(v.session, v.local_slot).travel(int(st.id), "trot")
				await _seconds(6.0)
				var vs := ValleySiege.of(v)
				if vs.is_besieged():
					print("play_review: at the siege of %s after %d days (%s); camp %s lines %s" % [v.session.settlement_name(int(st.id)), d, str(trip.get("message", "")), vs.camp_pos(), vs.lines_pos()])
					return
		for _h in 24:
			(v.living_clock as LivingClock).advance_minutes(60)
			(v.living_clock as LivingClock).flush_jobs()
		await _frames(1)
	print("play_review: no siege within %d days" % max_days)


## The same valley, lived as one of the realm's lords.
func _as_lord(old: LivingValley, tmp: String) -> LivingValley:
	var realm := 0
	for st: Dictionary in old.session.chronicle.call(&"get_settlements"):
		if int(st["id"]) == old.session.active_settlement_id:
			realm = int(st["owner"])
	var lord := 0
	for n: Dictionary in old.session.chronicle.call(&"get_notables", 0):
		if int(n["liege"]) == realm and String(n["role"]) in ["official", "noble"]:
			lord = int(n["id"])
			break
	await _launcher.call(&"start_world_from_config", {"scene": "valley", "seed": int(String(_a.seed)), "adopt_person": lord, "saves_root": tmp, "prefs_dir": tmp, "enable_autosave": false})
	await _seconds(8.0)
	var lv := _launcher.get("active_world") as LivingValley
	print("play_review: living as notable %d of realm %d" % [lord, realm])
	return lv


## In front of a resident whose key holds `part` ("any": the nearest).
func _to_person(part: String, dist: float) -> void:
	var best: Dictionary = {}
	for c: Dictionary in ValleyTalk.of(v)._candidates():
		if part == "any" or String(c.key).contains(part) or String(c.get("name", "")).to_lower().contains(part):
			var a: ValleyResidents.Agent = ValleyTalk.of(v)._residents().agent(String(c.key))
			if a != null and (best.is_empty() or a.pos.distance_to(v.player_actor.global_position) < (best["a"] as ValleyResidents.Agent).pos.distance_to(v.player_actor.global_position)):
				best = {"a": a, "key": c.key}
	if best.is_empty():
		print("play_review: nobody like %s" % part)
		return
	var g: ValleyResidents.Agent = best["a"]
	await _stand(g.pos + Vector3(sin(g.yaw), 0, cos(g.yaw)) * dist, g.pos)
	print("play_review: by %s (%s)" % [best["key"], g.pose_kind])


func _shot(n: String, talk := true) -> void:
	if not _dry:
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		img.save_jpg("%s/%s.jpg" % [_a.out, n], 0.9)
	_n += 1
	if talk:
		print("play_review: SHOT %s h=%.2f at=%s purse=%d prompt='%s' card=%s" % [n, v.atmosphere_rig.get_hour(),
			str(v.player_actor.global_position.snappedf(0.1)), _purse(), v.interact_prompt(), _card_line()])

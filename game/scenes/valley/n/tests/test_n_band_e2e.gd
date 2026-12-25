extends SceneTree
## Lane N review, part "band" (INBOX_Z 03:00 ET item 9 and "Seen by me in the pictures"; docs/cloud/n/reach/review_band.md).
## A player from New Journey (the real wizard, LifeJourney.begin) in the walked valley, with real input only: keys
## through Input.parse_input_event (E, Esc, F2, F3), the move key held with the camera turned toward where he goes,
## and the card's buttons pressed through their pressed signal (LifeJourney.press_card). The test reads state; the one
## thing it puts in the world is PLACES' wall (a solid in the way, as a wood is), taken away after.
##   PLACES  every place, nest and ground stands where the world cleared for it (the plan before the flora = the plan
##           on the ground); no tree or thicket within ValleySight.CLEAR_M of any; from the road at the end of its lane
##           its point is in view (rays over the ground and past every solid). Walking up to a place with a solid
##           between: not found at 14 m (the old rule found anything within 16 m, seen or not); a step aside where
##           it is in view: found, with its toast
##   PANEL   Sister Maren joins: the band's panel comes up in words ("One with you, following; in good heart."),
##           not the numbers line; it goes after a calm while; F3 and F2 (the band's order keys) bring it up with the
##           new order in words
##   WALK    walking the road with one follower she keeps behind and to the side (never in the line hero-camera)
##   MEET    with Vespera too: stood before Hilda with her prompt up, and with her card open, both followers stand off
##           the lines camera -> Hilda and hero -> Hilda (the camera's ray to Hilda passes no follower)
##   FIGHT   at the crag camp, enemies on the hero: no follower's "Speak with" is the prompt at any frame, E beside
##           Maren opens no card, and the panel is up for the fight
##   ERRORS  0 SCRIPT ERROR
## Planted faults each check catches are in the note. Exit code = failures.
## Run: godot --headless --path game --script res://scenes/valley/n/tests/test_n_band_e2e.gd

const LJ := preload("res://tests/life/life_journey.gd")


class ErrorTrap extends Logger:
	var lines: Array[String] = []
	var count := 0

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		count += 1
		if lines.size() < 20:
			lines.append("%s:%d %s %s %s" % [file.get_file(), line, function, code.left(160), rationale.left(160)])

	func _log_message(_message: String, _error: bool) -> void:
		pass


var _passed := 0
var _failed := 0
var j: Dictionary = {}
var v: LivingValley = null
var life: ValleyCompanionLife = null
var bv: ValleyBandView = null
var wb: ValleyWarBand = null
var slot := 0
var trap := ErrorTrap.new()
var how := {"keys": 0, "step": 0}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.add_logger(trap)
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])


# ------------------------------------------------------------------ eyes

func frames(n: int) -> void:
	for _i in n:
		await process_frame


func phys(n: int) -> void:
	for _i in n:
		await physics_frame


func secs(s: float) -> void:
	await phys(int(s * Engine.physics_ticks_per_second))


func hud_prompt() -> String:
	return v.hud.prompt_text() if v.hud != null else ""


func card_title() -> String:
	var card: Control = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	if card == null or not bool(card.call(&"is_open")):
		return ""
	return String((card.get(&"_spec") as Dictionary).get("title", ""))


func hero() -> Vector3:
	return v.player_actor.global_position


func cname(cid: String) -> String:
	return String((life.party(v).catalog.get(cid, {}) as Dictionary).get("name", cid))


func followers() -> Array:
	var out: Array = []
	for m: Dictionary in life.party(v).get_party(slot):
		var a := life._body_actor(v, slot, String(m["companion_id"]))
		if a != null and is_instance_valid(a):
			out.append(a)
	return out


func cam_pos() -> Vector3:
	var c := v.get_viewport().get_camera_3d()
	return c.global_position if c != null else hero() + Vector3(0, 2.5, 0)


## Flat distance from p to the segment a -> b (INF when p is not beside it: past either end).
static func seg_gap(p: Vector3, a: Vector3, b: Vector3) -> float:
	var pa := Vector2(p.x - a.x, p.z - a.z)
	var ab := Vector2(b.x - a.x, b.z - a.z)
	var t := pa.dot(ab) / maxf(ab.length_squared(), 0.0001)
	if t <= 0.0 or t >= 1.0:
		return INF
	return (pa - ab * t).length()


## Does the ray from `from` to `to` pass through a follower's body (a column 0.42 m round, ground to 1.8 m)?
static func ray_through(from: Vector3, to: Vector3, body: Vector3) -> bool:
	for i in range(1, 40):
		var q := from.lerp(to, float(i) / 40.0)
		if Vector2(q.x - body.x, q.z - body.z).length() < 0.42 and q.y > body.y - 0.1 and q.y < body.y + 1.8:
			return true
	return false


# ------------------------------------------------------------------ hands

func key(kc: Key, hold_frames := 1) -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.physical_keycode = kc
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await frames(hold_frames if pressed else 2)


func look_at(to: Vector3) -> void:
	var p := hero()
	var d := Vector2(to.x - p.x, to.z - p.z)
	if d.length() < 0.01:
		return
	if v.player_ctrl != null:
		v.player_ctrl.cam_yaw = atan2(-d.x, -d.y)
	LJ.face(v, to)


## Walks toward `to` with the move key held, the camera turned toward it each frame. `each` (optional) is called
## every physics frame (the walk's samples). Returns the distance left.
func walk_keys(to: Vector3, stop := 1.0, max_s := 40.0, each := Callable()) -> float:
	var start := Time.get_ticks_msec()
	Input.action_press(&"move_forward")
	var left := 999.0
	var best := INF
	var best_frame := 0
	var nframe := 0
	while true:
		var p := hero()
		left = Vector2(to.x - p.x, to.z - p.z).length()
		if left <= stop or Time.get_ticks_msec() - start > int(max_s * 1000.0) or v._is_any_modal_open():
			break
		look_at(to)
		await physics_frame
		nframe += 1
		if each.is_valid():
			each.call(nframe)
		if left < best - 0.3:
			best = left
			best_frame = nframe
		elif nframe - best_frame > 180:
			break
	Input.action_release(&"move_forward")
	await frames(2)
	look_at(to)
	return left


func go(to: Vector3, stop := 1.0) -> String:
	var left := await walk_keys(to, stop)
	var tries := 0
	while left > stop and tries < 4:
		var base := hero()
		var dir := Vector2(to.x - base.x, to.z - base.z).normalized().rotated(deg_to_rad(70.0 if tries % 2 == 0 else -70.0)) * 3.0
		await walk_keys(base + Vector3(dir.x, 0, dir.y), 0.5, 2.0)
		left = await walk_keys(to, stop, 10.0)
		tries += 1
	if left <= stop + 0.05:
		how["keys"] += 1
		return "keys"
	await LJ.walk_to(self, v, to, stop)
	look_at(to)
	await frames(2)
	how["step"] += 1
	print("    STEP: keys stuck %.1f m short of (%.0f, %.0f); LifeJourney stepping carried the rest" % [left, to.x, to.z])
	return "keys+step"


func press_card(id: String) -> bool:
	var ok := LJ.press_card(v, id)
	await frames(4)
	return ok


func close_all() -> void:
	for _i in 4:
		if not v._is_any_modal_open() and card_title() == "":
			return
		await key(KEY_ESCAPE)
		await frames(2)
	if v.pause_menu != null and v.pause_menu.visible:
		await key(KEY_ESCAPE)


# ------------------------------------------------------------------ the run

func _run() -> void:
	print("== lane N review (band): followers aside, the band in words, no follower's E in a fight, places found in view ==")
	j = await LJ.begin(self, "n_band")
	v = j.get("v")
	_ok("BOOT", "New Journey through the wizard reaches the walked valley", bool(j.get("ok", false)) and v != null, String(j.get("error", "")))
	if v == null or not bool(j.get("ok", false)):
		quit(1)
		return
	v.enable_autosave = false
	slot = v.local_slot
	life = ValleyLife.of(v).provider("companions") as ValleyCompanionLife
	bv = ValleyBandView.find(v)
	wb = ValleyWarBand.of(v)
	_ok("BOOT", "the band's view stands under the valley", bv != null and life != null)
	if life == null:
		await _end()
		return
	if bv == null:
		bv = ValleyBandView.new()          # a tree without it: the checks below fail on their own, not here
		bv.name = "Unbound"
	await frames(60)
	await _gate_places()
	if OS.get_environment("BAND_ONLY") != "places":     # a developer's switch: the places alone
		await _gate_panel()
		await _gate_walk()
		await _gate_meet()
		await _gate_fight()
	_ok("ERRORS", "0 SCRIPT ERROR in the run", trap.count == 0, str(trap.lines))
	print("  reached by keys %d times, by stepping %d" % [how["keys"], how["step"]])
	await _end()


func _end() -> void:
	if bv != null and is_instance_valid(bv) and not bv.is_inside_tree():
		bv.free()
	await LJ.finish(self, j)
	print("== %d passed, %d failed ==" % [_passed, _failed])
	quit(_failed)


# ------------------------------------------------------------------ PLACES

func _space() -> PhysicsDirectSpaceState3D:
	return v.player_actor.get_world_3d().direct_space_state


func _ground_fn() -> Callable:
	return Callable(v.world, &"ground_y_at")


## Flora (trees, thickets, rocks: the overworld's Flora_* bodies) whose shapes reach within `r` of `at`.
## Why a place is hidden from `eye` (tests' words): per ray, "ground" or the solid hit and where.
func _why_hidden(eye: Vector3, at: Vector3) -> String:
	var out: Array = []
	for t: Vector3 in ValleySight.targets(eye, at):
		if not ValleySight.over_ground(eye, t, _ground_fn()):
			out.append("ground")
			continue
		var h := ValleySight.blocker(_space(), eye, t, at, [])
		if not h.is_empty():
			var c: Object = h.get("collider")
			out.append("%s@(%.0f,%.1f,%.0f)" % [String((c as Node).name) if c is Node else "?", (h["position"] as Vector3).x, (h["position"] as Vector3).y, (h["position"] as Vector3).z])
	return ",".join(PackedStringArray(out))


## The nearest flora shape's distance from `at` (flat; its shape's centre), for the words.
func _flora_nearest(at: Vector3, r: float) -> String:
	var cyl := CylinderShape3D.new()
	cyl.radius = r
	cyl.height = 14.0
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cyl
	q.transform = Transform3D(Basis(), Vector3(at.x, at.y + 5.0, at.z))
	q.collision_mask = 1
	var best := INF
	var sz := Vector3.ZERO
	for h: Dictionary in _space().intersect_shape(q, 256):
		var c: Object = h.get("collider")
		if c is StaticBody3D and String((c as Node).name).begins_with("Flora_"):
			var b := c as StaticBody3D
			var own := b.shape_find_owner(int(h["shape"]))
			var xf := b.global_transform * b.shape_owner_get_transform(own)
			var d := Vector2(xf.origin.x - at.x, xf.origin.z - at.z).length()
			if d < best:
				best = d
				var bs := b.shape_owner_get_shape(own, 0) as BoxShape3D
				sz = bs.size if bs != null else Vector3.ZERO
	return "%.1f m (box %s)" % [best, str(sz)]


func _flora_near(at: Vector3, r: float) -> int:
	var cyl := CylinderShape3D.new()
	cyl.radius = r
	cyl.height = 14.0
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cyl
	q.transform = Transform3D(Basis(), Vector3(at.x, at.y + 5.0, at.z))
	q.collision_mask = 1
	var n := 0
	for h: Dictionary in _space().intersect_shape(q, 256):
		var c: Object = h.get("collider")
		if c is Node and String((c as Node).name).begins_with("Flora_"):
			n += 1
	return n


func _gate_places() -> void:
	var pl := ValleyLife.of(v).provider("places") as ValleyPlaces
	pl.ensure_plan(v)
	var spots: Array = v.world.place_clearings
	var tc := Time.get_ticks_usec()
	ValleySight.clearings(v.world.landscape, v.session)
	print("    MEASURE clearings_ms %.1f (worked out once at the world's build)" % ((Time.get_ticks_usec() - tc) / 1000.0))
	var by_id := {}
	for s: Dictionary in spots:
		by_id[String(s["id"])] = s
	var all: Array = pl.plan_list + pl.nest_list
	var off: Array = []
	# With the open country on, its dens and grounds are kept clear by the country's woods themselves (NaturePlaces.hold), not
	# by the basin's clearings: such a spot must lie in a circle nothing is sown in.
	var region: Object = v.world.get(&"region") as Object
	var woods: Object = region.get(&"places") as Object if region != null else null
	var held: Array[Vector3] = woods.call(&"held") if woods != null and woods.has_method(&"held") else ([] as Array[Vector3])
	var kept := func(at: Vector3) -> bool: return held.any(func(c: Vector3) -> bool: return Vector2(c.x - at.x, c.y - at.z).length() <= c.z)
	_ok("PLACES", "planted: a spot nobody kept is not taken for a clear one", not kept.call(Vector3(1.0e6, 0.0, 1.0e6)), "")
	for p: Dictionary in all:
		if String(p.get("poi", "")).begins_with("site:"):       # the farmstead stands on its own built ground
			continue
		if String(p["id"]).begins_with("country_") or String(p["id"]).begins_with("wc:"):
			if not kept.call(p["pos"]):
				off.append(String(p["id"]))
			continue
		var s: Dictionary = by_id.get(String(p["id"]), {})
		if s.is_empty() or Vector2((s["pos"] as Vector3).x - (p["pos"] as Vector3).x, (s["pos"] as Vector3).z - (p["pos"] as Vector3).z).length() > 0.5:
			off.append(String(p["id"]))
	_ok("PLACES", "every place, nest and ground stands where the world cleared for it (%d)" % all.size(), all.size() >= 6 and off.is_empty(), "not cleared: %s" % str(off))
	var crowded: Array = []
	var unseen: Array = []
	var paths: Array = []
	var unpathed: Array = []
	var lanes := 0
	var seen_n := 0
	for s: Dictionary in spots:
		var at: Vector3 = s["pos"]
		at.y = float(v.world.ground_y_at(at.x, at.z))
		var n := _flora_near(at, ValleySight.CLEAR_M)
		if n > 0:
			crowded.append("%s(%d, nearest %s)" % [String(s["id"]), n, _flora_nearest(at, ValleySight.CLEAR_M)])
		var road: Vector2 = s["road"]
		if not road.is_finite():
			continue
		lanes += 1
		if bool(s.get("seen", false)):
			seen_n += 1
			var eye := Vector3(road.x, float(v.world.ground_y_at(road.x, road.y)) + ValleySight.EYE_H, road.y)
			if not ValleySight.sees(_space(), eye, at, _ground_fn()):
				unseen.append("%s from (%.0f, %.0f): %s" % [String(s["id"]), road.x, road.y, _why_hidden(eye, at)])
		else:
			# The ground hides it from every road near: its way is a path, clear of trees and thickets all along.
			var a2 := Vector2(at.x, at.z)
			var steps := maxi(1, int(road.distance_to(a2) / 3.0))
			var blocked := 0
			for i in steps + 1:
				var q := road.lerp(a2, float(i) / float(steps))
				blocked += _flora_near(Vector3(q.x, float(v.world.ground_y_at(q.x, q.y)), q.y), ValleySight.LANE_HALF_M)
			paths.append("%s %.0f m" % [String(s["id"]), road.distance_to(a2)])
			if blocked > 0:
				unpathed.append("%s (%d)" % [String(s["id"]), blocked])
	print("    ways: %d, %d seen from the road, paths only: %s" % [lanes, seen_n, str(paths)])
	_ok("PLACES", "no tree or thicket within %.0f m of any place, nest or ground" % ValleySight.CLEAR_M, crowded.is_empty(), "crowded: %s" % str(crowded))
	_ok("PLACES", "from the road at the end of its way, each place the ground lets be seen is in view (%d of %d ways)" % [seen_n, lanes],
		seen_n >= 6 and unseen.is_empty(), "hidden: %s" % str(unseen))
	_ok("PLACES", "where the ground hides it from every road, its way is a path clear of trees (%d)" % paths.size(), unpathed.is_empty(), str(unpathed))
	await _hidden_place(pl)


## A place to walk up to: not found yet, with a stand S at 14 m on the town side that sees it with nothing put in the
## way, and a step aside S2 from S that sees it past the wall we put up. [place, S, S2, dir] or [].
func _pick_hidden(pl: ValleyPlaces) -> Array:
	var me := hero()
	var best: Array = []
	var bd := INF
	for p: Dictionary in pl.plan_list:
		if bool(p.get("anchor", false)) or pl.is_discovered(v, String(p["id"])):
			continue
		var at: Vector3 = p["pos"]
		at.y = float(v.world.ground_y_at(at.x, at.z))
		var dir := Vector3(me.x - at.x, 0.0, me.z - at.z).normalized()
		var side := Vector3(dir.z, 0.0, -dir.x)
		var s := at + dir * 14.0
		for sg: float in [1.0, -1.0]:
			var s2 := at + (dir * 14.0 + side * sg * 12.0).normalized() * 15.0     # inside the 16 m a place is seen from
			var e1 := Vector3(s.x, float(v.world.ground_y_at(s.x, s.z)) + ValleySight.EYE_H, s.z)
			var e2 := Vector3(s2.x, float(v.world.ground_y_at(s2.x, s2.z)) + ValleySight.EYE_H, s2.z)
			if not ValleySight.sees(_space(), e1, at, _ground_fn()) or not ValleySight.sees(_space(), e2, at, _ground_fn()):
				continue
			var d := Vector2(me.x - s.x, me.z - s.z).length()
			if d < bd:
				bd = d
				best = [p, s, s2, dir]
	return best


func _hidden_place(pl: ValleyPlaces) -> void:
	var pick := _pick_hidden(pl)
	_ok("PLACES", "a place not yet found with ground round it to walk up to", not pick.is_empty())
	if pick.is_empty():
		return
	var p: Dictionary = pick[0]
	var id := String(p["id"])
	var at: Vector3 = p["pos"]
	at.y = float(v.world.ground_y_at(at.x, at.z))
	var dir: Vector3 = pick[3]
	# The wall: a ring of solid panels 6 m round the place (as a wood stands round it), open only toward the step
	# aside: from the town side and the stand it is hidden; from the step aside it is in view through the gap.
	var wall := StaticBody3D.new()
	wall.name = "BandTestWall"
	wall.collision_layer = 1
	v.world.add_child(wall)
	var s2: Vector3 = pick[2]
	var gap := atan2(s2.x - at.x, s2.z - at.z)
	var base := atan2(dir.x, dir.z)
	var gap_k := posmod(roundi(wrapf(gap - base, 0.0, TAU) / (TAU / 8.0)), 8)
	for k in 8:
		if k == gap_k:
			continue
		var ang := base + float(k) * TAU / 8.0
		var rad := Vector3(sin(ang), 0.0, cos(ang))
		var pc := at + rad * 6.0
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(5.4, 7.0, 0.6)
		cs.shape = bx
		wall.add_child(cs)
		cs.global_transform = Transform3D(Basis(Vector3.UP, ang), Vector3(pc.x, float(v.world.ground_y_at(pc.x, pc.z)) + 2.5, pc.z))
	await phys(2)
	print("    place %s at (%.0f, %.0f); stand (%.0f, %.0f), aside (%.0f, %.0f)" % [id, at.x, at.z, (pick[1] as Vector3).x, (pick[1] as Vector3).z, (pick[2] as Vector3).x, (pick[2] as Vector3).z])
	var via := await go(pick[1], 0.8)
	await secs(1.2)
	var d := Vector2(hero().x - at.x, hero().z - at.z).length()
	_ok("PLACES", "walking up (%s) behind a solid, %.1f m from it: not found (the old rule: found within 16 m)" % [via, d],
		not pl.is_discovered(v, id) and d <= 16.0, "found=%s" % str(pl.is_discovered(v, id)))
	var t0 := pl.toast_log.size()
	var via2 := await go(pick[2], 0.8)
	look_at(at)                         # he looks where the gap is (a place is found only in front of the eyes)
	await secs(1.2)
	var d2 := Vector2(hero().x - at.x, hero().z - at.z).length()
	_ok("PLACES", "a step aside (%s) where it is in view, %.1f m off: found, with its toast" % [via2, d2],
		pl.is_discovered(v, id) and pl.toast_log.size() > t0, "toasts %s" % str(pl.toast_log.slice(t0)))
	wall.queue_free()
	await phys(2)


# ------------------------------------------------------------------ PANEL

## Walks up to `cid` where they wait and presses E; true when the card is open.
func _to_candidate(cid: String) -> bool:
	var a := life.candidate_body(cid)
	if a == null:
		return false
	for _try in 3:
		a = life.candidate_body(cid)
		await go(a.global_position, 1.3)
		look_at(a.global_position)
		await phys(3)
		if String(v.interact_target().get("id", "")) == "comp:ask:" + cid:
			break
	if String(v.interact_target().get("id", "")) != "comp:ask:" + cid:
		print("    (E would use %s, HUD '%s')" % [str(v.interact_target().get("id", "nothing")), hud_prompt()])
		return false
	await key(KEY_E)
	await frames(4)
	return card_title() != ""


func _join(cid: String) -> bool:
	if not await _to_candidate(cid):
		return false
	var ok := await press_card("join")
	await close_all()
	return ok and not wb.band().member(slot, cid).is_empty()


func _gate_panel() -> void:
	var t0 := bv.show_log.size()
	var joined := await _join("comp_maren")
	await frames(10)
	var after: Array = bv.show_log.slice(t0)
	var txt := String((after[-1] as Dictionary).get("text", "")) if not after.is_empty() else ""
	_ok("PANEL", "Sister Maren joins by E and her card", joined, cname("comp_maren"))
	_ok("PANEL", "the band's panel comes up in words: '%s'" % txt.replace("\n", " / "),
		bv.shown and txt.begins_with("One with you, following; in good heart."), "log %s" % str(after))
	# The numbers label is drawn only with a window; what decides it is the war band's debug switch.
	var numbers_on: bool = (wb._hud_label != null and wb._hud_label.visible) or wb.get(&"debug_numbers") != false
	_ok("PANEL", "the numbers line ('War band 1/6 FOLLOW Morale ...') is not for the screen (a debug switch, off)", not numbers_on and not txt.contains("Morale") and not txt.contains("/"),
		"numbers '%s'" % wb.last_hud_text.replace("\n", " | "))
	await secs(float(ValleyBandView.sec().get("show_s", 6.0)) + 1.0)
	_ok("PANEL", "after a calm while it goes", not bv.shown, "shown=%s" % str(bv.shown))
	var t1 := bv.show_log.size()
	await key(KEY_F3)
	await frames(6)
	var k1: Array = bv.show_log.slice(t1)
	_ok("PANEL", "F3 (the band's hold key) brings it up: '%s'" % bv.panel_text.replace("\n", " / "),
		bv.shown and bv.panel_text.contains("holding where you left them") and not k1.is_empty() and String((k1[0] as Dictionary)["why"]) == "key", str(k1))
	await key(KEY_F2)
	await frames(6)
	_ok("PANEL", "F2 (follow): '%s'" % bv.panel_text.replace("\n", " / "), bv.shown and bv.panel_text.contains("following"))


# ------------------------------------------------------------------ WALK

func _gate_walk() -> void:
	var fl := followers()
	_ok("WALK", "Maren's body follows", fl.size() == 1)
	if fl.is_empty():
		return
	var maren: Node3D = fl[0]
	# A walk across town: to the farthest of the companions who wait there (within 90 m).
	var start := hero()
	var to := start + Vector3(0, 0, 30)
	var far := 0.0
	for cid: String in ["comp_vespera", "comp_hilda", "comp_bram", "comp_alden"]:
		var cb := life.candidate_body(cid)
		if cb == null:
			continue
		var dd := Vector2(cb.global_position.x - start.x, cb.global_position.z - start.z).length()
		if dd > far and dd < 90.0:
			far = dd
			to = cb.global_position
	var samples := [0, 0, 0]     # [taken, beside and behind, on the camera's line]
	var bad: Array = []
	var each := func(n: int) -> void:
		if n < 150 or n % 10 != 0 or v.player_actor.velocity.length() < 1.0:
			return                                  # walking only: a hero stopped short is MEET's matter
		var h := hero()
		var fwd := Vector3(sin(v.player_actor.rotation.y), 0.0, cos(v.player_actor.rotation.y))
		var right := Vector3(fwd.z, 0.0, -fwd.x)
		var rel := maren.global_position - h
		samples[0] += 1
		var along := rel.dot(fwd)
		var lat := absf(rel.dot(right))
		if along < 0.3 and lat >= 1.0:
			samples[1] += 1
		elif bad.size() < 6:
			var b := wb.band()
			var lead := v.player_actor
			var sp: Array = wb._spots(b, slot, b.order_of(slot), b.living(slot).size(), lead.global_position, lead.rotation.y)
			var srel: Vector3 = (sp[0][0] as Vector3) - h
			bad.append("f%d along %.1f lat %.1f (spot along %.1f lat %.1f, focus %s, speed %.1f)" % [n, along, lat, srel.dot(fwd), srel.dot(right),
				str(bv.focus_active), v.player_actor.velocity.length()])
		if ray_through(cam_pos(), h + Vector3(0, 1.3, 0), maren.global_position):
			samples[2] += 1
	await walk_keys(to, 6.0, 30.0, each)
	print("    walk %.0f m: %d samples, %d behind-and-aside, %d on the camera's line; %s" % [Vector2(hero().x - start.x, hero().z - start.z).length(), samples[0], samples[1], samples[2], str(bad)])
	_ok("WALK", "walking the road she keeps behind and to the side (1 m or more off the hero's line, 80% of the walk)",
		samples[0] >= 10 and float(samples[1]) >= 0.8 * float(samples[0]), "%d of %d %s" % [samples[1], samples[0], str(bad)])
	_ok("WALK", "she is never on the camera's line to the hero", samples[0] >= 10 and samples[2] == 0, "%d of %d" % [samples[2], samples[0]])


# ------------------------------------------------------------------ MEET

func _aside_ok(person: Vector3, what: String) -> void:
	var cam := cam_pos()
	var h := hero()
	var worst := INF
	var through: Array = []
	var chest := person + Vector3(0, 1.3, 0)
	for a: Node3D in followers():
		var fp := a.global_position
		worst = minf(worst, minf(seg_gap(fp, cam, person), seg_gap(fp, h, person)))
		if ray_through(cam, chest, fp):
			through.append(String(a.name))
	_ok("MEET", "%s: both followers stand off the lines camera -> Hilda and hero -> Hilda (1 m or more)" % what,
		followers().size() == 2 and (worst >= 1.0), "nearest %.2f m, focus %s active=%s" % [worst, str(bv.focus.round()), str(bv.focus_active)])
	_ok("MEET", "%s: the camera's ray to Hilda passes no follower" % what, through.is_empty(), str(through))


func _gate_meet() -> void:
	# Vespera: hear her out, answer, then join (her terms are the right answer).
	var heard := await _to_candidate("comp_vespera")
	if heard:
		await press_card("hear")
		await press_card("answer:share")
		await close_all()
	var joined := await _join("comp_vespera")
	_ok("MEET", "Vespera joins after her question", joined, cname("comp_vespera"))
	var hilda := life.candidate_body("comp_hilda")
	if hilda == null:
		_ok("MEET", "Hilda waits in town", false)
		return
	var hp := hilda.global_position
	await go(hp, 1.4)
	look_at(hp)
	await secs(3.5)
	var pr := hud_prompt()
	_ok("MEET", "before Hilda her prompt is up: '%s'" % pr, pr.contains("Hilda"))
	await _aside_ok(hp, "her prompt up")
	await key(KEY_E)
	await frames(4)
	_ok("MEET", "E opens her card: '%s'" % card_title(), card_title() != "")
	await secs(3.0)
	await _aside_ok(hp, "her card open")
	await close_all()


# ------------------------------------------------------------------ FIGHT

func _gate_fight() -> void:
	var camp: Dictionary = (v.world.landscape.combat_anchors as Dictionary).get("watchtower_bandit_camp", {})
	var cc: Vector3 = camp.get("center", Vector3(-42, 0, 172))
	var engaged := [false]
	var watch := func(_n: int) -> void:
		if not engaged[0] and ValleyBandView.foes_engaged(v, slot):
			engaged[0] = true
	# Walk at the camp until its men come at the hero.
	var leg := 0
	while not engaged[0] and leg < 4:
		await walk_keys(cc, 3.0, 40.0, watch)
		if not engaged[0]:
			await LJ.walk_to(self, v, cc, 6.0)
			await phys(30)
			engaged[0] = ValleyBandView.foes_engaged(v, slot)
		leg += 1
	_ok("FIGHT", "at the crag camp its men come at the hero", engaged[0], "hero at (%.0f, %.0f)" % [hero().x, hero().z])
	if not engaged[0]:
		return
	var names := [cname("comp_maren"), cname("comp_vespera")]
	var said: Array = []
	var frames_n := [0]
	var on_for := [0]
	var listen := func(_n: int) -> void:
		# The rule E acts by (LivingValley.interact_prompt) every frame of the fight; the HUD's words once the fight
		# has been on 10 frames (its own refresh).
		on_for[0] = on_for[0] + 1 if ValleyBandView.foes_engaged(v, slot) else 0
		if on_for[0] == 0:
			return
		frames_n[0] += 1
		var prs: Array = [v.interact_prompt()]
		if on_for[0] >= 10:
			prs.append(hud_prompt())
		for pr: String in prs:
			for nm: String in names:
				if pr.contains(nm) and not said.has(pr):
					said.append(pr)
	var maren := life._body_actor(v, slot, "comp_maren")
	var fight_seen := false
	var pressed := []           # [distance, card title] for each E pressed beside Maren while the fight was on
	for _leg in 16:
		if maren == null or v.player_actor.is_down() or not pressed.is_empty() and frames_n[0] > 60:
			break
		if not ValleyBandView.foes_engaged(v, slot):
			await walk_keys(cc, 3.0, 3.0, listen)     # they lost him on the way to her: back among them
			continue
		await walk_keys(maren.global_position, 1.2, 3.0 if _leg < 4 else 1.0, listen)
		if _leg >= 1 and Vector2(maren.global_position.x - hero().x, maren.global_position.z - hero().z).length() > 2.0:
			await LJ.walk_to(self, v, maren.global_position, 1.2)     # she fights about: stepped the last of the way
		fight_seen = fight_seen or (bv.shown and bv.panel_text != "")
		var dm := Vector2(maren.global_position.x - hero().x, maren.global_position.z - hero().z).length()
		if dm <= 2.0 and ValleyBandView.foes_engaged(v, slot) and pressed.is_empty():
			look_at(maren.global_position)
			await key(KEY_E)
			await frames(4)
			pressed.append([dm, card_title(), ValleyBandView.foes_engaged(v, slot)])
			await close_all()
		for _f in 20:
			await physics_frame
			listen.call(0)
	_ok("FIGHT", "no follower's 'Speak with' is the prompt in %d frames of the fight" % frames_n[0], frames_n[0] > 30 and said.is_empty(), str(said))
	var c1 := String(pressed[0][1]) if not pressed.is_empty() else ""
	_ok("FIGHT", "E beside Maren in the fight opens no follower's card", not pressed.is_empty() and not names.any(func(nm: String) -> bool: return c1.contains(nm)),
		"pressed %s" % str(pressed))
	_ok("FIGHT", "the band's panel is up for the fight: '%s'" % bv.panel_text.replace("\n", " / "), fight_seen)
	await close_all()

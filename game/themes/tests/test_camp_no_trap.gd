extends SceneTree
## Nobody is caught in the second theme's camp: a player walks at everything that stands there and walks off again. (A turf house had a
## doorway he could push into and not leave: no key moved him.)
##   T1  at every building of the theme and every place of the camp, from eight sides: W till he stands, then away by S, A or D
##   T3  the straight way from the great fire to the bone lodge leads past the turf house: he gets there
##   T2  planted: shut in between four walls no key moves him, and the check says so
## STAGED: he is set down before each side, and the others stand still; the walking is by the move keys.
##   godot --headless --fixed-fps 60 --path game --script res://themes/tests/test_camp_no_trap.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const Drive := preload("res://themes/tests/camp_drive.gd")
const SIDES := 8
const FREE_M := 0.6

var u: Object
var d: Drive


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _phys(n: int) -> void:
	for _i in n:
		await physics_frame


func _press(k: Key, n: int) -> float:
	var a := d.at()
	d._ev(k, true)
	await _phys(n)
	d._ev(k, false)
	await _phys(2)
	return Vector2(d.at().x - a.x, d.at().z - a.z).length()


## From `from` straight at `to`, then away. "" when he got away, else where he is caught.
func _try(from: Vector3, to: Vector3) -> String:
	d.v.world.teleport_player(d.v.player_actor, from)
	d.v.player_actor.velocity = Vector3.ZERO
	if d.v.player_actor.test_move(d.v.player_actor.global_transform, Vector3.UP * 0.05):
		return ""                          # another building stands there: nobody comes from that side
	d.v.player_ctrl.cam_yaw = atan2(-(to.x - from.x), -(to.z - from.z))
	await _phys(4)
	await _press(KEY_W, 75)
	for k: Key in [KEY_S, KEY_A, KEY_D, KEY_W]:
		if await _press(k, 24) >= FREE_M:
			return ""
	return str(d.at().snapped(Vector3.ONE * 0.01))


func _go() -> void:
	u = U.new("camp_no_trap")
	d = Drive.new(self)
	var r := await d.new_journey("prehistoric", "camptrap", "9")
	u.check(bool(r.ok), "into the camp by keys", r)
	if not bool(r.ok):
		quit(u.finish())
		return
	for n: Node in [d.v.ai_director, d.v.combat_encounters, d.v.hud, d.v.hud_orchestrator]:      # nobody else is wanted here, and the clock runs faster
		if n != null:
			n.process_mode = Node.PROCESS_MODE_DISABLED
	var at := {}
	for s: Dictionary in d.v.world.landscape.site_plan.sites:
		if ThemeTown.is_theme_type(String(s["type"])):
			at[String(s["id"])] = s["pos"]
	for s: Dictionary in (d.v.get_node(ThemeSites.NODE_NAME) as ThemeSites).sites:
		if bool(s.get("on", true)) and not (s.get("spec", {}) as Dictionary).has("stands_at"):
			at[String(s["id"])] = Vector2((s["pos"] as Vector3).x, (s["pos"] as Vector3).z)
	for x: String in OS.get_cmdline_user_args():      # only=<site>
		if x.begins_with("only="):
			at = {x.get_slice("=", 1): at.get(x.get_slice("=", 1), Vector2.ZERO)}
	var caught := {}
	for id: String in at:
		var c: Vector2 = at[id]
		for i in SIDES:
			var p := c + Vector2.from_angle(TAU * i / SIDES) * 4.5
			if d.v.world.ground_y_at(p.x, p.y) < ValleyLandscapeBuilder.WATER_LEVEL + 0.2:
				continue
			var got := await _try(Vector3(p.x, d.v.world.ground_y_at(p.x, p.y) + 0.1, p.y), Vector3(c.x, 0.0, c.y))
			if got != "":
				print("    . caught: %s side %d at %s" % [id, i, got])
				caught["%s from side %d" % [id, i]] = got
	u.check((at.size() > 25 or at.size() == 1) and caught.is_empty(), "T1: he walks at %d things from every side, and off again" % at.size(), caught)
	# T3
	for from: Vector3 in [Vector3(-0.2, 0.0, 6.0), Vector3(4.0, 0.0, 5.0)]:
		d.v.world.teleport_player(d.v.player_actor, Vector3(from.x, d.v.world.ground_y_at(from.x, from.z) + 0.1, from.z))
		await _phys(4)
		var left := await d.walk(d.spot("bone_lodge"), 1.6, 40.0)
		u.check(left < 3.0, "T3: from the great fire straight to Nira, through whatever stands in the way: %.1f m short" % left, d.at())
	# T2
	var open := Vector3(8.0, d.v.world.ground_y_at(8.0, 16.0) + 0.1, 16.0)
	var pen := StaticBody3D.new()
	root.add_child(pen)
	for i in 4:
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(1.6, 3.0, 0.2)
		cs.shape = b
		cs.transform = Transform3D(Basis(Vector3.UP, PI * 0.5 * i), open + Vector3(0, 1.0, 0) + Basis(Vector3.UP, PI * 0.5 * i) * Vector3(0, 0, 0.6))
		pen.add_child(cs)
	u.check(await _try(open, open + Vector3(0, 0, 1)) != "", "T2: planted: between four walls he is caught, and it is seen")
	quit(u.finish())

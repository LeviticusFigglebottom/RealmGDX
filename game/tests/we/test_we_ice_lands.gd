extends SceneTree
## Cloud WE: one rule and one voice for all ice (docs/cloud/we/roads.md, "All the ice there is"), from New Journey in a frozen world with the
## country on. W held for every step onto it; he is set down on the bank before each, and that is written.
##   IL1  the slab on the home river's slack: it bears him dry, says so in the pond's own words, is glass under foot; the weather lays no
##        second floor over it
##   IL2  the thin shelf by the open channel: it carries him while it cracks, says so, and goes: cold water, the pond's own end; he
##        comes out by his own strokes
##   IL3  out in the country, where shore ice is drawn: the same words, the same step, the same end
##   IL4  (planted) one ice that does not know the other: he goes through what is drawn without a word
## godot --headless --path game --script res://tests/we/test_we_ice_lands.gd

const LJ := preload("res://tests/life/life_journey.gd")
const ZJ := preload("res://tests/z/z_journey.gd")
const QP := preload("res://tests/qa/qa_play_lib.gd")

var checks := 0
var fails := 0
var v: LivingValley = null
var ice: ValleyWeIce = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(detail).left(400)])


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var p := QP.new(self, "we_ice_lands")
	p.j = await ZJ.begin(self, "we_ice_lands", "old_empire", 7, "market_craft", {"world.climate": "frozen", "travel.encounter_rate": 0.0})
	p.v = p.j.get("v")
	v = p.v
	var ok := bool(p.j.get("ok", false)) and v != null
	if ok:
		await p.frames(90)
	if not ok or v.world.region == null:
		_gate("IL0", false, "New Journey boots in a frozen world with the country on")
		quit(1)
		return
	ice = ValleyWeIce.of(v)
	var ow := v.world.overworld
	print("     home wears %s, slabs %d" % [ow.home_look().worn if ow.home_look() != null else "-", int(ow.stats.get("ice_boxes", 0))])
	var b := ValleyLandscapeBuilder.WORLD_BOUNDS
	var sound := _way(b, "sound", "")
	_gate("IL1", not sound.is_empty(), "a bank with bearing ice before it at home", sound)
	if not sound.is_empty():
		await _walk_on(sound, 1.6)
		var a := v.player_actor
		_gate("IL1", not a.in_water and ice.last_word == ValleyRoadTravel.word("ice_holds") and ice.carries(a.global_position)
			and v._resolve_valley_surface(a, a.global_position) == VoxelPalette.Surface.GLASS, "it bears him dry and says so", "%s, '%s'" % [a.global_position, ice.last_word])
		_gate("IL1", not ice.is_whole(), "and no second floor lies on the pond")
	await _thin("IL2", _way(b, "thin", "sound"))
	var r := v.world.region.design.playable().grow(-60.0)
	await _thin("IL3", _way(r, "thin", "sound", true))
	var again := _way(b, "thin", "sound")
	if not again.is_empty():
		ice.lands_ice = false
		ice.last_word = ""
		await _walk_on(again, 3.0)
		_gate("IL4", ice.last_word == "" and ice.breaks == 0 or ice.last_word != ValleyRoadTravel.word("ice_thin"), "(planted) an ice that is nobody's: through it without a word", ice.last_word)
		ice.lands_ice = true
	_gate("IL5", p.trap.count == 0, "no SCRIPT ERROR", str(p.trap.lines.slice(0, 3)))
	print("WE ICE LANDS: %d/%d passed" % [checks - fails, checks])
	await p.finish()
	quit(1 if fails > 0 else 0)


## A dry place, and the way from it onto ice of `kind`: {from, dir}; none of `not_first` on the first three metres. Looked for along the
## river's courses, at home on Belorgard's half-metre lattice, out in the country round the design's river.
func _way(area: Rect2, kind: String, not_first: String, country := false) -> Dictionary:
	var w := v.world
	var spots: Array[Vector2] = []
	if country:
		var d := w.region.design
		for i in range(4, d._rx.size() - 4, 3):
			var q := Vector2(d._rx[i], d._rz[i])
			if area.has_point(q) and not ValleyLandscapeBuilder.WORLD_BOUNDS.grow(8.0).has_point(q):
				spots.append(q)
	else:
		for x in range(int(area.position.x) + 10, int(area.end.x) - 10, 6):
			for z in range(int(area.position.y) + 30, int(area.end.y) - 10, 6):
				if ice.kind_at(Vector3(x, 0, z)) != "":
					spots.append(Vector2(x, z))
	for q in spots:
		for k in 16:
			var dir := Vector2.from_angle(TAU * float(k) / 16.0)
			for far in range(2, 26):
				var on := q + dir * float(far) * 0.5
				var off := on + dir * 1.5
				if ice.kind_at(Vector3(on.x, 0, on.y)) != kind:
					continue
				var y := w.ground_y_at(off.x, off.y)
				var top := ice._top_at(Vector3(on.x, 0, on.y))
				if ice.kind_at(Vector3(off.x, 0, off.y)) != "" or v.world.overworld.on_ice(Vector3(off.x, v.world.water_level, off.y)) or is_finite(w.query_water_y(Vector3(off.x, y, off.y))) or y < top - 0.1 or y > top + (0.4 if kind == "thin" else 0.8):
					continue
				if not w.is_walkable(Vector3(off.x, y, off.y)) or _barred(Vector3(off.x, y, off.y), Vector3(on.x - dir.x, top, on.y - dir.y)):
					continue
				var deep := on - dir * 1.0                     # and water worth falling into a stride on
				if kind == "thin" and (ice.kind_at(Vector3(deep.x, 0, deep.y)) != "thin" or top - w.ground_y_at(deep.x, deep.y) < 0.5 or top - w.ground_y_at(on.x, on.y) < 0.3):
					continue
				if kind == "sound" and [2.0, 3.0, 4.0].any(func(m: float) -> bool: return ice.kind_at(Vector3(on.x - dir.x * m, 0, on.y - dir.y * m)) != "sound"):
					continue
				return {"from": Vector3(off.x, y, off.y), "dir": Vector3(-dir.x, 0, -dir.y)}
	return {}


## Does anything stand between the two, a hand over the ground (a trunk, a boulder, reeds)?
func _barred(from: Vector3, to: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from + Vector3(0, 0.9, 0), to + Vector3(0, 0.9, 0), 1)
	return not v.world.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _walk_on(way: Dictionary, secs: float, stop := Callable()) -> void:
	var from: Vector3 = way["from"]
	var d: Vector3 = way["dir"]
	LJ.stand(v, from, from + d)
	var until := Time.get_ticks_msec() + 90000
	while v.world.is_held(v.player_actor) and Time.get_ticks_msec() < until:
		await process_frame
	await _frames(40)
	ice._said = -1000000
	v.player_ctrl.cam_yaw = atan2(-d.x, -d.z)
	Input.action_press(&"move_forward")
	for _i in int(secs * 60.0):
		await physics_frame
		if stop.is_valid() and stop.call():
			break
	Input.action_release(&"move_forward")
	await _frames(10)


func _thin(id: String, way: Dictionary) -> void:
	_gate(id, not way.is_empty(), "a bank with thin ice before it", way)
	if way.is_empty():
		return
	var a := v.player_actor
	var n := ice.breaks
	var heard := [0, 0]
	var creaks := ice.creaks
	var stood := 0
	v.hud.shown_hook = func(m: String) -> void:
		heard[0] += int(m == ValleyRoadTravel.word("ice_thin"))
		heard[1] += int(m == ValleyRoadTravel.word("ice_breaks"))
	await _walk_on(way, 3.0, func() -> bool: return heard[0] > 0 and ice._deep(a.global_position, ice._top_at(a.global_position)))      # he hears it, and stands still where it is deep
	for _i in 60 * 5:
		if ice.breaks > n:
			break
		stood += int(not a.in_water and ice.carries(a.global_position))
		await physics_frame
	await _frames(60)
	v.hud.shown_hook = Callable()
	_gate(id, heard[0] >= 1 and heard[1] >= 1 and stood > 45 and ice.creaks > creaks, "it carries him while it cracks, says so, and goes", "told %s, %d frames on it, %d creaks" % [heard, stood, ice.creaks - creaks])
	_gate(id, ice.breaks == n + 1 and a.global_position.y < ice._top_at(a.global_position) - 0.12, "and he is in the cold water, once", "%.2f under the ice's top" % (ice._top_at(a.global_position) - a.global_position.y))
	var back: Vector3 = way["from"]
	for t in 40:
		if not a.in_water and a.is_on_floor() and v.world.ground_y_at(a.global_position.x, a.global_position.z) > ice._top_at(back + (way["dir"] as Vector3) * 1.6) - 0.1:
			break
		var to := back - a.global_position
		v.player_ctrl.cam_yaw = atan2(-to.x, -to.z)
		Input.action_press(&"move_forward")
		await _frames(20)
	Input.action_release(&"move_forward")
	_gate(id, not a.in_water and Vector2(a.global_position.x - back.x, a.global_position.z - back.z).length() < 6.0 and a.vitals.hp > 0.0, "he comes out by his own strokes", a.global_position)

extends SceneTree
## Cloud WE: whoever rides meets people on the road too. The saddle's own line ("Dismount") stands on the screen for as long as he rides; the road's
## quiet (RoadQuiet) took it for somebody's words that had only just gone, and set nobody down before a rider, ever. By keys, from New Journey with
## the country on:
##   SQ1  eight seconds in the saddle along a road: the silence grows with them. SQ1p planted: with the line counted as words, as it was, it stays at none
##   SQ2  a word that is somebody's still ends the silence, in the saddle too
##   SQ3  they are set down farther before a rider than before a walker, by five seconds of his pace
## godot --headless --fixed-fps 60 --path game --script res://tests/we/test_we_saddle_quiet.gd

const QP := preload("res://tests/qa/qa_play_lib.gd")
const LJ := preload("res://tests/life/life_journey.gd")
var checks := 0
var fails := 0
var p: Variant = null
var v: LivingValley = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(detail).left(400)])


## The longest stretch of road with no town on it: [road, from, metres].
func _long_road(wild: WildEncounters) -> Array:
	var best := [{}, 0.0, 0.0]
	for id: String in wild.roads(v):
		var r: Dictionary = wild.roads(v)[id]
		var from := float(r["s0"]) + 10.0
		var s := from
		while s < float(r["s1"]) - 10.0:
			var q := WildEncounters._road_xz(r, s)
			if bool(WildEncounters.town_at(v, Vector3(q.x, 0, q.y))["in_town"]):
				from = s + 10.0
			elif s - from > float(best[2]):
				best = [r, from, s - from]
			s += 10.0
	return best


## `seconds` along the road by W from `s`: [the longest silence on the way, where he is on it now].
func _ride(road: Array, s: float, seconds: float) -> Array:
	var a := v.player_actor
	var q := ValleyLife.of(v).quiet
	var most := 0.0
	Input.action_press(&"move_forward")
	for _i in int(seconds * 60.0):
		var to := WildEncounters._road_xz(road[0], s + 8.0)
		while Vector2(a.global_position.x, a.global_position.z).distance_to(to) < 7.0:
			s += 1.0
			to = WildEncounters._road_xz(road[0], s + 8.0)
		v.player_ctrl.cam_yaw = atan2(-(to.x - a.global_position.x), -(to.y - a.global_position.z))
		await physics_frame
		most = maxf(most, minf(q.since_words(), seconds))
	Input.action_release(&"move_forward")
	return [most, s]


func _run() -> void:
	p = QP.new(self, "we_saddle_quiet")
	var ok: bool = await p.boot(false, "old_empire", 7, {})
	v = p.v if ok else null
	if v == null or v.world == null or v.world.region == null:
		_gate("SQ0", false, "New Journey boots with the country on")
	else:
		await _play()
	print("SADDLE QUIET: %d checks, %d failed" % [checks, fails])
	await p.finish()
	quit(1 if fails > 0 else 0)


func _play() -> void:
	var wild := ValleyLife.of(v).provider("wild") as WildEncounters
	var road := _long_road(wild)
	var a := v.player_actor
	var m := ValleyMounts.of(v)
	var at := WildEncounters._road_xz(road[0], road[1])
	LJ.stand(v, Vector3(at.x, 0, at.y))                       # HARNESS: set down on the road, a horse beside him
	await p.frames(20)
	await p.set_down()
	var place := wild.place_info(v, a.global_position)
	place["s_dir"] = 1.0
	var walker := wild.place_ahead(v, place).distance_to(a.global_position)
	m.grant_horse(v.local_slot, "bramble", "earned")
	for side: Vector3 in [Vector3(1.4, 0, 0), Vector3(-1.4, 0, 0), Vector3(0, 0, 1.4), Vector3(0, 0, -1.4)]:
		m.body(v.local_slot).mode = &"idle"
		m.body(v.local_slot).place(LJ.ground(v, a.global_position + side), 0.0)
		await p.frames(10)
		if bool(m.mount(v.local_slot)["ok"]):
			break
	await p.frames(120)
	await p.close_all()
	var line := v.hud.prompt_text()
	ValleyMounts.planted_saddle_speaks = true
	var was: Array = await _ride(road, float(road[1]), 6.0)
	ValleyMounts.planted_saddle_speaks = false
	_gate("SQ1p", m.is_mounted(v.local_slot) and ValleyMounts.is_saddle_words(line) and float(was[0]) < 1.0, "planted: with the saddle's line taken for words there is never silence", "'%s', %.1f s" % [line, was[0]])
	var now: Array = await _ride(road, was[1], 8.0)
	_gate("SQ1", m.is_mounted(v.local_slot) and float(now[0]) > 4.0, "in the saddle the silence grows as it does on foot", "%.1f s of 8" % now[0])
	place = wild.place_info(v, a.global_position)
	place["s_dir"] = 1.0
	var speed := m.body(v.local_slot).speed
	var rider := wild.place_ahead(v, place).distance_to(a.global_position)
	_gate("SQ3", speed > 3.0 and rider > walker + speed * 3.0, "they stand farther before a rider", "%.0f m on foot, %.0f m at %.1f m/s" % [walker, rider, speed])
	ValleyLife.of(v).quiet.heard()
	_gate("SQ2", ValleyLife.of(v).quiet.since_words() < 0.1 and not ValleyMounts.is_saddle_words("[@interact] Talk to Marta"), "somebody's words are words still")

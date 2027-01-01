extends SceneTree
## The place the letter was about (GT6, 1 January): the room at the foot of the ruined tower in the crag's camp, its floor
## 0.44 m over the ground, in the country a new journey begins in. It has walls and one arched way in, and to whoever walks without physics
## the tower was one block: nobody came in to him. Now they come in by the door (DoorWay).
##   FC1  on open ground five metres off the outlaws' blades land
##   FC2  on that very place they land at least half as often, and go on landing in the second half of the time
##   FC3  planted: DoorWay.on off: fewer than half of it
##   FC4  four walls round him on the same floor: nobody comes through them
##   FC5  none of them was ever in a wall, going in or fighting there
##   FC8  nobody begins a blow while a wall of it stands between him and them
##   FC9  the pack comes in and bites, and none of it stands with its hind end in the wall (planted: LONG_M as a man's, printed)
##   FC10 two of them never stand in one another while one of them is in the house (nearer than 0.35 m, man or beast)
##   FC11 who waits his turn stays outside, goes up and down beside the mouth, and the pack is heard to growl there
##   FC12 he shoots at one who waits: within two seconds none that waits is where he can see it (planted: draws_back off: they stand there)
##   FC7  on dry land, with him moving, FoeWater leaves the walker's own step alone (planted: a way round is claimed: it does not)
##   FC6  he is gone: whoever was inside comes out again by the door, and none of them passes a wall
## What turns each man away is printed: his way, the top before him, and who bent his step.
## Run: godot --headless --fixed-fps 60 --path game --script res://scenes/valley/tests/test_foe_climbs_camp.gd

const FRAMES := 2400

var _p := 0
var _f := 0
var lv: LivingValley
var a: RigActor
var late := 0
var in_wall := 0             # steps of theirs that led through something of the world
var was_at := {}
var at_walls := 0            # blows begun with a wall between
var in_windup := {}
var in_each := 0             # steps two of them stood in one another
var hind_in := 0             # steps a beast stood with its hind end in a wall


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(ok: bool, what: String) -> void:
	_p += int(ok)
	_f += int(not ok)
	print("  [%s] %s" % ["PASS" if ok else "FAIL", what])


func _both(n: int) -> void:
	for _i in n:
		await process_frame
		await physics_frame


## Blades that took health from him in FRAMES at `at`.
func _stands(what: String, at: Vector3, who: Array) -> int:
	var ce := lv.combat_encounters
	for k in who.size():
		var f: Dictionary = who[k]
		var p := at + Vector3(sin(k * 2.1), 0.0, cos(k * 2.1)) * 6.0
		p.y = lv.world.stand_y_at(p.x, p.z)
		f["pos"] = p
		f["home_pos"] = p
		f["hp"] = float(f["max_hp"])
		f["is_up"] = false
		f["state"] = "chase"
		f["aggro"] = true
		f["cooldown_t"] = 0.5
		ce._release_tokens(String(f["id"]))
	was_at.clear()
	lv.world.teleport_player(a, at)
	await _both(30)
	var place := a.global_position
	var under := ce._top_at(place, place.y + 0.5, ce._ground_y(place.x, place.z, place.y)) - ce._ground_y(place.x, place.z, place.y)
	print("    %s: he stands at %s, %.2f m over the ground; a prop %s, box %d, rock %s" % [what, place, under, WalkRound.thing_at(Vector2(place.x, place.z)), WalkRound.nav(Vector2(place.x, place.z)).box_index_at(Vector2(place.x, place.z), 0.0),
		bool(WalkRound.rock_fn.call(place.x, place.z)) if WalkRound.rock_fn.is_valid() else "-"])
	var n := WalkRound.nav(Vector2(place.x, place.z))
	var b := n.box_index_at(Vector2(place.x, place.z), 0.0)
	if b >= 0:
		var us := Time.get_ticks_usec()
		var found := DoorWay.way_in(lv.world.get_world_3d().direct_space_state, n, b, place, ce.sim_time)
		print("    the house %s, %.1f x %.1f; the way in: %s (looked for in %d us)" % [n.boxes[b]["c"], 2.0 * float(n.boxes[b]["hx"]), 2.0 * float(n.boxes[b]["hz"]), found, Time.get_ticks_usec() - us])
		for z in range(-14, 15):          # the tops round him, a foot apart
			var row := ""
			for x in range(-14, 15):
				var q := place + Vector3(x * 0.3, 0.0, z * 0.3)
				row += "%5.1f" % (ce._top_at(q, place.y + 2.0, ce._ground_y(q.x, q.z, place.y)) - place.y)
			print("    tops ", row)
	var landed := 0
	late = 0
	for i in FRAMES:
		a.vitals.reset()
		if a.is_down():
			a.revive(place, 0.0)
		if a.global_position.distance_to(place) > 0.4:
			a.global_position = place
		await _both(1)
		_walls(who)
		if a.vitals.hp < a.vitals.max_hp - 0.5:
			var shot := who.any(func(f: Dictionary) -> bool: return bool(f.get("ranged", false)) and String(f["state"]) in ["active", "recover"])
			landed += int(not shot)
			late += int(not shot and i > FRAMES / 2)
		if i % 150 == 149:
			for f: Dictionary in who:
				if not bool(f.get("ranged", false)):
					_trace(f, place, i)
	print("    %s: %d blows landed, %d of them in the second half" % [what, landed, late])
	return landed


## Four walls round him on the camp's own ground: he is as high up as before, and nobody gets in.
## A step of any of them that a wall stood across (at the chest).
func _walls(who: Array) -> void:
	for i in who.size():
		for j in range(i + 1, who.size()):
			if (WalkRound.of(who[i]).through != Vector2.INF or WalkRound.of(who[j]).through != Vector2.INF) \
					and Vector2(who[i]["pos"].x - who[j]["pos"].x, who[i]["pos"].z - who[j]["pos"].z).length() < 0.35:
				in_each += 1
				if in_each % 20 == 1:
					print("      two in one another: %s %s %s inside %s, %s %s %s inside %s" % [who[i]["id"], who[i]["state"], who[i]["pos"], WalkRound.of(who[i]).through != Vector2.INF, who[j]["id"], who[j]["state"], who[j]["pos"], WalkRound.of(who[j]).through != Vector2.INF])
	var sp := lv.world.get_world_3d().direct_space_state
	for f: Dictionary in who:
		var p: Vector3 = f["pos"] + Vector3(0, 1.2, 0)
		var w: Vector3 = was_at.get(f["id"], p)
		if w.distance_to(p) > 0.005 and w.distance_to(p) < 1.0 and not sp.intersect_ray(PhysicsRayQueryParameters3D.create(w, p, HitSweeper.WORLD_LAYER)).is_empty():
			in_wall += 1
			if in_wall < 8:
				print("      through a wall: %s %s %s -> %s, through %s" % [f["id"], f["state"], w, p, WalkRound.of(f).through])
		was_at[f["id"]] = p
		var wind := String(f["state"]) == "windup"
		var him := a.global_position + Vector3(0, 1.2, 0)
		if wind and not bool(in_windup.get(f["id"], false)) and not bool(f.get("ranged", false)) \
				and not sp.intersect_ray(PhysicsRayQueryParameters3D.create(p, p.move_toward(him, maxf(0.0, p.distance_to(him) - 0.45)), HitSweeper.WORLD_LAYER)).is_empty():
			at_walls += 1
		in_windup[f["id"]] = wind
		if f.has("role"):
			var mid := (f["pos"] as Vector3) + Vector3(0, 0.75, 0)
			var tail := sp.intersect_ray(PhysicsRayQueryParameters3D.create(mid, mid - Vector3(sin(float(f["yaw"])), 0, cos(float(f["yaw"]))) * 0.55, HitSweeper.WORLD_LAYER))
			hind_in += int(not tail.is_empty())
			if not tail.is_empty() and hind_in % 40 == 1:
				print("      a hind end in the wall: %s %s at %s, yaw %.2f, in by %.2f m; inside %s, waits %s" % [f["id"], f["state"], f["pos"], float(f["yaw"]), 0.55 - mid.distance_to(tail["position"]), WalkRound.of(f).through != Vector2.INF, f.has("door_wait")])


func _house(who: Array) -> void:
	var ce := lv.combat_encounters
	var at := a.global_position
	var b := StaticBody3D.new()
	b.collision_layer = 1
	for w: Array in [[Vector3(0, 0, 1.1), Vector3(2.4, 2.4, 0.2)], [Vector3(0, 0, -1.1), Vector3(2.4, 2.4, 0.2)], [Vector3(1.1, 0, 0), Vector3(0.2, 2.4, 2.4)], [Vector3(-1.1, 0, 0), Vector3(0.2, 2.4, 2.4)]]:
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = w[1]
		cs.shape = bx
		cs.position = (w[0] as Vector3) + Vector3(0, 1.0, 0)
		b.add_child(cs)
	b.position = at
	lv.world.add_child(b)
	for k in who.size():
		who[k]["pos"] = at + Vector3(sin(k * 2.1), 0.0, cos(k * 2.1)) * 3.5
		who[k]["pos"].y = lv.world.stand_y_at(who[k]["pos"].x, who[k]["pos"].z)
		who[k]["is_up"] = false
		who[k]["state"] = "chase"
	var inside := 0
	for i in 900:
		a.vitals.reset()
		if a.is_down():
			a.revive(at, 0.0)
		a.global_position = at
		await _both(1)
		for f: Dictionary in who:
			inside += int(maxf(absf(f["pos"].x - at.x), absf(f["pos"].z - at.z)) < 0.9)
	b.queue_free()
	_ok(inside == 0, "FC4 four walls round him: nobody comes through them (%d frames)" % inside)


## Those of `who` that wait at a door and could be shot from where he stands.
## Each has his own two seconds: who comes to the door only now was not warned yet, and has as long to be gone.
func _seen(who: Array) -> int:
	var sp := lv.world.get_world_3d().direct_space_state
	var eye := a.global_position + Vector3(0, 1.5, 0)
	var n := 0
	for f: Dictionary in who:
		if f.has("at_mouth") and lv.combat_encounters.sim_time - float(_come_at.get(f["id"], INF)) > 2.0:
			var it := int(sp.intersect_ray(PhysicsRayQueryParameters3D.create(eye, (f["pos"] as Vector3) + Vector3(0, 0.6, 0), HitSweeper.WORLD_LAYER)).is_empty())
			if it > 0 and n + it < 2 and DoorWay.draws_back and lv.combat_encounters.sim_time - _told_at > 0.4:
				_told_at = lv.combat_encounters.sim_time
				print("      in his sight: %s (there for %.1f s) %s %s, %s, before the door %s, he %s" % [f["id"], lv.combat_encounters.sim_time - float(_come_at[f["id"]]), f["state"], f["at_mouth"], f["pos"], f["through"]["before"], a.global_position])
			n += it
	return n


var _told_at := -INF
var _come_at := {}             # when each came to wait before the door; in between he may be gone for half a second
var _last_at := {}

## The pack before the full room: what the one without room does, and what it does when he shoots at it.
func _mouth(pack: Array, at: Vector3) -> void:
	var ce := lv.combat_encounters
	var voices := lv.ai_director.voices
	var paced := 0.0
	var growls := 0
	var out := 0
	var seen := [0, 0]
	var shots := [0, 0]
	for turn in 2:                                       # first as it is, then planted
		DoorWay.draws_back = turn == 0
		DoorWay._shot.clear()
		await _stands("the pack again" if turn == 0 else "planted, nobody draws back", at, pack)
		var in_door := at                                # he steps up behind the opening, where he can see who waits beside it
		for w: Dictionary in pack:
			if not (w.get("through", {}) as Dictionary).is_empty():
				in_door = Vector3((w["through"]["behind"] as Vector2).x, a.global_position.y, (w["through"]["behind"] as Vector2).y)
		var t0 := voices.now
		var low := {}
		var high := {}
		var hit_at := -INF
		for i in 1800:
			a.vitals.reset()
			if a.is_down():
				a.revive(at, 0.0)
			if i > 900:
				a.global_position = in_door
			for w: Dictionary in pack:
				w["hp"] = float(w["max_hp"])                  # (none of them runs for its wounds)
			await _both(1)
			for w: Dictionary in pack:
				if w.has("at_mouth"):
					if ce.sim_time - float(_last_at.get(w["id"], -INF)) > 0.5:
						_come_at[w["id"]] = ce.sim_time
					_last_at[w["id"]] = ce.sim_time
				if String(w.get("at_mouth", "")) == "waits":
					var t: Dictionary = w["through"]
					var along := ((t["behind"] as Vector2) - (t["before"] as Vector2)).normalized().orthogonal()
					var u := (Vector2(w["pos"].x, w["pos"].z) - (t["before"] as Vector2)).dot(along)
					low[w["id"]] = minf(float(low.get(w["id"], u)), u)
					high[w["id"]] = maxf(float(high.get(w["id"], u)), u)
					out += int(turn == 0)
					if i > 900 and ce.sim_time - hit_at > 12.0:
						hit_at = ce.sim_time
						shots[turn] += 1
						ce.register_projectile_hit({"position": w["pos"] + Vector3(0, 0.6, 0), "normal": Vector3.BACK, "target_id": w["id"], "damage": 1.0, "poise": 0.0, "variant": "arrow"})
			if ce.sim_time - hit_at > 2.0 and ce.sim_time - hit_at < 6.0:
				seen[turn] += _seen(pack)
		if turn == 0:
			for id: String in low:
				paced = maxf(paced, float(high[id]) - float(low[id]))
			for s: Dictionary in voices.said:
				growls += int(String(s["kind"]) == "mouth" and float(s["t"]) >= t0)
	DoorWay.draws_back = true
	_ok(out > 300 and paced > 0.5 and growls >= 1, "FC11 who waits: %d steps outside, up and down over %.2f m, %d growls" % [out, paced, growls])
	_ok(shots[0] >= 1 and seen[0] == 0 and shots[1] >= 1 and seen[1] > 0, "FC12 shot at from inside (%d): %d steps in his sight after two seconds; planted (%d): %d" % [shots[0], seen[0], shots[1], seen[1]])


## Who hunts a man that moves: the place he was at a moment ago is no ford to make for (it led them straight into the walls).
func _dry(at: Vector3) -> void:
	var w := lv.combat_encounters.water()
	var rec := {"state": "chase", "yaw": 0.0}
	var mine := at + Vector3(0.05, 0.0, 0.0)
	w.step(lv.combat_encounters, rec, at, mine, at + Vector3(0, 0, 5), 3.0, 0.016)
	var then := w.step(lv.combat_encounters, rec, at, mine, at + Vector3(2, 0, 5), 3.0, 0.016)
	rec["fw_round"] = true
	var old := w.step(lv.combat_encounters, rec, at, mine, at + Vector3(2, 0, 5), 3.0, 0.016)
	_ok(then.is_equal_approx(mine) and not old.is_equal_approx(mine), "FC7 no water, he moves: the step stays the walker's own (%s; planted %s)" % [then - at, old - at])


func _trace(f: Dictionary, him: Vector3, i: int) -> void:
	var ce := lv.combat_encounters
	var p: Vector3 = f["pos"]
	var r := WalkRound.of(f)
	var way := (him - p) * Vector3(1, 0, 1)
	var tops: Array = []
	for k in 8:
		var q := p + way.normalized() * (0.3 * k)
		tops.append(snappedf(ce._top_at(q, p.y + 2.5, ce._ground_y(q.x, q.z, p.y)) - p.y, 0.01))
	var two := Vector2(p.x, p.z)
	var ahead := two + Vector2(way.x, way.z).normalized() * 0.5
	print("      %4d %s %s %.2f m, y %+.2f, climbs %s up %s, cool %.1f token %s, bent %s up_at %s, rock %s, bar %s, box %d; tops towards him %s" % [i, f["id"], f["state"], way.length(), p.y - him.y, f.get("climbs"), f.get("is_up"),
		float(f["cooldown_t"]), ce._pool_for(0).may_step_in(String(f["id"]), ce.sim_time), r.bent, r.up_at, WalkRound._rock_on(two, ahead - two) if WalkRound.rock_fn.is_valid() else "-",
		HandBars.at(ahead), WalkRound.nav(ahead).box_index_at(ahead, WalkRound.BODY_M), tops])


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var d := OS.get_user_data_dir().path_join("foe_climbs_camp")
	DirAccess.make_dir_recursive_absolute(d)
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = d.path_join("s")
	lv.prefs_dir = d.path_join("p")
	lv.quick_save_base = d.path_join("quick.rlmsav")
	lv.enable_autosave = false
	root.add_child(lv)
	await _both(40)
	a = lv.player_actor
	var ce := lv.combat_encounters
	lv.ai_director.set_hour(13.0)
	var men: Array = ce._fighters.filter(func(f: Dictionary) -> bool: return String(f["kind"]) == "bandit")
	_ok(men.size() == 3, "three outlaws at the crag")
	var camp: Vector3 = ce._bandit_home
	lv.world.teleport_player(a, camp + Vector3(5.0, 0.5, -6.0))
	var t0 := Time.get_ticks_msec()
	while lv.world.is_held(a) and Time.get_ticks_msec() - t0 < 240000:
		await process_frame
	await _both(60)
	var free := camp + Vector3(5.0, 0.0, -6.0)
	free.y = lv.world.stand_y_at(free.x, free.z) + 0.05
	var open := await _stands("open ground", free, men)
	_ok(open >= 3, "FC1 on open ground their blades land: %d" % open)
	var there := await _stands("the camp's middle", camp + Vector3(1.0, 0.5, -1.0), men)
	_ok(there >= 3 and there * 2 >= open and late >= 1, "FC2 and on the camp's own ground: %d, %d of them late" % [there, late])
	_ok(in_wall == 0, "FC5 nobody of them went through a wall (%d steps)" % in_wall)
	_ok(at_walls == 0, "FC8 no blow begun at a wall: %d" % at_walls)
	var inside := men.filter(func(f: Dictionary) -> bool: return WalkRound.of(f).through != Vector2.INF).size()
	lv.world.teleport_player(a, free)
	was_at.clear()
	in_wall = 0
	for i in 900:
		a.vitals.reset()
		if a.is_down():
			a.revive(free, 0.0)
		await _both(1)
		_walls(men)
	var left := men.filter(func(f: Dictionary) -> bool: return WalkRound.of(f).through != Vector2.INF).size()
	_ok(inside >= 1 and left == 0 and in_wall == 0, "FC6 he is gone: %d of them were inside, %d still are, %d steps through a wall" % [inside, left, in_wall])
	DoorWay.on = false
	var old := await _stands("planted, the tower one block", camp + Vector3(1.0, 0.5, -1.0), men)
	_ok(old * 2 < open, "FC3 planted: with the tower one block: %d" % old)
	DoorWay.on = true
	await _house(men)
	var pack: Array = ce._wolves.filter(func(w: Dictionary) -> bool: return bool(w["alive"]) and not w.has("pack"))
	for f: Dictionary in men:
		f["aggro"] = false
		f["state"] = "idle"
		f["pos"] = (f["pos"] as Vector3) + Vector3(50, 0, 50)
		f["home_pos"] = f["pos"]
	ce._wolf_home = camp
	ce._wolf_den = camp
	hind_in = 0
	in_wall = 0
	var bites := await _stands("the pack", camp + Vector3(1.0, 0.5, -1.0), pack)
	_ok(bites >= 2 and hind_in < 60 and in_wall == 0, "FC9 the pack inside: %d bites, %d steps with a hind end in the wall, %d through one" % [bites, hind_in, in_wall])
	_ok(in_each < 30, "FC10 two in one another: %d steps" % in_each)
	await _mouth(pack, camp + Vector3(1.0, 0.5, -1.0))
	_dry(free)
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_p, _p + _f, _f])
	quit(0 if _f == 0 else 1)

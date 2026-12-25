extends SceneTree
## Cloud T, the country's own row beside test_n_horse_e2e and test_valley_mounts, whose mare never leaves Belorgard's roads: a mare of
## his own out in the country. New Journey, no rule touched; E, the W key in the saddle, the cards' buttons, F5 and F9.
## STAGED: the mare is given him (buying her is test_n_horse_e2e HK01), and he and she are set down 160 m before the next town.
##   CH1  E at her side: he is in the saddle, out in the country
##   CH2  by the W key she carries him towards the town: she and he on the ground all the way, never in the earth or the air
##   CH3  F5 and F9 in the saddle: he sits in it there, not at home
##   CH4  down by E; she stays where he left her, beside him
##   CH5  a night at the town's inn: in the morning she stands where he left her, and nobody has led her off
##   CH6  he calls her: she comes to him there
##   CH5b by the town's houses no thief may come for her, a field away he may (ValleyHorseDealings.town_m); PLANTED: with Belorgard
##        for the only town she stood "in the wild" at the inn's own door, and was led off
##   CH7  PLANTED: a mare a metre in the ground fails CH2's look
##   godot --headless --path game --script res://tests/country/test_country_horse.gd

const CR := preload("res://tests/country/country_rows.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var c: RefCounted = null


func _initialize() -> void:
	_run.call_deferred()


func _mo() -> ValleyMounts:
	return ValleyMounts.of(c.v)


func _mare() -> HorseBody:
	return _mo().body(c.slot())


## How far the mare's feet are off the ground, in metres.
func _lift(p: Vector3) -> float:
	return p.y - _mo().terrain.ground_y(p.x, p.z)


func _run() -> void:
	c = CR.new()
	if not await c.begin(self, "country_horse"):
		quit(await c.end("COUNTRY HORSE"))
		return
	c.money(200)
	await c.pass_to_hour(9.0)
	var town: Dictionary = c.next_town()
	var mid: Vector2 = town["pos"]
	var way := _road_in(town)
	var from: Vector2 = way["at"]
	await c.D.run_to(LJ.ground(c.v, Vector3(from.x, 0.0, from.y)))
	await c.D.wait_ground()
	await c.seconds(1.0)
	_mo().grant_horse(c.slot())
	var hb := _mare()
	hb.mode = &"idle"
	var ahead := (mid - from).normalized()
	hb.place(LJ.ground(c.v, c.pos() + Vector3(ahead.y, 0.0, -ahead.x) * 1.5), atan2(ahead.x, ahead.y))
	await c.seconds(0.5)
	LJ.face(c.v, hb.global_position)
	await c.D.press(&"interact")
	await c.seconds(2.0)
	c.gate("CH1", _mo().is_mounted(c.slot()) and c.off(town) > 90.0, "E at her side sets him in the saddle", "%.0f m before %s, '%s'" % [c.off(town), town["name"], c.v.interact_prompt()])
	var worst := 0.0
	var start: Vector3 = c.pos()
	var pts: Array = way["on"]
	Input.action_press(&"move_forward")
	var t := 0
	var k := 0
	while t < 60 * 60 and k < pts.size():
		var to: Vector2 = pts[k]
		var p: Vector3 = c.pos()
		if Vector2(p.x, p.z).distance_to(to) < 5.0:
			k += 1
			continue
		c.v.player_ctrl.cam_yaw = atan2(to.x - p.x, to.y - p.z) + PI
		await physics_frame
		t += 1
		var l := _lift(hb.global_position)
		worst = l if absf(l) > absf(worst) else worst
	Input.action_release(&"move_forward")
	await c.seconds(2.0)
	var rode := Vector2(c.pos().x - start.x, c.pos().z - start.z).length()
	c.gate("CH2", _mo().is_mounted(c.slot()) and rode > 60.0 and k >= pts.size() - 1 and absf(worst) < 0.6 and c.v.world.fall_net.respawns == 0, "by the W key she carries him there", "%.0f m in %.0f s, %d of %d points of the road, at most %.2f m off the ground" % [rode, t / 60.0, k, pts.size(), worst])
	c.gate("CH7", absf(_lift(hb.global_position - Vector3(0.0, 1.0, 0.0))) >= 0.6, "planted: a mare in the ground is seen")
	var was: Vector3 = c.pos()
	await c.save_load()
	await c.D.wait_ground()
	await c.seconds(1.0)
	hb = _mare()
	c.gate("CH3", _mo().is_mounted(c.slot()) and c.pos().distance_to(was) < 5.0 and absf(_lift(hb.global_position)) < 0.6, "F5 and F9 in the saddle: he sits in it there", "%.1f m from there, mounted %s, she is %s" % [c.pos().distance_to(was), _mo().is_mounted(c.slot()), hb.mode])
	await c.D.press(&"interact")
	await c.seconds(2.0)
	if _mo().is_mounted(c.slot()):
		await c.D.press(&"interact")
		await c.seconds(2.0)
	var left := hb.global_position
	c.gate("CH4", not _mo().is_mounted(c.slot()) and left.distance_to(c.pos()) < 4.0 and c.grounded(), "down by E, she stands beside him", "%.1f m" % left.distance_to(c.pos()))
	var b: Dictionary = c.serves(town, "bed")
	var door: Vector3 = b["pos"]
	var safe := HorseStock.rule("stolen", "town_m", 42.0)
	var out2 := mid + (from - mid).normalized() * (float(_radius(town)) + safe + 40.0)
	var afield := Vector3(out2.x, 0.0, out2.y)
	var at_door := ValleyHorseDealings.town_m(c.v.world, door)
	var in_field := ValleyHorseDealings.town_m(c.v.world, afield)
	ValleyHorseDealings.planted_home_only = true
	var blind := ValleyHorseDealings.town_m(c.v.world, door)
	ValleyHorseDealings.planted_home_only = false
	c.gate("CH5b", at_door < safe and in_field >= safe and blind >= safe, "at the inn's door she is in town, afield she is not; planted: with one town in the world she is not", "%.0f, %.0f, planted %.0f; the rule %.0f" % [at_door, in_field, blind, safe])
	var t0 := TownLife.now_min(c.v)
	if await c.D.to_dusk() and await c.knock(b):
		if String(b["kind"]) in ["inn", "slum_lodging"]:
			await c.D.click("buy")
			for id: String in c.D.card_ids():
				if id.begins_with("buy:") and (TownModel.row_of(b, id.substr(4)).get("use", {}) as Dictionary).has("sleep") and await c.D.click(id):
					break
		else:
			await c.D.click("service:bed")
			await c.D.click("service:bed:sleep")
	await c.D.frames(20)
	await c.leave()
	await c.D.wait_ground()
	await c.seconds(2.0)
	var at := hb.global_position
	var hs := _mo().horse_state(c.slot())
	var here := at.distance_to(left) < 12.0
	c.gate("CH5", TownLife.now_min(c.v) - t0 > 240.0 and here and absf(_lift(at)) < 0.6 and not _mo().is_gone(c.slot(), "bramble"), "after the night she stands where he left her", "%.0f m from where he left her, %s, keep %s" % [at.distance_to(left), str(hs).left(160), str(_mo().keep_of(c.slot())).left(200)])
	await c.D.run_to(LJ.ground(c.v, Vector3(mid.x, 0.0, mid.y)))
	await c.D.press(&"call_horse")
	var near := INF
	for _i in 60 * 40:
		await physics_frame
		near = Vector2(hb.global_position.x - c.pos().x, hb.global_position.z - c.pos().z).length()
		if near < 6.0:
			break
	c.gate("CH6", near < 6.0 or String(_mo().horse_state(c.slot())["state"]) == "stabled", "called, she comes to him there", "%.1f m, %s" % [near, str(_mo().horse_state(c.slot())).left(160)])
	quit(await c.end("COUNTRY HORSE"))


func _radius(town: Dictionary) -> float:
	for h: Dictionary in c.v.world.hamlet_places:
		if (h["pos"] as Vector2).distance_to(town["pos"]) < 1.0:
			return float(h["radius_m"])
	return 0.0


## The country's own road into `town` from outside: {at: a point some 160 m out on it, on: its points from there on to the town's edge}.
func _road_in(town: Dictionary) -> Dictionary:
	var mid: Vector2 = town["pos"]
	var home := Vector2(c.v.world.player_spawn.x, c.v.world.player_spawn.z)
	var best := {}
	for rd: Dictionary in SettlementServices.design_of(c.v).plan.get("roads", []):
		var pts: Array = []
		for q: Variant in rd.get("points", []):
			pts.append(q if q is Vector2 else Vector2((q as Vector3).x, (q as Vector3).z) if q is Vector3 else Vector2(float(q[0]), float(q[1])))
		if pts.size() < 3:
			continue
		if (pts[0] as Vector2).distance_to(mid) < (pts[-1] as Vector2).distance_to(mid):
			pts.reverse()
		if (pts[-1] as Vector2).distance_to(mid) > 90.0:
			continue
		var on: Array = []
		for i in range(pts.size() - 1, -1, -1):
			on.push_front(pts[i])
			if (pts[i] as Vector2).distance_to(mid) > 160.0:
				break
		if on.size() < 3 or (on[0] as Vector2).distance_to(mid) < 110.0:
			continue
		if best.is_empty() or (on[0] as Vector2).distance_to(home) < (best["at"] as Vector2).distance_to(home):
			best = {"at": on[0], "on": on.slice(1)}
	if best.is_empty():
		var out := (home - mid).normalized()
		print("  [no road of the plan ends at %s: straight over the fields]" % town["name"])
		best = {"at": mid + out * 160.0, "on": [mid + out * 120.0, mid + out * 90.0]}
	return best

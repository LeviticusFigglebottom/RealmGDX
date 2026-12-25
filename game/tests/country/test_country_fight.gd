extends SceneTree
## Cloud T, the country's own row beside the fights (test_ws8b_*, test_foes_come, test_first_ten_minutes) and the falls
## (test_life_dungeon_defeat, test_fix_defeat), which are Belorgard's and the barrow's: robbers on the road before the next town of
## the country, one beaten by the attack key, one who beats him, and what follows. New Journey, no rule touched.
## STAGED: the robbers are the road's own (ValleyRoadTravel._spawn_bandits), set down 14 m before him outside the town; before the
## second his health is set to 12, and for the first the robber's own to what three blows take.
##   CF1  the robber comes for him over the country's ground and strikes
##   CF2  by the attack key he beats him; the body lies on the ground there
##   CF3  the second beats him: he goes down once, one defeat in the journey's record, the purse pays what the row says
##   CF4  he wakes on his feet on the country's ground, clear of the foe, and the words say where the row says he woke
##   CF5  nobody strikes him for the grace, and ten seconds on he still stands there: no second fall, not thrown home
##   CF6  carried to a town he wakes in the nearest one (or where he fell), not across the country
##        PLANTED: with Belorgard the only safe place (as it was) he would be carried past the nearest town
##   CF7  F5 and F9: the same place, purse, record; the beaten robber does not stand again
##   CF8  PLANTED: a robber who was never told of him gives no blow (CF1's look fails)
##   godot --headless --path game --script res://tests/country/test_country_fight.gd [-- outcome=rescued]

const CR := preload("res://tests/country/country_rows.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var c: RefCounted = null
var blows := 0
var outcome := ""


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("outcome="):
			outcome = a.get_slice("=", 1)
	_run.call_deferred()


func _f(id: String) -> Dictionary:
	return c.v.combat_encounters._targets_by_id.get(id, {})


## Open ground `m` metres from the middle of `rec`, on the side he comes from: walkable, dry, no house near.
func _field(rec: Dictionary, m: float) -> Vector3:
	var mid: Vector2 = rec["pos"]
	var a0 := (Vector2(c.v.world.player_spawn.x, c.v.world.player_spawn.z) - mid).angle()
	for k in 24:
		var q := mid + Vector2.from_angle(a0 + (float(k / 2 + 1) if k % 2 else -float(k / 2)) * 0.22) * m
		var ok := true
		var y0 := float(c.v.world.ground_y_at(q.x, q.y))
		for i in 8:
			var e := q + Vector2.from_angle(TAU * i / 8.0) * 9.0
			ok = ok and absf(float(c.v.world.ground_y_at(e.x, e.y)) - y0) < 2.0 and c.v.world.is_walkable(Vector3(e.x, float(c.v.world.ground_y_at(e.x, e.y)), e.y))
		if ok:
			return Vector3(q.x, y0, q.y)
	return Vector3.INF


func _robber(told: bool) -> String:
	c.v.combat_encounters.remove_battle_fighter("road_toll_%d_0" % c.slot())
	await c.D.frames(3)
	var p: Vector3 = c.pos()
	var out := Vector3(sin(c.v.player_actor.face_yaw), 0.0, cos(c.v.player_actor.face_yaw))
	var ids: Array = ValleyRoadTravel.find(c.v)._spawn_bandits(c.slot(), p + out * 14.0, out, 1)
	if ids.is_empty():
		return ""
	var f := _f(String(ids[0]))
	f["hostile"] = told
	if told:
		f["aggro"] = true
	return String(ids[0])


## The attack key, his view on the robber, until he falls or `s` seconds are over.
func _fight(id: String, s: float) -> bool:
	var end := int(s * 60.0)
	var n := 0
	while n < end:
		var f := _f(id)
		if f.is_empty() or float(f.get("hp", 0.0)) <= 0.0:
			return true
		var at: Vector3 = (f["actor"] as Node3D).global_position
		LJ.face(c.v, at)
		if c.v.player_ctrl != null:
			c.v.player_ctrl.cam_yaw = c.v.player_actor.face_yaw + PI
			c.v.player_ctrl.cam_pitch = 0.0
		if at.distance_to(c.pos()) < 2.3:
			Input.action_press(&"attack")
			for _i in 3:
				await physics_frame
			Input.action_release(&"attack")
			for _i in 40:
				await physics_frame
			n += 43
		else:
			await physics_frame
			n += 1
	return false


func _defeats() -> Array:
	var d: Variant = c.v.session.journey.get("defeats", [])
	return d if d is Array else []


func _on_hit(_a: Variant = null, _b: Variant = null, _c: Variant = null) -> void:
	blows += 1


func _run() -> void:
	c = CR.new()
	if not await c.begin(self, "country_fight"):
		quit(await c.end("COUNTRY FIGHT"))
		return
	c.money(100)
	var town: Dictionary = c.next_town()
	await c.pass_to_hour(10.0)
	var field := _field(town, 150.0)
	if not c.gate("CF0", field.is_finite(), "open ground before %s" % town["name"]):
		quit(await c.end("COUNTRY FIGHT"))
		return
	await c.D.run_to(field)
	await c.D.wait_ground()
	await c.seconds(2.0)
	var a: RigActor = c.v.player_actor
	# ---- a robber who was told nothing
	var idle: String = await _robber(false)
	var hp0: float = a.vitals.hp
	await c.seconds(8.0)
	c.gate("CF8", idle != "" and a.vitals.hp >= hp0 - 0.01, "planted: one who has nothing against him strikes no blow")
	# ---- the first
	var one := await _robber(true)
	(_f(one))["hp"] = minf(float(_f(one).get("hp", 70.0)), 60.0)
	hp0 = a.vitals.hp
	var came := false
	for _i in 1500:
		await physics_frame
		if a.vitals.hp < hp0 - 0.5 or a.is_down():
			came = true
			break
	var g: Vector3 = (_f(one)["actor"] as Node3D).global_position if not _f(one).is_empty() else Vector3.INF
	c.gate("CF1", came and absf(g.y - float(c.v.world.ground_y_at(g.x, g.z))) < 1.2, "a robber comes over the field and strikes", "%.0f of %.0f health, he %.1f m away" % [a.vitals.hp, hp0, g.distance_to(c.pos())])
	a.vitals.hp = a.vitals.max_hp
	var won := await _fight(one, 60.0)
	await c.seconds(2.0)
	var lies: Vector3 = (_f(one)["actor"] as Node3D).global_position if not _f(one).is_empty() and is_instance_valid(_f(one)["actor"]) else g
	c.gate("CF2", won and not a.is_down() and _defeats().is_empty() and absf(lies.y - float(c.v.world.ground_y_at(lies.x, lies.z))) < 1.2, "by the attack key he beats him, and the body lies on the ground", "he has %.0f health left" % a.vitals.hp)
	# ---- the second
	var two := await _robber(true)
	a.vitals.hp = 12.0
	var p0: int = c.purse()
	var fell := c.pos() as Vector3
	var down := false
	for _i in 2400:
		await physics_frame
		if a.is_down():
			down = true
			fell = c.pos()
			break
	if down and outcome != "":
		c.v.defeat_plan["outcome"] = StringName(outcome)
	for _i in 3600:
		await physics_frame
		if down and not c.v.last_defeat.is_empty() and not a.is_down() and not ValleyPassage.is_running(c.v):
			break
	await c.D.wait_ground()
	var ld: Dictionary = c.v.last_defeat
	var row: Dictionary = _defeats().back() if not _defeats().is_empty() else {}
	print("  the fall: %s" % str(ld).left(500))
	c.gate("CF3", down and _defeats().size() == 1 and c.purse() <= p0 and p0 - c.purse() == int(row.get("coin_taken", -1)), "beaten: one defeat, one price", "%d -> %d, %s" % [p0, c.purse(), str(row).left(300)])
	var held := bool(ld.get("held", false))
	var foe: Vector3 = (_f(two)["actor"] as Node3D).global_position if not _f(two).is_empty() else Vector3.INF
	c.gate("CF4", not a.is_down() and c.grounded() and (held or not foe.is_finite() or foe.distance_to(c.pos()) > 20.0) and String(ld.get("text", "")) != "", "he wakes on his feet, on the ground, clear of him",
		"%s, the robber %.0f m away: %s" % [ld.get("woke", "-"), foe.distance_to(c.pos()) if foe.is_finite() else -1.0, ld.get("text", "")])
	var woke: Vector3 = c.pos()
	var moved := Vector2(woke.x - fell.x, woke.z - fell.z).length()
	# He may be carried to the town he fell before, never past it to one farther away.
	c.gate("CF6", moved < c.next_town_from(fell) + 60.0, "he wakes near where he fell, or in the nearest town", "%.0f m from where he fell; the nearest town is %.0f m from there (%s)" % [moved, c.next_town_from(fell), ld.get("outcome", "")])
	var haven: Vector3 = c.v.world.nearest_haven(fell)
	ValleyWorld.planted_haven_home = true
	var as_was: Vector3 = c.v.world.nearest_haven(fell)
	ValleyWorld.planted_haven_home = false
	c.gate("CF6p", Vector2(haven.x - fell.x, haven.z - fell.z).length() < c.next_town_from(fell) + 60.0 and Vector2(as_was.x - fell.x, as_was.z - fell.z).length() > c.next_town_from(fell) + 60.0, "planted: Belorgard is not the nearest safety here",
		"%.0f m, planted %.0f m" % [haven.distance_to(fell), as_was.distance_to(fell)])
	var falls0: int = c.v.world.fall_net.respawns
	await c.seconds(10.0)
	c.gate("CF5", _defeats().size() == 1 and not a.is_down() and c.v.world.fall_net.respawns == falls0 and c.pos().distance_to(woke) < 5.0 and c.grounded(), "ten seconds on he stands there still")
	var was: Vector3 = c.pos()
	var purse: int = c.purse()
	await c.save_load()
	await c.D.wait_ground()
	await c.seconds(2.0)
	var again: Array = c.v.combat_encounters._fighters.filter(func(f: Dictionary) -> bool: return String(f["id"]) == one and float(f.get("hp", 0.0)) > 0.0)
	c.gate("CF7", c.pos().distance_to(was) < 4.0 and c.purse() == purse and _defeats().size() == 1 and again.is_empty() and c.grounded(), "F5 and F9 keep the place, the purse and the one defeat",
		"%.1f m, %d of %d, %d defeats" % [c.pos().distance_to(was), c.purse(), purse, _defeats().size()])
	quit(await c.end("COUNTRY FIGHT"))

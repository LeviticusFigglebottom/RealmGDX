class_name LordSluice
extends LordEvent
## The queen of the smugglers in the hall made for her (docs/cloud/db/LORDS_THREE.md): she fights with the tide.
##   she sits and speaks, and fights nobody who does not come near or strike: the bargain is open until then
##   a glass runs; when it has run through the water comes to the knee, and after the next the floor is gone (or as her health has it)
##   a wheel holds the water for one turn of the glass
##   her chain goes low: under the feet of whoever stands on a quay; her hook goes for whoever stands on one, and sticks where he was
##   in the last water she goes from quay to quay; who takes her hand out of it has spared her
##   hall {play "sluice", arrival, glass_s, rise_mps, falls_mps, wade_k, hook {from_m, to_m, every_s, stuck_s, moved_m}, quay {stays_s, swings_s, every_s}}
##   a phase: water_m, quays (she stands on them)

var tide: LordTide
var turns := 0
var glass_at := 0.0
var _pace := 1.0
var _hook_at := 0.0
var _hooked: Dictionary = {}              # {slot, at (cell he stood on), lands}
var _perch := ""
var _perch_until := 0.0
var _next_swing := 0.0
var _swings := 0
var _own := ""                            # the stroke she strikes by herself, on a quay
var _own_at := 0.0


func _hall_box() -> Array:
	var rm: Dictionary = (live.built.rooms as Dictionary)[String(live.card.room)]
	var o: Vector3i = live.built.get("origin", Vector3i.ZERO)
	return [Vector3((rm.lo as Vector3i) - o), Vector3((rm.hi as Vector3i) - o)]


## The water of the hall stands before the level's own from now on (ValleyWorld.natural_water_y asks the slot's `water_field`).
func _lay_water() -> void:
	if tide != null:
		return
	var b := _hall_box()
	var st: Dictionary = live.sd.state(live.slot)
	tide = LordTide.make(st.get("water_field"), Vector3((b[0] as Vector3).x, pieces._floor, (b[0] as Vector3).z), b[1], pieces._off)
	tide.mps = float(H.get("rise_mps", 0.14))
	if not st.is_empty():
		st["water_field"] = tide
	if pieces._drawn:
		var at := Node3D.new()
		at.position = ValleyWorld.dungeon_origin(live.slot)
		pieces.add_child(at)
		tide.draw(at, live.sd.world.get(&"_dungeon_water_mat"))


func _waits(_saved: Dictionary) -> void:
	arriving = "still"
	live.boss_rec()["db_seated"] = true
	_pace = float(live.boss_rec().pace)


func _goes_on(_saved: Dictionary) -> void:
	_pace = float(live.boss_rec().pace)
	turns = live.fight.phase


func holds(who: Dictionary) -> bool:
	if arriving != "still":
		return false
	if not who.get("actor") is Node3D:
		return true
	_say_hall("greets")                       # (asked only when he is in the room)
	var rec := live.boss_rec()
	live.best._face(rec, (who.actor as Node3D).global_position)
	return (who.actor as Node3D).global_position.distance_to(live.best.cell_to_world(rec.cell as Vector3)) > float((H.get("arrival", {}) as Dictionary).get("near", 3.5))


func begin(who: Dictionary) -> void:
	super.begin(who)
	glass_at = live.best.sim_time + float(H.get("glass_s", 40.0))


func struck() -> void:
	super.struck()
	if glass_at <= 0.0:
		glass_at = live.best.sim_time + float(H.get("glass_s", 40.0))


func at_stone() -> bool:
	return arriving != ""


func used(pid: String) -> String:
	if pid != "wheel" or not pieces.happens("wheel", "key"):
		return ""
	live._cue(live.fight.phase, "wheel")
	return DbBossBook.line(live.card, "hall/wheel_done")


# ------------------------------------------------------------------ the fight

func tick(rec: Dictionary, who: Dictionary, now: float) -> void:
	var dt := clampf(now - _was, 0.0, 0.2) if _was > 0.0 else 0.0
	_was = now
	_lay_water()
	tide.tick(dt)
	if live.finished or rec.is_empty():
		return
	if arriving != "":
		if arriving != "still" and now >= _until:
			_free()
			_hook_at = now + 4.0
		return
	if glass_at <= 0.0:
		glass_at = now + float(H.get("glass_s", 40.0))
	var row := live.fight.phase_row()
	tide.to = float(row.get("water_m", 0.0)) if String(pieces.state.get("wheel", "runs")) == "runs" else tide.y
	rec.pace = _pace * (float(H.get("wade_k", 0.7)) if tide.y > 0.25 and _perch == "" else 1.0)
	if now >= glass_at:
		glass_at = now + float(H.get("glass_s", 40.0))
		if not pieces.happens("wheel", "glass"):         # (held: this turn goes by, and the gate runs again)
			turns += 1
			live._cue(live.fight.phase, "glass")
			live._phases(live.fight.on_deed({"turns": turns}), maxi(0, int(rec.hurt_by_slot)))
	if live.fight.phase + 1 < live.fight.phases().size() and String(pieces.state.get("wheel", "")) == "runs":
		if not live.points.has("wheel"):
			live.points["wheel"] = {kind = "wheel", cell = _wheel_side()}
	else:
		live.points.erase("wheel")
	if bool(row.get("quays", false)):
		_on_quays(rec, who, now)
	elif _own == "" and now >= _hook_at and not who.is_empty() and float(rec.hold_t) <= 0.0 and float(rec.reel_t) <= 0.0 and (rec.ai as MonsterAI).state != &"telegraph" and _on_a_quay(who) and _hook_reaches(rec, who):
		_throw(rec, who, now)
	if _own != "":
		_strikes(rec, who, now)


func _wheel_side() -> Vector3i:
	var m := _middle("wheel")
	var mid: Vector3 = ((_hall_box()[0] as Vector3) + (_hall_box()[1] as Vector3)) * 0.5
	var c := m + ((mid - m) * Vector3(1, 0, 1)).normalized() * 16.0
	return Vector3i(int(c.x), pieces._floor, int(c.z)) + (live.built.get("origin", Vector3i.ZERO) as Vector3i)


func _height(who: Dictionary) -> float:
	return live.best.world_to_cell((who.actor as Node3D).global_position).y * S - pieces._floor * S


func _on_a_quay(who: Dictionary) -> bool:
	return _height(who) > 0.6 and _quay_under(live.best.world_to_cell((who.actor as Node3D).global_position)) != ""


func _quay_under(c: Vector3) -> String:
	for id: String in pieces.specs:
		if String((pieces.specs[id] as Dictionary).kind) == "quay" and LordPieces._gap(LordPieces._box(pieces.specs[id]), c) < 4.0:
			return id
	return ""


func _hook_reaches(rec: Dictionary, who: Dictionary) -> bool:
	var K: Dictionary = H.get("hook", {})
	var d := live.best.cell_to_world(rec.cell as Vector3).distance_to((who.actor as Node3D).global_position)
	return d >= float(K.get("from_m", 3.0)) and d <= float(K.get("to_m", 8.0)) and not live.best.wall_between(rec.cell as Vector3, live.best.world_to_cell((who.actor as Node3D).global_position))


func _throw(rec: Dictionary, who: Dictionary, now: float) -> void:
	live.best._face(rec, (who.actor as Node3D).global_position)
	rec["db_seated"] = true
	_begin_own(rec, "hook", now)
	_hooked = {slot = int(who.get("slot", 0)), at = live.best.world_to_cell((who.actor as Node3D).global_position)}
	_hook_at = now + float((H.get("hook", {}) as Dictionary).get("every_s", 7.0))


func _begin_own(rec: Dictionary, st: String, now: float) -> void:
	_wind_up(rec, st, now)
	_own = st
	_own_at = now + float(rec.hold_t)


## A stroke outside the bestiary's rhythm lands.
func _strikes(rec: Dictionary, who: Dictionary, now: float) -> void:
	if String(rec.reel_kind) == "staggered" and float(rec.reel_t) > 0.0:
		_own = ""                                     # struck out of it
		rec["db_seated"] = _perch != ""
		return
	if now < _own_at:
		return
	var st := _own
	_own = ""
	rec["db_seated"] = _perch != ""
	if who.is_empty():
		return
	var a := who.actor as RigActor
	if st != "hook":
		live.best._blow(rec, a, float(((rec.ai as MonsterAI).species_data.get("stats", {}) as Dictionary).get("damage", 12.0)))
		return
	var K: Dictionary = H.get("hook", {})
	var c := live.best.world_to_cell(a.global_position)
	if (c - (_hooked.at as Vector3)).length() * S < float(K.get("moved_m", 1.0)) and _on_a_quay(who) and not (a.fsm != null and a.fsm.state == ActionFSM.State.DODGE):
		live._hurt(a, float(((rec.ai as MonsterAI).species_data.get("stats", {}) as Dictionary).get("damage", 12.0)) * 0.8, "hall/pulled")
		var pull := ((rec.cell as Vector3) - c) * Vector3(1, 0, 1)
		var b := LordPieces._box(pieces.specs[_quay_under(c)])
		var to := c
		while LordPieces._gap(b, to) < 8.0 and to.distance_to(c) < 90.0:
			to += pull.normalized() * 2.0
		a.global_position = live.best.cell_to_world(Vector3(to.x, pieces._floor + maxf(0.0, tide.y / S - 16.0), to.z))
		rec.reel_t = 0.8
	else:
		rec.reel_t = float(K.get("stuck_s", 2.4))        # it sticks in the wood, and she does not let go
		_say_hall("sticks")
		live._cue(live.fight.phase, "hook_sticks")
	rec.reel_kind = "recover"


## The last water: she stands on a quay near him, never on his, for so long, and goes over to another.
func _on_quays(rec: Dictionary, who: Dictionary, now: float) -> void:
	var Q: Dictionary = H.get("quay", {})
	if who.is_empty() or _own != "" or float(rec.reel_t) > 0.0:
		return
	var a := who.actor as Node3D
	var c := live.best.world_to_cell(a.global_position)
	var his := _quay_under(c) if _height(who) > 0.6 else ""
	if _perch == "" or now >= _perch_until or (his == _perch and now >= _perch_until - float(Q.get("stays_s", 9.0)) * 0.5):
		var got := ""
		var bd := INF
		for id: String in pieces.specs:
			if String((pieces.specs[id] as Dictionary).kind) == "quay" and id != _perch and id != his and _middle(id).distance_to(c) < bd:
				bd = _middle(id).distance_to(c)
				got = id
		if got != "":
			_perch = got
			_perch_until = now + float(Q.get("stays_s", 9.0))
			_next_swing = now + float(Q.get("swings_s", 1.1))
			var m := _middle(got)
			rec.cell = Vector3(m.x, pieces._floor + 16.0, m.z)
			rec.home = rec.cell
			rec["swings_over"] = {at = now, s = float(Q.get("swings_s", 1.1))}
			live._cue(live.fight.phase, "swings_over")
	rec["db_seated"] = true
	live.best._face(rec, a.global_position)
	if now < _next_swing:
		return
	var d := live.best.cell_to_world(rec.cell as Vector3).distance_to(a.global_position)
	if d < _reach(rec) * S + 0.6:
		_swings += 1
		_begin_own(rec, "cutlass" if _swings % 3 != 0 else "chain", now)
	elif his != "" and now >= _hook_at and _hook_reaches(rec, who):
		_throw(rec, who, now)
	else:
		return
	_next_swing = now + float(rec.hold_t) + float(Q.get("every_s", 2.0))


func phase_began(rec: Dictionary) -> void:
	_landing = ""
	_own = ""
	turns = maxi(turns, live.fight.phase)
	rec["db_seated"] = false
	live._cue(live.fight.phase, "water")


func ended(rec: Dictionary) -> void:
	rec["db_seated"] = false
	live.points.erase("wheel")
	_lay_water()
	tide.mps = float(H.get("falls_mps", 0.5))
	tide.to = 0.0
	if (rec.cell as Vector3).y > pieces._floor + 8.0:         # she goes in beside the quay
		var c := pieces.beside(Vector3((rec.cell as Vector3).x, pieces._floor, (rec.cell as Vector3).z), LordPieces._box(pieces.specs[_perch])) if _perch != "" else Vector3.INF
		if c.is_finite():
			rec.cell = c
	_say_hall("ebbs")
	write()

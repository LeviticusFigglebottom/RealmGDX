class_name LordSluice
extends LordEvent
## The queen of the smugglers in the hall made for her (docs/cloud/db/LORDS_THREE.md): she fights with the tide.
##   she sits and speaks, and fights nobody who does not come near or strike: the bargain is open until then
##   a glass runs; when it has run through the water comes to the knee, and after the next the floor is gone (or as her health has it)
##   a wheel holds the water for one turn of the glass
##   her chain goes low: under the feet of whoever stands on a quay; her hook goes for whoever stands on one, and sticks where he was
##   in the last water she goes from quay to quay; who takes her hand out of it has spared her
##   hall {play "sluice", arrival, glass_s, rise_mps, falls_mps, wade_k, hook {from_m, to_m, every_s, stuck_s, moved_m}, quay {stays_s, swings_s, every_s, blows: so many she takes on one}, care (LordEvent), open_s: so long her own stroke leaves her open, fence_k: what a blow is worth that her blade meets, hangs {at: share of her health, for_s}}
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
var _rope: Dictionary = {}                # {from, to, at, s}: on her way between two quays
var _was_at := Vector3.ZERO
var _hung := -1.0                         # till then she hangs by the edge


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
	_show(live.boss_rec(), "sits")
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
	_show(live.boss_rec(), "gets_up", _until - live.best.sim_time, _until - live.best.sim_time)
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
	if _show_till > 0.0 and now >= _show_till:
		_show(rec, "")
	if live.finished or rec.is_empty():
		if not rec.is_empty() and clip_of(rec) == "pulled_up" and now >= float(rec.show.from) + float(rec.show.s):      # (his hand has her up; then she goes)
			_stands_up(rec)
			_show(rec, "taken_out", 2.5, -1.0, true)
		elif not rec.is_empty() and clip_of(rec) == "taken_out" and now >= float(rec.show.from) + float(rec.show.s):
			rec.corpse_t = SitePostsLive.GONE_T
			_show(rec, "")
		return
	_holds_line(rec)
	if _hangs(rec, now):
		return
	_wades(rec)
	if arriving != "":
		if arriving != "still" and now >= _until:
			_free()
			_hook_at = now + 4.0
		return
	_keeps_on(rec)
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
			by_deed = true
			live._phases([] if owes() else live.fight.on_deed({"turns": turns}), maxi(0, int(rec.hurt_by_slot)))
			by_deed = false
	if live.fight.phase + 1 < live.fight.phases().size() and String(pieces.state.get("wheel", "")) == "runs":
		if not live.points.has("wheel"):
			live.points["wheel"] = {kind = "wheel", cell = _wheel_side()}
	else:
		live.points.erase("wheel")
	if _own == "" and _rope.is_empty():
		_comes_to_it(rec, who, now)
	if _own == "" and not bool(row.get("quays", false)) and (_holds_his_hall(rec, who, now, dt) or _gives_ground(rec, who, now, dt)):
		return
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


## She fences: while her blade is free it meets his. What she has open is what her own stroke leaves her: after it, with her hook in the
## wood, on the rope, by the edge of a quay.
func guard_k() -> float:
	var rec := live.boss_rec()
	var k := super.guard_k()
	if rec.is_empty() or arriving != "" or live.finished or not _rope.is_empty() or float(rec.reel_t) > 0.0:
		return k
	_say_hall("fences")
	_meets_blow(rec)
	return minf(k, float(H.get("fence_k", 1.0)))


func _meets_him() -> bool:
	return true


## Whoever runs after her runs into her next stroke; every third is the chain.
func _comes_again(rec: Dictionary, who: Dictionary, now: float) -> bool:
	if who.is_empty() or live.best.cell_to_world(rec.cell as Vector3).distance_to((who.actor as Node3D).global_position) > _reach(rec) * S + 1.0:
		return false
	_swings += 1
	rec["db_seated"] = true
	live.best._face(rec, (who.actor as Node3D).global_position)
	_begin_own(rec, "cutlass" if _swings % 3 != 0 else "chain", now)
	return true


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


## She has no need of room: the chain from where she stands, and over to another quay at once.
func _own_now(rec: Dictionary, who: Dictionary, now: float) -> bool:
	var own := String(live.fight.phase_row().own)
	if own == "swings_over":
		_perch_until = now
		return false
	if live.best.cell_to_world(rec.cell as Vector3).distance_to((who.actor as Node3D).global_position) > _reach(rec) * S + 1.0 and now - _at_floor < OWN_AFTER_S + 2.0:
		return false
	rec["db_seated"] = true
	live.best._face(rec, (who.actor as Node3D).global_position)
	_begin_own(rec, own, now)
	return true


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
	_saw(st)
	rec["db_seated"] = _perch != ""
	if who.is_empty():
		return
	var a := who.actor as RigActor
	if st != "hook":
		live.best._blow(rec, a, float(((rec.ai as MonsterAI).species_data.get("stats", {}) as Dictionary).get("damage", 12.0)))
		if String(rec.reel_kind) != "staggered":
			rec.reel_t = maxf(float(rec.reel_t), float(H.get("open_s", 1.0)))
			rec.reel_kind = "recover"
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
		_show(rec, "hook_stuck", 0.0, float(rec.reel_t))
		_say_hall("sticks")
		live._cue(live.fight.phase, "hook_sticks")
	rec.reel_kind = "recover"


## The last water: she stands on a quay near him, never on his, for so long, and goes over to another.
func _on_quays(rec: Dictionary, who: Dictionary, now: float) -> void:
	var Q: Dictionary = H.get("quay", {})
	_counts_blows(rec)
	var most := int(Q.get("blows", 0))
	if most > 0 and _bled >= most and _rope.is_empty() and _own == "" and not who.is_empty():      # she does not stand and be hewn at: over to another
		rec.reel_t = 0.0
		_perch_until = now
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
			_bled = 0
			_perch = got
			_perch_until = now + float(Q.get("stays_s", 9.0))
			_next_swing = now + float(Q.get("swings_s", 1.1))
			var m := _middle(got)
			var on := Vector3(m.x, pieces._floor + 16.0, m.z)
			rec.home = on
			_rope = {from = rec.cell, to = on, at = now, s = maxf(float(Q.get("swings_s", 1.1)), 0.1)}
			_saw("swings_over")
			_show(rec, "swings_over", float(_rope.s), float(_rope.s))
			live._cue(live.fight.phase, "swings_over")
	rec["db_seated"] = true
	if not _rope.is_empty():                              # on the rope: a little lift in the middle of the way
		var k := clampf((now - float(_rope.at)) / float(_rope.s), 0.0, 1.0)
		var e := smoothstep(0.0, 1.0, k)
		rec.cell = (_rope.from as Vector3).lerp(_rope.to, e) + Vector3(0.0, sin(k * PI) * 6.0, 0.0)
		var way := ((_rope.to as Vector3) - (_rope.from as Vector3)) * Vector3(1, 0, 1)
		if way.length() > 1.0:
			rec.yaw = atan2(way.x, way.z)
		if k >= 1.0:
			_rope = {}
		return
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


## In the water she wades: only while she goes, for it is shown before her signs and her blows.
func _wades(rec: Dictionary) -> void:
	var at := (rec.cell as Vector3) * Vector3(1, 0, 1)
	var goes := tide.y > 0.25 and _perch == "" and float(rec.hold_t) <= 0.0 and float(rec.reel_t) <= 0.0 and (rec.ai as MonsterAI).state != &"telegraph" and at.distance_to(_was_at) > 0.02
	_was_at = at
	if goes != (clip_of(rec) == "wades") and (goes and clip_of(rec) == "" or not goes):
		_show(rec, "wades" if goes else "")


## Near her end, on the last water, she misses the quay: she has it by the edge with one hand, for so long. Who gives her his hand has
## spared her; who strikes has slain her; and if nobody does either she has herself up again.
func _hangs(rec: Dictionary, now: float) -> bool:
	var G: Dictionary = H.get("hangs", {})
	var ai := rec.ai as MonsterAI
	if _hung < 0.0 and not G.is_empty() and not owes() and _perch != "" and _rope.is_empty() and ai.hp <= ai.max_hp * float(G.get("at", 0.15)):
		_hung = now + float(G.get("for_s", 9.0))
		rec.erase("hp_floor")                    # (there she can be slain as well as spared: it waits until she owes nothing)
		_own = ""
		rec.hold_t = 0.0
		var b := LordPieces._box(pieces.specs[_perch])
		var c := pieces.beside(Vector3((rec.cell as Vector3).x, pieces._floor, (rec.cell as Vector3).z), b)
		if c.is_finite():
			rec.cell = Vector3(c.x, _quay_top(_perch) - PersonActs.EDGE_H / S, c.z)      # (her hands are on the edge, whatever the water does)
			live.best._face(rec, live.best.cell_to_world(_middle(_perch)))
		_show(rec, "hangs")
		_say_hall("hangs")
		live._cue(live.fight.phase, "hangs")
	if _hung < now and clip_of(rec) == "hangs":           # nobody did either: she has herself up again, over the edge
		_show(rec, "pulled_up", PULLS_S)
		_up_at = now + PULLS_S
	if _up_at > 0.0 and now >= _up_at:                    # (she stands where the clip has carried her, and not before it has)
		_up_at = -1.0
		_stands_up(rec)
		_show(rec, "")
		rec.reel_t = 0.0
		_perch_until = now                                # and over to another
	if _hung < now and _up_at < 0.0:
		return false
	rec["db_seated"] = true
	rec.reel_t = maxf(float(rec.reel_t), 0.2)
	rec.reel_kind = "staggered"
	return true


const PULLS_S := 1.6                     # so long she takes to come up over the edge
const GOES_UNDER_S := 2.4
var _up_at := -1.0

func _quay_top(id: String) -> float:
	return float(pieces._floor + int((pieces.specs[id] as Dictionary).get("high", 16)))


## Hangs she by the edge now, or is on her way up over it?
func _by_the_edge(rec: Dictionary) -> bool:
	return clip_of(rec) in ["hangs", "pulled_up"]


## Where the clip has left her: up on the quay.
func _stands_up(rec: Dictionary) -> void:
	var at := PersonActs.placed(Transform3D(Basis(Vector3.UP, float(rec.yaw)), rec.cell as Vector3 * S), &"pulled_up", 1.0).origin / S
	rec.cell = Vector3(at.x, _quay_top(_perch) if _perch != "" else at.y, at.z)


## How far off and how high her hook has caught, and how high over her feet the rope of her swing hangs from: [reach_m, caught_up_m, roof_m].
func line_of(rec: Dictionary) -> Array:
	var me := rec.cell as Vector3
	var to: Vector3 = _hooked.at if _hooked.has("at") else me
	return [((to - me) * Vector3(1, 0, 1)).length() * S, (to.y - me.y) * S, maxf(2.4, (float(pieces._floor + pieces._ceil) - me.y) * S)]


func _holds_line(rec: Dictionary) -> void:
	var who := rec.get("person") as PersonFoe
	if who == null or who.line == null:
		return
	var l := line_of(rec)
	if _hooked.has("at"):
		who.line.reach_m = l[0]
		who.line.caught_up_m = l[1]
	who.line.roof_m = l[2]


func end_open(id: String) -> bool:
	return id != "take_her_hand" or (H.get("hangs", {}) as Dictionary).is_empty() or _hung >= live.best.sim_time


func let_go(_result: String) -> void:
	var rec := live.boss_rec()
	live.points.erase("wheel")
	_lay_water()
	tide.mps = float(H.get("falls_mps", 0.5))
	tide.to = 0.0
	var hung := _by_the_edge(rec)
	_show(rec, "")
	if _hung > 0.0 and _drawn_as(rec, "taken_out"):
		if hung:
			_show(rec, "pulled_up", PULLS_S, -1.0, true)
		else:
			_show(rec, "taken_out", 2.5, -1.0, true)


func phase_began(rec: Dictionary) -> void:
	_landing = ""
	_show(rec, "")
	_new_part(rec)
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
	var hung := _by_the_edge(rec)
	if (rec.cell as Vector3).y > pieces._floor + 8.0:         # she goes in beside the quay
		var c := pieces.beside(Vector3((rec.cell as Vector3).x, pieces._floor, (rec.cell as Vector3).z), LordPieces._box(pieces.specs[_perch])) if _perch != "" else Vector3.INF
		if c.is_finite():
			rec.cell = c
	if hung:
		_show(rec, "lets_go", GOES_UNDER_S, -1.0, true)      # (her hands come off the edge: that sinks her by itself)
	else:
		_show(rec, "sinks", 3.0, -1.0, true)
	_say_hall("ebbs")
	write()

extends LordEvent
## A king who is still on his way to his grave: four bearers carry him, and dead men who carry a king do not step into firelight.
##   every bowl that burns is a ring he cannot come into; whoever stands in it is out of his reach
##   his bearers shy at its edge, and for that while he is open; then he leans out and sweeps the bowl out, low, past the bier's side: no
##   guard holds it, and whoever is behind the bowl or out of its reach is not touched. That bowl stays out
##   the blade goes out over the bowl and comes back: one roll is not enough for it, the far side of the bowl is
##   while his bearers stand they take the most of every blow (carried_k); only when they shy, when he leans out, after his sweep or with
##   his blade turned aside is he open: a pause between two strokes is none
##   when nobody draws him to a fire he goes to the nearest and sweeps it out by himself: the lights grow fewer
##   then he puts out the rest (LordBowls' dark), and they are kindled from the smallest to the tallest, as everywhere in that place
##   the last of them, or blows enough, and the bearers are bones: the bier comes down, and he fights on from where it lies, low
##   hall {needs "bier" (a word of the place's `lord`), play "bier", ring_m, arrival {near, up_s, again_s},
##         snuff {shy_s, every_s, go_s, mps, open_s}, down {arm_m, arm_s, arm_k}}; a phase's `light`: his bearers still shy and he still sweeps
## Everything goes by the fight's clock; the body's clips are only shown (data/creatures/boss_last_procession.json).

const STROKE := "snuff"

var doing := ""                          # "" | "go" | "shy" | "snuff" | "back"
var bier_down := false
var _at := -1                            # the bowl he is at
var _floor := 0.0
var _bowls: Array[Vector3] = []
var _next := 0.0
var _open_until := -1.0                  # after his sweep he hangs over the side
var _rest := Vector3.INF                 # where the bier lies
var _far_s := 0.0                        # nobody has been within his reach for so long
var _moved := Vector3.INF
var _wears := ""
var _wears_till := -1.0
var _blow := ""                          # the low blow now on him
static var planted_dark_bearers := false # (test: they step into the light as anybody)


func lay(saved: Dictionary, _drawn: bool) -> void:
	var rm: Dictionary = (live.built.rooms as Dictionary)[String(live.card.room)]
	_floor = float(int(rm.floor_y) - int((live.built.get("origin", Vector3i.ZERO) as Vector3i).y))
	for p: Dictionary in LordBowls.bowls_in(LordBowls.of(live.plan)):
		_bowls.append(Vector3(float(p.at[0]), _floor, float(p.at[1])))
	var b := live._bowls()
	for i: String in String(saved.get("out", "")).split("-", false):
		if b != null:
			b.put_out(int(i))


func _waits(_saved: Dictionary) -> void:
	arriving = "still"
	var rec := live.boss_rec()
	rec["db_seated"] = true
	_wear(rec, "lain")


## In the middle of the fight again: in his last part the bier lies where he is.
func _goes_on(_saved: Dictionary) -> void:
	if live.fight.phase >= 2:
		_comes_down(live.boss_rec(), 0.0)


func begin(who: Dictionary) -> void:
	if arriving != "still":
		return
	var rec := live.boss_rec()
	var A: Dictionary = H.get("arrival", {})
	arriving = "up"
	var s := float(A.get("again_s" if seen_before else "up_s", 2.4))
	_until = live.best.sim_time + s
	rec["db_seated"] = true
	_wear(rec, "sits_up", s)
	if not who.is_empty():
		live.best._face(rec, (who.actor as Node3D).global_position)
	_say_hall("arrives")
	live._cue(0, "arrival")
	write()


func struck() -> void:
	if arriving == "still":
		begin({})
	if arriving == "up":
		_until = minf(_until, live.best.sim_time + 0.4)
	elif not bier_down and guard_k() < 1.0:
		_say_hall("catch")


func _free() -> void:
	super._free()
	_next = live.best.sim_time + 6.0
	_wear(live.boss_rec(), "")


func _own_tags() -> Array:
	var b := live._bowls()
	var out := PackedStringArray()
	for i: int in (b.gone.keys() if b != null else []):
		out.append(str(i))
	out.sort()
	return ["out=" + "-".join(out)] if not out.is_empty() else []


# ------------------------------------------------------------------ the light

func _ring() -> float:
	return float(H.get("ring_m", 2.2)) / S


## The burning bowl in whose ring `c` is, or nearest to being (`more` cells outside it); -1: none.
func light_at(c: Vector3, more := 0.0) -> int:
	var b := live._bowls()
	var got := -1
	var bd := _ring() + more
	for i in _bowls.size():
		var d := Vector2(c.x - _bowls[i].x, c.z - _bowls[i].z).length()
		if b != null and b.burns(i) and d < bd:
			bd = d
			got = i
	return got


## His bearers do not step into the light: he is set back to its edge.
func _keep_out(rec: Dictionary) -> void:
	if bier_down or planted_dark_bearers:
		return
	var i := light_at(rec.cell as Vector3)
	if i < 0:
		return
	var off := ((rec.cell as Vector3) - _bowls[i]) * Vector3(1, 0, 1)
	off = off.normalized() if off.length() > 0.5 else Vector3(1, 0, 0)
	var to := _bowls[i] + off * (_ring() + 0.5)
	to.y = (rec.cell as Vector3).y
	rec.cell = live.best._move_clamped(rec, rec.cell, to)


func _near_bowl(rec: Dictionary) -> int:
	return light_at(rec.cell as Vector3, 1.0e6)


func tick(rec: Dictionary, who: Dictionary, now: float) -> void:
	var dt := clampf(now - _was, 0.0, 0.2) if _was > 0.0 else 0.0
	_was = now
	if live.finished:
		return
	if arriving == "up" and now >= _until:
		_free()
	if arriving != "":
		return
	_keeps_on(rec)
	_lets_go(rec, who, doing != "")
	if bier_down:
		rec.cell = _rest
		_far(rec, who, dt)
		_low_pose(rec, now)
		_comes_to_it(rec, who, now)
		return
	_keep_out(rec)
	# the last bowl of his dark was kindled by hand: that is the end of the bearers
	if live.fight.phase == 1 and live.bowls != null and live.bowls.by_hand and float(rec.reel_t) < 0.6:
		live.bowls.by_hand = false
		by_deed = true
		live._phases(live.fight.on_deed({"bowls": 1}), maxi(0, int(rec.get("hurt_by_slot", 0))))
		by_deed = false
		write()
		return
	if doing != "":
		_does(rec, who, now, dt)
		return
	_pose(rec)
	if who.is_empty():
		return
	# at the edge of the light a man stands in they shy before anything else, as soon as his arm is down (else he only struck at the air there)
	var i := light_at(live.best.world_to_cell((who.actor as Node3D).global_position)) if bool(live.fight.phase_row().get("light", false)) else -1
	if i >= 0 and not planted_dark_bearers and float(rec.hold_t) <= 0.0 and String(rec.reel_kind) != "staggered" and light_at(rec.cell as Vector3, 1.9 / S) == i:
		if light_at(rec.cell as Vector3, 0.9 / S) == i:
			_shies(rec, i, now)
		else:
			rec.reel_t = 0.0
			_goes_to(rec, i, now)                  # (the last steps to its edge: his arm would only meet the air from here)
		return
	if not _can(rec):
		return
	if not bool(live.fight.phase_row().get("light", false)):
		_comes_to_it(rec, who, now)
	elif now >= _next and _near_bowl(rec) >= 0 or _comes_to_it(rec, who, now):
		if doing == "":
			_goes_to(rec, _near_bowl(rec), now)


func _can(rec: Dictionary) -> bool:
	return _between(rec)


## What he owes in this part (LordEvent): a fire swept out. With none burning he owes nothing.
func owes() -> bool:
	return super.owes() and (not bool(live.fight.phase_row().get("light", false)) or _near_bowl(live.boss_rec()) >= 0)


func _own_now(rec: Dictionary, who: Dictionary, now: float) -> bool:
	if not bool(live.fight.phase_row().get("light", false)):
		return super._own_now(rec, who, now)
	_goes_to(rec, _near_bowl(rec), now)
	return doing != ""


func _goes_to(rec: Dictionary, i: int, now: float) -> void:
	if i < 0 or live.best.paths == null:
		return
	_at = i
	_leaves_it(rec)
	doing = "go"
	_until = now + float(_snuff().get("go_s", 5.0))
	var to := _bowls[i] + (((rec.cell as Vector3) - _bowls[i]) * Vector3(1, 0, 1)).normalized() * (_ring() + 6.0)
	to.y = (rec.cell as Vector3).y
	_way = {way = live.best.paths.way(rec.cell, to, live.best._wide(rec)), i = 0}
	rec["db_seated"] = true


func _shies(rec: Dictionary, i: int, now: float) -> void:
	_at = i
	_leaves_it(rec)
	doing = "shy"
	var s := float(_snuff().get("shy_s", 1.7))
	_until = now + s
	rec["db_seated"] = true
	rec.reel_t = s
	rec.reel_kind = "recover"
	live.best._face(rec, live.best.cell_to_world(_bowls[i]))
	_wear(rec, "shy")
	_say_hall("shies")
	live._cue(live.fight.phase, "shies")


func _sweeps(rec: Dictionary, now: float) -> void:
	doing = "snuff"
	_at_stone = true                         # (it is meant for the bowl: he does not turn after the hero)
	rec["db_seated"] = true
	rec.reel_t = 0.0
	live.best._face(rec, live.best.cell_to_world(_bowls[_at]))
	_wind_up(rec, STROKE, now)
	_until = now + float(rec.hold_t)
	_wear(rec, "rear2", float(rec.hold_t))


func _snuff() -> Dictionary:
	return H.get("snuff", {})


func _does(rec: Dictionary, who: Dictionary, now: float, dt: float) -> void:
	var b := live._bowls()
	if String(rec.reel_kind) == "staggered" and float(rec.reel_t) > 0.0 or b == null or doing != "back" and not b.burns(_at):      # struck out of it, or there is nothing left to put out
		_lets_be(rec)
		return
	match doing:
		"go":
			_pose(rec)
			if light_at(rec.cell as Vector3, 0.9 / S) == _at:
				if not who.is_empty() and light_at(live.best.world_to_cell((who.actor as Node3D).global_position)) == _at:
					_shies(rec, _at, now)
				else:
					_sweeps(rec, now)
			elif now >= _until:
				_lets_be(rec)
			else:
				live.best._face(rec, live.best.cell_to_world(_bowls[_at]))
				_goes(rec, _way, float(_snuff().get("mps", 2.6)), dt)
				_keep_out(rec)
		"shy":
			if now >= _until:
				_sweeps(rec, now)
		"snuff":
			if now < _until:
				return
			b.put_out(_at)
			_saw(STROKE)
			_hits_all(rec)
			live._cue(live.fight.phase, "bowl_out")
			_say_hall("bowl_out")
			_wear(rec, "strike2", 0.55)
			doing = "back"
			_until = now + float(_snuff().get("back_s", 0.6))
			rec.hold_t = float(_snuff().get("back_s", 0.6))
			write()
		"back":
			if now < _until:
				return
			_hits_all(rec)
			_lets_be(rec)
			_wear(rec, "strike2", 0.55)
			rec.reel_t = maxf(float(rec.reel_t), float(_snuff().get("open_s", 1.2)))
			_open_until = now + float(rec.reel_t)
			rec.reel_kind = "recover"


func _hits_all(rec: Dictionary) -> void:
	for row: Dictionary in live.best._rows:
		var a := row.get("actor") as RigActor
		if a != null and is_instance_valid(a) and not a.is_down() and not bool(row.get("untouchable", false)):
			_strikes_himself(rec, row, STROKE)


func _lets_be(rec: Dictionary) -> void:
	if doing in ["snuff", "back", "shy"]:
		rec.hold_t = 0.0
	doing = ""
	_at = -1
	_forced = false
	_landing = ""
	_at_stone = false
	_next = live.best.sim_time + float(_snuff().get("every_s", 11.0))
	rec["db_seated"] = false
	_wear(rec, "")


# ------------------------------------------------------------------ the bier comes down

func starts_at_once() -> bool:
	return live.fight.phase >= 2


func phase_began(rec: Dictionary) -> void:
	if arriving != "":
		_free()
	_lets_be(rec)
	_new_part(rec)
	if live.fight.phase >= 2 and not bier_down:
		if live.bowls != null and live.bowls.until >= 0.0:      # (he lost the last of them by blows: his dark goes with them)
			live._bowls_burn(live.best.sim_time, "")
		_comes_down(rec, 1.5)
	write()


func _comes_down(rec: Dictionary, s: float) -> void:
	bier_down = true
	_rest = rec.cell
	if s > 0.0:
		_wear(rec, "down", s)
		rec.reel_t = s + float((H.get("down", {}) as Dictionary).get("open_s", 1.0))
		rec.reel_kind = "staggered"
		live._cue(live.fight.phase, "bier_down")


## Nobody stands off and shoots at one who cannot come: with nobody in reach he has his arm before his face.
func _far(rec: Dictionary, who: Dictionary, dt: float) -> void:
	var D: Dictionary = H.get("down", {})
	var far := not who.is_empty() and live.best.cell_to_world(rec.cell as Vector3).distance_to((who.actor as Node3D).global_position) > float(D.get("arm_m", 4.5))
	_far_s = _far_s + dt if far else 0.0
	if _far_s > float(D.get("arm_s", 2.0)):
		_say_hall("arm")


func guard_k() -> float:
	var D: Dictionary = H.get("down", {})
	if bier_down:
		return float(D.get("arm_k", 0.3)) if _far_s > float(D.get("arm_s", 2.0)) else 1.0
	if doing == "shy":                                     # (he sways and has to hold on: every blow finds him whole)
		return float(_snuff().get("shy_k", 1.0))
	var rec := live.boss_rec()
	var open := arriving != "" or float(rec.hold_t) > 0.0 or live.best.sim_time < _open_until or float(rec.reel_t) > 0.0 and String(rec.reel_kind) == "staggered"
	return 1.0 if open else float(H.get("carried_k", 1.0))


func ended(rec: Dictionary) -> void:
	doing = ""
	rec["db_seated"] = false
	_wear(rec, "")


# ------------------------------------------------------------------ what he looks like meanwhile

## The clip he wears; the same one is not begun again.
func _wear(rec: Dictionary, clip: String, s := 0.0) -> void:
	if clip == _wears and s <= 0.0:
		return
	_wears = clip
	_wears_till = live.best.sim_time + s if s > 0.0 else -1.0
	_show(rec, clip, s)


## Carried: as his body's own poses are; from his second part on the bier hangs askew between the bearers who are left.
func _pose(rec: Dictionary) -> void:
	var now := live.best.sim_time
	var at := rec.cell as Vector3
	var goes := _moved.is_finite() and at.distance_to(_moved) > 0.02
	_moved = at
	if _wears_till > now:
		return
	if live.fight.phase < 1 or float(rec.hold_t) > 0.0 or float(rec.reel_t) > 0.0 or (rec.ai as MonsterAI).state != &"stalk" and not goes:
		_wear(rec, "")
	else:
		_wear(rec, "askew_walk" if goes else "askew")


func _low_pose(rec: Dictionary, now: float) -> void:
	var on := float(rec.hold_t) > 0.0
	if on and _blow == "":
		_blow = "2" if bool(rec.get("blow_low", false)) else "1"
		_wear(rec, "low_rear" + ("2" if _blow == "2" else ""), float(rec.hold_t))
	elif not on and _blow != "":
		_wear(rec, "low_strike" + ("2" if _blow == "2" else ""), 0.48)
		_blow = ""
	elif not on and now >= _wears_till and float(rec.reel_t) <= 0.0:
		_wear(rec, "low")

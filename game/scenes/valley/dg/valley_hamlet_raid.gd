class_name ValleyHamletRaid
extends RefCounted
## Lane DG alive: the raid seen (docs/cloud/dg/HAMLET.md "The raid seen"). The Chronicle decides that robbers or soldiers
## fall on the player's place and what they take (chronicle/src/places.cpp, EK_PLACE_RAIDED); this is that same raid while
## it lasts, for whoever is there or comes in time. Men of the encounters' own (ValleyCombatEncounters.
## spawn_battle_fighter: body, arms, brain, loot) come in from the road, some to the store and one with a torch to a
## wall. They fight whoever comes near them, run when they have had enough, and go with what they carry.
## Beasts come the same way, out of the open country instead of off the road: wolves of the encounters' own, a pack for
## themselves (spawn_battle_beast). They break off as every pack does when enough of them are hurt.
##   What a carrier had is kept when he falls or runs. The share kept goes back to the Chronicle once (PLA_ANSWER), so
##   the store there and what was seen here say the same. Nobody there, or nobody stopped: it stays as the Chronicle told.
## One raid at a time a slot. Saved (ValleyHamletSave): the raid's number, hour and who, so a journey left in the middle
## of one finds them still there. Numbers: data/ai/player_hamlet.json "raid".

signal began(slot: int, men: int)
signal ended(slot: int, kept_permille: int)

const SIDE := "b"
const EVENT_TYPE := 9                  # the Chronicle's T_EVENT: its ids carry their kind in the top byte
const BEASTS := 4
const MET: Array[int] = [2, 3, BEASTS]      # CaravanHazard war, bandits, beasts: a storm is told, not met
const PACK_ROLES: Array[String] = ["wolf_alpha", "wolf_runner", "wolf_stalker"]

## Tests only: the rule of this name does not hold.
static var planted: StringName = &""

var hamlet: ValleyHamlet = null
var stand: ValleyHamletStand = null    # the settlers who come out to him
var live: Dictionary = {}              # {slot, event, tick, who, men: [{id, job, share, goal, out, state: due | in | out | away | beaten}], kept, lit}
var _due: Array[Callable] = []        # bodies still to be made, one a frame; each says whether it stands
var last_who := 0                     # who came last: what is told of it when they are gone
var _look := 0.0


func _init(p_hamlet: ValleyHamlet) -> void:
	var zzt := Time.get_ticks_usec()
	hamlet = p_hamlet
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _init:37")
	stand = ValleyHamletStand.new(p_hamlet)


static func num(key: String) -> float:
	var zzt := Time.get_ticks_usec()
	return float((ValleyHamlet.data().get("raid", {}) as Dictionary).get(key, 0.0))


## The raid the slot still has to answer, {} none: {event (serial), tick, who}.
func open_for(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var rec: Dictionary = hamlet.state.get(slot, {})
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd open_for:47")
	if int(rec.get("raid_event", 0)) == 0:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd open_for:49")
	if hamlet._now() - int(rec["raid_tick"]) > int(num("lasts_min")):
		forget(slot)
		return {}
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd open_for:52")
	return {"event": int(rec["raid_event"]), "tick": int(rec["raid_tick"]), "who": int(rec["raid_who"])}


## The Chronicle has told of a raid (ValleyHamlet.tell_news). True when it can be met, and he is told that instead.
func told(slot: int, ev: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var who := int(ev.get("subkind", 0))
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd told:58")
	if not (who in MET) or hamlet._now() - int(ev["tick"]) > int(num("lasts_min")):
		return false
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd told:60")
	var rec: Dictionary = hamlet.state[slot]
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd told:61")
	rec["raid_event"] = int(ev["id"]) & 0xFFFFFFFF
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd told:62")
	rec["raid_tick"] = int(ev["tick"])
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd told:63")
	rec["raid_who"] = who
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd told:64")
	return _dist(slot) < num("hear_m")


func forget(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var rec: Dictionary = hamlet.state.get(slot, {})
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd forget:69")
	for k: String in ["raid_event", "raid_tick", "raid_who"]:
		if rec.has(k):
			rec[k] = 0


func on_now(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return not live.is_empty() and int(live["slot"]) == slot


func _encounters() -> ValleyCombatEncounters:
	var zzt := Time.get_ticks_usec()
	var e: Variant = hamlet.host.get(&"combat_encounters") if hamlet.host != null else null
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _encounters:80")
	return e as ValleyCombatEncounters if e is ValleyCombatEncounters and is_instance_valid(e) else null


func _hero() -> RigActor:
	var zzt := Time.get_ticks_usec()
	var a: Variant = hamlet.host.get(&"player_actor") if hamlet.host != null else null
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _hero:85")
	return a as RigActor if a is RigActor and is_instance_valid(a) else null


## How far the player is from the hearth of the slot's place; INF away in another valley or under the ground.
func _dist(slot: int) -> float:
	var zzt := Time.get_ticks_usec()
	var h := _hero()
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _dist:91")
	if h == null or hamlet.world == null or slot != hamlet._slot() or not hamlet._in_this_valley(slot) or ValleyWorld.in_dungeon(h.global_position):
		return INF
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _dist:93")
	var f := hamlet._hearth_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _dist:94")
	return Vector2(h.global_position.x - f.x, h.global_position.z - f.z).length()


# ------------------------------------------------------------------ each frame

func tick(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if hamlet.host == null or hamlet.world == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd tick:102")
	if live.is_empty():
		_look -= dt
		if _look > 0.0:
			return
		_look = 1.0
		var slot := hamlet._slot()
		if _dist(slot) < num("see_m"):
			var o := open_for(slot)
			if not o.is_empty():
				_come(slot, o)
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd tick:113")
	_run(dt)


func _come(slot: int, o: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var enc := _encounters()
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _come:118")
	var p := hamlet.place(slot)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _come:119")
	if enc == null or p.is_empty() or planted == &"nobody_comes":
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _come:121")
	var fire := hamlet._hearth_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _come:122")
	var war := int(o["who"]) == 2
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _come:123")
	var n := clampi(int(num("men")) + int(float(p["population"]) / num("souls_a_man")), 2, int(num("men_max")))
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _come:124")
	var from := _road_side(fire, num("from_m"))
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _come:125")
	var side := Vector2(from.y - fire.z, fire.x - from.x).normalized()
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _come:126")
	var men: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _come:127")
	last_who = int(o["who"])
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _come:128")
	if last_who == BEASTS:
		_beasts_come(slot, o, p, enc, fire)
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _come:131")
	var store := _store(slot, fire)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _come:132")
	var wall := _wall_for_torch(slot, fire)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _come:133")
	var carriers := 0
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _come:134")
	for i in n:
		var torch := i == n - 1 and n >= 3 and int(wall.get("id", 0)) != 0
		carriers += 0 if torch else 1
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _come:137")
	var given := 0
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _come:138")
	var kits: Dictionary = WildEncounterDirector.doc().get("fighter_kits", {})
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _come:139")
	var d := ValleyHamlet.data().get("raid", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _come:140")
	for i2 in n:
		var torch2 := i2 == n - 1 and n >= 3 and int(wall.get("id", 0)) != 0
		var at2 := WalkRound.outside(from + side * (float(i2) - float(n - 1) * 0.5) * 1.7)
		var goal: Vector2 = wall["at"] if torch2 else WalkRound.outside(store + Vector2.from_angle(TAU * float(i2) / float(n)) * 1.1)
		var brain := "bandit_cleaver" if i2 % 4 == 2 else "bandit_skirmisher"
		var at := Vector3(at2.x, hamlet.world.ground_y_at(at2.x, at2.y), at2.y)
		var id := "raid_%d_%d_%d" % [slot, int(o["event"]), i2]
		var spec: Dictionary = (kits.get(brain, {}) as Dictionary).duplicate()
		spec.merge({"id": id, "display_name": String(d["name_war" if war else "name_robber"]), "kind": "bandit", "faction": "raiders",
			"role": &"guard" if war else &"bandit", "gear_kit": &"sergeant" if war else &"outlaw", "hostile": true, "pos": at,
			"patrol_points": [Vector3(goal.x, at.y, goal.y)], "person_seed": int(o["event"]) * 31 + i2, "loot_index": 0, "with_trail": false,
			"side": SIDE, "friendly": false, "brain_id": brain}, true)
		_due.append(_body.bind(spec))
		var share := 0
		if not torch2:
			share = 1000 * (given + 1) / carriers - 1000 * given / carriers
			given += 1
		men.append({"id": id, "job": "torch" if torch2 else "carry", "share": share, "goal": goal, "out": at2, "t": 0.0, "state": "due", "wall": int(wall.get("id", 0)) if torch2 else 0})
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _come:158")
	live = {"slot": slot, "event": int(o["event"]), "tick": int(o["tick"]), "who": int(o["who"]), "men": men, "kept": 0, "lit": false}
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _come:159")
	hamlet._toast(ValleyHamlet.word("raid_there_war" if war else "raid_there", {"place": p["name"], "n": men.size()}))
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _come:160")
	began.emit(slot, men.size())


## One man's body on the field, where his `spec` says. False when there is no field.
func _body(spec: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var f := _encounters().spawn_battle_fighter(spec)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _body:166")
	if f.is_empty():
		return false
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _body:168")
	f["state"] = "patrol"
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _body:169")
	f["home_pos"] = spec["pos"]
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _body:170")
	return true


func _beast_body(id: String, as_id: String, pack: String, at: Vector3, fire: Vector3) -> bool:
	var zzt := Time.get_ticks_usec()
	return not _encounters().spawn_battle_beast(id, as_id, pack, at, fire, String((ValleyHamlet.data()["raid"] as Dictionary)["name_beast"])).is_empty()


## The next of those still to come. A body is the dear part of a raid, so there is one a frame at most.
func _next_body() -> void:
	var zzt := Time.get_ticks_usec()
	if _due.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _next_body:181")
	var stands := bool((_due.pop_front() as Callable).call())
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _next_body:182")
	for m: Dictionary in live["men"]:
		if String(m["state"]) == "due":
			m["state"] = "in" if stands else "away"
			return


## The pack: to the store by night and day, a share of what the Chronicle says is gone in each mouth.
func _beasts_come(slot: int, o: Dictionary, p: Dictionary, enc: ValleyCombatEncounters, fire: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	var n := clampi(int(num("beasts")) + int(float(p["population"]) / num("souls_a_man")), 2, int(num("beasts_max")))
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _beasts_come:191")
	var from := _road_side(fire, num("from_m"), true)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _beasts_come:192")
	var side := Vector2(from.y - fire.z, fire.x - from.x).normalized()
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _beasts_come:193")
	var store := _store(slot, fire)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _beasts_come:194")
	var men: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _beasts_come:195")
	var pack := "place:%d" % int(o["event"])
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _beasts_come:196")
	for w: Dictionary in enc._wolves.duplicate():      # the dead of a raid before this one
		if String(w.get("pack", "")).begins_with("place:") and String(w["pack"]) != pack:
			enc.remove_battle_beast(String(w["id"]))
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _beasts_come:199")
	for i in n:
		var q := WalkRound.outside(from + side * (float(i) - float(n - 1) * 0.5) * 2.2)
		var id := "raid_%d_%d_%d" % [slot, int(o["event"]), i]
		_due.append(_beast_body.bind(id, PACK_ROLES[i if i < PACK_ROLES.size() else 1], pack, Vector3(q.x, hamlet.world.ground_y_at(q.x, q.y), q.y), fire))
		men.append({"id": id, "job": "carry", "share": 1000 * (i + 1) / n - 1000 * i / n, "goal": WalkRound.outside(store + Vector2.from_angle(TAU * float(i) / float(n)) * 1.3),
			"out": q, "t": 0.0, "state": "due", "wall": 0})
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _beasts_come:205")
	live = {"slot": slot, "event": int(o["event"]), "tick": int(o["tick"]), "who": BEASTS, "men": men, "kept": 0, "lit": false, "off_t": 0.0}
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _beasts_come:206")
	hamlet._toast(ValleyHamlet.word("raid_there_beasts", {"place": p["name"], "n": men.size()}))
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _beasts_come:207")
	began.emit(slot, men.size())


func _run(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var enc := _encounters()
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _run:212")
	var slot := int(live["slot"])
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _run:213")
	var hero := _hero()
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _run:214")
	if enc == null or hero == null or _dist(slot) > num("left_m"):
		_end()                                   # he went away: they get away with what they have
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _run:217")
	_next_body()
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _run:218")
	var down := hero.is_down()
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _run:219")
	stand.tick(enc, slot, live["men"], _dist(slot), dt)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _run:220")
	var fire := hamlet._hearth_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _run:221")
	var busy := false
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _run:222")
	var running := false
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _run:223")
	for m: Dictionary in live["men"]:
		if String(m["state"]) == "due":
			busy = true
			continue
		var f: Dictionary = enc._targets_by_id.get(String(m["id"]), {})
		if String(m["state"]) == "beaten" and f.has("pack") and bool(f["alive"]) and Vector2((f["pos"] as Vector3).x, (f["pos"] as Vector3).z).distance_to(m["out"]) > 4.0:
			running = true                        # driven off: seen to run for the wood
		if String(m["state"]) in ["beaten", "away"]:
			continue
		if f.is_empty():
			m["state"] = "away"
			continue
		var pos := Vector2((f["pos"] as Vector3).x, (f["pos"] as Vector3).z)
		if not bool(f["alive"]) or String(f["state"]) == "flee" or (bool(f.get("driven", false)) and planted != &"never_driven"):
			m["state"] = "beaten"                 # what he had in the sack lies where he dropped it
			live["kept"] = int(live["kept"]) + (int(m["share"]) if planted != &"nothing_kept" else 0)
			if bool(f["alive"]):
				f["home_pos"] = Vector3((m["out"] as Vector2).x, 0.0, (m["out"] as Vector2).y)
			continue
		busy = true
		if down and bool(f["aggro"]):             # he lies there: they have what they came for to see to
			f["aggro"] = false
			f["state"] = "patrol"
		if bool(f["aggro"]):
			continue
		_task(m, f, pos, dt, fire)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _run:249")
	if not busy:
		live["off_t"] = float(live.get("off_t", 0.0)) + dt
		if not running or float(live["off_t"]) > num("off_s"):
			_end()


## One man's errand, while nobody hinders him.
func _task(m: Dictionary, f: Dictionary, pos: Vector2, dt: float, fire: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	var goal: Vector2 = m["goal"] if String(m["state"]) == "in" else m["out"]
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _task:258")
	f["patrol_points"] = [Vector3(goal.x, fire.y, goal.y)] as Array[Vector3]
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _task:259")
	f["patrol_idx"] = 0
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _task:260")
	if not (String(f["state"]) in ["patrol", "idle"]):
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _task:262")
	f["state"] = "patrol"
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _task:263")
	if pos.distance_to(goal) > num("at_m"):
		_step(f, pos, goal, dt)
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _task:266")
	if String(m["state"]) == "out":
		m["state"] = "away"
		_take_off(_encounters(), String(m["id"]))
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _task:270")
	m["t"] = float(m["t"]) + dt
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _task:271")
	f["yaw"] = PathWalk.turn(float(f["yaw"]), atan2(fire.x - pos.x, fire.z - pos.y), dt)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _task:272")
	if String(m["job"]) == "torch":
		if float(m["t"]) >= num("torch_s"):
			live["lit"] = ValleyWorks.of(hamlet.host).fire.set_alight(int(live["slot"]), int(m["wall"])) or bool(live["lit"])
			m["state"] = "out"
	elif float(m["t"]) >= num("take_s"):
		m["state"] = "out"


## Robbers go at a run where a camp's man on his round strolls: what the encounters' own patrol step leaves out.
func _step(f: Dictionary, pos: Vector2, goal: Vector2, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var walk := WalkRound.of(f, not f.has("pack"))
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _step:283")
	var way := walk.aim(pos, goal, 0.0)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _step:284")
	var to := pos.move_toward(way, num("run_mps" if not f.has("pack") else "beast_mps") * dt)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _step:285")
	var y := (f["pos"] as Vector3).y
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _step:286")
	var q := walk.next(Vector3(pos.x, y, pos.y), Vector3(to.x, y, to.y), dt, Vector3(goal.x, y, goal.y))
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _step:287")
	q.y = HandBars.height(y, hamlet.world.ground_y_at(q.x, q.z), Vector2(q.x, q.z), dt)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _step:288")
	f["pos"] = q


# ------------------------------------------------------------------ how it went

func _end() -> void:
	var zzt := Time.get_ticks_usec()
	var slot := int(live["slot"])
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _end:295")
	var kept := clampi(int(live["kept"]), 0, 1000)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _end:296")
	var event := int(live["event"])
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _end:297")
	var lit := bool(live["lit"])
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _end:298")
	var enc := _encounters()
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _end:299")
	stand.clear(enc)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _end:300")
	for m: Dictionary in live["men"]:
		if enc != null:
			var f: Dictionary = enc._targets_by_id.get(String(m["id"]), {})
			if not f.is_empty() and (bool(f["alive"]) or _dist(slot) > num("left_m")):
				_take_off(enc, String(m["id"]))      # the dead lie where they fell until he has gone
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _end:305")
	live = {}
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _end:306")
	_due.clear()
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _end:307")
	forget(slot)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _end:308")
	if kept > 0:
		var r := hamlet.act(slot, ValleyHamlet.ACT_ANSWER, PackedInt64Array([(EVENT_TYPE << 56) | event, kept]))
		if not bool(r["ok"]):
			push_warning("ValleyHamletRaid: the Chronicle did not take the answer: %s" % str(r["reason"]))
		hamlet._dirty = true                      # EK_PLACE_HELD is told as every news of the place is
	else:
		hamlet._toast(ValleyHamlet.word("raid_lost_beasts" if last_who == BEASTS else "raid_lost", {"place": String(hamlet.place(slot).get("name", ""))}))
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _end:315")
	ended.emit(slot, kept)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _end:316")
	if lit:
		hamlet._dirty = true


func clear() -> void:
	var zzt := Time.get_ticks_usec()
	var enc := _encounters()
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd clear:322")
	stand.clear(enc)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd clear:323")
	for m: Dictionary in live.get("men", []):
		if enc != null:
			_take_off(enc, String(m["id"]))
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd clear:326")
	live = {}
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd clear:327")
	_due.clear()


func _take_off(enc: ValleyCombatEncounters, id: String) -> void:
	var zzt := Time.get_ticks_usec()
	enc.remove_battle_fighter(id)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _take_off:332")
	enc.remove_battle_beast(id)


# ------------------------------------------------------------------ where

## Where the store is: before the hearthstone, or inside the door of the house it stands in.
func _store(_slot: int, fire: Vector3) -> Vector2:
	var zzt := Time.get_ticks_usec()
	return Vector2(fire.x, fire.z)


## Where they come from: the road's side, or for beasts (`wild`) the side furthest from it.
func _road_side(fire: Vector3, off: float, wild := false) -> Vector2:
	var zzt := Time.get_ticks_usec()
	var best := Vector2(fire.x, fire.z + off)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _road_side:345")
	var best_e := INF
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _road_side:346")
	for i in 24:
		var q := Vector2(fire.x, fire.z) + Vector2.from_angle(TAU * float(i) / 24.0) * off
		var y := hamlet.world.ground_y_at(q.x, q.y)
		if not hamlet.world.is_walkable(Vector3(q.x, y, q.y)):
			continue
		var e := absf(hamlet.world.road_edge_at(q.x, q.y)) * (-1.0 if wild else 1.0) + absf(y - fire.y) * 2.0
		if e < best_e:
			best_e = e
			best = q
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _road_side:355")
	return best


## A timber wall of a house that is not the player's own, and where one stands before it: {id, at, house}; {} when there
## is none. `only`: of this house, whichever it is.
func _wall_for_torch(slot: int, fire: Vector3, only := 0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var works := ValleyWorks.of(hamlet.host)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _wall_for_torch:362")
	var sv := hamlet.survey(slot)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _wall_for_torch:363")
	var best := {}
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _wall_for_torch:364")
	var best_d := INF
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _wall_for_torch:365")
	for b: Dictionary in works.buildings(slot):
		if "w:" + str(b["id"]) == String(sv.get("own", "")) or (only != 0 and int(b["id"]) != only):
			continue
		var c: Vector3 = b["centre"]
		if Vector2(c.x - fire.x, c.z - fire.z).length() > ValleyHamlet.rule("place_m"):
			continue
		for id: int in b["pieces"]:
			var r := works.piece(slot, id)
			if String(r["kind"]) != "wall" or ValleyWorksFire.is_stone(r):
				continue
			var m := WorksRules.rect_m(r).get_center()
			var out := (m - Vector2(c.x, c.z)).normalized()
			var at := HandBars.outside(m + out * 0.9)
			var d := at.distance_to(Vector2(fire.x, fire.z))
			if d < best_d and Rect2(c.x - (b["half"] as Vector2).x, c.z - (b["half"] as Vector2).y, (b["half"] as Vector2).x * 2.0, (b["half"] as Vector2).y * 2.0).has_point(at) == false:
				best_d = d
				best = {"id": id, "at": at, "house": int(b["id"])}
	zzt = LoadTrace.zz(zzt, "valley_hamlet_raid.gd _wall_for_torch:382")
	return best

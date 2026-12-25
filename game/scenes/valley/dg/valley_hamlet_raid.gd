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
	hamlet = p_hamlet
	stand = ValleyHamletStand.new(p_hamlet)


static func num(key: String) -> float:
	return float((ValleyHamlet.data().get("raid", {}) as Dictionary).get(key, 0.0))


## The raid the slot still has to answer, {} none: {event (serial), tick, who}.
func open_for(slot: int) -> Dictionary:
	var rec: Dictionary = hamlet.state.get(slot, {})
	if int(rec.get("raid_event", 0)) == 0:
		return {}
	if hamlet._now() - int(rec["raid_tick"]) > int(num("lasts_min")):
		forget(slot)
		return {}
	return {"event": int(rec["raid_event"]), "tick": int(rec["raid_tick"]), "who": int(rec["raid_who"])}


## The Chronicle has told of a raid (ValleyHamlet.tell_news). True when it can be met, and he is told that instead.
func told(slot: int, ev: Dictionary) -> bool:
	var who := int(ev.get("subkind", 0))
	if not (who in MET) or hamlet._now() - int(ev["tick"]) > int(num("lasts_min")):
		return false
	var rec: Dictionary = hamlet.state[slot]
	rec["raid_event"] = int(ev["id"]) & 0xFFFFFFFF
	rec["raid_tick"] = int(ev["tick"])
	rec["raid_who"] = who
	return _dist(slot) < num("hear_m")


func forget(slot: int) -> void:
	var rec: Dictionary = hamlet.state.get(slot, {})
	for k: String in ["raid_event", "raid_tick", "raid_who"]:
		if rec.has(k):
			rec[k] = 0


func on_now(slot: int) -> bool:
	return not live.is_empty() and int(live["slot"]) == slot


func _encounters() -> ValleyCombatEncounters:
	var e: Variant = hamlet.host.get(&"combat_encounters") if hamlet.host != null else null
	return e as ValleyCombatEncounters if e is ValleyCombatEncounters and is_instance_valid(e) else null


func _hero() -> RigActor:
	var a: Variant = hamlet.host.get(&"player_actor") if hamlet.host != null else null
	return a as RigActor if a is RigActor and is_instance_valid(a) else null


## How far the player is from the hearth of the slot's place; INF away in another valley or under the ground.
func _dist(slot: int) -> float:
	var h := _hero()
	if h == null or hamlet.world == null or slot != hamlet._slot() or not hamlet._in_this_valley(slot) or ValleyWorld.in_dungeon(h.global_position):
		return INF
	var f := hamlet._hearth_of(slot)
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
	var enc := _encounters()
	var p := hamlet.place(slot)
	if enc == null or p.is_empty() or planted == &"nobody_comes":
		return
	var fire := hamlet._hearth_of(slot)
	var war := int(o["who"]) == 2
	var n := clampi(int(num("men")) + int(float(p["population"]) / num("souls_a_man")), 2, int(num("men_max")))
	var from := _road_side(fire, num("from_m"))
	var side := Vector2(from.y - fire.z, fire.x - from.x).normalized()
	var men: Array[Dictionary] = []
	last_who = int(o["who"])
	if last_who == BEASTS:
		_beasts_come(slot, o, p, enc, fire)
		return
	var store := _store(slot, fire)
	var wall := _wall_for_torch(slot, fire)
	var carriers := 0
	for i in n:
		var torch := i == n - 1 and n >= 3 and int(wall.get("id", 0)) != 0
		carriers += 0 if torch else 1
	var given := 0
	var kits: Dictionary = WildEncounterDirector.doc().get("fighter_kits", {})
	var d := ValleyHamlet.data().get("raid", {}) as Dictionary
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
	live = {"slot": slot, "event": int(o["event"]), "tick": int(o["tick"]), "who": int(o["who"]), "men": men, "kept": 0, "lit": false}
	hamlet._toast(ValleyHamlet.word("raid_there_war" if war else "raid_there", {"place": p["name"], "n": men.size()}))
	began.emit(slot, men.size())


## One man's body on the field, where his `spec` says. False when there is no field.
func _body(spec: Dictionary) -> bool:
	var f := _encounters().spawn_battle_fighter(spec)
	if f.is_empty():
		return false
	f["state"] = "patrol"
	f["home_pos"] = spec["pos"]
	return true


func _beast_body(id: String, as_id: String, pack: String, at: Vector3, fire: Vector3) -> bool:
	return not _encounters().spawn_battle_beast(id, as_id, pack, at, fire, String((ValleyHamlet.data()["raid"] as Dictionary)["name_beast"])).is_empty()


## The next of those still to come. A body is the dear part of a raid, so there is one a frame at most.
func _next_body() -> void:
	if _due.is_empty():
		return
	var stands := bool((_due.pop_front() as Callable).call())
	for m: Dictionary in live["men"]:
		if String(m["state"]) == "due":
			m["state"] = "in" if stands else "away"
			return


## The pack: to the store by night and day, a share of what the Chronicle says is gone in each mouth.
func _beasts_come(slot: int, o: Dictionary, p: Dictionary, enc: ValleyCombatEncounters, fire: Vector3) -> void:
	var n := clampi(int(num("beasts")) + int(float(p["population"]) / num("souls_a_man")), 2, int(num("beasts_max")))
	var from := _road_side(fire, num("from_m"), true)
	var side := Vector2(from.y - fire.z, fire.x - from.x).normalized()
	var store := _store(slot, fire)
	var men: Array[Dictionary] = []
	var pack := "place:%d" % int(o["event"])
	for w: Dictionary in enc._wolves.duplicate():      # the dead of a raid before this one
		if String(w.get("pack", "")).begins_with("place:") and String(w["pack"]) != pack:
			enc.remove_battle_beast(String(w["id"]))
	for i in n:
		var q := WalkRound.outside(from + side * (float(i) - float(n - 1) * 0.5) * 2.2)
		var id := "raid_%d_%d_%d" % [slot, int(o["event"]), i]
		_due.append(_beast_body.bind(id, PACK_ROLES[i if i < PACK_ROLES.size() else 1], pack, Vector3(q.x, hamlet.world.ground_y_at(q.x, q.y), q.y), fire))
		men.append({"id": id, "job": "carry", "share": 1000 * (i + 1) / n - 1000 * i / n, "goal": WalkRound.outside(store + Vector2.from_angle(TAU * float(i) / float(n)) * 1.3),
			"out": q, "t": 0.0, "state": "due", "wall": 0})
	live = {"slot": slot, "event": int(o["event"]), "tick": int(o["tick"]), "who": BEASTS, "men": men, "kept": 0, "lit": false, "off_t": 0.0}
	hamlet._toast(ValleyHamlet.word("raid_there_beasts", {"place": p["name"], "n": men.size()}))
	began.emit(slot, men.size())


func _run(dt: float) -> void:
	var enc := _encounters()
	var slot := int(live["slot"])
	var hero := _hero()
	if enc == null or hero == null or _dist(slot) > num("left_m"):
		_end()                                   # he went away: they get away with what they have
		return
	_next_body()
	var down := hero.is_down()
	stand.tick(enc, slot, live["men"], _dist(slot), dt)
	var fire := hamlet._hearth_of(slot)
	var busy := false
	var running := false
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
	if not busy:
		live["off_t"] = float(live.get("off_t", 0.0)) + dt
		if not running or float(live["off_t"]) > num("off_s"):
			_end()


## One man's errand, while nobody hinders him.
func _task(m: Dictionary, f: Dictionary, pos: Vector2, dt: float, fire: Vector3) -> void:
	var goal: Vector2 = m["goal"] if String(m["state"]) == "in" else m["out"]
	f["patrol_points"] = [Vector3(goal.x, fire.y, goal.y)] as Array[Vector3]
	f["patrol_idx"] = 0
	if not (String(f["state"]) in ["patrol", "idle"]):
		return
	f["state"] = "patrol"
	if pos.distance_to(goal) > num("at_m"):
		_step(f, pos, goal, dt)
		return
	if String(m["state"]) == "out":
		m["state"] = "away"
		_take_off(_encounters(), String(m["id"]))
		return
	m["t"] = float(m["t"]) + dt
	f["yaw"] = PathWalk.turn(float(f["yaw"]), atan2(fire.x - pos.x, fire.z - pos.y), dt)
	if String(m["job"]) == "torch":
		if float(m["t"]) >= num("torch_s"):
			live["lit"] = ValleyWorks.of(hamlet.host).fire.set_alight(int(live["slot"]), int(m["wall"])) or bool(live["lit"])
			m["state"] = "out"
	elif float(m["t"]) >= num("take_s"):
		m["state"] = "out"


## Robbers go at a run where a camp's man on his round strolls: what the encounters' own patrol step leaves out.
func _step(f: Dictionary, pos: Vector2, goal: Vector2, dt: float) -> void:
	var walk := WalkRound.of(f, not f.has("pack"))
	var way := walk.aim(pos, goal, 0.0)
	var to := pos.move_toward(way, num("run_mps" if not f.has("pack") else "beast_mps") * dt)
	var y := (f["pos"] as Vector3).y
	var q := walk.next(Vector3(pos.x, y, pos.y), Vector3(to.x, y, to.y), dt, Vector3(goal.x, y, goal.y))
	q.y = HandBars.height(y, hamlet.world.ground_y_at(q.x, q.z), Vector2(q.x, q.z), dt)
	f["pos"] = q


# ------------------------------------------------------------------ how it went

func _end() -> void:
	var slot := int(live["slot"])
	var kept := clampi(int(live["kept"]), 0, 1000)
	var event := int(live["event"])
	var lit := bool(live["lit"])
	var enc := _encounters()
	stand.clear(enc)
	for m: Dictionary in live["men"]:
		if enc != null:
			var f: Dictionary = enc._targets_by_id.get(String(m["id"]), {})
			if not f.is_empty() and (bool(f["alive"]) or _dist(slot) > num("left_m")):
				_take_off(enc, String(m["id"]))      # the dead lie where they fell until he has gone
	live = {}
	_due.clear()
	forget(slot)
	if kept > 0:
		var r := hamlet.act(slot, ValleyHamlet.ACT_ANSWER, PackedInt64Array([(EVENT_TYPE << 56) | event, kept]))
		if not bool(r["ok"]):
			push_warning("ValleyHamletRaid: the Chronicle did not take the answer: %s" % str(r["reason"]))
		hamlet._dirty = true                      # EK_PLACE_HELD is told as every news of the place is
	else:
		hamlet._toast(ValleyHamlet.word("raid_lost_beasts" if last_who == BEASTS else "raid_lost", {"place": String(hamlet.place(slot).get("name", ""))}))
	ended.emit(slot, kept)
	if lit:
		hamlet._dirty = true


func clear() -> void:
	var enc := _encounters()
	stand.clear(enc)
	for m: Dictionary in live.get("men", []):
		if enc != null:
			_take_off(enc, String(m["id"]))
	live = {}
	_due.clear()


func _take_off(enc: ValleyCombatEncounters, id: String) -> void:
	enc.remove_battle_fighter(id)
	enc.remove_battle_beast(id)


# ------------------------------------------------------------------ where

## Where the store is: before the hearthstone, or inside the door of the house it stands in.
func _store(_slot: int, fire: Vector3) -> Vector2:
	return Vector2(fire.x, fire.z)


## Where they come from: the road's side, or for beasts (`wild`) the side furthest from it.
func _road_side(fire: Vector3, off: float, wild := false) -> Vector2:
	var best := Vector2(fire.x, fire.z + off)
	var best_e := INF
	for i in 24:
		var q := Vector2(fire.x, fire.z) + Vector2.from_angle(TAU * float(i) / 24.0) * off
		var y := hamlet.world.ground_y_at(q.x, q.y)
		if not hamlet.world.is_walkable(Vector3(q.x, y, q.y)):
			continue
		var e := absf(hamlet.world.road_edge_at(q.x, q.y)) * (-1.0 if wild else 1.0) + absf(y - fire.y) * 2.0
		if e < best_e:
			best_e = e
			best = q
	return best


## A timber wall of a house that is not the player's own, and where one stands before it: {id, at, house}; {} when there
## is none. `only`: of this house, whichever it is.
func _wall_for_torch(slot: int, fire: Vector3, only := 0) -> Dictionary:
	var works := ValleyWorks.of(hamlet.host)
	var sv := hamlet.survey(slot)
	var best := {}
	var best_d := INF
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
	return best

class_name ValleyHabits
extends RefCounted
## Cloud MQ (SPEC_LEDGER G044): a person's quirk, seen and heard. The people's bark director always had such lines, and the
## valley showed only its cries of crime. Of an evening whoever he passes falls for a moment into what they always do (a pose:
## counting, a lamp held up, a knife on wood) and says something only they would say. Once a person an evening, never two at
## a time, through the caption gate like any passing word. ValleyLife provider "habits"; nothing saved, no draw but by day and id.

const POLL_S := 0.8
const FROM_H := 16.5
const TO_H := 23.5
const HEAR_M := 7.0
const GAP_S := 20.0
const HOLD_S := 7.0
const HOLD := {"habits": true}

static var planted_silent := false          # tests: as it was, the line dropped

var _t := 0.0
var _gap := 0.0
var _day := -1
var _seen: Dictionary = {}                  # key -> true, this evening
var _doing: Dictionary = {}                 # {key, eid, pose (the one to go back to), left}
var log: Array[Dictionary] = []             # {day, key, quirk, pose, line}


static func habit_of(s: ValleySession, npc: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var all: Dictionary = TownMatters.data().get("habits", {})
	zzt = LoadTrace.zz(zzt, "valley_habits.gd habit_of:28")
	for q: StringName in s.deeds.store.quirk_tokens(npc):
		var id := String(q).get_slice(".", String(q).get_slice_count(".") - 1)
		if all.has(id):
			return {"quirk": id, "pose": String(all[id]["pose"]), "says": all[id]["says"]}
	zzt = LoadTrace.zz(zzt, "valley_habits.gd habit_of:32")
	return {}


static func line_for(h: Dictionary, first: String, day: int, npc: int) -> String:
	var zzt := Time.get_ticks_usec()
	var fits: Array = (h.get("says", []) as Array).filter(func(l: String) -> bool: return ("%s: %s" % [first, l]).length() <= 48)
	zzt = LoadTrace.zz(zzt, "valley_habits.gd line_for:37")
	return String(fits[posmod(day + npc, fits.size())]) if not fits.is_empty() else ""


func on_valley_tick(lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	dt = minf(dt, 0.25)
	zzt = LoadTrace.zz(zzt, "valley_habits.gd on_valley_tick:42")
	_gap = maxf(0.0, _gap - dt)
	zzt = LoadTrace.zz(zzt, "valley_habits.gd on_valley_tick:43")
	var ai := lv.get(&"ai_director") as AiDirector
	zzt = LoadTrace.zz(zzt, "valley_habits.gd on_valley_tick:44")
	var res := ai.residents if ai != null else null
	zzt = LoadTrace.zz(zzt, "valley_habits.gd on_valley_tick:45")
	if res == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_habits.gd on_valley_tick:47")
	if not _doing.is_empty():
		_doing["left"] = float(_doing["left"]) - dt
		if float(_doing["left"]) <= 0.0 or not (res.external_hold.get(_doing["eid"], null) is Dictionary):
			_stop(res)
	zzt = LoadTrace.zz(zzt, "valley_habits.gd on_valley_tick:51")
	_t -= dt
	zzt = LoadTrace.zz(zzt, "valley_habits.gd on_valley_tick:52")
	if _t > 0.0:
		return
	zzt = LoadTrace.zz(zzt, "valley_habits.gd on_valley_tick:54")
	_t = POLL_S
	zzt = LoadTrace.zz(zzt, "valley_habits.gd on_valley_tick:55")
	var s := lv.get(&"session") as ValleySession
	zzt = LoadTrace.zz(zzt, "valley_habits.gd on_valley_tick:56")
	var body := lv.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "valley_habits.gd on_valley_tick:57")
	var h := ai.clock.hour_f() if ai.clock != null else 0.0
	zzt = LoadTrace.zz(zzt, "valley_habits.gd on_valley_tick:58")
	if planted_silent or s == null or s.deeds == null or s.deeds.store == null or body == null or _gap > 0.0 or not _doing.is_empty() or h < FROM_H or h >= TO_H or bool(lv.get(&"_in_dungeon")):
		return
	zzt = LoadTrace.zz(zzt, "valley_habits.gd on_valley_tick:60")
	var day := int(s.deeds.store.tick) / StoryEngine.TICKS_PER_DAY
	zzt = LoadTrace.zz(zzt, "valley_habits.gd on_valley_tick:61")
	if day != _day:
		_day = day
		_seen.clear()
	zzt = LoadTrace.zz(zzt, "valley_habits.gd on_valley_tick:64")
	for a: ValleyResidents.Agent in res.agents:
		if a.phase != ValleyResidents.PH_AT or a.age == "child" or _seen.has(a.key) or res.external_hold.has(a.eid) or a.pos.distance_to(body.global_position) > HEAR_M:
			continue
		var npc := s.deeds.person_by_key(a.key)
		var hb := habit_of(s, npc) if npc != 0 else {}
		if hb.is_empty():
			continue
		var first := String(s.deeds.store.first_name(npc))
		var line := line_for(hb, first, day, npc)
		if line == "" or not res.gate.say(first, line, {"exchange": true, "speaker_pos": a.pos, "listener_pos": body.global_position,
				"head_node": a.rig if (a.drawn and a.rig != null) else null, "head_height": (a.rig.height if a.rig != null else 1.7) * (0.74 if a.seated else 1.0)}):
			continue
		_seen[a.key] = true
		_gap = GAP_S
		log.append({"day": day, "key": a.key, "quirk": String(hb["quirk"]), "pose": String(hb["pose"]), "line": line})
		if not a.seated:                                       # whoever sits says it sitting
			_doing = {"key": a.key, "eid": a.eid, "pose": a.pose_kind, "left": HOLD_S}
			res.external_hold[a.eid] = HOLD
			a.speed_now = 0.0
			a.pose_kind = StringName(String(hb["pose"]))
		return


func _stop(res: ValleyResidents) -> void:
	var zzt := Time.get_ticks_usec()
	var a := res.agent(String(_doing["key"]))
	zzt = LoadTrace.zz(zzt, "valley_habits.gd _stop:89")
	var mine: Variant = res.external_hold.get(_doing["eid"], null)
	zzt = LoadTrace.zz(zzt, "valley_habits.gd _stop:90")
	if mine is Dictionary and (mine as Dictionary).has("habits"):
		res.external_hold.erase(_doing["eid"])
		if a != null:
			a.pose_kind = _doing["pose"]
	zzt = LoadTrace.zz(zzt, "valley_habits.gd _stop:94")
	_doing = {}

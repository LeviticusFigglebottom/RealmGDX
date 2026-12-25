class_name ValleySickness
extends Node
## Cloud WE, sickness (docs/cloud/we/sickness.md): the Chronicle's plague walked among, and a sick hero seen as one.
##
##   HISTORY  once an hour of the clock it asks the Chronicle whether a plague lies on the active town's province
##            (get_settlements row `plague`), and on each settlement of the country. While one does, a few of the town's
##            people are sick on any day (`sick_today`: a pure function of seed, town and day, so nothing of it is saved);
##            others follow as they recover. It ends when the Chronicle's ends, and who dies of it is the Chronicle's.
##            The sick are lent to NeedsOutbreak (`going_round`), so lane N's healer, her prices and the risk of catching
##            it go by them, and to the residents (`sick`): their day, their walk, their cough, their colour.
##   HERO     what he has and shows (needs = full) is on his body for others to see: RigActor.illness.
##   SHUNNED  whoever he comes near then steps back, and now and then says so; a kind one tells him where the healer is.
##   CHILL    `chill_env`: the real sky and his real clothes behind FullNeedsDiseaseSim's winter fever; he is told first.
##
## With `player.needs` off he sees all of it and can catch none. Saved: only which towns' plague he was told of.
## Numbers: data/world/sickness.json. Words: data/themes/<theme>/realm/sickness_words.json.

const NODE_NAME := "ValleySickness"
const DATA_REL := "world/sickness.json"
const WORDS_REL := "realm/sickness_words.json"
const LOOK_S := 0.5
const SETTLE_S := 3.0               # so long after the valley stands before he is told: the first frames are the arrival's

static var _rules := {}
static var _doc := {}
## Planted faults for the tests: "forever" (a plague never ends), "all" (everybody is sick), "mute" (nobody minds a
## sick hero), "sudden" (the chill is not told).
static var planted := ""

var host: Node = null
var sick: Dictionary = {}            # today's sick of the walked town: key -> the day they are well (table and residents hold it)
var plague := false
var told: Dictionary = {}            # str(settlement id) -> the day he was told of its plague
var notices: Array[String] = []      # for tests: what he was told
var barks: Array[String] = []        # what was said to him
var stepped_back := 0

var _t := 0.0
var _up := 0.0
var _read_key := ""
var _seen_load := -1
var _shun_wait := 0.0
var _shunned: Dictionary = {}        # person -> tick
var _sim: FullNeedsDiseaseSim = null
var _said := 0


static func of(p_host: Node) -> ValleySickness:
	var zzt := Time.get_ticks_usec()
	var n := p_host.get_node_or_null(NODE_NAME)
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd of:50")
	if n is ValleySickness:
		return n as ValleySickness
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd of:52")
	var out := ValleySickness.new()
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd of:53")
	out.name = NODE_NAME
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd of:54")
	out.host = p_host
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd of:55")
	p_host.add_child(out)
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd of:56")
	return out


static func on(p_host: Object) -> ValleySickness:
	var zzt := Time.get_ticks_usec()
	return (p_host as Node).get_node_or_null(NODE_NAME) as ValleySickness if p_host is Node and is_instance_valid(p_host) else null


static func rules() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _rules.is_empty():
		var d: Variant = DataRoot.load_json(DATA_REL)
		_rules = d as Dictionary if d is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd rules:67")
	return _rules


static func doc() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _doc.is_empty():
		var d: Variant = ThemeData.load_json(WORDS_REL)
		_doc = d as Dictionary if d is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd doc:74")
	return _doc


# ------------------------------------------------------------------ who is sick (pure)

## The sick of town `sid` on `day`: {key: the day they are well}. `keys`: who could be. A few beds (`share` of the keys, at
## most `most`), each held for `days` days, changing hands on different days, down one shuffled roll of the town: nobody
## has it twice before all have had it once.
static func sick_today(world_seed: int, sid: int, day: int, keys: Array, most: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd sick_today:84")
	var r := rules()
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd sick_today:85")
	var roll: Array = []
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd sick_today:86")
	for k: Variant in keys:
		roll.append([RealmRng.hash_string("plague:%d:%d:%s" % [world_seed, sid, String(k)]), String(k)])
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd sick_today:88")
	roll.sort()
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd sick_today:89")
	var n := mini(clampi(ceili(roll.size() * float(r.get("share", 0.2))), 1, most), roll.size() / 2)
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd sick_today:90")
	if planted == "all":
		n = roll.size()
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd sick_today:92")
	var len_d := maxi(1, int(r.get("days", 4)))
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd sick_today:93")
	for i in n:
		@warning_ignore("integer_division")
		var off := i * len_d / n
		@warning_ignore("integer_division")
		var bout := (day + off) / len_d
		out[(roll[(bout * n + i) % roll.size()] as Array)[1]] = (bout + 1) * len_d - off
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd sick_today:99")
	return out


## settlement id -> true for those the Chronicle has a plague on now.
static func plagued(chronicle: Object) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd plagued:105")
	if chronicle != null and is_instance_valid(chronicle) and chronicle.has_method(&"get_settlements"):
		for row: Variant in chronicle.call(&"get_settlements"):
			if row is Dictionary and bool((row as Dictionary).get("plague", false)):
				out[int((row as Dictionary).get("id", 0))] = true
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd plagued:109")
	return out


static func may_be_sick(key: String, role: String, age: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return key != "" and age != "child" and key != ValleyNeeds.HEALER_KEY and not (role in (rules().get("spared", []) as Array)) \
		and not (key in (rules().get("spared_keys", []) as Array))


# ------------------------------------------------------------------ the frame

func _session() -> ValleySession:
	var zzt := Time.get_ticks_usec()
	return host.get(&"session") as ValleySession if host != null and is_instance_valid(host) else null


func _director() -> AiDirector:
	var zzt := Time.get_ticks_usec()
	var d: Variant = host.get(&"ai_director") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _director:125")
	return d as AiDirector if d is AiDirector and is_instance_valid(d) else null


func _process(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_t += dt
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _process:130")
	_up += dt
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _process:131")
	if _t < LOOK_S:
		return
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _process:133")
	var step := _t
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _process:134")
	_t = 0.0
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _process:135")
	look(step)


## One look at the history, at his state and at who stands near him.
func look(step: float) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd look:141")
	if s == null or s.chronicle == null or not bool(host.get(&"_ready_done")):
		return
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd look:143")
	_take_restored(s)
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd look:144")
	_read_history(s)
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd look:145")
	_lend_sick()
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd look:146")
	_hear_sim(s)
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd look:147")
	var hero: Variant = host.get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd look:148")
	if not (hero is RigActor) or not is_instance_valid(hero):
		return
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd look:150")
	var a := hero as RigActor
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd look:151")
	var pc: Variant = host.get(&"player_ctrl")
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd look:152")
	a.illness = illness_of(int(host.get(&"local_slot")))
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd look:153")
	a.ill_upright = pc is PlayerController and is_instance_valid(pc) and (pc as PlayerController).first_person_picture()      # his own eyes do not nod
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd look:154")
	_shun_wait -= step
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd look:155")
	if a.illness > 0.0 and _shun_wait <= 0.0 and not bool(host.get(&"_in_dungeon")):
		_shun(a, s)


func _read_history(s: ValleySession) -> void:
	var zzt := Time.get_ticks_usec()
	var tick := int(s.chronicle.call(&"get_tick"))
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _read_history:161")
	var needs := ValleyNeeds.of(host)
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _read_history:162")
	var d := _director()
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _read_history:163")
	var res := d.residents if d != null else null
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _read_history:164")
	var crowd := d.settlements if d != null else null
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _read_history:165")
	@warning_ignore("integer_division")
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _read_history:166")
	var key := "%d:%d:%d:%d:%d:%d" % [s.chronicle.get_instance_id(), tick / 60, s.active_settlement_id, needs.outbreak.get_instance_id(),
		res.get_instance_id() if res != null else 0, crowd.get_instance_id() if crowd != null else 0]
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _read_history:168")
	if key != _read_key:
		_read_key = key
		@warning_ignore("integer_division")
		take_in(plagued(s.chronicle), tick / 1440)
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _read_history:172")
	if _up >= SETTLE_S:
		_tell(s, tick)


## The town and the settlements as a day `day` with a plague on the settlements `on_it` has them. (A test hands in rows
## of its own here.)
func take_in(on_it: Dictionary, day: int) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd take_in:180")
	var d := _director()
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd take_in:181")
	var needs := ValleyNeeds.of(host)
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd take_in:182")
	if planted == "forever" and plague:
		on_it = on_it.duplicate()
		on_it[s.active_settlement_id] = true
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd take_in:185")
	plague = on_it.has(s.active_settlement_id)
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd take_in:186")
	var going := {}
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd take_in:187")
	if plague and d != null and d.residents != null:
		var keys: Array = []
		for a: ValleyResidents.Agent in d.residents.agents:
			if may_be_sick(a.key, String(a.person.get("role", "")), a.age):
				keys.append(a.key)
		going = sick_today(s.world_seed, s.active_settlement_id, day, keys, int(rules().get("most", 3)))
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd take_in:193")
	needs.outbreak.going_round = going
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd take_in:194")
	if d == null or d.settlements == null or not is_instance_valid(d.settlements):
		return
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd take_in:196")
	for i in d.settlements.towns.size():
		var tw: SettlementCrowd.Town = d.settlements.towns[i]
		var sid := int(tw.rec.get("settlement_id", 0))
		var on_town := sid != 0 and on_it.has(sid)
		var keys: Array = []
		for r: Dictionary in (tw.cast.get("residents", []) as Array) if on_town else []:
			if may_be_sick(String(r["id"]), String(r.get("role", "")), String(r.get("age_band", "adult"))):
				keys.append(String(r["id"]))
		d.settlements.ail(i, on_town, sick_today(s.world_seed, sid, day, keys, int(rules().get("most_town", 8))) if on_town else {})


## Everybody sick in the walked town now, of the plague or of lane N's small fever, for the residents and their table.
func _lend_sick() -> void:
	var zzt := Time.get_ticks_usec()
	var ob := ValleyNeeds.of(host).outbreak
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _lend_sick:210")
	var now := ob.sick_keys()
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _lend_sick:211")
	if now.size() != sick.size() or not sick.has_all(now):
		sick.clear()
		for k: String in now:
			sick[k] = int(ob.going_round.get(k, ob.sick.get(k, 0)))
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _lend_sick:215")
	var d := _director()
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _lend_sick:216")
	if d != null and d.residents != null and d.table != null:
		d.residents.sick = sick
		d.table.sick = sick


# ------------------------------------------------------------------ told

func _tell(s: ValleySession, tick: int) -> void:
	var zzt := Time.get_ticks_usec()
	var id := str(s.active_settlement_id)
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _tell:225")
	if plague == told.has(id):
		return
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _tell:227")
	if plague:
		@warning_ignore("integer_division")
		told[id] = tick / 1440
	else:
		told.erase(id)
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _tell:232")
	var text := String((doc().get("notices", {}) as Dictionary).get("came" if plague else "went", "")).replace("{town}", s.settlement_name())
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _tell:233")
	notices.append(text)
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _tell:234")
	if s.notice_feed != null:
		for sl: int in s.notice_feed.slot_ids():
			s.notice_feed.push_event(sl, "event.Plague" if plague else "event.PlagueEnded", {"tick": tick, "settlement_id": maxi(1, s.active_settlement_id),
				"text": text, "is_actor": false, "in_settlement": true, "now_ms": tick * 4000})
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _tell:238")
	_toast(text)


func _toast(text: String) -> void:
	var zzt := Time.get_ticks_usec()
	var h: Variant = host.get(&"hud") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _toast:243")
	if text != "" and h is Object and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", text)


## The shut stall while a sickness keeps its keeper home ("" else): who is gone.
static func shut_stall_line(d: AiDirector) -> String:
	var zzt := Time.get_ticks_usec()
	var me := on(d.valley) if d != null else null
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd shut_stall_line:250")
	if me == null or me.sick.is_empty() and not me.plague or d.table == null or d.residents == null:
		return ""
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd shut_stall_line:252")
	var gone: Array = []
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd shut_stall_line:253")
	for a: ValleyResidents.Agent in d.residents.agents:
		var plan := d.table.at_person(a.person, d.clock.minute_of_day(), d.clock.is_market_day())
		if String(plan.get("was", "")) == "stall_front" and String(plan.get("source", "")) in ["town:plague", "town:sick", "town:sick_in"]:
			gone.append(a.speaker.get_slice(" ", 0))
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd shut_stall_line:257")
	if gone.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd shut_stall_line:259")
	var last := String(gone.pop_back())
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd shut_stall_line:260")
	return String(doc().get("stall_shut", "")).format([last if gone.is_empty() else ", ".join(PackedStringArray(gone)) + " and " + last])


# ------------------------------------------------------------------ the sick heard

## What a sick resident says in passing, in at most `room` letters ("" when `key` is hale).
static func cough_line(d: AiDirector, key: String, room: int) -> String:
	var zzt := Time.get_ticks_usec()
	var me := on(d.valley) if d != null else null
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd cough_line:268")
	if me == null or not me.sick.has(key):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd cough_line:270")
	var fits: Array = (doc().get("cough", []) as Array).filter(func(l: Variant) -> bool: return String(l).length() <= room)
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd cough_line:271")
	me._said += 1
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd cough_line:272")
	return "" if fits.is_empty() else String(fits[posmod(key.hash() + me._said, fits.size())])


# ------------------------------------------------------------------ the hero

## How sick `slot`'s hero looks: the worst shown stage of what he has, 0 when nothing shows (or his needs are off).
func illness_of(slot: int) -> float:
	var zzt := Time.get_ticks_usec()
	var needs := ValleyNeeds.of(host)
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd illness_of:280")
	if not needs.active():
		return 0.0
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd illness_of:282")
	var st := needs._state(slot)
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd illness_of:283")
	var worst := 0.0
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd illness_of:284")
	for did: String in ValleyNeeds._shown_diseases(st):
		var stage := String(((st["diseases"] as Dictionary)[did] as Dictionary).get("stage", ""))
		worst = maxf(worst, float((rules().get("shows", {}) as Dictionary).get(stage, 0.0)))
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd illness_of:287")
	return worst


## The nearest one by him who has not just done so steps back, and says so when a line is free.
func _shun(hero: RigActor, s: ValleySession) -> void:
	var zzt := Time.get_ticks_usec()
	var r: Dictionary = rules().get("shun", {})
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _shun:293")
	_shun_wait = float(r.get("retry_s", 3.0))
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _shun:294")
	var d := _director()
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _shun:295")
	if d == null or d.gate == null or planted == "mute" or bool(host.call(&"card_hold")):
		return
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _shun:297")
	var tick := int(s.chronicle.call(&"get_tick"))
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _shun:298")
	var at := hero.global_position
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _shun:299")
	var best: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _shun:300")
	for c: Dictionary in _near(d, at, float(r.get("near_m", 3.6))):
		if tick - int(_shunned.get(c["id"], -100000)) >= int(r.get("same_person_min", 180)) and (best.is_empty() or float(c["d"]) < float(best["d"])):
			best = c
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _shun:303")
	if best.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _shun:305")
	if bool(best["stands"]):
		var away := Vector2((best["pos"] as Vector3).x - at.x, (best["pos"] as Vector3).z - at.z)
		away = (away.normalized() if away.length() > 0.05 else Vector2.RIGHT) * float(r.get("back_m", 0.95))
		var foot := Vector2((best["pos"] as Vector3).x, (best["pos"] as Vector3).z) + away
		if d.nav == null or d.nav.box_index_at(foot, 0.3) < 0:
			var aside: StepAside = best["aside"]
			aside.shove = aside.at + away
			aside.shove_s = float(r.get("back_s", 2.2))
			stepped_back += 1
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _shun:314")
	var line := _shun_line(d, best, tick) if d.gate.has_room() else ""
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _shun:315")
	if line == "":
		return
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _shun:317")
	var rig: Variant = best["rig"]
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _shun:318")
	if d.gate.say(String(best["name"]), line, {"speaker_pos": best["pos"], "listener_pos": at,
			"listener_forward": Vector3(sin(hero.face_yaw), 0.0, cos(hero.face_yaw)), "priority": AmbientBarkGate.PRIORITY_BARK,
			"head_node": rig, "head_height": (rig as CrowdRig).height if rig is CrowdRig else 1.7}):
		barks.append(line)
		d.gate.line_memory().hear(d.gate.memory_slot, LineMemory.key_of("ambient", line))      # heard only when it was said
		_shunned[best["id"]] = tick
		_shun_wait = float(r.get("every_s", 22.0))


## The hale people within `reach` of `at`, of the walked town and of the settlements.
func _near(d: AiDirector, at: Vector3, reach: float) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _near:330")
	if d.residents != null:
		for a: ValleyResidents.Agent in d.residents.agents:
			var far := Vector2(a.pos.x - at.x, a.pos.z - at.z).length()
			if far <= reach and (a.phase == ValleyResidents.PH_AT or a.phase == ValleyResidents.PH_WALK) and not sick.has(a.key) \
					and a.key != ValleyNeeds.HEALER_KEY and not d.residents.external_hold.has(a.eid) and not a.hidden_as_duelist:
				out.append({"id": a.key, "d": far, "pos": a.pos, "name": a.speaker, "eid": a.eid, "child": a.age == "child", "aside": a.aside,
					"stands": a.phase == ValleyResidents.PH_AT and not a.seated, "rig": a.rig if a.drawn else null, "home": true})
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _near:337")
	if d.settlements != null:
		for a: SettlementCrowd.Agent in d.settlements.drawn_agents():
			var far := Vector2(a.pos.x - at.x, a.pos.z - at.z).length()
			if far <= reach and not a.ill and not a.held:
				out.append({"id": a.key, "d": far, "pos": a.pos, "name": a.name, "eid": a.eid, "child": a.age == "child", "aside": a.aside,
					"stands": a.phase == SettlementCrowd.PH_AT, "rig": a.rig, "home": false})
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _near:343")
	return out


## What this one says to him, a line he has not heard today that fits; "" when there is none.
func _shun_line(d: AiDirector, who: Dictionary, tick: int) -> String:
	var zzt := Time.get_ticks_usec()
	var kinds := "back"
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _shun_line:349")
	var where := ""
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _shun_line:350")
	if bool(who["child"]):
		kinds = "child"
	elif RealmRng.draw_chance(d.world_seed, int(who["eid"]), RealmRng.STREAM_CNT_TEXT, tick, 0x51C, float((rules()["shun"] as Dictionary).get("kind_share", 0.34))):
		where = _healer_way(d, who["pos"]) if bool(who["home"]) else ""
		kinds = "kind" if where != "" else "kind_plain"
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _shun_line:355")
	var room := d.gate.max_chars - String(who["name"]).length() - 2
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _shun_line:356")
	for k: String in [kinds, "back"]:
		var pool: Array = []
		for l: Variant in (doc().get(k, []) as Array):
			var t := String(l).replace("{where}", where)
			if t.length() <= room:
				pool.append(t)
		var mem := d.gate.line_memory()
		pool = pool.filter(func(t: String) -> bool: return not mem.heard_today(d.gate.memory_slot, LineMemory.key_of("ambient", t)))
		if not pool.is_empty():
			return String(pool[RealmRng.draw_int_range(d.world_seed, int(who["eid"]), RealmRng.STREAM_CNT_TEXT, tick, 0x51D, 0, pool.size() - 1)])
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _shun_line:366")
	return ""


## Which way the healer is from `from`: where she stands, or her door while she is in.
func _healer_way(d: AiDirector, from: Vector3) -> String:
	var zzt := Time.get_ticks_usec()
	var to := ValleyNeeds.of(host).point("healer_door")
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _healer_way:372")
	var h: ValleyResidents.Agent = d.residents.agent(ValleyNeeds.HEALER_KEY) if d.residents != null else null
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _healer_way:373")
	if h != null and (h.phase == ValleyResidents.PH_AT or h.phase == ValleyResidents.PH_WALK):
		to = h.pos
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _healer_way:375")
	return way(from, to) if to.is_finite() else ""


## The compass word from `from` to `to` (north is -z, as on the map).
static func way(from: Vector3, to: Vector3) -> String:
	var zzt := Time.get_ticks_usec()
	var ways: Array = doc().get("ways", [])
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd way:381")
	return String(ways[posmod(roundi(atan2(to.x - from.x, from.z - to.z) / (TAU / 8.0)), 8)]) if ways.size() == 8 else ""


# ------------------------------------------------------------------ the chill

## ValleyNeeds.drain_to_now's hook: how the real sky chills him through what he wears, for FullNeedsDiseaseSim's winter
## fever. Nothing at rest, by a fire, under the ground, or over a long leap of the clock (a night, hours on a bench).
static func chill_env(p_host: Node, env: Dictionary, resting: bool, minutes: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	env["chill"] = 0.0
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd chill_env:390")
	var s: Variant = p_host.get(&"session") if p_host != null else null
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd chill_env:391")
	if resting or minutes > int(rules().get("leap_min", 90)) or bool(env.get("near_hearth", false)) or bool(p_host.get(&"_in_dungeon")) or not (s is ValleySession):
		return env
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd chill_env:393")
	var ses := s as ValleySession
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd chill_env:394")
	var wet := float(ses.needs.state_of(int(p_host.get(&"local_slot"))).get("wetness", 0.0)) if ses.needs != null else 0.0
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd chill_env:395")
	var a := p_host.get(&"player_actor") as RigActor
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd chill_env:396")
	var falls := WeatherActs.damp01(ses) * 100.0
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd chill_env:397")
	if a != null and is_instance_valid(a) and p_host is Node and ValleyWeRoads.of(p_host as Node)._roofed(a):
		falls = 0.0                                      # under a roof only what he is wet with already chills him
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd chill_env:399")
	env["chill"] = NeedsSim.chill_level(maxf(wet, falls), float(env.get("ambient_temp_c", 15.0)), 0.0, float(env.get("insulation", 0.15)))
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd chill_env:400")
	return env


## Hears the chill's warning off the live sim (another one after a load).
func _hear_sim(s: ValleySession) -> void:
	var zzt := Time.get_ticks_usec()
	var sim: FullNeedsDiseaseSim = s.livelihoods.needs_disease if s.livelihoods != null else null
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _hear_sim:406")
	if sim == _sim:
		return
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _hear_sim:408")
	if _sim != null and _sim.warning_emitted.is_connected(_on_warning):
		_sim.warning_emitted.disconnect(_on_warning)
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _hear_sim:410")
	_sim = sim
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _hear_sim:411")
	if _sim != null:
		_sim.warning_emitted.connect(_on_warning)


func _on_warning(slot: int, kind: StringName, _text: String) -> void:
	var zzt := Time.get_ticks_usec()
	if kind != &"chill" or slot != int(host.get(&"local_slot")) or planted == "sudden":
		return
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _on_warning:418")
	var line := String(doc().get("chilled", ""))
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _on_warning:419")
	notices.append(line)
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _on_warning:420")
	_toast(line)


# ------------------------------------------------------------------ the save (TRVL, valley_sickness: optional)

class Adapter extends RefCounted:
	var live: WeakRef = null
	var staged := {}
	var load_seq := 0

	func save_chunk_tag() -> String:
		return "TRVL"      # l10n: ok (the name of a save's chunk)

	func save_chunk_scope() -> String:
		return "mixed"

	func save_shared_dict() -> Dictionary:
		var n: Variant = live.get_ref() if live != null else null
		return {"schema_version": 1, "told": (n as ValleySickness).told.duplicate() if n is ValleySickness else staged.duplicate()}

	func load_shared_dict(d: Variant) -> Dictionary:
		if not (d is Dictionary):
			return {"ok": false, "error": "valley_sickness shared section is not a Dictionary"}
		var t: Variant = (d as Dictionary).get("told", {})
		if not (t is Dictionary):
			return {"ok": false, "error": "valley_sickness.told is not a Dictionary"}
		staged = {}
		for k: Variant in t:
			staged[String(k)] = int(t[k])
		return {"ok": true, "error": ""}

	func begin_staged_load() -> void:
		staged = {}
		load_seq += 1

	func to_dict(_slot: int) -> Dictionary:
		return {}

	func from_dict(slot: int, d: Variant) -> Dictionary:
		return {"ok": d is Dictionary, "error": "" if d is Dictionary else "valley_sickness[%d] is not a Dictionary" % slot}


static func register(session: Object) -> void:
	var zzt := Time.get_ticks_usec()
	session.get(&"game_session").call(&"register_subsystem", "valley_sickness", adapter_of(session))


static func adapter_of(session: Object) -> Adapter:
	var zzt := Time.get_ticks_usec()
	var have: Variant = session.get_meta(&"we_sickness") if session.has_meta(&"we_sickness") else null
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd adapter_of:468")
	if have is Adapter:
		return have as Adapter
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd adapter_of:470")
	var a := Adapter.new()
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd adapter_of:471")
	session.set_meta(&"we_sickness", a)
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd adapter_of:472")
	return a


static func begin_load(session: Object) -> void:
	var zzt := Time.get_ticks_usec()
	adapter_of(session).begin_staged_load()


func _take_restored(s: ValleySession) -> void:
	var zzt := Time.get_ticks_usec()
	var ad := adapter_of(s)
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _take_restored:481")
	if ad.load_seq != _seen_load:
		_seen_load = ad.load_seq
		told = ad.staged.duplicate()
		_read_key = ""
		_shunned.clear()
	zzt = LoadTrace.zz(zzt, "valley_sickness.gd _take_restored:486")
	ad.live = weakref(self)

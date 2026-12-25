class_name ValleyFamily
extends Node3D
## Lane N family (docs/cloud/n/reach/family.md): courtship, marriage, children, the heir who plays on, pets, the dice
## table and the performer's barrel, in the walked valley. One node under LivingValley (`ValleyFamily.of(valley)`),
## built from ONE line in ValleyEconomyBinding.after_world_ready. The rules are FamilyHeirPetsSim's
## (`session.livelihoods.family`); every change goes through `ValleySession.submit_sim_command` (the bus, the one
## purse reconcile and the causal ripples), so its state saves with the journey in the livelihoods section (TRVL
## livelihoods_json). This node keeps no state of its own that a save needs: what it adds to the sim's records
## (a suitor's resident key and last day, the wedding day, a pet's follow mode) rides inside those records.
##
## Where the player meets it:
##   - talk: a resident who is free to be courted shows "Court <name>" in the talk menu (ValleyTalk, two one-line
##     hooks); walks and gifts once a day each, their traits weigh them; refusals; proposing at approval 80;
##   - the green: the day after a yes, between 07:00 and 20:00, the interact key on the green holds the wedding; the
##     spouse moves in where the player lives (the Flagon, or the home a home lane gives through `player_home_lot`);
##   - children come over the days (bounded), the eldest is the heir; the spouse's "Our family" topic names an heir
##     or hands the family's road on; with combat.permadeath the player's death hands it on (the heir plays on, with
##     the purse less the tax, the horse, the goods, the standing carried) and the town remembers the parent;
##   - the Flagon's forecourt: a stray hound and a stray cat to take home (fed, follow, stay, the whistle calls them),
##     the dice table (stakes under a house limit a night) and the performer's barrel (tips by skill and crowd).
## Per slot (the local slot drives the scene; state is keyed by slot); RealmRng only; visuals off in headless.

const NODE_NAME := "ValleyFamily"
const DOC := "valley_family"
const ScreenWords := preload("res://ui/kit/screen_words.gd")
const E := preload("res://people/people_enums.gd")
const TICK_S := 0.25
## The first hour's name for each thing the key reaches here (ValleyFirstHour.may_meet: one new system at a time).
const PACED_AS := {"table": "games", "stage": "stage", "stray": "pets", "pet": "pets"}

var host: Node = null
var world: ValleyWorld = null
var visuals := true

var table_pos := Vector3.ZERO
var stage_pos := Vector3.ZERO
var green_pos := Vector3.ZERO
var stray_pos: Dictionary = {}       # stray pet_id -> Vector3 (where it waits until taken home)
var pet_pos: Dictionary = {}         # "slot:pet_id" -> Vector3 (the local slot's pets in the world)
var last_prompt := ""
var last_set: Dictionary = {}    # the last set played from the card: {lines, result} (tests)
var _set: Dictionary = {}        # the set playing now (start_set): {slot, act, beat, t, played, crowd, lines}
var last_toast := ""
var last_remark := ""
var last_result: Dictionary = {}     # the last card or talk action's outcome (tests and tools read it)
var remarks: Array = []              # [{who, text}] said by residents about the player's doings
var births := 0
var successions := 0

var _stake: Dictionary = {}          # slot -> chosen stake (cp)
var _sleight: Dictionary = {}        # slot -> true while he means to cheat at the table (ValleyTavern)
var _hand: Dictionary = {}           # the hand of one-and-twenty on the table: {slot, round_id, stake, draws, sleight}
var _songs := false                  # the barrel's card shows tonight's ballads
var _card: InteractionCardPresenter = null
var _card_kind := ""
var _card_ref := ""
var _card_slot := 0
var _there: Dictionary = {}           # the country town's house whose table or barrel is open (ValleyTownHouse.here_of); {}: the Flagon's
var _accum := 0.0
var _day_seen := -1
var _prompt_owned := false
var _remembered: Dictionary = {}     # "gen:npc" -> true (one remembrance line per resident per generation)
var _orig_home: Dictionary = {}      # resident key -> their own home lot (while they live with the player)
var _death_pending := -1.0
var _yard: StandIns = null           # the dice table, the cask, the strays and the pets as drawn
var _pet_bodies: Dictionary = {}     # "slot:pet_id" or "stray:pet_id" -> the animal's record in _yard


static func of(p_host: Node) -> ValleyFamily:
	var zzt := Time.get_ticks_usec()
	var n := p_host.get_node_or_null(NODE_NAME)
	zzt = LoadTrace.zz(zzt, "valley_family.gd of:71")
	if n is ValleyFamily:
		return n as ValleyFamily
	zzt = LoadTrace.zz(zzt, "valley_family.gd of:73")
	var nb := ValleyFamily.new()
	zzt = LoadTrace.zz(zzt, "valley_family.gd of:74")
	nb.name = NODE_NAME
	zzt = LoadTrace.zz(zzt, "valley_family.gd of:75")
	nb.host = p_host
	zzt = LoadTrace.zz(zzt, "valley_family.gd of:76")
	p_host.add_child(nb)
	zzt = LoadTrace.zz(zzt, "valley_family.gd of:77")
	return nb


static func doc() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return AiData.load_doc(DOC)


static func sec(key: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return doc().get(key, {}) as Dictionary


## `word` in the name of the house and town that stand behind the open card.
func say(key: String) -> String:
	var zzt := Time.get_ticks_usec()
	var w := ValleyTownHouse.word("tavern", key, _there) if not _there.is_empty() else ""
	zzt = LoadTrace.zz(zzt, "valley_family.gd say:91")
	return w if w != "" else word(key)


## Where the table or the barrel in use stands, and the town it is in (0: home).
func table_at() -> Vector3:
	var zzt := Time.get_ticks_usec()
	return _there["pos"] if not _there.is_empty() else table_pos


func stage_at() -> Vector3:
	var zzt := Time.get_ticks_usec()
	return _there["pos"] if not _there.is_empty() else stage_pos


func town_id() -> int:
	var zzt := Time.get_ticks_usec()
	return int(_there.get("id", 0))


## Folk about within `r_m` of `at`, [{who, pos}], in whichever town the open card stands.
func folk(at: Vector3, r_m: float) -> Array:
	var zzt := Time.get_ticks_usec()
	if not _there.is_empty():
		return ValleyTownHouse.folk(host, _there, r_m)
	zzt = LoadTrace.zz(zzt, "valley_family.gd folk:111")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_family.gd folk:112")
	var r := _residents()
	zzt = LoadTrace.zz(zzt, "valley_family.gd folk:113")
	if r != null:
		for a: ValleyResidents.Agent in r.agents:
			if (a.phase == ValleyResidents.PH_AT or a.phase == ValleyResidents.PH_WALK) and a.pos.distance_to(at) <= r_m:
				out.append({"who": a.speaker, "pos": a.pos})
	zzt = LoadTrace.zz(zzt, "valley_family.gd folk:117")
	return out


static func word(key: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String((doc().get("words", {}) as Dictionary).get(key, key))


func _slot() -> int:
	var zzt := Time.get_ticks_usec()
	return int(host.get("local_slot")) if host != null else 0


func _session() -> ValleySession:
	var zzt := Time.get_ticks_usec()
	var s: Variant = host.get("session") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_family.gd _session:130")
	return s as ValleySession if s is ValleySession else null


func _family() -> FamilyHeirPetsSim:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_family.gd _family:135")
	return s.livelihoods.family if s != null and s.livelihoods != null else null


func _actor(slot: int) -> RigActor:
	var zzt := Time.get_ticks_usec()
	if host == null or slot != _slot():
		return null
	zzt = LoadTrace.zz(zzt, "valley_family.gd _actor:141")
	var a: Variant = host.get("player_actor")
	zzt = LoadTrace.zz(zzt, "valley_family.gd _actor:142")
	return a as RigActor if (a is RigActor and is_instance_valid(a)) else null


func _residents() -> ValleyResidents:
	var zzt := Time.get_ticks_usec()
	var ai: Variant = host.get("ai_director") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_family.gd _residents:147")
	if ai is AiDirector and (ai as AiDirector).residents != null and is_instance_valid((ai as AiDirector).residents):
		return (ai as AiDirector).residents
	zzt = LoadTrace.zz(zzt, "valley_family.gd _residents:149")
	return null


func _store() -> Object:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_family.gd _store:154")
	return s.deeds.ensure() if s != null and s.deeds != null else null


func _player_person(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_family.gd _player_person:159")
	return s.deeds.person_of(slot) if s != null and s.deeds != null else 0


## The valley's day (Chronicle ticks are minutes).
func day() -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_family.gd day:165")
	if s == null or s.chronicle == null:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_family.gd day:167")
	return int(s.chronicle.call(&"get_tick")) / 1440


## The valley's hour by the Chronicle's tick (the same clock `day()` reads; a night's rest sets both it and the sky).
func minute_of_day() -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_family.gd minute_of_day:173")
	if s == null or s.chronicle == null:
		return FlagonDoor.valley_minute_of_day(host)
	zzt = LoadTrace.zz(zzt, "valley_family.gd minute_of_day:175")
	return posmod(int(s.chronicle.call(&"get_tick")), 1440)


func _seed() -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_family.gd _seed:180")
	return int(s.world_seed) if s != null else 1


func state(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var f := _family()
	zzt = LoadTrace.zz(zzt, "valley_family.gd state:185")
	return f.state_of(slot) if f != null else {}


func _live_state(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var f := _family()
	zzt = LoadTrace.zz(zzt, "valley_family.gd _live_state:190")
	return f.ensure_slot(slot) if f != null else {}


func submit(slot: int, op: StringName, args: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_family.gd submit:195")
	if s == null:
		return {"ok": false, "error": "no_session"}
	zzt = LoadTrace.zz(zzt, "valley_family.gd submit:197")
	var r := s.submit_sim_command(slot, op, args)
	zzt = LoadTrace.zz(zzt, "valley_family.gd submit:198")
	if s.deeds != null:
		s.deeds.reconcile_purse(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd submit:200")
	return r


func coin(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_family.gd coin:205")
	return s.surfaces.coin_of(slot) if s != null and s.surfaces != null and s.surfaces.has_player(slot) else 0


func _pay(slot: int, cp: int, to_npc: int = 0) -> bool:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_family.gd _pay:210")
	if s == null or cp <= 0 or coin(slot) < cp:
		return cp <= 0
	zzt = LoadTrace.zz(zzt, "valley_family.gd _pay:212")
	s.surfaces.credit_coin(slot, -cp)
	zzt = LoadTrace.zz(zzt, "valley_family.gd _pay:213")
	if s.purse != null:
		s.purse.reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd _pay:215")
	if s.deeds != null:
		s.deeds.reconcile_purse(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd _pay:217")
	var st: Object = _store()
	zzt = LoadTrace.zz(zzt, "valley_family.gd _pay:218")
	if to_npc != 0 and st != null and (st.get(&"persons") as Dictionary).has(to_npc):
		var row: Dictionary = (st.get(&"persons") as Dictionary)[to_npc]
		row["wealth"] = int(row["wealth"]) + cp * E.FX_ONE
		st.call(&"_touch", "persons", to_npc)
	zzt = LoadTrace.zz(zzt, "valley_family.gd _pay:222")
	return true


# ------------------------------------------------------------------ building

## Places the dice table, the performer's barrel and the strays by the Flagon, finds the green, and names the
## lineage after the player's own Person on a fresh journey. Idempotent per world.
func build(p_world: ValleyWorld, p_visuals: bool = DisplayServer.get_name() != "headless") -> void:
	var zzt := Time.get_ticks_usec()
	if p_world == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_family.gd build:232")
	world = p_world
	zzt = LoadTrace.zz(zzt, "valley_family.gd build:233")
	visuals = p_visuals
	zzt = LoadTrace.zz(zzt, "valley_family.gd build:234")
	process_physics_priority = 100     # after the player's body has moved this frame, so the prompt is where he stands
	zzt = LoadTrace.zz(zzt, "valley_family.gd build:235")
	var door := Vector3.ZERO
	zzt = LoadTrace.zz(zzt, "valley_family.gd build:236")
	var out := Vector3(0, 0, 1)
	zzt = LoadTrace.zz(zzt, "valley_family.gd build:237")
	var fd := FlagonDoor.of(host)
	zzt = LoadTrace.zz(zzt, "valley_family.gd build:238")
	var e := fd.entry()
	zzt = LoadTrace.zz(zzt, "valley_family.gd build:239")
	if not e.is_empty():
		door = e["door"] as Vector3
		out = (e["out_dir"] as Vector3).normalized()
	elif world.anchors.has("tavern_door"):
		door = world.world_pos(Vector3(world.anchors.tavern_door))
	zzt = LoadTrace.zz(zzt, "valley_family.gd build:244")
	var side := Vector3(-out.z, 0.0, out.x)
	zzt = LoadTrace.zz(zzt, "valley_family.gd build:245")
	table_pos = _ground(_off(door, out, side, sec("table").get("offset", [6.0, 4.0])))
	zzt = LoadTrace.zz(zzt, "valley_family.gd build:246")
	stage_pos = _ground(_off(door, out, side, sec("stage").get("offset", [6.0, -4.0])))
	zzt = LoadTrace.zz(zzt, "valley_family.gd build:247")
	stray_pos.clear()
	zzt = LoadTrace.zz(zzt, "valley_family.gd build:248")
	for s_v: Variant in (sec("pets").get("strays", []) as Array):
		var sd := s_v as Dictionary
		stray_pos[String(sd["pet_id"])] = _ground(_off(door, out, side, sd.get("offset", [4.0, 0.0])))
	zzt = LoadTrace.zz(zzt, "valley_family.gd build:251")
	green_pos = _ground(world.world_pos(Vector3(world.anchors.green_centre))) if world.anchors.has("green_centre") else door
	zzt = LoadTrace.zz(zzt, "valley_family.gd build:252")
	_name_lineage(_slot())
	zzt = LoadTrace.zz(zzt, "valley_family.gd build:253")
	if _family() != null:
		_family().heir_ready = _heir_ready
	zzt = LoadTrace.zz(zzt, "valley_family.gd build:255")
	_place_pets(_slot())
	zzt = LoadTrace.zz(zzt, "valley_family.gd build:256")
	_build_visuals()
	zzt = LoadTrace.zz(zzt, "valley_family.gd build:257")
	_day_seen = day()
	zzt = LoadTrace.zz(zzt, "valley_family.gd build:258")
	var a := _actor(_slot())
	zzt = LoadTrace.zz(zzt, "valley_family.gd build:259")
	if a != null and not a.died.is_connected(_on_player_died):
		a.died.connect(_on_player_died)


static func _off(door: Vector3, out: Vector3, side: Vector3, o: Variant) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var arr: Array = o if o is Array else [0.0, 0.0]
	zzt = LoadTrace.zz(zzt, "valley_family.gd _off:265")
	return door + out * float(arr[0]) + side * float(arr[1])


func _ground(p: Vector3) -> Vector3:
	var zzt := Time.get_ticks_usec()
	return Vector3(p.x, float(world.ground_y_at(p.x, p.z)), p.z) if world != null else p


## A fresh journey's lineage carries the player's Person's name (the sim's default is a stand-in).
func _name_lineage(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var st := _live_state(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd _name_lineage:275")
	var store: Object = _store()
	zzt = LoadTrace.zz(zzt, "valley_family.gd _name_lineage:276")
	var pid := _player_person(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd _name_lineage:277")
	if st.is_empty() or store == null or pid == 0 or int(st["generation"]) != 1 or not (st["lineage_history"] as Array).is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_family.gd _name_lineage:279")
	if bool(st.get("named_from_person", false)):
		return
	zzt = LoadTrace.zz(zzt, "valley_family.gd _name_lineage:281")
	var full := String(store.call(&"display_name", pid)).strip_edges()
	zzt = LoadTrace.zz(zzt, "valley_family.gd _name_lineage:282")
	if full == "" or full == "someone" or full.left(1) != full.left(1).to_upper():
		return   # no character name yet ("a stranger"): keep the stand-in
	zzt = LoadTrace.zz(zzt, "valley_family.gd _name_lineage:284")
	var parts := full.split(" ", false)
	zzt = LoadTrace.zz(zzt, "valley_family.gd _name_lineage:285")
	st["given_name"] = parts[0]
	zzt = LoadTrace.zz(zzt, "valley_family.gd _name_lineage:286")
	st["surname"] = parts[parts.size() - 1] if parts.size() > 1 else String(st["surname"])
	zzt = LoadTrace.zz(zzt, "valley_family.gd _name_lineage:287")
	st["full_name"] = full
	zzt = LoadTrace.zz(zzt, "valley_family.gd _name_lineage:288")
	st["named_from_person"] = true


func _place_pets(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var a := _actor(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd _place_pets:293")
	var pets: Dictionary = state(slot).get("pets", {})
	zzt = LoadTrace.zz(zzt, "valley_family.gd _place_pets:294")
	var i := 0
	zzt = LoadTrace.zz(zzt, "valley_family.gd _place_pets:295")
	for pk: Variant in pets.keys():
		var key := "%d:%s" % [slot, String(pk)]
		if not pet_pos.has(key):
			var base: Vector3 = a.global_position if a != null else table_pos
			pet_pos[key] = _ground(base + Vector3(1.5 + float(i), 0.0, 1.5))
		i += 1


func _build_visuals() -> void:
	var zzt := Time.get_ticks_usec()
	if not visuals or not StandIns.shown():
		return
	zzt = LoadTrace.zz(zzt, "valley_family.gd _build_visuals:306")
	if _yard == null:
		_yard = StandIns.new()
		_yard.name = "FamilyYard"
		_yard.host = host
		add_child(_yard)
	else:
		_yard.clear()
	zzt = LoadTrace.zz(zzt, "valley_family.gd _build_visuals:313")
	_pet_bodies.clear()
	zzt = LoadTrace.zz(zzt, "valley_family.gd _build_visuals:314")
	var door: Vector3 = FlagonDoor.of(host).entry().get("door", table_pos)
	zzt = LoadTrace.zz(zzt, "valley_family.gd _build_visuals:315")
	var out := StandIns.yaw_to(door, (table_pos + stage_pos) * 0.5)
	zzt = LoadTrace.zz(zzt, "valley_family.gd _build_visuals:316")
	_yard.prop([["dice_table", Vector3.ZERO, 0.0], ["stool", Vector3(-0.95, 0.0, 0.1), 0.0], ["stool", Vector3(0.95, 0.0, -0.15), 0.0]], table_pos, out, true)
	zzt = LoadTrace.zz(zzt, "valley_family.gd _build_visuals:317")
	_yard.prop([["barrel", Vector3.ZERO, 0.0], ["lute_case", Vector3(-0.85, 0.0, 0.1), PI * 0.5], ["minstrel_hat", Vector3(0.1, 0.0, 0.85), 0.0]], stage_pos, out, true)
	zzt = LoadTrace.zz(zzt, "valley_family.gd _build_visuals:318")
	for sid: Variant in stray_pos.keys():
		_pet_bodies["stray:" + String(sid)] = _yard.beast(_pet_model(String(_stray(String(sid)).get("sim_kind", "hound"))), stray_pos[sid], out, "sit")


static func _pet_model(species: String) -> String:
	var zzt := Time.get_ticks_usec()
	return "cat" if species == "cat" else "dog"


## The drawn animal of a pet (its record in the yard's StandIns: "pos" moves it), made the first time it is asked for.
func _pet_body(key: String, species: String, at: Vector3) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _yard == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_family.gd _pet_body:330")
	if not _pet_bodies.has(key):
		_pet_bodies[key] = _yard.beast(_pet_model(species), at, 0.0, "sit" if species == "cat" else "stand")
	zzt = LoadTrace.zz(zzt, "valley_family.gd _pet_body:332")
	return _pet_bodies[key]


func _exit_tree() -> void:
	var zzt := Time.get_ticks_usec()
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
	zzt = LoadTrace.zz(zzt, "valley_family.gd _exit_tree:338")
	_clear_prompt()
	zzt = LoadTrace.zz(zzt, "valley_family.gd _exit_tree:339")
	if _family() != null and _family().heir_ready == Callable(self, &"_heir_ready"):
		_family().heir_ready = Callable()
	zzt = LoadTrace.zz(zzt, "valley_family.gd _exit_tree:341")
	var r := _residents()
	zzt = LoadTrace.zz(zzt, "valley_family.gd _exit_tree:342")
	if r != null:
		for k: Variant in _orig_home.keys():
			var ag := r.agent(String(k))
			if ag != null:
				ag.person["home"] = _orig_home[k]
	zzt = LoadTrace.zz(zzt, "valley_family.gd _exit_tree:347")
	_orig_home.clear()


# ------------------------------------------------------------------ the tick

func _physics_process(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if world == null or host == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_family.gd _physics_process:355")
	var slot := _slot()
	zzt = LoadTrace.zz(zzt, "valley_family.gd _physics_process:356")
	_move_pets(slot, dt)
	zzt = LoadTrace.zz(zzt, "valley_family.gd _physics_process:357")
	_tick_set(dt)
	zzt = LoadTrace.zz(zzt, "valley_family.gd _physics_process:358")
	_sync_prompt()      # every frame: the prompt never lags the key's decision (a running hound crosses reach fast)
	zzt = LoadTrace.zz(zzt, "valley_family.gd _physics_process:359")
	if _death_pending >= 0.0:
		_death_pending += dt
		if _death_pending >= 2.7:   # after LivingValley's own 2.5 s get-up, so the heir stands whole at home
			_death_pending = -1.0
			succeed_on_death(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd _physics_process:364")
	_accum += dt
	zzt = LoadTrace.zz(zzt, "valley_family.gd _physics_process:365")
	if _accum < TICK_S:
		return
	zzt = LoadTrace.zz(zzt, "valley_family.gd _physics_process:367")
	_accum = 0.0
	zzt = LoadTrace.zz(zzt, "valley_family.gd _physics_process:368")
	var d := day()
	zzt = LoadTrace.zz(zzt, "valley_family.gd _physics_process:369")
	if d != _day_seen:
		var from := _day_seen
		_day_seen = d
		if from >= 0 and d > from:
			on_new_day(slot, d)
	zzt = LoadTrace.zz(zzt, "valley_family.gd _physics_process:374")
	_keep_spouse_home(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd _physics_process:375")
	_name_lineage(slot)


## The day turned over (a night's rest, or the clock running): children come, pets grow hungry (the sim's own day
## tick does that through ValleySession.advance_world_days).
func on_new_day(slot: int, d: int) -> void:
	var zzt := Time.get_ticks_usec()
	var st := state(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd on_new_day:382")
	var sp: Dictionary = st.get("spouse", {})
	zzt = LoadTrace.zz(zzt, "valley_family.gd on_new_day:383")
	if sp.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_family.gd on_new_day:385")
	var ch: Dictionary = sec("children")
	zzt = LoadTrace.zz(zzt, "valley_family.gd on_new_day:386")
	var kids: Array = st.get("children", [])
	zzt = LoadTrace.zz(zzt, "valley_family.gd on_new_day:387")
	if kids.size() >= int(ch.get("max", 3)):
		return
	zzt = LoadTrace.zz(zzt, "valley_family.gd on_new_day:389")
	var wed := int(sp.get("wed_day", d))
	zzt = LoadTrace.zz(zzt, "valley_family.gd on_new_day:390")
	var last := wed
	zzt = LoadTrace.zz(zzt, "valley_family.gd on_new_day:391")
	for c_v: Variant in kids:
		last = maxi(last, int((c_v as Dictionary).get("born_day", wed)))
	zzt = LoadTrace.zz(zzt, "valley_family.gd on_new_day:393")
	var need := int(ch.get("first_after_days", 2)) if kids.is_empty() else int(ch.get("every_days", 3))
	zzt = LoadTrace.zz(zzt, "valley_family.gd on_new_day:394")
	if d - last < need:
		return
	zzt = LoadTrace.zz(zzt, "valley_family.gd on_new_day:396")
	var names: Array = ch.get("names", [ScreenWords.w("valley.family.wren")])
	zzt = LoadTrace.zz(zzt, "valley_family.gd on_new_day:397")
	var seq := int(st.get("next_child_seq", 1))
	zzt = LoadTrace.zz(zzt, "valley_family.gd on_new_day:398")
	var gen := int(st.get("generation", 1))
	zzt = LoadTrace.zz(zzt, "valley_family.gd on_new_day:399")
	var idx := RealmRng.draw_int_range(_seed(), RealmRng.hash_string("family_child:%d" % slot), RealmRng.STREAM_DEM_BIRTH, gen * 100 + seq, 0, 0, names.size() - 1)
	zzt = LoadTrace.zz(zzt, "valley_family.gd on_new_day:400")
	var nm := String(names[idx])
	zzt = LoadTrace.zz(zzt, "valley_family.gd on_new_day:401")
	for c_v: Variant in kids:
		if String((c_v as Dictionary).get("given_name", "")) == nm:
			nm = String(names[(idx + seq) % names.size()])
	zzt = LoadTrace.zz(zzt, "valley_family.gd on_new_day:404")
	var r := submit(slot, &"family_welcome_child", {"child_name": nm})
	zzt = LoadTrace.zz(zzt, "valley_family.gd on_new_day:405")
	if not bool(r.get("ok", false)):
		return
	zzt = LoadTrace.zz(zzt, "valley_family.gd on_new_day:407")
	var live := _live_state(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd on_new_day:408")
	var arr: Array = live.get("children", [])
	zzt = LoadTrace.zz(zzt, "valley_family.gd on_new_day:409")
	if not arr.is_empty():
		var child: Dictionary = arr[arr.size() - 1]
		child["born_day"] = d
		child["person"] = _add_child_person(slot, child)
	zzt = LoadTrace.zz(zzt, "valley_family.gd on_new_day:413")
	births += 1
	zzt = LoadTrace.zz(zzt, "valley_family.gd on_new_day:414")
	var full := "%s %s" % [nm, String(live.get("surname", ""))]
	zzt = LoadTrace.zz(zzt, "valley_family.gd on_new_day:415")
	var note := word("notice_child") % [full, String(live.get("full_name", "")), String(sp.get("name", ""))]
	zzt = LoadTrace.zz(zzt, "valley_family.gd on_new_day:416")
	var hm := _home_node()
	zzt = LoadTrace.zz(zzt, "valley_family.gd on_new_day:417")
	if hm != null and hm.has_method(&"child_notice"):  # lane N weave: born in the family's own house
		var at_home := String(hm.call(&"child_notice", slot, full, String(live.get("full_name", "")), String(sp.get("name", ""))))
		note = at_home if at_home != "" else note
	zzt = LoadTrace.zz(zzt, "valley_family.gd on_new_day:420")
	_notice(slot, "event.Birth", note)
	zzt = LoadTrace.zz(zzt, "valley_family.gd on_new_day:421")
	_toast(word("toast_child") % full)


## The child as one of Belorgard's people (a Person row, the parent's kin), so the town's store knows them.
func _add_child_person(slot: int, child: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var store: Object = _store()
	zzt = LoadTrace.zz(zzt, "valley_family.gd _add_child_person:427")
	var pid := _player_person(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd _add_child_person:428")
	if store == null:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_family.gd _add_child_person:430")
	var key := "family_%d_%s" % [slot, String(child.get("heir_id", ""))]
	zzt = LoadTrace.zz(zzt, "valley_family.gd _add_child_person:431")
	var id: int = store.call(&"add_person", {"key": key, "name": "%s %s" % [String(child["given_name"]), String(child["surname"])],
		"first": String(child["given_name"]), "role": "role.laborer", "age_band": "child", "sex": "x", "wealth": 0,
		"home": store.get(&"venue"), "location": store.get(&"venue")})
	zzt = LoadTrace.zz(zzt, "valley_family.gd _add_child_person:434")
	if id != 0 and pid != 0:
		(store.get(&"persons") as Dictionary)[id]["parent"] = pid
		store.call(&"nudge_rel", id, pid, 400, 60, E.B_KIN)
		store.call(&"nudge_rel", pid, id, 400, 60, E.B_KIN)
	zzt = LoadTrace.zz(zzt, "valley_family.gd _add_child_person:438")
	return id


# ------------------------------------------------------------------ the spouse at home

## Where the spouse sleeps: a home lane's lot when it gives one the residents can walk to
## (`ValleyWeave.resident_home_lot(slot)`: the finished homestead, or a house bought in town), else the Flagon.
func home_lot(slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var hm := _home_node()
	zzt = LoadTrace.zz(zzt, "valley_family.gd home_lot:447")
	if hm != null and hm.has_method(&"resident_home_lot"):
		var lot := String(hm.call(&"resident_home_lot", slot))
		var r := _residents()
		if lot != "" and (r == null or r.places == null or r.places.homes.has(lot)):
			return lot
	zzt = LoadTrace.zz(zzt, "valley_family.gd home_lot:452")
	return String(sec("home").get("default_lot", "sunken_flagon_tavern"))


## What the player calls home in the toast: their own house once a home lane has finished it, else the Flagon.
func home_label(slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var hm := _home_node()
	zzt = LoadTrace.zz(zzt, "valley_family.gd home_label:458")
	if hm != null and hm.has_method(&"house_ready") and bool(hm.call(&"house_ready", slot)):
		if hm.has_method(&"house_label") and String(hm.call(&"house_label", slot)) != "":
			return String(hm.call(&"house_label", slot))  # lane N weave: the house by its plan ("your cottage")
		return String(sec("home").get("house_label", ScreenWords.w("valley.family.your_house")))
	zzt = LoadTrace.zz(zzt, "valley_family.gd home_label:462")
	return String(sec("home").get("label", "home"))


func _home_node() -> Node:
	var zzt := Time.get_ticks_usec()
	if host == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_family.gd _home_node:468")
	for nm: String in ["ValleyWeave", "ValleyHomestead", "ValleyHome"]:  # lane N weave first: the finished homestead
		var n := host.get_node_or_null(nm)
		if n != null:
			return n
	zzt = LoadTrace.zz(zzt, "valley_family.gd _home_node:472")
	return null


func _keep_spouse_home(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var r := _residents()
	zzt = LoadTrace.zz(zzt, "valley_family.gd _keep_spouse_home:477")
	if r == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_family.gd _keep_spouse_home:479")
	var sp: Dictionary = state(slot).get("spouse", {})
	zzt = LoadTrace.zz(zzt, "valley_family.gd _keep_spouse_home:480")
	var key := String(sp.get("key", ""))
	zzt = LoadTrace.zz(zzt, "valley_family.gd _keep_spouse_home:481")
	for k: Variant in _orig_home.keys():
		if String(k) != key:
			var ag0 := r.agent(String(k))
			if ag0 != null:
				ag0.person["home"] = _orig_home[k]
			_orig_home.erase(k)
	zzt = LoadTrace.zz(zzt, "valley_family.gd _keep_spouse_home:487")
	if key == "":
		return
	zzt = LoadTrace.zz(zzt, "valley_family.gd _keep_spouse_home:489")
	var ag := r.agent(key)
	zzt = LoadTrace.zz(zzt, "valley_family.gd _keep_spouse_home:490")
	if ag == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_family.gd _keep_spouse_home:492")
	var lot := home_lot(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd _keep_spouse_home:493")
	if String(ag.person.get("home", "")) != lot:
		if not _orig_home.has(key):
			_orig_home[key] = String(ag.person.get("home", ""))
		ag.person["home"] = lot
		# Out of sight behind the old door, or on the way to it: the new door is theirs from now on.
		if r.places != null and r.places.homes.has(lot):
			var door := (r.places.homes[lot] as Dictionary)["door"] as Vector2
			if ag.phase == ValleyResidents.PH_INDOORS:
				ag.pos = r.places.ground(door)
			elif ag.phase == ValleyResidents.PH_WALK and ag.final_phase == ValleyResidents.PH_INDOORS:
				r._route(ag, door)


func spouse_home(slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var r := _residents()
	zzt = LoadTrace.zz(zzt, "valley_family.gd spouse_home:508")
	var key := String((state(slot).get("spouse", {}) as Dictionary).get("key", ""))
	zzt = LoadTrace.zz(zzt, "valley_family.gd spouse_home:509")
	var ag := r.agent(key) if r != null and key != "" else null
	zzt = LoadTrace.zz(zzt, "valley_family.gd spouse_home:510")
	return String(ag.person.get("home", "")) if ag != null else ""


# ------------------------------------------------------------------ courtship (talk hooks)

func _npc_key(npc: int) -> String:
	var zzt := Time.get_ticks_usec()
	var st: Object = _store()
	zzt = LoadTrace.zz(zzt, "valley_family.gd _npc_key:517")
	return String((st.get(&"extra") as Dictionary).get(npc, {}).get("key", "")) if st != null else ""


func _suitor(slot: int, npc: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (state(slot).get("suitors", {}) as Dictionary).get(str(npc), {}) as Dictionary


func is_spouse(slot: int, npc: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return npc != 0 and int((state(slot).get("spouse", {}) as Dictionary).get("npc_id", 0)) == npc


## Planted fault for the tests: nobody asks whose child the heir is (QA ROWS_3: "Court Orin", his own parent).
static var planted_kin_blind := false


## Kin of the slot's hero: his parents, his children, whoever was wed to the one whose road he took up, and the parents'
## own kin (an uncle, a cousin).
func is_kin(slot: int, npc: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var store: Object = _store()
	zzt = LoadTrace.zz(zzt, "valley_family.gd is_kin:536")
	var pid := _player_person(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd is_kin:537")
	if store == null or pid == 0 or npc == 0 or npc == pid or planted_kin_blind:
		return false
	zzt = LoadTrace.zz(zzt, "valley_family.gd is_kin:539")
	var near := E.B_KIN | (0 if is_spouse(slot, npc) else E.B_SPOUSE)     # a saved journey from before knows the parent only as the old spouse
	zzt = LoadTrace.zz(zzt, "valley_family.gd is_kin:540")
	if ((int(store.call(&"bonds", npc, pid)) | int(store.call(&"bonds", pid, npc))) & near) != 0:
		return true
	zzt = LoadTrace.zz(zzt, "valley_family.gd is_kin:542")
	for r_v: Variant in (store.call(&"relationships", pid) as Array):
		var r := r_v as Dictionary
		var other := int(r.get("to", r.get("id", 0)))
		if (int(r.get("bonds", 0)) & E.B_KIN) != 0 and other != 0 and (int(store.call(&"bonds", npc, other)) & E.B_KIN) != 0:
			return true
	# By the family record too: whoever was wed to any who had this road before, and whoever is of the slot's own house.
	zzt = LoadTrace.zz(zzt, "valley_family.gd is_kin:548")
	if _npc_key(npc).begins_with("family_%d_" % slot):
		return true
	zzt = LoadTrace.zz(zzt, "valley_family.gd is_kin:550")
	for h_v: Variant in (state(slot).get("lineage_history", []) as Array):
		if int((h_v as Dictionary).get("spouse_id", 0)) == npc:
			return true
	zzt = LoadTrace.zz(zzt, "valley_family.gd is_kin:553")
	var people: Dictionary = store.get(&"persons")
	zzt = LoadTrace.zz(zzt, "valley_family.gd is_kin:554")
	var them: Dictionary = people.get(npc, {})
	zzt = LoadTrace.zz(zzt, "valley_family.gd is_kin:555")
	var mine := int((people.get(pid, {}) as Dictionary).get("parent", 0))
	zzt = LoadTrace.zz(zzt, "valley_family.gd is_kin:556")
	if int(them.get("parent", 0)) == pid or mine == npc or (mine != 0 and int(them.get("parent", 0)) == mine):
		return true
	# A journey saved after a succession, before the record kept the spouse: still written as this Person's, who has none.
	zzt = LoadTrace.zz(zzt, "valley_family.gd is_kin:559")
	return int(state(slot).get("generation", 1)) > 1 and (state(slot).get("spouse", {}) as Dictionary).is_empty() and int(them.get("spouse", 0)) == pid


## The child who would take up the road now: the named heir when grown, else the eldest who is; {} when none is.
func grown_heir(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var h := heir_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd grown_heir:565")
	if not h.is_empty() and is_grown(h):
		return h
	zzt = LoadTrace.zz(zzt, "valley_family.gd grown_heir:567")
	for c_v: Variant in (state(slot).get("children", []) as Array):
		if is_grown(c_v as Dictionary):
			return c_v as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_family.gd grown_heir:570")
	return {}


## FamilyHeirPetsSim.heir_ready while this valley stands.
func _heir_ready(_slot_i: int, c: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return is_grown(c)


## Whether child `c` is old enough to take up the road, by choice or after a death (`children.grown_after_days`).
func is_grown(c: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return planted_any_age or day() - int(c.get("born_day", -999999)) >= int(sec("children").get("grown_after_days", 20))


## Whether `npc` may be courted by `slot`: {"ok", "why"}. No kin (is_kin), grown, not wed to another, not set against the player,
## and the player not already wed.
func court_status(slot: int, npc: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var store: Object = _store()
	zzt = LoadTrace.zz(zzt, "valley_family.gd court_status:587")
	var pid := _player_person(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd court_status:588")
	if store == null or pid == 0 or npc == 0 or npc == pid:
		return {"ok": false, "why": "none"}
	zzt = LoadTrace.zz(zzt, "valley_family.gd court_status:590")
	if not (state(slot).get("spouse", {}) as Dictionary).is_empty():
		return {"ok": false, "why": "wed"}
	zzt = LoadTrace.zz(zzt, "valley_family.gd court_status:592")
	if is_kin(slot, npc):
		return {"ok": false, "why": "kin"}
	zzt = LoadTrace.zz(zzt, "valley_family.gd court_status:594")
	var c: Dictionary = sec("court")
	zzt = LoadTrace.zz(zzt, "valley_family.gd court_status:595")
	var key := _npc_key(npc)
	zzt = LoadTrace.zz(zzt, "valley_family.gd court_status:596")
	if key in (c.get("skip_keys", []) as Array) or key.begins_with("family_"):
		return {"ok": false, "why": "skip"}
	zzt = LoadTrace.zz(zzt, "valley_family.gd court_status:598")
	var p: Dictionary = store.call(&"person", npc)
	zzt = LoadTrace.zz(zzt, "valley_family.gd court_status:599")
	if p.is_empty() or not (String(p.get("age_band", "adult")) in (c.get("ages", ["adult"]) as Array)):
		return {"ok": false, "why": "age"}
	zzt = LoadTrace.zz(zzt, "valley_family.gd court_status:601")
	if int(p.get("spouse", 0)) != 0 and int(p.get("spouse", 0)) != pid:
		return {"ok": false, "why": "wed_other"}
	zzt = LoadTrace.zz(zzt, "valley_family.gd court_status:603")
	if int(store.call(&"opinion", npc, pid)) < int(c.get("min_opinion_pm", -150)):
		return {"ok": false, "why": "cold"}
	zzt = LoadTrace.zz(zzt, "valley_family.gd court_status:605")
	return {"ok": true, "why": ""}


## Deterministic per world and resident: some folk are simply not looking (their own life).
func not_looking(npc_key: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var share := float(sec("court").get("not_looking_share", 0.2))
	zzt = LoadTrace.zz(zzt, "valley_family.gd not_looking:611")
	return RealmRng.draw_f01(_seed(), AiData.key_id(npc_key), RealmRng.STREAM_DEM_MARRIAGE, 0, 0) < share


func _traits(npc: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var store: Object = _store()
	zzt = LoadTrace.zz(zzt, "valley_family.gd _traits:616")
	var p: Dictionary = store.call(&"person", npc) if store != null else {}
	zzt = LoadTrace.zz(zzt, "valley_family.gd _traits:617")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_family.gd _traits:618")
	var t: Variant = p.get("traits", [])
	zzt = LoadTrace.zz(zzt, "valley_family.gd _traits:619")
	if t is PackedInt32Array or t is Array:
		for v: Variant in t:
			out.append(int(v))
	zzt = LoadTrace.zz(zzt, "valley_family.gd _traits:622")
	while out.size() < 8:
		out.append(0)
	zzt = LoadTrace.zz(zzt, "valley_family.gd _traits:624")
	return out


func favorite_gift(npc: int) -> String:
	var zzt := Time.get_ticks_usec()
	var store: Object = _store()
	zzt = LoadTrace.zz(zzt, "valley_family.gd favorite_gift:629")
	var role := String((store.call(&"person", npc) as Dictionary).get("role", "")) if store != null else ""
	zzt = LoadTrace.zz(zzt, "valley_family.gd favorite_gift:630")
	return String((sec("favorite_by_role") as Dictionary).get(role, "honey_cake"))


func disliked_gift(npc: int) -> String:
	var zzt := Time.get_ticks_usec()
	var fav := favorite_gift(npc)
	zzt = LoadTrace.zz(zzt, "valley_family.gd disliked_gift:635")
	var gifts: Array = doc().get("gifts", [])
	zzt = LoadTrace.zz(zzt, "valley_family.gd disliked_gift:636")
	for i in gifts.size():
		if String((gifts[i] as Dictionary)["id"]) == fav:
			return String((gifts[(i + 1) % gifts.size()] as Dictionary)["id"]) if E.pole(_traits(npc), &"greedy") < -30 else ""
	zzt = LoadTrace.zz(zzt, "valley_family.gd disliked_gift:639")
	return ""


func _ensure_suitor(slot: int, npc: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _suitor(slot, npc)
	zzt = LoadTrace.zz(zzt, "valley_family.gd _ensure_suitor:644")
	if not s.is_empty():
		return s
	zzt = LoadTrace.zz(zzt, "valley_family.gd _ensure_suitor:646")
	var store: Object = _store()
	zzt = LoadTrace.zz(zzt, "valley_family.gd _ensure_suitor:647")
	var pid := _player_person(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd _ensure_suitor:648")
	var c: Dictionary = sec("court")
	zzt = LoadTrace.zz(zzt, "valley_family.gd _ensure_suitor:649")
	var op := int(store.call(&"opinion", npc, pid)) if store != null else 0
	zzt = LoadTrace.zz(zzt, "valley_family.gd _ensure_suitor:650")
	var init := clampi(25 + op / 20, int(c.get("initial_approval_min", 10)), int(c.get("initial_approval_max", 40)))
	zzt = LoadTrace.zz(zzt, "valley_family.gd _ensure_suitor:651")
	var r := submit(slot, &"family_register_suitor", {"npc_id": npc, "name": String(store.call(&"display_name", npc)),
		"favorite_gift": favorite_gift(npc), "disliked_gift": disliked_gift(npc), "initial_approval": init})
	zzt = LoadTrace.zz(zzt, "valley_family.gd _ensure_suitor:653")
	if not bool(r.get("ok", false)):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_family.gd _ensure_suitor:655")
	var live: Dictionary = (_live_state(slot)["suitors"] as Dictionary).get(str(npc), {})
	zzt = LoadTrace.zz(zzt, "valley_family.gd _ensure_suitor:656")
	live["key"] = _npc_key(npc)
	zzt = LoadTrace.zz(zzt, "valley_family.gd _ensure_suitor:657")
	return live.duplicate(true)


## ValleyTalk._decorate's hook: the "Court" row (or the spouse's "Our family"), and one remembrance line per resident
## after a succession. Returns `resp` changed in place.
func decorate_talk(talk: ResidentTalk, resp: Dictionary, npc: int, opening: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if npc == 0 or bool(resp.get("closed", false)):
		return resp
	zzt = LoadTrace.zz(zzt, "valley_family.gd decorate_talk:665")
	var slot := talk.player_slot
	zzt = LoadTrace.zz(zzt, "valley_family.gd decorate_talk:666")
	var menu: Array = resp.get("menu", [])
	zzt = LoadTrace.zz(zzt, "valley_family.gd decorate_talk:667")
	for row: Dictionary in menu:
		if String(row.get("id", "")).begins_with("family:"):
			return resp
	zzt = LoadTrace.zz(zzt, "valley_family.gd decorate_talk:670")
	if opening:
		_remembrance(slot, npc, resp)
	zzt = LoadTrace.zz(zzt, "valley_family.gd decorate_talk:672")
	var row := {}
	zzt = LoadTrace.zz(zzt, "valley_family.gd decorate_talk:673")
	var first := _first(npc)
	zzt = LoadTrace.zz(zzt, "valley_family.gd decorate_talk:674")
	if is_spouse(slot, npc):
		row = {"id": "family:household", "label": word("household_row")}
	elif not AwayTown.is_away(host) and not _strangers(slot, npc) and court_status(slot, npc)["ok"]:   # cloud Y: he courts where he can wed
		row = {"id": "family:court", "label": word("court_row") % first}
	zzt = LoadTrace.zz(zzt, "valley_family.gd decorate_talk:678")
	if row.is_empty():
		return resp
	zzt = LoadTrace.zz(zzt, "valley_family.gd decorate_talk:680")
	var m := menu.duplicate()
	zzt = LoadTrace.zz(zzt, "valley_family.gd decorate_talk:681")
	var at := m.size()
	zzt = LoadTrace.zz(zzt, "valley_family.gd decorate_talk:682")
	for i in m.size():
		var id := String((m[i] as Dictionary).get("id", ""))
		if id == "farewell" or id.begins_with("attitude:"):
			at = i
			break
	zzt = LoadTrace.zz(zzt, "valley_family.gd decorate_talk:687")
	m.insert(at, row)
	zzt = LoadTrace.zz(zzt, "valley_family.gd decorate_talk:688")
	resp["menu"] = m
	zzt = LoadTrace.zz(zzt, "valley_family.gd decorate_talk:689")
	return resp


## Nobody is asked to walk out with him in the first talk they ever have (AUDIT_6 no. 6): from the second one on. A life
## taken up here has known them for years and counts as met.
func _strangers(slot: int, npc: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_family.gd _strangers:696")
	var svc: Object = s.deeds.dialogue if s != null and s.deeds != null else null
	zzt = LoadTrace.zz(zzt, "valley_family.gd _strangers:697")
	return svc != null and bool(svc.call(&"is_first_meeting", _player_person(slot), npc))


func _remembrance(slot: int, npc: int, resp: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var st := state(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd _remembrance:702")
	var hist: Array = st.get("lineage_history", [])
	zzt = LoadTrace.zz(zzt, "valley_family.gd _remembrance:703")
	if hist.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_family.gd _remembrance:705")
	var gen := int(st.get("generation", 1))
	zzt = LoadTrace.zz(zzt, "valley_family.gd _remembrance:706")
	var k := "%d:%d:%d" % [slot, gen, npc]
	zzt = LoadTrace.zz(zzt, "valley_family.gd _remembrance:707")
	if _remembered.has(k):
		return
	zzt = LoadTrace.zz(zzt, "valley_family.gd _remembrance:709")
	_remembered[k] = true
	zzt = LoadTrace.zz(zzt, "valley_family.gd _remembrance:710")
	var parent := String((hist[hist.size() - 1] as Dictionary).get("full_name", ""))
	zzt = LoadTrace.zz(zzt, "valley_family.gd _remembrance:711")
	var pfirst := parent.split(" ", false)[0] if parent != "" else parent
	zzt = LoadTrace.zz(zzt, "valley_family.gd _remembrance:712")
	var lines: Array = (doc().get("words", {}) as Dictionary).get("remember", [])
	zzt = LoadTrace.zz(zzt, "valley_family.gd _remembrance:713")
	if lines.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_family.gd _remembrance:715")
	var i := RealmRng.draw_int_range(_seed(), npc, RealmRng.STREAM_PPL_OPINION, gen, 7, 0, lines.size() - 1)
	zzt = LoadTrace.zz(zzt, "valley_family.gd _remembrance:716")
	var text := String(lines[i]) % [pfirst, String(st.get("given_name", ""))]
	zzt = LoadTrace.zz(zzt, "valley_family.gd _remembrance:717")
	var ls: Array = resp.get("lines", [])
	zzt = LoadTrace.zz(zzt, "valley_family.gd _remembrance:718")
	ls.append({"who": npc, "text": text, "kind": "remembrance"})
	zzt = LoadTrace.zz(zzt, "valley_family.gd _remembrance:719")
	resp["lines"] = ls
	zzt = LoadTrace.zz(zzt, "valley_family.gd _remembrance:720")
	remarks.append({"who": npc, "text": text})
	zzt = LoadTrace.zz(zzt, "valley_family.gd _remembrance:721")
	last_remark = text


static func has_menu_row(resp: Dictionary, id: String) -> bool:
	var zzt := Time.get_ticks_usec()
	for r: Variant in (resp.get("menu", []) as Array):
		if String((r as Dictionary).get("id", "")) == id:
			return true
	zzt = LoadTrace.zz(zzt, "valley_family.gd has_menu_row:728")
	return false


func _first(npc: int) -> String:
	var zzt := Time.get_ticks_usec()
	var store: Object = _store()
	zzt = LoadTrace.zz(zzt, "valley_family.gd _first:733")
	return String(store.call(&"first_name", npc)) if store != null else "them"


func _court_menu(slot: int, npc: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var first := _first(npc)
	zzt = LoadTrace.zz(zzt, "valley_family.gd _court_menu:738")
	var m: Array = [{"id": "family:walk", "label": word("court_walk") % first}]
	zzt = LoadTrace.zz(zzt, "valley_family.gd _court_menu:739")
	for g_v: Variant in (doc().get("gifts", []) as Array):
		var g := g_v as Dictionary
		m.append({"id": "family:gift:" + String(g["id"]), "label": word("court_gift") % [String(g["label"]), int(g["cost_cp"])]})
	zzt = LoadTrace.zz(zzt, "valley_family.gd _court_menu:742")
	var s := _suitor(slot, npc)
	zzt = LoadTrace.zz(zzt, "valley_family.gd _court_menu:743")
	if not s.is_empty() and int(s.get("approval", 0)) >= int(sec("court").get("propose_at", 80)) and int(s.get("betrothed_day", -1)) < 0:
		m.append({"id": "family:propose", "label": word("court_propose") % first})
	zzt = LoadTrace.zz(zzt, "valley_family.gd _court_menu:745")
	m.append({"id": "family:back", "label": word("court_back")})
	zzt = LoadTrace.zz(zzt, "valley_family.gd _court_menu:746")
	m.append({"id": "farewell", "label": ScreenWords.w("valley.family.farewell")})
	zzt = LoadTrace.zz(zzt, "valley_family.gd _court_menu:747")
	return m


func _household_menu(slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var st := state(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd _household_menu:752")
	var m: Array = []
	zzt = LoadTrace.zz(zzt, "valley_family.gd _household_menu:753")
	for c_v: Variant in (st.get("children", []) as Array):
		var c := c_v as Dictionary
		if String(c["heir_id"]) != String(st.get("designated_heir_id", "")):
			m.append({"id": "family:heir:" + String(c["heir_id"]), "label": word("household_heir") % String(c["given_name"])})
	zzt = LoadTrace.zz(zzt, "valley_family.gd _household_menu:757")
	var h := heir_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd _household_menu:758")
	if not h.is_empty() and is_grown(h):
		m.append({"id": "family:retire", "label": word("household_retire") % String(h["given_name"])})
	zzt = LoadTrace.zz(zzt, "valley_family.gd _household_menu:760")
	m.append({"id": "family:back", "label": word("court_back")})
	zzt = LoadTrace.zz(zzt, "valley_family.gd _household_menu:761")
	m.append({"id": "farewell", "label": ScreenWords.w("valley.family.farewell")})
	zzt = LoadTrace.zz(zzt, "valley_family.gd _household_menu:762")
	return m


func heir_of(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st := state(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd heir_of:767")
	for c_v: Variant in (st.get("children", []) as Array):
		if String((c_v as Dictionary)["heir_id"]) == String(st.get("designated_heir_id", "")):
			return c_v as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_family.gd heir_of:770")
	var kids: Array = st.get("children", [])
	zzt = LoadTrace.zz(zzt, "valley_family.gd heir_of:771")
	return kids[0] as Dictionary if not kids.is_empty() else {}


func _resp(talk: ResidentTalk, npc: int, lines: Array, menu: Array, outcome: String = "") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ls: Array = []
	zzt = LoadTrace.zz(zzt, "valley_family.gd _resp:776")
	for t: String in lines:
		if t != "":
			ls.append({"who": npc, "text": t, "kind": "family"})
	zzt = LoadTrace.zz(zzt, "valley_family.gd _resp:779")
	return {"npc": npc, "player": _player_person(talk.player_slot), "speaker": String(_store().call(&"display_name", npc)),
		"lines": ls, "menu": menu, "closed": false, "outcome": outcome}


## ValleyTalk._scene_choice's hook: the "family:*" rows. {} when not ours.
func talk_choice(talk: ResidentTalk, choice: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var npc := talk.talking
	zzt = LoadTrace.zz(zzt, "valley_family.gd talk_choice:786")
	var slot := talk.player_slot
	zzt = LoadTrace.zz(zzt, "valley_family.gd talk_choice:787")
	if npc == 0 or not choice.begins_with("family:"):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_family.gd talk_choice:789")
	var arg := choice.trim_prefix("family:")
	zzt = LoadTrace.zz(zzt, "valley_family.gd talk_choice:790")
	if arg == "back":
		var svc: Object = (_session().deeds.dialogue) if _session() != null else null
		var pid := _player_person(slot)
		var c: Dictionary = ResidentTalk.Ctx.build(_store(), npc, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
		var sess: Dictionary = (svc.get(&"sessions") as Dictionary).get("%d:%d" % [pid, npc], {})
		return _resp(talk, npc, [], svc.call(&"_menu", pid, npc, c, sess))
	zzt = LoadTrace.zz(zzt, "valley_family.gd talk_choice:796")
	if arg == "household":
		return _resp(talk, npc, [household_line(slot), ValleyUpbringing.heir_line(_session(), slot, String(heir_of(slot).get("given_name", "")))], _household_menu(slot))
	zzt = LoadTrace.zz(zzt, "valley_family.gd talk_choice:798")
	if arg.begins_with("heir:"):
		var r := submit(slot, &"family_designate_heir", {"heir_id": arg.trim_prefix("heir:")})
		last_result = r
		var h := heir_of(slot)
		if bool(r.get("ok", false)):
			_toast(word("toast_heir_named") % String(h.get("given_name", "")))
		return _resp(talk, npc, [household_line(slot)], _household_menu(slot), "heir")
	zzt = LoadTrace.zz(zzt, "valley_family.gd talk_choice:805")
	if arg == "retire":
		var h := heir_of(slot)
		if h.is_empty():
			return _resp(talk, npc, [word("retire_not_ready")], _household_menu(slot))
		if not is_grown(h):
			return _resp(talk, npc, [word("retire_small") % String(h["given_name"])], _household_menu(slot))
		var line := word("retire_line") % String(h["given_name"])
		var res := hand_on(slot, "retirement")
		var out := _resp(talk, npc, [line], [{"id": "farewell", "label": ScreenWords.w("valley.family.farewell")}], "succeeded" if bool(res.get("ok", false)) else "")
		return out
	# courting
	zzt = LoadTrace.zz(zzt, "valley_family.gd talk_choice:816")
	var cs := court_status(slot, npc)
	zzt = LoadTrace.zz(zzt, "valley_family.gd talk_choice:817")
	if not bool(cs["ok"]) and not is_spouse(slot, npc):
		return _resp(talk, npc, [word("refuse_cold")], [{"id": "family:back", "label": word("court_back")}, {"id": "farewell", "label": ScreenWords.w("valley.family.farewell")}])
	zzt = LoadTrace.zz(zzt, "valley_family.gd talk_choice:819")
	var key := _npc_key(npc)
	zzt = LoadTrace.zz(zzt, "valley_family.gd talk_choice:820")
	if not_looking(key):
		last_result = {"ok": false, "error": "not_looking"}
		return _resp(talk, npc, [word("refuse_not_looking")], [{"id": "family:back", "label": word("court_back")}, {"id": "farewell", "label": ScreenWords.w("valley.family.farewell")}], "refused")
	zzt = LoadTrace.zz(zzt, "valley_family.gd talk_choice:823")
	if arg == "court":
		_ensure_suitor(slot, npc)
		return _resp(talk, npc, [], _court_menu(slot, npc))
	zzt = LoadTrace.zz(zzt, "valley_family.gd talk_choice:826")
	var s := _ensure_suitor(slot, npc)
	zzt = LoadTrace.zz(zzt, "valley_family.gd talk_choice:827")
	if s.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_family.gd talk_choice:829")
	var d := day()
	zzt = LoadTrace.zz(zzt, "valley_family.gd talk_choice:830")
	var lines: Array = []
	zzt = LoadTrace.zz(zzt, "valley_family.gd talk_choice:831")
	var outcome := ""
	zzt = LoadTrace.zz(zzt, "valley_family.gd talk_choice:832")
	if arg == "walk" or arg.begins_with("gift:"):
		var what := "walk" if arg == "walk" else "gift"
		var live: Dictionary = (_live_state(slot)["suitors"] as Dictionary)[str(npc)]
		if int(live.get("last_" + what, -99)) >= d:
			last_result = {"ok": false, "error": "busy"}
			return _resp(talk, npc, [word("refuse_busy")], _court_menu(slot, npc), "refused")
		var args := {"npc_id": npc, "action_kind": "court_walk"}
		var bonus := 0
		var tw := float(sec("court").get("trait_weight", 0.08))
		var tr := _traits(npc)
		if what == "gift":
			var gid := arg.trim_prefix("gift:")
			var cost := 0
			for g_v: Variant in (doc().get("gifts", []) as Array):
				if String((g_v as Dictionary)["id"]) == gid:
					cost = int((g_v as Dictionary)["cost_cp"])
			if cost <= 0 or coin(slot) < cost:
				last_result = {"ok": false, "error": "poor"}
				return _resp(talk, npc, [word("refuse_poor")], _court_menu(slot, npc), "refused")
			_pay(slot, cost, npc)
			args = {"npc_id": npc, "action_kind": "gift", "gift_id": gid, "gift_value_cp": cost}
			bonus = int(round(float(E.pole(tr, &"greedy")) * tw))
		else:
			bonus = int(round(float(E.pole(tr, &"kind") + E.pole(tr, &"loyal")) * tw * 0.5))
		var s_sk := _session()
		bonus += court_perk_bonus(s_sk.game_session.get_subsystem(SkillBook.SUB_NAME) as SkillBook if s_sk != null and s_sk.game_session != null else null, slot)  # cloud SK
		var r := submit(slot, &"court_npc", args)
		last_result = r
		if not bool(r.get("ok", false)):
			return _resp(talk, npc, [word("refuse_busy")], _court_menu(slot, npc), "refused")
		live["last_" + what] = d
		var inner: Dictionary = r.get("result", {})
		var delta := int(inner.get("delta", 0))
		if bonus != 0:
			live["approval"] = clampi(int(live["approval"]) + bonus, -100, 100)
			live["stage"] = FamilyHeirPetsSim._courtship_stage(int(live["approval"]))
		var store: Object = _store()
		if store != null:
			store.call(&"nudge_rel", npc, _player_person(slot), (delta + bonus) * 4, 10, 0)
		if what == "gift":
			var gid2 := String(args["gift_id"])
			lines.append(word("gift_love") if gid2 == String(live.get("favorite_gift", "")) else (word("gift_hate") if gid2 == String(live.get("disliked_gift", "")) else word("gift_ok")))
		else:
			var wl: Array = (doc().get("words", {}) as Dictionary).get("walk_lines", [""])
			lines.append(String(wl[posmod(d + npc, wl.size())]))
		outcome = "courted"
	elif arg == "propose":
		var live2: Dictionary = (_live_state(slot)["suitors"] as Dictionary)[str(npc)]
		if int(live2.get("approval", 0)) < int(sec("court").get("propose_at", 80)):
			last_result = {"ok": false, "error": "approval_too_low"}
			return _resp(talk, npc, [word("refuse_low")], _court_menu(slot, npc), "refused")
		live2["betrothed_day"] = d
		lines.append(word("accept_propose"))
		last_result = {"ok": true, "betrothed": npc}
		outcome = "betrothed"
	zzt = LoadTrace.zz(zzt, "valley_family.gd talk_choice:887")
	return _resp(talk, npc, lines, _court_menu(slot, npc), outcome)


## Cloud SK: approval a courting walk or gift adds for `slot`'s charm perk (0 without the book or the perk).
static func court_perk_bonus(bk: SkillBook, slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	return roundi(bk.fx(slot, "charm.court_add")) if bk != null and bk.has_slot(slot) else 0


func household_line(slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var st := state(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd household_line:897")
	var names: Array = []
	zzt = LoadTrace.zz(zzt, "valley_family.gd household_line:898")
	for c_v: Variant in (st.get("children", []) as Array):
		var c := c_v as Dictionary
		var heir := String(c["heir_id"]) == String(st.get("designated_heir_id", ""))
		names.append(String(c["given_name"]) + (" (heir)" if heir else ""))
	zzt = LoadTrace.zz(zzt, "valley_family.gd household_line:902")
	if names.is_empty():
		return word("household_none")
	zzt = LoadTrace.zz(zzt, "valley_family.gd household_line:904")
	var h := heir_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd household_line:905")
	return word("household_line") % ", ".join(names) + ("" if is_grown(h) else " " + word("retire_small") % String(h["given_name"]))


## The betrothed suitor of `slot` ({} none): accepted a proposal, not yet wed.
func betrothed(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (state(slot).get("spouse", {}) as Dictionary).is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_family.gd betrothed:912")
	for s_v: Variant in (state(slot).get("suitors", {}) as Dictionary).values():
		var s := s_v as Dictionary
		if int(s.get("betrothed_day", -1)) >= 0 and not bool(s.get("married", false)):
			return s
	zzt = LoadTrace.zz(zzt, "valley_family.gd betrothed:916")
	return {}


func wedding_open(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var b := betrothed(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd wedding_open:921")
	if b.is_empty() or day() <= int(b.get("betrothed_day", 0)):
		return false
	zzt = LoadTrace.zz(zzt, "valley_family.gd wedding_open:923")
	var hrs: Array = sec("court").get("wed_hours", ["08:00", "20:00"])
	zzt = LoadTrace.zz(zzt, "valley_family.gd wedding_open:924")
	return AiData.in_window(minute_of_day(), AiData.parse_hm(String(hrs[0])), AiData.parse_hm(String(hrs[1])))


## The vows on the green: the sim's marriage, the Person store's spouse bond, the spouse's move, the town's notice.
func hold_wedding(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not wedding_open(slot):
		return {"ok": false, "error": "not_now"}
	zzt = LoadTrace.zz(zzt, "valley_family.gd hold_wedding:931")
	var b := betrothed(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd hold_wedding:932")
	var npc := int(b["npc_id"])
	zzt = LoadTrace.zz(zzt, "valley_family.gd hold_wedding:933")
	var r := submit(slot, &"family_marry", {"npc_id": npc})
	zzt = LoadTrace.zz(zzt, "valley_family.gd hold_wedding:934")
	last_result = r
	zzt = LoadTrace.zz(zzt, "valley_family.gd hold_wedding:935")
	if not bool(r.get("ok", false)):
		return r
	zzt = LoadTrace.zz(zzt, "valley_family.gd hold_wedding:937")
	var live := _live_state(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd hold_wedding:938")
	var sp: Dictionary = live["spouse"]
	zzt = LoadTrace.zz(zzt, "valley_family.gd hold_wedding:939")
	sp["wed_day"] = day()
	zzt = LoadTrace.zz(zzt, "valley_family.gd hold_wedding:940")
	sp["key"] = String(b.get("key", _npc_key(npc)))
	zzt = LoadTrace.zz(zzt, "valley_family.gd hold_wedding:941")
	var store: Object = _store()
	zzt = LoadTrace.zz(zzt, "valley_family.gd hold_wedding:942")
	var pid := _player_person(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd hold_wedding:943")
	if store != null and pid != 0:
		(store.get(&"persons") as Dictionary)[npc]["spouse"] = pid
		(store.get(&"persons") as Dictionary)[pid]["spouse"] = npc
		store.call(&"nudge_rel", npc, pid, 300, 80, E.B_SPOUSE)
		store.call(&"nudge_rel", pid, npc, 300, 80, E.B_SPOUSE)
		store.call(&"_touch", "persons", npc)
		store.call(&"_touch", "persons", pid)
	zzt = LoadTrace.zz(zzt, "valley_family.gd hold_wedding:950")
	_keep_spouse_home(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd hold_wedding:951")
	var name := String(sp.get("name", ""))
	zzt = LoadTrace.zz(zzt, "valley_family.gd hold_wedding:952")
	_notice(slot, "event.Wedding", word("notice_wed") % [String(live.get("full_name", "")), name])
	zzt = LoadTrace.zz(zzt, "valley_family.gd hold_wedding:953")
	_toast(word("toast_wed") % [name, _first(npc), home_label(slot)])
	zzt = LoadTrace.zz(zzt, "valley_family.gd hold_wedding:954")
	_crowd_remark("wedding", green_pos)
	zzt = LoadTrace.zz(zzt, "valley_family.gd hold_wedding:955")
	WorldSound.tell(host, "wedding", green_pos)   # cloud AU: the bells, and people cheer
	zzt = LoadTrace.zz(zzt, "valley_family.gd hold_wedding:956")
	return r


# ------------------------------------------------------------------ the heir plays on

## Hands the family's road to the heir ("retirement" by choice, "permadeath" on death): the sim's atomic succession
## through the bus (the causal ripple moves deeds, items and heirlooms), then the store's records and the town's word.
## Planted fault for the tests: a newborn may take the seat (QA AUDIT_5 no. 4: wedding on day 4, emperor on day 6).
static var planted_any_age := false


func hand_on(slot: int, cause: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var before := state(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd hand_on:969")
	if (before.get("children", []) as Array).is_empty():
		return {"ok": false, "error": "no_eligible_heir"}
	zzt = LoadTrace.zz(zzt, "valley_family.gd hand_on:971")
	var next := grown_heir(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd hand_on:972")
	if next.is_empty():
		return {"ok": false, "error": "heir_too_small"}
	zzt = LoadTrace.zz(zzt, "valley_family.gd hand_on:974")
	if String(next["heir_id"]) != String(before.get("designated_heir_id", "")):
		submit(slot, &"family_designate_heir", {"heir_id": String(next["heir_id"])})     # the named one is still small: the grown one takes it up
	zzt = LoadTrace.zz(zzt, "valley_family.gd hand_on:976")
	var parent := String(before.get("full_name", ""))
	zzt = LoadTrace.zz(zzt, "valley_family.gd hand_on:977")
	var r := submit(slot, &"heir_succeed", {"cause": cause})
	zzt = LoadTrace.zz(zzt, "valley_family.gd hand_on:978")
	last_result = r
	zzt = LoadTrace.zz(zzt, "valley_family.gd hand_on:979")
	if not bool(r.get("ok", false)):
		return r
	zzt = LoadTrace.zz(zzt, "valley_family.gd hand_on:981")
	successions += 1
	zzt = LoadTrace.zz(zzt, "valley_family.gd hand_on:982")
	var st := state(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd hand_on:983")
	var heir_full := String(st.get("full_name", ""))
	zzt = LoadTrace.zz(zzt, "valley_family.gd hand_on:984")
	var store: Object = _store()
	zzt = LoadTrace.zz(zzt, "valley_family.gd hand_on:985")
	var pid := _player_person(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd hand_on:986")
	if store != null and pid != 0:
		# The parent stays in the town's records under their own name; the slot's Person is the heir now.
		var parent_id: int = store.call(&"add_person", {"key": "family_%d_gen%d" % [slot, int(st.get("generation", 2)) - 1],
			"name": parent, "first": parent.split(" ", false)[0] if parent != "" else parent, "role": "role.laborer",
			"age_band": "elder", "sex": "x", "wealth": 0, "home": store.get(&"venue"), "location": store.get(&"venue"),
			"flags": (E.P_NOTABLE | E.P_PERMANENT) if cause == "permadeath" else (E.P_ALIVE | E.P_NOTABLE | E.P_PERMANENT)})
		var prow: Dictionary = (store.get(&"persons") as Dictionary).get(parent_id, {})
		if cause == "permadeath" and not prow.is_empty():
			prow["death_tick"] = int(store.call(&"get_tick"))
		var names: Dictionary = store.get(&"names")
		names[pid] = {"name": heir_full, "first": String(st.get("given_name", ""))}
		(store.get(&"persons") as Dictionary)[pid]["spouse"] = 0
		(store.get(&"persons") as Dictionary)[pid]["parent"] = parent_id
		# The one wed to the parent is the heir's own mother or father now: kin, and no longer his spouse.
		var other := int((before.get("spouse", {}) as Dictionary).get("npc_id", 0))
		if other != 0 and (store.get(&"persons") as Dictionary).has(other):
			for pair: Array in [[other, pid], [pid, other]]:
				var old: Dictionary = store.call(&"rel", int(pair[0]), int(pair[1]))
				store.call(&"set_rel", int(pair[0]), int(pair[1]), int(old.get("opinion", 0)), int(old.get("familiarity", 0)),
					(int(old.get("bonds", 0)) & ~E.B_SPOUSE) | E.B_KIN)
			(store.get(&"persons") as Dictionary)[other]["spouse"] = 0 if cause == "permadeath" else parent_id
			if cause != "permadeath":
				prow["spouse"] = other
			store.call(&"_touch", "persons", other)
		store.call(&"_touch", "persons", pid)
	zzt = LoadTrace.zz(zzt, "valley_family.gd hand_on:1011")
	_tell_chronicle(slot, heir_full if heir_full.to_utf8_buffer().size() <= 24 else String(st.get("given_name", "")), cause == "permadeath")
	zzt = LoadTrace.zz(zzt, "valley_family.gd hand_on:1012")
	_notice(slot, "event.Remembrance", word("notice_remember") % [parent, heir_full])
	zzt = LoadTrace.zz(zzt, "valley_family.gd hand_on:1013")
	_toast(word("toast_heir") % [heir_full, parent])
	zzt = LoadTrace.zz(zzt, "valley_family.gd hand_on:1014")
	_keep_spouse_home(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd hand_on:1015")
	return r


## The Chronicle's person of `slot` is the heir from now on (OP_P_SUCCEED, cloud U: the realm went on speaking of the parent; QA V95):
## a crown passes by right, and the council, the decrees and the annals have the new name. True when it was taken.
func _tell_chronicle(slot: int, heir_name: String, died: bool) -> bool:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_family.gd _tell_chronicle:1022")
	var ch: Object = s.get(&"chronicle") if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_family.gd _tell_chronicle:1023")
	if ch == null or not ch.has_method(&"submit_succeed") or heir_name == "":
		return false
	zzt = LoadTrace.zz(zzt, "valley_family.gd _tell_chronicle:1025")
	for row_v: Variant in ch.call(&"players"):
		var row: Dictionary = row_v
		if int(row.get("slot", -1)) != slot or not bool(row.get("active", false)):
			continue
		if not bool(ch.call(&"submit_succeed", int(row.person), slot, heir_name, died, int(row.get("last_client_seq", 0)) + 1)):
			return false
		if s.get(&"deeds") != null:
			(s.get(&"deeds") as Object).call(&"take_in_deed")
		s.call(&"sync_all")
		return true
	zzt = LoadTrace.zz(zzt, "valley_family.gd _tell_chronicle:1035")
	return false


func _on_player_died() -> void:
	var zzt := Time.get_ticks_usec()
	if not grown_heir(_slot()).is_empty():
		_death_pending = 0.0


## Death with an heir: the heir takes up the road at home (the Flagon's door), on their feet. Under combat.permadeath every
## fall comes here from the valley's one defeat path (ValleyJourneysEnd); without it the hero gets up as before.
func succeed_on_death(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var r := hand_on(slot, "permadeath")
	zzt = LoadTrace.zz(zzt, "valley_family.gd succeed_on_death:1047")
	if not bool(r.get("ok", false)):
		return
	zzt = LoadTrace.zz(zzt, "valley_family.gd succeed_on_death:1049")
	var a := _actor(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd succeed_on_death:1050")
	if a == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_family.gd succeed_on_death:1052")
	var e := FlagonDoor.of(host).entry()
	zzt = LoadTrace.zz(zzt, "valley_family.gd succeed_on_death:1053")
	var at: Vector3 = (e["outside"] as Vector3) if not e.is_empty() else a.global_position
	zzt = LoadTrace.zz(zzt, "valley_family.gd succeed_on_death:1054")
	a.revive(at + Vector3(0, 0.1, 0), float(e.get("yaw_out", a.rotation.y)) if not e.is_empty() else a.rotation.y)
	zzt = LoadTrace.zz(zzt, "valley_family.gd succeed_on_death:1055")
	if world != null:
		world.teleport_player(a, at + Vector3(0, 0.1, 0))


# ------------------------------------------------------------------ pets

func pets(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return state(slot).get("pets", {}) as Dictionary


func pet_world_pos(slot: int, pet_id: String) -> Vector3:
	var zzt := Time.get_ticks_usec()
	return pet_pos.get("%d:%s" % [slot, pet_id], Vector3.ZERO)


func adopt(slot: int, stray_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sd := _stray(stray_id)
	zzt = LoadTrace.zz(zzt, "valley_family.gd adopt:1071")
	if sd.is_empty() or pets(slot).has(String(sd["pet_id"])):
		return {"ok": false, "error": "no_stray"}
	zzt = LoadTrace.zz(zzt, "valley_family.gd adopt:1073")
	var r := submit(slot, &"pet_adopt", {"pet_id": String(sd["pet_id"]), "species": String(sd["sim_kind"]), "pet_name": String(sd["name"])})
	zzt = LoadTrace.zz(zzt, "valley_family.gd adopt:1074")
	last_result = r
	zzt = LoadTrace.zz(zzt, "valley_family.gd adopt:1075")
	if bool(r.get("ok", false)):
		var p: Dictionary = (_live_state(slot)["pets"] as Dictionary)[String(sd["pet_id"])]
		p["mode"] = "follow"
		pet_pos["%d:%s" % [slot, String(sd["pet_id"])]] = stray_pos.get(stray_id, table_pos)
		_toast(word("toast_adopted") % String(sd["name"]))
	zzt = LoadTrace.zz(zzt, "valley_family.gd adopt:1080")
	return r


func _stray(stray_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for s_v: Variant in (sec("pets").get("strays", []) as Array):
		if String((s_v as Dictionary)["pet_id"]) == stray_id:
			return s_v as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_family.gd _stray:1087")
	return {}


## True when `pet_id` would eat now (hunger at least `pets.hungry_at`): a fed pet turns the food away.
func pet_hungry(slot: int, pet_id: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var p := pets(slot).get(pet_id, {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_family.gd pet_hungry:1093")
	return not p.is_empty() and float(p.get("hunger", 0.0)) >= float(sec("pets").get("hungry_at", 10.0))


## Feeds a hungry pet for copper. A pet that is not hungry turns it away: no charge, nothing changes (QA audit 1 item
## 4: feeding a fed hound bought loyalty 60 -> 100 at 2 copper a press). Loyalty grows from one feeding a valley day
## (`fed_day` on the pet, saved with the family's pets); a second meal the same day only fills them.
func feed_pet(slot: int, pet_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var cost := int(sec("pets").get("feed_cost_cp", 2))
	zzt = LoadTrace.zz(zzt, "valley_family.gd feed_pet:1101")
	var nm := String((pets(slot).get(pet_id, {}) as Dictionary).get("name", ""))
	zzt = LoadTrace.zz(zzt, "valley_family.gd feed_pet:1102")
	if pets(slot).has(pet_id) and not pet_hungry(slot, pet_id):
		_toast(word("toast_not_hungry") % nm)
		last_result = {"ok": false, "error": "not_hungry"}
		return last_result
	zzt = LoadTrace.zz(zzt, "valley_family.gd feed_pet:1106")
	if coin(slot) < cost:
		_toast(word("toast_poor"))
		return {"ok": false, "error": "poor"}
	zzt = LoadTrace.zz(zzt, "valley_family.gd feed_pet:1109")
	var live: Dictionary = (_live_state(slot).get("pets", {}) as Dictionary).get(pet_id, {})
	zzt = LoadTrace.zz(zzt, "valley_family.gd feed_pet:1110")
	var loyal0 := float(live.get("loyalty", 0.0))
	zzt = LoadTrace.zz(zzt, "valley_family.gd feed_pet:1111")
	var fed_today := int(live.get("fed_day", -1)) == day()
	zzt = LoadTrace.zz(zzt, "valley_family.gd feed_pet:1112")
	_pay(slot, cost)
	zzt = LoadTrace.zz(zzt, "valley_family.gd feed_pet:1113")
	var r := submit(slot, &"pet_feed", {"pet_id": pet_id})
	zzt = LoadTrace.zz(zzt, "valley_family.gd feed_pet:1114")
	last_result = r
	zzt = LoadTrace.zz(zzt, "valley_family.gd feed_pet:1115")
	if bool(r.get("ok", false)):
		if fed_today:
			live["loyalty"] = loyal0              # loyalty is earned once a day; the sim's meal still fills them
		live["fed_day"] = day()
		_toast(word("toast_fed") % nm)
	zzt = LoadTrace.zz(zzt, "valley_family.gd feed_pet:1120")
	return r


func set_pet_mode(slot: int, pet_id: String, mode: String) -> void:
	var zzt := Time.get_ticks_usec()
	var p: Dictionary = (_live_state(slot)["pets"] as Dictionary).get(pet_id, {})
	zzt = LoadTrace.zz(zzt, "valley_family.gd set_pet_mode:1125")
	if p.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_family.gd set_pet_mode:1127")
	p["mode"] = mode
	zzt = LoadTrace.zz(zzt, "valley_family.gd set_pet_mode:1128")
	_toast((word("toast_stay") if mode == "stay" else word("toast_called")) % String(p.get("name", "")))


## The whistle (the `call_horse` action): every pet of `slot` within reach comes, unless too hungry.
func call_pets(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var a := _actor(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd call_pets:1134")
	if a == null:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_family.gd call_pets:1136")
	var n := 0
	zzt = LoadTrace.zz(zzt, "valley_family.gd call_pets:1137")
	for pk: Variant in pets(slot).keys():
		var p := pets(slot)[pk] as Dictionary
		var key := "%d:%s" % [slot, String(pk)]
		if float(p.get("hunger", 0.0)) >= float(sec("pets").get("sulk_hunger", 90.0)):
			_toast(word("toast_sulk") % String(p.get("name", "")))
			continue
		var at: Vector3 = pet_pos.get(key, a.global_position)
		if at.distance_to(a.global_position) > float(sec("pets").get("call_reach_m", 80.0)):
			continue
		(_live_state(slot)["pets"] as Dictionary)[pk]["mode"] = "follow"
		n += 1
		_toast(word("toast_called") % String(p.get("name", "")))
	zzt = LoadTrace.zz(zzt, "valley_family.gd call_pets:1149")
	return n


func _move_pets(slot: int, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var a := _actor(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd _move_pets:1154")
	if a == null or world == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_family.gd _move_pets:1156")
	var pd: Dictionary = sec("pets")
	zzt = LoadTrace.zz(zzt, "valley_family.gd _move_pets:1157")
	var follow := float(pd.get("follow_m", 2.2))
	zzt = LoadTrace.zz(zzt, "valley_family.gd _move_pets:1158")
	var speed := float(pd.get("run_mps", 5.5))
	zzt = LoadTrace.zz(zzt, "valley_family.gd _move_pets:1159")
	var sulk := float(pd.get("sulk_hunger", 90.0))
	zzt = LoadTrace.zz(zzt, "valley_family.gd _move_pets:1160")
	var i := 0
	zzt = LoadTrace.zz(zzt, "valley_family.gd _move_pets:1161")
	for pk: Variant in pets(slot).keys():
		var p := pets(slot)[pk] as Dictionary
		var key := "%d:%s" % [slot, String(pk)]
		var at: Vector3 = pet_pos.get(key, a.global_position + Vector3(1.5, 0, 1.5))
		if String(p.get("mode", "follow")) == "follow" and float(p.get("hunger", 0.0)) < sulk:
			var goal := a.global_position + (a.global_transform.basis.z * follow) + a.global_transform.basis.x * (0.8 * float(i))
			var to := Vector3(goal.x - at.x, 0.0, goal.z - at.z)
			var d := to.length()
			if d > 40.0:
				at = goal
			elif d > 0.4:
				at += to / d * minf(d, speed * dt)
			at = _ground(at)
		pet_pos[key] = at
		var body := _pet_body(key, String(p.get("species", "hound")), at)
		if not body.is_empty():
			body["pos"] = at
		var stray: Dictionary = _pet_bodies.get("stray:" + String(pk), {})
		if not stray.is_empty():
			stray["shown"] = false                    # taken home: nobody waits by the inn any more
		i += 1


func _input(event: InputEvent) -> void:
	# The whistle calls the pets as well as the horse (ValleyMounts takes the same action; neither consumes it here).
	var zzt := Time.get_ticks_usec()
	if host == null or world == null or not is_inside_tree():
		return
	zzt = LoadTrace.zz(zzt, "valley_family.gd _input:1188")
	if InputMap.has_action(&"call_horse") and event.is_action_pressed(&"call_horse", false, true):
		call_pets(_slot())


# ------------------------------------------------------------------ the interact key

## What the interact key reaches for `slot` from where they stand: {"kind": "table" | "stage" | "stray" | "pet" |
## "wedding", "ref", "distance_m"}; {} for nothing.
## Cloud Z: what this system would answer the interact key with, unless the valley's own pick is nearer (ValleyKeyGate).
func interact_target(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var t := _own_interact_target(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd interact_target:1199")
	if not t.is_empty() and ValleyKeyGate.yields(host, float(t.get("distance_m", 0.0)), String(PACED_AS.get(String(t["kind"]), ""))):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_family.gd interact_target:1201")
	if String(t.get("kind", "")) == "pet" and not ValleyKeyGate.planted_off and _standing_use():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_family.gd interact_target:1203")
	if String(t.get("kind", "")) in ["pet", "stray"] and not planted_hound_first and _waited_for():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_family.gd interact_target:1205")
	return t


## Those who stand there for his sake: whom he is to meet, and who comes to tell him something.
const WAITERS: Array[String] = ["pleas", "stories", "matters", "onward"]
## Tests only (test_pleas_live PL11): the hound has the key, as it did.
static var planted_hound_first := false


## Cloud MQ: he looks at somebody who waits for him, and a stray sits nearer. The hound by the Flagon took the key from whoever
## stood beside it, for as long as it sat there. Turned to the hound, he has the hound.
func _waited_for() -> bool:
	var zzt := Time.get_ticks_usec()
	if host == null or not host.has_method(&"key_use"):
		return false
	zzt = LoadTrace.zz(zzt, "valley_family.gd _waited_for:1219")
	var pick: Dictionary = (host.call(&"key_use") as Dictionary).get("pick", {})
	zzt = LoadTrace.zz(zzt, "valley_family.gd _waited_for:1220")
	return String(pick.get("provider", "")) in WAITERS and float(pick.get("angle_deg", 180.0)) <= 45.0


## A pet at the player's heels gives way to any thing that stands there (the Flagon's door, a stall, the forge): it
## comes along to every door, and took the key for its own card where the inn should have asked about a room. With a
## resident the nearer of the two still has the key.
func _standing_use() -> bool:
	var zzt := Time.get_ticks_usec()
	if host == null or not host.has_method(&"key_use"):
		return false
	zzt = LoadTrace.zz(zzt, "valley_family.gd _standing_use:1229")
	var u: Dictionary = host.call(&"key_use")
	zzt = LoadTrace.zz(zzt, "valley_family.gd _standing_use:1230")
	return u.has("act") or bool((u.get("pick", {}) as Dictionary).get("fixed", false))


func _own_interact_target(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var a := _actor(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd _own_interact_target:1235")
	if a == null or world == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_family.gd _own_interact_target:1237")
	var p := a.global_position
	zzt = LoadTrace.zz(zzt, "valley_family.gd _own_interact_target:1238")
	var best := {}
	zzt = LoadTrace.zz(zzt, "valley_family.gd _own_interact_target:1239")
	var best_d := INF
	zzt = LoadTrace.zz(zzt, "valley_family.gd _own_interact_target:1240")
	var cands: Array = [["table", "", table_pos, float(sec("table").get("reach_m", 1.6))],
		["stage", "", stage_pos, float(sec("stage").get("reach_m", 1.6))]]
	zzt = LoadTrace.zz(zzt, "valley_family.gd _own_interact_target:1242")
	for sid: Variant in stray_pos.keys():
		if not pets(slot).has(String(sid)):
			cands.append(["stray", String(sid), stray_pos[sid], float(sec("pets").get("reach_m", 1.8))])
	zzt = LoadTrace.zz(zzt, "valley_family.gd _own_interact_target:1245")
	for pk: Variant in pets(slot).keys():
		cands.append(["pet", String(pk), pet_world_pos(slot, String(pk)), float(sec("pets").get("reach_m", 1.8))])
	zzt = LoadTrace.zz(zzt, "valley_family.gd _own_interact_target:1247")
	if not betrothed(slot).is_empty() and not AwayTown.is_away(host):   # cloud Y: the wedding is on the home town's green
		cands.append(["wedding", "", green_pos, float(sec("court").get("green_reach_m", 4.0))])
	zzt = LoadTrace.zz(zzt, "valley_family.gd _own_interact_target:1249")
	for c: Array in cands:
		var at: Vector3 = c[2]
		var d := Vector2(p.x - at.x, p.z - at.z).length()
		if d <= float(c[3]) and absf(p.y - at.y) < 2.5 and d < best_d:
			best_d = d
			best = {"kind": String(c[0]), "ref": String(c[1]), "distance_m": d}
	zzt = LoadTrace.zz(zzt, "valley_family.gd _own_interact_target:1255")
	return best


## The prompt and the key read this one decision (QA audit 1 item 3): what this system's thing is, unless the valley's
## own pick (ValleyKeyGate, the same pick the HUD's prompt shows when ours is not up) is nearer. No other rule may
## take the key away from a thing whose prompt is showing, or the key does something the HUD did not say.
func key_target(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return interact_target(slot)


func prompt_for(slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	return prompt_of(slot, key_target(slot))


func prompt_of(slot: int, t: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	match String(t.get("kind", "")):
		"table":
			return "[@interact] %s" % word("prompt_table")
		"stage":
			return "[@interact] %s" % word("prompt_stage")
		"stray":
			return "[@interact] %s" % (word("prompt_stray") % String(_stray(String(t["ref"])).get("label", "")))
		"pet":
			return "[@interact] %s" % (word("prompt_pet") % String((pets(slot).get(String(t["ref"]), {}) as Dictionary).get("name", "")))
		"wedding":
			return "[@interact] %s" % word("prompt_wedding")
	zzt = LoadTrace.zz(zzt, "valley_family.gd prompt_of:1281")
	return ""


## The interact key for `slot`. True when it was ours: the same decision the prompt shows (key_target). A resident
## the valley's pick holds nearer keeps the talk (the gate yields, our prompt is down); a resident the pick does not
## hold (behind the player, out of its view) does not take the key from the thing the prompt names. The key acts only
## on what the HUD shows: if our prompt is up but names something else now (it moved since), the press only brings the
## prompt up to date; if the HUD shows another system's prompt, the key is left to it.
## Tests only (test_n_audit2_e2e BARREL_E, the planted fault): the press asks the gate again, as before QA audit 2.
var planted_gate_at_press := false


func try_interact(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var t := key_target(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd try_interact:1295")
	var want := prompt_of(slot, t)
	zzt = LoadTrace.zz(zzt, "valley_family.gd try_interact:1296")
	var shown := shown_prompt()
	zzt = LoadTrace.zz(zzt, "valley_family.gd try_interact:1297")
	var ours := _prompt_owned and shown != "" and shown == last_prompt
	zzt = LoadTrace.zz(zzt, "valley_family.gd try_interact:1298")
	if ours and want != shown and not planted_gate_at_press:
		# Lane N (QA audit 2, PLAY_2 R3.4): the HUD named our thing on the frame the player read it, and the valley's
		# pick crept nearer before the key went down (a resident walking by, a turn of the view): the gate yielded and
		# E did nothing under the barrel's words. What the player read acts, while it is still in our own reach.
		var own := _own_interact_target(slot)
		if not own.is_empty() and prompt_of(slot, own) == shown:
			t = own
			want = shown
	zzt = LoadTrace.zz(zzt, "valley_family.gd try_interact:1306")
	_sync_prompt()
	zzt = LoadTrace.zz(zzt, "valley_family.gd try_interact:1307")
	if t.is_empty() or want != shown:
		return ours
	zzt = LoadTrace.zz(zzt, "valley_family.gd try_interact:1309")
	open_card(slot, String(t["kind"]), String(t.get("ref", "")))
	zzt = LoadTrace.zz(zzt, "valley_family.gd try_interact:1310")
	return true


## The prompt the HUD shows now (what the player reads before pressing the key); our own last one without a HUD.
func shown_prompt() -> String:
	var zzt := Time.get_ticks_usec()
	var h: Variant = host.get("hud") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_family.gd shown_prompt:1316")
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"prompt_text"):
		return String((h as Object).call(&"prompt_text"))
	zzt = LoadTrace.zz(zzt, "valley_family.gd shown_prompt:1318")
	return last_prompt


func _unhandled_input(event: InputEvent) -> void:
	var zzt := Time.get_ticks_usec()
	if host == null or world == null or not is_inside_tree():
		return
	zzt = LoadTrace.zz(zzt, "valley_family.gd _unhandled_input:1324")
	if host.has_method(&"is_automated_mode") and bool(host.call(&"is_automated_mode")):
		return
	zzt = LoadTrace.zz(zzt, "valley_family.gd _unhandled_input:1326")
	if host.has_method(&"_is_any_modal_open") and bool(host.call(&"_is_any_modal_open")):
		return
	zzt = LoadTrace.zz(zzt, "valley_family.gd _unhandled_input:1328")
	if bool(host.get("_in_dungeon")):
		return
	zzt = LoadTrace.zz(zzt, "valley_family.gd _unhandled_input:1330")
	if ValleyTalk.of(host).is_open():
		return
	zzt = LoadTrace.zz(zzt, "valley_family.gd _unhandled_input:1332")
	if event.is_action_pressed(&"interact", false, true):
		if try_interact(_slot()):
			get_viewport().set_input_as_handled()


# ------------------------------------------------------------------ the cards

func card_open() -> bool:
	var zzt := Time.get_ticks_usec()
	return _card != null and is_instance_valid(_card) and _card.is_open()


## `here`: the country town's house it stands in (ValleyTownHouse.here_of); {}: Belorgard's own.
func open_card(slot: int, kind: String, ref: String = "", here: Dictionary = {}) -> void:
	var zzt := Time.get_ticks_usec()
	_card_slot = slot
	zzt = LoadTrace.zz(zzt, "valley_family.gd open_card:1346")
	_card_kind = kind
	zzt = LoadTrace.zz(zzt, "valley_family.gd open_card:1347")
	_card_ref = ref
	zzt = LoadTrace.zz(zzt, "valley_family.gd open_card:1348")
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "FamilyCard"
		add_child(_card)
		_card.choice_selected.connect(card_choose)
		_card.dismissed.connect(_on_card_dismissed)
	zzt = LoadTrace.zz(zzt, "valley_family.gd open_card:1354")
	_card.bind(host.get("hud_orchestrator"), slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd open_card:1355")
	_there = here
	zzt = LoadTrace.zz(zzt, "valley_family.gd open_card:1356")
	_present({})
	zzt = LoadTrace.zz(zzt, "valley_family.gd open_card:1357")
	if host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


func card_choices(slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_family.gd card_choices:1363")
	match _card_kind:
		"table":
			if not _hand.is_empty():
				return [{"id": "hit", "text": word("hand_hit"), "hint": "", "enabled": int(_hand["draws"]) < FamilyHeirPetsSim.MAX_HAND},
					{"id": "hold", "text": word("hand_hold"), "hint": "", "enabled": true}]
			var stake := stake_of(slot)
			out.append({"id": "stake", "text": word("stake") % stake, "hint": "", "enabled": true})
			var ok := dice_allowed(slot, stake)
			for c_v: Variant in (sec("table").get("calls", []) as Array):
				var c := c_v as Dictionary
				out.append({"id": "call:" + String(c["id"]), "text": String(c["label"]), "hint": String(ok.get("why", "")), "enabled": bool(ok["ok"])})
			out.append({"id": "cards", "text": word("cards_deal"), "hint": String(ok.get("why", "")) if not bool(ok["ok"]) else word("cards_hint"), "enabled": bool(ok["ok"])})
			out.append({"id": "sleight", "text": word("sleight_on" if sleight_on(slot) else "sleight_off"),
				"hint": ValleyTavern.risk_words(self, slot) if sleight_on(slot) else "", "enabled": true})
		"stage":
			var can := perform_allowed(slot)
			if _songs and bool(can["ok"]):
				var tonight := night_of(now_minutes())
				for so_v: Variant in ValleyTavern.subjects(self, slot, tonight):
					var so := so_v as Dictionary
					out.append({"id": "song:" + String(so["id"]), "text": word("song_row") % String(so["title"]),
						"hint": word("song_stale") if ValleyTavern.stale(self, slot, tonight, String(so["id"])) else String(so["hint"]), "enabled": true})
				out.append({"id": "songs_back", "text": word("song_back"), "hint": "", "enabled": true})
				return out
			for a_v: Variant in (sec("stage").get("acts", []) as Array):
				var ad := a_v as Dictionary
				out.append({"id": "act:" + String(ad["id"]), "text": String(ad["label"]), "hint": "" if bool(can["ok"]) else say("stage_done"), "enabled": bool(can["ok"])})
		"stray":
			var sd := _stray(_card_ref)
			out.append({"id": "adopt", "text": word("adopt") % String(sd.get("name", "")), "hint": "", "enabled": true})
		"pet":
			var p := pets(slot).get(_card_ref, {}) as Dictionary
			var nm := String(p.get("name", ""))
			var cost := int(sec("pets").get("feed_cost_cp", 2))
			out.append({"id": "feed", "text": word("feed") % [nm, cost], "hint": "" if pet_hungry(slot, _card_ref) else word("feed_not_hungry"),
				"enabled": coin(slot) >= cost})
			if String(p.get("mode", "follow")) == "follow":
				out.append({"id": "stay", "text": word("stay") % nm, "hint": "", "enabled": true})
			else:
				out.append({"id": "follow", "text": word("follow") % nm, "hint": "", "enabled": true})
		"wedding":
			out.append({"id": "vows", "text": word("vows"), "hint": "", "enabled": wedding_open(slot)})
	zzt = LoadTrace.zz(zzt, "valley_family.gd card_choices:1405")
	out.append({"id": "leave", "text": word("leave"), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_family.gd card_choices:1406")
	return out


func _present(notice: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var slot := _card_slot
	zzt = LoadTrace.zz(zzt, "valley_family.gd _present:1411")
	var title := ""
	zzt = LoadTrace.zz(zzt, "valley_family.gd _present:1412")
	var sub := ""
	zzt = LoadTrace.zz(zzt, "valley_family.gd _present:1413")
	var body := ""
	zzt = LoadTrace.zz(zzt, "valley_family.gd _present:1414")
	match _card_kind:
		"table":
			title = say("table_title")
			sub = word("table_sub") % int(sec("table").get("house_limit_cp", 100))
			body = word("table_body") + " " + ValleyTavern.house_line(self)
			if not _hand.is_empty():
				title = word("cards_title")
				body = ValleyTavern.hand_body(self, slot, _hand)
		"stage":
			title = say("stage_title")
			sub = say("stage_sub")
			body = say("stage_body") % crowd_size(slot)
		"stray":
			title = word("stray_title") % String(_stray(_card_ref).get("name", ""))
			body = word("stray_body")
		"pet":
			var p := pets(slot).get(_card_ref, {}) as Dictionary
			title = word("pet_title") % String(p.get("name", ""))
			body = word("pet_body") % [int(round(float(p.get("hunger", 0.0)))), int(round(float(p.get("loyalty", 0.0))))]
		"wedding":
			title = word("wedding_title")
			body = word("wedding_body") % String(betrothed(slot).get("name", ""))
	zzt = LoadTrace.zz(zzt, "valley_family.gd _present:1436")
	_card.present({"title": title, "subtitle": sub, "body": body, "facts": [{"k": ScreenWords.w("valley.companion_life.purse"), "v": VoiceWords.money(coin(slot))}],
		"notice": notice, "choices": card_choices(slot), "show_hints": true, "realm_material": "forge_iron"})


## The card's choice (its buttons' signal, and the tests through the same function).
func card_choose(choice_id: String) -> void:
	var zzt := Time.get_ticks_usec()
	var slot := _card_slot
	zzt = LoadTrace.zz(zzt, "valley_family.gd card_choose:1443")
	if choice_id == "leave" or choice_id == "":
		_there = {}
		_card.dismiss()
		return
	zzt = LoadTrace.zz(zzt, "valley_family.gd card_choose:1447")
	var line := ""
	zzt = LoadTrace.zz(zzt, "valley_family.gd card_choose:1448")
	if choice_id == "stake":
		cycle_stake(slot)
	elif choice_id == "sleight":
		_sleight[slot] = not sleight_on(slot)
	elif choice_id == "cards":
		line = String(deal_cards(slot).get("line", ""))
	elif choice_id == "hit":
		line = String(draw_card().get("line", ""))
	elif choice_id == "hold":
		line = String(hold_cards().get("line", ""))
	elif choice_id == "act:ballad" and not _songs and bool(perform_allowed(slot)["ok"]):
		_songs = true
	elif choice_id == "songs_back":
		_songs = false
	elif choice_id.begins_with("song:"):
		var sung := start_set(slot, "ballad", choice_id.trim_prefix("song:"))
		if bool(sung.get("ok", false)):
			return
		line = String(sung.get("line", ""))
	elif choice_id.begins_with("call:"):
		var r := play_dice(slot, choice_id.trim_prefix("call:"))
		line = String(r.get("line", ""))
	elif choice_id.begins_with("act:"):
		var started := start_set(slot, choice_id.trim_prefix("act:"))
		if bool(started.get("ok", false)):
			return
		line = String(started.get("line", ""))
	elif choice_id == "set:skip":
		finish_set()
		return
	elif choice_id == "adopt":
		adopt(slot, _card_ref)
		_card.dismiss()
		return
	elif choice_id == "feed":
		feed_pet(slot, _card_ref)
	elif choice_id == "stay" or choice_id == "follow":
		set_pet_mode(slot, _card_ref, choice_id)
		_card.dismiss()
		return
	elif choice_id == "vows":
		var r3 := hold_wedding(slot)
		_card.dismiss()
		if not bool(r3.get("ok", false)):
			_toast(word("not_yet"))
		return
	zzt = LoadTrace.zz(zzt, "valley_family.gd card_choose:1494")
	_present({"title": "", "text": line} if line != "" else {})


func _on_card_dismissed() -> void:
	var zzt := Time.get_ticks_usec()
	_songs = false
	zzt = LoadTrace.zz(zzt, "valley_family.gd _on_card_dismissed:1499")
	if not _hand.is_empty():
		hold_cards()          # Esc with cards on the table: he holds what he has
	zzt = LoadTrace.zz(zzt, "valley_family.gd _on_card_dismissed:1501")
	if set_playing():
		finish_set(false)     # Esc during the set: the rest of the hour passes at once, the hat still goes round
	zzt = LoadTrace.zz(zzt, "valley_family.gd _on_card_dismissed:1503")
	_there = {}
	zzt = LoadTrace.zz(zzt, "valley_family.gd _on_card_dismissed:1504")
	if host != null and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


# ------------------------------------------------------------------ the dice table

func stake_of(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var stakes: Array = sec("table").get("stakes", [5, 10, 25])
	zzt = LoadTrace.zz(zzt, "valley_family.gd stake_of:1512")
	return int(_stake.get(slot, stakes[0]))


func cycle_stake(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var stakes: Array = sec("table").get("stakes", [5, 10, 25])
	zzt = LoadTrace.zz(zzt, "valley_family.gd cycle_stake:1517")
	var i := stakes.find(stake_of(slot))
	zzt = LoadTrace.zz(zzt, "valley_family.gd cycle_stake:1518")
	_stake[slot] = int(stakes[(i + 1) % stakes.size()])
	zzt = LoadTrace.zz(zzt, "valley_family.gd cycle_stake:1519")
	return int(_stake[slot])


## Today's play at the table: {"rounds", "wagered"} from the sim's ledger (round ids carry the day).
func table_today(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var d := day()
	zzt = LoadTrace.zz(zzt, "valley_family.gd table_today:1525")
	var n := 0
	zzt = LoadTrace.zz(zzt, "valley_family.gd table_today:1526")
	var w := 0
	zzt = LoadTrace.zz(zzt, "valley_family.gd table_today:1527")
	for r_v: Variant in (state(slot).get("gambling_ledger", []) as Array):
		var r := r_v as Dictionary
		if int(r.get("round_id", 0)) / 1000 == d:
			n += 1
			w += int(r.get("wager_cp", 0))
	zzt = LoadTrace.zz(zzt, "valley_family.gd table_today:1532")
	return {"rounds": n, "wagered": w}


func sleight_on(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return bool(_sleight.get(slot, false))


func dice_allowed(slot: int, stake: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var tb: Dictionary = sec("table")
	zzt = LoadTrace.zz(zzt, "valley_family.gd dice_allowed:1541")
	var shut := ValleyTavern.closed_until(self, slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd dice_allowed:1542")
	if shut >= 0:
		return {"ok": false, "why": word("table_closed") if shut - day() > 1 else word("table_closed_one")}
	zzt = LoadTrace.zz(zzt, "valley_family.gd dice_allowed:1544")
	var t := table_today(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd dice_allowed:1545")
	if int(t["rounds"]) >= int(tb.get("rounds_per_day", 8)):
		return {"ok": false, "why": word("toast_no_rounds")}
	zzt = LoadTrace.zz(zzt, "valley_family.gd dice_allowed:1547")
	if int(t["wagered"]) + stake > int(tb.get("house_limit_cp", 100)):
		return {"ok": false, "why": word("toast_limit")}
	zzt = LoadTrace.zz(zzt, "valley_family.gd dice_allowed:1549")
	if coin(slot) < stake:
		return {"ok": false, "why": word("toast_poor")}
	zzt = LoadTrace.zz(zzt, "valley_family.gd dice_allowed:1551")
	return {"ok": true, "why": ""}


func play_dice(slot: int, call: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var stake := stake_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd play_dice:1556")
	var ok := dice_allowed(slot, stake)
	zzt = LoadTrace.zz(zzt, "valley_family.gd play_dice:1557")
	if not bool(ok["ok"]):
		_toast(String(ok["why"]))
		return {"ok": false, "error": "refused", "line": String(ok["why"])}
	zzt = LoadTrace.zz(zzt, "valley_family.gd play_dice:1560")
	var t := table_today(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd play_dice:1561")
	var round_id := day() * 1000 + int(t["rounds"]) + 1
	zzt = LoadTrace.zz(zzt, "valley_family.gd play_dice:1562")
	var r := submit(slot, &"tavern_gamble", {"wager_cp": stake, "target_call": call, "round_id": round_id,
		"opponent_id": ValleyTavern.OPPONENT, "table_rules": _table_rules(ValleyTavern.try_sleight(self, slot, round_id))})
	zzt = LoadTrace.zz(zzt, "valley_family.gd play_dice:1564")
	last_result = r
	zzt = LoadTrace.zz(zzt, "valley_family.gd play_dice:1565")
	if not bool(r.get("ok", false)):
		return {"ok": false, "error": String(r.get("error", "")), "line": String(r.get("error", ""))}
	zzt = LoadTrace.zz(zzt, "valley_family.gd play_dice:1567")
	_mark_round(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd play_dice:1568")
	var rnd: Dictionary = (r.get("result", {}) as Dictionary).get("round", {})
	zzt = LoadTrace.zz(zzt, "valley_family.gd play_dice:1569")
	var net := int(rnd.get("net_cp", 0))
	zzt = LoadTrace.zz(zzt, "valley_family.gd play_dice:1570")
	var line := "%s %s. " % [str(rnd.get("dice", [])), "against " + str(rnd.get("opp_dice", [])) if call == "duel" else ""]
	zzt = LoadTrace.zz(zzt, "valley_family.gd play_dice:1571")
	match String(rnd.get("outcome", "")):
		"win":
			line += word("toast_win") % net
			_crowd_remark("win", table_at())
		"push":
			line += word("toast_push")
		"caught":
			line = _caught(slot, -net)
		_:
			line += word("toast_lose") % -net
			_crowd_remark("lose", table_at())
	zzt = LoadTrace.zz(zzt, "valley_family.gd play_dice:1582")
	_toast(line)
	zzt = LoadTrace.zz(zzt, "valley_family.gd play_dice:1583")
	return {"ok": true, "round": rnd, "line": line}


## A round at a country town's table keeps the town: whoever is caught there is barred there, not everywhere.
func _mark_round(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var rounds: Array = _live_state(slot).get("gambling_ledger", [])
	zzt = LoadTrace.zz(zzt, "valley_family.gd _mark_round:1589")
	if town_id() != 0 and not rounds.is_empty():
		(rounds[rounds.size() - 1] as Dictionary)["town"] = town_id()


func _table_rules(sleight: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"max_wager_cp": int(sec("table").get("max_wager_cp", 25)), "house_cut_pm": ValleyTavern.house_cut_pm(self), "sleight": sleight}


## The cheat is seen: the table shuts to him, the room knows it. Returns the line.
func _caught(slot: int, lost: int) -> String:
	var zzt := Time.get_ticks_usec()
	_sleight.erase(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd _caught:1600")
	ValleyTavern.on_caught(self, slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd _caught:1601")
	_crowd_remark("caught", table_at())
	zzt = LoadTrace.zz(zzt, "valley_family.gd _caught:1602")
	return word("toast_caught") % [lost, int((sec("table").get("sleight", {}) as Dictionary).get("closed_days", 4))]


# ------------------------------------------------------------------ one-and-twenty at the same table (ValleyTavern)

## Two cards each. A look at the next card is dared as the cards are dealt: seen, the hand ends there.
func deal_cards(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var stake := stake_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd deal_cards:1610")
	var ok := dice_allowed(slot, stake)
	zzt = LoadTrace.zz(zzt, "valley_family.gd deal_cards:1611")
	if not bool(ok["ok"]) or not _hand.is_empty():
		return {"ok": false, "line": String(ok["why"])}
	zzt = LoadTrace.zz(zzt, "valley_family.gd deal_cards:1613")
	var round_id := day() * 1000 + int(table_today(slot)["rounds"]) + 1
	zzt = LoadTrace.zz(zzt, "valley_family.gd deal_cards:1614")
	_hand = {"slot": slot, "round_id": round_id, "stake": stake, "draws": 2, "sleight": ValleyTavern.try_sleight(self, slot, round_id)}
	zzt = LoadTrace.zz(zzt, "valley_family.gd deal_cards:1615")
	return hold_cards() if String(_hand["sleight"]) == "caught" else {"ok": true, "line": ""}


## One more card; past twenty-one the hand is over.
func draw_card() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _hand.is_empty() or int(_hand["draws"]) >= FamilyHeirPetsSim.MAX_HAND:
		return {"ok": false, "line": ""}
	zzt = LoadTrace.zz(zzt, "valley_family.gd draw_card:1622")
	_hand["draws"] = int(_hand["draws"]) + 1
	zzt = LoadTrace.zz(zzt, "valley_family.gd draw_card:1623")
	var mine := _family().hand_of(int(_hand["slot"]), ValleyTavern.OPPONENT, int(_hand["round_id"]), "player", int(_hand["draws"]))
	zzt = LoadTrace.zz(zzt, "valley_family.gd draw_card:1624")
	return hold_cards() if FamilyHeirPetsSim.hand_total(mine) >= 21 else {"ok": true, "line": ""}


## The house draws, the hand is settled.
func hold_cards() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _hand.is_empty():
		return {"ok": false, "line": ""}
	zzt = LoadTrace.zz(zzt, "valley_family.gd hold_cards:1631")
	var h := _hand
	zzt = LoadTrace.zz(zzt, "valley_family.gd hold_cards:1632")
	_hand = {}
	zzt = LoadTrace.zz(zzt, "valley_family.gd hold_cards:1633")
	var slot := int(h["slot"])
	zzt = LoadTrace.zz(zzt, "valley_family.gd hold_cards:1634")
	var r := submit(slot, &"tavern_gamble", {"wager_cp": int(h["stake"]), "target_call": "cards", "round_id": int(h["round_id"]),
		"draws": int(h["draws"]), "opponent_id": ValleyTavern.OPPONENT, "table_rules": _table_rules(String(h["sleight"]))})
	zzt = LoadTrace.zz(zzt, "valley_family.gd hold_cards:1636")
	last_result = r
	zzt = LoadTrace.zz(zzt, "valley_family.gd hold_cards:1637")
	if not bool(r.get("ok", false)):
		return {"ok": false, "error": String(r.get("error", "")), "line": ""}
	zzt = LoadTrace.zz(zzt, "valley_family.gd hold_cards:1639")
	_mark_round(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd hold_cards:1640")
	var rnd: Dictionary = (r.get("result", {}) as Dictionary).get("round", {})
	zzt = LoadTrace.zz(zzt, "valley_family.gd hold_cards:1641")
	var net := int(rnd.get("net_cp", 0))
	zzt = LoadTrace.zz(zzt, "valley_family.gd hold_cards:1642")
	var line := word("cards_over") % [ValleyTavern.cards_text(rnd["dice"]), int(rnd["total"])] if int(rnd["total"]) > 21 \
		else word("cards_end") % [ValleyTavern.cards_text(rnd["dice"]), int(rnd["total"]), ValleyTavern.cards_text(rnd["opp_dice"]), int(rnd["opp_total"])]
	zzt = LoadTrace.zz(zzt, "valley_family.gd hold_cards:1644")
	match String(rnd.get("outcome", "")):
		"win":
			line += " " + word("toast_win") % net
			_crowd_remark("win", table_at())
		"push":
			line += " " + word("toast_push")
		"caught":
			line = _caught(slot, -net)
		_:
			line += " " + word("toast_lose") % -net
			_crowd_remark("lose", table_at())
	zzt = LoadTrace.zz(zzt, "valley_family.gd hold_cards:1655")
	_toast(line)
	zzt = LoadTrace.zz(zzt, "valley_family.gd hold_cards:1656")
	return {"ok": true, "round": rnd, "line": line}


# ------------------------------------------------------------------ the performer's barrel

## Who would hear a performance now: residents out and about near the barrel, more in the evening (bounded).
func crowd_size(_slot_i: int) -> int:
	var zzt := Time.get_ticks_usec()
	var sg: Dictionary = sec("stage")
	zzt = LoadTrace.zz(zzt, "valley_family.gd crowd_size:1664")
	var n := int(sg.get("crowd_base", 2)) + folk(stage_at(), float(sg.get("crowd_m", 20.0))).size()
	zzt = LoadTrace.zz(zzt, "valley_family.gd crowd_size:1665")
	var ev: Array = sg.get("evening", ["17:00", "23:30"])
	zzt = LoadTrace.zz(zzt, "valley_family.gd crowd_size:1666")
	if AiData.in_window(minute_of_day(), AiData.parse_hm(String(ev[0])), AiData.parse_hm(String(ev[1]))):
		n += int(sg.get("evening_bonus", 4))
	zzt = LoadTrace.zz(zzt, "valley_family.gd crowd_size:1668")
	return clampi(n, 1, int(sg.get("crowd_max", 30)))


## The valley's time in game minutes (ValleyLand's: the Chronicle's tick plus what the living clock still owes it).
func now_minutes() -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_family.gd now_minutes:1674")
	if s == null or s.chronicle == null or host == null:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_family.gd now_minutes:1676")
	return ValleyLand.of(host).now_minutes()


## The performing night `minute` falls in: a night runs from `stage.night_turns` (06:00) to the next, so a set at
## 23:30 and another at 00:30 are the same night.
func night_of(minute: int) -> int:
	var zzt := Time.get_ticks_usec()
	var turns := AiData.parse_hm(String(sec("stage").get("night_turns", "06:00")))
	zzt = LoadTrace.zz(zzt, "valley_family.gd night_of:1683")
	return floori(float(minute - turns) / 1440.0)


## Whether the barrel pays tonight: `stage.per_day` sets a night (any act), counted by the `night` each set carries
## (a set from an older save carries only its `day`, read as that night).
func perform_allowed(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var tonight := night_of(now_minutes())
	zzt = LoadTrace.zz(zzt, "valley_family.gd perform_allowed:1690")
	var n := 0
	zzt = LoadTrace.zz(zzt, "valley_family.gd perform_allowed:1691")
	for p_v: Variant in (state(slot).get("performances", []) as Array):
		var pd := p_v as Dictionary
		if int(pd.get("night", pd.get("day", -999999))) == tonight:
			n += 1
	zzt = LoadTrace.zz(zzt, "valley_family.gd perform_allowed:1695")
	return {"ok": n < int(sec("stage").get("per_day", 1)), "today": n}


## The most a night's set can earn: a few copper and more by skill and crowd, never more than `stage.tips_max_cp`
## (QA audit 1 item 4: one press paid 25 copper at once).
func tip_cap(slot: int, crowd: int) -> int:
	var zzt := Time.get_ticks_usec()
	var sg: Dictionary = sec("stage")
	zzt = LoadTrace.zz(zzt, "valley_family.gd tip_cap:1702")
	var cap := int(sg.get("tips_base_cp", 2)) + int(sg.get("tips_per_skill_cp", 2)) * skill_of(slot) \
		+ crowd / maxi(1, int(sg.get("listeners_per_cp", 4)))
	zzt = LoadTrace.zz(zzt, "valley_family.gd tip_cap:1704")
	return clampi(cap, 1, int(sg.get("tips_max_cp", 14)))


func skill_of(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	return clampi(1 + (state(slot).get("performances", []) as Array).size() / 2, 1, 5)


## A set on the barrel: it takes `stage.minutes` of the valley's time (the living clock, as ValleyLand's work does)
## and `stage.stamina` of the hero's, and pays once a night, bounded by tip_cap.
func perform(slot: int, act: String, played_min: int = 0, subject: String = "") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not bool(perform_allowed(slot)["ok"]):
		_toast(say("stage_done"))
		return {"ok": false, "error": "done_today", "line": say("stage_done")}
	zzt = LoadTrace.zz(zzt, "valley_family.gd perform:1717")
	var sg: Dictionary = sec("stage")
	zzt = LoadTrace.zz(zzt, "valley_family.gd perform:1718")
	var a := _actor(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd perform:1719")
	var cost := float(sg.get("stamina", 15))
	zzt = LoadTrace.zz(zzt, "valley_family.gd perform:1720")
	if a != null and a.vitals != null:
		if a.vitals.stamina < cost or a.vitals.winded > 0.0:
			_toast(word("stage_tired"))
			return {"ok": false, "error": "tired", "line": word("stage_tired")}
		a.vitals.spend(cost)
	zzt = LoadTrace.zz(zzt, "valley_family.gd perform:1725")
	var crowd := crowd_size(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd perform:1726")
	var cap := tip_cap(slot, crowd)
	zzt = LoadTrace.zz(zzt, "valley_family.gd perform:1727")
	var tonight := night_of(now_minutes())
	# What a ballad is about changes what it brings (ValleyTavern.subjects); one they heard last night brings little.
	zzt = LoadTrace.zz(zzt, "valley_family.gd perform:1729")
	var song := ValleyTavern.subject_of(self, slot, tonight, subject) if act == "ballad" and subject != "" else {}
	zzt = LoadTrace.zz(zzt, "valley_family.gd perform:1730")
	var old_hat := not song.is_empty() and ValleyTavern.stale(self, slot, tonight, subject)
	zzt = LoadTrace.zz(zzt, "valley_family.gd perform:1731")
	if not song.is_empty():
		cap = clampi(roundi(cap * float(song["factor"]) * (float(sg.get("stale_pay", 0.6)) if old_hat else 1.0)), 1, int(sg.get("tips_max_cp", 14)))
	zzt = LoadTrace.zz(zzt, "valley_family.gd perform:1733")
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_family.gd perform:1734")
	if s != null and s.chronicle != null and host != null:
		ValleyLand.of(host).pass_time(int(sg.get("minutes", 60)) - played_min)   # the set is played out before the hat goes round
	zzt = LoadTrace.zz(zzt, "valley_family.gd perform:1736")
	var r := submit(slot, &"perform_act", {"act_kind": act, "venue_kind": "tavern", "skill_level": skill_of(slot), "crowd_size": crowd,
		"tip_cap_cp": cap})
	zzt = LoadTrace.zz(zzt, "valley_family.gd perform:1738")
	last_result = r
	zzt = LoadTrace.zz(zzt, "valley_family.gd perform:1739")
	if not bool(r.get("ok", false)):
		return {"ok": false, "error": String(r.get("error", "")), "line": ""}
	zzt = LoadTrace.zz(zzt, "valley_family.gd perform:1741")
	var perfs: Array = _live_state(slot).get("performances", [])
	zzt = LoadTrace.zz(zzt, "valley_family.gd perform:1742")
	if not perfs.is_empty():
		var rec := perfs[perfs.size() - 1] as Dictionary
		rec["day"] = day()          # the valley's day (the sim dates by its own counter)
		rec["night"] = tonight      # the night it was played (once a night, saved with the family's performances)
		if town_id() != 0:
			rec["town"] = town_id()     # the country town it was played in: a song is stale only where it was heard
		if not song.is_empty():
			rec["subject"] = subject
	zzt = LoadTrace.zz(zzt, "valley_family.gd perform:1750")
	var perf: Dictionary = (r.get("result", {}) as Dictionary).get("performance", {})
	zzt = LoadTrace.zz(zzt, "valley_family.gd perform:1751")
	var q := float(perf.get("quality", 1.0))
	zzt = LoadTrace.zz(zzt, "valley_family.gd perform:1752")
	var band := "perform_good" if q >= 1.1 else ("perform_fair" if q >= 0.85 else "perform_poor")
	zzt = LoadTrace.zz(zzt, "valley_family.gd perform:1753")
	_crowd_remark(band, stage_at())
	zzt = LoadTrace.zz(zzt, "valley_family.gd perform:1754")
	var tips := int(perf.get("tips_cp", 0))
	zzt = LoadTrace.zz(zzt, "valley_family.gd perform:1755")
	var line := word("toast_tips") % [tips, crowd]
	zzt = LoadTrace.zz(zzt, "valley_family.gd perform:1756")
	if not song.is_empty():
		var said := word("song_stale") if old_hat else ValleyTavern.answer_line(ValleyTavern.crowd_answers(self, slot, song))
		if said != "":
			line += " " + said
	zzt = LoadTrace.zz(zzt, "valley_family.gd perform:1760")
	_toast(line)
	zzt = LoadTrace.zz(zzt, "valley_family.gd perform:1761")
	if band == "perform_good":
		_goodwill(slot, stage_at())
		_notice(slot, "event.Performance", say("notice_perform") % String(state(slot).get("full_name", "")))
	zzt = LoadTrace.zz(zzt, "valley_family.gd perform:1764")
	return {"ok": true, "performance": perf, "crowd": crowd, "line": line, "band": band}


## Lane N (QA audit 2: "the barrel's hour passes in one click"): from the card a set plays out. Its hour passes in
## `stage.set_beats` steps `stage.beat_s` real seconds apart, each with a line of the set and the crowd on the card;
## then the hat goes round (perform, with the minutes already played). "Pass the hat now" or Esc plays the rest at
## once. Bounded: a few real seconds, one set a night, the card stays up (the player cannot walk off mid-set).
## {"ok": true} when the set began; else perform's refusal ({"ok": false, "line"}).
func start_set(slot: int, act: String, subject: String = "") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if set_playing():
		return {"ok": false, "error": "playing", "line": ""}
	zzt = LoadTrace.zz(zzt, "valley_family.gd start_set:1775")
	if not bool(perform_allowed(slot)["ok"]):
		_toast(say("stage_done"))
		return {"ok": false, "error": "done_today", "line": say("stage_done")}
	zzt = LoadTrace.zz(zzt, "valley_family.gd start_set:1778")
	var a := _actor(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd start_set:1779")
	if a != null and a.vitals != null and (a.vitals.stamina < float(sec("stage").get("stamina", 15)) or a.vitals.winded > 0.0):
		_toast(word("stage_tired"))
		return {"ok": false, "error": "tired", "line": word("stage_tired")}
	zzt = LoadTrace.zz(zzt, "valley_family.gd start_set:1782")
	_songs = false
	zzt = LoadTrace.zz(zzt, "valley_family.gd start_set:1783")
	_set = {"slot": slot, "act": act, "subject": subject,
		"title": String(ValleyTavern.subject_of(self, slot, night_of(now_minutes()), subject).get("title", "")), "beat": 0, "t": 0.0, "played": 0, "crowd": crowd_size(slot), "lines": []}
	zzt = LoadTrace.zz(zzt, "valley_family.gd start_set:1785")
	_set_beat()
	zzt = LoadTrace.zz(zzt, "valley_family.gd start_set:1786")
	return {"ok": true}


func set_playing() -> bool:
	var zzt := Time.get_ticks_usec()
	return not _set.is_empty()


## The lines of the set so far (tests and the card).
func set_lines() -> Array:
	var zzt := Time.get_ticks_usec()
	return (_set.get("lines", []) as Array).duplicate()


func _set_minutes() -> int:
	var zzt := Time.get_ticks_usec()
	return int(sec("stage").get("minutes", 60))


func _set_beats() -> int:
	var zzt := Time.get_ticks_usec()
	return maxi(1, int(sec("stage").get("set_beats", 4)))


## One step of the set: its share of the hour passes and its line is said (the first names the crowd).
func _set_beat() -> void:
	var zzt := Time.get_ticks_usec()
	var beats := _set_beats()
	zzt = LoadTrace.zz(zzt, "valley_family.gd _set_beat:1809")
	var i := int(_set["beat"])
	zzt = LoadTrace.zz(zzt, "valley_family.gd _set_beat:1810")
	var want := _set_minutes() * (i + 1) / beats
	zzt = LoadTrace.zz(zzt, "valley_family.gd _set_beat:1811")
	var step := want - int(_set["played"])
	zzt = LoadTrace.zz(zzt, "valley_family.gd _set_beat:1812")
	if step > 0 and host != null and _session() != null and _session().chronicle != null:
		ValleyLand.of(host).pass_time(step)
	zzt = LoadTrace.zz(zzt, "valley_family.gd _set_beat:1814")
	_set["played"] = want
	zzt = LoadTrace.zz(zzt, "valley_family.gd _set_beat:1815")
	var lines: Array = ((sec("stage").get("set_lines", {}) as Dictionary).get(String(_set["act"]), []) as Array)
	zzt = LoadTrace.zz(zzt, "valley_family.gd _set_beat:1816")
	if not _there.is_empty():
		lines = (ValleyTownHouse.doc().get("set_lines", {}) as Dictionary).get(String(_set["act"]), lines)
	zzt = LoadTrace.zz(zzt, "valley_family.gd _set_beat:1818")
	if i < lines.size():
		var text := String(lines[i])
		if text.contains("%d"):
			text = text % int(_set["crowd"])
		if i == 1 and String(_set.get("title", "")) != "":
			text = word("song_sung") % String(_set["title"])
		elif i == 2 and String(_set.get("title", "")) != "":
			text = String(((sec("stage").get("subjects", {}) as Dictionary).get(String(_set["subject"]), {}) as Dictionary).get("verse", text))
		(_set["lines"] as Array).append(text)
	zzt = LoadTrace.zz(zzt, "valley_family.gd _set_beat:1827")
	_set["beat"] = i + 1
	zzt = LoadTrace.zz(zzt, "valley_family.gd _set_beat:1828")
	_set["t"] = 0.0
	zzt = LoadTrace.zz(zzt, "valley_family.gd _set_beat:1829")
	_present_set()


func _present_set() -> void:
	var zzt := Time.get_ticks_usec()
	if _card == null or not is_instance_valid(_card) or _set.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_family.gd _present_set:1835")
	var ls: Array = _set["lines"]
	zzt = LoadTrace.zz(zzt, "valley_family.gd _present_set:1836")
	_card.present({"title": word("set_title"), "subtitle": say("stage_title"), "body": "\n".join(PackedStringArray(ls)),
		"facts": [{"k": ScreenWords.w("valley.family.crowd"), "v": str(int(_set["crowd"]))}, {"k": ScreenWords.w("valley.family.time"), "v": word("set_wait") % [int(_set["played"]), _set_minutes()]}],
		"notice": {}, "choices": [{"id": "set:skip", "text": word("set_skip"), "hint": word("set_skip_hint"), "enabled": true}],
		"show_hints": true, "realm_material": "forge_iron"})


func _tick_set(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if _set.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_family.gd _tick_set:1845")
	_set["t"] = float(_set["t"]) + dt
	zzt = LoadTrace.zz(zzt, "valley_family.gd _tick_set:1846")
	if float(_set["t"]) < float(sec("stage").get("beat_s", 1.5)):
		return
	zzt = LoadTrace.zz(zzt, "valley_family.gd _tick_set:1848")
	if int(_set["beat"]) < _set_beats():
		_set_beat()
	else:
		finish_set()     # the last line has been on the card a beat: the hat goes round


## Ends the set: the rest of the hour passes, the hat goes round (perform), and the card shows what it brought.
func finish_set(show := true) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _set.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_family.gd finish_set:1858")
	var st := _set
	zzt = LoadTrace.zz(zzt, "valley_family.gd finish_set:1859")
	_set = {}
	zzt = LoadTrace.zz(zzt, "valley_family.gd finish_set:1860")
	var r := perform(int(st["slot"]), String(st["act"]), int(st["played"]), String(st.get("subject", "")))
	zzt = LoadTrace.zz(zzt, "valley_family.gd finish_set:1861")
	last_set = {"lines": st["lines"], "result": r}
	zzt = LoadTrace.zz(zzt, "valley_family.gd finish_set:1862")
	if show and _card != null and is_instance_valid(_card) and _card.is_open():
		_card_kind = "stage"
		_present({"title": "", "text": String(r.get("line", ""))})
	zzt = LoadTrace.zz(zzt, "valley_family.gd finish_set:1865")
	return r


func _goodwill(slot: int, at: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	if not _there.is_empty():
		ValleyTownHouse.fame(host, slot, _there, 1)
		return
	zzt = LoadTrace.zz(zzt, "valley_family.gd _goodwill:1872")
	var r := _residents()
	zzt = LoadTrace.zz(zzt, "valley_family.gd _goodwill:1873")
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_family.gd _goodwill:1874")
	var pid := _player_person(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd _goodwill:1875")
	if r == null or s == null or s.deeds == null or pid == 0:
		return
	zzt = LoadTrace.zz(zzt, "valley_family.gd _goodwill:1877")
	var store: Object = _store()
	zzt = LoadTrace.zz(zzt, "valley_family.gd _goodwill:1878")
	for a: ValleyResidents.Agent in r.agents:
		if a.pos.distance_to(at) <= float(sec("stage").get("crowd_m", 20.0)) and (a.phase == ValleyResidents.PH_AT or a.phase == ValleyResidents.PH_WALK):
			var id := s.deeds.person_by_key(a.key)
			if id != 0:
				store.call(&"nudge_rel", id, pid, int(sec("stage").get("goodwill_pm", 15)), 5, 0)


# ------------------------------------------------------------------ the town answers

func _crowd_remark(kind: String, at: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	var lines: Array = (doc().get("remarks", {}) as Dictionary).get(kind, [])
	zzt = LoadTrace.zz(zzt, "valley_family.gd _crowd_remark:1889")
	if lines.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_family.gd _crowd_remark:1891")
	var who := ScreenWords.w("valley.family.someone_in_the_crowd")
	zzt = LoadTrace.zz(zzt, "valley_family.gd _crowd_remark:1892")
	var best := INF
	zzt = LoadTrace.zz(zzt, "valley_family.gd _crowd_remark:1893")
	for a: Dictionary in folk(at, 25.0):
		var d := (a["pos"] as Vector3).distance_to(at)
		if d < best:
			best = d
			who = String(a["who"])
	zzt = LoadTrace.zz(zzt, "valley_family.gd _crowd_remark:1898")
	var i := posmod(remarks.size() + day(), lines.size())
	zzt = LoadTrace.zz(zzt, "valley_family.gd _crowd_remark:1899")
	var text := String(lines[i])
	zzt = LoadTrace.zz(zzt, "valley_family.gd _crowd_remark:1900")
	remarks.append({"who": who, "text": text, "kind": kind})
	zzt = LoadTrace.zz(zzt, "valley_family.gd _crowd_remark:1901")
	if remarks.size() > 32:
		remarks.pop_front()
	zzt = LoadTrace.zz(zzt, "valley_family.gd _crowd_remark:1903")
	last_remark = "%s: \"%s\"" % [who, text]
	zzt = LoadTrace.zz(zzt, "valley_family.gd _crowd_remark:1904")
	_toast(last_remark)


func _notice(slot: int, key: String, text: String) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_family.gd _notice:1909")
	if s == null or s.notice_feed == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_family.gd _notice:1911")
	if not s.notice_feed.has_slot(slot):
		s.notice_feed.register_slot(slot)
	zzt = LoadTrace.zz(zzt, "valley_family.gd _notice:1913")
	s.notice_feed.push_notice(slot, key, {"text": text, "settlement_id": town_id() if town_id() != 0 else s.active_settlement_id,
		"tick": int(s.chronicle.call(&"get_tick")) if s.chronicle != null else 0, "importance": 0.6, "player_caused": true})


func _toast(line: String) -> void:
	var zzt := Time.get_ticks_usec()
	if line == "":
		return
	zzt = LoadTrace.zz(zzt, "valley_family.gd _toast:1920")
	last_toast = line
	zzt = LoadTrace.zz(zzt, "valley_family.gd _toast:1921")
	var h: Variant = host.get("hud") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_family.gd _toast:1922")
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", line)


func _sync_prompt() -> void:
	var zzt := Time.get_ticks_usec()
	var txt := prompt_for(_slot())
	zzt = LoadTrace.zz(zzt, "valley_family.gd _sync_prompt:1928")
	last_prompt = txt
	zzt = LoadTrace.zz(zzt, "valley_family.gd _sync_prompt:1929")
	var h: Variant = host.get("hud") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_family.gd _sync_prompt:1930")
	if h == null or not is_instance_valid(h) or not (h as Object).has_method(&"show_prompt"):
		return
	zzt = LoadTrace.zz(zzt, "valley_family.gd _sync_prompt:1932")
	if txt != "":
		(h as Object).call(&"show_prompt", txt)
		_prompt_owned = true
	elif _prompt_owned:
		_clear_prompt()


func _clear_prompt() -> void:
	var zzt := Time.get_ticks_usec()
	if not _prompt_owned:
		return
	zzt = LoadTrace.zz(zzt, "valley_family.gd _clear_prompt:1942")
	_prompt_owned = false
	zzt = LoadTrace.zz(zzt, "valley_family.gd _clear_prompt:1943")
	var h: Variant = host.get("hud") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_family.gd _clear_prompt:1944")
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"clear_prompt"):
		(h as Object).call(&"clear_prompt")

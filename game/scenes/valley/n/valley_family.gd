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

const FlagonLook := preload("res://world/grammar/flagon_look.gd")
const NODE_NAME := "ValleyFamily"
const DOC := "valley_family"
const ScreenWords := preload("res://ui/kit/screen_words.gd")
const E := preload("res://people/people_enums.gd")
const TICK_S := 0.25
const TASKS_S := 3.0                  # so often the journal is set right (ValleyOwnTasks)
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
var _tasks_in := 0.0
var _day_seen := -1
var _prompt_owned := false
var _remembered: Dictionary = {}     # "gen:npc" -> true (one remembrance line per resident per generation)
var _orig_home: Dictionary = {}      # resident key -> their own home lot (while they live with the player)
var _death_pending := -1.0
var _yard: StandIns = null           # the dice table, the cask, the strays and the pets as drawn
var _pet_bodies: Dictionary = {}     # "slot:pet_id" or "stray:pet_id" -> the animal's record in _yard


static func of(p_host: Node) -> ValleyFamily:
	var n := p_host.get_node_or_null(NODE_NAME)
	if n is ValleyFamily:
		return n as ValleyFamily
	var nb := ValleyFamily.new()
	nb.name = NODE_NAME
	nb.host = p_host
	p_host.add_child(nb)
	return nb


static func doc() -> Dictionary:
	return AiData.load_doc(DOC)


static func sec(key: String) -> Dictionary:
	return doc().get(key, {}) as Dictionary


## `word` in the name of the house and town that stand behind the open card.
func say(key: String) -> String:
	var w := ValleyTownHouse.word("tavern", key, _there) if not _there.is_empty() else ""
	return w if w != "" else word(key)


## Where the table or the barrel in use stands, and the town it is in (0: home).
func table_at() -> Vector3:
	return _there["pos"] if not _there.is_empty() else table_pos


func stage_at() -> Vector3:
	return _there["pos"] if not _there.is_empty() else stage_pos


func town_id() -> int:
	return int(_there.get("id", 0))


## Folk about within `r_m` of `at`, [{who, pos}], in whichever town the open card stands.
func folk(at: Vector3, r_m: float) -> Array:
	if not _there.is_empty():
		return ValleyTownHouse.folk(host, _there, r_m)
	var out: Array = []
	var r := _residents()
	if r != null:
		for a: ValleyResidents.Agent in r.agents:
			if (a.phase == ValleyResidents.PH_AT or a.phase == ValleyResidents.PH_WALK) and a.pos.distance_to(at) <= r_m:
				out.append({"who": a.speaker, "pos": a.pos})
	return out


static func word(key: String) -> String:
	return String((doc().get("words", {}) as Dictionary).get(key, key))


func _slot() -> int:
	return int(host.get("local_slot")) if host != null else 0


func _session() -> ValleySession:
	var s: Variant = host.get("session") if host != null else null
	return s as ValleySession if s is ValleySession else null


func _family() -> FamilyHeirPetsSim:
	var s := _session()
	return s.livelihoods.family if s != null and s.livelihoods != null else null


func _actor(slot: int) -> RigActor:
	if host == null or slot != _slot():
		return null
	var a: Variant = host.get("player_actor")
	return a as RigActor if (a is RigActor and is_instance_valid(a)) else null


func _residents() -> ValleyResidents:
	var ai: Variant = host.get("ai_director") if host != null else null
	if ai is AiDirector and (ai as AiDirector).residents != null and is_instance_valid((ai as AiDirector).residents):
		return (ai as AiDirector).residents
	return null


func _store() -> Object:
	var s := _session()
	return s.deeds.ensure() if s != null and s.deeds != null else null


func _player_person(slot: int) -> int:
	var s := _session()
	return s.deeds.person_of(slot) if s != null and s.deeds != null else 0


## The valley's day (Chronicle ticks are minutes).
func day() -> int:
	var s := _session()
	if s == null or s.chronicle == null:
		return 0
	return int(s.chronicle.call(&"get_tick")) / 1440


## The valley's hour by the Chronicle's tick (the same clock `day()` reads; a night's rest sets both it and the sky).
func minute_of_day() -> int:
	var s := _session()
	if s == null or s.chronicle == null:
		return FlagonDoor.valley_minute_of_day(host)
	return posmod(int(s.chronicle.call(&"get_tick")), 1440)


func _seed() -> int:
	var s := _session()
	return int(s.world_seed) if s != null else 1


func state(slot: int) -> Dictionary:
	var f := _family()
	return f.state_of(slot) if f != null else {}


func _live_state(slot: int) -> Dictionary:
	var f := _family()
	return f.ensure_slot(slot) if f != null else {}


func submit(slot: int, op: StringName, args: Dictionary) -> Dictionary:
	var s := _session()
	if s == null:
		return {"ok": false, "error": "no_session"}
	var r := s.submit_sim_command(slot, op, args)
	if s.deeds != null:
		s.deeds.reconcile_purse(slot)
	return r


func coin(slot: int) -> int:
	var s := _session()
	return s.surfaces.coin_of(slot) if s != null and s.surfaces != null and s.surfaces.has_player(slot) else 0


func _pay(slot: int, cp: int, to_npc: int = 0) -> bool:
	var s := _session()
	if s == null or cp <= 0 or coin(slot) < cp:
		return cp <= 0
	s.surfaces.credit_coin(slot, -cp)
	if s.purse != null:
		s.purse.reconcile(slot)
	if s.deeds != null:
		s.deeds.reconcile_purse(slot)
	var st: Object = _store()
	if to_npc != 0 and st != null and (st.get(&"persons") as Dictionary).has(to_npc):
		var row: Dictionary = (st.get(&"persons") as Dictionary)[to_npc]
		row["wealth"] = int(row["wealth"]) + cp * E.FX_ONE
		st.call(&"_touch", "persons", to_npc)
	return true


# ------------------------------------------------------------------ building

## Places the dice table, the performer's barrel and the strays by the Flagon, finds the green, and names the
## lineage after the player's own Person on a fresh journey. Idempotent per world.
func build(p_world: ValleyWorld, p_visuals: bool = DisplayServer.get_name() != "headless") -> void:
	if p_world == null:
		return
	world = p_world
	visuals = p_visuals
	process_physics_priority = 100     # after the player's body has moved this frame, so the prompt is where he stands
	var door := Vector3.ZERO
	var out := Vector3(0, 0, 1)
	var fd := FlagonDoor.of(host)
	var e := fd.entry()
	if not e.is_empty():
		door = e["door"] as Vector3
		out = (e["out_dir"] as Vector3).normalized()
	elif world.anchors.has("tavern_door"):
		door = world.world_pos(Vector3(world.anchors.tavern_door))
	var side := Vector3(-out.z, 0.0, out.x)
	# A journey of the hall has its dice and its songs in the taproom, the others before the door.
	var where := "hall_offset" if fd.own_hall() else "offset"
	table_pos = _ground(_off(door, out, side, sec("table").get(where, [6.0, 4.0])))
	stage_pos = _ground(_off(door, out, side, sec("stage").get(where, [6.0, -4.0])))
	stray_pos.clear()
	for s_v: Variant in (sec("pets").get("strays", []) as Array):
		var sd := s_v as Dictionary
		stray_pos[String(sd["pet_id"])] = _ground(_off(door, out, side, sd.get("offset", [4.0, 0.0])))
	green_pos = _ground(world.world_pos(Vector3(world.anchors.green_centre))) if world.anchors.has("green_centre") else door
	_name_lineage(_slot())
	if _family() != null:
		_family().heir_ready = _heir_ready
	_place_pets(_slot())
	_build_visuals()
	_day_seen = day()
	var a := _actor(_slot())
	if a != null and not a.died.is_connected(_on_player_died):
		a.died.connect(_on_player_died)


static func _off(door: Vector3, out: Vector3, side: Vector3, o: Variant) -> Vector3:
	var arr: Array = o if o is Array else [0.0, 0.0]
	return door + out * float(arr[0]) + side * float(arr[1])


func _ground(p: Vector3) -> Vector3:
	return Vector3(p.x, float(world.ground_y_at(p.x, p.z)), p.z) if world != null else p


## A fresh journey's lineage carries the player's Person's name (the sim's default is a stand-in).
func _name_lineage(slot: int) -> void:
	var st := _live_state(slot)
	var store: Object = _store()
	var pid := _player_person(slot)
	if st.is_empty() or store == null or pid == 0 or int(st["generation"]) != 1 or not (st["lineage_history"] as Array).is_empty():
		return
	if bool(st.get("named_from_person", false)):
		return
	var full := String(store.call(&"display_name", pid)).strip_edges()
	if full == "" or full == "someone" or full.left(1) != full.left(1).to_upper():
		return   # no character name yet ("a stranger"): keep the stand-in
	var parts := full.split(" ", false)
	st["given_name"] = parts[0]
	st["surname"] = parts[parts.size() - 1] if parts.size() > 1 else String(st["surname"])
	st["full_name"] = full
	st["named_from_person"] = true


## Planted fault for the tests: after a load whoever was told to stay sits beside the hero, as it was.
static var planted_lost_spot := false


func _place_pets(slot: int) -> void:
	var a := _actor(slot)
	var pets: Dictionary = state(slot).get("pets", {})
	var i := 0
	for pk: Variant in pets.keys():
		var key := "%d:%s" % [slot, String(pk)]
		var p: Dictionary = pets[pk]
		if String(p.get("mode", "follow")) == "stay" and p.get("at") is Array and not planted_lost_spot:
			pet_pos[key] = _ground(Vector3(float(p["at"][0]) / 1000.0, 0.0, float(p["at"][1]) / 1000.0))      # where he was told to stay
		elif not pet_pos.has(key) or pet_pos[key].distance_to(a.global_position if a != null else table_pos) > float(sec("pets").get("follow_m", 2.2)) + PET_REST_M:      # (left where another moment had it)
			var base: Vector3 = a.global_position if a != null else table_pos
			pet_pos[key] = _ground(base + Vector3(1.5 + float(i), 0.0, 1.5))
		i += 1


func _build_visuals() -> void:
	if not visuals or not StandIns.shown():
		return
	if _yard == null:
		_yard = StandIns.new()
		_yard.name = "FamilyYard"
		_yard.host = host
		add_child(_yard)
	else:
		_yard.clear()
	_pet_bodies.clear()
	var door: Vector3 = FlagonDoor.of(host).entry().get("door", table_pos)
	var out := StandIns.yaw_to(door, (table_pos + stage_pos) * 0.5)
	if FlagonDoor.of(host).own_hall():
		out = StandIns.yaw_to(Vector3.ZERO, FlagonDoor.of(host).entry()["out_dir"])      # square to the walls, the singer's front to the room
	var dice := _yard.prop([["dice_table", Vector3.ZERO, 0.0], ["stool", Vector3(-0.95, 0.0, 0.1), 0.0], ["stool", Vector3(0.95, 0.0, -0.15), 0.0]], table_pos, out, true)
	var stage := _yard.prop([["barrel", Vector3.ZERO, 0.0], ["lute_case", Vector3(-0.85, 0.0, 0.1), PI * 0.5], ["minstrel_hat", Vector3(0.1, 0.0, 0.85), 0.0]], stage_pos, out, true)
	if FlagonDoor.of(host).own_hall() and dice is MeshInstance3D and stage is MeshInstance3D:      # in the hall they are worked as the hall is, on the same bodies
		(dice as MeshInstance3D).mesh = FlagonLook.dice_corner()
		(stage as MeshInstance3D).mesh = FlagonLook.song_barrel()
		var turned := Basis(Vector3.UP, out)
		(_yard.prop("lute_case", stage_pos + turned * Vector3(-0.85, 0.0, 0.1), out + PI * 0.5) as MeshInstance3D).mesh = FlagonLook.lute_case()
		(_yard.prop("minstrel_hat", stage_pos + turned * Vector3(0.1, 0.0, 0.85), out) as MeshInstance3D).mesh = FlagonLook.minstrel_hat()
	for sid: Variant in stray_pos.keys():
		_pet_bodies["stray:" + String(sid)] = _yard.beast(_pet_model(String(_stray(String(sid)).get("sim_kind", "hound"))), stray_pos[sid], out, "sit")


static func _pet_model(species: String) -> String:
	return "cat" if species == "cat" else "dog"


## The drawn animal of a pet (its record in the yard's StandIns: "pos" moves it), made the first time it is asked for.
func _pet_body(key: String, species: String, at: Vector3) -> Dictionary:
	if _yard == null:
		return {}
	if not _pet_bodies.has(key):
		_pet_bodies[key] = _yard.beast(_pet_model(species), at, 0.0, "sit" if species == "cat" else "stand")
	return _pet_bodies[key]


func _exit_tree() -> void:
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
	_clear_prompt()
	if _family() != null and _family().heir_ready == Callable(self, &"_heir_ready"):
		_family().heir_ready = Callable()
	var r := _residents()
	if r != null:
		for k: Variant in _orig_home.keys():
			var ag := r.agent(String(k))
			if ag != null:
				ag.person["home"] = _orig_home[k]
	_orig_home.clear()


# ------------------------------------------------------------------ the tick

func _physics_process(dt: float) -> void:
	if world == null or host == null:
		return
	var slot := _slot()
	_move_pets(slot, dt)
	_tick_set(dt)
	ValleyHousehold.of(host).tick(slot, dt)
	_sync_prompt()      # every frame: the prompt never lags the key's decision (a running hound crosses reach fast)
	if _death_pending >= 0.0:
		_death_pending += dt
		if _death_pending >= 2.7:   # after LivingValley's own 2.5 s get-up, so the heir stands whole at home
			_death_pending = -1.0
			succeed_on_death(slot)
	_accum += dt
	if _accum < TICK_S:
		return
	_accum = 0.0
	ValleyJourneysEnd.ask_again(host)      # a death whose heir is not chosen yet (after a load too)
	var d := day()
	if d != _day_seen:
		var from := _day_seen
		_day_seen = d
		if from >= 0 and d > from:
			on_new_day(slot, d)
			ValleyHousehold.of(host).days(slot, from, d)
	_keep_spouse_home(slot)
	_name_lineage(slot)
	_tasks_in -= TICK_S
	if _tasks_in <= 0.0:
		_tasks_in = TASKS_S
		ValleyOwnTasks.sync(self, slot)


## The day turned over (a night's rest, or the clock running): children come, pets grow hungry (the sim's own day
## tick does that through ValleySession.advance_world_days).
func on_new_day(slot: int, d: int) -> void:
	var st := state(slot)
	var sp: Dictionary = st.get("spouse", {})
	if sp.is_empty():
		return
	var ch: Dictionary = sec("children")
	var kids: Array = st.get("children", [])
	if kids.size() >= int(ch.get("max", 3)):
		return
	var wed := int(sp.get("wed_day", d))
	var last := wed
	for c_v: Variant in kids:
		last = maxi(last, int((c_v as Dictionary).get("born_day", wed)))
	var need := int(ch.get("first_after_days", 2)) if kids.is_empty() else int(ch.get("every_days", 3))
	if d - last < need:
		return
	var names: Array = ch.get("names", [ScreenWords.w("valley.family.wren")])
	var seq := int(st.get("next_child_seq", 1))
	var gen := int(st.get("generation", 1))
	var idx := RealmRng.draw_int_range(_seed(), RealmRng.hash_string("family_child:%d" % slot), RealmRng.STREAM_DEM_BIRTH, gen * 100 + seq, 0, 0, names.size() - 1)
	var nm := String(names[idx])
	for c_v: Variant in kids:
		if String((c_v as Dictionary).get("given_name", "")) == nm:
			nm = String(names[(idx + seq) % names.size()])
	var r := submit(slot, &"family_welcome_child", {"child_name": nm})
	if not bool(r.get("ok", false)):
		return
	var live := _live_state(slot)
	var arr: Array = live.get("children", [])
	if not arr.is_empty():
		var child: Dictionary = arr[arr.size() - 1]
		child["born_day"] = d
		child["person"] = _add_child_person(slot, child)
	births += 1
	var full := "%s %s" % [nm, String(live.get("surname", ""))]
	var note := word("notice_child") % [full, String(live.get("full_name", "")), String(sp.get("name", ""))]
	var hm := _home_node()
	var old := takes_in(slot)
	if old:
		note = word("notice_child_taken") % [full, String(live.get("full_name", "")), String(sp.get("name", ""))]
	elif hm != null and hm.has_method(&"child_notice"):  # lane N weave: born in the family's own house
		var at_home := String(hm.call(&"child_notice", slot, full, String(live.get("full_name", "")), String(sp.get("name", ""))))
		note = at_home if at_home != "" else note
	_notice(slot, "event.Birth", note)
	_toast(word("toast_child_taken" if old else "toast_child") % full)


## Whether the one he is wed to is old: no child is born to them, one without parents is taken in, and is as much their own.
func takes_in(slot: int) -> bool:
	var store: Object = _store()
	var id := int((state(slot).get("spouse", {}) as Dictionary).get("npc_id", 0))
	return store != null and id != 0 and String((store.call(&"person", id) as Dictionary).get("age_band", "adult")) == "elder"


## The child as one of Belorgard's people (a Person row, the parent's kin), so the town's store knows them.
func _add_child_person(slot: int, child: Dictionary) -> int:
	var store: Object = _store()
	var pid := _player_person(slot)
	if store == null:
		return 0
	var key := "family_%d_%s" % [slot, String(child.get("heir_id", ""))]
	var id: int = store.call(&"add_person", {"key": key, "name": "%s %s" % [String(child["given_name"]), String(child["surname"])],
		"first": String(child["given_name"]), "role": "role.laborer", "age_band": "child", "sex": "x", "wealth": 0,
		"home": store.get(&"venue"), "location": store.get(&"venue")})
	if id != 0 and pid != 0:
		(store.get(&"persons") as Dictionary)[id]["parent"] = pid
		store.call(&"nudge_rel", id, pid, 400, 60, E.B_KIN)
		store.call(&"nudge_rel", pid, id, 400, 60, E.B_KIN)
	return id


# ------------------------------------------------------------------ the spouse at home

## Where the spouse sleeps: a home lane's lot when it gives one the residents can walk to
## (`ValleyWeave.resident_home_lot(slot)`: the finished homestead, or a house bought in town), else the Flagon.
func home_lot(slot: int) -> String:
	var hm := _home_node()
	if hm != null and hm.has_method(&"resident_home_lot"):
		var lot := String(hm.call(&"resident_home_lot", slot))
		var r := _residents()
		if lot != "" and (r == null or r.places == null or r.places.homes.has(lot)):
			return lot
	return String(sec("home").get("default_lot", "sunken_flagon_tavern"))


## What the player calls home in the toast: their own house once a home lane has finished it, else the Flagon.
func home_label(slot: int) -> String:
	var hm := _home_node()
	if hm != null and hm.has_method(&"house_ready") and bool(hm.call(&"house_ready", slot)):
		if hm.has_method(&"house_label") and String(hm.call(&"house_label", slot)) != "":
			return String(hm.call(&"house_label", slot))  # lane N weave: the house by its plan ("your cottage")
		return String(sec("home").get("house_label", ScreenWords.w("valley.family.your_house")))
	return String(sec("home").get("label", "home"))


func _home_node() -> Node:
	if host == null:
		return null
	for nm: String in ["ValleyWeave", "ValleyHomestead", "ValleyHome"]:  # lane N weave first: the finished homestead
		var n := host.get_node_or_null(nm)
		if n != null:
			return n
	return null


## The country house the spouse of `slot` lives in with him: {sid, building, site}, {} where they are of Belorgard or he has none in their town.
func country_house(slot: int) -> Dictionary:
	var tw := town_of(spouse_key(slot))
	var w := _home_node() as ValleyWeave
	if tw == null or w == null or planted == "stays":
		return {}
	var h := w.bought_home(slot)
	return {"sid": int(h["sid"]), "building": String((h["building"] as Dictionary)["id"]), "site": String(h["site"])} \
		if h.has("sid") and int(h["sid"]) == int(tw.rec.get("settlement_id", 0)) else {}


## Moves them there, and back when it is no longer theirs to live in; the town asked last is let go when they are of another.
func _keep_country_home(slot: int) -> void:
	var sc := SettlementTalk.crowd_of(host)
	if sc == null:
		return
	var h := country_house(slot)
	var sid := int(h.get("sid", 0))
	if _country_sid != 0 and _country_sid != sid:
		sc.rehome(_country_sid, {})
	_country_sid = sid
	if sid != 0:
		sc.rehome(sid, {spouse_key(slot): String(h["building"])})


func _keep_spouse_home(slot: int) -> void:
	_keep_country_home(slot)
	var r := _residents()
	if r == null:
		return
	var sp: Dictionary = state(slot).get("spouse", {})
	var key := String(sp.get("key", ""))
	for k: Variant in _orig_home.keys():
		if String(k) != key:
			var ag0 := r.agent(String(k))
			if ag0 != null:
				ag0.person["home"] = _orig_home[k]
			_orig_home.erase(k)
	if key == "":
		return
	var ag := r.agent(key)
	if ag == null:
		return
	var lot := home_lot(slot)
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
	var away := country_house(slot)
	if not away.is_empty():
		return ValleyWeave.town_lot(String(away["site"]))
	var r := _residents()
	var key := String((state(slot).get("spouse", {}) as Dictionary).get("key", ""))
	var ag := r.agent(key) if r != null and key != "" else null
	return String(ag.person.get("home", "")) if ag != null else ""


# ------------------------------------------------------------------ courtship (talk hooks)

func _npc_key(npc: int) -> String:
	var st: Object = _store()
	return String((st.get(&"extra") as Dictionary).get(npc, {}).get("key", "")) if st != null else ""


func _suitor(slot: int, npc: int) -> Dictionary:
	return (state(slot).get("suitors", {}) as Dictionary).get(str(npc), {}) as Dictionary


func is_spouse(slot: int, npc: int) -> bool:
	return npc != 0 and int((state(slot).get("spouse", {}) as Dictionary).get("npc_id", 0)) == npc


## Planted fault for the tests: nobody asks whose child the heir is (QA ROWS_3: "Court Orin", his own parent).
static var planted_kin_blind := false


## Kin of the slot's hero: his parents, his children, whoever was wed to the one whose road he took up, and the parents'
## own kin (an uncle, a cousin).
func is_kin(slot: int, npc: int) -> bool:
	var store: Object = _store()
	var pid := _player_person(slot)
	if store == null or pid == 0 or npc == 0 or npc == pid or planted_kin_blind:
		return false
	var near := E.B_KIN | (0 if is_spouse(slot, npc) else E.B_SPOUSE)     # a saved journey from before knows the parent only as the old spouse
	if ((int(store.call(&"bonds", npc, pid)) | int(store.call(&"bonds", pid, npc))) & near) != 0:
		return true
	for r_v: Variant in (store.call(&"relationships", pid) as Array):
		var r := r_v as Dictionary
		var other := int(r.get("to", r.get("id", 0)))
		if (int(r.get("bonds", 0)) & E.B_KIN) != 0 and other != 0 and (int(store.call(&"bonds", npc, other)) & E.B_KIN) != 0:
			return true
	# By the family record too: whoever was wed to any who had this road before, and whoever is of the slot's own house.
	if _npc_key(npc).begins_with("family_%d_" % slot):
		return true
	for h_v: Variant in (state(slot).get("lineage_history", []) as Array):
		if int((h_v as Dictionary).get("spouse_id", 0)) == npc:
			return true
	var people: Dictionary = store.get(&"persons")
	var them: Dictionary = people.get(npc, {})
	var mine := int((people.get(pid, {}) as Dictionary).get("parent", 0))
	if int(them.get("parent", 0)) == pid or mine == npc or (mine != 0 and int(them.get("parent", 0)) == mine):
		return true
	# A journey saved after a succession, before the record kept the spouse: still written as this Person's, who has none.
	return int(state(slot).get("generation", 1)) > 1 and (state(slot).get("spouse", {}) as Dictionary).is_empty() and int(them.get("spouse", 0)) == pid


## The child who would take up the road now: the named heir when grown, else the eldest who is; {} when none is.
func grown_heir(slot: int) -> Dictionary:
	var h := heir_of(slot)
	if not h.is_empty() and is_grown(h):
		return h
	for c_v: Variant in (state(slot).get("children", []) as Array):
		if is_grown(c_v as Dictionary):
			return c_v as Dictionary
	return {}


## FamilyHeirPetsSim.heir_ready while this valley stands.
func _heir_ready(_slot_i: int, c: Dictionary) -> bool:
	return is_grown(c)


## Whether child `c` is old enough to take up the road, by choice or after a death (`children.grown_after_days`).
func is_grown(c: Dictionary) -> bool:
	return planted_any_age or day() - int(c.get("born_day", -999999)) >= int(sec("children").get("grown_after_days", 20))


## Whether `npc` may be courted by `slot`: {"ok", "why"}. No kin (is_kin), grown, not wed to another, not set against the player,
## and the player not already wed.
func court_status(slot: int, npc: int) -> Dictionary:
	var store: Object = _store()
	var pid := _player_person(slot)
	if store == null or pid == 0 or npc == 0 or npc == pid:
		return {"ok": false, "why": "none"}
	if not (state(slot).get("spouse", {}) as Dictionary).is_empty():
		return {"ok": false, "why": "wed"}
	if ValleyHousehold.of(host).mourning(slot):
		return {"ok": false, "why": "mourning"}
	if is_kin(slot, npc):
		return {"ok": false, "why": "kin"}
	var c: Dictionary = sec("court")
	var key := _npc_key(npc)
	if key in (c.get("skip_keys", []) as Array) or key.begins_with("family_"):
		return {"ok": false, "why": "skip"}
	var p: Dictionary = store.call(&"person", npc)
	if p.is_empty() or not (String(p.get("age_band", "adult")) in (c.get("ages", ["adult"]) as Array)):
		return {"ok": false, "why": "age"}
	if int(p.get("spouse", 0)) != 0 and int(p.get("spouse", 0)) != pid:
		return {"ok": false, "why": "wed_other"}
	if int(store.call(&"opinion", npc, pid)) < int(c.get("min_opinion_pm", -150)):
		return {"ok": false, "why": "cold"}
	return {"ok": true, "why": ""}


## Deterministic per world and resident: some folk are simply not looking (their own life).
func not_looking(npc_key: String) -> bool:
	var share := float(sec("court").get("not_looking_share", 0.2))
	return RealmRng.draw_f01(_seed(), AiData.key_id(npc_key), RealmRng.STREAM_DEM_MARRIAGE, 0, 0) < share


func _traits(npc: int) -> Array:
	var store: Object = _store()
	var p: Dictionary = store.call(&"person", npc) if store != null else {}
	var out: Array = []
	var t: Variant = p.get("traits", [])
	if t is PackedInt32Array or t is Array:
		for v: Variant in t:
			out.append(int(v))
	while out.size() < 8:
		out.append(0)
	return out


func favorite_gift(npc: int) -> String:
	var store: Object = _store()
	var role := String((store.call(&"person", npc) as Dictionary).get("role", "")) if store != null else ""
	return String((sec("favorite_by_role") as Dictionary).get(role, "honey_cake"))


func disliked_gift(npc: int) -> String:
	var fav := favorite_gift(npc)
	var gifts: Array = doc().get("gifts", [])
	for i in gifts.size():
		if String((gifts[i] as Dictionary)["id"]) == fav:
			return String((gifts[(i + 1) % gifts.size()] as Dictionary)["id"]) if E.pole(_traits(npc), &"greedy") < -30 else ""
	return ""


func _ensure_suitor(slot: int, npc: int) -> Dictionary:
	var s := _suitor(slot, npc)
	if not s.is_empty():
		return s
	var store: Object = _store()
	var pid := _player_person(slot)
	var c: Dictionary = sec("court")
	var op := int(store.call(&"opinion", npc, pid)) if store != null else 0
	var init := clampi(25 + op / 20, int(c.get("initial_approval_min", 10)), int(c.get("initial_approval_max", 40)))
	var r := submit(slot, &"family_register_suitor", {"npc_id": npc, "name": String(store.call(&"display_name", npc)),
		"favorite_gift": favorite_gift(npc), "disliked_gift": disliked_gift(npc), "initial_approval": init})
	if not bool(r.get("ok", false)):
		return {}
	var live: Dictionary = (_live_state(slot)["suitors"] as Dictionary).get(str(npc), {})
	live["key"] = _npc_key(npc)
	live["since_day"] = day()                       # for the Household page, and whose courting it was (an heir begins anew)
	live["gen"] = int(state(slot).get("generation", 1))
	var tw := town_of(String(live["key"]))
	if tw != null:
		live["town"] = int(tw.rec.get("settlement_id", 0))      # where they live, and where the wedding is; none for one of the home town
	return live.duplicate(true)


## ValleyTalk._decorate's hook: the "Court" row (or the spouse's "Our family"), and one remembrance line per resident
## after a succession. Returns `resp` changed in place.
func decorate_talk(talk: ResidentTalk, resp: Dictionary, npc: int, opening: bool) -> Dictionary:
	if npc == 0 or bool(resp.get("closed", false)):
		return resp
	var slot := talk.player_slot
	_household_says(talk, resp, npc, opening)
	if not ValleyHousehold.of(host)._child(slot, talk.talking_key).is_empty():
		return resp
	var menu: Array = resp.get("menu", [])
	for row: Dictionary in menu:
		if String(row.get("id", "")).begins_with("family:"):
			return resp
	if opening:
		_remembrance(slot, npc, resp)
	var row := {}
	var first := _first(npc)
	if is_spouse(slot, npc):
		row = {"id": "family:household", "label": word("household_row")}
	elif not AwayTown.is_away(host) and _know_each_other(slot, npc) and court_status(slot, npc)["ok"]:   # cloud Y: he courts where he can wed
		row = {"id": "family:court", "label": word("court_row") % first}
	if row.is_empty():
		return resp
	var m := menu.duplicate()
	var at := m.size()
	for i in m.size():
		var id := String((m[i] as Dictionary).get("id", ""))
		if id == "farewell" or id.begins_with("attitude:"):
			at = i
			break
	m.insert(at, row)
	resp["menu"] = m
	return resp


# ------------------------------------------------------------------ the country's towns (docs/cloud/n/reach/country_family.md)

## Tests only: "at_once": the row is there from the second talk, as it was. "couples": nobody asks who is wed already. "young": a grown son or daughter is asked, and answers as a child would. "stays": husband or
## wife stays in the old house whatever he buys in their town.
static var planted := ""
var _country_sid := 0          # the settlement whose crowd was last told where his husband or wife lives


## The town that resident `key` lives in, null for one of the home town.
func town_of(key: String) -> SettlementCrowd.Town:
	var sc := SettlementTalk.crowd_of(host)
	return sc.town_of(key) if sc != null and key != "" else null


## The Person, in the one store, of whom `talk` is with. Somebody of a country town is entered there on first need (ValleyLawTowns.enrol), as
## those are who saw a crime, and is never let go again once he courts them (keeps).
func person_of(talk: ResidentTalk) -> int:
	if not (talk is SettlementTalk):
		return talk.talking
	var tw := town_of(talk.talking_key)
	var a := SettlementTalk.crowd_of(host).agent(talk.talking_key) if tw != null else null
	if a == null:
		return 0
	var id := ValleyLawLife.of(host).towns_of(host).enrol(_store(), tw, a.r)
	# A grown son or daughter counts as young in a town's cast up to twenty-four; whoever is of an age to wed is grown to the family's rules.
	if free_to_wed(tw.cast, a.r) and planted != "young":
		var ex: Dictionary = (_store().get(&"extra") as Dictionary).get(id, {})
		if String(ex.get("age_band", "")) == "youth":
			ex["age_band"] = &"adult"
	return id


## Whether Person `id` is one that somebody courts or is wed to: ValleyLawTowns may not forget them.
static func keeps(p_host: Node, id: int) -> bool:
	var vf := p_host.get_node_or_null(NODE_NAME) as ValleyFamily if p_host != null else null
	var f := vf._family() if vf != null else null
	if f == null:
		return false
	for slot in 4:
		var st := f.state_of(slot)
		if int((st.get("spouse", {}) as Dictionary).get("npc_id", 0)) == id or (st.get("suitors", {}) as Dictionary).has(str(id)):
			return true
		for h: Variant in (st.get("lineage_history", []) as Array):
			if int((h as Dictionary).get("spouse_id", 0)) == id:
				return true
	return false


## Whether `r` of a town's `cast` is grown and nobody's husband or wife: the first two of every house are a couple (SettlementPeople.cast); those who
## lodge there, a grown son or daughter and somebody old whom they keep are free. Of the young only who is `youth_from` or older.
static func free_to_wed(cast: Dictionary, r: Dictionary) -> bool:
	match String(r.get("age_band", "")):
		"adult", "elder": pass
		"youth":
			if int(r.get("age", 0)) < int(sec("court").get("youth_from", 20)):
				return false
		_: return false
	if bool(r.get("lodger", false)) or planted == "couples":
		return true
	for h: Dictionary in cast["households"]:
		if String(h["id"]) == String(r["household"]):
			return (h["members"] as Array).find(String(r["id"])) >= 2
	return false


## What husband or wife, his child, a guest of his wedding or a neighbour of his dead says first (ValleyHousehold.opening): in place of the greeting
## where it is one, and alone when it is the child who speaks; and the child's own rows in place of the town's.
func _household_says(talk: ResidentTalk, resp: Dictionary, npc: int, opening: bool) -> void:
	var hh := ValleyHousehold.of(host)
	var slot := talk.player_slot
	var key := talk.talking_key if talk.talking_key != "" else _npc_key(npc)
	var mine := hh.rows(slot, key)
	var child := not hh._child(slot, key).is_empty()
	if child:
		resp["menu"] = mine + [{"id": "farewell", "label": ScreenWords.w("valley.family.farewell")}]
		resp["grave"] = true                       # nobody adds the town's news to it
	if not opening:
		return
	# A matter that weighs on them is said alone; the wedding or the dead wait for the next talk.
	if not child and (resp.get("lines", []) as Array).any(func(l: Dictionary) -> bool: return String(l.get("kind", "")) == "deed"):
		return
	var says := hh.opening(slot, key, _talk_age(talk, npc) in ["child"])
	if says.is_empty():
		return
	var lines: Array = [] if bool(says.get("alone", false)) else (resp.get("lines", []) as Array).duplicate()
	if bool(says.get("greet", false)) and not lines.is_empty() and String((lines[0] as Dictionary).get("kind", "")) == "greet":
		lines.pop_front()
	var own := (says["lines"] as Array).map(func(t: String) -> Dictionary: return {"who": npc, "text": t, "kind": "family"})
	if not child and spouse_key(slot) == key:        # at home nobody greets him as the town does, nor tells him its news before he has sat down
		resp["lines"] = own + lines.filter(func(l: Dictionary) -> bool: return String(l.get("kind", "")) == "hook")
		resp["grave"] = true
		return
	resp["lines"] = own + lines if bool(says.get("greet", false)) or bool(says.get("alone", false)) else lines + own


func _talk_age(talk: ResidentTalk, npc: int) -> String:
	var st: Object = talk._store()
	return String((st.call(&"person", npc) as Dictionary).get("age_band", "adult")) if st != null else "adult"


## SettlementTalk's hook: "Court ..." for whoever is free and has spoken with him before, "Our family" for his wife or husband.
func decorate_country(talk: SettlementTalk, resp: Dictionary, met: bool, opening := false) -> Dictionary:
	var tw := town_of(talk.talking_key)
	var a := SettlementTalk.crowd_of(host).agent(talk.talking_key) if tw != null else null
	if a != null and not bool(resp.get("closed", false)):
		_household_says(talk, resp, talk.talking if talk.talking != 0 else int(resp.get("npc", 0)), opening)
		if not ValleyHousehold.of(host)._child(talk.player_slot, talk.talking_key).is_empty():
			return resp
	var menu: Array = resp.get("menu", [])
	if a == null or bool(resp.get("closed", false)) or menu.any(func(m: Dictionary) -> bool: return String(m.get("id", "")).begins_with("family:")) \
			or not menu.any(func(m: Dictionary) -> bool: return String(m.get("id", "")) == "topic:smalltalk"):      # (a narrower talk has no room for it)
		return resp
	var slot := talk.player_slot
	var row := {}
	if spouse_key(slot) == talk.talking_key:
		row = {"id": "family:household", "label": word("household_row")}
	elif met and free_to_wed(tw.cast, a.r) and (state(slot).get("spouse", {}) as Dictionary).is_empty() and not ValleyHousehold.of(host).mourning(slot):
		var id := int(ValleyLawLife.of(host).towns_of(host)._known(_store()).get(talk.talking_key, 0))
		var sid := int(tw.rec.get("settlement_id", 0))
		# (their own book of people does not count his talks: the towns' memory of him does, this one not yet)
		var known := not _suitor(slot, id).is_empty() or planted == "at_once" or TownMemory.of(_session()).times(slot, sid, a.name) >= int(sec("court").get("known_times", 3))
		if known and (id == 0 or bool(court_status(slot, id)["ok"])):
			row = {"id": "family:court", "label": word("court_row") % a.name.get_slice(" ", 0)}
	if row.is_empty():
		return resp
	var m := menu.duplicate()
	var at := m.size()
	for i in m.size():
		var mid := String((m[i] as Dictionary).get("id", ""))
		if mid == "farewell" or mid.begins_with("attitude:"):
			at = i
			break
	m.insert(at, row)
	resp["menu"] = m
	return resp


func spouse_key(slot: int) -> String:
	return String((state(slot).get("spouse", {}) as Dictionary).get("key", ""))


## Where the wedding of `slot` is held: {pos, id (0: at home), town}: the green of the town the betrothed lives in.
func wedding_place(slot: int) -> Dictionary:
	var sid := int(betrothed(slot).get("town", 0))
	if sid == 0:
		return {"pos": green_pos, "id": 0, "town": ""}
	var sc := SettlementTalk.crowd_of(host)
	var tw: SettlementCrowd.Town = null
	for t: SettlementCrowd.Town in (sc.towns if sc != null else []):
		if int(t.rec.get("settlement_id", 0)) == sid:
			tw = t
	if tw == null:
		return {"pos": Vector3.INF, "id": sid, "town": ""}
	var c: Vector2 = tw.rec["pos"]
	return {"pos": _ground(Vector3(c.x, 0.0, c.y)) if tw.live else Vector3(c.x, float(tw.rec.get("ground_y", 0.0)), c.y),
		"id": int(tw.rec.get("settlement_id", 0)), "town": SettlementServices.place_name(tw.rec)}


## Nobody is asked to walk out with him in the first talk they ever have (AUDIT_6 no. 6): from the second one on. A life
## taken up here has known them for years and counts as met.
## Whether they have spoken together often enough that he may let them see he likes them (court.known_from), or he does so already. In a newcomer's
## first hours nobody's talk has the row: it stood with everybody he met twice, one bare button more.
func _know_each_other(slot: int, npc: int) -> bool:
	if not _suitor(slot, npc).is_empty():
		return true
	var store: Object = _store()
	return store != null and not _strangers(slot, npc) and (planted == "at_once"
		or int((store.call(&"rel", npc, _player_person(slot)) as Dictionary).get("familiarity", 0)) >= int(sec("court").get("known_from", 30)))


func _strangers(slot: int, npc: int) -> bool:
	var s := _session()
	var svc: Object = s.deeds.dialogue if s != null and s.deeds != null else null
	return svc != null and bool(svc.call(&"is_first_meeting", _player_person(slot), npc))


func _remembrance(slot: int, npc: int, resp: Dictionary) -> void:
	var st := state(slot)
	var hist: Array = st.get("lineage_history", [])
	if hist.is_empty():
		return
	var gen := int(st.get("generation", 1))
	var k := "%d:%d:%d" % [slot, gen, npc]
	if _remembered.has(k):
		return
	_remembered[k] = true
	var parent := String((hist[hist.size() - 1] as Dictionary).get("full_name", ""))
	var pfirst := parent.split(" ", false)[0] if parent != "" else parent
	var lines: Array = (doc().get("words", {}) as Dictionary).get("remember", [])
	if lines.is_empty():
		return
	var i := RealmRng.draw_int_range(_seed(), npc, RealmRng.STREAM_PPL_OPINION, gen, 7, 0, lines.size() - 1)
	var text := String(lines[i]) % [pfirst, String(st.get("given_name", ""))]
	var ls: Array = resp.get("lines", [])
	ls.append({"who": npc, "text": text, "kind": "remembrance"})
	resp["lines"] = ls
	remarks.append({"who": npc, "text": text})
	last_remark = text


static func has_menu_row(resp: Dictionary, id: String) -> bool:
	for r: Variant in (resp.get("menu", []) as Array):
		if String((r as Dictionary).get("id", "")) == id:
			return true
	return false


func _first(npc: int) -> String:
	var store: Object = _store()
	return String(store.call(&"first_name", npc)) if store != null else "them"


func _court_menu(slot: int, npc: int) -> Array:
	var first := _first(npc)
	var m: Array = [{"id": "family:walk", "label": word("court_walk") % first}]
	for g_v: Variant in (doc().get("gifts", []) as Array):
		var g := g_v as Dictionary
		m.append({"id": "family:gift:" + String(g["id"]), "label": word("court_gift") % [String(g["label"]), int(g["cost_cp"])]})
	var s := _suitor(slot, npc)
	if not s.is_empty() and int(s.get("approval", 0)) >= int(sec("court").get("propose_at", 80)) and int(s.get("betrothed_day", -1)) < 0:
		m.append({"id": "family:propose", "label": word("court_propose") % first})
	m.append({"id": "family:back", "label": word("court_back")})
	m.append({"id": "farewell", "label": ScreenWords.w("valley.family.farewell")})
	return m


func _household_menu(slot: int) -> Array:
	var st := state(slot)
	var m: Array = ValleyHousehold.of(host).rows(slot, spouse_key(slot))
	for c_v: Variant in (st.get("children", []) as Array):
		var c := c_v as Dictionary
		if String(c["heir_id"]) != String(st.get("designated_heir_id", "")):
			m.append({"id": "family:heir:" + String(c["heir_id"]), "label": word("household_heir") % String(c["given_name"])})
	var h := heir_of(slot)
	if not h.is_empty() and is_grown(h):
		m.append({"id": "family:retire", "label": word("household_retire") % String(h["given_name"])})
	m.append({"id": "family:back", "label": word("court_back")})
	m.append({"id": "farewell", "label": ScreenWords.w("valley.family.farewell")})
	return m


func heir_of(slot: int) -> Dictionary:
	var st := state(slot)
	for c_v: Variant in (st.get("children", []) as Array):
		if String((c_v as Dictionary)["heir_id"]) == String(st.get("designated_heir_id", "")):
			return c_v as Dictionary
	var kids: Array = st.get("children", [])
	return kids[0] as Dictionary if not kids.is_empty() else {}


func _resp(talk: ResidentTalk, npc: int, lines: Array, menu: Array, outcome: String = "") -> Dictionary:
	var ls: Array = []
	for t: String in lines:
		if t != "":
			ls.append({"who": talk.talking, "text": t, "kind": "family"})
	return {"npc": talk.talking, "player": talk._player_person(), "speaker": String(_store().call(&"display_name", npc)),
		"lines": ls, "menu": menu, "closed": false, "outcome": outcome}


## ValleyTalk._scene_choice's hook: the "family:*" rows. {} when not ours.
func talk_choice(talk: ResidentTalk, choice: String) -> Dictionary:
	var slot := talk.player_slot
	if talk.talking == 0 or not choice.begins_with("family:"):
		return {}
	var key0 := talk.talking_key if talk.talking_key != "" else _npc_key(talk.talking)
	var did := ValleyHousehold.of(host).choose(slot, key0, choice.trim_prefix("family:"))
	if did != "":
		var of_child := not ValleyHousehold.of(host)._child(slot, key0).is_empty()
		var after: Array = ValleyHousehold.of(host).rows(slot, key0) + [{"id": "farewell", "label": ScreenWords.w("valley.family.farewell")}] if of_child else _household_menu(slot)
		return _resp(talk, person_of(talk) if not of_child else talk.talking, [did], after, "household").merged({"grave": of_child}, true)
	var npc := person_of(talk)
	if npc == 0:
		return {}
	var arg := choice.trim_prefix("family:")
	if arg == "back":
		var svc := talk._service()                 # (the talk's own people: a country town's are not those of the one store)
		var pid := talk._player_person()
		var c: Dictionary = ResidentTalk.Ctx.build(talk._store(), talk.talking, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
		var sess: Dictionary = (svc.get(&"sessions") as Dictionary).get("%d:%d" % [pid, talk.talking], {})
		return _resp(talk, npc, [], svc.call(&"_menu", pid, talk.talking, c, sess))
	if arg == "household":
		return _resp(talk, npc, [household_line(slot), ValleyHousehold.of(host).where_line(slot), ValleyUpbringing.heir_line(_session(), slot, String(heir_of(slot).get("given_name", "")))], _household_menu(slot))
	if arg.begins_with("heir:"):
		var r := submit(slot, &"family_designate_heir", {"heir_id": arg.trim_prefix("heir:")})
		last_result = r
		var h := heir_of(slot)
		if bool(r.get("ok", false)):
			_toast(word("toast_heir_named") % String(h.get("given_name", "")))
		return _resp(talk, npc, [household_line(slot)], _household_menu(slot), "heir")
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
	var cs := court_status(slot, npc)
	if not bool(cs["ok"]) and not is_spouse(slot, npc):
		return _resp(talk, npc, [word("refuse_cold")], [{"id": "family:back", "label": word("court_back")}, {"id": "farewell", "label": ScreenWords.w("valley.family.farewell")}])
	var key := _npc_key(npc)
	if not_looking(key):
		last_result = {"ok": false, "error": "not_looking"}
		return _resp(talk, npc, [word("refuse_not_looking")], [{"id": "family:back", "label": word("court_back")}, {"id": "farewell", "label": ScreenWords.w("valley.family.farewell")}], "refused")
	if arg == "court":
		_ensure_suitor(slot, npc)
		return _resp(talk, npc, [], _court_menu(slot, npc))
	var s := _ensure_suitor(slot, npc)
	if s.is_empty():
		return {}
	var d := day()
	var lines: Array = []
	var outcome := ""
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
		lines.append(HouseholdDay.word("invite"))
		last_result = {"ok": true, "betrothed": npc}
		outcome = "betrothed"
	return _resp(talk, npc, lines, _court_menu(slot, npc), outcome)


## Cloud SK: approval a courting walk or gift adds for `slot`'s charm perk (0 without the book or the perk).
static func court_perk_bonus(bk: SkillBook, slot: int) -> int:
	return roundi(bk.fx(slot, "charm.court_add")) if bk != null and bk.has_slot(slot) else 0


func household_line(slot: int) -> String:
	var st := state(slot)
	var names: Array = []
	for c_v: Variant in (st.get("children", []) as Array):
		var c := c_v as Dictionary
		var heir := String(c["heir_id"]) == String(st.get("designated_heir_id", ""))
		names.append(String(c["given_name"]) + (" (heir)" if heir else ""))
	if names.is_empty():
		return word("household_none")
	var h := heir_of(slot)
	return word("household_line") % ", ".join(names) + ("" if is_grown(h) else " " + word("retire_small") % String(h["given_name"]))


## The betrothed suitor of `slot` ({} none): accepted a proposal, not yet wed.
func betrothed(slot: int) -> Dictionary:
	if not (state(slot).get("spouse", {}) as Dictionary).is_empty():
		return {}
	for s_v: Variant in (state(slot).get("suitors", {}) as Dictionary).values():
		var s := s_v as Dictionary
		if int(s.get("betrothed_day", -1)) >= 0 and not bool(s.get("married", false)):
			return s
	return {}


func wedding_open(slot: int) -> bool:
	var b := betrothed(slot)
	if b.is_empty() or day() <= int(b.get("betrothed_day", 0)):
		return false
	var hrs: Array = sec("court").get("wed_hours", ["08:00", "20:00"])
	return AiData.in_window(minute_of_day(), AiData.parse_hm(String(hrs[0])), AiData.parse_hm(String(hrs[1])))


## The vows on the green: the sim's marriage, the Person store's spouse bond, the spouse's move, the town's notice.
func hold_wedding(slot: int, treat := false) -> Dictionary:
	if not wedding_open(slot):
		return {"ok": false, "error": "not_now"}
	var hh := ValleyHousehold.of(host)
	var there := hh.here(slot)
	var came := hh.guests(slot).duplicate() if not there.is_empty() else []
	var b := betrothed(slot)
	var npc := int(b["npc_id"])
	var wp := wedding_place(slot)
	var r := submit(slot, &"family_marry", {"npc_id": npc})
	last_result = r
	if not bool(r.get("ok", false)):
		return r
	var live := _live_state(slot)
	var sp: Dictionary = live["spouse"]
	sp["town"] = int(wp["id"])
	sp["wed_day"] = day()
	sp["key"] = String(b.get("key", _npc_key(npc)))
	var store: Object = _store()
	var pid := _player_person(slot)
	if store != null and pid != 0:
		(store.get(&"persons") as Dictionary)[npc]["spouse"] = pid
		(store.get(&"persons") as Dictionary)[pid]["spouse"] = npc
		store.call(&"nudge_rel", npc, pid, 300, 80, E.B_SPOUSE)
		store.call(&"nudge_rel", pid, npc, 300, 80, E.B_SPOUSE)
		store.call(&"_touch", "persons", npc)
		store.call(&"_touch", "persons", pid)
	_keep_spouse_home(slot)
	var name := String(sp.get("name", ""))
	if int(wp["id"]) != 0:
		_notice(slot, "event.Wedding", word("notice_wed_town") % [String(live.get("full_name", "")), name, String(wp["town"])])
		if country_house(slot).is_empty():
			_toast(word("toast_wed_town") % [name, _first(npc), String(wp["town"])])
		else:
			_toast(word("toast_wed") % [name, _first(npc), home_label(slot)])      # he has a house there already: they move in
	else:
		_notice(slot, "event.Wedding", word("notice_wed") % [String(live.get("full_name", "")), name])
		_toast(word("toast_wed") % [name, _first(npc), home_label(slot)])
	hh.wedded(slot, came, treat, int(wp["id"]))
	WorldSound.tell(host, "wedding", wp["pos"])   # cloud AU: the bells, and people cheer
	return r


# ------------------------------------------------------------------ the heir plays on

## Hands the family's road to the heir ("retirement" by choice, "permadeath" on death): the sim's atomic succession
## through the bus (the causal ripple moves deeds, items and heirlooms), then the store's records and the town's word.
## Planted fault for the tests: a newborn may take the seat (QA AUDIT_5 no. 4: wedding on day 4, emperor on day 6).
static var planted_any_age := false


## `heir_id`: whom he chose at the death (FamilyHeirs); without it whoever was named and is grown, else the eldest who is.
func hand_on(slot: int, cause: String, heir_id := "") -> Dictionary:
	var before := state(slot)
	if (before.get("children", []) as Array).is_empty():
		return {"ok": false, "error": "no_eligible_heir"}
	var next := grown_heir(slot)
	var passed := {}
	if heir_id != "" and FamilyHeirs.planted != "deaf":
		for c: Dictionary in FamilyHeirs.of(self, slot):
			if String(c["heir_id"]) == heir_id:
				next = c
				passed = FamilyHeirs.passed(self, slot, heir_id)
	if next.is_empty():
		return {"ok": false, "error": "heir_too_small"}
	if String(next["heir_id"]) != String(before.get("designated_heir_id", "")):
		submit(slot, &"family_designate_heir", {"heir_id": String(next["heir_id"])})     # the named one is still small: the grown one takes it up
	var parent := String(before.get("full_name", ""))
	var r := submit(slot, &"heir_succeed", {"cause": cause})
	last_result = r
	if not bool(r.get("ok", false)):
		return r
	successions += 1
	var st := state(slot)
	var heir_full := String(st.get("full_name", ""))
	var store: Object = _store()
	var pid := _player_person(slot)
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
	FamilyHeirs.pass_over(self, slot, String(passed.get("heir_id", "")))
	_tell_chronicle(slot, heir_full if heir_full.to_utf8_buffer().size() <= 24 else String(st.get("given_name", "")), cause == "permadeath")
	_notice(slot, "event.Remembrance", word("notice_remember") % [parent, heir_full])
	_toast(word("toast_heir") % [heir_full, parent])
	_keep_spouse_home(slot)
	return r


## The Chronicle's person of `slot` is the heir from now on (OP_P_SUCCEED, cloud U: the realm went on speaking of the parent; QA V95):
## a crown passes by right, and the council, the decrees and the annals have the new name. True when it was taken.
func _tell_chronicle(slot: int, heir_name: String, died: bool) -> bool:
	var s := _session()
	var ch: Object = s.get(&"chronicle") if s != null else null
	if ch == null or not ch.has_method(&"submit_succeed") or heir_name == "":
		return false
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
	return false


func _on_player_died() -> void:
	if not grown_heir(_slot()).is_empty():
		_death_pending = 0.0


## Death with an heir: the heir takes up the road at home (the Flagon's door), on their feet. Under combat.permadeath every
## fall comes here from the valley's one defeat path (ValleyJourneysEnd); without it the hero gets up as before.
func succeed_on_death(slot: int, heir_id := "") -> void:
	var r := hand_on(slot, "permadeath", heir_id)
	if bool(r.get("ok", false)):
		stand_at_home(slot)


## Before the door of the home town's inn (HomePlace), or the Flagon's where home is the basin; whole and on their feet.
func stand_at_home(slot: int) -> void:
	var a := _actor(slot)
	if a == null:
		return
	var there := home_door()
	if not there.is_empty():
		a.revive(there["at"], float(there["yaw"]))
		world.teleport_player(a, there["at"])
		return
	var e := FlagonDoor.of(host).entry()
	var at: Vector3 = (e["outside"] as Vector3) if not e.is_empty() else a.global_position
	a.revive(at + Vector3(0, 0.1, 0), float(e.get("yaw_out", a.rotation.y)) if not e.is_empty() else a.rotation.y)
	if world != null:
		world.teleport_player(a, at + Vector3(0, 0.1, 0))


## {at, yaw} a step before the inn of the town that is his home, its square where it has none; {} while home is the basin.
func home_door() -> Dictionary:
	var s := _session()
	if HomePlace.id_of(s) == "" or not (world is ValleyWorld) or (world as ValleyWorld).region == null:
		return {}
	var h := HomePlace.of(s, (world as ValleyWorld).region.design)
	if String(h["kind"]) == "basin":
		return {}
	var pl: Dictionary = (h["places"] as Dictionary).get("inn", h["places"]["square"])
	var out: Vector2 = pl["dir"]
	var p: Vector2 = (pl["door"] as Vector2) + out * 1.6
	return {"at": Vector3(p.x, (world as ValleyWorld).ground_y_at(p.x, p.y) + 0.1, p.y), "yaw": atan2(out.x, out.y)}


# ------------------------------------------------------------------ pets

func pets(slot: int) -> Dictionary:
	return state(slot).get("pets", {}) as Dictionary


func pet_world_pos(slot: int, pet_id: String) -> Vector3:
	return pet_pos.get("%d:%s" % [slot, pet_id], Vector3.ZERO)


func adopt(slot: int, stray_id: String) -> Dictionary:
	var sd := _stray(stray_id)
	if sd.is_empty() or pets(slot).has(String(sd["pet_id"])):
		return {"ok": false, "error": "no_stray"}
	var r := submit(slot, &"pet_adopt", {"pet_id": String(sd["pet_id"]), "species": String(sd["sim_kind"]), "pet_name": String(sd["name"])})
	last_result = r
	if bool(r.get("ok", false)):
		var p: Dictionary = (_live_state(slot)["pets"] as Dictionary)[String(sd["pet_id"])]
		p["mode"] = "follow"
		pet_pos["%d:%s" % [slot, String(sd["pet_id"])]] = stray_pos.get(stray_id, table_pos)
		_toast(word("toast_adopted") % String(sd["name"]))
	return r


func _stray(stray_id: String) -> Dictionary:
	for s_v: Variant in (sec("pets").get("strays", []) as Array):
		if String((s_v as Dictionary)["pet_id"]) == stray_id:
			return s_v as Dictionary
	return {}


## True when `pet_id` would eat now (hunger at least `pets.hungry_at`): a fed pet turns the food away.
func pet_hungry(slot: int, pet_id: String) -> bool:
	var p := pets(slot).get(pet_id, {}) as Dictionary
	return not p.is_empty() and float(p.get("hunger", 0.0)) >= float(sec("pets").get("hungry_at", 10.0))


## Feeds a hungry pet for copper. A pet that is not hungry turns it away: no charge, nothing changes (QA audit 1 item
## 4: feeding a fed hound bought loyalty 60 -> 100 at 2 copper a press). Loyalty grows from one feeding a valley day
## (`fed_day` on the pet, saved with the family's pets); a second meal the same day only fills them.
func feed_pet(slot: int, pet_id: String) -> Dictionary:
	var cost := int(sec("pets").get("feed_cost_cp", 2))
	var nm := String((pets(slot).get(pet_id, {}) as Dictionary).get("name", ""))
	if pets(slot).has(pet_id) and not pet_hungry(slot, pet_id):
		_toast(word("toast_not_hungry") % nm)
		last_result = {"ok": false, "error": "not_hungry"}
		return last_result
	if coin(slot) < cost:
		_toast(word("toast_poor"))
		return {"ok": false, "error": "poor"}
	var live: Dictionary = (_live_state(slot).get("pets", {}) as Dictionary).get(pet_id, {})
	var loyal0 := float(live.get("loyalty", 0.0))
	var fed_today := int(live.get("fed_day", -1)) == day()
	_pay(slot, cost)
	var r := submit(slot, &"pet_feed", {"pet_id": pet_id})
	last_result = r
	if bool(r.get("ok", false)):
		if fed_today:
			live["loyalty"] = loyal0              # loyalty is earned once a day; the sim's meal still fills them
		live["fed_day"] = day()
		_toast(word("toast_fed") % nm)
	return r


func set_pet_mode(slot: int, pet_id: String, mode: String) -> void:
	var p: Dictionary = (_live_state(slot)["pets"] as Dictionary).get(pet_id, {})
	if p.is_empty():
		return
	_tell_pet(slot, pet_id, p, mode)
	_toast((word("toast_stay") if mode == "stay" else word("toast_called")) % String(p.get("name", "")))


## `mode` for the pet of record `p`; where it stays is kept with it (at: [x, z in mm]).
func _tell_pet(slot: int, pet_id: String, p: Dictionary, mode: String) -> void:
	p["mode"] = mode
	p.erase("at")
	if mode == "stay":
		var at := pet_world_pos(slot, pet_id)
		p["at"] = [roundi(at.x * 1000.0), roundi(at.z * 1000.0)]


## The whistle (the `call_horse` action): every pet of `slot` within reach comes, unless too hungry.
func call_pets(slot: int) -> int:
	var a := _actor(slot)
	if a == null:
		return 0
	var n := 0
	for pk: Variant in pets(slot).keys():
		var p := pets(slot)[pk] as Dictionary
		var key := "%d:%s" % [slot, String(pk)]
		if float(p.get("hunger", 0.0)) >= float(sec("pets").get("sulk_hunger", 90.0)):
			_toast(word("toast_sulk") % String(p.get("name", "")))
			continue
		var at: Vector3 = pet_pos.get(key, a.global_position)
		if at.distance_to(a.global_position) > float(sec("pets").get("call_reach_m", 80.0)):
			continue
		_tell_pet(slot, String(pk), (_live_state(slot)["pets"] as Dictionary)[pk], "follow")
		n += 1
		_toast(word("toast_called") % String(p.get("name", "")))
	return n


const PET_REST_M := 1.2
const PET_MEET_COS := 0.7          # (within 45 degrees of its place he comes toward it)
## Planted fault for the tests: a pet at heel runs before him and trots round whoever turns to it, always out of reach, as it did.
static var planted_circles := false


func _move_pets(slot: int, dt: float) -> void:
	var a := _actor(slot)
	if a == null or world == null:
		return
	var pd: Dictionary = sec("pets")
	var follow := float(pd.get("follow_m", 2.2))
	var speed := float(pd.get("run_mps", 5.5))
	var sulk := float(pd.get("sulk_hunger", 90.0))
	var going := Vector2(a.velocity.x, a.velocity.z)
	var still := going.length() < 0.3
	var i := 0
	for pk: Variant in pets(slot).keys():
		var p := pets(slot)[pk] as Dictionary
		var key := "%d:%s" % [slot, String(pk)]
		var at: Vector3 = pet_pos.get(key, a.global_position + Vector3(1.5, 0, 1.5))
		if String(p.get("mode", "follow")) == "follow" and float(p.get("hunger", 0.0)) < sulk:
			var goal := a.global_position - (a.global_transform.basis.z * (-follow if planted_circles else follow))      # (his front is +z: at heel is behind him)
			goal += a.global_transform.basis.x * (0.8 * float(i))
			var to := Vector3(goal.x - at.x, 0.0, goal.z - at.z)
			var d := to.length()
			var by := Vector2(at.x - a.global_position.x, at.z - a.global_position.z)
			if by.length() <= follow + PET_REST_M and (still or going.normalized().dot(by.normalized()) > PET_MEET_COS) and not planted_circles:
				d = 0.0            # it is by him, and he stands or comes toward it: it neither trots round him nor backs away, so that he can step up to it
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
	if host == null or world == null or not is_inside_tree():
		return
	if InputMap.has_action(&"call_horse") and event.is_action_pressed(&"call_horse", false, true):
		call_pets(_slot())


# ------------------------------------------------------------------ the interact key

## What the interact key reaches for `slot` from where they stand: {"kind": "table" | "stage" | "stray" | "pet" |
## "wedding", "ref", "distance_m"}; {} for nothing.
## Cloud Z: what this system would answer the interact key with, unless the valley's own pick is nearer (ValleyKeyGate).
func interact_target(slot: int) -> Dictionary:
	var t := _own_interact_target(slot)
	if _looks_past_it_in_the_hall(t):
		return {}
	if _goes_to_it_in_the_hall(t):
		return t
	if not t.is_empty() and ValleyKeyGate.yields(host, float(t.get("distance_m", 0.0)), String(PACED_AS.get(String(t["kind"]), "")),
			false, ValleyKeyGate.looks_at(host, t["at"], 0.6 if String(t["kind"]) in ["table", "stage"] else 0.3)):
		return {}
	if String(t.get("kind", "")) == "pet" and not ValleyKeyGate.planted_off and _standing_use():
		return {}
	if String(t.get("kind", "")) in ["pet", "stray"] and not planted_hound_first and _waited_for():
		return {}
	return t


## INTERFACE, 30 December: he looks straight at a guest beside the table (or at any other thing of the hall), and the table lies within the
## middle of his view: what he looks at has the key, as everywhere (InteractPick 7 and 8), and not the table.
static var planted_table_first := false      # tests only: the table has it, as it had


func _looks_past_it_in_the_hall(t: Dictionary) -> bool:
	if planted_table_first or not (String(t.get("kind", "")) in ["table", "stage"]) or not (host is LivingValley) or not FlagonDoor.of(host).own_hall():
		return false
	var lv := host as LivingValley
	var at := float((lv.key_use().get("pick", {}) as Dictionary).get("angle_deg", 180.0))
	return at <= InteractPick.LOOK_DEG and at + InteractPick.SAME_LINE_DEG < _off_look(table_pos if String(t["kind"]) == "table" else stage_pos)


func _off_look(at: Vector3) -> float:
	var to := at - (host as LivingValley).player_actor.global_position
	var fwd := (host as LivingValley).interact_forward()
	return absf(rad_to_deg(Vector2(to.x, to.z).angle_to(Vector2(fwd.x, fwd.z)))) if Vector2(to.x, to.z).length() > 0.05 else 0.0


## In the Flagon's own hall the dice and the singer's place stand among full benches: a guest is always nearer, and in the first
## hour the second of the two was held back as one new thing too many (the old room held nothing back). Whoever has stopped there
## and looks at it has it.
func _goes_to_it_in_the_hall(t: Dictionary) -> bool:
	var kind := String(t.get("kind", ""))
	if not (kind in ["table", "stage"]) or not (host is LivingValley) or not FlagonDoor.of(host).own_hall() \
			or ValleyKeyGate.fight_on(host) != &"" or not ThemeTown.offers("key:" + String(PACED_AS[kind])):
		return false
	var lv := host as LivingValley
	var fh := ValleyFirstHour.of(lv)
	var to := (table_pos if kind == "table" else stage_pos) - lv.player_actor.global_position
	var fwd := lv.interact_forward()
	if not fh.stands_before_one() or Vector2(to.x, to.z).normalized().dot(Vector2(fwd.x, fwd.z).normalized()) < cos(deg_to_rad(InteractPick.CENTRE_DEG)):
		return false
	fh.meet(String(PACED_AS[kind]))
	return true


## Those who stand there for his sake: whom he is to meet, and who comes to tell him something.
const WAITERS: Array[String] = ["pleas", "stories", "matters", "onward"]
## Tests only (test_pleas_live PL11): the hound has the key, as it did.
static var planted_hound_first := false


## Cloud MQ: he looks at somebody who waits for him, and a stray sits nearer. The hound by the Flagon took the key from whoever
## stood beside it, for as long as it sat there. Turned to the hound, he has the hound.
func _waited_for() -> bool:
	if host == null or not host.has_method(&"key_use"):
		return false
	var pick: Dictionary = (host.call(&"key_use") as Dictionary).get("pick", {})
	return String(pick.get("provider", "")) in WAITERS and float(pick.get("angle_deg", 180.0)) <= 45.0


## A pet at the player's heels gives way to any thing that stands there (the Flagon's door, a stall, the forge): it
## comes along to every door, and took the key for its own card where the inn should have asked about a room. With a
## resident the nearer of the two still has the key.
func _standing_use() -> bool:
	if host == null or not host.has_method(&"key_use"):
		return false
	var u: Dictionary = host.call(&"key_use")
	return u.has("act") or bool((u.get("pick", {}) as Dictionary).get("fixed", false))


func _own_interact_target(slot: int) -> Dictionary:
	var a := _actor(slot)
	if a == null or world == null:
		return {}
	var p := a.global_position
	var best := {}
	var best_d := INF
	var cands: Array = [["table", "", table_pos, float(sec("table").get("reach_m", 1.6))],
		["stage", "", stage_pos, float(sec("stage").get("reach_m", 1.6))]]
	for sid: Variant in stray_pos.keys():
		if not pets(slot).has(String(sid)):
			cands.append(["stray", String(sid), stray_pos[sid], float(sec("pets").get("reach_m", 1.8))])
	for pk: Variant in pets(slot).keys():
		cands.append(["pet", String(pk), pet_world_pos(slot, String(pk)), float(sec("pets").get("reach_m", 1.8))])
	if not betrothed(slot).is_empty() and not AwayTown.is_away(host):   # cloud Y: the wedding is on the home town's green
		var wp := wedding_place(slot)
		# On a country town's green stands its well or its cross: he stands before it, and the reach is counted from there.
		cands.append(["wedding", "", wp["pos"], float(sec("court").get("green_reach_m" if int(wp["id"]) == 0 else "square_reach_m", 4.0))])
	for cr: Array in ValleyHousehold.of(host).cradles(slot):
		cands.append(["cradle", String(cr[0]), cr[1], 1.8])
	var vigil := ValleyHousehold.of(host).vigil_at(slot)
	if vigil.is_finite():
		cands.append(["vigil", "", vigil, HouseholdDay.num("death", "country_reach_m")])
	for c: Array in cands:
		var at: Vector3 = c[2]
		var d := Vector2(p.x - at.x, p.z - at.z).length()
		if d <= float(c[3]) and absf(p.y - at.y) < 2.5 and d < best_d:
			best_d = d
			best = {"kind": String(c[0]), "ref": String(c[1]), "distance_m": d, "at": at}
	return best


## The prompt and the key read this one decision (QA audit 1 item 3): what this system's thing is, unless the valley's
## own pick (ValleyKeyGate, the same pick the HUD's prompt shows when ours is not up) is nearer. No other rule may
## take the key away from a thing whose prompt is showing, or the key does something the HUD did not say.
func key_target(slot: int) -> Dictionary:
	return interact_target(slot)


func prompt_for(slot: int) -> String:
	return prompt_of(slot, key_target(slot))


func prompt_of(slot: int, t: Dictionary) -> String:
	match String(t.get("kind", "")):
		"table":
			return "[@interact] %s" % word("prompt_table")
		"stage":
			return "[@interact] %s" % word("prompt_stage")
		"stray":
			return "[@interact] %s" % (word("prompt_stray") % String(_stray(String(t["ref"])).get("label", "")))
		"pet":
			return "[@interact] %s" % (word("prompt_pet") % String((pets(slot).get(String(t["ref"]), {}) as Dictionary).get("name", "")))
		"cradle":
			return "[@interact] %s" % HouseholdDay.word("look_in", {"child": _child_name(slot, String(t["ref"]))})
		"vigil":
			return "[@interact] %s" % HouseholdDay.word("vigil", {"late": HouseholdDay.first(String(ValleyHousehold.of(host).late(slot).get("name", "")))})
		"wedding":
			return "[@interact] %s" % (word("prompt_wedding") if int(wedding_place(slot)["id"]) == 0 else word("prompt_wedding_town") % String(wedding_place(slot)["town"]))
	return ""


func _child_name(slot: int, heir_id: String) -> String:
	for c: Dictionary in state(slot).get("children", []):
		if String(c["heir_id"]) == heir_id:
			return String(c["given_name"])
	return ""


## The interact key for `slot`. True when it was ours: the same decision the prompt shows (key_target). A resident
## the valley's pick holds nearer keeps the talk (the gate yields, our prompt is down); a resident the pick does not
## hold (behind the player, out of its view) does not take the key from the thing the prompt names. The key acts only
## on what the HUD shows: if our prompt is up but names something else now (it moved since), the press only brings the
## prompt up to date; if the HUD shows another system's prompt, the key is left to it.
## Tests only (test_n_audit2_e2e BARREL_E, the planted fault): the press asks the gate again, as before QA audit 2.
var planted_gate_at_press := false


func try_interact(slot: int) -> bool:
	var t := key_target(slot)
	var want := prompt_of(slot, t)
	var shown := shown_prompt()
	var ours := _prompt_owned and shown != "" and shown == last_prompt
	if ours and want != shown and not planted_gate_at_press:
		# Lane N (QA audit 2, PLAY_2 R3.4): the HUD named our thing on the frame the player read it, and the valley's
		# pick crept nearer before the key went down (a resident walking by, a turn of the view): the gate yielded and
		# E did nothing under the barrel's words. What the player read acts, while it is still in our own reach.
		var own := _own_interact_target(slot)
		if not own.is_empty() and prompt_of(slot, own) == shown:
			t = own
			want = shown
	_sync_prompt()
	if t.is_empty() or want != shown:
		return ours
	if String(t["kind"]) == "cradle":
		ValleyHousehold.of(host).look_in(slot, String(t["ref"]))
		return true
	if String(t["kind"]) == "vigil":
		ValleyHousehold.of(host).stand_vigil(slot)
		return true
	var wp := wedding_place(slot) if String(t["kind"]) == "wedding" else {}
	open_card(slot, String(t["kind"]), String(t.get("ref", "")), wp if int(wp.get("id", 0)) != 0 else {})
	return true


## The prompt the HUD shows now (what the player reads before pressing the key); our own last one without a HUD.
func shown_prompt() -> String:
	var h: Variant = host.get("hud") if host != null else null
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"prompt_text"):
		return String((h as Object).call(&"prompt_text"))
	return last_prompt


func _unhandled_input(event: InputEvent) -> void:
	if host == null or world == null or not is_inside_tree():
		return
	if host.has_method(&"is_automated_mode") and bool(host.call(&"is_automated_mode")):
		return
	if host.has_method(&"_is_any_modal_open") and bool(host.call(&"_is_any_modal_open")):
		return
	if bool(host.get("_in_dungeon")):
		return
	if ValleyTalk.of(host).is_open():
		return
	if event.is_action_pressed(&"interact", false, true):
		if try_interact(_slot()):
			get_viewport().set_input_as_handled()


# ------------------------------------------------------------------ the cards

func card_open() -> bool:
	return _card != null and is_instance_valid(_card) and _card.is_open()


## `here`: the country town's house it stands in (ValleyTownHouse.here_of); {}: Belorgard's own.
func open_card(slot: int, kind: String, ref: String = "", here: Dictionary = {}) -> void:
	_card_slot = slot
	_card_kind = kind
	_card_ref = ref
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "FamilyCard"
		add_child(_card)
		_card.choice_selected.connect(card_choose)
		_card.dismissed.connect(_on_card_dismissed)
	_card.bind(host.get("hud_orchestrator"), slot)
	_there = here
	_present({})
	if host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


func card_choices(slot: int) -> Array:
	var out: Array = []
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
			if not ValleyHousehold.of(host).here(slot).is_empty():
				out.append(ValleyHousehold.of(host).treat_row(slot))
	out.append({"id": "leave", "text": word("leave"), "hint": "", "enabled": true})
	return out


func _present(notice: Dictionary) -> void:
	var slot := _card_slot
	var title := ""
	var sub := ""
	var body := ""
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
			body = pet_says(p)
		"wedding":
			title = word("wedding_title")
			body = ValleyHousehold.of(host).wedding_body(slot)
	_card.present({"title": title, "subtitle": sub, "body": body, "facts": [{"k": ScreenWords.w("valley.companion_life.purse"), "v": VoiceWords.money(coin(slot))}],
		"notice": notice, "choices": card_choices(slot), "show_hints": true, "realm_material": "forge_iron"})


## How a pet is doing, in words: hunger by the marks its feeding and its sulking go by, then how it stands to him.
static func pet_says(p: Dictionary) -> String:
	var hunger := float(p.get("hunger", 0.0))
	var loyal := float(p.get("loyalty", 0.0))
	var pd := sec("pets")
	var h := "pet_too_hungry" if hunger >= float(pd.get("sulk_hunger", 90.0)) else ("pet_hungry" if hunger >= 50.0 else ("pet_could_eat" if hunger >= float(pd.get("hungry_at", 10.0)) else "pet_fed"))
	return word(h) + " " + word("pet_loyal" if loyal >= 85.0 else ("pet_yours" if loyal >= 40.0 else "pet_wary"))


## The card's choice (its buttons' signal, and the tests through the same function).
func card_choose(choice_id: String) -> void:
	var slot := _card_slot
	if choice_id == "leave" or choice_id == "":
		_there = {}
		_card.dismiss()
		return
	var line := ""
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
	elif choice_id in ["vows", "vows_treat"]:
		var r3 := hold_wedding(slot, choice_id == "vows_treat")
		_card.dismiss()
		if not bool(r3.get("ok", false)):
			_toast(word("not_yet"))
		return
	_present({"title": "", "text": line} if line != "" else {})


func _on_card_dismissed() -> void:
	_songs = false
	if not _hand.is_empty():
		hold_cards()          # Esc with cards on the table: he holds what he has
	if set_playing():
		finish_set(false)     # Esc during the set: the rest of the hour passes at once, the hat still goes round
	_there = {}
	if host != null and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


# ------------------------------------------------------------------ the dice table

func stake_of(slot: int) -> int:
	var stakes: Array = sec("table").get("stakes", [5, 10, 25])
	return int(_stake.get(slot, stakes[0]))


func cycle_stake(slot: int) -> int:
	var stakes: Array = sec("table").get("stakes", [5, 10, 25])
	var i := stakes.find(stake_of(slot))
	_stake[slot] = int(stakes[(i + 1) % stakes.size()])
	return int(_stake[slot])


## Today's play at the table: {"rounds", "wagered"} from the sim's ledger (round ids carry the day).
func table_today(slot: int) -> Dictionary:
	var d := day()
	var n := 0
	var w := 0
	for r_v: Variant in (state(slot).get("gambling_ledger", []) as Array):
		var r := r_v as Dictionary
		if int(r.get("round_id", 0)) / 1000 == d:
			n += 1
			w += int(r.get("wager_cp", 0))
	return {"rounds": n, "wagered": w}


func sleight_on(slot: int) -> bool:
	return bool(_sleight.get(slot, false))


func dice_allowed(slot: int, stake: int) -> Dictionary:
	var tb: Dictionary = sec("table")
	var shut := ValleyTavern.closed_until(self, slot)
	if shut >= 0:
		return {"ok": false, "why": word("table_closed") if shut - day() > 1 else word("table_closed_one")}
	var t := table_today(slot)
	if int(t["rounds"]) >= int(tb.get("rounds_per_day", 8)):
		return {"ok": false, "why": word("toast_no_rounds")}
	if int(t["wagered"]) + stake > int(tb.get("house_limit_cp", 100)):
		return {"ok": false, "why": word("toast_limit")}
	if coin(slot) < stake:
		return {"ok": false, "why": word("toast_poor")}
	return {"ok": true, "why": ""}


func play_dice(slot: int, call: String) -> Dictionary:
	var stake := stake_of(slot)
	var ok := dice_allowed(slot, stake)
	if not bool(ok["ok"]):
		_toast(String(ok["why"]))
		return {"ok": false, "error": "refused", "line": String(ok["why"])}
	var t := table_today(slot)
	var round_id := day() * 1000 + int(t["rounds"]) + 1
	var r := submit(slot, &"tavern_gamble", {"wager_cp": stake, "target_call": call, "round_id": round_id,
		"opponent_id": ValleyTavern.OPPONENT, "table_rules": _table_rules(ValleyTavern.try_sleight(self, slot, round_id))})
	last_result = r
	if not bool(r.get("ok", false)):
		return {"ok": false, "error": String(r.get("error", "")), "line": String(r.get("error", ""))}
	_mark_round(slot)
	var rnd: Dictionary = (r.get("result", {}) as Dictionary).get("round", {})
	var net := int(rnd.get("net_cp", 0))
	var line := "%s %s. " % [str(rnd.get("dice", [])), "against " + str(rnd.get("opp_dice", [])) if call == "duel" else ""]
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
	_toast(line)
	return {"ok": true, "round": rnd, "line": line}


## A round at a country town's table keeps the town: whoever is caught there is barred there, not everywhere.
func _mark_round(slot: int) -> void:
	var rounds: Array = _live_state(slot).get("gambling_ledger", [])
	if town_id() != 0 and not rounds.is_empty():
		(rounds[rounds.size() - 1] as Dictionary)["town"] = town_id()


func _table_rules(sleight: String) -> Dictionary:
	return {"max_wager_cp": int(sec("table").get("max_wager_cp", 25)), "house_cut_pm": ValleyTavern.house_cut_pm(self), "sleight": sleight}


## The cheat is seen: the table shuts to him, the room knows it. Returns the line.
func _caught(slot: int, lost: int) -> String:
	_sleight.erase(slot)
	ValleyTavern.on_caught(self, slot)
	_crowd_remark("caught", table_at())
	return word("toast_caught") % [lost, int((sec("table").get("sleight", {}) as Dictionary).get("closed_days", 4))]


# ------------------------------------------------------------------ one-and-twenty at the same table (ValleyTavern)

## Two cards each. A look at the next card is dared as the cards are dealt: seen, the hand ends there.
func deal_cards(slot: int) -> Dictionary:
	var stake := stake_of(slot)
	var ok := dice_allowed(slot, stake)
	if not bool(ok["ok"]) or not _hand.is_empty():
		return {"ok": false, "line": String(ok["why"])}
	var round_id := day() * 1000 + int(table_today(slot)["rounds"]) + 1
	_hand = {"slot": slot, "round_id": round_id, "stake": stake, "draws": 2, "sleight": ValleyTavern.try_sleight(self, slot, round_id)}
	return hold_cards() if String(_hand["sleight"]) == "caught" else {"ok": true, "line": ""}


## One more card; past twenty-one the hand is over.
func draw_card() -> Dictionary:
	if _hand.is_empty() or int(_hand["draws"]) >= FamilyHeirPetsSim.MAX_HAND:
		return {"ok": false, "line": ""}
	_hand["draws"] = int(_hand["draws"]) + 1
	var mine := _family().hand_of(int(_hand["slot"]), ValleyTavern.OPPONENT, int(_hand["round_id"]), "player", int(_hand["draws"]))
	return hold_cards() if FamilyHeirPetsSim.hand_total(mine) >= 21 else {"ok": true, "line": ""}


## The house draws, the hand is settled.
func hold_cards() -> Dictionary:
	if _hand.is_empty():
		return {"ok": false, "line": ""}
	var h := _hand
	_hand = {}
	var slot := int(h["slot"])
	var r := submit(slot, &"tavern_gamble", {"wager_cp": int(h["stake"]), "target_call": "cards", "round_id": int(h["round_id"]),
		"draws": int(h["draws"]), "opponent_id": ValleyTavern.OPPONENT, "table_rules": _table_rules(String(h["sleight"]))})
	last_result = r
	if not bool(r.get("ok", false)):
		return {"ok": false, "error": String(r.get("error", "")), "line": ""}
	_mark_round(slot)
	var rnd: Dictionary = (r.get("result", {}) as Dictionary).get("round", {})
	var net := int(rnd.get("net_cp", 0))
	var line := word("cards_over") % [ValleyTavern.cards_text(rnd["dice"]), int(rnd["total"])] if int(rnd["total"]) > 21 \
		else word("cards_end") % [ValleyTavern.cards_text(rnd["dice"]), int(rnd["total"]), ValleyTavern.cards_text(rnd["opp_dice"]), int(rnd["opp_total"])]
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
	_toast(line)
	return {"ok": true, "round": rnd, "line": line}


# ------------------------------------------------------------------ the performer's barrel

## Who would hear a performance now: residents out and about near the barrel, more in the evening (bounded).
func crowd_size(_slot_i: int) -> int:
	var sg: Dictionary = sec("stage")
	var n := int(sg.get("crowd_base", 2)) + folk(stage_at(), float(sg.get("crowd_m", 20.0))).size()
	var ev: Array = sg.get("evening", ["17:00", "23:30"])
	if AiData.in_window(minute_of_day(), AiData.parse_hm(String(ev[0])), AiData.parse_hm(String(ev[1]))):
		n += int(sg.get("evening_bonus", 4))
	return clampi(n, 1, int(sg.get("crowd_max", 30)))


## The valley's time in game minutes (ValleyLand's: the Chronicle's tick plus what the living clock still owes it).
func now_minutes() -> int:
	var s := _session()
	if s == null or s.chronicle == null or host == null:
		return 0
	return ValleyLand.of(host).now_minutes()


## The performing night `minute` falls in: a night runs from `stage.night_turns` (06:00) to the next, so a set at
## 23:30 and another at 00:30 are the same night.
func night_of(minute: int) -> int:
	var turns := AiData.parse_hm(String(sec("stage").get("night_turns", "06:00")))
	return floori(float(minute - turns) / 1440.0)


## Whether the barrel pays tonight: `stage.per_day` sets a night (any act), counted by the `night` each set carries
## (a set from an older save carries only its `day`, read as that night).
func perform_allowed(slot: int) -> Dictionary:
	var tonight := night_of(now_minutes())
	var n := 0
	for p_v: Variant in (state(slot).get("performances", []) as Array):
		var pd := p_v as Dictionary
		if int(pd.get("night", pd.get("day", -999999))) == tonight:
			n += 1
	return {"ok": n < int(sec("stage").get("per_day", 1)), "today": n}


## The most a night's set can earn: a few copper and more by skill and crowd, never more than `stage.tips_max_cp`
## (QA audit 1 item 4: one press paid 25 copper at once).
func tip_cap(slot: int, crowd: int) -> int:
	var sg: Dictionary = sec("stage")
	var cap := int(sg.get("tips_base_cp", 2)) + int(sg.get("tips_per_skill_cp", 2)) * skill_of(slot) \
		+ crowd / maxi(1, int(sg.get("listeners_per_cp", 4)))
	return clampi(cap, 1, int(sg.get("tips_max_cp", 14)))


func skill_of(slot: int) -> int:
	return clampi(1 + (state(slot).get("performances", []) as Array).size() / 2, 1, 5)


## A set on the barrel: it takes `stage.minutes` of the valley's time (the living clock, as ValleyLand's work does)
## and `stage.stamina` of the hero's, and pays once a night, bounded by tip_cap.
func perform(slot: int, act: String, played_min: int = 0, subject: String = "") -> Dictionary:
	if not bool(perform_allowed(slot)["ok"]):
		_toast(say("stage_done"))
		return {"ok": false, "error": "done_today", "line": say("stage_done")}
	var sg: Dictionary = sec("stage")
	var a := _actor(slot)
	var cost := float(sg.get("stamina", 15))
	if a != null and a.vitals != null:
		if a.vitals.stamina < cost or a.vitals.winded > 0.0:
			_toast(word("stage_tired"))
			return {"ok": false, "error": "tired", "line": word("stage_tired")}
		a.vitals.spend(cost)
	var crowd := crowd_size(slot)
	var cap := tip_cap(slot, crowd)
	var tonight := night_of(now_minutes())
	# What a ballad is about changes what it brings (ValleyTavern.subjects); one they heard last night brings little.
	var song := ValleyTavern.subject_of(self, slot, tonight, subject) if act == "ballad" and subject != "" else {}
	var old_hat := not song.is_empty() and ValleyTavern.stale(self, slot, tonight, subject)
	if not song.is_empty():
		cap = clampi(roundi(cap * float(song["factor"]) * (float(sg.get("stale_pay", 0.6)) if old_hat else 1.0)), 1, int(sg.get("tips_max_cp", 14)))
	var s := _session()
	if s != null and s.chronicle != null and host != null:
		ValleyLand.of(host).pass_time(int(sg.get("minutes", 60)) - played_min)   # the set is played out before the hat goes round
	var r := submit(slot, &"perform_act", {"act_kind": act, "venue_kind": "tavern", "skill_level": skill_of(slot), "crowd_size": crowd,
		"tip_cap_cp": cap})
	last_result = r
	if not bool(r.get("ok", false)):
		return {"ok": false, "error": String(r.get("error", "")), "line": ""}
	var perfs: Array = _live_state(slot).get("performances", [])
	if not perfs.is_empty():
		var rec := perfs[perfs.size() - 1] as Dictionary
		rec["day"] = day()          # the valley's day (the sim dates by its own counter)
		rec["night"] = tonight      # the night it was played (once a night, saved with the family's performances)
		if town_id() != 0:
			rec["town"] = town_id()     # the country town it was played in: a song is stale only where it was heard
		if not song.is_empty():
			rec["subject"] = subject
	var perf: Dictionary = (r.get("result", {}) as Dictionary).get("performance", {})
	var q := float(perf.get("quality", 1.0))
	var band := "perform_good" if q >= 1.1 else ("perform_fair" if q >= 0.85 else "perform_poor")
	_crowd_remark(band, stage_at())
	var tips := int(perf.get("tips_cp", 0))
	var line := word("toast_tips") % [tips, crowd]
	if not song.is_empty():
		var said := word("song_stale") if old_hat else ValleyTavern.answer_line(ValleyTavern.crowd_answers(self, slot, song))
		if said != "":
			line += " " + said
	_toast(line)
	if band == "perform_good":
		_goodwill(slot, stage_at())
		_notice(slot, "event.Performance", say("notice_perform") % String(state(slot).get("full_name", "")))
	return {"ok": true, "performance": perf, "crowd": crowd, "line": line, "band": band}


## Lane N (QA audit 2: "the barrel's hour passes in one click"): from the card a set plays out. Its hour passes in
## `stage.set_beats` steps `stage.beat_s` real seconds apart, each with a line of the set and the crowd on the card;
## then the hat goes round (perform, with the minutes already played). "Pass the hat now" or Esc plays the rest at
## once. Bounded: a few real seconds, one set a night, the card stays up (the player cannot walk off mid-set).
## {"ok": true} when the set began; else perform's refusal ({"ok": false, "line"}).
func start_set(slot: int, act: String, subject: String = "") -> Dictionary:
	if set_playing():
		return {"ok": false, "error": "playing", "line": ""}
	if not bool(perform_allowed(slot)["ok"]):
		_toast(say("stage_done"))
		return {"ok": false, "error": "done_today", "line": say("stage_done")}
	var a := _actor(slot)
	if a != null and a.vitals != null and (a.vitals.stamina < float(sec("stage").get("stamina", 15)) or a.vitals.winded > 0.0):
		_toast(word("stage_tired"))
		return {"ok": false, "error": "tired", "line": word("stage_tired")}
	_songs = false
	_set = {"slot": slot, "act": act, "subject": subject,
		"title": String(ValleyTavern.subject_of(self, slot, night_of(now_minutes()), subject).get("title", "")), "beat": 0, "t": 0.0, "played": 0, "crowd": crowd_size(slot), "lines": []}
	_set_beat()
	return {"ok": true}


func set_playing() -> bool:
	return not _set.is_empty()


## The lines of the set so far (tests and the card).
func set_lines() -> Array:
	return (_set.get("lines", []) as Array).duplicate()


func _set_minutes() -> int:
	return int(sec("stage").get("minutes", 60))


func _set_beats() -> int:
	return maxi(1, int(sec("stage").get("set_beats", 4)))


## One step of the set: its share of the hour passes and its line is said (the first names the crowd).
func _set_beat() -> void:
	var beats := _set_beats()
	var i := int(_set["beat"])
	var want := _set_minutes() * (i + 1) / beats
	var step := want - int(_set["played"])
	if step > 0 and host != null and _session() != null and _session().chronicle != null:
		ValleyLand.of(host).pass_time(step)
	_set["played"] = want
	var lines: Array = ((sec("stage").get("set_lines", {}) as Dictionary).get(String(_set["act"]), []) as Array)
	if not _there.is_empty():
		lines = (ValleyTownHouse.doc().get("set_lines", {}) as Dictionary).get(String(_set["act"]), lines)
	if i < lines.size():
		var text := String(lines[i])
		if text.contains("%d"):
			text = text % int(_set["crowd"])
		if i == 1 and String(_set.get("title", "")) != "":
			text = word("song_sung") % String(_set["title"])
		elif i == 2 and String(_set.get("title", "")) != "":
			text = String(((sec("stage").get("subjects", {}) as Dictionary).get(String(_set["subject"]), {}) as Dictionary).get("verse", text))
		(_set["lines"] as Array).append(text)
	_set["beat"] = i + 1
	_set["t"] = 0.0
	_present_set()


func _present_set() -> void:
	if _card == null or not is_instance_valid(_card) or _set.is_empty():
		return
	var ls: Array = _set["lines"]
	_card.present({"title": word("set_title"), "subtitle": say("stage_title"), "body": "\n".join(PackedStringArray(ls)),
		"facts": [{"k": ScreenWords.w("valley.family.crowd"), "v": str(int(_set["crowd"]))}, {"k": ScreenWords.w("valley.family.time"), "v": word("set_wait") % [int(_set["played"]), _set_minutes()]}],
		"notice": {}, "choices": [{"id": "set:skip", "text": word("set_skip"), "hint": word("set_skip_hint"), "enabled": true}],
		"show_hints": true, "realm_material": "forge_iron"})


func _tick_set(dt: float) -> void:
	if _set.is_empty():
		return
	_set["t"] = float(_set["t"]) + dt
	if float(_set["t"]) < float(sec("stage").get("beat_s", 1.5)):
		return
	if int(_set["beat"]) < _set_beats():
		_set_beat()
	else:
		finish_set()     # the last line has been on the card a beat: the hat goes round


## Ends the set: the rest of the hour passes, the hat goes round (perform), and the card shows what it brought.
func finish_set(show := true) -> Dictionary:
	if _set.is_empty():
		return {}
	var st := _set
	_set = {}
	var r := perform(int(st["slot"]), String(st["act"]), int(st["played"]), String(st.get("subject", "")))
	last_set = {"lines": st["lines"], "result": r}
	if show and _card != null and is_instance_valid(_card) and _card.is_open():
		_card_kind = "stage"
		_present({"title": "", "text": String(r.get("line", ""))})
	return r


func _goodwill(slot: int, at: Vector3) -> void:
	if not _there.is_empty():
		ValleyTownHouse.fame(host, slot, _there, 1)
		return
	var r := _residents()
	var s := _session()
	var pid := _player_person(slot)
	if r == null or s == null or s.deeds == null or pid == 0:
		return
	var store: Object = _store()
	for a: ValleyResidents.Agent in r.agents:
		if a.pos.distance_to(at) <= float(sec("stage").get("crowd_m", 20.0)) and (a.phase == ValleyResidents.PH_AT or a.phase == ValleyResidents.PH_WALK):
			var id := s.deeds.person_by_key(a.key)
			if id != 0:
				store.call(&"nudge_rel", id, pid, int(sec("stage").get("goodwill_pm", 15)), 5, 0)


# ------------------------------------------------------------------ the town answers

func _crowd_remark(kind: String, at: Vector3) -> void:
	var lines: Array = (doc().get("remarks", {}) as Dictionary).get(kind, [])
	if lines.is_empty():
		return
	var who := ScreenWords.w("valley.family.someone_in_the_crowd")
	var best := INF
	for a: Dictionary in folk(at, 25.0):
		var d := (a["pos"] as Vector3).distance_to(at)
		if d < best:
			best = d
			who = String(a["who"])
	var i := posmod(remarks.size() + day(), lines.size())
	var text := String(lines[i])
	remarks.append({"who": who, "text": text, "kind": kind})
	if remarks.size() > 32:
		remarks.pop_front()
	last_remark = "%s: \"%s\"" % [who, text]
	_toast(last_remark)


func _notice(slot: int, key: String, text: String) -> void:
	var s := _session()
	if s == null or s.notice_feed == null:
		return
	if not s.notice_feed.has_slot(slot):
		s.notice_feed.register_slot(slot)
	s.notice_feed.push_notice(slot, key, {"text": text, "settlement_id": town_id() if town_id() != 0 else s.active_settlement_id,
		"tick": int(s.chronicle.call(&"get_tick")) if s.chronicle != null else 0, "importance": 0.6, "player_caused": true})


func _toast(line: String) -> void:
	if line == "":
		return
	last_toast = line
	var h: Variant = host.get("hud") if host != null else null
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", line)


func _sync_prompt() -> void:
	var txt := prompt_for(_slot())
	last_prompt = txt
	var h: Variant = host.get("hud") if host != null else null
	if h == null or not is_instance_valid(h) or not (h as Object).has_method(&"show_prompt"):
		return
	if txt != "":
		(h as Object).call(&"show_prompt", txt)
		_prompt_owned = true
	elif _prompt_owned:
		_clear_prompt()


func _clear_prompt() -> void:
	if not _prompt_owned:
		return
	_prompt_owned = false
	var h: Variant = host.get("hud") if host != null else null
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"clear_prompt"):
		(h as Object).call(&"clear_prompt")

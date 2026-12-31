class_name TownDead
extends RefCounted
## Whoever of Belorgard has died by his hand (lane people, 29 December; STRUCK_PEOPLE_DESIGN, 4).
##
## From that moment nobody finds them at their post, in the street or in a talk: the day's plan knows them as fallen
## (`lives.fallen`, read by TownLives.plan). The body lies where they fell until the town's morning has taken it up; from there
## TownLives has it: burial, mourning, an heir for the post. A save made in between has the body in it.
## `lives.fallen`: {key: {name, pos: [x, y, z], yaw, day, searched}}.

const BODY := "fallen:"
const KIND := "town_dead"
const REACH_M := 2.4                 # to the middle of the body, which is a person long: from where he struck them down he can give a hand
const DRAW_M := 70.0
const LIES_ON := 1.0e9                # the encounter's own clock for a body: this one is not its to take away

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const E := preload("res://people/people_enums.gd")

var _tf: TownFighters = null
var bodies: Dictionary = {}           # key -> the fighter's record that lies there
var _look_t := 0.0


func _init(tf: TownFighters) -> void:
	_tf = tf


func _lives() -> Dictionary:
	var s := _tf._store()
	return s.get(&"lives") if s != null else {}


func fallen() -> Dictionary:
	return _lives().get("fallen", {})


# ------------------------------------------------------------------ who may not die yet

## What still needs `key` alive ("" for nothing), by its name in the journal. Reckoned from the journey at the blow, never
## stored; with two players it holds when either's matter needs them. There is no list of people: a quest that has an ending of
## its own for this death protects nobody (ENDS), and whatever else names somebody protects them until it is given one.
func needed_by(key: String) -> String:
	var lv := _tf.valley()
	if planted_unneeded or lv == null or lv.session == null or lv.session.quest_log == null:
		return ""
	var ts := lv.get_node_or_null(ThemeSites.NODE_NAME) as ThemeSites      # B5: who keeps a place of a theme's town has nobody to follow them there
	if ts != null and ts.keeps(key):
		return ts.kept_by(key)
	return needs(lv.session, key)


## Nobody who is not grown dies of his blade, whatever their size: it is asked of the age they have (a town's children are `youth`
## from fourteen and nearly as tall as the grown). The town's crowd, its hall and Marta's old room all ask here.
static func young(age: String) -> bool:
	return age in ["child", "youth"] and not planted_unneeded


static var planted_unneeded := false      # tests only (test_town_dead TD8)


static func needs(s: ValleySession, key: String) -> String:
	var line := OrientationLine.of(s)
	if key == EVENING_KEY and line != null and not line.is_gone(key):
		for slot: int in line.slot_ids():
			if line.is_active(slot) and bool(OrientationLine.step_def(line.current_step_id(slot)).get("evening", false)):
				var title := String(s.quest_log.get_entry(slot, OrientationLine.QUEST_PREFIX + line.current_step_id(slot)).get("title", ""))
				return title if title != "" else line.current_step_id(slot)
	var asked := WishPleas.needs(s, key)      # he gave his word between two of the town: both of them, whichever the journal names
	if asked != "":
		return asked
	var name := s.deeds.store.first_name(s.deeds.person_by_key(key)) as String
	for slot: int in s.quest_log.slot_ids():
		for e: Dictionary in s.quest_log.get_entries(slot, "active"):
			if name != "" and not has_ending(String(e["quest_id"])) and _names(e, name):
				return String(e["title"])
	return ""


## Everybody of the town whom something needs: their name -> its title.
static func all_needed(s: ValleySession) -> Dictionary:
	var out := {}
	var st: Object = s.deeds.store
	for id: int in (st.get(&"extra") as Dictionary):
		var key := String(((st.get(&"extra") as Dictionary)[id] as Dictionary).get("key", ""))
		var what := needs(s, key) if key != "" else ""
		if what != "":
			out[String(st.call(&"display_name", id))] = what
	return out


## The steps of the first evening (`evening` in orientation.json) want the one who keeps the house; the yard, the road, the stable and the barrow go on or are
## closed with words when their giver is dead (OrientationLine.giver_gone), and so do the townspeople's errands (ValleyErrands).
const EVENING_KEY := "marta_quillfeather"


static func has_ending(quest_id: String) -> bool:
	return quest_id.begins_with(OrientationLine.QUEST_PREFIX) or ValleyErrands.is_errand_quest(quest_id)


## Is somebody called `name` spoken of in this entry? As a word of its own, not a part of another.
static func _names(e: Dictionary, name: String) -> bool:
	var re := RegEx.create_from_string("\\b%s\\b" % name)
	return ["giver_name", "objective", "title"].any(func(k: String) -> bool: return re.search(String(e.get(k, ""))) != null)


## He lifts his blade over one who may not die: said once, and it will not come down.
func stays(a: ValleyResidents.Agent, what: String) -> void:
	if not _told.has(a.key):
		_told[a.key] = true
		_tf.valley().hud.show_toast(why_not(a.speaker, what))


## Why they live: `what` still needs them, or ("") they are young.
static func why_not(name: String, what: String) -> String:
	return ScreenWords.w("valley.town_fighters.cannot", {"name": name, "quest": what}) if what != "" else ScreenWords.w("valley.town_fighters.cannot_young", {"name": name})


var _told := {}


## `r`, a row of TownFighters: they have died of this blow.
func died(r: Dictionary) -> void:
	var a: ValleyResidents.Agent = r["a"]
	var f: Dictionary = r["f"]
	var lv := _tf.valley()
	var at: Vector3 = f["pos"]
	var st := _lives()
	if not st.has("fallen"):
		st["fallen"] = {}
	var dp := lv._deeds_presenter()
	var rec: Dictionary = dp.killed_townsman(a.key) if dp != null else {}
	(st["fallen"] as Dictionary)[a.key] = {"name": a.speaker, "pos": [at.x, at.y, at.z], "yaw": float(f["yaw"]), "day": ValleyLivesLife.today(lv), "searched": false}
	f["corpse_t"] = LIES_ON
	bodies[a.key] = f
	_tf.rows.erase(a.eid)
	_tf._alarm(rec, a, true)
	_home(a)


## The figure is out of the town's day at once: behind a door, till the post has somebody new.
func _home(a: ValleyResidents.Agent) -> void:
	var res := _tf._res()
	res.places.release_seat(a.key)
	a.seated = false
	a.seat_id = ""
	a.phase = ValleyResidents.PH_INDOORS
	a.final_phase = ValleyResidents.PH_INDOORS
	if a.rig != null and is_instance_valid(a.rig):
		a.rig.visible = false
	res.back_to_day(a)


func tick(dt: float) -> void:
	_look_t -= dt
	if _look_t > 0.0:
		return
	_look_t = 0.5
	var lv := _tf.valley()
	var there := fallen()
	for key: String in bodies.keys():
		var f: Dictionary = bodies[key]
		if not is_instance_valid(f.get("actor")):
			bodies.erase(key)
		elif not there.has(key) and _tf._unseen(f["pos"]):       # the morning has taken it up, and not before his eyes
			_tf._enc().remove_battle_fighter(String(f["id"]))
			bodies.erase(key)
	for key: String in there:
		_in_the_book(key)
		if bodies.has(key):
			continue
		var d: Dictionary = there[key]
		var at := Vector3(float(d["pos"][0]), float(d["pos"][1]), float(d["pos"][2]))
		if at.distance_to(lv.player_actor.global_position) <= DRAW_M:
			_lay(key, d, at)
			return                       # one in a look


## One who died unentered, in a save of 30 December or before: a person of the town now, and dead, so that the morning takes them up.
func _in_the_book(key: String) -> void:
	var s := _tf._store()
	var a := _tf._res().agent(key)
	if a == null or int(s.call(&"person_by_key", StringName(key))) != 0 or TownFighters.planted_unentered:
		return
	var id := ValleyTalk.of(_tf.valley()).enter(a)
	if id == 0:
		return
	var p: Dictionary = (s.get(&"persons") as Dictionary)[id]
	p.flags = int(p.flags) & ~E.P_ALIVE
	p.death_tick = int((fallen()[key] as Dictionary)["day"]) * TownLives.DAY
	s.call(&"_touch", "persons", id)


## A body out of a save: the same person, lying as they lay.
func _lay(key: String, d: Dictionary, at: Vector3) -> void:
	var res := _tf._res()
	var a := res.agent(key)
	if a == null:
		return
	if a.phase != ValleyResidents.PH_INDOORS:
		_home(a)
	var f := _tf._enc().spawn_battle_fighter({"id": BODY + key, "brain_id": "townsman", "kind": ValleyCombatEncounters.TOWNSMAN, "display_name": String(d["name"]),
		"faction": "belorgard", "pos": at, "look": res.look_again(a), "archetype": "unarmed", "hostile": false, "at_ease": true, "hp": 1.0,
		"move_speed": 0.0, "armor_type": "cloth", "person_key": key})
	if f.is_empty():
		return
	var actor := f["actor"] as EncounterActor
	f["yaw"] = float(d["yaw"])
	actor.place(at, float(d["yaw"]))
	actor.fall(Vector3.ZERO)
	for _i in 180:                       # the fall itself was seen when it happened
		actor.anim.evaluate(1.0 / 60.0)
	f["alive"] = false
	f["state"] = "defeated"
	f["hp"] = 0.0
	f["corpse_t"] = LIES_ON
	var col := f.get("collider") as StaticBody3D
	if col != null and is_instance_valid(col):
		col.collision_layer = 0
	bodies[key] = f


# ------------------------------------------------------------------ what the key does by one who lies there

func candidates(pos: Vector3) -> Array:
	var out: Array = []
	for key: String in bodies:
		if fallen().has(key):
			_offer(out, "body:" + key, middle(bodies[key]), pos)
	for e: int in _tf.rows:
		var f: Dictionary = _tf.rows[e]["f"]
		if String(f["state"]) == "floored":
			_offer(out, "help:" + (_tf.rows[e]["a"] as ValleyResidents.Agent).key, middle(f), pos)
	return out


## The middle of one who lies there: their feet stood a pace away from it, and he looks at the body.
static func middle(f: Dictionary) -> Vector3:
	var at: Vector3 = f["pos"]
	if is_instance_valid(f.get("actor")) and f["actor"] is RigActor:
		for hb: Hurtbox in (f["actor"] as RigActor)._hurt_areas():
			if hb.zone == &"torso":
				var c := hb.centre()
				return Vector3(c.x, at.y, c.z)
	return at


func _offer(out: Array, ref: String, at: Vector3, pos: Vector3) -> void:
	if Vector2(at.x - pos.x, at.z - pos.z).length() <= REACH_M + 0.4 and absf(at.y - pos.y) < 1.5:
		out.append({"id": KIND + ":" + ref, "kind": KIND, "ref": ref, "pos": Vector3(at.x, pos.y, at.z), "reach": REACH_M, "fixed": true})      # who lies there stays put: a box or a post beside them does not take the key


func prompt_for(t: Dictionary) -> String:
	var ref := String(t["ref"])
	var key := ref.get_slice(":", 1)
	if ref.begins_with("help:"):
		var r := _tf.row_of(key)
		return "[@interact] " + ScreenWords.w("valley.town_fighters.help_up", {"name": (r["a"] as ValleyResidents.Agent).speaker}) if not r.is_empty() else ""
	var d: Dictionary = fallen().get(key, {})
	if d.is_empty():
		return ""
	if bool(d["searched"]):
		return ScreenWords.w("valley.town_fighters.lies_here", {"name": String(d["name"])})
	return "[@interact] " + ScreenWords.w("valley.town_fighters.search", {"name": String(d["name"])})


func use(t: Dictionary) -> bool:
	var ref := String(t["ref"])
	var key := ref.get_slice(":", 1)
	if ref.begins_with("help:"):
		var r := _tf.row_of(key)
		if r.is_empty():
			return false
		r["f"]["state_t"] = maxf(float(r["f"]["state_t"]), TownFighters.DOWN_S)      # a hand, and they are up now
		return true
	return search(key)


## What is on them is their purse, and taking it is a theft like any other: whoever sees it has seen it.
func search(key: String) -> bool:
	var d: Dictionary = fallen().get(key, {})
	if d.is_empty() or bool(d["searched"]):
		return false
	d["searched"] = true
	var lv := _tf.valley()
	var s := _tf._store()
	var pid := int(s.call(&"person_by_key", StringName(key)))
	var coin := int(s.get(&"persons")[pid].wealth) / E.FX_ONE if pid != 0 else 0
	var dp := lv._deeds_presenter()
	if coin > 0 and dp != null:
		dp.robbed_the_dead(key, coin)
		lv.hud.show_toast(ScreenWords.w("valley.town_fighters.took", {"money": VoiceWords.money(coin), "name": String(d["name"])}))
	else:
		lv.hud.show_toast(ScreenWords.w("valley.town_fighters.nothing", {"name": String(d["name"])}))
	return true

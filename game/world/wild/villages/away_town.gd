class_name AwayTown
extends RefCounted
## Cloud Y (docs/cloud/y/VILLAGES.md): which town the player stands in while the wide country is off, and who lives
## there. With the country off every town of the roster is walked on the same valley ground, so whatever places a named
## person of the journey's home town asks here first: `is_away` is true in every town but the home one. With the country
## on (ValleyMap.plan_hamlets) the towns are places of one world, nobody is moved and `is_away` is always false.
##
## The posts of the ground (the stalls, the forge, the watch, the well) are kept in each town by its own people:
## `recast` gives the resident table that town's keys and names, the names from the town's culture (the settlements'
## own name rules, SettlementPeople._name) on RealmRng, keyed by the world seed, the settlement and the post.
## Pure and static: no state, no player singletons.

const PREFIX := "t"
const QUIRKS := ["whistles", "hums_while_working", "curious", "whittles", "counts_everything", "fears_dark"]
const PLACE_KEY := "away_town_%d"

## The planted fault (tests): true puts the old rule back, every town is Belorgard under another name.
static var planted_off := false


## The ValleySession of a LivingValley, or `x` itself when it is a session.
static func session_of(x: Object) -> Object:
	var zzt := Time.get_ticks_usec()
	if x == null or not is_instance_valid(x):
		return null
	zzt = LoadTrace.zz(zzt, "away_town.gd session_of:25")
	if x.get(&"valley_map") != null:
		return x
	zzt = LoadTrace.zz(zzt, "away_town.gd session_of:27")
	var s: Variant = x.get(&"session")
	zzt = LoadTrace.zz(zzt, "away_town.gd session_of:28")
	return s as Object if s is Object and is_instance_valid(s) else null


static func sid_of(x: Object) -> int:
	var zzt := Time.get_ticks_usec()
	var s := session_of(x)
	zzt = LoadTrace.zz(zzt, "away_town.gd sid_of:33")
	return int(s.get(&"active_settlement_id")) if s != null and s.get(&"active_settlement_id") != null else 0


## The settlement the journey began in (the roster's first place), 0 when there is no roster.
static func home_of(x: Object) -> int:
	var zzt := Time.get_ticks_usec()
	var s := session_of(x)
	zzt = LoadTrace.zz(zzt, "away_town.gd home_of:39")
	var vm: ValleyMap = s.get(&"valley_map") as ValleyMap if s != null else null
	zzt = LoadTrace.zz(zzt, "away_town.gd home_of:40")
	return vm.hub_settlement_id() if vm != null and not vm.hamlets.is_empty() else sid_of(x)


## True in a town that is not the journey's home, with the wide country off.
static func is_away(x: Object) -> bool:
	var zzt := Time.get_ticks_usec()
	var s := session_of(x)
	zzt = LoadTrace.zz(zzt, "away_town.gd is_away:46")
	var vm: ValleyMap = s.get(&"valley_map") as ValleyMap if s != null else null
	zzt = LoadTrace.zz(zzt, "away_town.gd is_away:47")
	if planted_off or vm == null or vm.hamlets.is_empty() or not vm.plan_hamlets.is_empty():
		return false
	zzt = LoadTrace.zz(zzt, "away_town.gd is_away:49")
	var sid := sid_of(s)
	zzt = LoadTrace.zz(zzt, "away_town.gd is_away:50")
	return sid != 0 and sid != vm.hub_settlement_id()


## The roster key of the town stood in ("east_forest", ...), "" at home.
static func town_key(x: Object) -> String:
	var zzt := Time.get_ticks_usec()
	if not is_away(x):
		return ""
	zzt = LoadTrace.zz(zzt, "away_town.gd town_key:57")
	var s := session_of(x)
	zzt = LoadTrace.zz(zzt, "away_town.gd town_key:58")
	return String((s.get(&"valley_map") as ValleyMap).hamlet_by_settlement(sid_of(s)).get("key", ""))


# ------------------------------------------------------------------ the people of the town

static func _prefix(sid: int) -> String:
	var zzt := Time.get_ticks_usec()
	return "%s%d_" % [PREFIX, sid & 0xFFFFFF]


## A resident's key in town `sid` for the post `key` ("orin_forge" keeps the forge at home; "t2_orin_forge" there).
static func key_in(sid: int, key: String) -> String:
	var zzt := Time.get_ticks_usec()
	return _prefix(sid) + key


## The post a resident key belongs to: the key without its town.
static func post_of(key: String) -> String:
	var zzt := Time.get_ticks_usec()
	var i := key.find("_")
	zzt = LoadTrace.zz(zzt, "away_town.gd post_of:75")
	if i > 1 and key.begins_with(PREFIX) and key.substr(1, i - 1).is_valid_int():
		return key.substr(i + 1)
	zzt = LoadTrace.zz(zzt, "away_town.gd post_of:77")
	return key


## {name, first} of whoever holds `post` in town `sid`; the same on every run of this world. `sex` "m" or "f".
static func holder(seed: int, sid: int, culture: String, post: String, sex: String, attempt := 0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ent := AiData.key_id("%d:%s:%d" % [sid, post, attempt])
	zzt = LoadTrace.zz(zzt, "away_town.gd holder:83")
	var first := SettlementPeople._name(culture, "given_f" if sex == "f" else "given_m", seed, ent)
	zzt = LoadTrace.zz(zzt, "away_town.gd holder:84")
	var family := SettlementPeople._name(culture, "family_f" if sex == "f" and _has_rule(culture, "family_f") else "family", seed, ent)
	zzt = LoadTrace.zz(zzt, "away_town.gd holder:85")
	first = first.replace("~", "")                      # the name rules' mark for a word kept in small letters
	zzt = LoadTrace.zz(zzt, "away_town.gd holder:86")
	return {"name": "%s %s" % [first, family.replace("~", "")], "first": first}


static func _has_rule(culture: String, rule: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return (HamletPeople._rules(culture).get("rules", {}) as Dictionary).has(rule)


## Gives the resident table's people the keys and names of the town stood in. Nothing at home. The table keeps each
## one's post (row_key): the day, the stalls and the watch run as they do at home, by other people.
static func recast(table: ResidentScheduleTable, x: Object) -> int:
	var zzt := Time.get_ticks_usec()
	if table == null or not is_away(x):
		return 0
	zzt = LoadTrace.zz(zzt, "away_town.gd recast:98")
	var s := session_of(x)
	zzt = LoadTrace.zz(zzt, "away_town.gd recast:99")
	var sid := sid_of(s)
	zzt = LoadTrace.zz(zzt, "away_town.gd recast:100")
	var culture := String(s.call(&"settlement_culture", sid))
	zzt = LoadTrace.zz(zzt, "away_town.gd recast:101")
	var seed := int(s.get(&"world_seed"))
	zzt = LoadTrace.zz(zzt, "away_town.gd recast:102")
	var used := {}
	zzt = LoadTrace.zz(zzt, "away_town.gd recast:103")
	for p: Dictionary in table.people:
		used[String(p["name"]).get_slice(" ", 0)] = true      # nobody there shares a given name with the home town's people
		used[String(p["speaker"]).get_slice(" ", 0)] = true
	zzt = LoadTrace.zz(zzt, "away_town.gd recast:106")
	var n := 0
	zzt = LoadTrace.zz(zzt, "away_town.gd recast:107")
	for p: Dictionary in table.people:
		var post := String(p["key"])
		var h := {}
		for attempt in 12:
			h = holder(seed, sid, culture, post, String((p.get("look", {}) as Dictionary).get("sex", "m")), attempt)
			if not used.has(String(h["first"])):
				break
		used[String(h["first"])] = true
		p["key"] = key_in(sid, post)
		p["name"] = String(h["name"])
		p["speaker"] = String(h["name"])
		n += 1
	zzt = LoadTrace.zz(zzt, "away_town.gd recast:119")
	return n


## The people store speaks of one town by name ("How are things in ...", "of ..."): the one stood in. The roster's names
## are told apart already, and the home town's own name comes back with him.
static func name_town(x: Object) -> void:
	var zzt := Time.get_ticks_usec()
	var s := session_of(x)
	zzt = LoadTrace.zz(zzt, "away_town.gd name_town:126")
	var vm: ValleyMap = s.get(&"valley_map") as ValleyMap if s != null else null
	zzt = LoadTrace.zz(zzt, "away_town.gd name_town:127")
	var d: ValleyDeeds = s.get(&"deeds") as ValleyDeeds if s != null else null
	zzt = LoadTrace.zz(zzt, "away_town.gd name_town:128")
	if vm == null or d == null or d.store == null or not vm.plan_hamlets.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "away_town.gd name_town:130")
	var info: Dictionary = d.store.get(&"settlement_info")
	zzt = LoadTrace.zz(zzt, "away_town.gd name_town:131")
	var want := String(s.call(&"settlement_name", sid_of(s) if is_away(s) else home_of(s)))
	zzt = LoadTrace.zz(zzt, "away_town.gd name_town:132")
	if String(info.get("name", want)) != want:
		info["name"] = want


## The recast residents as Persons of the people store (so a stall has its keeper, a theft its victim and its
## witnesses, a talk its person), each added once. They live in their own town's place, not in the home town's inn.
static func ensure_people(x: Object, table: ResidentScheduleTable) -> int:
	var zzt := Time.get_ticks_usec()
	var s := session_of(x)
	zzt = LoadTrace.zz(zzt, "away_town.gd ensure_people:140")
	var d: ValleyDeeds = s.get(&"deeds") as ValleyDeeds if s != null else null
	zzt = LoadTrace.zz(zzt, "away_town.gd ensure_people:141")
	if d == null or table == null or not is_away(x):
		return 0
	zzt = LoadTrace.zz(zzt, "away_town.gd ensure_people:143")
	var st: Object = d.ensure()
	zzt = LoadTrace.zz(zzt, "away_town.gd ensure_people:144")
	if st == null:
		return 0
	zzt = LoadTrace.zz(zzt, "away_town.gd ensure_people:146")
	var sid := sid_of(s)
	zzt = LoadTrace.zz(zzt, "away_town.gd ensure_people:147")
	var seed := int(s.get(&"world_seed"))
	zzt = LoadTrace.zz(zzt, "away_town.gd ensure_people:148")
	var place := 0
	zzt = LoadTrace.zz(zzt, "away_town.gd ensure_people:149")
	var added := 0
	zzt = LoadTrace.zz(zzt, "away_town.gd ensure_people:150")
	for p: Dictionary in table.people:
		var key := String(p["key"])
		if post_of(key) == key or int(st.call(&"person_by_key", StringName(key))) != 0:
			continue
		if place == 0:
			var pk := StringName(PLACE_KEY % (sid & 0xFFFFFF))
			place = int(st.call(&"place_by_key", pk))
			if place == 0:
				place = int(st.call(&"add_place", ValleyPeople.E.T_SITE, &"site", String(s.call(&"settlement_name", sid)), int(st.get(&"settlement_id")), pk))
		var eid := AiData.key_id(key)
		var traits: Array = []
		for i in 8:
			traits.append(RealmRng.draw_int_range(seed, eid, RealmRng.STREAM_GEN_TRAITS, i, 0, -40, 60))
		var lk: Dictionary = p.get("look", {})
		var same: Dictionary = (st.get(&"extra") as Dictionary).get(int(st.call(&"person_by_key", StringName(post_of(key)))), {})
		var trade := String(same.get("job", p["role"]))          # the trade as the home town's holder of the post calls it
		var quirk: String = QUIRKS[RealmRng.draw_int_range(seed, eid, RealmRng.STREAM_GEN_QUIRKS, 0, 0, 0, QUIRKS.size() - 1)]
		st.call(&"add_person", {"key": key, "name": String(p["name"]), "first": String(p["name"]).get_slice(" ", 0),
			"role": String((ValleyVillages.doc().get("person_roles", {}) as Dictionary).get(String(p["role"]), "role.laborer")), "traits": traits, "quirks": [quirk],
			"age_band": String(lk.get("age_band", "adult")), "sex": String(lk.get("sex", "m")),
			"wealth": 60 if String(lk.get("wealth", "")) == "wealthy" else 20, "job": trade, "home": place, "location": place})
		added += 1
	zzt = LoadTrace.zz(zzt, "away_town.gd ensure_people:172")
	if added > 0:
		st.call(&"advance_ticks", 0)
	zzt = LoadTrace.zz(zzt, "away_town.gd ensure_people:174")
	return added

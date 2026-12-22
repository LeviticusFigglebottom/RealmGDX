class_name TownMarks
extends RefCounted
## What has happened to a town that can be seen: which house burned, on what day, how badly, and how far its people are
## with raising it again (docs/prod/town_marks/README.md). One saved record that the drawn house, its lamps, its
## household and the town's talk all read, so words and picture cannot disagree.
##
## The Chronicle is the truth: it burns dwellings by its own fires, takes a burnt dwelling from a player's deed
## (burn_building), and rebuilds them from the town's timber and fuel when the town has them. The walked town has fewer
## houses than the Chronicle counts, so this record says which walked house stands for which burnt dwelling and keeps to
## it; and it gives the eye the time the ledger does not take: a house burns, stands burnt at least BURNT_DAYS, gets its
## scaffold only once the Chronicle has paid for it, and stands again SCAFFOLD_DAYS later.
##
## house states: "burning" -> "burnt" (or "scorched", mended in SCORCHED_DAYS) -> "scaffold" -> (no mark)
## town states (`set_town`): any id with a day and data, for what the whole town shows (a siege, a fair, a mourning).
## A GameSession subsystem (ECON, "town_marks"), the same for every player: section 255 only. No RNG stream is drawn.

signal changed(town: int, house: String, state: StringName)     # state "" : it stands whole again
signal town_changed(town: int, kind: StringName, on: bool)

const SUB_NAME := "town_marks"
const SCHEMA_VERSION := 1
const TICKS_PER_DAY := 1440
const STATES: Array[String] = ["burning", "burnt", "scorched", "scaffold"]
const BURNT_DAYS := 5
const SCAFFOLD_DAYS := 5
const SCORCHED_DAYS := 8
const SMOKE_DAYS := 1
const BURNT_FROM := 33                 # percent of the house lost: from here it is a ruin, under it only scorched (a
                                       # cottage burnt right out loses 47: its stone and its floors do not burn)
const DWELLINGS: Array[String] = ["cottage", "farmstead"]
const MAX_HOUSES := 64                 # marks kept a town

var towns: Dictionary = {}             # town id -> {houses: {house: {state, day, how, by, bld, paid, step}}, town: {kind: {day, data}}}
var roll: Dictionary = {}              # town id -> Array[String]: the houses a walked town has (not saved: the plan says it)
var session: Object = null


static func register(p_session: Object) -> TownMarks:
	var gs: GameSession = p_session.get(&"game_session") as GameSession if p_session != null else null
	if gs == null:
		return null
	var cur: Object = gs.get_subsystem(SUB_NAME)
	var m: TownMarks = cur as TownMarks if cur is TownMarks else TownMarks.new()
	m.session = p_session
	if cur != m:
		gs.register_subsystem(SUB_NAME, m)
	return m


static func of(p_session: Object) -> TownMarks:
	var gs: GameSession = p_session.get(&"game_session") as GameSession if is_instance_valid(p_session) else null
	var cur: Object = gs.get_subsystem(SUB_NAME) if is_instance_valid(gs) else null
	return cur as TownMarks if cur is TownMarks else null


# ------------------------------------------------------------------ what others ask

func house(town: int, id: String) -> Dictionary:
	return ((towns.get(town, {}) as Dictionary).get("houses", {}) as Dictionary).get(id, {})


## How the house is to be drawn: "" whole, "scorched", "burnt" or "scaffold". A house still burning is its live fire's to
## draw; far off, or without one, it is drawn burnt.
func variant_of(town: int, id: String) -> StringName:
	var h := house(town, id)
	if h.is_empty():
		return &""
	var s := String(h.state)
	if s == "burning":
		var live := int(h.get("live", -1))                  # its live fire is over before the town's: as that left it
		return &"scorched" if live >= 0 and live < BURNT_FROM else &"burnt"
	return StringName(s)


## Nobody sleeps there and no lamp is lit (a scorched house is lived in).
func empty_house(town: int, id: String) -> bool:
	return String(house(town, id).get("state", "")) in ["burning", "burnt", "scaffold"]


## Smoke still stands over it: while it burns and for a day after.
func smokes(town: int, id: String, tick: int) -> bool:
	var h := house(town, id)
	return not h.is_empty() and (String(h.state) == "burning" or (String(h.state) == "burnt" and tick < (int(h.day) + SMOKE_DAYS + 1) * TICKS_PER_DAY))


## The house on fire now, "" when none is: where people run to.
func burning_house(town: int) -> String:
	for id: String in _ids(town):
		if String(house(town, id).state) == "burning":
			return id
	return ""


## For the town's talk: [{house, state, days (since the fire), by}], newest fire first.
func told(town: int, tick: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: String in _ids(town):
		var h := house(town, id)
		out.append({"house": id, "state": String(h.state), "days": maxi(0, tick / TICKS_PER_DAY - int(h.day)), "by": String(h.by)})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.days) < int(b.days) if int(a.days) != int(b.days) else String(a.house) < String(b.house))
	return out


## Something the whole town shows (a siege, item 26 of cloud Z's inbox): `kind` is on from `day` with its own `data`
## (JSON values only), until `on` is false.
func set_town(town: int, kind: StringName, on: bool, day := 0, data := {}) -> void:
	var t: Dictionary = _town(town).town
	if on == t.has(String(kind)) and (not on or (t[String(kind)] as Dictionary).get("data", {}) == data):
		return
	if on:
		t[String(kind)] = {"day": day, "data": data.duplicate(true)}
	else:
		t.erase(String(kind))
	town_changed.emit(town, kind, on)


func town_state(town: int, kind: StringName) -> Dictionary:
	return ((towns.get(town, {}) as Dictionary).get("town", {}) as Dictionary).get(String(kind), {})


# ------------------------------------------------------------------ what happens

## The houses of a walked town, from its plan (any order).
func set_roll(town: int, ids: Array) -> void:
	var a: Array[String] = []
	for i: Variant in ids:
		a.append(String(i))
	a.sort()
	roll[town] = a


## House `id` is on fire (a spell, a torch). Told again as it goes on: `how` is the percent of it lost so far.
func set_burning(town: int, id: String, how: int, by: String, tick: int) -> void:
	var h := house(town, id)
	if h.is_empty() or String(h.state) in ["scorched", "scaffold"]:
		_put(town, id, {"state": "burning", "day": tick / TICKS_PER_DAY, "how": clampi(how, 0, 100), "by": by, "bld": 0, "paid": -1, "step": tick / TICKS_PER_DAY})
	elif String(h.state) == "burning":
		h["how"] = maxi(int(h.how), clampi(how, 0, 100))


## The town's own fire, burning for real in house `id` before the player's eyes, is out there: `how` percent of the house
## is lost. Whoever fought it (the bucket chain, the player) saved the house if that is little: it will be scorched, not
## a ruin, whatever the ledger loses that night, and no other house falls down in its stead.
func live_fire_out(town: int, id: String, how: int) -> void:
	var h := house(town, id)
	if not h.is_empty() and String(h.state) == "burning":
		h["live"] = maxi(int(h.get("live", -1)), clampi(how, 0, 100))      # (told again as its site is dropped: it is no less lost)


## The fire in `id` is out. A ruin is told to the Chronicle as the deed of player `slot` (-1: nobody's, and then nobody pays), on a
## standing dwelling of its own, so that the town grieves, remembers who, and pays for the rebuilding out of its real stock.
func burnt_out(town: int, id: String, tick: int, slot := -1) -> StringName:
	var h := house(town, id)
	if h.is_empty() or String(h.state) != "burning":
		return &""
	var ruin := int(h.how) >= BURNT_FROM
	h["state"] = "burnt" if ruin else "scorched"
	h["day"] = tick / TICKS_PER_DAY
	h["step"] = h.day
	if ruin and int(h.bld) == 0:
		h["bld"] = _tell_chronicle(town, id, slot)
	changed.emit(town, id, StringName(String(h.state)))
	return StringName(String(h.state))


## Brings the record up to the Chronicle's day: its own fires, its ruins, what it has rebuilt. Cheap when nothing burns.
## Returns the houses whose look changed.
func sync(town: int, tick: int) -> Array[String]:
	var out: Array[String] = []
	var ch: Object = session.get(&"chronicle") as Object if session != null else null
	var d: Dictionary = ch.call(&"get_site_descriptor", town) if ch != null and ch.has_method(&"get_site_descriptor") else {}
	var day := tick / TICKS_PER_DAY
	var ids: Array = roll.get(town, [])
	if not d.is_empty() and not ids.is_empty():
		var ruined := {}                   # building id -> its row
		var dwellings := 0
		for b_v: Variant in d.get("buildings", []):
			var b: Dictionary = b_v
			if not DWELLINGS.has(String(b.get("type", ""))):
				continue
			dwellings += 1
			if (b.get("flags", []) as Array).has(&"ruined") and int(b.get("burn", 0)) > 0:
				ruined[int(b.id)] = b
		# a fire of the town's own: one house burns before everybody's eyes
		if int(d.get("fire_active", 0)) != 0:
			if burning_house(town) == "":
				var at := _free_house(town, ids, int(d.get("plan_seed", 0)) + day)
				if at != "":
					_put(town, at, {"state": "burning", "day": day, "how": 0, "by": "town", "bld": 0, "paid": -1, "step": day})
					out.append(at)
		else:
			var on_fire := burning_house(town)
			if on_fire != "" and String(house(town, on_fire).by) == "town":     # the town's fire is out: a ruin, or only soot
				var h := house(town, on_fire)
				var bld := _unclaimed(town, ruined)
				if bld != 0 and int(h.get("live", 100)) < BURNT_FROM:
					_town(town)["spared"] = int(_town(town).get("spared", 0)) + 1
					bld = 0
				h["bld"] = bld
				h["how"] = 100 if bld != 0 else 20
				h["state"] = "burnt" if bld != 0 else "scorched"
				h["day"] = day
				h["step"] = day
				changed.emit(town, on_fire, StringName(String(h.state)))
				out.append(on_fire)
		# its other ruins: as large a share of the walked houses as of the Chronicle's
		if ruined.is_empty():
			_town(town).erase("spared")
		var share := clampi(ceili(float(ruined.size()) * ids.size() / maxf(1.0, dwellings)) - int(_town(town).get("spared", 0)), 0, ids.size())
		var shown := 0
		for id: String in _ids(town):
			shown += int(int(house(town, id).bld) != 0 and ruined.has(int(house(town, id).bld)))
		var rows: Array = ruined.values()
		rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.slot) < int(b.slot))
		for b: Dictionary in rows:
			if shown >= share:
				break
			if _claimed(town, int(b.id)):
				continue
			var at := _free_house(town, ids, int(b.slot))
			if at == "":
				break
			var burnt_day := _burnt_day(b, day)
			_put(town, at, {"state": "burnt", "day": burnt_day, "how": 100, "by": "town", "bld": int(b.id), "paid": -1, "step": burnt_day})
			out.append(at)
			shown += 1
		for id: String in _ids(town):         # the Chronicle has rebuilt or cleared it: it is paid for
			var h := house(town, id)
			if String(h.state) != "burnt" or int(h.paid) >= 0 or int(h.bld) == 0:
				continue
			if ruined.has(int(h.bld)):
				h["seen"] = true                  # (a deed is applied a moment later: only a ruin that was one can be rebuilt)
			elif bool(h.get("seen", false)):
				h["paid"] = day
	for id: String in _ids(town):
		var h := house(town, id)
		var next := ""
		match String(h.state):
			"burnt":
				if int(h.paid) >= 0 and day >= maxi(int(h.paid), int(h.day) + BURNT_DAYS):
					next = "scaffold"
			"scaffold":
				if day >= int(h.step) + SCAFFOLD_DAYS:
					next = "whole"
			"scorched":
				if day >= int(h.step) + SCORCHED_DAYS:
					next = "whole"
		if next == "":
			continue
		if not out.has(id):
			out.append(id)
		if next == "whole":
			(_town(town).houses as Dictionary).erase(id)
			changed.emit(town, id, &"")
		else:
			h["state"] = next
			h["step"] = day
			changed.emit(town, id, StringName(next))
	return out


# ------------------------------------------------------------------ inside

func _town(town: int) -> Dictionary:
	if not towns.has(town):
		towns[town] = {"houses": {}, "town": {}}
	return towns[town]


func _ids(town: int) -> Array:
	var a: Array = ((towns.get(town, {}) as Dictionary).get("houses", {}) as Dictionary).keys()
	a.sort()
	return a


func _put(town: int, id: String, row: Dictionary) -> void:
	var hs: Dictionary = _town(town).houses
	if hs.size() >= MAX_HOUSES and not hs.has(id):
		return
	hs[id] = row
	changed.emit(town, id, StringName(String(row.state)))


func _claimed(town: int, bld: int) -> bool:
	return _ids(town).any(func(id: String) -> bool: return int(house(town, id).bld) == bld)


func _unclaimed(town: int, ruined: Dictionary) -> int:
	var ks := ruined.keys()
	ks.sort()
	for k: int in ks:
		if not _claimed(town, k):
			return k
	return 0


## A house with no mark, the same one every time for the same `key`.
func _free_house(town: int, ids: Array, key: int) -> String:
	for i in ids.size():
		var id := String(ids[posmod(key + i, ids.size())])
		if house(town, id).is_empty():
			return id
	return ""


static func _burnt_day(b: Dictionary, today: int) -> int:
	var t := -1
	for m: Variant in b.get("history", []):
		if String((m as Dictionary).get("change", "")) == "burned":
			t = maxi(t, int((m as Dictionary).get("tick", -1)))
	return clampi(t / TICKS_PER_DAY, 0, today) if t >= 0 else today


## The dwelling of the Chronicle's that burnt with walked house `id`: its id, 0 without a Chronicle.
func _tell_chronicle(town: int, id: String, slot: int) -> int:
	var ch: Object = session.get(&"chronicle") as Object if session != null else null
	if ch == null or not ch.has_method(&"submit_deed") or not ch.has_method(&"get_site_descriptor"):
		return 0
	var rows: Array = ((ch.call(&"get_site_descriptor", town) as Dictionary).get("buildings", []) as Array).filter(func(b: Dictionary) -> bool:
		var fl: Array = b.get("flags", [])
		return DWELLINGS.has(String(b.get("type", ""))) and not fl.has(&"ruined") and not fl.has(&"cleared") and int(b.get("owner", 0)) != 0 and not _claimed(town, int(b.id)))
	if rows.is_empty():
		return 0
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.slot) < int(b.slot))
	var pick: Dictionary = rows[posmod(maxi(0, (roll.get(town, []) as Array).find(id)), rows.size())]
	# QuestDirector knows the slot's person in the Chronicle and its next sequence number (one out of turn is dropped).
	var qd: Object = session.get(&"quest_director") as Object
	if qd == null or slot < 0:
		return 0
	var res: Dictionary = qd.call(&"submit_deed_for_slot", ch, slot, "DEED_BURN_BUILDING", {"place": town, "target": int(pick.id), "good": "cloth", "amount": 10}, session.get(&"quest_log"))
	return int(pick.id) if bool(res.get("ok", false)) else 0


# ------------------------------------------------------------------ save (ECON, section 255)

func save_chunk_tag() -> String:
	return "ECON"


func save_chunk_scope() -> String:
	return "mixed"


func on_join_slot(_slot: int, _person_id: int = 0, _tick: int = 0) -> void:
	pass


func on_leave_slot(_slot: int) -> void:
	pass


func to_dict(_slot: int = -1) -> Dictionary:
	return {}


func from_dict(_slot: Variant, _d: Variant = null) -> Dictionary:
	return {"ok": true, "error": ""}


## 64-bit ids as text: a JSON number would lose their last digits.
func save_shared_dict() -> Dictionary:
	var out := {}
	var ks := towns.keys()
	ks.sort()
	for t: int in ks:
		var hs := {}
		for id: String in _ids(t):
			var h := house(t, id)
			hs[id] = {"state": String(h.state), "day": int(h.day), "how": int(h.how), "by": String(h.by), "bld": str(int(h.bld)), "paid": int(h.paid), "step": int(h.step), "seen": bool(h.get("seen", false)), "live": int(h.get("live", -1))}
		var st: Dictionary = (towns[t] as Dictionary).town
		if not hs.is_empty() or not st.is_empty():
			out[str(t)] = {"houses": hs, "town": st.duplicate(true), "spared": int((towns[t] as Dictionary).get("spared", 0))}
	return {} if out.is_empty() else {"schema_version": SCHEMA_VERSION, "towns": out}


func load_shared_dict(d: Variant) -> Dictionary:
	towns.clear()
	if not (d is Dictionary) or (d as Dictionary).is_empty():
		return {"ok": true, "error": ""}                     # a save from before this record: every house stands
	var dd: Dictionary = d
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION or not (dd.get("towns") is Dictionary):
		return {"ok": false, "error": "ECON[255].town_marks: bad schema"}
	for k: Variant in (dd.towns as Dictionary):
		var row: Variant = (dd.towns as Dictionary)[k]
		if not String(k).is_valid_int() or not (row is Dictionary):
			return {"ok": false, "error": "ECON[255].town_marks.towns.%s" % str(k)}
		var t := _town(String(k).to_int())
		for id: Variant in ((row as Dictionary).get("houses", {}) as Dictionary):
			var h: Dictionary = (row.houses as Dictionary)[id]
			if not STATES.has(String(h.get("state", ""))):
				return {"ok": false, "error": "ECON[255].town_marks: %s is %s" % [str(id), str(h.get("state"))]}
			(t.houses as Dictionary)[String(id)] = {"state": String(h.state), "day": int(h.get("day", 0)), "how": int(h.get("how", 100)), "by": String(h.get("by", "town")),
				"bld": String(h.get("bld", "0")).to_int(), "paid": int(h.get("paid", -1)), "step": int(h.get("step", h.get("day", 0))), "seen": bool(h.get("seen", false)), "live": int(h.get("live", -1))}
		if int((row as Dictionary).get("spared", 0)) > 0:
			t["spared"] = int(row.spared)
		t["town"] = ((row as Dictionary).get("town", {}) as Dictionary).duplicate(true)
	return {"ok": true, "error": ""}

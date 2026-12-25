class_name HomeVisits
extends RefCounted
## Cloud CT, spec row P50: the ordinary homes of the walked town as a ValleyLife provider ("home_visits"). At a home's
## door the interact key knocks; the card says whose house it is and whether anybody is in, and lets the player go in.
## Inside, each piece that tells of its people can be looked at with the same key. The houses' insides, their doors and
## those pieces are the world's (ValleyWorld.home_inside); who lives there is the residents' own file (their `home`),
## whether they are in is where their day has them now (ValleyResidents); the words are data
## (towns/home_words.json). Walking in through the open doorway works as well: the card is the polite way.
##
## In the towns of the country every ordinary house answers the same way (SettlementDoors: its door, its hours and its
## household from the town's own records); its rooms are shared shapes, so only what its record knows is said of them:
## how well off the house is and how many live there.
##
## The trade houses (V45, `trades` in the words) answer in the same way, by their business's hours and staff (TownLife):
## the keeper stands at work inside (StandIns, at the room's `keeper` spot) and opens the business's own card there.
##
## A house whose people are all asleep may be entered too, but it is a Trespass (ValleyDeeds), once a night.
## Per player slot (lv.local_slot); what was seen is a part record of TownLifeLog (`homes`: site -> kinds). No RNG.

const _ThemeData := preload("res://themes/theme_data.gd")
const ID_KNOCK := "home_knock:"
const ID_LOOK := "home_look:"
const ID_OUT := "home_out:"
const ID_KEEPER := "home_keeper:"
const KEEPER_REACH_M := 2.4
const KEEPER_DRAW_M := 45.0
const ID_TOWN := "home_town:"      # a house of the country, by its building id
const ID_ROUND := "home_round:"
const ID_TOWN_OUT := "home_town_out:"
const NEAR_M := 16.0           # houses whose middle is this near are asked for their door
const PART := "homes"
const DOOR_REACH_M := 1.9
const LOOK_REACH_M := 1.5
const OUT_REACH_M := 1.0
const STEP_IN_M := 0.75        # CottageInterior keeps 15 voxels inside the front door clear
const STEP_OUT_M := 1.5
const ANNEX_M := 2.6           # a wing or lean-to stands out this far past the house (cottage_n keeps its anvil in one)
const OUT_BIAS_DEG := 120.0    # at the doorway the way out comes before a barrel or the pegs beside it
const NEAR_BIAS_DEG := 90.0    # of two pieces side by side the one he stands at answers
const FLOOR_H_M := 1.6         # a piece on the other floor is not looked at from this one

static var _doc: Dictionary = {}

var last_card: Dictionary = {}
var last_text := ""
var last_refusal := ""         # why the journal did not take an entry ("" when it did)
var _card: InteractionCardPresenter = null
var _site := ""
var _lv: Node = null
var _homes: Dictionary = {}    # site -> {door, out, looks, centre, half, turn}, of the world `_homes_of`
var _homes_of := 0
var _acc := 0.0
var _keepers: StandIns = null
var _at_work: Dictionary = {}    # trade site -> true while its keeper stands inside
var _parts: Dictionary = {}    # settlement record id -> {building id -> craft part}
var _shops: Dictionary = {}    # building id -> true: a business keeps it (TownLife answers there)
var _shops_of := ""


static func doc() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _doc.is_empty():
		var raw: Variant = _ThemeData.load_json("towns/home_words.json")
		_doc = (raw as Dictionary) if raw is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "home_visits.gd doc:64")
	return _doc


static func word(key: String, v: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	return TownModel.fill(String((doc().get("words", {}) as Dictionary).get(key, "")), v)


## A piece's kind as the words know it: every sort of bed is a bed (`same`).
static func entry(site: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (doc().get("homes", {}) as Dictionary).get(site, (doc().get("trades", {}) as Dictionary).get(site, {})) as Dictionary


static func trade_of(site: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String(((doc().get("trades", {}) as Dictionary).get(site, {}) as Dictionary).get("kind", ""))


static func plain_kind(kind: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String((doc().get("same", {}) as Dictionary).get(kind, kind))


## The words for piece `kind` in the home `site`: its own there, else the piece's anywhere, "" for a piece with none.
static func look_text(site: String, kind: String) -> String:
	var zzt := Time.get_ticks_usec()
	var k := plain_kind(kind)
	zzt = LoadTrace.zz(zzt, "home_visits.gd look_text:87")
	var own: Dictionary = entry(site).get("looks", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "home_visits.gd look_text:88")
	return String(own.get(k, (doc().get("looks", {}) as Dictionary).get(k, "")))


## "home" (somebody is in and awake), "asleep" (everybody who is in sleeps, by night), "resting" (the same by day: the baker
## who was up at three) or "out", from the residents' `[zone, asleep]`.
static func state_of(people: Array, night := true) -> String:
	var zzt := Time.get_ticks_usec()
	var sleeping := false
	zzt = LoadTrace.zz(zzt, "home_visits.gd state_of:95")
	for p: Array in people:
		if String(p[0]) != "homes":
			continue
		if not bool(p[1]):
			return "home"
		sleeping = true
	zzt = LoadTrace.zz(zzt, "home_visits.gd state_of:101")
	return ("asleep" if night else "resting") if sleeping else "out"


# ------------------------------------------------------------------ the world's homes and their people

## site -> its home, for the homes that have words and an inside.
func homes(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var w := lv.get(&"world") as ValleyWorld if lv != null else null
	zzt = LoadTrace.zz(zzt, "home_visits.gd homes:109")
	if w == null or w.landscape == null or w.landscape.site_plan == null:
		return {}
	zzt = LoadTrace.zz(zzt, "home_visits.gd homes:111")
	if _homes_of == w.get_instance_id():
		return _homes
	zzt = LoadTrace.zz(zzt, "home_visits.gd homes:113")
	var out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "home_visits.gd homes:114")
	for st: Dictionary in w.landscape.site_plan.sites:
		var id := String(st.get("id", ""))
		if entry(id).is_empty():
			continue
		var h: Dictionary = w.home_inside(id)
		if h.is_empty():
			if trade_of(id) != "":
				continue       # a trade without a room (its site has none in this world)
			return {}          # the house is not raised yet: asked again
		footprint(h, st)
		out[id] = h
	zzt = LoadTrace.zz(zzt, "home_visits.gd homes:125")
	_homes = out
	zzt = LoadTrace.zz(zzt, "home_visits.gd homes:126")
	_homes_of = w.get_instance_id()
	zzt = LoadTrace.zz(zzt, "home_visits.gd homes:127")
	return _homes


## Where the house stands, by its site in the plan: `centre` and `half`, turned as it is.
static func footprint(h: Dictionary, st: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	h["centre"] = st["pos"]
	zzt = LoadTrace.zz(zzt, "home_visits.gd footprint:133")
	h["half"] = (st["half"] as Vector2) if (int(st["rot"]) & 1) == 0 or (st["half"] as Vector2).x < (st["half"] as Vector2).y else Vector2((st["half"] as Vector2).y, (st["half"] as Vector2).x)


func _residents(lv: Node) -> ValleyResidents:
	var zzt := Time.get_ticks_usec()
	var d: Variant = lv.get(&"ai_director") if lv != null else null
	zzt = LoadTrace.zz(zzt, "home_visits.gd _residents:138")
	return (d as Object).get(&"residents") as ValleyResidents if d is Object and is_instance_valid(d) else null


## The household of `site`: [{key, name, zone, asleep}], in the residents' order.
func household(lv: Node, site: String) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "home_visits.gd household:144")
	var r := _residents(lv)
	zzt = LoadTrace.zz(zzt, "home_visits.gd household:145")
	if r == null:
		return out
	zzt = LoadTrace.zz(zzt, "home_visits.gd household:147")
	var away := ValleyFriends.away_of(lv)
	zzt = LoadTrace.zz(zzt, "home_visits.gd household:148")
	for a: ValleyResidents.Agent in r.agents:
		if String(a.person.get("home", "")) == site:
			var gone := away.has(a.key)          # out on the road with a player: the bed is empty
			out.append({"key": a.key, "name": String(a.person.get("speaker", a.person.get("name", ""))), "zone": "road" if gone else a.zone,
				"asleep": not gone and bool(a.act.get("indoors", false))})
	zzt = LoadTrace.zz(zzt, "home_visits.gd household:153")
	return out


## The business that keeps the trade house `site`, {} for a home.
func business_of(lv: Node, site: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var kind := trade_of(site)
	zzt = LoadTrace.zz(zzt, "home_visits.gd business_of:159")
	var tl := ValleyLife.of(lv).provider("townlife") as TownLife if kind != "" else null
	zzt = LoadTrace.zz(zzt, "home_visits.gd business_of:160")
	return tl.business(lv, "%s:%s" % [TownLife.VALLEY_SID, kind]) if tl != null else {}


## "home", "asleep", "resting" or "out"; a trade house is "trade" while it is open, else "shut".
func home_state(lv: Node, site: String) -> String:
	var zzt := Time.get_ticks_usec()
	var b := business_of(lv, site)
	zzt = LoadTrace.zz(zzt, "home_visits.gd home_state:166")
	if not b.is_empty():
		return "trade" if (ValleyLife.of(lv).provider("townlife") as TownLife).is_open_now(lv, b) else "shut"
	zzt = LoadTrace.zz(zzt, "home_visits.gd home_state:168")
	return state_of(household(lv, site).map(func(p: Dictionary) -> Array: return [p["zone"], p["asleep"]]), is_night(TownLife.hour_of(lv)))


## The hours in which a stranger in the house is a trespasser (SettlementDoors' own night, the country's).
static func is_night(hour: float) -> bool:
	var zzt := Time.get_ticks_usec()
	var c := SettlementDoors.cfg()
	zzt = LoadTrace.zz(zzt, "home_visits.gd is_night:174")
	return hour < float(c.get("day_from", 6)) or hour >= float(c.get("night_from", 21))


func vars_of(lv: Node, site: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var b := business_of(lv, site)
	zzt = LoadTrace.zz(zzt, "home_visits.gd vars_of:179")
	if not b.is_empty():
		var v := (ValleyLife.of(lv).provider("townlife") as TownLife).vars_of(lv, b)
		v["owner"] = String(b["keeper"])
		v["people"] = ", ".join(PackedStringArray((b["staff"] as Array).map(func(p: Dictionary) -> String: return "%s (%s)" % [p["name"], String(p["role"]).replace("_", " ")])))
		return v
	zzt = LoadTrace.zz(zzt, "home_visits.gd vars_of:184")
	var people := household(lv, site)
	zzt = LoadTrace.zz(zzt, "home_visits.gd vars_of:185")
	var names: Array = people.map(func(p: Dictionary) -> String: return String(p["name"]))
	zzt = LoadTrace.zz(zzt, "home_visits.gd vars_of:186")
	var sleeper := ""
	zzt = LoadTrace.zz(zzt, "home_visits.gd vars_of:187")
	for p: Dictionary in people:
		if sleeper == "" and bool(p["asleep"]):
			sleeper = String(p["name"])
	zzt = LoadTrace.zz(zzt, "home_visits.gd vars_of:190")
	return {"name": String(entry(site).get("name", "")),
		"owner": String(names[0]) if not names.is_empty() else "", "people": ", ".join(PackedStringArray(names)), "sleeper": sleeper}


## The home whose walls `p` stands within, "" for none: past its door and in the house's box, or by one of its pieces (an annex).
func inside_of(lv: Node, p: Vector3) -> String:
	var zzt := Time.get_ticks_usec()
	var hs := homes(lv)
	zzt = LoadTrace.zz(zzt, "home_visits.gd inside_of:197")
	for site: String in hs.keys():
		if p.y - (hs[site]["door"] as Vector3).y < -FLOOR_H_M * 2.0:
			continue               # under the house, not in it (the council's chamber)
		if within(hs[site], p):
			return site
	zzt = LoadTrace.zz(zzt, "home_visits.gd inside_of:202")
	return ""


## `p` stands within the walls of the house `h` ({door, out, looks, centre, half}).
static func within(h: Dictionary, p: Vector3) -> bool:
	var zzt := Time.get_ticks_usec()
	var d := p - (h["door"] as Vector3)
	zzt = LoadTrace.zz(zzt, "home_visits.gd within:208")
	var c: Vector2 = h["centre"]
	zzt = LoadTrace.zz(zzt, "home_visits.gd within:209")
	var half: Vector2 = h["half"]
	zzt = LoadTrace.zz(zzt, "home_visits.gd within:210")
	if absf(p.x - c.x) > half.x + ANNEX_M * 2.0 or absf(p.z - c.y) > half.y + ANNEX_M * 2.0:
		return false
	zzt = LoadTrace.zz(zzt, "home_visits.gd within:212")
	if d.dot(h["out"] as Vector3) < -0.2 and absf(p.x - c.x) < half.x + 1.0 and absf(p.z - c.y) < half.y + 1.0:
		return true
	zzt = LoadTrace.zz(zzt, "home_visits.gd within:214")
	for lk: Dictionary in h["looks"]:
		var lp: Vector3 = lk["pos"]
		if Vector2(lp.x - p.x, lp.z - p.z).length() < 1.0 and absf(lp.y - p.y) < FLOOR_H_M:
			return true
	zzt = LoadTrace.zz(zzt, "home_visits.gd within:218")
	return false


# ------------------------------------------------------------------ ValleyLife provider

func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "home_visits.gd interact_candidates:225")
	var hs := homes(lv)
	zzt = LoadTrace.zz(zzt, "home_visits.gd interact_candidates:226")
	var here := inside_of(lv, pos)
	zzt = LoadTrace.zz(zzt, "home_visits.gd interact_candidates:227")
	if here == "":
		for site: String in hs.keys():
			var at := (hs[site]["door"] as Vector3) + (hs[site]["out"] as Vector3) * 0.6
			if Vector2(at.x - pos.x, at.z - pos.z).length() <= DOOR_REACH_M:
				out.append({"id": ID_KNOCK + site, "pos": Vector3(at.x, pos.y, at.z), "reach": DOOR_REACH_M, "fixed": true})
		out.append_array(_town_candidates(lv, pos))
		return out
	zzt = LoadTrace.zz(zzt, "home_visits.gd interact_candidates:234")
	var h: Dictionary = hs[here]
	zzt = LoadTrace.zz(zzt, "home_visits.gd interact_candidates:235")
	var looks: Array = h["looks"]
	zzt = LoadTrace.zz(zzt, "home_visits.gd interact_candidates:236")
	for i in looks.size():
		var lp: Vector3 = looks[i]["pos"]
		if absf(lp.y - pos.y) < FLOOR_H_M and Vector2(lp.x - pos.x, lp.z - pos.z).length() <= LOOK_REACH_M and look_text(here, String(looks[i]["kind"])) != "":
			out.append({"id": "%s%s:%d" % [ID_LOOK, here, i], "pos": Vector3(lp.x, pos.y, lp.z), "reach": LOOK_REACH_M, "fixed": true,
				"bias_deg": NEAR_BIAS_DEG * (1.0 - Vector2(lp.x - pos.x, lp.z - pos.z).length() / LOOK_REACH_M)})
	zzt = LoadTrace.zz(zzt, "home_visits.gd interact_candidates:241")
	if _at_work.has(here):
		var kp: Vector3 = _keeper_spot(h)["pos"]
		out.append({"id": ID_KEEPER + here, "pos": Vector3(kp.x, pos.y, kp.z), "reach": KEEPER_REACH_M, "fixed": true, "bias_deg": NEAR_BIAS_DEG})
	zzt = LoadTrace.zz(zzt, "home_visits.gd interact_candidates:244")
	var dp := (h["door"] as Vector3) - (h["out"] as Vector3) * 0.3
	zzt = LoadTrace.zz(zzt, "home_visits.gd interact_candidates:245")
	if Vector2(dp.x - pos.x, dp.z - pos.z).length() <= OUT_REACH_M:
		out.append({"id": ID_OUT + here, "pos": Vector3(dp.x, pos.y, dp.z), "reach": OUT_REACH_M, "fixed": true, "bias_deg": OUT_BIAS_DEG})
	zzt = LoadTrace.zz(zzt, "home_visits.gd interact_candidates:247")
	return out


func interact_prompt(lv: Node, t: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var id := String(t.get("id", ""))
	zzt = LoadTrace.zz(zzt, "home_visits.gd interact_prompt:252")
	if id.begins_with(ID_KNOCK):
		var site := id.trim_prefix(ID_KNOCK)
		var st := home_state(lv, site)
		return word({"trade": "prompt_trade", "shut": "prompt_trade_shut"}.get(st, "prompt_knock"), vars_of(lv, site))
	zzt = LoadTrace.zz(zzt, "home_visits.gd interact_prompt:256")
	if id.begins_with(ID_KEEPER):
		var b := business_of(lv, id.trim_prefix(ID_KEEPER))
		return (ValleyLife.of(lv).provider("townlife") as TownLife).interact_prompt(lv, {"id": TownLife.ID_PREFIX + String(b.get("bid", ""))})
	zzt = LoadTrace.zz(zzt, "home_visits.gd interact_prompt:259")
	if id.begins_with(ID_LOOK):
		var kind := plain_kind(String(_look_of(lv, id).get("kind", "")))
		if _to_read(lv, id) != "":
			return ValleyTeachers.shelf_prompt(_to_read(lv, id))
		return word("prompt_look", {"piece": String((doc().get("pieces", {}) as Dictionary).get(kind, kind.replace("_", " ")))})
	zzt = LoadTrace.zz(zzt, "home_visits.gd interact_prompt:264")
	if id.begins_with(ID_TOWN):
		return word("prompt_knock", _town_vars(lv, town_house(lv, id.trim_prefix(ID_TOWN))))
	zzt = LoadTrace.zz(zzt, "home_visits.gd interact_prompt:266")
	if id.begins_with(ID_ROUND):
		return word("prompt_round")
	zzt = LoadTrace.zz(zzt, "home_visits.gd interact_prompt:268")
	return word("prompt_out") if id.begins_with(ID_OUT) or id.begins_with(ID_TOWN_OUT) else ""


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var id := String(t.get("id", ""))
	zzt = LoadTrace.zz(zzt, "home_visits.gd use_interact_target:273")
	_lv = lv
	zzt = LoadTrace.zz(zzt, "home_visits.gd use_interact_target:274")
	if id.begins_with(ID_KNOCK):
		knock(lv, id.trim_prefix(ID_KNOCK))
	elif id.begins_with(ID_LOOK) and _to_read(lv, id) != "":
		ValleyTeachers.open_book(lv, _to_read(lv, id), true)
	elif id.begins_with(ID_LOOK):
		look(lv, id.trim_prefix(ID_LOOK).get_slice(":", 0), plain_kind(String(_look_of(lv, id).get("kind", ""))))
	elif id.begins_with(ID_KEEPER):
		(ValleyLife.of(lv).provider("townlife") as TownLife).open_card(lv, business_of(lv, id.trim_prefix(ID_KEEPER)))
	elif id.begins_with(ID_OUT):
		step(lv, id.trim_prefix(ID_OUT), false)
	elif id.begins_with(ID_TOWN):
		knock_town(lv, id.trim_prefix(ID_TOWN))
	elif id.begins_with(ID_ROUND):
		look_round(lv, id.trim_prefix(ID_ROUND))
	elif id.begins_with(ID_TOWN_OUT):
		_step_town(lv, town_house(lv, id.trim_prefix(ID_TOWN_OUT)), false)
	else:
		return false
	zzt = LoadTrace.zz(zzt, "home_visits.gd use_interact_target:292")
	return true


func _look_of(lv: Node, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var rest := id.trim_prefix(ID_LOOK)
	zzt = LoadTrace.zz(zzt, "home_visits.gd _look_of:297")
	var looks: Array = (homes(lv).get(rest.get_slice(":", 0), {}) as Dictionary).get("looks", []) as Array
	zzt = LoadTrace.zz(zzt, "home_visits.gd _look_of:298")
	var i := int(rest.get_slice(":", 1))
	zzt = LoadTrace.zz(zzt, "home_visits.gd _look_of:299")
	return looks[i] if i >= 0 and i < looks.size() else {}


## Cloud SK: what on this piece he can read where it stands, once he has looked at it and until he has read it; "".
func _to_read(lv: Node, id: String) -> String:
	var zzt := Time.get_ticks_usec()
	var site := id.trim_prefix(ID_LOOK).get_slice(":", 0)
	zzt = LoadTrace.zz(zzt, "home_visits.gd _to_read:305")
	var kind := plain_kind(String(_look_of(lv, id).get("kind", "")))
	zzt = LoadTrace.zz(zzt, "home_visits.gd _to_read:306")
	return ValleyTeachers.shelf_book(lv, site + ":" + kind) if kind in (_seen(lv).get(site, []) as Array) else ""


# ------------------------------------------------------------------ the door

func card_open() -> bool:
	var zzt := Time.get_ticks_usec()
	return _card != null and is_instance_valid(_card) and _card.is_open()


## The card at the door: whose house, who is in, and the way in.
func knock(lv: Node, site: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	_lv = lv
	zzt = LoadTrace.zz(zzt, "home_visits.gd knock:318")
	_site = site
	zzt = LoadTrace.zz(zzt, "home_visits.gd knock:319")
	var st := home_state(lv, site)
	zzt = LoadTrace.zz(zzt, "home_visits.gd knock:320")
	var v := vars_of(lv, site)
	zzt = LoadTrace.zz(zzt, "home_visits.gd knock:321")
	if st == "trade" or st == "shut":
		return _knock_trade(lv, site, st, v)
	zzt = LoadTrace.zz(zzt, "home_visits.gd knock:323")
	var body := word({"home": "", "out": "nobody", "asleep": "night", "resting": "resting"}[st], v)
	zzt = LoadTrace.zz(zzt, "home_visits.gd knock:324")
	if st == "home":
		var greets: Array = ((doc().get("homes", {}) as Dictionary)[site] as Dictionary).get("greet", []) as Array
		body = String(greets[posmod(TownLife.today(lv), greets.size())]) if not greets.is_empty() else ""
	zzt = LoadTrace.zz(zzt, "home_visits.gd knock:327")
	var key: String = {"home": "go_in", "out": "go_in_empty", "asleep": "go_in_night", "resting": "go_in_resting"}[st]
	zzt = LoadTrace.zz(zzt, "home_visits.gd knock:328")
	last_card = {"title": word("title", v), "subtitle": word({"home": "sub_home", "out": "sub_out", "asleep": "sub_night", "resting": "sub_resting"}[st]), "body": body,
		"facts": [{"k": word("fact_people"), "v": String(v["people"])}], "show_hints": true, "realm_material": "manuscript",
		"choices": [{"id": "go_in", "text": word(key), "enabled": true, "hint": word(key + "_hint")}, {"id": "leave", "text": word("leave"), "enabled": true, "hint": ""}]}
	zzt = LoadTrace.zz(zzt, "home_visits.gd knock:331")
	return _present(lv)


func _knock_trade(lv: Node, site: String, st: String, v: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var b := business_of(lv, site)
	zzt = LoadTrace.zz(zzt, "home_visits.gd _knock_trade:336")
	var tl := ValleyLife.of(lv).provider("townlife") as TownLife
	zzt = LoadTrace.zz(zzt, "home_visits.gd _knock_trade:337")
	var choices: Array = [{"id": "leave", "text": word("leave"), "enabled": true, "hint": ""}]
	zzt = LoadTrace.zz(zzt, "home_visits.gd _knock_trade:338")
	if st == "trade":
		choices.push_front({"id": "go_in", "text": word("go_in_trade"), "enabled": true, "hint": word("go_in_trade_hint", v)})
	zzt = LoadTrace.zz(zzt, "home_visits.gd _knock_trade:340")
	last_card = {"title": String(b["name"]), "subtitle": word("sub_home" if st == "trade" else "sub_shut"),
		"body": TownModel.greeting(b, tl.crises_at(lv, String(b["sid"])), TownLife.today(lv)) if st == "trade" else word("shut", v),
		"facts": [{"k": word("fact_staff"), "v": String(v["people"])}], "show_hints": true, "realm_material": "manuscript", "choices": choices}
	zzt = LoadTrace.zz(zzt, "home_visits.gd _knock_trade:343")
	return _present(lv)


## The room's spot behind the counter: {pos, yaw}, {} without one.
static func _keeper_spot(h: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for lk: Dictionary in h.get("looks", []):
		if String(lk["kind"]) == "keeper":
			return lk
	zzt = LoadTrace.zz(zzt, "home_visits.gd _keeper_spot:351")
	return {}


## The keepers of the open trade houses near the player stand at work; one who shuts goes.
func _keep(lv: Node, at: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	var hs := homes(lv)
	zzt = LoadTrace.zz(zzt, "home_visits.gd _keep:357")
	for site: String in hs.keys():
		if trade_of(site) == "":
			continue
		var h: Dictionary = hs[site]
		var spot := _keeper_spot(h)
		var here := not spot.is_empty() and (h["door"] as Vector3).distance_to(at) < KEEPER_DRAW_M and home_state(lv, site) == "trade"
		if here == _at_work.has(site):
			continue
		if _keepers == null or not is_instance_valid(_keepers):
			_keepers = StandIns.make(lv, "TradeKeepers")
		if here:
			var b := business_of(lv, site)
			var k := TownCatalog.kind(String(b["kind"]))
			_keepers.person(site, {"role": StringName(String(k.get("look_role", "merchant"))), "person_seed": absi(String(b["bid"] + String(b["keeper"])).hash())},
				spot["pos"], float(spot.get("yaw", atan2((h["out"] as Vector3).x, (h["out"] as Vector3).z))))
			_at_work[site] = true
		else:
			_keepers.drop_person(site)
			_at_work.erase(site)


func _present(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "HomeVisitsCard"
		lv.add_child(_card)
		_card.choice_selected.connect(func(id: String) -> void: choose(_lv, id))
	zzt = LoadTrace.zz(zzt, "home_visits.gd _present:384")
	_card.bind(lv.get(&"hud_orchestrator"), int(lv.get(&"local_slot")))
	zzt = LoadTrace.zz(zzt, "home_visits.gd _present:385")
	return _card.present(last_card)


func choose(lv: Node, id: String) -> void:
	var zzt := Time.get_ticks_usec()
	if card_open():
		_card.dismiss()
	zzt = LoadTrace.zz(zzt, "home_visits.gd choose:391")
	if id == "go_in" and _site.begins_with(ID_TOWN):
		_step_town(lv, town_house(lv, _site.trim_prefix(ID_TOWN)), true)
	elif id == "go_in" and _site != "":
		step(lv, _site, true)
	zzt = LoadTrace.zz(zzt, "home_visits.gd choose:395")
	_site = ""


## Through the doorway, in or out: the body is set down a step beyond the sill, facing on.
func step(lv: Node, site: String, inward: bool) -> void:
	var zzt := Time.get_ticks_usec()
	var h: Dictionary = homes(lv).get(site, {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "home_visits.gd step:401")
	if not h.is_empty():
		set_down(lv, h["door"], h["out"], inward)


static func set_down(lv: Node, door: Vector3, out: Vector3, inward: bool) -> void:
	var zzt := Time.get_ticks_usec()
	var w := lv.get(&"world") as ValleyWorld
	zzt = LoadTrace.zz(zzt, "home_visits.gd set_down:407")
	var pc := lv.get(&"player_actor") as RigActor
	zzt = LoadTrace.zz(zzt, "home_visits.gd set_down:408")
	if w == null or pc == null:
		return
	zzt = LoadTrace.zz(zzt, "home_visits.gd set_down:410")
	var to := door + out * (-STEP_IN_M if inward else STEP_OUT_M)
	zzt = LoadTrace.zz(zzt, "home_visits.gd set_down:411")
	if not inward:
		to.y = float(w.ground_y_at(to.x, to.z))
	zzt = LoadTrace.zz(zzt, "home_visits.gd set_down:413")
	w.teleport_player(pc, to + Vector3(0.0, 0.1, 0.0))
	zzt = LoadTrace.zz(zzt, "home_visits.gd set_down:414")
	pc.velocity = Vector3.ZERO
	zzt = LoadTrace.zz(zzt, "home_visits.gd set_down:415")
	var face := -out if inward else out
	zzt = LoadTrace.zz(zzt, "home_visits.gd set_down:416")
	pc.face_yaw = atan2(face.x, face.z)


# ------------------------------------------------------------------ the houses of the country's towns

func _design(lv: Node) -> RegionDesign:
	var zzt := Time.get_ticks_usec()
	var w := lv.get(&"world") as ValleyWorld if lv != null else null
	zzt = LoadTrace.zz(zzt, "home_visits.gd _design:423")
	return w.region.design if w != null and w.region != null else null


## The ordinary houses near `pos`: [{rec, b, door}], those no business keeps and somebody lives in: the door of an empty one is
## its sale card's, and its owner's after that (ValleyHomesCountry, ValleyHomesLife).
func _town_near(lv: Node, pos: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "home_visits.gd _town_near:430")
	var d := _design(lv)
	zzt = LoadTrace.zz(zzt, "home_visits.gd _town_near:431")
	if d == null:
		return out
	zzt = LoadTrace.zz(zzt, "home_visits.gd _town_near:433")
	for rec: Dictionary in d.settlement_recs:
		var c: Vector2 = rec["pos"]
		if absf(c.x - pos.x) > 260.0 or absf(c.y - pos.z) > 260.0:
			continue
		var empty := SettlementPeople.vacant_homes(rec)
		for b: Dictionary in rec["buildings"]:
			var bp: Vector2 = b["pos"]
			if String(b.get("role", "")) == "home" and not empty.has(String(b["id"])) and absf(bp.x - pos.x) < NEAR_M and absf(bp.y - pos.z) < NEAR_M and not _is_shop(lv, String(b["id"])):
				out.append(_house(lv, d, rec, b))
	zzt = LoadTrace.zz(zzt, "home_visits.gd _town_near:442")
	return out


func _house(lv: Node, d: RegionDesign, rec: Dictionary, b: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var rid := String(rec["id"])
	zzt = LoadTrace.zz(zzt, "home_visits.gd _house:447")
	if not _parts.has(rid):
		var parts: Dictionary = {}
		for st: Dictionary in d.sites:
			if String(st.get("settlement", "")) == rid:
				for p: Dictionary in st.get("parts", []):
					parts[String(p["id"])] = p
		_parts[rid] = parts
	zzt = LoadTrace.zz(zzt, "home_visits.gd _house:454")
	return {"rec": rec, "b": b, "door": SettlementDoors.door_of(rec, b, (_parts[rid] as Dictionary).get(String(b["id"]), {}), (lv.get(&"world") as ValleyWorld).region.sites_kit)}


func _is_shop(lv: Node, bid: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var tl := ValleyLife.of(lv).provider("townlife") as TownLife
	zzt = LoadTrace.zz(zzt, "home_visits.gd _is_shop:459")
	if tl == null:
		return false
	zzt = LoadTrace.zz(zzt, "home_visits.gd _is_shop:461")
	var towns := tl.towns(lv)
	zzt = LoadTrace.zz(zzt, "home_visits.gd _is_shop:462")
	var key := "%d:%d" % [_design(lv).get_instance_id(), towns.size()]
	zzt = LoadTrace.zz(zzt, "home_visits.gd _is_shop:463")
	if key != _shops_of:
		_shops_of = key
		_shops.clear()
		for e: Dictionary in towns:
			for z: Dictionary in e["businesses"]:
				_shops[String(z["building_id"])] = true
	zzt = LoadTrace.zz(zzt, "home_visits.gd _is_shop:469")
	return _shops.has(bid)


func town_house(lv: Node, bid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var d := _design(lv)
	zzt = LoadTrace.zz(zzt, "home_visits.gd town_house:474")
	if d == null:
		return {}
	zzt = LoadTrace.zz(zzt, "home_visits.gd town_house:476")
	for rec: Dictionary in d.settlement_recs:
		for b: Dictionary in rec["buildings"]:
			if String(b["id"]) == bid:
				return _house(lv, d, rec, b)
	zzt = LoadTrace.zz(zzt, "home_visits.gd town_house:480")
	return {}


func _town_candidates(lv: Node, pos: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "home_visits.gd _town_candidates:485")
	for h: Dictionary in _town_near(lv, pos):
		var dr: Dictionary = h["door"]
		if not bool(dr["walk_in"]):
			continue
		var bid := String(dr["id"])
		var o: Vector3 = dr["out_dir"]
		var rel := pos - (dr["door"] as Vector3)
		var deep := -rel.dot(o)
		var at := (dr["door"] as Vector3) + o * (0.6 if deep < 0.1 else -0.3)
		var far := Vector2(at.x - pos.x, at.z - pos.z).length()
		if deep < 0.1:
			if far <= DOOR_REACH_M:
				out.append({"id": ID_TOWN + bid, "pos": Vector3(at.x, pos.y, at.z), "reach": DOOR_REACH_M, "fixed": true})
		elif far <= OUT_REACH_M * 0.7:
			out.append({"id": ID_TOWN_OUT + bid, "pos": Vector3(at.x, pos.y, at.z), "reach": OUT_REACH_M, "fixed": true, "bias_deg": OUT_BIAS_DEG})
		elif deep < 3.0 and absf(rel.dot(Vector3(o.z, 0.0, -o.x))) < 2.0:
			var mid := (dr["door"] as Vector3) - o * 1.8
			out.append({"id": ID_ROUND + bid, "pos": Vector3(mid.x, pos.y, mid.z), "reach": 2.4, "fixed": true})
	zzt = LoadTrace.zz(zzt, "home_visits.gd _town_candidates:503")
	return out


## {name, owner, people, n} of a country house: its household from the town's cast.
func _town_vars(lv: Node, h: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var names: Array = []
	zzt = LoadTrace.zz(zzt, "home_visits.gd _town_vars:509")
	for r: Dictionary in _cast(lv, h).get("residents", []):
		if String(r.get("home", "")) == String((h["b"] as Dictionary)["id"]):
			names.append(String(r["name"]).replace("~", "").replace("  ", " "))
	zzt = LoadTrace.zz(zzt, "home_visits.gd _town_vars:512")
	var owner := String(names[0]) if not names.is_empty() else ""
	zzt = LoadTrace.zz(zzt, "home_visits.gd _town_vars:513")
	return {"name": word("town_name", {"owner": owner}) if owner != "" else word("town_empty_name"), "owner": owner,
		"people": ", ".join(PackedStringArray(names)) if owner != "" else word("town_nobody_lives"), "n": names.size()}


func _cast(lv: Node, h: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return SettlementServices.cast_of(h["rec"], _design(lv).seed_val) if h.has("rec") else {}


func knock_town(lv: Node, bid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	_lv = lv
	zzt = LoadTrace.zz(zzt, "home_visits.gd knock_town:523")
	_site = ID_TOWN + bid
	zzt = LoadTrace.zz(zzt, "home_visits.gd knock_town:524")
	var h := town_house(lv, bid)
	zzt = LoadTrace.zz(zzt, "home_visits.gd knock_town:525")
	if h.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "home_visits.gd knock_town:527")
	var v := _town_vars(lv, h)
	zzt = LoadTrace.zz(zzt, "home_visits.gd knock_town:528")
	var op: Dictionary = SettlementDoors.open_for(h["door"], TownCity.household_today(lv, h.get("rec", {}), bid, _cast(lv, h)), int(TownLife.hour_of(lv)))
	zzt = LoadTrace.zz(zzt, "home_visits.gd knock_town:529")
	var open := bool(op["open"])
	zzt = LoadTrace.zz(zzt, "home_visits.gd knock_town:530")
	var body := word("town_nobody_home", v)
	zzt = LoadTrace.zz(zzt, "home_visits.gd knock_town:531")
	if open:
		var greets: Array = doc().get("town_greet", []) as Array
		body = TownModel.fill(String(greets[posmod(bid.hash() + TownLife.today(lv), greets.size())]), v) if not greets.is_empty() else ""
	elif String(op["why"]) == "night":
		body = word("night", v)
	zzt = LoadTrace.zz(zzt, "home_visits.gd knock_town:536")
	var choices: Array = [{"id": "leave", "text": word("leave"), "enabled": true, "hint": ""}]
	zzt = LoadTrace.zz(zzt, "home_visits.gd knock_town:537")
	if open:
		choices.push_front({"id": "go_in", "text": word("go_in"), "enabled": true, "hint": word("go_in_hint")})
	zzt = LoadTrace.zz(zzt, "home_visits.gd knock_town:539")
	last_card = {"title": word("title", v), "subtitle": word("sub_home" if open else ("sub_night" if String(op["why"]) == "night" else "sub_out")), "body": body,
		"facts": [{"k": word("fact_people"), "v": String(v["people"])}], "show_hints": true, "realm_material": "manuscript", "choices": choices}
	zzt = LoadTrace.zz(zzt, "home_visits.gd knock_town:541")
	return _present(lv)


func _step_town(lv: Node, h: Dictionary, inward: bool) -> void:
	var zzt := Time.get_ticks_usec()
	if not h.is_empty():
		set_down(lv, (h["door"] as Dictionary)["door"], (h["door"] as Dictionary)["out_dir"], inward)


## Two things its record knows of the house: how well off it is, and how many it holds.
func look_round(lv: Node, bid: String) -> String:
	var zzt := Time.get_ticks_usec()
	var h := town_house(lv, bid)
	zzt = LoadTrace.zz(zzt, "home_visits.gd look_round:552")
	if h.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "home_visits.gd look_round:554")
	var v := _town_vars(lv, h)
	zzt = LoadTrace.zz(zzt, "home_visits.gd look_round:555")
	var tiers: Array = doc().get("town_wealth", []) as Array
	zzt = LoadTrace.zz(zzt, "home_visits.gd look_round:556")
	var w := clampi(int((h["rec"] as Dictionary).get("wealth", 1)), 0, tiers.size() - 1)
	zzt = LoadTrace.zz(zzt, "home_visits.gd look_round:557")
	var n := int(v["n"])
	zzt = LoadTrace.zz(zzt, "home_visits.gd look_round:558")
	last_text = (String(tiers[w]) + " " + word("town_many" if n > 3 else ("town_few" if n > 1 else ("town_one" if n == 1 else "town_none")), v)).strip_edges()
	zzt = LoadTrace.zz(zzt, "home_visits.gd look_round:559")
	_say(lv, last_text)
	zzt = LoadTrace.zz(zzt, "home_visits.gd look_round:560")
	return last_text


# ------------------------------------------------------------------ inside

## What the piece says of its people; the third one looked at in a home tells who lives there, in the journal.
func look(lv: Node, site: String, kind: String) -> String:
	var zzt := Time.get_ticks_usec()
	last_text = TownModel.fill(look_text(site, kind), vars_of(lv, site))
	zzt = LoadTrace.zz(zzt, "home_visits.gd look:568")
	if last_text == "":
		return ""
	zzt = LoadTrace.zz(zzt, "home_visits.gd look:570")
	_say(lv, last_text)
	zzt = LoadTrace.zz(zzt, "home_visits.gd look:571")
	var seen := _seen(lv)
	zzt = LoadTrace.zz(zzt, "home_visits.gd look:572")
	if not seen.has(site):
		seen[site] = []
	zzt = LoadTrace.zz(zzt, "home_visits.gd look:574")
	var k: Array = seen[site]
	zzt = LoadTrace.zz(zzt, "home_visits.gd look:575")
	if not (kind in k):
		k.append(kind)
		if k.size() == int(doc().get("enough", 3)):
			var v := vars_of(lv, site)
			var sf: Variant = (lv.get(&"session") as Object).get(&"surfaces")
			if sf is Object and sf != null:
				last_refusal = String((sf as Object).call(&"submit", int(lv.get(&"local_slot")), &"add_journal", {"kind": &"rumour", "title": word("known_title", v), "body": word("known", v)}))
				(sf as Object).call(&"flush")
	zzt = LoadTrace.zz(zzt, "home_visits.gd look:583")
	return last_text


## site -> the kinds the slot has looked at there.
func _seen(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var p := TownLifeLog.of(lv.get(&"session")).part(int(lv.get(&"local_slot")), PART)
	zzt = LoadTrace.zz(zzt, "home_visits.gd _seen:589")
	if not p.has("seen"):
		p["seen"] = {}
	zzt = LoadTrace.zz(zzt, "home_visits.gd _seen:591")
	return p["seen"]


## Twice a second: a player who walked in on people asleep, however he came in, wakes one, and it is a Trespass, once a
## night in each house.
func on_valley_tick(lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_acc += dt
	zzt = LoadTrace.zz(zzt, "home_visits.gd on_valley_tick:598")
	if _acc < 0.5:
		return
	zzt = LoadTrace.zz(zzt, "home_visits.gd on_valley_tick:600")
	_acc = 0.0
	zzt = LoadTrace.zz(zzt, "home_visits.gd on_valley_tick:601")
	var pc := lv.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "home_visits.gd on_valley_tick:602")
	if pc == null or not is_instance_valid(pc):
		return
	zzt = LoadTrace.zz(zzt, "home_visits.gd on_valley_tick:604")
	_keep(lv, pc.global_position)
	zzt = LoadTrace.zz(zzt, "home_visits.gd on_valley_tick:605")
	var site := inside_of(lv, pc.global_position)
	zzt = LoadTrace.zz(zzt, "home_visits.gd on_valley_tick:606")
	if site == "" or home_state(lv, site) != "asleep":
		return
	zzt = LoadTrace.zz(zzt, "home_visits.gd on_valley_tick:608")
	for who: Dictionary in household(lv, site):
		if bool(who["asleep"]):
			var deeds := (lv.get(&"session") as Object).get(&"deeds") as ValleyDeeds
			wake(lv, site, word("woken", vars_of(lv, site)), String(who["key"]), int(deeds.ensure().person_by_key(StringName(String(who["key"])))) if deeds != null else 0)
			return


## A sleeper of `site` finds the player in the house: said, and a Trespass against them, once a night in each house.
func wake(lv: Node, site: String, said: String, key: String, pid: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var p := TownLifeLog.of(lv.get(&"session")).part(int(lv.get(&"local_slot")), PART)
	zzt = LoadTrace.zz(zzt, "home_visits.gd wake:618")
	if not p.has("woken"):
		p["woken"] = {}
	zzt = LoadTrace.zz(zzt, "home_visits.gd wake:620")
	var night := floori((TownLife.now_min(lv) - 720.0) / 1440.0)      # a night runs from noon to noon
	zzt = LoadTrace.zz(zzt, "home_visits.gd wake:621")
	if int((p["woken"] as Dictionary).get(site, -1)) == night:
		return false
	zzt = LoadTrace.zz(zzt, "home_visits.gd wake:623")
	(p["woken"] as Dictionary)[site] = night
	zzt = LoadTrace.zz(zzt, "home_visits.gd wake:624")
	_say(lv, said)
	zzt = LoadTrace.zz(zzt, "home_visits.gd wake:625")
	var deeds := (lv.get(&"session") as Object).get(&"deeds") as ValleyDeeds
	zzt = LoadTrace.zz(zzt, "home_visits.gd wake:626")
	var pc := lv.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "home_visits.gd wake:627")
	if deeds == null or pc == null:
		return false
	zzt = LoadTrace.zz(zzt, "home_visits.gd wake:629")
	deeds.record(int(lv.get(&"local_slot")), &"Trespass", {"victim_key": key, "pos": pc.global_position,
		"observers": [{"id": pid, "key": key, "pos": pc.global_position + Vector3(0.0, 1.2, 0.0), "facing": Vector3.FORWARD,
			"awake": true, "activity": "asleep", "phase": "at"}] if pid != 0 else []})
	zzt = LoadTrace.zz(zzt, "home_visits.gd wake:632")
	return true


func _say(lv: Node, text: String) -> void:
	var zzt := Time.get_ticks_usec()
	var hud: Variant = lv.get(&"hud")
	zzt = LoadTrace.zz(zzt, "home_visits.gd _say:637")
	if text != "" and hud is Object and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", text)

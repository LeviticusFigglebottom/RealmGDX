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
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = doc_q135()
	ValleyLife.QE("home_visits.doc", _qt)
	return _qr


static func doc_q135() -> Dictionary:
	if _doc.is_empty():
		var raw: Variant = _ThemeData.load_json("towns/home_words.json")
		_doc = (raw as Dictionary) if raw is Dictionary else {}
	return _doc


static func word(key: String, v: Dictionary = {}) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = word_q135(key, v)
	ValleyLife.QE("home_visits.word", _qt)
	return _qr


static func word_q135(key: String, v: Dictionary = {}) -> String:
	return TownModel.fill(String((doc().get("words", {}) as Dictionary).get(key, "")), v)


## A piece's kind as the words know it: every sort of bed is a bed (`same`).
static func entry(site: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = entry_q135(site)
	ValleyLife.QE("home_visits.entry", _qt)
	return _qr


static func entry_q135(site: String) -> Dictionary:
	return (doc().get("homes", {}) as Dictionary).get(site, (doc().get("trades", {}) as Dictionary).get(site, {})) as Dictionary


static func trade_of(site: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = trade_of_q135(site)
	ValleyLife.QE("home_visits.trade_of", _qt)
	return _qr


static func trade_of_q135(site: String) -> String:
	return String(((doc().get("trades", {}) as Dictionary).get(site, {}) as Dictionary).get("kind", ""))


static func plain_kind(kind: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = plain_kind_q135(kind)
	ValleyLife.QE("home_visits.plain_kind", _qt)
	return _qr


static func plain_kind_q135(kind: String) -> String:
	return String((doc().get("same", {}) as Dictionary).get(kind, kind))


## The words for piece `kind` in the home `site`: its own there, else the piece's anywhere, "" for a piece with none.
static func look_text(site: String, kind: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = look_text_q135(site, kind)
	ValleyLife.QE("home_visits.look_text", _qt)
	return _qr


static func look_text_q135(site: String, kind: String) -> String:
	var k := plain_kind(kind)
	var own: Dictionary = entry(site).get("looks", {}) as Dictionary
	return String(own.get(k, (doc().get("looks", {}) as Dictionary).get(k, "")))


## "home" (somebody is in and awake), "asleep" (everybody who is in sleeps, by night), "resting" (the same by day: the baker
## who was up at three) or "out", from the residents' `[zone, asleep]`.
static func state_of(people: Array, night := true) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = state_of_q135(people, night)
	ValleyLife.QE("home_visits.state_of", _qt)
	return _qr


static func state_of_q135(people: Array, night := true) -> String:
	var sleeping := false
	for p: Array in people:
		if String(p[0]) != "homes":
			continue
		if not bool(p[1]):
			return "home"
		sleeping = true
	return ("asleep" if night else "resting") if sleeping else "out"


# ------------------------------------------------------------------ the world's homes and their people

## site -> its home, for the homes that have words and an inside.
func homes(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = homes_q135(lv)
	ValleyLife.QE("home_visits.homes", _qt)
	return _qr


func homes_q135(lv: Node) -> Dictionary:
	var w := lv.get(&"world") as ValleyWorld if lv != null else null
	if w == null or w.landscape == null or w.landscape.site_plan == null:
		return {}
	if _homes_of == w.get_instance_id():
		return _homes
	var out: Dictionary = {}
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
	_homes = out
	_homes_of = w.get_instance_id()
	return _homes


## Where the house stands, by its site in the plan: `centre` and `half`, turned as it is.
static func footprint(h: Dictionary, st: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	footprint_q135(h, st)
	ValleyLife.QE("home_visits.footprint", _qt)


static func footprint_q135(h: Dictionary, st: Dictionary) -> void:
	h["centre"] = st["pos"]
	h["half"] = (st["half"] as Vector2) if (int(st["rot"]) & 1) == 0 or (st["half"] as Vector2).x < (st["half"] as Vector2).y else Vector2((st["half"] as Vector2).y, (st["half"] as Vector2).x)


func _residents(lv: Node) -> ValleyResidents:
	var _qt := ValleyLife.QB()
	var _qr: ValleyResidents = _residents_q135(lv)
	ValleyLife.QE("home_visits._residents", _qt)
	return _qr


func _residents_q135(lv: Node) -> ValleyResidents:
	var d: Variant = lv.get(&"ai_director") if lv != null else null
	return (d as Object).get(&"residents") as ValleyResidents if d is Object and is_instance_valid(d) else null


## The household of `site`: [{key, name, zone, asleep}], in the residents' order.
func household(lv: Node, site: String) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = household_q135(lv, site)
	ValleyLife.QE("home_visits.household", _qt)
	return _qr


func household_q135(lv: Node, site: String) -> Array:
	var out: Array = []
	var r := _residents(lv)
	if r == null:
		return out
	var away := ValleyFriends.away_of(lv)
	for a: ValleyResidents.Agent in r.agents:
		if String(a.person.get("home", "")) == site:
			var gone := away.has(a.key)          # out on the road with a player: the bed is empty
			out.append({"key": a.key, "name": String(a.person.get("speaker", a.person.get("name", ""))), "zone": "road" if gone else a.zone,
				"asleep": not gone and bool(a.act.get("indoors", false))})
	return out


## The business that keeps the trade house `site`, {} for a home.
func business_of(lv: Node, site: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = business_of_q135(lv, site)
	ValleyLife.QE("home_visits.business_of", _qt)
	return _qr


func business_of_q135(lv: Node, site: String) -> Dictionary:
	var kind := trade_of(site)
	var tl := ValleyLife.of(lv).provider("townlife") as TownLife if kind != "" else null
	return tl.business(lv, "%s:%s" % [TownLife.VALLEY_SID, kind]) if tl != null else {}


## "home", "asleep", "resting" or "out"; a trade house is "trade" while it is open, else "shut".
func home_state(lv: Node, site: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = home_state_q135(lv, site)
	ValleyLife.QE("home_visits.home_state", _qt)
	return _qr


func home_state_q135(lv: Node, site: String) -> String:
	var b := business_of(lv, site)
	if not b.is_empty():
		return "trade" if (ValleyLife.of(lv).provider("townlife") as TownLife).is_open_now(lv, b) else "shut"
	return state_of(household(lv, site).map(func(p: Dictionary) -> Array: return [p["zone"], p["asleep"]]), is_night(TownLife.hour_of(lv)))


## The hours in which a stranger in the house is a trespasser (SettlementDoors' own night, the country's).
static func is_night(hour: float) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = is_night_q135(hour)
	ValleyLife.QE("home_visits.is_night", _qt)
	return _qr


static func is_night_q135(hour: float) -> bool:
	var c := SettlementDoors.cfg()
	return hour < float(c.get("day_from", 6)) or hour >= float(c.get("night_from", 21))


func vars_of(lv: Node, site: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = vars_of_q135(lv, site)
	ValleyLife.QE("home_visits.vars_of", _qt)
	return _qr


func vars_of_q135(lv: Node, site: String) -> Dictionary:
	var b := business_of(lv, site)
	if not b.is_empty():
		var v := (ValleyLife.of(lv).provider("townlife") as TownLife).vars_of(lv, b)
		v["owner"] = String(b["keeper"])
		v["people"] = ", ".join(PackedStringArray((b["staff"] as Array).map(func(p: Dictionary) -> String: return "%s (%s)" % [p["name"], String(p["role"]).replace("_", " ")])))
		return v
	var people := household(lv, site)
	var names: Array = people.map(func(p: Dictionary) -> String: return String(p["name"]))
	var sleeper := ""
	for p: Dictionary in people:
		if sleeper == "" and bool(p["asleep"]):
			sleeper = String(p["name"])
	return {"name": String(entry(site).get("name", "")),
		"owner": String(names[0]) if not names.is_empty() else "", "people": ", ".join(PackedStringArray(names)), "sleeper": sleeper}


## The home whose walls `p` stands within, "" for none: past its door and in the house's box, or by one of its pieces (an annex).
func inside_of(lv: Node, p: Vector3) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = inside_of_q135(lv, p)
	ValleyLife.QE("home_visits.inside_of", _qt)
	return _qr


func inside_of_q135(lv: Node, p: Vector3) -> String:
	var hs := homes(lv)
	for site: String in hs.keys():
		if p.y - (hs[site]["door"] as Vector3).y < -FLOOR_H_M * 2.0:
			continue               # under the house, not in it (the council's chamber)
		if within(hs[site], p):
			return site
	return ""


## `p` stands within the walls of the house `h` ({door, out, looks, centre, half}).
static func within(h: Dictionary, p: Vector3) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = within_q135(h, p)
	ValleyLife.QE("home_visits.within", _qt)
	return _qr


static func within_q135(h: Dictionary, p: Vector3) -> bool:
	var d := p - (h["door"] as Vector3)
	var c: Vector2 = h["centre"]
	var half: Vector2 = h["half"]
	if absf(p.x - c.x) > half.x + ANNEX_M * 2.0 or absf(p.z - c.y) > half.y + ANNEX_M * 2.0:
		return false
	if d.dot(h["out"] as Vector3) < -0.2 and absf(p.x - c.x) < half.x + 1.0 and absf(p.z - c.y) < half.y + 1.0:
		return true
	for lk: Dictionary in h["looks"]:
		var lp: Vector3 = lk["pos"]
		if Vector2(lp.x - p.x, lp.z - p.z).length() < 1.0 and absf(lp.y - p.y) < FLOOR_H_M:
			return true
	return false


# ------------------------------------------------------------------ ValleyLife provider

func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = interact_candidates_q135(lv, pos, _fwd)
	ValleyLife.QE("home_visits.interact_candidates", _qt)
	return _qr


func interact_candidates_q135(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var out: Array = []
	var hs := homes(lv)
	var here := inside_of(lv, pos)
	if here == "":
		for site: String in hs.keys():
			var at := (hs[site]["door"] as Vector3) + (hs[site]["out"] as Vector3) * 0.6
			if Vector2(at.x - pos.x, at.z - pos.z).length() <= DOOR_REACH_M:
				out.append({"id": ID_KNOCK + site, "pos": Vector3(at.x, pos.y, at.z), "reach": DOOR_REACH_M, "fixed": true})
		out.append_array(_town_candidates(lv, pos))
		return out
	var h: Dictionary = hs[here]
	var looks: Array = h["looks"]
	for i in looks.size():
		var lp: Vector3 = looks[i]["pos"]
		if absf(lp.y - pos.y) < FLOOR_H_M and Vector2(lp.x - pos.x, lp.z - pos.z).length() <= LOOK_REACH_M and look_text(here, String(looks[i]["kind"])) != "":
			out.append({"id": "%s%s:%d" % [ID_LOOK, here, i], "pos": Vector3(lp.x, pos.y, lp.z), "reach": LOOK_REACH_M, "fixed": true,
				"bias_deg": NEAR_BIAS_DEG * (1.0 - Vector2(lp.x - pos.x, lp.z - pos.z).length() / LOOK_REACH_M)})
	if _at_work.has(here):
		var kp: Vector3 = _keeper_spot(h)["pos"]
		out.append({"id": ID_KEEPER + here, "pos": Vector3(kp.x, pos.y, kp.z), "reach": KEEPER_REACH_M, "fixed": true, "bias_deg": NEAR_BIAS_DEG})
	var dp := (h["door"] as Vector3) - (h["out"] as Vector3) * 0.3
	if Vector2(dp.x - pos.x, dp.z - pos.z).length() <= OUT_REACH_M:
		out.append({"id": ID_OUT + here, "pos": Vector3(dp.x, pos.y, dp.z), "reach": OUT_REACH_M, "fixed": true, "bias_deg": OUT_BIAS_DEG})
	return out


func interact_prompt(lv: Node, t: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = interact_prompt_q135(lv, t)
	ValleyLife.QE("home_visits.interact_prompt", _qt)
	return _qr


func interact_prompt_q135(lv: Node, t: Dictionary) -> String:
	var id := String(t.get("id", ""))
	if id.begins_with(ID_KNOCK):
		var site := id.trim_prefix(ID_KNOCK)
		var st := home_state(lv, site)
		return word({"trade": "prompt_trade", "shut": "prompt_trade_shut"}.get(st, "prompt_knock"), vars_of(lv, site))
	if id.begins_with(ID_KEEPER):
		var b := business_of(lv, id.trim_prefix(ID_KEEPER))
		return (ValleyLife.of(lv).provider("townlife") as TownLife).interact_prompt(lv, {"id": TownLife.ID_PREFIX + String(b.get("bid", ""))})
	if id.begins_with(ID_LOOK):
		var kind := plain_kind(String(_look_of(lv, id).get("kind", "")))
		if _to_read(lv, id) != "":
			return ValleyTeachers.shelf_prompt(_to_read(lv, id))
		return word("prompt_look", {"piece": String((doc().get("pieces", {}) as Dictionary).get(kind, kind.replace("_", " ")))})
	if id.begins_with(ID_TOWN):
		return word("prompt_knock", _town_vars(lv, town_house(lv, id.trim_prefix(ID_TOWN))))
	if id.begins_with(ID_ROUND):
		return word("prompt_round")
	return word("prompt_out") if id.begins_with(ID_OUT) or id.begins_with(ID_TOWN_OUT) else ""


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = use_interact_target_q135(lv, t)
	ValleyLife.QE("home_visits.use_interact_target", _qt)
	return _qr


func use_interact_target_q135(lv: Node, t: Dictionary) -> bool:
	var id := String(t.get("id", ""))
	_lv = lv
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
	return true


func _look_of(lv: Node, id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _look_of_q135(lv, id)
	ValleyLife.QE("home_visits._look_of", _qt)
	return _qr


func _look_of_q135(lv: Node, id: String) -> Dictionary:
	var rest := id.trim_prefix(ID_LOOK)
	var looks: Array = (homes(lv).get(rest.get_slice(":", 0), {}) as Dictionary).get("looks", []) as Array
	var i := int(rest.get_slice(":", 1))
	return looks[i] if i >= 0 and i < looks.size() else {}


## Cloud SK: what on this piece he can read where it stands, once he has looked at it and until he has read it; "".
func _to_read(lv: Node, id: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _to_read_q135(lv, id)
	ValleyLife.QE("home_visits._to_read", _qt)
	return _qr


func _to_read_q135(lv: Node, id: String) -> String:
	var site := id.trim_prefix(ID_LOOK).get_slice(":", 0)
	var kind := plain_kind(String(_look_of(lv, id).get("kind", "")))
	return ValleyTeachers.shelf_book(lv, site + ":" + kind) if kind in (_seen(lv).get(site, []) as Array) else ""


# ------------------------------------------------------------------ the door

func card_open() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = card_open_q135()
	ValleyLife.QE("home_visits.card_open", _qt)
	return _qr


func card_open_q135() -> bool:
	return _card != null and is_instance_valid(_card) and _card.is_open()


## The card at the door: whose house, who is in, and the way in.
func knock(lv: Node, site: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = knock_q135(lv, site)
	ValleyLife.QE("home_visits.knock", _qt)
	return _qr


func knock_q135(lv: Node, site: String) -> Dictionary:
	_lv = lv
	_site = site
	var st := home_state(lv, site)
	var v := vars_of(lv, site)
	if st == "trade" or st == "shut":
		return _knock_trade(lv, site, st, v)
	var body := word({"home": "", "out": "nobody", "asleep": "night", "resting": "resting"}[st], v)
	if st == "home":
		var greets: Array = ((doc().get("homes", {}) as Dictionary)[site] as Dictionary).get("greet", []) as Array
		body = String(greets[posmod(TownLife.today(lv), greets.size())]) if not greets.is_empty() else ""
	var key: String = {"home": "go_in", "out": "go_in_empty", "asleep": "go_in_night", "resting": "go_in_resting"}[st]
	last_card = {"title": word("title", v), "subtitle": word({"home": "sub_home", "out": "sub_out", "asleep": "sub_night", "resting": "sub_resting"}[st]), "body": body,
		"facts": [{"k": word("fact_people"), "v": String(v["people"])}], "show_hints": true, "realm_material": "manuscript",
		"choices": [{"id": "go_in", "text": word(key), "enabled": true, "hint": word(key + "_hint")}, {"id": "leave", "text": word("leave"), "enabled": true, "hint": ""}]}
	return _present(lv)


func _knock_trade(lv: Node, site: String, st: String, v: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _knock_trade_q135(lv, site, st, v)
	ValleyLife.QE("home_visits._knock_trade", _qt)
	return _qr


func _knock_trade_q135(lv: Node, site: String, st: String, v: Dictionary) -> Dictionary:
	var b := business_of(lv, site)
	var tl := ValleyLife.of(lv).provider("townlife") as TownLife
	var choices: Array = [{"id": "leave", "text": word("leave"), "enabled": true, "hint": ""}]
	if st == "trade":
		choices.push_front({"id": "go_in", "text": word("go_in_trade"), "enabled": true, "hint": word("go_in_trade_hint", v)})
	last_card = {"title": String(b["name"]), "subtitle": word("sub_home" if st == "trade" else "sub_shut"),
		"body": TownModel.greeting(b, tl.crises_at(lv, String(b["sid"])), TownLife.today(lv)) if st == "trade" else word("shut", v),
		"facts": [{"k": word("fact_staff"), "v": String(v["people"])}], "show_hints": true, "realm_material": "manuscript", "choices": choices}
	return _present(lv)


## The room's spot behind the counter: {pos, yaw}, {} without one.
static func _keeper_spot(h: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _keeper_spot_q135(h)
	ValleyLife.QE("home_visits._keeper_spot", _qt)
	return _qr


static func _keeper_spot_q135(h: Dictionary) -> Dictionary:
	for lk: Dictionary in h.get("looks", []):
		if String(lk["kind"]) == "keeper":
			return lk
	return {}


## The keepers of the open trade houses near the player stand at work; one who shuts goes.
func _keep(lv: Node, at: Vector3) -> void:
	var _qt := ValleyLife.QB()
	_keep_q135(lv, at)
	ValleyLife.QE("home_visits._keep", _qt)


func _keep_q135(lv: Node, at: Vector3) -> void:
	var hs := homes(lv)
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
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _present_q135(lv)
	ValleyLife.QE("home_visits._present", _qt)
	return _qr


func _present_q135(lv: Node) -> Dictionary:
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "HomeVisitsCard"
		lv.add_child(_card)
		_card.choice_selected.connect(func(id: String) -> void: choose(_lv, id))
	_card.bind(lv.get(&"hud_orchestrator"), int(lv.get(&"local_slot")))
	return _card.present(last_card)


func choose(lv: Node, id: String) -> void:
	var _qt := ValleyLife.QB()
	choose_q135(lv, id)
	ValleyLife.QE("home_visits.choose", _qt)


func choose_q135(lv: Node, id: String) -> void:
	if card_open():
		_card.dismiss()
	if id == "go_in" and _site.begins_with(ID_TOWN):
		_step_town(lv, town_house(lv, _site.trim_prefix(ID_TOWN)), true)
	elif id == "go_in" and _site != "":
		step(lv, _site, true)
	_site = ""


## Through the doorway, in or out: the body is set down a step beyond the sill, facing on.
func step(lv: Node, site: String, inward: bool) -> void:
	var _qt := ValleyLife.QB()
	step_q135(lv, site, inward)
	ValleyLife.QE("home_visits.step", _qt)


func step_q135(lv: Node, site: String, inward: bool) -> void:
	var h: Dictionary = homes(lv).get(site, {}) as Dictionary
	if not h.is_empty():
		set_down(lv, h["door"], h["out"], inward)


static func set_down(lv: Node, door: Vector3, out: Vector3, inward: bool) -> void:
	var _qt := ValleyLife.QB()
	set_down_q135(lv, door, out, inward)
	ValleyLife.QE("home_visits.set_down", _qt)


static func set_down_q135(lv: Node, door: Vector3, out: Vector3, inward: bool) -> void:
	var w := lv.get(&"world") as ValleyWorld
	var pc := lv.get(&"player_actor") as RigActor
	if w == null or pc == null:
		return
	var to := door + out * (-STEP_IN_M if inward else STEP_OUT_M)
	if not inward:
		to.y = float(w.ground_y_at(to.x, to.z))
	w.teleport_player(pc, to + Vector3(0.0, 0.1, 0.0))
	pc.velocity = Vector3.ZERO
	var face := -out if inward else out
	pc.face_yaw = atan2(face.x, face.z)


# ------------------------------------------------------------------ the houses of the country's towns

func _design(lv: Node) -> RegionDesign:
	var _qt := ValleyLife.QB()
	var _qr: RegionDesign = _design_q135(lv)
	ValleyLife.QE("home_visits._design", _qt)
	return _qr


func _design_q135(lv: Node) -> RegionDesign:
	var w := lv.get(&"world") as ValleyWorld if lv != null else null
	return w.region.design if w != null and w.region != null else null


## The ordinary houses near `pos`: [{rec, b, door}], those no business keeps and somebody lives in: the door of an empty one is
## its sale card's, and its owner's after that (ValleyHomesCountry, ValleyHomesLife).
func _town_near(lv: Node, pos: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _town_near_q135(lv, pos)
	ValleyLife.QE("home_visits._town_near", _qt)
	return _qr


func _town_near_q135(lv: Node, pos: Vector3) -> Array:
	var out: Array = []
	var d := _design(lv)
	if d == null:
		return out
	for rec: Dictionary in d.settlement_recs:
		var c: Vector2 = rec["pos"]
		if absf(c.x - pos.x) > 260.0 or absf(c.y - pos.z) > 260.0:
			continue
		var empty := SettlementPeople.vacant_homes(rec)
		for b: Dictionary in rec["buildings"]:
			var bp: Vector2 = b["pos"]
			if String(b.get("role", "")) == "home" and not empty.has(String(b["id"])) and absf(bp.x - pos.x) < NEAR_M and absf(bp.y - pos.z) < NEAR_M and not _is_shop(lv, String(b["id"])):
				out.append(_house(lv, d, rec, b))
	return out


func _house(lv: Node, d: RegionDesign, rec: Dictionary, b: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _house_q135(lv, d, rec, b)
	ValleyLife.QE("home_visits._house", _qt)
	return _qr


func _house_q135(lv: Node, d: RegionDesign, rec: Dictionary, b: Dictionary) -> Dictionary:
	var rid := String(rec["id"])
	if not _parts.has(rid):
		var parts: Dictionary = {}
		for st: Dictionary in d.sites:
			if String(st.get("settlement", "")) == rid:
				for p: Dictionary in st.get("parts", []):
					parts[String(p["id"])] = p
		_parts[rid] = parts
	return {"rec": rec, "b": b, "door": SettlementDoors.door_of(rec, b, (_parts[rid] as Dictionary).get(String(b["id"]), {}), (lv.get(&"world") as ValleyWorld).region.sites_kit)}


func _is_shop(lv: Node, bid: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _is_shop_q135(lv, bid)
	ValleyLife.QE("home_visits._is_shop", _qt)
	return _qr


func _is_shop_q135(lv: Node, bid: String) -> bool:
	var tl := ValleyLife.of(lv).provider("townlife") as TownLife
	if tl == null:
		return false
	var towns := tl.towns(lv)
	var key := "%d:%d" % [_design(lv).get_instance_id(), towns.size()]
	if key != _shops_of:
		_shops_of = key
		_shops.clear()
		for e: Dictionary in towns:
			for z: Dictionary in e["businesses"]:
				_shops[String(z["building_id"])] = true
	return _shops.has(bid)


func town_house(lv: Node, bid: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = town_house_q135(lv, bid)
	ValleyLife.QE("home_visits.town_house", _qt)
	return _qr


func town_house_q135(lv: Node, bid: String) -> Dictionary:
	var d := _design(lv)
	if d == null:
		return {}
	for rec: Dictionary in d.settlement_recs:
		for b: Dictionary in rec["buildings"]:
			if String(b["id"]) == bid:
				return _house(lv, d, rec, b)
	return {}


func _town_candidates(lv: Node, pos: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _town_candidates_q135(lv, pos)
	ValleyLife.QE("home_visits._town_candidates", _qt)
	return _qr


func _town_candidates_q135(lv: Node, pos: Vector3) -> Array:
	var out: Array = []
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
	return out


## {name, owner, people, n} of a country house: its household from the town's cast.
func _town_vars(lv: Node, h: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _town_vars_q135(lv, h)
	ValleyLife.QE("home_visits._town_vars", _qt)
	return _qr


func _town_vars_q135(lv: Node, h: Dictionary) -> Dictionary:
	var names: Array = []
	for r: Dictionary in _cast(lv, h).get("residents", []):
		if String(r.get("home", "")) == String((h["b"] as Dictionary)["id"]):
			names.append(String(r["name"]).replace("~", "").replace("  ", " "))
	var owner := String(names[0]) if not names.is_empty() else ""
	return {"name": word("town_name", {"owner": owner}) if owner != "" else word("town_empty_name"), "owner": owner,
		"people": ", ".join(PackedStringArray(names)) if owner != "" else word("town_nobody_lives"), "n": names.size()}


func _cast(lv: Node, h: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _cast_q135(lv, h)
	ValleyLife.QE("home_visits._cast", _qt)
	return _qr


func _cast_q135(lv: Node, h: Dictionary) -> Dictionary:
	return SettlementServices.cast_of(h["rec"], _design(lv).seed_val) if h.has("rec") else {}


func knock_town(lv: Node, bid: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = knock_town_q135(lv, bid)
	ValleyLife.QE("home_visits.knock_town", _qt)
	return _qr


func knock_town_q135(lv: Node, bid: String) -> Dictionary:
	_lv = lv
	_site = ID_TOWN + bid
	var h := town_house(lv, bid)
	if h.is_empty():
		return {}
	var v := _town_vars(lv, h)
	var op: Dictionary = SettlementDoors.open_for(h["door"], TownCity.household_today(lv, h.get("rec", {}), bid, _cast(lv, h)), int(TownLife.hour_of(lv)))
	var open := bool(op["open"])
	var body := word("town_nobody_home", v)
	if open:
		var greets: Array = doc().get("town_greet", []) as Array
		body = TownModel.fill(String(greets[posmod(bid.hash() + TownLife.today(lv), greets.size())]), v) if not greets.is_empty() else ""
	elif String(op["why"]) == "night":
		body = word("night", v)
	var choices: Array = [{"id": "leave", "text": word("leave"), "enabled": true, "hint": ""}]
	if open:
		choices.push_front({"id": "go_in", "text": word("go_in"), "enabled": true, "hint": word("go_in_hint")})
	last_card = {"title": word("title", v), "subtitle": word("sub_home" if open else ("sub_night" if String(op["why"]) == "night" else "sub_out")), "body": body,
		"facts": [{"k": word("fact_people"), "v": String(v["people"])}], "show_hints": true, "realm_material": "manuscript", "choices": choices}
	return _present(lv)


func _step_town(lv: Node, h: Dictionary, inward: bool) -> void:
	var _qt := ValleyLife.QB()
	_step_town_q135(lv, h, inward)
	ValleyLife.QE("home_visits._step_town", _qt)


func _step_town_q135(lv: Node, h: Dictionary, inward: bool) -> void:
	if not h.is_empty():
		set_down(lv, (h["door"] as Dictionary)["door"], (h["door"] as Dictionary)["out_dir"], inward)


## Two things its record knows of the house: how well off it is, and how many it holds.
func look_round(lv: Node, bid: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = look_round_q135(lv, bid)
	ValleyLife.QE("home_visits.look_round", _qt)
	return _qr


func look_round_q135(lv: Node, bid: String) -> String:
	var h := town_house(lv, bid)
	if h.is_empty():
		return ""
	var v := _town_vars(lv, h)
	var tiers: Array = doc().get("town_wealth", []) as Array
	var w := clampi(int((h["rec"] as Dictionary).get("wealth", 1)), 0, tiers.size() - 1)
	var n := int(v["n"])
	last_text = (String(tiers[w]) + " " + word("town_many" if n > 3 else ("town_few" if n > 1 else ("town_one" if n == 1 else "town_none")), v)).strip_edges()
	_say(lv, last_text)
	return last_text


# ------------------------------------------------------------------ inside

## What the piece says of its people; the third one looked at in a home tells who lives there, in the journal.
func look(lv: Node, site: String, kind: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = look_q135(lv, site, kind)
	ValleyLife.QE("home_visits.look", _qt)
	return _qr


func look_q135(lv: Node, site: String, kind: String) -> String:
	last_text = TownModel.fill(look_text(site, kind), vars_of(lv, site))
	if last_text == "":
		return ""
	_say(lv, last_text)
	var seen := _seen(lv)
	if not seen.has(site):
		seen[site] = []
	var k: Array = seen[site]
	if not (kind in k):
		k.append(kind)
		if k.size() == int(doc().get("enough", 3)):
			var v := vars_of(lv, site)
			var sf: Variant = (lv.get(&"session") as Object).get(&"surfaces")
			if sf is Object and sf != null:
				last_refusal = String((sf as Object).call(&"submit", int(lv.get(&"local_slot")), &"add_journal", {"kind": &"rumour", "title": word("known_title", v), "body": word("known", v)}))
				(sf as Object).call(&"flush")
	return last_text


## site -> the kinds the slot has looked at there.
func _seen(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _seen_q135(lv)
	ValleyLife.QE("home_visits._seen", _qt)
	return _qr


func _seen_q135(lv: Node) -> Dictionary:
	var p := TownLifeLog.of(lv.get(&"session")).part(int(lv.get(&"local_slot")), PART)
	if not p.has("seen"):
		p["seen"] = {}
	return p["seen"]


## Twice a second: a player who walked in on people asleep, however he came in, wakes one, and it is a Trespass, once a
## night in each house.
func on_valley_tick(lv: Node, dt: float) -> void:
	var _qt := ValleyLife.QB()
	on_valley_tick_q135(lv, dt)
	ValleyLife.QE("home_visits.on_valley_tick", _qt)


func on_valley_tick_q135(lv: Node, dt: float) -> void:
	_acc += dt
	if _acc < 0.5:
		return
	_acc = 0.0
	var pc := lv.get(&"player_actor") as Node3D
	if pc == null or not is_instance_valid(pc):
		return
	_keep(lv, pc.global_position)
	var site := inside_of(lv, pc.global_position)
	if site == "" or home_state(lv, site) != "asleep":
		return
	for who: Dictionary in household(lv, site):
		if bool(who["asleep"]):
			var deeds := (lv.get(&"session") as Object).get(&"deeds") as ValleyDeeds
			wake(lv, site, word("woken", vars_of(lv, site)), String(who["key"]), int(deeds.ensure().person_by_key(StringName(String(who["key"])))) if deeds != null else 0)
			return


## A sleeper of `site` finds the player in the house: said, and a Trespass against them, once a night in each house.
func wake(lv: Node, site: String, said: String, key: String, pid: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = wake_q135(lv, site, said, key, pid)
	ValleyLife.QE("home_visits.wake", _qt)
	return _qr


func wake_q135(lv: Node, site: String, said: String, key: String, pid: int) -> bool:
	var p := TownLifeLog.of(lv.get(&"session")).part(int(lv.get(&"local_slot")), PART)
	if not p.has("woken"):
		p["woken"] = {}
	var night := floori((TownLife.now_min(lv) - 720.0) / 1440.0)      # a night runs from noon to noon
	if int((p["woken"] as Dictionary).get(site, -1)) == night:
		return false
	(p["woken"] as Dictionary)[site] = night
	_say(lv, said)
	var deeds := (lv.get(&"session") as Object).get(&"deeds") as ValleyDeeds
	var pc := lv.get(&"player_actor") as Node3D
	if deeds == null or pc == null:
		return false
	deeds.record(int(lv.get(&"local_slot")), &"Trespass", {"victim_key": key, "pos": pc.global_position,
		"observers": [{"id": pid, "key": key, "pos": pc.global_position + Vector3(0.0, 1.2, 0.0), "facing": Vector3.FORWARD,
			"awake": true, "activity": "asleep", "phase": "at"}] if pid != 0 else []})
	return true


func _say(lv: Node, text: String) -> void:
	var _qt := ValleyLife.QB()
	_say_q135(lv, text)
	ValleyLife.QE("home_visits._say", _qt)


func _say_q135(lv: Node, text: String) -> void:
	var hud: Variant = lv.get(&"hud")
	if text != "" and hud is Object and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", text)

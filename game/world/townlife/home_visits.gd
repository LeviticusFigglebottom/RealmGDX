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
const ID_FOLK := "home_folk:"       # one of a home's people under their own roof, by building id and resident id
const ID_THING := "home_thing:"     # one of a home's own things (HomeThings), by building id and slot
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
var _shops: Dictionary = {}    # building id -> its kind: a business keeps it (TownLife answers there)
var _shops_of := ""
var things := HomeThings.new()
var _thing := ""               # the thing whose card is open: "<building id>:<slot>"


static func doc() -> Dictionary:
	if _doc.is_empty():
		var raw: Variant = _ThemeData.load_json("towns/home_words.json")
		_doc = (raw as Dictionary) if raw is Dictionary else {}
	return _doc


static func word(key: String, v: Dictionary = {}) -> String:
	return TownModel.fill(String((doc().get("words", {}) as Dictionary).get(key, "")), v)


## A piece's kind as the words know it: every sort of bed is a bed (`same`).
static func entry(site: String) -> Dictionary:
	return (doc().get("homes", {}) as Dictionary).get(site, (doc().get("trades", {}) as Dictionary).get(site, {})) as Dictionary


static func trade_of(site: String) -> String:
	return String(((doc().get("trades", {}) as Dictionary).get(site, {}) as Dictionary).get("kind", ""))


static func plain_kind(kind: String) -> String:
	return String((doc().get("same", {}) as Dictionary).get(kind, kind))


## The words for piece `kind` in the home `site`: its own there, else the piece's anywhere, "" for a piece with none.
static func look_text(site: String, kind: String) -> String:
	var k := plain_kind(kind)
	var own: Dictionary = entry(site).get("looks", {}) as Dictionary
	return String(own.get(k, (doc().get("looks", {}) as Dictionary).get(k, "")))


## "home" (somebody is in and awake), "asleep" (everybody who is in sleeps, by night), "resting" (the same by day: the baker
## who was up at three) or "out", from the residents' `[zone, asleep]`.
static func state_of(people: Array, night := true) -> String:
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
	h["centre"] = st["pos"]
	h["half"] = (st["half"] as Vector2) if (int(st["rot"]) & 1) == 0 or (st["half"] as Vector2).x < (st["half"] as Vector2).y else Vector2((st["half"] as Vector2).y, (st["half"] as Vector2).x)


func _residents(lv: Node) -> ValleyResidents:
	var d: Variant = lv.get(&"ai_director") if lv != null else null
	return (d as Object).get(&"residents") as ValleyResidents if d is Object and is_instance_valid(d) else null


## The household of `site`: [{key, name, zone, asleep}], in the residents' order.
func household(lv: Node, site: String) -> Array:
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
	var kind := trade_of(site)
	var tl := ValleyLife.of(lv).provider("townlife") as TownLife if kind != "" else null
	return tl.business(lv, "%s:%s" % [TownLife.VALLEY_SID, kind]) if tl != null else {}


## "home", "asleep", "resting" or "out"; a trade house is "trade" while it is open, else "shut".
func home_state(lv: Node, site: String) -> String:
	var b := business_of(lv, site)
	if not b.is_empty():
		return "trade" if (ValleyLife.of(lv).provider("townlife") as TownLife).is_open_now(lv, b) else "shut"
	return state_of(household(lv, site).map(func(p: Dictionary) -> Array: return [p["zone"], p["asleep"]]), is_night(TownLife.hour_of(lv)))


## The hours in which a stranger in the house is a trespasser (SettlementDoors' own night, the country's).
static func is_night(hour: float) -> bool:
	var c := SettlementDoors.cfg()
	return hour < float(c.get("day_from", 6)) or hour >= float(c.get("night_from", 21))


func vars_of(lv: Node, site: String) -> Dictionary:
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
	var hs := homes(lv)
	var near := ""
	for site: String in hs.keys():
		if p.y - (hs[site]["door"] as Vector3).y < -FLOOR_H_M * 2.0:
			continue               # under the house, not in it (the council's chamber)
		if near == "" and not hs[site].has("floor") and not hs[site].has("open") and HouseFloor.nears(hs[site], p):
			HouseFloor.read(lv, hs[site])        # as he comes near, one house at a time
			near = site if hs[site].has("reading") or hs[site].has("floor") else ""
		if within(hs[site], p):
			return site
	return ""


## `p` stands within the walls of the house `h` ({door, out, looks, centre, half}): on its floor. Until that is read he is in none; a
## house that did not close when it was read (an open smithy) is asked by its plot, and nobody is a trespasser there.
static func within(h: Dictionary, p: Vector3) -> bool:
	if h.has("floor"):
		return HouseFloor.holds(h, p)
	return int(h.get("reads", 0)) > 0 and by_plot(h, p)


## `p` stands on the plot of `h` or a metre beside it, or by one of its pieces, wall or no wall.
static func by_plot(h: Dictionary, p: Vector3) -> bool:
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

## Tests only: the keeper goes before the piece he looks at, as before.
static var planted_keeper_first := false
## Tests only: the keeper is hidden by the piece they stand behind, as a fire is by the door before it (InteractPick 7).
static var planted_hidden := false
static var planted_no_book := false      # tests: a book on a counter counts for nothing
static var planted_behind := false       # tests: a piece behind the counter takes the key from the keeper there


## How far off the middle of his view `at` is, in degrees, seen from `pos`.
static func _off_view(at: Vector3, pos: Vector3, fwd: Vector3) -> float:
	var to := Vector2(at.x - pos.x, at.z - pos.z)
	return rad_to_deg(absf(to.angle_to(Vector2(fwd.x, fwd.z)))) if to.length() > 0.05 else 180.0


## Whether the piece `lk` that he looks straight at has the key before the keeper at `kp`: when it is nearer the middle of his
## view; in one line it is the keeper he looks in the face, and half a step aside gives the piece. Only over a counter, the keeper behind it and in his view, does the keeper go first, unless a book lies there to be read.
func _before_keeper(lv: Node, site: String, lk: Dictionary, kp: Vector3, pos: Vector3, fwd: Vector3) -> bool:
	var lp: Vector3 = lk["pos"]
	var piece := _off_view(lp, pos, fwd)
	var keeper := _off_view(kp, pos, fwd)
	if planted_keeper_first or piece > InteractPick.LOOK_DEG:
		return false
	if _is_over(lv, site, lk, kp, pos, fwd):
		return false
	return piece < keeper - InteractPick.SAME_LINE_DEG


## Whether he looks at the keeper at `kp` over the piece `lk`: a counter in his view, nearer than they are, with no book to be read on it.
func _is_over(lv: Node, site: String, lk: Dictionary, kp: Vector3, pos: Vector3, fwd: Vector3) -> bool:
	var lp: Vector3 = lk["pos"]
	var kind := plain_kind(String(lk["kind"]))
	return kind == "counter" and _off_view(lp, pos, fwd) <= InteractPick.LOOK_DEG and _off_view(kp, pos, fwd) <= InteractPick.LOOK_DEG \
		and Vector2(lp.x - pos.x, lp.z - pos.z).length() < Vector2(kp.x - pos.x, kp.z - pos.z).length() \
		and (planted_no_book or ValleyTeachers.shelf_book(lv, site + ":" + kind) == "")


func interact_candidates(lv: Node, pos: Vector3, fwd: Vector3) -> Array:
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
	var kp: Vector3 = _keeper_spot(h)["pos"] if _at_work.has(here) else Vector3.INF
	var at_piece := false
	var counter_m := INF                 # how far the counter is over which he looks at the keeper, and how far off the middle of his view: what stands
	var counter_off := INF               # behind it (the smith's tub) gives way as it does, unless he looks at that rather than at the counter
	for lk: Dictionary in looks:
		if kp.is_finite() and not planted_behind and _is_over(lv, here, lk, kp, pos, fwd):
			counter_m = Vector2(lk["pos"].x - pos.x, lk["pos"].z - pos.z).length()
			counter_off = _off_view(lk["pos"], pos, fwd)
	var gives_way: Array[int] = []       # pieces in his view, the keeper more so: a person is seen over what they stand behind
	for i in looks.size():
		var lp: Vector3 = looks[i]["pos"]
		if absf(lp.y - pos.y) < FLOOR_H_M and Vector2(lp.x - pos.x, lp.z - pos.z).length() <= LOOK_REACH_M and look_text(here, String(looks[i]["kind"])) != "":
			out.append({"id": "%s%s:%d" % [ID_LOOK, here, i], "piece": plain_kind(String(looks[i]["kind"])), "pos": Vector3(lp.x, pos.y, lp.z), "reach": LOOK_REACH_M, "fixed": true,
				"bias_deg": NEAR_BIAS_DEG * (1.0 - Vector2(lp.x - pos.x, lp.z - pos.z).length() / LOOK_REACH_M)})
			var hidden := Vector2(lp.x - pos.x, lp.z - pos.z).length() > counter_m and _off_view(lp, pos, fwd) > counter_off
			if kp.is_finite() and not hidden and _before_keeper(lv, here, looks[i], kp, pos, fwd):
				at_piece = true
			elif kp.is_finite() and _off_view(kp, pos, fwd) <= InteractPick.LOOK_DEG and _off_view(lp, pos, fwd) <= InteractPick.LOOK_DEG:
				gives_way.append(out.size() - 1)
	if _at_work.has(here):
		if not at_piece and not planted_hidden:
			for i in range(gives_way.size() - 1, -1, -1):
				out.remove_at(gives_way[i])
		out.append({"id": ID_KEEPER + here, "pos": Vector3(kp.x, pos.y, kp.z), "reach": KEEPER_REACH_M, "fixed": true, "person": true,
			"bias_deg": 0.0 if at_piece else NEAR_BIAS_DEG})
	var dp := (h["door"] as Vector3) - (h["out"] as Vector3) * 0.3
	if Vector2(dp.x - pos.x, dp.z - pos.z).length() <= OUT_REACH_M:
		out.append({"id": ID_OUT + here, "pos": Vector3(dp.x, pos.y, dp.z), "reach": OUT_REACH_M, "fixed": true, "bias_deg": OUT_BIAS_DEG})
	return out


func interact_prompt(lv: Node, t: Dictionary) -> String:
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
		var act := act_of(lv, id.trim_prefix(ID_LOOK).get_slice(":", 0), kind)
		if not act.is_empty():
			return "[@interact] " + String(act["prompt"])
		return word("prompt_look", {"piece": String((doc().get("pieces", {}) as Dictionary).get(kind, kind.replace("_", " ")))})
	if id.begins_with(ID_TOWN):
		return word("prompt_knock", _town_vars(lv, town_house(lv, id.trim_prefix(ID_TOWN))))
	if id.begins_with(ID_FOLK):
		return HomeThings.word("prompt_folk", {"who": String(((things.folk().get(_folk_of(id)[0], {}) as Dictionary).get(_folk_of(id)[1], {}) as Dictionary).get("name", ""))})
	if id.begins_with(ID_THING):
		var of := _thing_of(id)
		return HomeThings.word("prompt", {"thing": String((things.things_of(of[0]).get(of[1], {}) as Dictionary).get("name", ""))})
	if id.begins_with(ID_ROUND):
		return word("prompt_round")
	return word("prompt_out") if id.begins_with(ID_OUT) or id.begins_with(ID_TOWN_OUT) else ""


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var id := String(t.get("id", ""))
	_lv = lv
	if id.begins_with(ID_KNOCK):
		knock(lv, id.trim_prefix(ID_KNOCK))
	elif id.begins_with(ID_LOOK) and _to_read(lv, id) != "":
		ValleyTeachers.open_book(lv, _to_read(lv, id), true)
	elif id.begins_with(ID_LOOK) and not act_of(lv, id.trim_prefix(ID_LOOK).get_slice(":", 0), plain_kind(String(_look_of(lv, id).get("kind", "")))).is_empty():
		do_act(lv, id.trim_prefix(ID_LOOK).get_slice(":", 0), plain_kind(String(_look_of(lv, id).get("kind", ""))))
	elif id.begins_with(ID_LOOK):
		look(lv, id.trim_prefix(ID_LOOK).get_slice(":", 0), plain_kind(String(_look_of(lv, id).get("kind", ""))))
	elif id.begins_with(ID_KEEPER):
		(ValleyLife.of(lv).provider("townlife") as TownLife).open_card(lv, business_of(lv, id.trim_prefix(ID_KEEPER)))
	elif id.begins_with(ID_OUT):
		step(lv, id.trim_prefix(ID_OUT), false)
	elif id.begins_with(ID_TOWN):
		knock_town(lv, id.trim_prefix(ID_TOWN))
	elif id.begins_with(ID_FOLK):
		speak_to(lv, _folk_of(id)[0], _folk_of(id)[1])
	elif id.begins_with(ID_THING):
		look_thing(lv, _thing_of(id)[0], _thing_of(id)[1])
	elif id.begins_with(ID_ROUND):
		look_round(lv, id.trim_prefix(ID_ROUND))
	elif id.begins_with(ID_TOWN_OUT):
		_step_town(lv, town_house(lv, id.trim_prefix(ID_TOWN_OUT)), false)
	else:
		return false
	return true


func _look_of(lv: Node, id: String) -> Dictionary:
	var rest := id.trim_prefix(ID_LOOK)
	var looks: Array = (homes(lv).get(rest.get_slice(":", 0), {}) as Dictionary).get("looks", []) as Array
	var i := int(rest.get_slice(":", 1))
	return looks[i] if i >= 0 and i < looks.size() else {}


## Cloud SK: what on this piece he can read where it stands, once he has looked at it and until he has read it; "".
func _to_read(lv: Node, id: String) -> String:
	var site := id.trim_prefix(ID_LOOK).get_slice(":", 0)
	var kind := plain_kind(String(_look_of(lv, id).get("kind", "")))
	return ValleyTeachers.shelf_book(lv, site + ":" + kind) if kind in (_seen(lv).get(site, []) as Array) else ""


# ------------------------------------------------------------------ the door

func card_open() -> bool:
	return _card != null and is_instance_valid(_card) and _card.is_open()


## The card at the door: whose house, who is in, and the way in.
func knock(lv: Node, site: String) -> Dictionary:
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
	for lk: Dictionary in h.get("looks", []):
		if String(lk["kind"]) == "keeper":
			return lk
	return {}


## The keepers of the open trade houses near the player stand at work; one who shuts goes.
func _keep(lv: Node, at: Vector3) -> void:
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
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "HomeVisitsCard"
		lv.add_child(_card)
		_card.choice_selected.connect(func(id: String) -> void: choose(_lv, id))
	_card.bind(lv.get(&"hud_orchestrator"), int(lv.get(&"local_slot")))
	return _card.present(last_card)


func choose(lv: Node, id: String) -> void:
	if card_open():
		_card.dismiss()
	if id == "lend_a_hand" and _thing != "":
		lend_a_hand(lv, _thing.get_slice(":", 0), _thing.get_slice(":", 1))
	_thing = ""
	if id == "go_in" and _site.begins_with(ID_TOWN):
		_step_town(lv, town_house(lv, _site.trim_prefix(ID_TOWN)), true)
	elif id == "go_in" and _site != "":
		step(lv, _site, true)
	_site = ""


## Through the doorway, in or out: the body is set down a step beyond the sill, facing on.
func step(lv: Node, site: String, inward: bool) -> void:
	var h: Dictionary = homes(lv).get(site, {}) as Dictionary
	if not h.is_empty():
		set_down(lv, h["door"], h["out"], inward)


static func set_down(lv: Node, door: Vector3, out: Vector3, inward: bool) -> void:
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
	var w := lv.get(&"world") as ValleyWorld if lv != null else null
	return w.region.design if w != null and w.region != null else null


## The ordinary houses near `pos`: [{rec, b, door}], those no business keeps and somebody lives in: the door of an empty one is
## its sale card's, and its owner's after that (ValleyHomesCountry, ValleyHomesLife).
func _town_near(lv: Node, pos: Vector3) -> Array:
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
				_shops[String(z["building_id"])] = String(z["kind"])
	return _shops.has(bid)


func town_house(lv: Node, bid: String) -> Dictionary:
	var d := _design(lv)
	if d == null:
		return {}
	for rec: Dictionary in d.settlement_recs:
		for b: Dictionary in rec["buildings"]:
			if String(b["id"]) == bid:
				return _house(lv, d, rec, b)
	return {}


func _town_candidates(lv: Node, pos: Vector3) -> Array:
	var out: Array = []
	for w: Dictionary in things.folk_near(pos):
		var wp: Vector3 = w["at"]
		out.append({"id": "%s%s:%s" % [ID_FOLK, w["bid"], w["id"]], "pos": Vector3(wp.x, pos.y, wp.z), "reach": KEEPER_REACH_M, "fixed": true, "person": true})
	for t: Dictionary in things.near(pos):
		var tp: Vector3 = t["at"]
		out.append({"id": "%s%s:%s" % [ID_THING, t["bid"], t["slot"]], "pos": Vector3(tp.x, pos.y, tp.z), "reach": HomeThings.REACH_M, "fixed": true,
			"bias_deg": NEAR_BIAS_DEG * (1.0 - Vector2(tp.x - pos.x, tp.z - pos.z).length() / HomeThings.REACH_M)})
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
	var names: Array = []
	for r: Dictionary in _cast(lv, h).get("residents", []):
		if String(r.get("home", "")) == String((h["b"] as Dictionary)["id"]):
			names.append(String(r["name"]).replace("~", "").replace("  ", " "))
	var owner := String(names[0]) if not names.is_empty() else ""
	return {"name": word("town_name", {"owner": owner}) if owner != "" else word("town_empty_name"), "owner": owner,
		"people": ", ".join(PackedStringArray(names)) if owner != "" else word("town_nobody_lives"), "n": names.size()}


func _cast(lv: Node, h: Dictionary) -> Dictionary:
	return SettlementServices.cast_of(h["rec"], _design(lv).seed_val) if h.has("rec") else {}


## Whether somebody of the country house `h` would open to a stranger now, and why: {open, why}. The one place that knows it: the card at the
## door and the door's leaf (HouseDoors) both ask here, so that they never say two things.
func answers(lv: Node, h: Dictionary) -> Dictionary:
	var op: Dictionary = SettlementDoors.open_for(h["door"], TownCity.household_today(lv, h.get("rec", {}), String((h["b"] as Dictionary)["id"]), _cast(lv, h)), int(TownLife.hour_of(lv)))
	if not bool(op["open"]) and String(op["why"]) != "night" and _somebody_in(lv, h):      # (the rain keeps them in whatever their day said)
		return op.merged({"open": true}, true)
	return op


func knock_town(lv: Node, bid: String) -> Dictionary:
	_lv = lv
	_site = ID_TOWN + bid
	var h := town_house(lv, bid)
	if h.is_empty():
		return {}
	var v := _town_vars(lv, h)
	var op := answers(lv, h)
	var open := bool(op["open"])
	var body := word("town_nobody_home", v)
	if open:
		var greets: Array = doc().get("town_greet", []) as Array
		body = TownModel.fill(String(greets[posmod(bid.hash() + TownLife.today(lv), greets.size())]), v) if not greets.is_empty() else ""
		if HomeThings.helped(lv).has(bid):             # he lent a hand here once: that is what they say from then on
			var r := HouseRecipe.of(h["rec"], h["b"], _cast(lv, h))
			body = TownModel.fill(String((r.get("act", {}) as Dictionary).get("again", body)), _thing_vars(r, v))
	elif String(op["why"]) == "night":
		body = word("night", v)
	var choices: Array = [{"id": "leave", "text": word("leave"), "enabled": true, "hint": ""}]
	if open:
		choices.push_front({"id": "go_in", "text": word("go_in"), "enabled": true, "hint": word("go_in_hint")})
	last_card = {"title": word("title", v), "subtitle": word("sub_home" if open else ("sub_night" if String(op["why"]) == "night" else "sub_out")), "body": body,
		"facts": [{"k": word("fact_people"), "v": String(v["people"])}], "show_hints": true, "realm_material": "manuscript", "choices": choices}
	return _present(lv)


func _step_town(lv: Node, h: Dictionary, inward: bool) -> void:
	if not h.is_empty():
		set_down(lv, (h["door"] as Dictionary)["door"], (h["door"] as Dictionary)["out_dir"], inward)
		if not inward:
			before_steps(lv, (h["door"] as Dictionary)["outside"])


## Out of a house that may stand on piles: down its own steps, not under its deck (SettlementDoors' `outside`).
static func before_steps(lv: Node, outside: Vector3) -> void:
	var w := lv.get(&"world") as ValleyWorld
	var pc := lv.get(&"player_actor") as RigActor
	if w != null and pc != null:
		w.teleport_player(pc, Vector3(outside.x, float(w.ground_y_at(outside.x, outside.z)) + 0.1, outside.z))


## Two things its record knows of the house: how well off it is, and how many it holds.
func look_round(lv: Node, bid: String) -> String:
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


# ------------------------------------------------------------------ a home's own things (HomeThings, HouseRecipe)

## The homes near `pos` whose people have a recipe, nearest first, those a business took among them.
func _with_things(lv: Node, pos: Vector3) -> Array:
	var out: Array = []
	var d := _design(lv)
	if d == null or d.country_rev < RegionSwitch.TOWNED:
		return out
	for rec: Dictionary in d.settlement_recs:
		var c: Vector2 = rec["pos"]
		if absf(c.x - pos.x) > 260.0 or absf(c.y - pos.z) > 260.0:
			continue
		var empty := SettlementPeople.vacant_homes(rec)
		for b: Dictionary in rec["buildings"]:
			var bp: Vector2 = b["pos"]
			if b.has(HouseRecipe.ODD) and String(b.get("role", "")) == "home" and not empty.has(String(b["id"])) and bp.distance_to(Vector2(pos.x, pos.z)) < HomeThings.DROP_M:
				var h := _house(lv, d, rec, b)
				h["cast"] = _cast(lv, h)
				h["kind"] = _kind_in(lv, String(b["id"]))
				out.append(h)
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return (x["b"]["pos"] as Vector2).distance_squared_to(Vector2(pos.x, pos.z)) < (y["b"]["pos"] as Vector2).distance_squared_to(Vector2(pos.x, pos.z)))
	return out


## The kind of business that keeps the house, "" for none.
func _kind_in(lv: Node, bid: String) -> String:
	return String(_shops[bid]) if _is_shop(lv, bid) else ""


static func _thing_of(id: String) -> PackedStringArray:
	return id.trim_prefix(ID_THING).split(":")


static func _folk_of(id: String) -> PackedStringArray:
	return id.trim_prefix(ID_FOLK).split(":", true, 1)


## Spoken to at home: the head of the house has the work and what it offers, the others a word of their own.
func speak_to(lv: Node, bid: String, who: String) -> String:
	_lv = lv
	var r := things.recipe_of(bid)
	var p: Dictionary = (things.folk().get(bid, {}) as Dictionary).get(who, {})
	if p.is_empty():
		return ""
	var slot := String((r.get("act", {}) as Dictionary).get("slot", ""))
	if bool(p["head"]) and not things.act_at(bid, slot).is_empty():
		return look_thing(lv, bid, slot)
	var says: Array = HouseRecipe.table()["says"]
	last_text = TownModel.fill(String(says[posmod(who.hash() + TownLife.today(lv), says.size())]), {"who": String(p["name"]), "keeper": String(_thing_vars(r, {})["keeper"])})
	_say(lv, last_text)
	return last_text


static func _thing_vars(r: Dictionary, v: Dictionary) -> Dictionary:
	var name := String((r.get("keeper", {}) as Dictionary).get("name", v.get("owner", ""))).replace("~", "").replace("  ", " ")
	return v.merged({"keeper": name}, true)


## Whether anybody of a home that has things of its own is in now, by themselves and not by the plan.
func _somebody_in(lv: Node, h: Dictionary) -> bool:
	var b: Dictionary = h["b"]
	return b.has(HouseRecipe.ODD) and (_cast(lv, h).get("residents", []) as Array).any(func(r: Dictionary) -> bool:
		return String(r.get("home", "")) == String(b["id"]) and HomeThings.is_in(lv, h["rec"], _cast(lv, h), String(b["id"]), r))


## Whether the head of the house is in and up, by their own day.
func _keeper_in(lv: Node, h: Dictionary, r: Dictionary) -> bool:
	var k: Dictionary = r.get("keeper", {})
	return not k.is_empty() and HomeThings.is_in(lv, h["rec"], _cast(lv, h), String((h["b"] as Dictionary)["id"]), k)


## What the thing says; where the home has its one thing to do, a card that offers it.
func look_thing(lv: Node, bid: String, slot: String) -> String:
	_lv = lv
	var h := town_house(lv, bid)
	var t: Dictionary = things.things_of(bid).get(slot, {})
	if h.is_empty() or t.is_empty():
		return ""
	var r := things.recipe_of(bid)
	var v := _thing_vars(r, _town_vars(lv, h))
	last_text = TownModel.fill(String(t["look"]), v)
	var a := things.act_at(bid, slot)
	if a.is_empty() or _is_shop(lv, bid):            # (a business has its own card, and its own things to do)
		_say(lv, last_text)
		return last_text
	var here := _keeper_in(lv, h, r)
	var today := int(HomeThings.helped(lv).get(bid, -1)) == TownLife.today(lv)
	_thing = "%s:%s" % [bid, slot]
	_site = ""
	last_card = {"title": String(t["name"]).left(1).to_upper() + String(t["name"]).substr(1), "subtitle": String(v["name"]), "body": last_text + ("" if here else "\n" + HomeThings.word("not_now", v)),
		"facts": [{"k": word("fact_people"), "v": String(v["people"])}], "show_hints": true, "realm_material": "manuscript",
		"choices": [{"id": "lend_a_hand", "text": TownModel.fill(String(a["text"]), v), "enabled": here and not today, "hint": HomeThings.word("done_today") if today else String(a["hint"])},
			{"id": "leave", "text": HomeThings.word("leave"), "enabled": true, "hint": ""}]}
	_present(lv)
	return last_text


## The one small thing to do in this home: it takes its minutes, and they know him by it at the door from then on.
func lend_a_hand(lv: Node, bid: String, slot: String) -> bool:
	var h := town_house(lv, bid)
	var a := things.act_at(bid, slot)
	var r := things.recipe_of(bid)
	if h.is_empty() or a.is_empty() or _is_shop(lv, bid) or not _keeper_in(lv, h, r) or int(HomeThings.helped(lv).get(bid, -1)) == TownLife.today(lv):
		return false
	HomeThings.helped(lv)[bid] = TownLife.today(lv)
	var tl := ValleyLife.of(lv).provider("townlife") as TownLife
	if tl != null:
		tl._pass_time(lv, int(a["minutes"]))
	last_text = TownModel.fill(String(a["done"]), _thing_vars(r, _town_vars(lv, h)))
	_say(lv, last_text)
	return true


# ------------------------------------------------------------------ inside

## What the piece says of its people; the third one looked at in a home tells who lives there, in the journal.
func look(lv: Node, site: String, kind: String) -> String:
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


## What can be done with a piece of a finely worked house, once he has looked at it: {do: "take" | "warm", prompt, said, again}; {} for none.
func act_of(lv: Node, site: String, kind: String) -> Dictionary:
	var s := lv.get(&"session") as Object
	if s == null or RoomsSwitch.for_home({"trade": trade_of(site)}) == RoomsSwitch.OLD or not (kind in (_seen(lv).get(site, []) as Array)):
		return {}
	return (entry(site).get("acts", {}) as Dictionary).get(kind, {}) as Dictionary


## Takes the loaf that is there for whoever is hungry (one a day), or warms himself at the oven's mouth for half an hour.
func do_act(lv: Node, site: String, kind: String) -> Dictionary:
	var act := act_of(lv, site, kind)
	var s := lv.get(&"session") as Object
	var slot := int(lv.get(&"local_slot"))
	var ok := false
	var why := "again"
	match String(act.get("do", "")):
		"take":
			var p := TownLifeLog.of(s).part(slot, PART)
			if not p.has("took"):
				p["took"] = {}
			var took: Dictionary = p["took"]
			var today := int((s.get(&"deeds") as ValleyDeeds).store.tick) / 1440
			var pg := PlayerGear.of(s, slot)
			if int(took.get(site + ":" + kind, -1)) != today and pg != null:
				var led := pg.ledger
				var it := GearMaker.make(led.data, String(act["thing"]), GearMaker.context(s, int(led.slot_state(slot).get("person_id", 0)), "middling", today * 8 + 5))
				ok = it != null and bool(pg.take_new(it, false).get("ok", false))
				why = "full"
				if ok:
					took[site + ":" + kind] = today
		"warm":
			ValleyOrientation.pass_minutes(lv, int(act["minutes"]))
			var sf := s.get(&"surfaces") as ValleySurfaces
			sf.needs.warm_and_dry(slot)
			s.get(&"needs").warm_and_dry(slot)
			ok = true
	last_text = String(act.get("said" if ok else why, ""))
	_say(lv, last_text)
	return {"ok": ok, "line": last_text}


## site -> the kinds the slot has looked at there.
func _seen(lv: Node) -> Dictionary:
	var p := TownLifeLog.of(lv.get(&"session")).part(int(lv.get(&"local_slot")), PART)
	if not p.has("seen"):
		p["seen"] = {}
	return p["seen"]


## Twice a second: a player who walked in on people asleep, however he came in, wakes one, and it is a Trespass, once a
## night in each house.
func on_valley_tick(lv: Node, dt: float) -> void:
	_acc += dt
	if _acc < 0.5:
		return
	_acc = 0.0
	var pc := lv.get(&"player_actor") as Node3D
	if pc == null or not is_instance_valid(pc):
		return
	_keep(lv, pc.global_position)
	things.sync(lv, pc.global_position, _with_things(lv, pc.global_position))
	things.sync_folk(lv, pc.global_position)
	var site := inside_of(lv, pc.global_position)
	if site == "" or not (homes(lv)[site] as Dictionary).has("floor") or home_state(lv, site) != "asleep":
		return
	for who: Dictionary in household(lv, site):
		if bool(who["asleep"]):
			var deeds := (lv.get(&"session") as Object).get(&"deeds") as ValleyDeeds
			wake(lv, site, word("woken", vars_of(lv, site)), String(who["key"]), int(deeds.ensure().person_by_key(StringName(String(who["key"])))) if deeds != null else 0)
			return


## A sleeper of `site` finds the player in the house: said, and a Trespass against them, once a night in each house.
func wake(lv: Node, site: String, said: String, key: String, pid: int) -> bool:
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
	var hud: Variant = lv.get(&"hud")
	if text != "" and hud is Object and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", text)

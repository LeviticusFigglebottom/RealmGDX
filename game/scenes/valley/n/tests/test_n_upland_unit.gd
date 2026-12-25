extends SceneTree
## Lane N (docs/cloud/n/reach/second_plot.md): a second plot, above Halungard, its rules (ValleyUpland); the bound on real
## sessions and their Chronicle, without a walked valley (~2 min).
##   NAME     the village a traveller stands in and the town the carts name are one: Halungard
##   FIRST    nobody sells to him before his strip is carried by a hand who is paid; what is missing is said
##   CARD     a button that is shut does nothing; buying, hiring, taking, selling and the wage keep purse and pack in step
##   WOOD     the pines and not the axe bound a month; the stack ends too
##   AWAY     he never comes: the hand asks, leaves within sixteen days; the pines are let away after a warning, and that is all
##            he can lose; a till that holds the wage pays it
##   FATE     a host, thieves, a new lord and a dearth in the Chronicle's record of the place each do what the note says, once
##   LIVE     the Chronicle's own record of a town is what does it: worlds are run on until a lord changes, a host comes and the
##            bread fails somewhere, and that town's word (standing for Halungard) says so
##   KNOWN    visits, wishes granted and bread in a dearth make him known; a hand who left unpaid undoes some of it
##   ROAD     what he did up there comes home with him, coin and goods, once; a stop on the way does not spend it twice
##   SAVE     the record goes through the save and back, byte for byte; who never heard of it keeps his old bytes
##   DATA     every word the code asks for is there
##   BOUND    sixty days on three worlds, a hand on the strip, coin on Tessa's cart, the pines by each of the three orders:
##            with his own work and stall beside it no more than twice an honest day (HONEST_DAY_CP)
##   PLANTED  each of these caught: a wood without end, a host that takes nothing, half a day in a save, a hand without
##            traits in a save, a wood and stalls without end
## Exit code = failures. Run: godot --headless --path game --script res://scenes/valley/n/tests/test_n_upland_unit.gd

const HONEST_DAY_CP := 166       # test_n_mixed_week_e2e
## His own work and his own stall together, days 20 to 30 of a lived month without hands (docs month.md: 1711 for ten days). The first
## draft of BOUND added the stall's 90 to the fresh hand's 166 and read 363: that counts the stall twice, for by then the stalls are
## full of what he sells himself. test_n_month_e2e MO10 bounds the same sum as lived.
const OWN_DAY_CP := 171
const DAYS := 60
const SEEDS := [1, 11, 77]

var _passed := 0
var _failed := 0


class Host extends Node:
	var session: ValleySession = null
	var world: Object = null
	var local_slot := 0
	var living_clock: Object = null


func _initialize() -> void:
	_run()
	print("test_n_upland_unit: %d passed, %d failed" % [_passed, _failed])
	quit(_failed)


func _ok(gate: String, label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
	print("  [%s] %s :: %s%s" % ["PASS" if cond else "FAIL", gate, label, (" -- " + detail) if detail != "" else ""])


const STEADY := [10, 20, 60, -30, 0, 10, 50, 0]        # bold kind honest greedy pious ambitious loyal hot
const TIMID := [-50, 20, 60, -30, 0, 10, 50, 0]


static func who(traits: Array, key := "hh7_m0") -> Dictionary:
	return {"key": key, "name": "Aud Stenn", "first": "Aud", "sex": "f", "age_band": "adult", "traits": traits}


static func owned(traits: Array = STEADY, order := "stack") -> Dictionary:
	var r := ValleyUpland.new_record()
	r.merge({"bought": 1, "heard": 1, "order": order, "owner": "9", "reeve": "Old Torv", "folk": ["Sigrun Aske", "Bera Holt"], "hand": ValleyUpland.new_hand(who(traits))}, true)
	return r


static func ctx_of(rec: Dictionary, purse := 500, goods := {}) -> Dictionary:
	return {"slot": 0, "day": 40, "where": "there", "purse": purse, "goods": goods.duplicate(), "miss": [], "board": {"timber": 10000, "grain": 14000}, "glut": {}, "band": 4.0, "besieged": false,
		"famine": false, "owner": "9", "rec": rec, "coin_d": 0, "goods_d": {}, "carried_n": 0, "reeve": "Old Torv", "folk": ["Sigrun Aske", "Bera Holt"], "seekers": [who(STEADY), who(TIMID, "hh8_m0")]}


## Days of the pines: `env_of`: Callable(d) -> Dictionary over the defaults, `each`: Callable(rec, d). [rec, [[day, word], ...]].
static func days_of(rec: Dictionary, days: int, env_of: Callable, each: Callable, live: Callable) -> Array:
	var evs: Array = []
	for d in range(1, days + 1):
		var env := {"besieged": false, "famine": false, "owner": "9",
			"chance": func(salt: int, p: float) -> bool: return RealmRng.draw_chance(3, 5, ValleyLand.STREAM, d, salt, p),
			"draw": func(_s: int, lo: int, _hi: int) -> int: return lo,
			"sell": func(n: int, coin: int) -> Dictionary: return {"sold": mini(n, coin / 10), "sum": mini(n, coin / 10) * 10}}
		env.merge(env_of.call(d), true)
		for e: Array in live.call(rec, env):
			evs.append([d, String(e[0]), e[1]])
		each.call(rec, d)
	return [rec, evs]


## The number `key` of the first event `what`, -1 for none.
static func told(evs: Array, what: String, key := "n") -> int:
	for e: Array in evs:
		if String(e[1]) == what:
			return int((e[2] as Dictionary).get(key, -1))
	return -1


static func day_of(evs: Array, what: String) -> int:
	for e: Array in evs:
		if String(e[1]) == what:
			return int(e[0])
	return -1


static func paid(rec: Dictionary, _d: int) -> void:
	if not (rec["hand"] as Dictionary).is_empty():
		rec["hand"]["since"] = 0


func _first() -> void:
	var nm := func(_k: String) -> String: return "Wat"
	var h := ValleyHands.new_hand("hand_wat", "land", false)
	var st := ValleyHands.new_hand("hand_nan", "stall", false)
	st["days"] = 30
	var said: Array[String] = []
	said.append(String(ValleyUpland.missing(false, [h], nm)[0]))
	said.append(String(ValleyUpland.missing(true, [st], nm)[0]))
	said.append(String(ValleyUpland.missing(true, [h, st], nm)[0]))
	h["days"] = ValleyUpland.rule("carried_days")
	h["since"] = 10
	said.append(String(ValleyUpland.missing(true, [h], nm)[0]))
	h["since"] = 6
	_ok("FIRST", "no strip, no hand on it (one at the stall is none), a hand of yesterday, a hand unpaid: each is said; then it is his to buy",
		said == (["miss_strip", "miss_hand", "miss_days", "miss_wage"] as Array[String]) and ValleyUpland.missing(true, [h], nm).is_empty(), str(said))
	var c := ctx_of(ValleyUpland.new_record())
	c["miss"] = ["miss_hand", {}]
	var body := String(ValleyUpland.rows(c)["body"])
	_ok("FIRST", "the card says it and has no button", body.contains("who minds your strip") and (ValleyUpland.rows(c)["choices"] as Array).is_empty() and not bool(ValleyUpland.act(c, "buy")["ok"]) and int(c["purse"]) == 500, body)


func _card() -> void:
	var c := ctx_of(ValleyUpland.new_record(), 300, {"grain": 5, "timber": 1})
	var bought := ValleyUpland.act(c, "buy")
	var again := ValleyUpland.act(c, "buy")
	var hire := ValleyUpland.act(c, "hire:hh7_m0")
	var rec: Dictionary = c["rec"]
	_ok("CARD", "he buys once, and takes on one of those who came", bool(bought["ok"]) and not bool(again["ok"]) and int(c["purse"]) == 300 - ValleyUpland.rule("price_cp") and int(c["coin_d"]) == -ValleyUpland.rule("price_cp")
		and bool(hire["ok"]) and String(rec["hand"]["name"]) == "Aud Stenn" and not bool(ValleyUpland.act(c, "hire:hh8_m0")["ok"]), "purse %d; %s" % [c["purse"], hire["line"]])
	rec["stack"] = {"timber": 20}
	rec["till"] = 33
	var t1 := ValleyUpland.act(c, "take")
	var t2 := ValleyUpland.act(c, "take")
	var till := ValleyUpland.act(c, "take_till")
	_ok("CARD", "he carries down what a man can carry and no more, and the till once", int(t1["qty"]) == ValleyUpland.rule("carry_max") and not bool(t2["ok"]) and int(c["goods"]["timber"]) == 1 + int(t1["qty"]) and int(rec["stack"]["timber"]) == 20 - int(t1["qty"])
		and int(till["paid"]) == 33 and int(rec["till"]) == 0 and not bool(ValleyUpland.act(c, "take_till")["ok"]), str(c["goods_d"]))
	var p0 := int(c["purse"])
	var sold := ValleyUpland.act(c, "sell:grain")
	_ok("CARD", "grain sells in Halungard out of a purse that ends, and fills its stalls", bool(sold["ok"]) and int(c["purse"]) - p0 == int(sold["paid"]) and int(rec["purse"]) == ValleyUpland.rule("town_purse_cp") - int(sold["paid"])
		and int(c["glut"]["grain"]) > 0 and not (c["goods"] as Dictionary).has("grain"), str(sold))
	rec["hand"]["since"] = 7
	c["purse"] = 0
	var poor := ValleyUpland.act(c, "treat:pay")
	c["purse"] = 200
	var mood := int(rec["hand"]["mood"])
	var pay := ValleyUpland.act(c, "treat:pay")
	_ok("CARD", "the wage: not out of an empty purse; paid on the day he likes it", not bool(poor["ok"]) and bool(pay["ok"]) and int(c["purse"]) == 200 - int(pay["paid"]) and int(rec["hand"]["mood"]) > mood and ValleyHands.owed(rec["hand"]) == 0, "%d" % int(pay["paid"]))


static func wood_faults(live: Callable) -> Array[String]:
	var out: Array[String] = []
	var none := func(_d: int) -> Dictionary: return {}
	var felled := [0]
	var r := days_of(owned(), 60, none, func(rec: Dictionary, d: int) -> void:
		felled[0] = int(felled[0]) + ValleyUpland.count(rec["stack"])
		rec["stack"] = {}
		paid(rec, d), live)
	var most := ValleyUpland.rule("wood_start") + 60 * ValleyUpland.rule("regrow_bp") / 10000 + 1
	if int(felled[0]) > most or int(felled[0]) < 40:
		out.append("sixty days felled %d, the wood gives %d" % [felled[0], most])
	var full := days_of(owned(), 60, none, func(rec: Dictionary, d: int) -> void:
		rec["wood"] = 30
		paid(rec, d), live)
	if ValleyUpland.count(full[0]["stack"]) > ValleyUpland.rule("stack_max"):
		out.append("a stack of %d" % ValleyUpland.count(full[0]["stack"]))
	return out


static func host_faults(live: Callable) -> Array[String]:
	var out: Array[String] = []
	var siege := func(d: int) -> Dictionary: return {"besieged": d >= 3 and d < 9, "chance": func(salt: int, _p: float) -> bool: return salt in [3, 4]}
	var bold := owned()
	bold["stack"] = {"timber": 16}
	bold["till"] = 40
	bold["wood"] = 0
	var r := days_of(bold, 4, siege, Callable(paid), live)
	if day_of(r[1], "mail_threat") != 3 or day_of(r[1], "mail_raid") != 4 or told(r[1], "mail_raid") != ValleyUpland.count(bold["stack"]) or int(bold["till"]) != 20 or int(bold["hand"].get("hurt", 0)) == 0:
		out.append("a host: %s, stack %s, till %d" % [str(r[1]), str(bold["stack"]), int(bold["till"])])
	var timid := owned(TIMID)
	timid["stack"] = {"timber": 16}
	timid["known"] = ValleyUpland.rule("known_friend")
	timid["wood"] = 0
	var r2 := days_of(timid, 4, siege, Callable(paid), live)
	if day_of(r2[1], "mail_threat_in") != 3 or int(timid["hand"]["hurt"]) > 0 or absi(told(r2[1], "mail_raid") * 3 - ValleyUpland.count(timid["stack"])) > 3 or day_of(r2[1], "mail_hidden") != 4:
		out.append("a timid one among friends: %s, stack %s" % [str(r2[1]), str(timid["stack"])])
	var after := days_of(timid, 10, func(_d: int) -> Dictionary: return {}, Callable(paid), live)
	if int(timid["hand"]["kept"]) != 0 or day_of(after[1], "mail_safe") != 1:
		out.append("nobody told him it was over")
	return out


func _live() -> void:
	var live := Callable(ValleyUpland, &"live")
	var none := func(_d: int) -> Dictionary: return {}
	_ok("WOOD", "in sixty days he fells what stood and what grew, no more; the stack ends", wood_faults(live).is_empty(), str(wood_faults(live)))
	_ok("PLANTED", "a wood without end is caught", not wood_faults(func(rec: Dictionary, env: Dictionary) -> Array:
		rec["wood"] = 30
		return ValleyUpland.live(rec, env)).is_empty())
	var away := days_of(owned(), 70, none, func(_r: Dictionary, _d: int) -> void: pass, live)
	var e: Array = away[1]
	_ok("AWAY", "nobody comes: due on the seventh day, gone by the sixteenth, a warning, then the pines are somebody else's, and no more is lost", day_of(e, "mail_due") == 7 and maxi(day_of(e, "mail_left_unpaid"), day_of(e, "mail_left")) in range(10, 17)
		and day_of(e, "mail_let_warn") == ValleyUpland.rule("let_warn_days") and day_of(e, "mail_let") == ValleyUpland.rule("let_days") and int(away[0]["bought"]) == 0 and int(away[0]["lost"]) == 1 and int(away[0]["known"]) == 0, str(e.map(func(x: Array) -> String: return "%d %s" % [x[0], String(x[1]).left(24)])))
	var sells := days_of(owned(STEADY, "sell"), 60, none, func(_r: Dictionary, _d: int) -> void: pass, live)
	_ok("AWAY", "told to sell up there he takes his wage out of the till, and is there after two months", not (sells[0]["hand"] as Dictionary).is_empty() and day_of(sells[1], "mail_late") < 0 and int(sells[0]["till"]) > 0, "till %d" % int(sells[0]["till"]))
	_ok("FATE", "a host takes half and hurts who is out; a timid one shuts the door, and friends hide half of the rest; then it is over", host_faults(live).is_empty(), str(host_faults(live)))
	_ok("PLANTED", "a host that takes nothing is caught", not host_faults(func(rec: Dictionary, env: Dictionary) -> Array:
		env["besieged"] = false
		return ValleyUpland.live(rec, env)).is_empty())
	var small := owned()
	small["wood"] = 0
	small["stack"] = {"timber": ValleyUpland.rule("thief_from")}
	var big := owned()
	big["wood"] = 0
	big["stack"] = {"timber": 24}
	var always := func(_d: int) -> Dictionary: return {"chance": func(salt: int, p: float) -> bool: return salt == 6 and p > 0.0}
	var rs := days_of(small, 1, always, Callable(paid), live)
	var rb := days_of(big, 1, always, Callable(paid), live)
	_ok("FATE", "a small stack nobody sees, a big one draws thieves", day_of(rs[1], "mail_thieves") < 0 and day_of(rb[1], "mail_thieves") == 1 and told(rb[1], "mail_thieves") == 9, "%s" % str(big["stack"]))

	var lord := owned(STEADY, "sell")
	lord["stack"] = {"timber": 10}
	lord["till"] = 50
	lord["wood"] = 0
	var rl := days_of(lord, 5, func(d: int) -> Dictionary: return {"owner": "9" if d < 2 else "12", "sell": func(_n: int, _c: int) -> Dictionary: return {"sold": 0, "sum": 0}}, Callable(paid), live)
	var c := ctx_of(lord, 100)
	var shut := ValleyUpland.act(c, "take")
	var sealed := ValleyUpland.act(c, "seal")
	_ok("FATE", "a new lord takes his fifth, once, and nothing leaves the place until the deed is sealed", (rl[1] as Array).filter(func(x: Array) -> bool: return String(x[1]) == "mail_ruler").size() == 1 and int(lord["till"]) == 40 and not bool(shut["ok"])
		and bool(sealed["ok"]) and int(c["purse"]) == 70 and bool(ValleyUpland.act(c, "take")["ok"]), "till %d" % int(lord["till"]))
	var hungry := owned()
	var dearth := func(d: int) -> Dictionary: return {"famine": d < 25}
	var rh := days_of(hungry, 26, dearth, Callable(paid), live)
	var fed := owned()
	days_of(fed, 3, dearth, Callable(paid), live)
	var cf := ctx_of(fed, 0, {"grain": 5})
	var m0 := int(fed["hand"]["mood"])
	var k0 := int(fed["known"])
	var did := ValleyUpland.act(cf, "feed")
	var twice := ValleyUpland.act(cf, "feed")
	_ok("FATE", "a dearth: he is asked for grain once; brought, it is not forgotten; not brought, it is not either", day_of(rh[1], "mail_dearth") == 1 and day_of(rh[1], "mail_hungry") == 1 + ValleyUpland.rule("dearth_days") and day_of(rh[1], "mail_dearth_over") == 25
		and bool(did["ok"]) and not bool(twice["ok"]) and int(cf["goods"]["grain"]) == 1 and int(fed["hand"]["mood"]) > m0 and int(fed["known"]) == k0 + ValleyUpland.rule("known_fed"), str(rh[1].map(func(x: Array) -> String: return "%d %s" % [x[0], String(x[1]).left(20)])))

	var asked := owned()
	var ra := days_of(asked, ValleyUpland.rule("ask_first"), none, Callable(paid), live)
	asked["stack"] = {"timber": 3}
	var ca := ctx_of(asked, 0, {"timber": 2})
	var kn := int(asked["known"])
	var gave := ValleyUpland.act(ca, "give")
	_ok("KNOWN", "somebody by name asks for something; given from the stack and the pack, they know him better", String(gave["line"]).contains("Sigrun Aske") and int(ca["goods"]["timber"]) == 1 and ValleyUpland.count(asked["stack"]) == 0 and int(asked["known"]) == kn + ValleyUpland.rule("known_ask"),
		"%s / %s" % [str((ra[1] as Array)[-1]), gave["line"]])
	var seen := ctx_of(owned())
	var steps: Array[String] = []
	for d in range(0, 60, 2):
		seen["day"] = 40 + d
		ValleyUpland.visit(seen)
		if steps.is_empty() or steps[-1] != ValleyUpland.standing(seen["rec"]):
			steps.append(ValleyUpland.standing(seen["rec"]))
	_ok("KNOWN", "a stranger, a face, a friend, one of theirs: by coming back", steps == (["new", "known", "friend", "own"] as Array[String]) and int(seen["rec"]["known"]) == ValleyUpland.rule("known_max"), str(steps))


func _save() -> void:
	var rec := owned(TIMID, "send")
	rec.merge({"stack": {"timber": 7}, "till": 12, "known": 5, "ask": {"id": "roof", "who": "Bera Holt", "until": 31}, "mail": [[12, "Word of it."]], "gone": {"hh2_m0": 9}, "owner": "216172782113783811"}, true)
	rec["hand"]["hurt"] = 3
	var sv := ValleyLandSave.make_slot({"upland": rec})
	var parsed: Variant = JSON.parse_string(JSON.stringify(sv))
	var back := ValleyLandSave.read_slot(parsed)
	_ok("SAVE", "through the save and back, byte for byte, the lord's great id too", ValleyLandSave.validate_slot(parsed) == "" and JSON.stringify(ValleyLandSave.make_slot(back)) == JSON.stringify(sv) and String(back["upland"]["owner"]) == "216172782113783811"
		and int(back["upland"]["hand"]["hurt"]) == 3 and int(back["upland"]["hand"]["bonus"]) == 0, ValleyLandSave.validate_slot(parsed))
	_ok("SAVE", "who never heard of it keeps his old bytes", not ValleyLandSave.make_slot({"sold": {}}).has("upland") and not ValleyLandSave.make_slot({"upland": ValleyUpland.new_record()}).has("upland"))
	var plants := {
		"half a day": func(d: Dictionary) -> void: d["hand"]["since"] = 1.5,
		"a hand without traits": func(d: Dictionary) -> void: d["hand"].erase("traits"),
		"a stack of gold": func(d: Dictionary) -> void: d["stack"] = {"gold": 4},
		"a till in debt": func(d: Dictionary) -> void: d["till"] = -5,
		"an order nobody knows": func(d: Dictionary) -> void: d["order"] = "burn",
		"mail without a day": func(d: Dictionary) -> void: d["mail"] = ["hello"],
		"a wish of nobody's": func(d: Dictionary) -> void: d["ask"].erase("who"),
	}
	var missed: Array[String] = []
	for k: String in plants:
		var bad: Dictionary = (parsed as Dictionary).duplicate(true)
		(plants[k] as Callable).call(bad["upland"])
		if ValleyLandSave.validate_slot(bad) == "":
			missed.append(k)
	_ok("PLANTED", "each fault planted in a save is refused (%d)" % plants.size(), missed.is_empty(), str(missed))


func _data() -> void:
	var words: Dictionary = ValleyUpland.data()["words"]
	var missing: Array[String] = []
	for f: String in ["valley_upland.gd", "valley_upland_place.gd", "valley_share.gd"]:
		var src := FileAccess.get_file_as_string("res://scenes/valley/n/" + f)
		var rx := "(?:ValleyUpland\\.word\\()\"([a-z_]+)\"" if f == "valley_share.gd" else "(?:word\\(|append\\(\\[)\"([a-z_]+)\"[,)]"
		for m: RegExMatch in RegEx.create_from_string(rx).search_all(src):
			if not words.has(m.get_string(1)) and not ValleyHands.data()["words"].has(m.get_string(1)):
				missing.append(m.get_string(1))
	for k: String in ["mail_due", "mail_late", "mail_warn", "mail_well", "mail_left", "mail_left_unpaid", "mail_tell"]:
		if not words.has(k):
			missing.append(k)
	for st: String in ["new", "known", "friend", "own"]:
		for p: String in ["greet_", "known_"]:
			if not words.has(p + st):
				missing.append(p + st)
	for o: String in ValleyUpland.ORDERS:
		for p2: String in ["order_" + o, "set_" + o, "set_%s_hint" % o]:
			if not words.has(p2):
				missing.append(p2)
	for n: String in ["slow", "quick", "honest", "greedy", "timid", "bold"]:
		if not ValleyUpland.data()["says"].has(n) or not ValleyUpland.data()["folk"].has(n):
			missing.append(n)
	for a: Dictionary in ValleyUpland.data()["asks"]:
		if not ValleySurfaces.BASE_PRICES.has(StringName(String(a["good"]))) or [a["ask"], a["done"], a["lapsed"]].any(func(x: String) -> bool: return not x.contains("{who}")):
			missing.append(String(a["id"]))
	_ok("DATA", "every word the code asks for is there", missing.is_empty(), str(missing))
	_ok("NAME", "one name for one place: the signpost's and the roster's", ValleyMap.UPLAND_NAME == RealmTravelSignpost.HAMLET_PLACE_NAME and String(ValleyMap.HAMLET_SLOTS[ValleyMap.UPLAND_SLOT]["key"]) == ValleyMap.UPLAND_KEY)


func _host(sd: int) -> Host:
	var h := Host.new()
	h.session = ValleySession.new()
	h.session.boot({"world_seed": sd, "seed": sd})
	root.add_child(h)
	var land := ValleyLand.of(h)
	land.shared = land._new_shared()
	land.hands = ValleyHands.new(land)
	land.upland = ValleyUpland.new(land)
	land._bind_surfaces()
	land.set_process(false)
	ValleyShare.of(h).set_process(false)
	h.session.livelihoods.before_day = land._hands_day
	return h


func _road() -> void:
	var h := _host(11)
	var land := ValleyLand.of(h)
	var s := h.session
	var sid := land.upland.town()
	if RegionSwitch.of(s.country_rev):          # in the open country that town is one of the Chronicle's own, by its own name
		_ok("NAME", "in the open country the carts' town keeps its own name", sid != 0 and s.settlement_name(sid) != "" and s.settlement_name(sid) != "Halungard", s.settlement_name(sid))
	else:
		_ok("NAME", "the carts' town and the signpost's bear it in a real roster, and the Chronicle's own words are told so", sid != 0 and s.settlement_name(sid) == "Halungard" and s.recorded_name(sid) != "Halungard" and ChronicleFormat.tell_twin("A cart for %s." % s.recorded_name(sid)) == "A cart for Halungard.", "%s is %s" % [s.recorded_name(sid), s.settlement_name(sid)])
	s.surfaces.credit_coin(0, 600 - s.surfaces.coin_of(0))
	land._give(0, &"grain", 5)
	land._ensure_slot(0)
	var road := {"purse": {"coin_cp": 600}, "upland": ValleyUpland.pack(h, 0)}
	var c := ValleyUpland.into_road(road)
	c["miss"] = []
	c["seekers"] = [who(STEADY)]
	c["been"] = true
	ValleyUpland.act(c, "buy")
	ValleyUpland.act(c, "hire:hh7_m0")
	var sold := ValleyUpland.act(c, "sell:grain")
	var spent := int(c["coin_d"])
	ValleyUpland.out_of_road(road, c)
	var on_way := int(road["purse"]["coin_cp"])
	var c2 := ValleyUpland.into_road(road)            # he turns back at the next post, and leaves again
	ValleyUpland.out_of_road(road, c2)
	ValleyUpland.come_home(h, 0, road)
	var coin := s.surfaces.coin_of(0)
	var grain := land._goods(0, &"grain")
	ValleyUpland.come_home(h, 0, road)
	_ok("ROAD", "home with it: the pines, the hand, the coin of the grain; the purse at the next stop is what was left", bool(sold["ok"]) and on_way == 600 + spent and int(road["purse"]["coin_cp"]) == on_way and int(c2["purse"]) == on_way and coin == 600 + spent and grain == 5 - int(sold["qty"])
		and land.upland.owns(0) and String(land.upland.rec_of(0)["hand"]["first"]) == "Aud" and land.glut_bp_of_town(sid, &"grain") > 0, "600 %+d = %d, grain %d" % [spent, coin, grain])
	_ok("ROAD", "the same road come home by twice pays once", s.surfaces.coin_of(0) == coin and int((road["upland"] as Dictionary)["coin_d"]) == 0, "%d" % s.surfaces.coin_of(0))
	h.free()


## Runs worlds on until the Chronicle does something to the upland town, day by day once it has: what the hand wrote of it.
func _fate_live() -> void:
	var seen := {}
	var wrong: Array[String] = []
	for sd: int in SEEDS + [5, 23]:
		var h := _host(sd)
		var land := ValleyLand.of(h)
		var lr := land._ensure_slot(0)
		var was := {}
		for _i in 1500:
			for now: Dictionary in h.session.chronicle.call(&"get_settlements"):
				var sid := int(now["id"])
				var old: Dictionary = was.get(sid, now)
				was[sid] = now
				var what := "lord" if int(now.get("owner", 0)) != int(old.get("owner", 0)) and int(now.get("owner", 0)) != 0 else ("host" if bool(now["besieged"]) and not bool(old["besieged"]) else ("dearth" if bool(now["famine"]) and not bool(old["famine"]) else ""))
				if what == "" or seen.has(what):
					continue
				h.session.valley_map.hamlets[ValleyMap.UPLAND_SLOT]["settlement_id"] = sid      # code: that town stands for Halungard
				lr["upland"] = owned()
				lr["upland"]["stack"] = {"timber": 10}
				lr["upland"]["owner"] = str(int(old.get("owner", 0)))
				land.upland.day(0)
				var wrote := " ".join((lr["upland"]["mail"] as Array).map(func(m: Array) -> String: return String(m[1])))
				seen[what] = "seed %d, day %d: %s" % [sd, land._day(), wrote]
				if not wrote.contains({"lord": "new lord", "host": "armed men", "dearth": "no bread"}[what]):
					wrong.append(String(seen[what]))
			if seen.size() == 3:
				break
			h.session.chronicle.call(&"advance_days", 7)
		h.free()
		if seen.size() == 3:
			break
	_ok("LIVE", "what the Chronicle does to a town reaches the pines there: a new lord, a host, a dearth", seen.size() == 3 and wrong.is_empty(), "%s %s" % [str(seen), str(wrong)])


## Sixty days on world `sd`, the pines by `order`: {net (all that came in less all that went out, the price of the pines aside),
## up (the same from the pines alone), trips}. He goes up every third day when they are stacked, every seventh otherwise.
func _live60(sd: int, order: String, greedy := false) -> Dictionary:
	var h := _host(sd)
	var s := h.session
	var land := ValleyLand.of(h)
	var sh := ValleyShare.of(h)
	var sf := s.surfaces
	if greedy:
		(ValleyUpland.data()["rules"] as Dictionary).merge({"regrow_bp": 80000, "fell_min": 60, "stack_max": 60, "carry_max": 60, "thief_step": 0.0}, true)
		var m := ValleyLand.cfg("market")
		for k: String in m.keys():
			if k.contains("glut_step_bp") or k.contains("dearth_step_bp"):
				m[k] = {} if m[k] is Dictionary else 0
		ValleyTradeFlow.planted_deaf = true      # nor does the town's own stock feel what he sells (cloud W)
	sf.credit_coin(0, 3000 - sf.coin_of(0))
	var lr := land._ensure_slot(0)
	lr["rent_until"] = land._day() + 400
	lr["hens"] = 4
	lr["goats"] = 1
	var hr := land.hands.rec_of(0)
	(hr["list"] as Array).append(ValleyHands.new_hand("hand_joan", "land", false))
	hr["list"][0]["days"] = 9
	var road := {"purse": {"coin_cp": 3000}, "upland": ValleyUpland.pack(h, 0)}
	var c := ValleyUpland.into_road(road)
	c["seekers"] = [who(STEADY)]
	c["been"] = true
	ValleyUpland.act(c, "buy")
	ValleyUpland.act(c, "hire:hh7_m0")
	ValleyUpland.act(c, "order:" + order)
	ValleyUpland.out_of_road(road, c)
	ValleyUpland.come_home(h, 0, road)
	var start := sf.coin_of(0)
	var up := 0
	var trips := 0
	var timber := 0
	var came := 0
	for d in DAYS:
		s.chronicle.call(&"advance_days", 1)
		s.call(&"sync_place")
		land._catch_up()
		land._apply_market()
		s.livelihoods.advance_slot_day(0)
		# the strip's shed, sold; the hand paid
		land.hands._take_shed(0, hr)
		var joan := land.hands.hand(0, "hand_joan")
		if not joan.is_empty() and int(joan["since"]) >= 7:
			land.hands.choose(0, "pay:hand_joan")
		# coin on Tessa's cart
		sh.settle(0)
		if String(sh.load_on(0, "valley").get("stage", "")) in ["home", "lost"]:
			sh.choose(0, "share:valley:collect")
		if sh.load_on(0, "valley").is_empty():
			var o := sh.offer(0, "valley")
			var b := sh.best_buy(0, int(o["to"]), 6) if not o.is_empty() else {}
			if not b.is_empty():
				sh.choose(0, "share:valley:coin:%s" % b["g"])
		# the pines
		var t0 := land._goods(0, &"timber")
		if String(sh.load_on(0, "upland").get("stage", "")) == "home":
			sh.choose(0, "share:upland:collect")
			came += 1
		if (d + 1) % (3 if order == "stack" else 7) == 0:
			trips += 1
			var rd := {"purse": {"coin_cp": land._purse(0)}, "upland": ValleyUpland.pack(h, 0)}
			var cc := ValleyUpland.into_road(rd)
			cc["seekers"] = [who(STEADY)]
			cc["been"] = true
			ValleyUpland.visit(cc)
			for id: String in ["seal", "hire:hh7_m0", "treat:pay", "take", "take_till"]:
				ValleyUpland.act(cc, id)
			up += int(cc["coin_d"])
			ValleyUpland.out_of_road(rd, cc)
			ValleyUpland.come_home(h, 0, rd)
		timber += land._goods(0, &"timber") - t0
		for g: StringName in ValleyLand.LAND_GOODS:
			var c0 := land._purse(0)
			if land._goods(0, g) > 0:
				land._sell(0, g)
			if g == &"timber":
				up += land._purse(0) - c0
	var out := {"net": sf.coin_of(0) - start, "up": up, "trips": trips, "timber": timber, "carts": came, "left": ValleyUpland.count(land.upland.rec_of(0)["stack"]), "board": sh.board_bp(land.upland.town(), "timber"), "home_board": land.base_bp(&"timber"), "owns": land.upland.owns(0)}
	ValleyTradeFlow.planted_deaf = false
	print("      seed %d %s: %s" % [sd, order, str(out)])
	h.free()
	return out


func _run() -> void:
	print("test_n_upland_unit: a second plot, above Halungard")
	_first()
	_card()
	_live()
	_save()
	_data()
	_road()
	_fate_live()
	var worst := -INF
	var pays := 0
	var each: Array[String] = []
	var freight := 0
	for order: String in ValleyUpland.ORDERS:
		var sum := 0.0
		for sd: int in SEEDS:
			var r := _live60(sd, order)
			worst = maxf(worst, float(r["net"]) / float(DAYS))
			sum += float(r["up"]) / float(DAYS)
			freight += int(r["carts"])
			pays += 1 if int(r["up"]) > 0 else 0
		each.append("%s %.0f" % [order, sum / SEEDS.size()])
	var total := OWN_DAY_CP + worst
	_ok("BOUND", "with everything running no more than twice an honest day", total <= 2.0 * HONEST_DAY_CP, "%.0f a day at the best: his own work and stall %d, and hand, cart and pines together %.0f; the pines alone: %s" % [total, OWN_DAY_CP, worst, ", ".join(each)])
	_ok("BOUND", "and the pines are worth the road: they bring something on most worlds by most orders", pays >= 6, "%d of 9" % pays)
	_ok("BOUND", "Tessa's cart brought timber down", freight >= 6, "%d loads" % freight)
	var g := _live60(77, "stack", true)
	_ok("PLANTED", "a wood that grows as fast as he cuts, stalls and a town that never fill break the bound", OWN_DAY_CP + float(g["net"]) / float(DAYS) > 2.0 * HONEST_DAY_CP, str(g))

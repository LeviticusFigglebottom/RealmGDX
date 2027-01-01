class_name ValleyUpland
extends RefCounted
## Lane N (docs/cloud/n/reach/second_plot.md): a second plot, a stand of pines above Halungard, two hours up the valley
## road (F7, the one other village a traveller can stand in while the wide country is off). Nobody there sells to him
## before his first strip is carried by a hired hand. One of Halungard's own people works it (a member of a Chronicle
## household, as the scene's residents are), fells timber, which Belorgard's ground does not give, and is paid, praised
## and offended by ValleyHands' own rules (live_day, treat). What is felled is stacked till he comes, sold there at
## Halungard's board, or sent down with Tessa Merrow's cart (ValleyShare's cart `upland`: the same road, the same men).
## Halungard is the roster's upland town (ValleyMap.UPLAND_KEY): its siege, dearth and change of lord in the Chronicle
## fall on the stack, the hand and the deed. Word of it all comes a day later, and not at all through a siege.
##
## The rules are static: `live` is one day of a record, `rows`/`act` are the card, over a `ctx` that is all they know:
##   {slot, day, where (THERE | HOME), purse, goods {}, miss [word, args], board {good: bp}, glut {good: bp}, band, besieged,
##    famine, owner, rec, coin_d, goods_d {}, carried_n, reeve, folk [names], seekers [rows]}
## So the same card runs in Halungard, whose scene has no valley under it: `pack` gives the traveller his ctx, RealmLauncher
## carries it on the road (`into_road`, `out_of_road`), and `adopt` puts what he did there into the valley as he comes home.
## Record (ValleyLandSave, key `upland`): see new_record. Draws: RealmRng on ValleyLand's stream by the record's day count.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const DATA_PATH := "ai/valley_upland.json"
const EID := 0x5B1A2
const PLACE := "upland"                    # ValleyLand's card of it at home, opened from the loader's stand
const THERE := "there"
const HOME := "home"
const TIMBER := "timber"
const ORDERS: Array[String] = ["stack", "send", "sell"]
const INTS: Array[String] = ["bought", "n", "heard", "wood", "till", "purse", "known", "seen", "away", "threat", "famine", "seal", "asks", "ask_next", "cart_last", "lost", "word_day"]
const HAND_WORDS: Array[String] = ["key", "job", "name", "first", "sex", "age_band"]

static var _doc: Dictionary = {}
## The planted fault (tests): what was done in Halungard is lost on the road home.
static var planted_lost := false

## The town whose woods the rules speak of while CountryPines asks them; "" for Halungard.
static var in_town := ""             # op_lint: static ok, set and cleared round each ask on the main thread

var land: ValleyLand = null
var log_lines: Array[String] = []           # what the travellers told, newest last (tests)


func _init(p_land: ValleyLand) -> void:
	land = p_land


# ------------------------------------------------------------------ data

static func data() -> Dictionary:
	if _doc.is_empty():
		var raw: Variant = DataRoot.load_json(DATA_PATH)
		_doc = raw as Dictionary if raw is Dictionary else {}
	return _doc


static func rule(key: String) -> int:
	return int((data().get("rules", {}) as Dictionary).get(key, 0))


static func rate(key: String) -> float:
	return float((data().get("rules", {}) as Dictionary).get(key, 0.0))


static func word(key: String, args: Dictionary = {}) -> String:
	if in_town != "":            # the woods of a town of the country (CountryPines): the same rules, that town's words
		var own: Dictionary = (data().get("country", {}) as Dictionary).get("words", {})
		return VoiceWords.fill(String(own.get(key, (data().get("words", {}) as Dictionary).get(key, key))).replace("Halungard", in_town), args)  # l10n: ok (the name in the data the town's stands for)
	return VoiceWords.fill(String((data().get("words", {}) as Dictionary).get(key, key)), args)


static func folk_word(kind: String) -> String:
	var own: Dictionary = (data().get("country", {}) as Dictionary).get("folk", {})
	return String(own.get(kind, data()["folk"][kind])).replace("Halungard", in_town) if in_town != "" else String((data()["folk"] as Dictionary)[kind])  # l10n: ok (as in word)


static func ask_row(id: String) -> Dictionary:
	for a: Dictionary in data().get("asks", []):
		if String(a["id"]) == id:
			return a
	return {}


# ------------------------------------------------------------------ the record

## bought: is it his; n: its days; wood: pines standing (measures); stack {good: n}; till: his coin there; purse: what the
## village has left to buy with; order; owner: the lord last seen; hand {} or ValleyHands' own counters and who he is;
## gone {key: days}; known 0..known_max, seen: day of the last visit that counted, away: days since a visit; threat; famine:
## days left to bring grain, -1 once that is settled; seal: the deed waits for its seal; ask {id, who, until}; mail [[day, text]]
## on the road, last: the word that came last, on word_day; cart_last: the last run of the cart looked at; lost: it was let away.
static func new_record() -> Dictionary:
	return {"bought": 0, "n": 0, "heard": 0, "wood": rule("wood_start"), "stack": {}, "till": 0, "purse": rule("town_purse_cp"), "order": "stack", "owner": "",
		"hand": {}, "gone": {}, "known": 0, "seen": -99, "away": 0, "threat": 0, "famine": 0, "seal": 0, "ask": {}, "asks": 0, "ask_next": rule("ask_first"),
		"mail": [], "last": "", "word_day": -1, "cart_last": 0, "lost": 0, "reeve": "", "folk": []}


## Somebody of the village as a hand: `who` {key, name, first, sex, age_band, traits}.
static func new_hand(who: Dictionary) -> Dictionary:
	var h := ValleyHands.new_hand(String(who["key"]), "land", false)
	for k: String in ["name", "first", "sex", "age_band"]:
		h[k] = String(who[k])
	h["traits"] = (who["traits"] as Array).duplicate()
	h["wage"] = wage_of(who["traits"])
	h["spoke"] = 1                 # no cousin of his comes to a bench
	return h


static func wage_of(traits: Array) -> int:
	return clampi(rule("wage_base") + int(ValleyHands.trait_of(traits, &"ambitious") / 8.0) + int(ValleyHands.trait_of(traits, &"greedy") / 12.0), 44, 68)


## The one thing that says most about him: a key of the data's `says` and `folk`.
static func nature(traits: Array) -> String:
	var best := "quick" if ValleyHands.trait_of(traits, &"ambitious") >= 0.0 else "slow"
	var top := absf(ValleyHands.trait_of(traits, &"ambitious"))
	for r: Array in [[&"honest", "honest", 1.0], [&"greedy", "greedy", 1.0], [&"bold", "timid", -1.0], [&"bold", "bold", 1.0]]:
		var v := ValleyHands.trait_of(traits, r[0]) * float(r[2])
		if v > top:
			top = v
			best = String(r[1])
	return best


static func count(goods: Dictionary) -> int:
	return ValleyShare.count(goods)


static func _put(goods: Dictionary, g: String, n: int) -> void:
	goods[g] = maxi(0, int(goods.get(g, 0)) + n)
	if int(goods[g]) == 0:
		goods.erase(g)


static func _know(rec: Dictionary, by: int) -> void:
	rec["known"] = clampi(int(rec["known"]) + by, 0, rule("known_max"))


static func standing(rec: Dictionary) -> String:
	var k := int(rec["known"])
	return "own" if k >= rule("known_own") else ("friend" if k >= rule("known_friend") else ("known" if k >= 2 else "new"))


## Why nobody in Halungard sells to him yet, as [word, args]; [] once his strip at home is carried. `hands`: ValleyHands' list.
static func missing(rented: bool, hands: Array, first_of: Callable) -> Array:
	if not rented:
		return ["miss_strip", {}]
	var best := {}
	for h: Dictionary in hands:
		if String(h["job"]) == "land" and (best.is_empty() or int(h["days"]) > int(best["days"])):
			best = h
	if best.is_empty():
		return ["miss_hand", {}]
	var a := {"first": String(first_of.call(String(best["key"]))), "n": rule("carried_days") - int(best["days"])}
	if int(best["days"]) < rule("carried_days"):
		return ["miss_days", a]
	return ["miss_wage", a] if int(best["since"]) > 7 + int(ValleyHands.rule("late_after_days")) else []


# ------------------------------------------------------------------ one day (pure)

## What raiders or thieves take of `goods`, at `bp`, half of it hidden where the neighbours are his friends: {taken, hidden}.
static func _plunder(rec: Dictionary, bp: int) -> Dictionary:
	var friend := int(rec["known"]) >= rule("known_friend")
	var t := ValleyShare.taken(rec["stack"], bp / 2 if friend else bp)
	rec["stack"] = ValleyShare.less(rec["stack"], t)
	return {"n": count(t), "hidden": friend}


## One day of the pines. `env`: {besieged, famine, owner, chance: Callable(salt, p) -> bool, draw: Callable(salt, lo, hi) -> int,
## sell: Callable(n, purse) -> {sold, sum}}. Returns events [word key, args], in the order they happened.
static func live(rec: Dictionary, env: Dictionary) -> Array:
	var out: Array = []
	if int(rec["bought"]) == 0:
		return out
	rec["n"] = int(rec["n"]) + 1
	rec["away"] = int(rec["away"]) + 1
	for g: Variant in (rec["gone"] as Dictionary).keys():
		rec["gone"][g] = int(rec["gone"][g]) - 1
		if int(rec["gone"][g]) <= 0:
			(rec["gone"] as Dictionary).erase(g)
	var n := int(rec["n"])
	rec["wood"] = mini(rule("wood_max"), int(rec["wood"]) + ((n + 1) * rule("regrow_bp")) / 10000 - (n * rule("regrow_bp")) / 10000)
	rec["purse"] = ValleyLand.purse_after_day(int(rec["purse"]), rule("town_purse_cp"), rule("town_purse_step_cp"))
	_fate(rec, env, out)
	var h: Dictionary = rec["hand"]
	if h.is_empty():
		if int(rec["away"]) == rule("let_warn_days"):
			out.append(["mail_let_warn", {}])
		elif int(rec["away"]) >= rule("let_days"):
			rec["bought"] = 0
			rec["lost"] = 1
			rec["stack"] = {}
			rec["ask"] = {}
			out.append(["mail_let", {}])
		return out
	if int(h["hurt"]) == 0 and int(h["kept"]) == 0:
		_work(rec, h, env, out)
	else:
		h["did"] = [] as Array[String]
	if int(h["since"]) >= 7 and int(rec["till"]) >= ValleyHands.owed(h) and ValleyHands.owed(h) > 0:
		rec["till"] = int(rec["till"]) - ValleyHands.owed(h)      # he takes his wage where it lies, and says so
		h["since"] = 0
		h["account"] = 0
		h["brought"] = 0
		h["did"] = (h.get("did", []) as Array) + ["wage"]
	for ev: String in ValleyHands.live_day(h, h["traits"], env["chance"]):
		if ev in ["left", "left_unpaid"]:
			rec["gone"][String(h["key"])] = int(ValleyHands.rule("gone_days"))
			_know(rec, rule("known_left"))
			out.append(["mail_" + ev, args_of(rec)])
			rec["hand"] = {}
			return out
		if ev != "cousin":
			out.append(["mail_" + ev, args_of(rec)])
	_village(rec, out)
	return out


## What the Chronicle does to the place: a new lord, a host about it, a dearth.
static func _fate(rec: Dictionary, env: Dictionary, out: Array) -> void:
	var h: Dictionary = rec["hand"]
	var a := args_of(rec)
	var chance: Callable = env["chance"]
	var lord := String(env.get("owner", ""))
	if lord != "" and String(rec["owner"]) != "" and lord != String(rec["owner"]):
		var levy := ValleyShare.taken(rec["stack"], rule("levy_bp"))
		rec["stack"] = ValleyShare.less(rec["stack"], levy)
		rec["till"] = int(rec["till"]) - int(rec["till"]) * rule("levy_bp") / 10000
		rec["seal"] = 1
		out.append(["mail_ruler", {"n": count(levy)}])
	if lord != "":
		rec["owner"] = lord
	var host := bool(env.get("besieged", false))
	if host and int(rec["threat"]) == 0:
		rec["threat"] = ValleyHands.HOST
		if not h.is_empty():
			if ValleyHands.trait_of(h["traits"], &"bold") < -10.0:
				h["kept"] = 1                      # he does not wait to be told
			out.append(["mail_threat_in" if int(h["kept"]) == 1 else "mail_threat", a])
	elif host:
		if bool(chance.call(3, rate("raid_chance"))):
			var had := int(rec["till"])
			var lost := _plunder(rec, rule("raid_share_bp"))
			rec["till"] = had - had * rule("raid_share_bp") / 10000
			if int(lost["n"]) > 0 or had > 0:
				out.append(["mail_raid", {"n": int(lost["n"]), "coin": word("mail_raid_coin") if had > 0 else ""}])
				if bool(lost["hidden"]) and int(lost["n"]) > 0:
					out.append(["mail_hidden", {}])
			if not h.is_empty() and int(h["kept"]) == 0 and int(h["hurt"]) == 0 and bool(chance.call(4, rate("raid_hurt"))):
				var hd: Array = (data()["rules"] as Dictionary)["hurt_days"]
				h["hurt"] = int((env["draw"] as Callable).call(5, int(hd[0]), int(hd[1])))
				h["answered"] = 0
				out.append(["mail_hurt", a])
	elif int(rec["threat"]) > 0:
		rec["threat"] = 0
		if not h.is_empty():
			h["kept"] = 0
		out.append(["mail_safe", a])
	elif count(rec["stack"]) > rule("thief_from") and bool(chance.call(6, rate("thief_step") * float(count(rec["stack"]) - rule("thief_from")))):
		var gone := _plunder(rec, rule("thief_share_bp"))
		out.append(["mail_thieves", {"n": int(gone["n"])}])
		if bool(gone["hidden"]):
			out.append(["mail_hidden", {}])
	if not bool(env.get("famine", false)):
		if int(rec["famine"]) != 0:
			out.append(["mail_dearth_over", a])
		rec["famine"] = 0
	elif int(rec["famine"]) == 0 and not h.is_empty():
		rec["famine"] = rule("dearth_days")
		out.append(["mail_dearth", a.merged({"n": rule("dearth_grain")}, true)])
	elif int(rec["famine"]) > 0:
		rec["famine"] = int(rec["famine"]) - 1
		if int(rec["famine"]) == 0:
			rec["famine"] = -1
			_know(rec, -1)
			if not h.is_empty():
				ValleyHands._mood(h, -rule("dearth_mood"))
				out.append(["mail_hungry", a])


static func _work(rec: Dictionary, h: Dictionary, env: Dictionary, out: Array) -> void:
	var did: Array[String] = []
	var left := ValleyHands.minutes(h["traits"], h) + int(h["carry"])
	var was := count(rec["stack"])
	while left >= rule("fell_min") and int(rec["wood"]) > 0 and count(rec["stack"]) < rule("stack_max"):
		left -= rule("fell_min")
		rec["wood"] = int(rec["wood"]) - 1
		_put(rec["stack"], TIMBER, 1)
		h["brought"] = int(h["brought"]) + 1
		did.append("fell")
	h["carry"] = mini(left, rule("fell_min") - 1) if int(rec["wood"]) > 0 else 0
	if count(rec["stack"]) >= rule("stack_max") and was < rule("stack_max"):
		out.append(["mail_full", args_of(rec)])
	if String(rec["order"]) == "sell" and int(rec["seal"]) == 0 and int(rec["threat"]) == 0:
		var n := mini(rule("sell_day_max"), int((rec["stack"] as Dictionary).get(TIMBER, 0)))
		if n > 0:
			var r: Dictionary = (env["sell"] as Callable).call(n, int(rec["purse"]))
			_put(rec["stack"], TIMBER, -int(r["sold"]))
			rec["purse"] = int(rec["purse"]) - int(r["sum"])
			rec["till"] = int(rec["till"]) + int(r["sum"]) - int(r["sum"]) * rule("sell_keep_bp") / 10000
			if int(r["sold"]) > 0:
				did.append("sell")
	if count(rec["stack"]) > 0 and bool((env["chance"] as Callable).call(7, ValleyHands.steal_chance(h["traits"], h))):
		_put(rec["stack"], TIMBER, -1)
		h["taken"] = int(h["taken"]) + 1
	h["did"] = did


## A wish of somebody's in the village: asked, forgotten.
static func _village(rec: Dictionary, out: Array) -> void:
	var ask: Dictionary = rec["ask"]
	if not ask.is_empty():
		if int(rec["n"]) > int(ask["until"]):
			out.append([String(ask_row(String(ask["id"])).get("lapsed", "")), {"who": String(ask["who"])}])
			rec["ask"] = {}
			rec["ask_next"] = int(rec["n"]) + rule("ask_gap")
		return
	var kinds: Array = data().get("asks", [])
	var folk: Array = rec["folk"]
	if int(rec["n"]) < int(rec["ask_next"]) or int(rec["threat"]) > 0 or int(rec["famine"]) > 0 or folk.is_empty() or kinds.is_empty():
		return
	var k: Dictionary = kinds[int(rec["asks"]) % kinds.size()]
	rec["ask"] = {"id": String(k["id"]), "who": String(folk[int(rec["asks"]) % folk.size()]), "until": int(rec["n"]) + rule("ask_days")}
	rec["asks"] = int(rec["asks"]) + 1
	out.append([String(k["ask"]), {"who": String(rec["ask"]["who"])}])


static func args_of(rec: Dictionary) -> Dictionary:
	var h: Dictionary = rec["hand"]
	var a := {"reeve": String(rec["reeve"]), "first": "somebody", "name": "", "who": String((rec["folk"] as Array)[0]) if not (rec["folk"] as Array).is_empty() else ScreenWords.w("valley.upland.somebody")}
	if not h.is_empty():
		a.merge({"first": String(h["first"]), "name": String(h["name"]), "owed": VoiceWords.money(ValleyHands.owed(h)), "n": int(h["taken"]), "left": int(h["hurt"])}, true)
	return a


# ------------------------------------------------------------------ the card (pure, over a ctx)

static func wood_word(rec: Dictionary) -> String:
	var w := int(rec["wood"])
	return word("wood_none" if w <= 0 else ("wood_thin" if w * 3 < rule("wood_max") else ("wood_fair" if w * 3 < rule("wood_max") * 2 else "wood_plenty")))


static func stack_words(rec: Dictionary) -> String:
	return ValleyShare.goods_words(rec["stack"]) if count(rec["stack"]) > 0 else word("stack_none")


static func worth(ctx: Dictionary, g: String, n: int, coin: int) -> Dictionary:
	return ValleyShare.sale(g, ValleyLand.path_of(ValleyLand.cfg("market"), g, int((ctx["board"] as Dictionary).get(g, ValleyLand.BP)), int((ctx["glut"] as Dictionary).get(g, 0)), n, false, float(ctx["band"])), coin)


static func _have(ctx: Dictionary, g: String) -> int:
	return int((ctx["goods"] as Dictionary).get(g, 0))


static func _row(id: String, text: String, on := true, hint := "") -> Dictionary:
	return {"id": id, "text": text, "enabled": on, "hint": hint}


## {title, body, facts, choices}. `sub`: "" the pines, "hand" how the hand is treated (in Halungard, face to face).
static func rows(ctx: Dictionary, sub := "") -> Dictionary:
	var rec: Dictionary = ctx["rec"]
	var there := String(ctx["where"]) == THERE
	var a := args_of(rec)
	if String(a["reeve"]) == "":
		a["reeve"] = String(ctx.get("reeve", ScreenWords.w("valley.upland.the_reeve")))
	var purse := int(ctx["purse"])
	var facts: Array = [{"k": word("fact_purse"), "v": "%d" % purse}]
	var c: Array = []
	if int(rec["bought"]) == 0:
		var miss: Array = ctx["miss"]
		var cp := rule("price_cp")
		var said: Array[String] = [word("reeve", a)]
		if int(rec["lost"]) == 1:
			said = [word("lost", a)]
		if miss.is_empty():
			said.append(word("sale", a.merged({"price": VoiceWords.money(cp)})))
			c.append(_row("buy", word("buy", {"price": cp}), purse >= cp, word("buy_hint") if purse >= cp else word("short", {"have": purse, "need": cp})))
		else:
			said.append(word(String(miss[0]), a.merged(miss[1], true)))
		return {"title": word("label"), "body": " ".join(said), "facts": facts, "choices": c}
	var h: Dictionary = rec["hand"]
	facts.append({"k": word("fact_known"), "v": word("known_" + standing(rec))})
	if sub == "hand" and not h.is_empty() and there:
		return _hand_rows(ctx, h, a, facts)
	facts.append({"k": word("fact_wood"), "v": wood_word(rec)})
	facts.append({"k": word("fact_stack"), "v": stack_words(rec)})
	var body: Array[String] = []
	if there:
		body.append(word("greet_" + standing(rec), a))
		if bool(ctx["besieged"]):
			body.append(word("blocked_host"))
		if int(rec["seal"]) == 1:
			body.append(word("blocked_seal"))
			c.append(_row("seal", word("seal", {"sum": VoiceWords.money(rule("seal_cp"))}), purse >= rule("seal_cp"), word("seal_hint")))
	else:
		body.append(_last_word(ctx))
	if int(rec["till"]) > 0:
		facts.append({"k": word("fact_till"), "v": VoiceWords.money(int(rec["till"]))})
	if h.is_empty():
		body.append(word("need_hand") if there else word("need_hand_away"))
		var who: Array = ctx.get("seekers", []) if there else []
		if there and who.is_empty():
			body.append(word("nobody"))
		for s: Dictionary in who:
			var kind := nature(s["traits"])
			body.append("\n" + word("one", {"name": String(s["name"]), "says": String((data()["says"] as Dictionary)[kind]), "folk": folk_word(kind).format({"first": String(s["first"])})}))
			c.append(_row("hire:" + String(s["key"]), word("hire", {"name": String(s["name"]), "wage": wage_of(s["traits"])}), true, word("hire_hint")))
	else:
		facts.append({"k": String(h["name"]), "v": hand_words(h)})
		facts.append({"k": word("fact_orders"), "v": word("order_" + String(rec["order"]))})
		if there:
			c.append(_row("talk", word("talk", a), true, hand_words(h)))
			_wish_rows(ctx, rec, a, body, c)
		elif ValleyHands.owed(h) > 0:
			var o := ValleyHands.owed(h)
			c.append(_row("send_wage", word("send_wage", {"first": h["first"], "sum": VoiceWords.money(o)}), purse >= o, word("send_wage_hint") if purse >= o else word("short", {"have": purse, "need": o})))
	if there:
		var can := mini(int((rec["stack"] as Dictionary).get(TIMBER, 0)), rule("carry_max") - int(ctx.get("carried_n", 0)))
		if can > 0:
			c.append(_row("take", word("take", {"n": can}), int(rec["seal"]) == 0, word("take_hint") if int(rec["seal"]) == 0 else word("blocked_seal")))
		if int(rec["till"]) > 0:
			c.append(_row("take_till", word("take_till", {"sum": VoiceWords.money(int(rec["till"]))})))
		c.append_array(_sell_rows(ctx))
	if not h.is_empty():
		for o2: String in ORDERS:
			if o2 != String(rec["order"]) and not (o2 == "send" and in_town != ""):      # no cart comes by for it there
				c.append(_row("order:" + o2, word("set_" + o2), true, word("set_%s_hint" % o2, {"first": h["first"], "unit": VoiceWords.money(int(worth(ctx, TIMBER, 1, 1 << 30)["sum"]))})))
	return {"title": word("label"), "body": " ".join(body), "facts": facts, "choices": c}


static func hand_words(h: Dictionary) -> String:
	if int(h["hurt"]) > 0:
		return ValleyHands.word("fact_hurt", {"left": int(h["hurt"])})
	if int(h["kept"]) == 1:
		return ValleyHands.word("fact_in")
	return ValleyHands.word("fact_due") if int(h["since"]) >= 7 else ValleyHands.word("fact_owed", {"owed": VoiceWords.money(ValleyHands.owed(h))})


static func _last_word(ctx: Dictionary) -> String:
	var rec: Dictionary = ctx["rec"]
	var ago := int(ctx["day"]) - int(rec["word_day"])
	if String(rec["last"]) == "":
		return word("state_away", args_of(rec)) if not (rec["hand"] as Dictionary).is_empty() else ""
	if ago > 6:
		return word("no_word", {"n": ago})
	return word("last_word", {"when": word("today") if ago <= 0 else (word("yesterday") if ago == 1 else word("days_ago", {"n": ago})), "text": String(rec["last"])})


static func _hand_rows(ctx: Dictionary, h: Dictionary, a: Dictionary, facts: Array) -> Dictionary:
	var rec: Dictionary = ctx["rec"]
	var body: Array[String] = [ValleyHands.greeting(h, a)]
	if count(rec["stack"]) > 0:
		body.append(ValleyHands.word("shed", {"list": stack_words(rec)}))
	if int(h["found"]) == 1:
		body.append(ValleyHands.word("count_short", a))
	facts.append({"k": word("fact_hand"), "v": hand_words(h)})
	var c: Array = []
	for r: Dictionary in ValleyHands.treat_rows(h, a, int(ctx["purse"]), count(rec["stack"]) > 0, int(rec["threat"])):
		r["id"] = "treat:" + String(r["id"]).get_slice(":", 0)
		if String(r["id"]) == "treat:tend":
			r["text"] = word("tend", a.merged({"sum": VoiceWords.money(int(ValleyHands.rule("tend_cp")))}))
		c.append(r)
	c.append(_row("back", word("back")))
	return {"title": String(h["name"]), "body": " ".join(body), "facts": facts, "choices": c}


## What the village and the hand's house want of him.
static func _wish_rows(ctx: Dictionary, rec: Dictionary, a: Dictionary, body: Array[String], c: Array) -> void:
	if int(rec["famine"]) > 0:
		body.append(word("dearth", a))
		var need := rule("dearth_grain")
		c.append(_row("feed", word("feed", {"n": need, "first": a["first"]}), _have(ctx, "grain") >= need, "" if _have(ctx, "grain") >= need else word("feed_short", {"have": _have(ctx, "grain")})))
	var ask: Dictionary = rec["ask"]
	if ask.is_empty():
		return
	var k := ask_row(String(ask["id"]))
	if k.is_empty():
		return
	var g := String(k["good"])
	var have := _have(ctx, g) + int((rec["stack"] as Dictionary).get(g, 0))
	body.append(VoiceWords.fill(String(k["ask"]), {"who": String(ask["who"])}))
	c.append(_row("give", word("give", {"who": String(ask["who"]), "qty": int(k["n"]), "good": ValleySurfaces.display_name(StringName(g)).to_lower()}), have >= int(k["n"]), "" if have >= int(k["n"]) else word("give_short", {"have": have})))


## The two goods of his pack that Halungard pays best for (its own timber it has).
static func _sell_rows(ctx: Dictionary) -> Array:
	var best: Array = []
	for g: StringName in ValleySurfaces.BASE_PRICES:
		var n := _have(ctx, String(g))
		if n <= 0 or String(g) == TIMBER:
			continue
		var r := worth(ctx, String(g), n, int((ctx["rec"] as Dictionary)["purse"]))
		if int(r["sold"]) > 0:
			best.append([-int(r["sum"]), String(g), int(r["sold"])])
	best.sort()
	var out: Array = []
	for b: Array in best.slice(0, 2):
		out.append(_row("sell:" + String(b[1]), word("sell", {"qty": b[2], "good": ValleySurfaces.display_name(StringName(String(b[1]))).to_lower(), "sum": VoiceWords.money(-int(b[0]))}), true, word("sell_hint")))
	return out


static func _coin(ctx: Dictionary, by: int) -> void:
	ctx["purse"] = int(ctx["purse"]) + by
	ctx["coin_d"] = int(ctx["coin_d"]) + by


static func _pay(ctx: Dictionary, cp: int) -> bool:
	if int(ctx["purse"]) < cp:
		return false
	_coin(ctx, -cp)
	return true


static func _goods(ctx: Dictionary, g: String, n: int) -> void:
	_put(ctx["goods"], g, n)
	ctx["goods_d"][g] = int((ctx["goods_d"] as Dictionary).get(g, 0)) + n


## Whether a choice may be made now: it is on the card and its button is not shut.
static func offered(ctx: Dictionary, id: String) -> bool:
	return (rows(ctx, "hand" if id.begins_with("treat:") else "")["choices"] as Array).any(func(r: Dictionary) -> bool: return String(r["id"]) == id and bool(r["enabled"]))


## Does a choice of the card's to the ctx: {ok, line, ...}; `sub`: the page to show next.
static func act(ctx: Dictionary, id: String) -> Dictionary:
	if id in ["talk", "back"]:
		return {"ok": true, "line": "", "sub": "hand" if id == "talk" else ""}
	if not offered(ctx, id):
		return {"ok": false, "line": ""}
	var rec: Dictionary = ctx["rec"]
	var h: Dictionary = rec["hand"]
	var a := args_of(rec)
	var arg := id.get_slice(":", 1)
	match id.get_slice(":", 0):
		"buy":
			_pay(ctx, rule("price_cp"))
			var fresh := new_record()
			for k: String in ["heard", "known", "seen", "last", "word_day", "gone"]:
				fresh[k] = rec[k]
			rec.merge(fresh, true)
			rec["bought"] = 1
			rec["owner"] = String(ctx["owner"])
			rec["reeve"] = String(ctx.get("reeve", ""))
			rec["folk"] = (ctx.get("folk", []) as Array).duplicate()
			rec["cart_last"] = (int(ctx["day"]) + 1) * 1440       # the carts gone by before it was his took nothing of his
			visit(ctx)
			return {"ok": true, "paid": rule("price_cp"), "line": word("bought", args_of(rec))}
		"hire":
			for s: Dictionary in ctx["seekers"]:
				if String(s["key"]) == arg:
					rec["hand"] = new_hand(s)
					rec["folk"] = (ctx.get("folk", []) as Array).filter(func(x: Variant) -> bool: return String(x) != String(s["name"]))
					return {"ok": true, "hired": arg, "line": word("hired", args_of(rec))}
		"order":
			rec["order"] = arg
			return {"ok": true, "line": word("set_done" if String(ctx["where"]) == THERE else "set_done_home", a)}
		"take":
			var n := mini(int((rec["stack"] as Dictionary).get(TIMBER, 0)), rule("carry_max") - int(ctx.get("carried_n", 0)))
			_put(rec["stack"], TIMBER, -n)
			_goods(ctx, TIMBER, n)
			ctx["carried_n"] = int(ctx.get("carried_n", 0)) + n
			return {"ok": true, "qty": n, "line": word("took", {"n": n})}
		"take_till":
			var cp := int(rec["till"])
			_coin(ctx, cp)
			rec["till"] = 0
			return {"ok": true, "paid": cp, "line": word("took_till", a.merged({"sum": VoiceWords.money(cp)}))}
		"sell":
			var r := worth(ctx, arg, _have(ctx, arg), int(rec["purse"]))
			_goods(ctx, arg, -int(r["sold"]))
			_coin(ctx, int(r["sum"]))
			rec["purse"] = int(rec["purse"]) - int(r["sum"])
			ctx["glut"][arg] = ValleyLand._glut_after(ValleyLand.cfg("market"), arg, int((ctx["glut"] as Dictionary).get(arg, 0)), int(r["sold"]), false)
			return {"ok": true, "qty": int(r["sold"]), "paid": int(r["sum"]), "line": word("sold", {"qty": int(r["sold"]), "good": ValleySurfaces.display_name(StringName(arg)).to_lower(), "sum": VoiceWords.money(int(r["sum"]))})}
		"seal":
			_pay(ctx, rule("seal_cp"))
			rec["seal"] = 0
			return {"ok": true, "line": word("sealed")}
		"feed":
			_goods(ctx, "grain", -rule("dearth_grain"))
			rec["famine"] = -1
			_know(rec, rule("known_fed"))
			ValleyHands._mood(h, rule("fed_mood"))
			return {"ok": true, "line": word("fed", a)}
		"give":
			var ask: Dictionary = rec["ask"]
			var k2 := ask_row(String(ask["id"]))
			var from_stack := mini(int(k2["n"]), int((rec["stack"] as Dictionary).get(String(k2["good"]), 0)))
			_put(rec["stack"], String(k2["good"]), -from_stack)
			_goods(ctx, String(k2["good"]), from_stack - int(k2["n"]))
			_know(rec, rule("known_ask"))
			rec["ask"] = {}
			rec["ask_next"] = int(rec["n"]) + rule("ask_gap")
			return {"ok": true, "line": VoiceWords.fill(String(k2["done"]), {"who": String(ask["who"])})}
		"send_wage":
			var o := ValleyHands.owed(h)
			_pay(ctx, o)
			h["since"] = 0
			h["account"] = 0
			h["brought"] = 0
			ValleyHands._mood(h, 1)
			return {"ok": true, "paid": o, "line": word("sent_wage", a.merged({"sum": VoiceWords.money(o)}))}
		"treat":
			var out := ValleyHands.treat(h, arg, a, int(ctx["purse"]), func(cp2: int) -> bool: return _pay(ctx, cp2))
			out["sub"] = "hand"
			if String(out.get("regard", "")) == "tended":
				_know(rec, rule("tend_mood_known"))
				out["line"] = word("tended")
			if bool(out.get("gone", false)):
				rec["gone"][String(h["key"])] = int(ValleyHands.rule("gone_days"))
				rec["hand"] = {}
				_know(rec, -1)
				out["gone"] = false              # the card stays: the pines are still his
				out["sub"] = ""
			return out
	return {"ok": false, "line": ""}


## He stands in Halungard: they see him, and see him again.
static func visit(ctx: Dictionary) -> void:
	var rec: Dictionary = ctx["rec"]
	rec["away"] = 0
	if int(rec["bought"]) == 1 and int(ctx["day"]) - int(rec["seen"]) >= rule("known_visit_every"):
		rec["seen"] = int(ctx["day"])
		_know(rec, rule("known_visit"))


# ------------------------------------------------------------------ the save

static func validate(d: Dictionary, key := "upland") -> String:
	if not d.has(key):
		return ""
	if not (d[key] is Dictionary):
		return "upland must be a Dictionary"  # l10n: ok (a save's fault, for the log)
	var r: Dictionary = d[key]
	if key != "upland" and (not (r.get("sid") is String) or not String(r["sid"]).is_valid_int()):
		return "pines.sid must be a town's id"  # l10n: ok (a save's fault, for the log)
	for k: String in INTS:
		if not ValleyLandSave._whole(r.get(k, 0)):
			return "upland.%s must be a whole number" % k  # l10n: ok (a save's fault, for the log)
	for k2: String in ["wood", "till", "purse", "known", "n"]:
		if int(r.get(k2, 0)) < 0:
			return "upland.%s must not be negative" % k2  # l10n: ok (a save's fault, for the log)
	if not (String(r.get("order", "stack")) in ORDERS) or not (r.get("owner", "") is String) or not (r.get("last", "") is String) or not (r.get("reeve", "") is String):
		return "upland.order, owner, last or reeve is not known"  # l10n: ok (a save's fault, for the log)
	for m: String in ["stack", "gone"]:
		if not (r.get(m, {}) is Dictionary):
			return "upland.%s must be a Dictionary" % m  # l10n: ok (a save's fault, for the log)
		for g: Variant in (r.get(m, {}) as Dictionary):
			var v: Variant = r[m][g]
			if not ValleyLandSave._whole(v) or int(v) < 0 or (m == "stack" and not ValleySurfaces.BASE_PRICES.has(StringName(String(g)))):
				return "upland.%s holds what is no market good, or no whole number" % m  # l10n: ok (a save's fault, for the log)
	if not (r.get("folk", []) is Array) or not (r.get("folk", []) as Array).all(func(x: Variant) -> bool: return x is String):
		return "upland.folk must be names"  # l10n: ok (a save's fault, for the log)
	if not (r.get("mail", []) is Array) or not (r.get("mail", []) as Array).all(func(x: Variant) -> bool: return x is Array and (x as Array).size() == 2 and ValleyLandSave._whole(x[0]) and x[1] is String):
		return "upland.mail must be [day, text]"  # l10n: ok (a save's fault, for the log)
	var a: Variant = r.get("ask", {})
	if not (a is Dictionary) or (not (a as Dictionary).is_empty() and (not (a.get("id") is String) or not (a.get("who") is String) or not ValleyLandSave._whole(a.get("until")))):
		return "upland.ask is not well formed"  # l10n: ok (a save's fault, for the log)
	var h: Variant = r.get("hand", {})
	if not (h is Dictionary):
		return "upland.hand must be a Dictionary"  # l10n: ok (a save's fault, for the log)
	if (h as Dictionary).is_empty():
		return ""
	for w: String in HAND_WORDS:
		if not (h.get(w) is String):
			return "upland.hand.%s must be a word" % w  # l10n: ok (a save's fault, for the log)
	for c: String in ["wage"] + ValleyHands.COUNTERS:
		if not ValleyLandSave._whole(h.get(c, 0)):
			return "upland.hand.%s must be a whole number" % c  # l10n: ok (a save's fault, for the log)
	if not (h.get("traits") is Array) or (h["traits"] as Array).size() != 8 or not (h["traits"] as Array).all(func(x: Variant) -> bool: return ValleyLandSave._whole(x)):
		return "upland.hand.traits must be eight whole numbers"  # l10n: ok (a save's fault, for the log)
	return ""


static func put(out: Dictionary, rec: Dictionary, key := "upland") -> void:
	var r: Dictionary = rec.get(key, {})
	if r.is_empty() or (int(r["heard"]) == 0 and int(r["bought"]) == 0):
		return                      # nobody has asked for him yet: the old bytes
	var o := {}
	for k: String in INTS:
		o[k] = int(r[k])
	for w: String in ["order", "owner", "last", "reeve"]:
		o[w] = String(r[w])
	o["stack"] = ValleyLandSave._int_map(r["stack"])
	o["gone"] = ValleyLandSave._int_map(r["gone"])
	o["folk"] = (r["folk"] as Array).map(func(x: Variant) -> String: return String(x))
	o["mail"] = (r["mail"] as Array).map(func(x: Variant) -> Array: return [int(x[0]), String(x[1])])
	var a: Dictionary = r["ask"]
	o["ask"] = {} if a.is_empty() else {"id": String(a["id"]), "who": String(a["who"]), "until": int(a["until"])}
	var h: Dictionary = r["hand"]
	var hw := {}
	if not h.is_empty():
		for w2: String in HAND_WORDS:
			hw[w2] = String(h[w2])
		hw["wage"] = int(h["wage"])
		hw["traits"] = (h["traits"] as Array).map(func(x: Variant) -> int: return int(x))
		for c: String in ValleyHands.COUNTERS:
			if int(h[c]) != 0:
				hw[c] = int(h[c])
	o["hand"] = hw
	if r.has("sid"):
		o["sid"] = str(int(r["sid"]))
	out[key] = o


static func take(rec: Dictionary, d: Dictionary, key := "upland") -> void:
	if not d.has(key):
		return
	var tmp := new_record()
	tmp.merge((d[key] as Dictionary).duplicate(true), true)
	if tmp.has("sid"):
		tmp["sid"] = int(String(tmp["sid"]))
	var h: Dictionary = tmp["hand"]
	if not h.is_empty():
		for c: String in ValleyHands.COUNTERS:
			h[c] = int(h.get(c, 0))
	tmp["heard"] = 1
	var back := {}
	put(back, {"upland": tmp})             # the writer's own shapes: ints are ints
	tmp.merge(back["upland"], true)
	if tmp.has("sid"):
		tmp["sid"] = int(String(tmp["sid"]))
	tmp["heard"] = int((d[key] as Dictionary).get("heard", 1))
	if not (tmp["hand"] as Dictionary).is_empty():
		for c2: String in ValleyHands.COUNTERS:
			tmp["hand"][c2] = int((tmp["hand"] as Dictionary).get(c2, 0))
	rec[key] = tmp


# ------------------------------------------------------------------ the instance: the valley's side

func has(slot: int) -> bool:
	return land.slots.has(slot) and (land.slots[slot] as Dictionary).has("upland")


func rec_of(slot: int) -> Dictionary:
	var r := land._ensure_slot(slot)
	if not r.has("upland"):
		r["upland"] = new_record()
	return r["upland"]


func owns(slot: int) -> bool:
	return has(slot) and int(rec_of(slot)["bought"]) == 1


## Halungard in the Chronicle: the roster's upland town (0 without a roster).
func town() -> int:
	var s := land._session()
	return s.valley_map.upland_settlement_id() if s != null and s.valley_map != null else 0


## The town Tessa's cart goes by every other run because his timber waits there (0: none).
func freight_town(slot: int) -> int:
	return town() if owns(slot) and String(rec_of(slot)["order"]) == "send" and int(rec_of(slot)["seal"]) == 0 else 0


func miss(slot: int) -> Array:
	var lr: Dictionary = land._ensure_slot(slot)
	var list: Array = (lr["hands"] as Dictionary)["list"] if lr.has("hands") else []
	return missing(land.rented(slot), list, func(k: String) -> String: return land.hands.first(k))


## Everything the card needs to know, for a player who stands `where`.
func context(slot: int, where: String, of_town := 0) -> Dictionary:
	var s := land._session()
	var sid := of_town if of_town != 0 else town()
	var row := s._settlement_record_by_id(sid)
	land._glut_follow_town(s)
	var board := {}
	var glut := {}
	var goods := {}
	for r: Dictionary in s.price_board(sid).get("goods", []):
		board[String(r["theme_id"])] = clampi(int(round(float(r["index_ratio"]) * float(ValleySurfaces.BP))), ValleySurfaces.MIN_PRICE_MULT_BP, ValleySurfaces.MAX_PRICE_MULT_BP)
	for g: StringName in ValleySurfaces.BASE_PRICES:
		glut[String(g)] = land.glut_bp_of_town(sid, g)
		var n := land._goods(slot, g)
		if n > 0:
			goods[String(g)] = n
	return {"slot": slot, "day": land._day(), "where": where, "purse": land._purse(slot), "goods": goods, "miss": miss(slot), "board": board, "glut": glut, "band": land._band(),
		"besieged": bool(row.get("besieged", false)), "famine": bool(row.get("famine", false)), "owner": str(int(row.get("owner", 0))), "rec": rec_of(slot),
		"coin_d": 0, "goods_d": {}, "carried_n": 0, "reeve": "", "folk": [], "seekers": []}


## The card at home and its choices (ValleyLand's place PLACE).
func card(slot: int) -> Dictionary:
	return rows(context(slot, HOME))


func choose(slot: int, id: String) -> Dictionary:
	var ctx := context(slot, HOME)
	var out := act(ctx, id)
	if bool(out.get("ok", false)):
		_settle(slot, ctx)
	return out


## What a card did to purse and pack, done in the valley.
func _settle(slot: int, ctx: Dictionary) -> void:
	if int(ctx["coin_d"]) != 0:
		land._give_back(slot, int(ctx["coin_d"]))
	for g: Variant in (ctx["goods_d"] as Dictionary):
		land._give(slot, StringName(String(g)), int(ctx["goods_d"][g]))
	ctx["coin_d"] = 0
	ctx["goods_d"] = {}


# ------------------------------------------------------------------ the road to Halungard and home

## The traveller's ctx as he leaves the valley by the signpost: a copy, for the valley is gone while he is away.
static func pack(host: Node, slot: int) -> Dictionary:
	var ld := host.get_node_or_null(ValleyLand.NODE_NAME) as ValleyLand if host != null else null
	if ld == null or ld.upland == null or ld.upland.town() == 0:
		return {}
	return ld.upland.context(slot, THERE).duplicate(true)


## The ctx for a man who arrives in Halungard by `road` (RealmLauncher's record of the way), his purse as it is by now.
static func into_road(road: Dictionary) -> Dictionary:
	var ctx: Dictionary = road.get("upland", {})
	if ctx.is_empty():
		return {}
	if road.get("purse") is Dictionary and (road["purse"] as Dictionary).has("coin_cp"):
		ctx["purse"] = int(road["purse"]["coin_cp"])
	ctx["coin_was"] = int(ctx["coin_d"])
	return ctx.duplicate(true)


## He leaves Halungard: what he did goes on with him, and what he spent there is not in his purse at the next stop.
static func out_of_road(road: Dictionary, ctx: Dictionary) -> void:
	if ctx.is_empty():
		return
	road["upland"] = ctx.duplicate(true)
	if road.get("purse") is Dictionary and (road["purse"] as Dictionary).has("coin_cp"):
		road["purse"]["coin_cp"] = maxi(0, int(road["purse"]["coin_cp"]) + int(ctx["coin_d"]) - int(ctx.get("coin_was", 0)))


## Home again: the record as he left it up there, his coin and goods, and the stalls of Halungard as full as he made them.
static func come_home(host: Node, slot: int, road: Dictionary) -> void:
	var ctx: Dictionary = road.get("upland", {})
	var ld := host.get_node_or_null(ValleyLand.NODE_NAME) as ValleyLand if host != null else null
	if planted_lost or ctx.is_empty() or not bool(ctx.get("been", false)) or ld == null or ld.upland == null:
		return
	ld._ensure_slot(slot)["upland"] = (ctx["rec"] as Dictionary).duplicate(true)
	ld.upland._settle(slot, ctx)
	var sid := ld.upland.town()
	if sid != 0 and sid != int(ld.shared.get("glut_sid", 0)):
		var g := {}
		for k: Variant in (ctx["glut"] as Dictionary):
			if int(ctx["glut"][k]) != 0:
				g[String(k)] = int(ctx["glut"][k])
		var away: Dictionary = ld.shared.get("glut_away", {})
		if g.is_empty():
			away.erase(str(sid))
		else:
			away[str(sid)] = g
		ld.shared["glut_away"] = away


# ------------------------------------------------------------------ the day at home

func _chance(slot: int, n: int, salt: int, p: float) -> bool:
	return p > 0.0 and RealmRng.draw_chance(land._seed(), EID + slot, ValleyLand.STREAM, n, salt, p)


## One day of `slot`'s pines (ValleyLand's day, before the crops grow). Word of it is on the road till the day after.
func day(slot: int) -> void:
	if not land.slots.has(slot) or land._session() == null or town() == 0:
		return
	if not has(slot):
		if not (land.slots[slot] as Dictionary).has("hands") or not miss(slot).is_empty():
			return
	var rec := rec_of(slot)
	if int(rec["heard"]) == 0 and miss(slot).is_empty():
		rec["heard"] = 1
		_tell(slot, word("news_heard"))
	if int(rec["bought"]) == 0:
		return
	var s := land._session()
	var sid := town()
	var row := s._settlement_record_by_id(sid)
	var host := bool(row.get("besieged", false))
	_mail(slot, rec, host)
	var n := int(rec["n"]) + 1
	var board := ValleyShare.of(land.host).board_bp(sid, TIMBER)
	var evs := live(rec, {"besieged": host, "famine": bool(row.get("famine", false)), "owner": str(int(row.get("owner", 0))),
		"chance": func(salt: int, p: float) -> bool: return _chance(slot, n, salt, p),
		"draw": func(salt: int, lo: int, hi: int) -> int: return RealmRng.draw_int_range(land._seed(), EID + slot, ValleyLand.STREAM, n, salt, lo, hi),
		"sell": func(qty: int, coin: int) -> Dictionary: return land.sell_in_town(sid, StringName(TIMBER), qty, board, coin)})
	for ev: Array in evs:
		_post(rec, word(String(ev[0]), ev[1]))
	_freight(slot, rec, host)


func _post(rec: Dictionary, text: String) -> void:
	(rec["mail"] as Array).append([int(rec["n"]), text])
	while (rec["mail"] as Array).size() > rule("mail_max"):
		(rec["mail"] as Array).pop_front()


## The traveller who came down today with what was written yesterday; through a host nobody comes.
func _mail(slot: int, rec: Dictionary, host: bool) -> void:
	if host and int(rec["threat"]) > 0 or (rec["mail"] as Array).is_empty():
		return
	var parts: Array[String] = []
	for m: Array in rec["mail"]:
		parts.append(String(m[1]))
	rec["mail"] = []
	rec["last"] = " ".join(parts)
	rec["word_day"] = land._day()
	_tell(slot, word("word_from", {"text": String(rec["last"])}))


func _tell(slot: int, text: String) -> void:
	log_lines.append(text)
	if log_lines.size() > 80:
		log_lines.pop_front()
	if slot == land._slot():
		land._toast(text)
	var s := land._session()
	if s != null and s.surfaces != null and s.surfaces.has_player(slot):
		s.surfaces.submit(slot, &"add_journal", {"kind": "upland", "title": word("news_title"), "body": text})
		s.surfaces.flush()


## Tessa Merrow's cart in Halungard since the last look: it takes on what is stacked, as far as its room goes.
func _freight(slot: int, rec: Dictionary, host: bool) -> void:
	var sh := ValleyShare.of(land.host)
	var run := sh.upland_run(slot, int(rec["cart_last"]))
	rec["cart_last"] = maxi(int(rec["cart_last"]), sh.now())
	if run.is_empty() or host or int(rec["seal"]) == 1 or String(rec["order"]) != "send" or not sh.load_on(slot, "upland").is_empty():
		return
	var n := mini(int((rec["stack"] as Dictionary).get(TIMBER, 0)), int(ValleyShare.doc().get("room", 10)))
	var fee := (n * rule("carriage_bp") + 9999) / 10000
	if n < rule("cart_min"):
		return
	_put(rec["stack"], TIMBER, -n)
	sh.take_on(slot, run, {TIMBER: n - fee})
	_post(rec, word("mail_freight", {"n": n - fee, "when": word("when_days", {"n": maxi(1, (int(run["home"]) - sh.now()) / 1440)})}))

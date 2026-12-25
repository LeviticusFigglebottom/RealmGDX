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

var land: ValleyLand = null
var log_lines: Array[String] = []           # what the travellers told, newest last (tests)


func _init(p_land: ValleyLand) -> void:
	var zzt := Time.get_ticks_usec()
	land = p_land


# ------------------------------------------------------------------ data

static func data() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _doc.is_empty():
		var raw: Variant = DataRoot.load_json(DATA_PATH)
		_doc = raw as Dictionary if raw is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_upland.gd data:48")
	return _doc


static func rule(key: String) -> int:
	var zzt := Time.get_ticks_usec()
	return int((data().get("rules", {}) as Dictionary).get(key, 0))


static func rate(key: String) -> float:
	var zzt := Time.get_ticks_usec()
	return float((data().get("rules", {}) as Dictionary).get(key, 0.0))


static func word(key: String, args: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	return VoiceWords.fill(String((data().get("words", {}) as Dictionary).get(key, key)), args)


static func ask_row(id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for a: Dictionary in data().get("asks", []):
		if String(a["id"]) == id:
			return a
	zzt = LoadTrace.zz(zzt, "valley_upland.gd ask_row:67")
	return {}


# ------------------------------------------------------------------ the record

## bought: is it his; n: its days; wood: pines standing (measures); stack {good: n}; till: his coin there; purse: what the
## village has left to buy with; order; owner: the lord last seen; hand {} or ValleyHands' own counters and who he is;
## gone {key: days}; known 0..known_max, seen: day of the last visit that counted, away: days since a visit; threat; famine:
## days left to bring grain, -1 once that is settled; seal: the deed waits for its seal; ask {id, who, until}; mail [[day, text]]
## on the road, last: the word that came last, on word_day; cart_last: the last run of the cart looked at; lost: it was let away.
static func new_record() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"bought": 0, "n": 0, "heard": 0, "wood": rule("wood_start"), "stack": {}, "till": 0, "purse": rule("town_purse_cp"), "order": "stack", "owner": "",
		"hand": {}, "gone": {}, "known": 0, "seen": -99, "away": 0, "threat": 0, "famine": 0, "seal": 0, "ask": {}, "asks": 0, "ask_next": rule("ask_first"),
		"mail": [], "last": "", "word_day": -1, "cart_last": 0, "lost": 0, "reeve": "", "folk": []}


## Somebody of the village as a hand: `who` {key, name, first, sex, age_band, traits}.
static func new_hand(who: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var h := ValleyHands.new_hand(String(who["key"]), "land", false)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd new_hand:86")
	for k: String in ["name", "first", "sex", "age_band"]:
		h[k] = String(who[k])
	zzt = LoadTrace.zz(zzt, "valley_upland.gd new_hand:88")
	h["traits"] = (who["traits"] as Array).duplicate()
	zzt = LoadTrace.zz(zzt, "valley_upland.gd new_hand:89")
	h["wage"] = wage_of(who["traits"])
	zzt = LoadTrace.zz(zzt, "valley_upland.gd new_hand:90")
	h["spoke"] = 1                 # no cousin of his comes to a bench
	zzt = LoadTrace.zz(zzt, "valley_upland.gd new_hand:91")
	return h


static func wage_of(traits: Array) -> int:
	var zzt := Time.get_ticks_usec()
	return clampi(rule("wage_base") + int(ValleyHands.trait_of(traits, &"ambitious") / 8.0) + int(ValleyHands.trait_of(traits, &"greedy") / 12.0), 44, 68)


## The one thing that says most about him: a key of the data's `says` and `folk`.
static func nature(traits: Array) -> String:
	var zzt := Time.get_ticks_usec()
	var best := "quick" if ValleyHands.trait_of(traits, &"ambitious") >= 0.0 else "slow"
	zzt = LoadTrace.zz(zzt, "valley_upland.gd nature:101")
	var top := absf(ValleyHands.trait_of(traits, &"ambitious"))
	zzt = LoadTrace.zz(zzt, "valley_upland.gd nature:102")
	for r: Array in [[&"honest", "honest", 1.0], [&"greedy", "greedy", 1.0], [&"bold", "timid", -1.0], [&"bold", "bold", 1.0]]:
		var v := ValleyHands.trait_of(traits, r[0]) * float(r[2])
		if v > top:
			top = v
			best = String(r[1])
	zzt = LoadTrace.zz(zzt, "valley_upland.gd nature:107")
	return best


static func count(goods: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	return ValleyShare.count(goods)


static func _put(goods: Dictionary, g: String, n: int) -> void:
	var zzt := Time.get_ticks_usec()
	goods[g] = maxi(0, int(goods.get(g, 0)) + n)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _put:116")
	if int(goods[g]) == 0:
		goods.erase(g)


static func _know(rec: Dictionary, by: int) -> void:
	var zzt := Time.get_ticks_usec()
	rec["known"] = clampi(int(rec["known"]) + by, 0, rule("known_max"))


static func standing(rec: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var k := int(rec["known"])
	zzt = LoadTrace.zz(zzt, "valley_upland.gd standing:126")
	return "own" if k >= rule("known_own") else ("friend" if k >= rule("known_friend") else ("known" if k >= 2 else "new"))


## Why nobody in Halungard sells to him yet, as [word, args]; [] once his strip at home is carried. `hands`: ValleyHands' list.
static func missing(rented: bool, hands: Array, first_of: Callable) -> Array:
	var zzt := Time.get_ticks_usec()
	if not rented:
		return ["miss_strip", {}]
	zzt = LoadTrace.zz(zzt, "valley_upland.gd missing:133")
	var best := {}
	zzt = LoadTrace.zz(zzt, "valley_upland.gd missing:134")
	for h: Dictionary in hands:
		if String(h["job"]) == "land" and (best.is_empty() or int(h["days"]) > int(best["days"])):
			best = h
	zzt = LoadTrace.zz(zzt, "valley_upland.gd missing:137")
	if best.is_empty():
		return ["miss_hand", {}]
	zzt = LoadTrace.zz(zzt, "valley_upland.gd missing:139")
	var a := {"first": String(first_of.call(String(best["key"]))), "n": rule("carried_days") - int(best["days"])}
	zzt = LoadTrace.zz(zzt, "valley_upland.gd missing:140")
	if int(best["days"]) < rule("carried_days"):
		return ["miss_days", a]
	zzt = LoadTrace.zz(zzt, "valley_upland.gd missing:142")
	return ["miss_wage", a] if int(best["since"]) > 7 + int(ValleyHands.rule("late_after_days")) else []


# ------------------------------------------------------------------ one day (pure)

## What raiders or thieves take of `goods`, at `bp`, half of it hidden where the neighbours are his friends: {taken, hidden}.
static func _plunder(rec: Dictionary, bp: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var friend := int(rec["known"]) >= rule("known_friend")
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _plunder:150")
	var t := ValleyShare.taken(rec["stack"], bp / 2 if friend else bp)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _plunder:151")
	rec["stack"] = ValleyShare.less(rec["stack"], t)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _plunder:152")
	return {"n": count(t), "hidden": friend}


## One day of the pines. `env`: {besieged, famine, owner, chance: Callable(salt, p) -> bool, draw: Callable(salt, lo, hi) -> int,
## sell: Callable(n, purse) -> {sold, sum}}. Returns events [word key, args], in the order they happened.
static func live(rec: Dictionary, env: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_upland.gd live:159")
	if int(rec["bought"]) == 0:
		return out
	zzt = LoadTrace.zz(zzt, "valley_upland.gd live:161")
	rec["n"] = int(rec["n"]) + 1
	zzt = LoadTrace.zz(zzt, "valley_upland.gd live:162")
	rec["away"] = int(rec["away"]) + 1
	zzt = LoadTrace.zz(zzt, "valley_upland.gd live:163")
	for g: Variant in (rec["gone"] as Dictionary).keys():
		rec["gone"][g] = int(rec["gone"][g]) - 1
		if int(rec["gone"][g]) <= 0:
			(rec["gone"] as Dictionary).erase(g)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd live:167")
	var n := int(rec["n"])
	zzt = LoadTrace.zz(zzt, "valley_upland.gd live:168")
	rec["wood"] = mini(rule("wood_max"), int(rec["wood"]) + ((n + 1) * rule("regrow_bp")) / 10000 - (n * rule("regrow_bp")) / 10000)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd live:169")
	rec["purse"] = ValleyLand.purse_after_day(int(rec["purse"]), rule("town_purse_cp"), rule("town_purse_step_cp"))
	zzt = LoadTrace.zz(zzt, "valley_upland.gd live:170")
	_fate(rec, env, out)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd live:171")
	var h: Dictionary = rec["hand"]
	zzt = LoadTrace.zz(zzt, "valley_upland.gd live:172")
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
	zzt = LoadTrace.zz(zzt, "valley_upland.gd live:182")
	if int(h["hurt"]) == 0 and int(h["kept"]) == 0:
		_work(rec, h, env, out)
	else:
		h["did"] = [] as Array[String]
	zzt = LoadTrace.zz(zzt, "valley_upland.gd live:186")
	if int(h["since"]) >= 7 and int(rec["till"]) >= ValleyHands.owed(h) and ValleyHands.owed(h) > 0:
		rec["till"] = int(rec["till"]) - ValleyHands.owed(h)      # he takes his wage where it lies, and says so
		h["since"] = 0
		h["account"] = 0
		h["brought"] = 0
		h["did"] = (h.get("did", []) as Array) + ["wage"]
	zzt = LoadTrace.zz(zzt, "valley_upland.gd live:192")
	for ev: String in ValleyHands.live_day(h, h["traits"], env["chance"]):
		if ev in ["left", "left_unpaid"]:
			rec["gone"][String(h["key"])] = int(ValleyHands.rule("gone_days"))
			_know(rec, rule("known_left"))
			out.append(["mail_" + ev, args_of(rec)])
			rec["hand"] = {}
			return out
		if ev != "cousin":
			out.append(["mail_" + ev, args_of(rec)])
	zzt = LoadTrace.zz(zzt, "valley_upland.gd live:201")
	_village(rec, out)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd live:202")
	return out


## What the Chronicle does to the place: a new lord, a host about it, a dearth.
static func _fate(rec: Dictionary, env: Dictionary, out: Array) -> void:
	var zzt := Time.get_ticks_usec()
	var h: Dictionary = rec["hand"]
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _fate:208")
	var a := args_of(rec)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _fate:209")
	var chance: Callable = env["chance"]
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _fate:210")
	var lord := String(env.get("owner", ""))
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _fate:211")
	if lord != "" and String(rec["owner"]) != "" and lord != String(rec["owner"]):
		var levy := ValleyShare.taken(rec["stack"], rule("levy_bp"))
		rec["stack"] = ValleyShare.less(rec["stack"], levy)
		rec["till"] = int(rec["till"]) - int(rec["till"]) * rule("levy_bp") / 10000
		rec["seal"] = 1
		out.append(["mail_ruler", {"n": count(levy)}])
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _fate:217")
	if lord != "":
		rec["owner"] = lord
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _fate:219")
	var host := bool(env.get("besieged", false))
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _fate:220")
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
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _fate:250")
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
	var zzt := Time.get_ticks_usec()
	var did: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _work:269")
	var left := ValleyHands.minutes(h["traits"], h) + int(h["carry"])
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _work:270")
	var was := count(rec["stack"])
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _work:271")
	while left >= rule("fell_min") and int(rec["wood"]) > 0 and count(rec["stack"]) < rule("stack_max"):
		left -= rule("fell_min")
		rec["wood"] = int(rec["wood"]) - 1
		_put(rec["stack"], TIMBER, 1)
		h["brought"] = int(h["brought"]) + 1
		did.append("fell")
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _work:277")
	h["carry"] = mini(left, rule("fell_min") - 1) if int(rec["wood"]) > 0 else 0
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _work:278")
	if count(rec["stack"]) >= rule("stack_max") and was < rule("stack_max"):
		out.append(["mail_full", args_of(rec)])
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _work:280")
	if String(rec["order"]) == "sell" and int(rec["seal"]) == 0 and int(rec["threat"]) == 0:
		var n := mini(rule("sell_day_max"), int((rec["stack"] as Dictionary).get(TIMBER, 0)))
		if n > 0:
			var r: Dictionary = (env["sell"] as Callable).call(n, int(rec["purse"]))
			_put(rec["stack"], TIMBER, -int(r["sold"]))
			rec["purse"] = int(rec["purse"]) - int(r["sum"])
			rec["till"] = int(rec["till"]) + int(r["sum"]) - int(r["sum"]) * rule("sell_keep_bp") / 10000
			if int(r["sold"]) > 0:
				did.append("sell")
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _work:289")
	if count(rec["stack"]) > 0 and bool((env["chance"] as Callable).call(7, ValleyHands.steal_chance(h["traits"], h))):
		_put(rec["stack"], TIMBER, -1)
		h["taken"] = int(h["taken"]) + 1
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _work:292")
	h["did"] = did


## A wish of somebody's in the village: asked, forgotten.
static func _village(rec: Dictionary, out: Array) -> void:
	var zzt := Time.get_ticks_usec()
	var ask: Dictionary = rec["ask"]
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _village:298")
	if not ask.is_empty():
		if int(rec["n"]) > int(ask["until"]):
			out.append([String(ask_row(String(ask["id"])).get("lapsed", "")), {"who": String(ask["who"])}])
			rec["ask"] = {}
			rec["ask_next"] = int(rec["n"]) + rule("ask_gap")
		return
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _village:304")
	var kinds: Array = data().get("asks", [])
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _village:305")
	var folk: Array = rec["folk"]
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _village:306")
	if int(rec["n"]) < int(rec["ask_next"]) or int(rec["threat"]) > 0 or int(rec["famine"]) > 0 or folk.is_empty() or kinds.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _village:308")
	var k: Dictionary = kinds[int(rec["asks"]) % kinds.size()]
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _village:309")
	rec["ask"] = {"id": String(k["id"]), "who": String(folk[int(rec["asks"]) % folk.size()]), "until": int(rec["n"]) + rule("ask_days")}
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _village:310")
	rec["asks"] = int(rec["asks"]) + 1
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _village:311")
	out.append([String(k["ask"]), {"who": String(rec["ask"]["who"])}])


static func args_of(rec: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var h: Dictionary = rec["hand"]
	zzt = LoadTrace.zz(zzt, "valley_upland.gd args_of:316")
	var a := {"reeve": String(rec["reeve"]), "first": "somebody", "name": "", "who": String((rec["folk"] as Array)[0]) if not (rec["folk"] as Array).is_empty() else ScreenWords.w("valley.upland.somebody")}
	zzt = LoadTrace.zz(zzt, "valley_upland.gd args_of:317")
	if not h.is_empty():
		a.merge({"first": String(h["first"]), "name": String(h["name"]), "owed": VoiceWords.money(ValleyHands.owed(h)), "n": int(h["taken"]), "left": int(h["hurt"])}, true)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd args_of:319")
	return a


# ------------------------------------------------------------------ the card (pure, over a ctx)

static func wood_word(rec: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var w := int(rec["wood"])
	zzt = LoadTrace.zz(zzt, "valley_upland.gd wood_word:326")
	return word("wood_none" if w <= 0 else ("wood_thin" if w * 3 < rule("wood_max") else ("wood_fair" if w * 3 < rule("wood_max") * 2 else "wood_plenty")))


static func stack_words(rec: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return ValleyShare.goods_words(rec["stack"]) if count(rec["stack"]) > 0 else word("stack_none")


static func worth(ctx: Dictionary, g: String, n: int, coin: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return ValleyShare.sale(g, ValleyLand.path_of(ValleyLand.cfg("market"), g, int((ctx["board"] as Dictionary).get(g, ValleyLand.BP)), int((ctx["glut"] as Dictionary).get(g, 0)), n, false, float(ctx["band"])), coin)


static func _have(ctx: Dictionary, g: String) -> int:
	var zzt := Time.get_ticks_usec()
	return int((ctx["goods"] as Dictionary).get(g, 0))


static func _row(id: String, text: String, on := true, hint := "") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"id": id, "text": text, "enabled": on, "hint": hint}


## {title, body, facts, choices}. `sub`: "" the pines, "hand" how the hand is treated (in Halungard, face to face).
static func rows(ctx: Dictionary, sub := "") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var rec: Dictionary = ctx["rec"]
	zzt = LoadTrace.zz(zzt, "valley_upland.gd rows:348")
	var there := String(ctx["where"]) == THERE
	zzt = LoadTrace.zz(zzt, "valley_upland.gd rows:349")
	var a := args_of(rec)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd rows:350")
	if String(a["reeve"]) == "":
		a["reeve"] = String(ctx.get("reeve", ScreenWords.w("valley.upland.the_reeve")))
	zzt = LoadTrace.zz(zzt, "valley_upland.gd rows:352")
	var purse := int(ctx["purse"])
	zzt = LoadTrace.zz(zzt, "valley_upland.gd rows:353")
	var facts: Array = [{"k": word("fact_purse"), "v": "%d" % purse}]
	zzt = LoadTrace.zz(zzt, "valley_upland.gd rows:354")
	var c: Array = []
	zzt = LoadTrace.zz(zzt, "valley_upland.gd rows:355")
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
	zzt = LoadTrace.zz(zzt, "valley_upland.gd rows:367")
	var h: Dictionary = rec["hand"]
	zzt = LoadTrace.zz(zzt, "valley_upland.gd rows:368")
	facts.append({"k": word("fact_known"), "v": word("known_" + standing(rec))})
	zzt = LoadTrace.zz(zzt, "valley_upland.gd rows:369")
	if sub == "hand" and not h.is_empty() and there:
		return _hand_rows(ctx, h, a, facts)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd rows:371")
	facts.append({"k": word("fact_wood"), "v": wood_word(rec)})
	zzt = LoadTrace.zz(zzt, "valley_upland.gd rows:372")
	facts.append({"k": word("fact_stack"), "v": stack_words(rec)})
	zzt = LoadTrace.zz(zzt, "valley_upland.gd rows:373")
	var body: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_upland.gd rows:374")
	if there:
		body.append(word("greet_" + standing(rec), a))
		if bool(ctx["besieged"]):
			body.append(word("blocked_host"))
		if int(rec["seal"]) == 1:
			body.append(word("blocked_seal"))
			c.append(_row("seal", word("seal", {"sum": VoiceWords.money(rule("seal_cp"))}), purse >= rule("seal_cp"), word("seal_hint")))
	else:
		body.append(_last_word(ctx))
	zzt = LoadTrace.zz(zzt, "valley_upland.gd rows:383")
	if int(rec["till"]) > 0:
		facts.append({"k": word("fact_till"), "v": VoiceWords.money(int(rec["till"]))})
	zzt = LoadTrace.zz(zzt, "valley_upland.gd rows:385")
	if h.is_empty():
		body.append(word("need_hand") if there else word("need_hand_away"))
		var who: Array = ctx.get("seekers", []) if there else []
		if there and who.is_empty():
			body.append(word("nobody"))
		for s: Dictionary in who:
			var kind := nature(s["traits"])
			body.append("\n" + word("one", {"name": String(s["name"]), "says": String((data()["says"] as Dictionary)[kind]), "folk": String((data()["folk"] as Dictionary)[kind]).format({"first": String(s["first"])})}))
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
	zzt = LoadTrace.zz(zzt, "valley_upland.gd rows:403")
	if there:
		var can := mini(int((rec["stack"] as Dictionary).get(TIMBER, 0)), rule("carry_max") - int(ctx.get("carried_n", 0)))
		if can > 0:
			c.append(_row("take", word("take", {"n": can}), int(rec["seal"]) == 0, word("take_hint") if int(rec["seal"]) == 0 else word("blocked_seal")))
		if int(rec["till"]) > 0:
			c.append(_row("take_till", word("take_till", {"sum": VoiceWords.money(int(rec["till"]))})))
		c.append_array(_sell_rows(ctx))
	zzt = LoadTrace.zz(zzt, "valley_upland.gd rows:410")
	if not h.is_empty():
		for o2: String in ORDERS:
			if o2 != String(rec["order"]):
				c.append(_row("order:" + o2, word("set_" + o2), true, word("set_%s_hint" % o2, {"first": h["first"], "unit": VoiceWords.money(int(worth(ctx, TIMBER, 1, 1 << 30)["sum"]))})))
	zzt = LoadTrace.zz(zzt, "valley_upland.gd rows:414")
	return {"title": word("label"), "body": " ".join(body), "facts": facts, "choices": c}


static func hand_words(h: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	if int(h["hurt"]) > 0:
		return ValleyHands.word("fact_hurt", {"left": int(h["hurt"])})
	zzt = LoadTrace.zz(zzt, "valley_upland.gd hand_words:420")
	if int(h["kept"]) == 1:
		return ValleyHands.word("fact_in")
	zzt = LoadTrace.zz(zzt, "valley_upland.gd hand_words:422")
	return ValleyHands.word("fact_due") if int(h["since"]) >= 7 else ValleyHands.word("fact_owed", {"owed": VoiceWords.money(ValleyHands.owed(h))})


static func _last_word(ctx: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var rec: Dictionary = ctx["rec"]
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _last_word:427")
	var ago := int(ctx["day"]) - int(rec["word_day"])
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _last_word:428")
	if String(rec["last"]) == "":
		return word("state_away", args_of(rec)) if not (rec["hand"] as Dictionary).is_empty() else ""
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _last_word:430")
	if ago > 6:
		return word("no_word", {"n": ago})
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _last_word:432")
	return word("last_word", {"when": word("today") if ago <= 0 else (word("yesterday") if ago == 1 else word("days_ago", {"n": ago})), "text": String(rec["last"])})


static func _hand_rows(ctx: Dictionary, h: Dictionary, a: Dictionary, facts: Array) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var rec: Dictionary = ctx["rec"]
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _hand_rows:437")
	var body: Array[String] = [ValleyHands.greeting(h, a)]
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _hand_rows:438")
	if count(rec["stack"]) > 0:
		body.append(ValleyHands.word("shed", {"list": stack_words(rec)}))
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _hand_rows:440")
	if int(h["found"]) == 1:
		body.append(ValleyHands.word("count_short", a))
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _hand_rows:442")
	facts.append({"k": word("fact_hand"), "v": hand_words(h)})
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _hand_rows:443")
	var c: Array = []
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _hand_rows:444")
	for r: Dictionary in ValleyHands.treat_rows(h, a, int(ctx["purse"]), count(rec["stack"]) > 0, int(rec["threat"])):
		r["id"] = "treat:" + String(r["id"]).get_slice(":", 0)
		if String(r["id"]) == "treat:tend":
			r["text"] = word("tend", a.merged({"sum": VoiceWords.money(int(ValleyHands.rule("tend_cp")))}))
		c.append(r)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _hand_rows:449")
	c.append(_row("back", word("back")))
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _hand_rows:450")
	return {"title": String(h["name"]), "body": " ".join(body), "facts": facts, "choices": c}


## What the village and the hand's house want of him.
static func _wish_rows(ctx: Dictionary, rec: Dictionary, a: Dictionary, body: Array[String], c: Array) -> void:
	var zzt := Time.get_ticks_usec()
	if int(rec["famine"]) > 0:
		body.append(word("dearth", a))
		var need := rule("dearth_grain")
		c.append(_row("feed", word("feed", {"n": need, "first": a["first"]}), _have(ctx, "grain") >= need, "" if _have(ctx, "grain") >= need else word("feed_short", {"have": _have(ctx, "grain")})))
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _wish_rows:459")
	var ask: Dictionary = rec["ask"]
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _wish_rows:460")
	if ask.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _wish_rows:462")
	var k := ask_row(String(ask["id"]))
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _wish_rows:463")
	if k.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _wish_rows:465")
	var g := String(k["good"])
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _wish_rows:466")
	var have := _have(ctx, g) + int((rec["stack"] as Dictionary).get(g, 0))
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _wish_rows:467")
	body.append(VoiceWords.fill(String(k["ask"]), {"who": String(ask["who"])}))
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _wish_rows:468")
	c.append(_row("give", word("give", {"who": String(ask["who"]), "qty": int(k["n"]), "good": ValleySurfaces.display_name(StringName(g)).to_lower()}), have >= int(k["n"]), "" if have >= int(k["n"]) else word("give_short", {"have": have})))


## The two goods of his pack that Halungard pays best for (its own timber it has).
static func _sell_rows(ctx: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var best: Array = []
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _sell_rows:474")
	for g: StringName in ValleySurfaces.BASE_PRICES:
		var n := _have(ctx, String(g))
		if n <= 0 or String(g) == TIMBER:
			continue
		var r := worth(ctx, String(g), n, int((ctx["rec"] as Dictionary)["purse"]))
		if int(r["sold"]) > 0:
			best.append([-int(r["sum"]), String(g), int(r["sold"])])
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _sell_rows:481")
	best.sort()
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _sell_rows:482")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _sell_rows:483")
	for b: Array in best.slice(0, 2):
		out.append(_row("sell:" + String(b[1]), word("sell", {"qty": b[2], "good": ValleySurfaces.display_name(StringName(String(b[1]))).to_lower(), "sum": VoiceWords.money(-int(b[0]))}), true, word("sell_hint")))
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _sell_rows:485")
	return out


static func _coin(ctx: Dictionary, by: int) -> void:
	var zzt := Time.get_ticks_usec()
	ctx["purse"] = int(ctx["purse"]) + by
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _coin:490")
	ctx["coin_d"] = int(ctx["coin_d"]) + by


static func _pay(ctx: Dictionary, cp: int) -> bool:
	var zzt := Time.get_ticks_usec()
	if int(ctx["purse"]) < cp:
		return false
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _pay:496")
	_coin(ctx, -cp)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _pay:497")
	return true


static func _goods(ctx: Dictionary, g: String, n: int) -> void:
	var zzt := Time.get_ticks_usec()
	_put(ctx["goods"], g, n)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _goods:502")
	ctx["goods_d"][g] = int((ctx["goods_d"] as Dictionary).get(g, 0)) + n


## Whether a choice may be made now: it is on the card and its button is not shut.
static func offered(ctx: Dictionary, id: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return (rows(ctx, "hand" if id.begins_with("treat:") else "")["choices"] as Array).any(func(r: Dictionary) -> bool: return String(r["id"]) == id and bool(r["enabled"]))


## Does a choice of the card's to the ctx: {ok, line, ...}; `sub`: the page to show next.
static func act(ctx: Dictionary, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if id in ["talk", "back"]:
		return {"ok": true, "line": "", "sub": "hand" if id == "talk" else ""}
	zzt = LoadTrace.zz(zzt, "valley_upland.gd act:514")
	if not offered(ctx, id):
		return {"ok": false, "line": ""}
	zzt = LoadTrace.zz(zzt, "valley_upland.gd act:516")
	var rec: Dictionary = ctx["rec"]
	zzt = LoadTrace.zz(zzt, "valley_upland.gd act:517")
	var h: Dictionary = rec["hand"]
	zzt = LoadTrace.zz(zzt, "valley_upland.gd act:518")
	var a := args_of(rec)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd act:519")
	var arg := id.get_slice(":", 1)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd act:520")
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
	zzt = LoadTrace.zz(zzt, "valley_upland.gd act:602")
	return {"ok": false, "line": ""}


## He stands in Halungard: they see him, and see him again.
static func visit(ctx: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var rec: Dictionary = ctx["rec"]
	zzt = LoadTrace.zz(zzt, "valley_upland.gd visit:608")
	rec["away"] = 0
	zzt = LoadTrace.zz(zzt, "valley_upland.gd visit:609")
	if int(rec["bought"]) == 1 and int(ctx["day"]) - int(rec["seen"]) >= rule("known_visit_every"):
		rec["seen"] = int(ctx["day"])
		_know(rec, rule("known_visit"))


# ------------------------------------------------------------------ the save

static func validate(d: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	if not d.has("upland"):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_upland.gd validate:619")
	if not (d["upland"] is Dictionary):
		return "upland must be a Dictionary"  # l10n: ok (a save's fault, for the log)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd validate:621")
	var r: Dictionary = d["upland"]
	zzt = LoadTrace.zz(zzt, "valley_upland.gd validate:622")
	for k: String in INTS:
		if not ValleyLandSave._whole(r.get(k, 0)):
			return "upland.%s must be a whole number" % k  # l10n: ok (a save's fault, for the log)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd validate:625")
	for k2: String in ["wood", "till", "purse", "known", "n"]:
		if int(r.get(k2, 0)) < 0:
			return "upland.%s must not be negative" % k2  # l10n: ok (a save's fault, for the log)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd validate:628")
	if not (String(r.get("order", "stack")) in ORDERS) or not (r.get("owner", "") is String) or not (r.get("last", "") is String) or not (r.get("reeve", "") is String):
		return "upland.order, owner, last or reeve is not known"  # l10n: ok (a save's fault, for the log)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd validate:630")
	for m: String in ["stack", "gone"]:
		if not (r.get(m, {}) is Dictionary):
			return "upland.%s must be a Dictionary" % m  # l10n: ok (a save's fault, for the log)
		for g: Variant in (r.get(m, {}) as Dictionary):
			var v: Variant = r[m][g]
			if not ValleyLandSave._whole(v) or int(v) < 0 or (m == "stack" and not ValleySurfaces.BASE_PRICES.has(StringName(String(g)))):
				return "upland.%s holds what is no market good, or no whole number" % m  # l10n: ok (a save's fault, for the log)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd validate:637")
	if not (r.get("folk", []) is Array) or not (r.get("folk", []) as Array).all(func(x: Variant) -> bool: return x is String):
		return "upland.folk must be names"  # l10n: ok (a save's fault, for the log)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd validate:639")
	if not (r.get("mail", []) is Array) or not (r.get("mail", []) as Array).all(func(x: Variant) -> bool: return x is Array and (x as Array).size() == 2 and ValleyLandSave._whole(x[0]) and x[1] is String):
		return "upland.mail must be [day, text]"  # l10n: ok (a save's fault, for the log)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd validate:641")
	var a: Variant = r.get("ask", {})
	zzt = LoadTrace.zz(zzt, "valley_upland.gd validate:642")
	if not (a is Dictionary) or (not (a as Dictionary).is_empty() and (not (a.get("id") is String) or not (a.get("who") is String) or not ValleyLandSave._whole(a.get("until")))):
		return "upland.ask is not well formed"  # l10n: ok (a save's fault, for the log)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd validate:644")
	var h: Variant = r.get("hand", {})
	zzt = LoadTrace.zz(zzt, "valley_upland.gd validate:645")
	if not (h is Dictionary):
		return "upland.hand must be a Dictionary"  # l10n: ok (a save's fault, for the log)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd validate:647")
	if (h as Dictionary).is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "valley_upland.gd validate:649")
	for w: String in HAND_WORDS:
		if not (h.get(w) is String):
			return "upland.hand.%s must be a word" % w  # l10n: ok (a save's fault, for the log)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd validate:652")
	for c: String in ["wage"] + ValleyHands.COUNTERS:
		if not ValleyLandSave._whole(h.get(c, 0)):
			return "upland.hand.%s must be a whole number" % c  # l10n: ok (a save's fault, for the log)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd validate:655")
	if not (h.get("traits") is Array) or (h["traits"] as Array).size() != 8 or not (h["traits"] as Array).all(func(x: Variant) -> bool: return ValleyLandSave._whole(x)):
		return "upland.hand.traits must be eight whole numbers"  # l10n: ok (a save's fault, for the log)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd validate:657")
	return ""


static func put(out: Dictionary, rec: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var r: Dictionary = rec.get("upland", {})
	zzt = LoadTrace.zz(zzt, "valley_upland.gd put:662")
	if r.is_empty() or (int(r["heard"]) == 0 and int(r["bought"]) == 0):
		return                      # nobody has asked for him yet: the old bytes
	zzt = LoadTrace.zz(zzt, "valley_upland.gd put:664")
	var o := {}
	zzt = LoadTrace.zz(zzt, "valley_upland.gd put:665")
	for k: String in INTS:
		o[k] = int(r[k])
	zzt = LoadTrace.zz(zzt, "valley_upland.gd put:667")
	for w: String in ["order", "owner", "last", "reeve"]:
		o[w] = String(r[w])
	zzt = LoadTrace.zz(zzt, "valley_upland.gd put:669")
	o["stack"] = ValleyLandSave._int_map(r["stack"])
	zzt = LoadTrace.zz(zzt, "valley_upland.gd put:670")
	o["gone"] = ValleyLandSave._int_map(r["gone"])
	zzt = LoadTrace.zz(zzt, "valley_upland.gd put:671")
	o["folk"] = (r["folk"] as Array).map(func(x: Variant) -> String: return String(x))
	zzt = LoadTrace.zz(zzt, "valley_upland.gd put:672")
	o["mail"] = (r["mail"] as Array).map(func(x: Variant) -> Array: return [int(x[0]), String(x[1])])
	zzt = LoadTrace.zz(zzt, "valley_upland.gd put:673")
	var a: Dictionary = r["ask"]
	zzt = LoadTrace.zz(zzt, "valley_upland.gd put:674")
	o["ask"] = {} if a.is_empty() else {"id": String(a["id"]), "who": String(a["who"]), "until": int(a["until"])}
	zzt = LoadTrace.zz(zzt, "valley_upland.gd put:675")
	var h: Dictionary = r["hand"]
	zzt = LoadTrace.zz(zzt, "valley_upland.gd put:676")
	var hw := {}
	zzt = LoadTrace.zz(zzt, "valley_upland.gd put:677")
	if not h.is_empty():
		for w2: String in HAND_WORDS:
			hw[w2] = String(h[w2])
		hw["wage"] = int(h["wage"])
		hw["traits"] = (h["traits"] as Array).map(func(x: Variant) -> int: return int(x))
		for c: String in ValleyHands.COUNTERS:
			if int(h[c]) != 0:
				hw[c] = int(h[c])
	zzt = LoadTrace.zz(zzt, "valley_upland.gd put:685")
	o["hand"] = hw
	zzt = LoadTrace.zz(zzt, "valley_upland.gd put:686")
	out["upland"] = o


static func take(rec: Dictionary, d: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if not d.has("upland"):
		return
	zzt = LoadTrace.zz(zzt, "valley_upland.gd take:692")
	var tmp := new_record()
	zzt = LoadTrace.zz(zzt, "valley_upland.gd take:693")
	tmp.merge((d["upland"] as Dictionary).duplicate(true), true)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd take:694")
	var h: Dictionary = tmp["hand"]
	zzt = LoadTrace.zz(zzt, "valley_upland.gd take:695")
	if not h.is_empty():
		for c: String in ValleyHands.COUNTERS:
			h[c] = int(h.get(c, 0))
	zzt = LoadTrace.zz(zzt, "valley_upland.gd take:698")
	tmp["heard"] = 1
	zzt = LoadTrace.zz(zzt, "valley_upland.gd take:699")
	var back := {}
	zzt = LoadTrace.zz(zzt, "valley_upland.gd take:700")
	put(back, {"upland": tmp})             # the writer's own shapes: ints are ints
	zzt = LoadTrace.zz(zzt, "valley_upland.gd take:701")
	tmp.merge(back["upland"], true)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd take:702")
	tmp["heard"] = int((d["upland"] as Dictionary).get("heard", 1))
	zzt = LoadTrace.zz(zzt, "valley_upland.gd take:703")
	if not (tmp["hand"] as Dictionary).is_empty():
		for c2: String in ValleyHands.COUNTERS:
			tmp["hand"][c2] = int((tmp["hand"] as Dictionary).get(c2, 0))
	zzt = LoadTrace.zz(zzt, "valley_upland.gd take:706")
	rec["upland"] = tmp


# ------------------------------------------------------------------ the instance: the valley's side

func has(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return land.slots.has(slot) and (land.slots[slot] as Dictionary).has("upland")


func rec_of(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var r := land._ensure_slot(slot)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd rec_of:717")
	if not r.has("upland"):
		r["upland"] = new_record()
	zzt = LoadTrace.zz(zzt, "valley_upland.gd rec_of:719")
	return r["upland"]


func owns(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return has(slot) and int(rec_of(slot)["bought"]) == 1


## Halungard in the Chronicle: the roster's upland town (0 without a roster).
func town() -> int:
	var zzt := Time.get_ticks_usec()
	var s := land._session()
	zzt = LoadTrace.zz(zzt, "valley_upland.gd town:729")
	return s.valley_map.upland_settlement_id() if s != null and s.valley_map != null else 0


## The town Tessa's cart goes by every other run because his timber waits there (0: none).
func freight_town(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	return town() if owns(slot) and String(rec_of(slot)["order"]) == "send" and int(rec_of(slot)["seal"]) == 0 else 0


func miss(slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var lr: Dictionary = land._ensure_slot(slot)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd miss:739")
	var list: Array = (lr["hands"] as Dictionary)["list"] if lr.has("hands") else []
	zzt = LoadTrace.zz(zzt, "valley_upland.gd miss:740")
	return missing(land.rented(slot), list, func(k: String) -> String: return land.hands.first(k))


## Everything the card needs to know, for a player who stands `where`.
func context(slot: int, where: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := land._session()
	zzt = LoadTrace.zz(zzt, "valley_upland.gd context:746")
	var sid := town()
	zzt = LoadTrace.zz(zzt, "valley_upland.gd context:747")
	var row := s._settlement_record_by_id(sid)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd context:748")
	land._glut_follow_town(s)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd context:749")
	var board := {}
	zzt = LoadTrace.zz(zzt, "valley_upland.gd context:750")
	var glut := {}
	zzt = LoadTrace.zz(zzt, "valley_upland.gd context:751")
	var goods := {}
	zzt = LoadTrace.zz(zzt, "valley_upland.gd context:752")
	for r: Dictionary in s.price_board(sid).get("goods", []):
		board[String(r["theme_id"])] = clampi(int(round(float(r["index_ratio"]) * float(ValleySurfaces.BP))), ValleySurfaces.MIN_PRICE_MULT_BP, ValleySurfaces.MAX_PRICE_MULT_BP)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd context:754")
	for g: StringName in ValleySurfaces.BASE_PRICES:
		glut[String(g)] = land.glut_bp_of_town(sid, g)
		var n := land._goods(slot, g)
		if n > 0:
			goods[String(g)] = n
	zzt = LoadTrace.zz(zzt, "valley_upland.gd context:759")
	return {"slot": slot, "day": land._day(), "where": where, "purse": land._purse(slot), "goods": goods, "miss": miss(slot), "board": board, "glut": glut, "band": land._band(),
		"besieged": bool(row.get("besieged", false)), "famine": bool(row.get("famine", false)), "owner": str(int(row.get("owner", 0))), "rec": rec_of(slot),
		"coin_d": 0, "goods_d": {}, "carried_n": 0, "reeve": "", "folk": [], "seekers": []}


## The card at home and its choices (ValleyLand's place PLACE).
func card(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return rows(context(slot, HOME))


func choose(slot: int, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ctx := context(slot, HOME)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd choose:771")
	var out := act(ctx, id)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd choose:772")
	if bool(out.get("ok", false)):
		_settle(slot, ctx)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd choose:774")
	return out


## What a card did to purse and pack, done in the valley.
func _settle(slot: int, ctx: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if int(ctx["coin_d"]) != 0:
		land._give_back(slot, int(ctx["coin_d"]))
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _settle:781")
	for g: Variant in (ctx["goods_d"] as Dictionary):
		land._give(slot, StringName(String(g)), int(ctx["goods_d"][g]))
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _settle:783")
	ctx["coin_d"] = 0
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _settle:784")
	ctx["goods_d"] = {}


# ------------------------------------------------------------------ the road to Halungard and home

## The traveller's ctx as he leaves the valley by the signpost: a copy, for the valley is gone while he is away.
static func pack(host: Node, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ld := host.get_node_or_null(ValleyLand.NODE_NAME) as ValleyLand if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_upland.gd pack:792")
	if ld == null or ld.upland == null or ld.upland.town() == 0:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_upland.gd pack:794")
	return ld.upland.context(slot, THERE).duplicate(true)


## The ctx for a man who arrives in Halungard by `road` (RealmLauncher's record of the way), his purse as it is by now.
static func into_road(road: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ctx: Dictionary = road.get("upland", {})
	zzt = LoadTrace.zz(zzt, "valley_upland.gd into_road:800")
	if ctx.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_upland.gd into_road:802")
	if road.get("purse") is Dictionary and (road["purse"] as Dictionary).has("coin_cp"):
		ctx["purse"] = int(road["purse"]["coin_cp"])
	zzt = LoadTrace.zz(zzt, "valley_upland.gd into_road:804")
	ctx["coin_was"] = int(ctx["coin_d"])
	zzt = LoadTrace.zz(zzt, "valley_upland.gd into_road:805")
	return ctx.duplicate(true)


## He leaves Halungard: what he did goes on with him, and what he spent there is not in his purse at the next stop.
static func out_of_road(road: Dictionary, ctx: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if ctx.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_upland.gd out_of_road:812")
	road["upland"] = ctx.duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd out_of_road:813")
	if road.get("purse") is Dictionary and (road["purse"] as Dictionary).has("coin_cp"):
		road["purse"]["coin_cp"] = maxi(0, int(road["purse"]["coin_cp"]) + int(ctx["coin_d"]) - int(ctx.get("coin_was", 0)))


## Home again: the record as he left it up there, his coin and goods, and the stalls of Halungard as full as he made them.
static func come_home(host: Node, slot: int, road: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var ctx: Dictionary = road.get("upland", {})
	zzt = LoadTrace.zz(zzt, "valley_upland.gd come_home:820")
	var ld := host.get_node_or_null(ValleyLand.NODE_NAME) as ValleyLand if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_upland.gd come_home:821")
	if planted_lost or ctx.is_empty() or not bool(ctx.get("been", false)) or ld == null or ld.upland == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_upland.gd come_home:823")
	ld._ensure_slot(slot)["upland"] = (ctx["rec"] as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd come_home:824")
	ld.upland._settle(slot, ctx)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd come_home:825")
	var sid := ld.upland.town()
	zzt = LoadTrace.zz(zzt, "valley_upland.gd come_home:826")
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
	var zzt := Time.get_ticks_usec()
	return p > 0.0 and RealmRng.draw_chance(land._seed(), EID + slot, ValleyLand.STREAM, n, salt, p)


## One day of `slot`'s pines (ValleyLand's day, before the crops grow). Word of it is on the road till the day after.
func day(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	if not land.slots.has(slot) or land._session() == null or town() == 0:
		return
	zzt = LoadTrace.zz(zzt, "valley_upland.gd day:849")
	if not has(slot):
		if not (land.slots[slot] as Dictionary).has("hands") or not miss(slot).is_empty():
			return
	zzt = LoadTrace.zz(zzt, "valley_upland.gd day:852")
	var rec := rec_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd day:853")
	if int(rec["heard"]) == 0 and miss(slot).is_empty():
		rec["heard"] = 1
		_tell(slot, word("news_heard"))
	zzt = LoadTrace.zz(zzt, "valley_upland.gd day:856")
	if int(rec["bought"]) == 0:
		return
	zzt = LoadTrace.zz(zzt, "valley_upland.gd day:858")
	var s := land._session()
	zzt = LoadTrace.zz(zzt, "valley_upland.gd day:859")
	var sid := town()
	zzt = LoadTrace.zz(zzt, "valley_upland.gd day:860")
	var row := s._settlement_record_by_id(sid)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd day:861")
	var host := bool(row.get("besieged", false))
	zzt = LoadTrace.zz(zzt, "valley_upland.gd day:862")
	_mail(slot, rec, host)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd day:863")
	var n := int(rec["n"]) + 1
	zzt = LoadTrace.zz(zzt, "valley_upland.gd day:864")
	var board := ValleyShare.of(land.host).board_bp(sid, TIMBER)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd day:865")
	var evs := live(rec, {"besieged": host, "famine": bool(row.get("famine", false)), "owner": str(int(row.get("owner", 0))),
		"chance": func(salt: int, p: float) -> bool: return _chance(slot, n, salt, p),
		"draw": func(salt: int, lo: int, hi: int) -> int: return RealmRng.draw_int_range(land._seed(), EID + slot, ValleyLand.STREAM, n, salt, lo, hi),
		"sell": func(qty: int, coin: int) -> Dictionary: return land.sell_in_town(sid, StringName(TIMBER), qty, board, coin)})
	zzt = LoadTrace.zz(zzt, "valley_upland.gd day:869")
	for ev: Array in evs:
		_post(rec, word(String(ev[0]), ev[1]))
	zzt = LoadTrace.zz(zzt, "valley_upland.gd day:871")
	_freight(slot, rec, host)


func _post(rec: Dictionary, text: String) -> void:
	var zzt := Time.get_ticks_usec()
	(rec["mail"] as Array).append([int(rec["n"]), text])
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _post:876")
	while (rec["mail"] as Array).size() > rule("mail_max"):
		(rec["mail"] as Array).pop_front()


## The traveller who came down today with what was written yesterday; through a host nobody comes.
func _mail(slot: int, rec: Dictionary, host: bool) -> void:
	var zzt := Time.get_ticks_usec()
	if host and int(rec["threat"]) > 0 or (rec["mail"] as Array).is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _mail:884")
	var parts: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _mail:885")
	for m: Array in rec["mail"]:
		parts.append(String(m[1]))
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _mail:887")
	rec["mail"] = []
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _mail:888")
	rec["last"] = " ".join(parts)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _mail:889")
	rec["word_day"] = land._day()
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _mail:890")
	_tell(slot, word("word_from", {"text": String(rec["last"])}))


func _tell(slot: int, text: String) -> void:
	var zzt := Time.get_ticks_usec()
	log_lines.append(text)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _tell:895")
	if log_lines.size() > 80:
		log_lines.pop_front()
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _tell:897")
	if slot == land._slot():
		land._toast(text)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _tell:899")
	var s := land._session()
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _tell:900")
	if s != null and s.surfaces != null and s.surfaces.has_player(slot):
		s.surfaces.submit(slot, &"add_journal", {"kind": "upland", "title": word("news_title"), "body": text})
		s.surfaces.flush()


## Tessa Merrow's cart in Halungard since the last look: it takes on what is stacked, as far as its room goes.
func _freight(slot: int, rec: Dictionary, host: bool) -> void:
	var zzt := Time.get_ticks_usec()
	var sh := ValleyShare.of(land.host)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _freight:908")
	var run := sh.upland_run(slot, int(rec["cart_last"]))
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _freight:909")
	rec["cart_last"] = maxi(int(rec["cart_last"]), sh.now())
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _freight:910")
	if run.is_empty() or host or int(rec["seal"]) == 1 or String(rec["order"]) != "send" or not sh.load_on(slot, "upland").is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _freight:912")
	var n := mini(int((rec["stack"] as Dictionary).get(TIMBER, 0)), int(ValleyShare.doc().get("room", 10)))
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _freight:913")
	var fee := (n * rule("carriage_bp") + 9999) / 10000
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _freight:914")
	if n < rule("cart_min"):
		return
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _freight:916")
	_put(rec["stack"], TIMBER, -n)
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _freight:917")
	sh.take_on(slot, run, {TIMBER: n - fee})
	zzt = LoadTrace.zz(zzt, "valley_upland.gd _freight:918")
	_post(rec, word("mail_freight", {"n": n - fee, "when": word("when_days", {"n": maxi(1, (int(run["home"]) - sh.now()) / 1440)})}))

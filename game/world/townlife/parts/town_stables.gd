class_name TownStables
extends RefCounted
## Cloud WE, a town's part "stables" (docs/cloud/we/stables.md): the horses in the stables of the country, on any day. Every place that
## keeps a stable has some (StableYard: by its people, land, season and war), where it has none its inn keeps one; they stand in the
## open beside its door while it is open, and its keeper knows each by name and fault. He can buy one, borrow one for a week against a
## pledge, sell one of his own, have his shod, and leave his in care: whose stable has her is her home then (ValleyHorseKeep `home`:
## her slate, and where she walks when nobody feeds her). A hamlet has one old mare, if anybody will part with her.
##
## Kept per player slot in TownLifeLog part PART: {got: {horse id: day he had her from here}, sold: {house id: [[horse id, day]]},
## hire: {horse id: {bid, sid, stable, keeper, day, until, rate, pledge, told}}}. The horses he owns or borrows are ValleyMounts'.
## Numbers: data/ai/horse_goods.json `yards`. Words: the theme's towns/stables.json.

const PART := "stables"      # theme-lint: ok (save key and part id)
const _ThemeData := preload("res://themes/theme_data.gd")
const DATA_SUB := "towns/stables.json"      # theme-lint: ok (a file of the theme)
const NODE := "TownStableYard"
const LOOK_S := 1.0
const KEEP_DAYS := 120                # so long it is remembered that a horse went from a yard: her turn there is long over
const ROWS := [Vector2(6.0, 0.0), Vector2(8.0, 0.0), Vector2(10.0, 0.0), Vector2(13.0, 0.0), Vector2(16.0, 0.0), Vector2(20.0, 0.0)]

## Planted faults for the tests: "no_pledge_kept" (a borrowed horse is never asked back), "resale" (he is given more than she costs).
static var planted := ""
static var _doc: Dictionary = {}

var stands: Array = []                # who stands in the open now: [{hid, pos, yaw, sold}], for the key, tests and pictures
var mare_at: Dictionary = {}          # the hamlet's mare he is near: {row, rec, sid, owner, pos}
var _wait := 0.0
var _drawn := ""
var _here: Dictionary = {}            # the house whose yard he is near: a row of _yards
var _yards: Array = []                # [{biz, house, town, rec}] of every yard of the country
var _fields: Array = []               # [{rec, sid, door, owner, ent}] of every hamlet
var _yards_key := ""


static func doc() -> Dictionary:
	if _doc.is_empty():
		var v: Variant = _ThemeData.load_json(DATA_SUB)
		_doc = v if v is Dictionary else {}
	return _doc


static func word(key: String, vars: Dictionary = {}) -> String:
	return TownModel.fill(String((doc().get("words", {}) as Dictionary).get(key, "")), vars)


static func _show(key: String) -> float:
	return float((StableYard.cfg().get("show", {}) as Dictionary).get(key, 0.0))


static func _mounts(lv: Node) -> ValleyMounts:
	return ValleyMounts.of(lv) if lv is LivingValley else null


static func _money(n: int) -> String:
	return VoiceWords.money(n)


# ------------------------------------------------------------------ which houses, which horses

## What kind of yard `biz` keeps: the first kind that serves the duty by itself, the next where the town has no such house; "" for none.
static func house_kind(tl: TownLife, lv: Node, biz: Dictionary) -> String:
	if String(biz.get("sid", "")).begins_with(TownLife.VALLEY_SID):      # the home valley's is Harrow's
		return ""
	var kinds: Array = (StableYard.cfg().get("boxes", {}) as Dictionary).keys()
	var k := String(biz.get("kind", ""))
	if not (k in kinds):
		return ""
	if k == String(kinds[0]):
		return k
	return k if String(TownDuties.house_of(tl, lv, String(biz["sid"]), "stable").get("bid", "")) == String(biz["bid"]) else ""      # theme-lint: ok (a duty's id)


static func _season(lv: Node) -> String:
	var ws: Variant = (lv.get(&"session") as Object).get(&"weather_sim")
	return String((ws as WeatherClimateSim).season).to_lower() if ws is WeatherClimateSim else ""


## The facts StableYard asks of a place.
static func facts(tl: TownLife, lv: Node, town: Dictionary, rec: Dictionary, ent: int) -> Dictionary:
	return {"seed": TownLife._seed(lv.get(&"session")), "ent": ent, "tier": String(rec.get("tier", town.get("tier", ""))), "people": String(town.get("culture", "")),
		"land": String(rec.get("biome", "")), "season": _season(lv), "crises": tl.crises_at(lv, String(town.get("sid", "")))}


static func ent_of(bid: String) -> int:
	return absi(bid.hash()) % 1000000


## The horses in the yard of `biz` now, his bargains taken into account: [{hid, price, levy, box}].
static func in_yard(tl: TownLife, lv: Node, biz: Dictionary) -> Array:
	var house := house_kind(tl, lv, biz)
	if house == "":
		return []
	var vm := _mounts(lv)
	var slot := TownLife._slot(lv)
	var day := TownLife.today(lv)
	var rec := _rec(lv)
	var mine: Dictionary = vm.owned.get(slot, {}) if vm != null else {}
	var t := facts(tl, lv, tl.town_of(lv, String(biz["sid"])), TownHorses._record(lv, String(biz["sid"])), ent_of(String(biz["bid"])))
	var out := StableYard.on_day(house, t, day).filter(func(r: Dictionary) -> bool: return not mine.has(r["hid"]) and not (rec["got"] as Dictionary).has(r["hid"]))
	for s: Array in (rec["sold"] as Dictionary).get(String(biz["bid"]), []):
		if day - int(s[1]) <= int(StableYard.num("stands_days")) and not mine.has(s[0]):      # his own, whom nobody has bought yet
			out.append({"hid": String(s[0]), "box": 99, "levy": false, "price": roundi(int(MountData.horse(String(s[0])).get("price_cp", 0)) * StableYard.num("buy_back_bp") / 10000.0)})
	return out


## What a keeper gives for a horse of his.
static func gives(hid: String) -> int:
	return roundi(float(MountData.horse(hid).get("price_cp", 0)) * 1.5) if planted == "resale" else TownHorses.gives(hid)


## His part of the log, its numbers whole again after a load, what is long over forgotten.
static func _rec(lv: Node) -> Dictionary:
	return tidy(TownLifeLog.of(lv.get(&"session")).part(TownLife._slot(lv), PART), TownLife.today(lv))


static func tidy(r: Dictionary, today: int) -> Dictionary:
	var got := {}
	for k: Variant in (r.get("got", {}) as Dictionary if r.get("got") is Dictionary else {}):
		if today - int(r["got"][k]) <= KEEP_DAYS:
			got[String(k)] = int(r["got"][k])
	r["got"] = got
	var sold := {}
	for b: Variant in (r.get("sold", {}) as Dictionary if r.get("sold") is Dictionary else {}):
		var rows: Array = []
		for s: Variant in (r["sold"][b] as Array if r["sold"][b] is Array else []):
			if s is Array and (s as Array).size() == 2 and today - int(s[1]) <= int(StableYard.num("stands_days")) and not MountData.horse(String(s[0])).is_empty():
				rows.append([String(s[0]), int(s[1])])
		if not rows.is_empty():
			sold[String(b)] = rows
	r["sold"] = sold
	var hire := {}
	for h: Variant in (r.get("hire", {}) as Dictionary if r.get("hire") is Dictionary else {}):
		if r["hire"][h] is Dictionary and not MountData.horse(String(h)).is_empty():
			var d: Dictionary = (r["hire"][h] as Dictionary).duplicate()
			for k: String in ["day", "until", "rate", "pledge", "told"]:
				d[k] = int(d.get(k, 0))
			for k: String in ["bid", "sid", "stable", "keeper"]:      # theme-lint: ok (keys of the record)
				d[k] = String(d.get(k, ""))
			hire[String(h)] = d
	r["hire"] = hire
	return r


## His horses that could be dealt with at `at`: his own or borrowed, in sight and near, nobody on them; [ids].
static func his_here(lv: Node, at: Vector3) -> Array:
	var vm := _mounts(lv)
	var slot := TownLife._slot(lv)
	var out: Array = []
	for h: Variant in (vm.owned.get(slot, {}) as Dictionary) if vm != null else {}:
		var hb := vm.body(slot, String(h))
		if hb != null and String(vm.owned[slot][h]) != ValleyMounts.TAKEN and not vm.is_gone(slot, String(h)) and _flat(hb.global_position, at) <= ValleyMounts.STABLE_NEAR_M:
			out.append(String(h))
	return out


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# ------------------------------------------------------------------ left in care (the rows of the duty "stable", TownDuties)

static func _tail(hid: String) -> String:
	return "" if hid == "bramble" else ":" + hid      # the first horse's row keeps the id it had


## One row for each of his horses that stands in this house, or before its door: {id, text, hint}.
static func care_rows(lv: Node, biz: Dictionary, r: Dictionary, v: Dictionary, id: String) -> Array:
	var vm := _mounts(lv)
	var out: Array = []
	for hid: String in his_here(lv, biz["pos"]) if vm != null else []:
		var slot := TownLife._slot(lv)
		var in_it := vm.body(slot, hid).mode == &"stabled"
		var w := v.merged(_care_words(hid, r), true)
		out.append({"id": id + _tail(hid), "text": TownModel.fill(String(r["row_out" if in_it else ("row_slate" if vm.keeps() else "row")]), w), "enabled": true,
			"hint": TownModel.fill(String(r["hint_out" if in_it else "hint"]), w)})
	return out


static func _care_words(hid: String, r: Dictionary) -> Dictionary:
	return {"horse": String(MountData.horse(hid).get("name", "")), "price": int(r["price"]), "day": ValleyHorseKeep.num("stable_day_cp")}      # theme-lint: ok (tokens of the theme's own words)


## Put up, or led out with what stands on her slate paid: {ok, text}.
static func care(t: TownLife, lv: Node, biz: Dictionary, r: Dictionary, v: Dictionary, hid: String) -> Dictionary:
	hid = "bramble" if hid == "" else hid
	var vm := _mounts(lv)
	var slot := TownLife._slot(lv)
	var w := v.merged(_care_words(hid, r), true)
	if vm == null or not (hid in his_here(lv, biz["pos"])):
		return {"ok": false, "text": TownModel.fill(String(r["far"]), w)}
	if vm.body(slot, hid).mode == &"stabled":
		var said := TownModel.fill(String(r["out"]), w)
		if vm.keeps() and int(vm.keep_of(slot, hid)["owed"]) > 0:
			said = (said + " " + String(vm.settle_slate(slot, hid).get("line", ""))).strip_edges()
		vm.lead_out(slot, biz["pos"], hid)
		_mean(lv, slot, hid)
		return {"ok": true, "text": said}
	if TownLife.money_of(lv.get(&"session"), slot) < int(r["price"]):
		return {"ok": false, "text": TownModel.fill(String(r["poor"]), w)}
	if not bool(vm.put_up(slot, biz["pos"], hid, home_at(biz, v)).get("ok", false)):
		return {"ok": false, "text": TownModel.fill(String(r["far"]), w)}
	t.pay(lv, -int(r["price"]))
	return {"ok": true, "text": TownModel.fill(String(r["in"]), w)}


static func home_at(biz: Dictionary, v: Dictionary) -> Dictionary:
	return {"sid": String(biz["sid"]), "stable": String(biz["name"]), "keeper": String(v.get("keeper", biz["keeper"])), "door": biz["pos"]}      # theme-lint: ok (keys of the record)


static func _mean(lv: Node, slot: int, hid: String) -> void:
	var b := HorseBook.of(lv.get(&"session"))
	if b != null:
		b.st(slot)["active"] = hid


# ------------------------------------------------------------------ what a stable's ware does

## Why a ware for a beast is of no use to him now, "" when it is, or is no such ware.
static func no_use(lv: Node, biz: Dictionary, row: Dictionary) -> String:
	var u: Variant = row.get("use", {})
	if not (u is Dictionary) or not ((u as Dictionary).get("buff") is Dictionary) or not (lv is LivingValley) \
			or not (doc().get("beast", {}) as Dictionary).has(String(((u as Dictionary)["buff"] as Dictionary).get("id", ""))):
		return ""
	return word("no_beast") if _served_here(lv, biz) == "" else ""


static func _served_here(lv: Node, biz: Dictionary) -> String:
	var near := his_here(lv, biz["pos"]) if biz.get("pos") is Vector3 else []
	var vm := _mounts(lv)
	return "" if near.is_empty() else (vm.active_horse(TownLife._slot(lv)) if vm.active_horse(TownLife._slot(lv)) in near else String(near[0]))


## The ware with the effect `id` was bought here: his horse has the good of it.
static func served(lv: Node, biz: Dictionary, id: String) -> void:
	var does: Variant = (doc().get("beast", {}) as Dictionary).get(id)
	if not (does is Dictionary) or not (lv is LivingValley):
		return
	var hid := _served_here(lv, biz)
	if hid == "":
		return
	var vm := _mounts(lv)
	var k := vm.keep_of(TownLife._slot(lv), hid)
	if (does as Dictionary).has("belly"):
		k["belly"] = mini(ValleyHorseKeep.FULL, int(k["belly"]) + int(does["belly"]))
		k["fed"] = maxi(int(k["fed"]), vm._today())
		k["told"] = 0
	if bool((does as Dictionary).get("shoes", false)):
		k["shoes"] = ValleyHorseKeep.num("shoes_m")


# ------------------------------------------------------------------ the card

func extra_choices(tl: Object, lv: Node, biz: Dictionary, st: Dictionary) -> Array:
	var t := tl as TownLife
	if not (lv is LivingValley) or house_kind(t, lv, biz) == "" or not t.is_open_now(lv, biz) or t.banned(st) or t.manner_of(lv, biz) == "refuse":
		return []
	var n := in_yard(t, lv, biz).size()
	return [{"id": PART + ":yard", "text": word("row" if n > 0 else "row_none"), "enabled": true, "hint": word("row_hint" if n > 1 else "row_hint_one", {"n": VoiceWords.number(n)}) if n > 0 else ""}]


func part_candidates(_tl: Object, _lv: Node, pos: Vector3) -> Array:
	var out: Array = []
	var best := Vector3.INF
	for r: Dictionary in stands:
		var p: Vector3 = r["pos"]
		if not bool(r["sold"]) and (not best.is_finite() or _flat(pos, p) < _flat(pos, best)):
			best = p
	if best.is_finite() and _flat(pos, best) <= _show("reach_m"):
		out.append({"id": "look", "pos": best, "reach": _show("reach_m"), "bias_deg": 20.0})
	if not mare_at.is_empty() and mare_at.get("pos") is Vector3 and _flat(pos, mare_at["pos"]) <= _show("reach_m"):
		out.append({"id": "mare", "pos": mare_at["pos"], "reach": _show("reach_m"), "bias_deg": 20.0})
	return out


func part_prompt(_tl: Object, _lv: Node, id: String) -> String:
	return word("look") if id == "look" else word("field_look", HorseStock.vars_of(String((mare_at.get("row", {}) as Dictionary).get("hid", ""))))


func part_open(tl: Object, lv: Node, id: String) -> void:
	var t := tl as TownLife
	if id == "mare":
		_field_page(t, lv, "")
	elif not _here.is_empty():
		_yard_page(t, lv, _here["biz"], "")


func _vars(t: TownLife, lv: Node, biz: Dictionary, hid := "") -> Dictionary:
	var v := t.vars_of(lv, biz)
	v["stable"] = String(biz["name"])      # theme-lint: ok (a token of the theme's own words)
	v["have"] = _money(TownLife.money_of(lv.get(&"session"), TownLife._slot(lv)))
	if hid != "":
		v["house"] = v["name"]
		v.merge(HorseStock.vars_of(hid), true)
	return v


## What is said over the yard: what has come over the town, else its people's word and the season's in turn, by the day.
static func yard_line(people: String, season: String, crises: Array, day: int) -> String:
	var y: Dictionary = doc().get("yard", {})
	for c: Variant in crises:
		if (y.get("crisis", {}) as Dictionary).has(String(c)):
			return String(y["crisis"][String(c)])
	var of_them := String((y.get("people", {}) as Dictionary).get(people, ""))
	var now := String((y.get("season", {}) as Dictionary).get(season, ""))
	return of_them if of_them != "" and (now == "" or posmod(day, 2) == 0) else now


func _yard_page(t: TownLife, lv: Node, biz: Dictionary, said: String) -> void:
	var v := _vars(t, lv, biz)
	var vm := _mounts(lv)
	var slot := TownLife._slot(lv)
	var town := t.town_of(lv, String(biz["sid"]))
	var rows := in_yard(t, lv, biz)
	var choices: Array = []
	var facts_: Array = []
	for r: Dictionary in rows:
		var w := _vars(t, lv, biz, r["hid"]).merged({"cost": _money(int(r["price"])), "age": int(StableYard.parts(r["hid"]).get("age", 0))}, true)
		choices.append({"id": "%s:one:%s" % [PART, r["hid"]], "text": word("one", w), "enabled": true, "hint": word("one_hint" if int(w["age"]) > 0 else "one_hint_his", w)})
	var hires: Dictionary = _rec(lv)["hire"]
	for hid: String in his_here(lv, biz["pos"]):
		var w2 := _vars(t, lv, biz, hid)
		if String(vm.owned[slot][hid]) == ValleyMounts.LENT:
			if String((hires.get(hid, {}) as Dictionary).get("bid", "")) == String(biz["bid"]):
				var due := _due(hires[hid], TownLife.today(lv))
				choices.append({"id": "%s:back:%s" % [PART, hid], "text": word("his", w2), "enabled": String(vm.riding.get(slot, "")) != hid,
					"hint": word("his_hint", {"n": _money(due.x), "days": VoiceWords.count(due.y, "day")})})      # l10n: ok (the word of every span of days)
				choices.append({"id": "%s:one:%s" % [PART, hid], "text": word("buy_lent", w2.merged({"cost": _money(_price_of(t, lv, biz, hid))})), "enabled": true, "hint": word("buy_lent_hint")})
			continue
		var k := vm.keep_of(slot, hid)
		if vm.keeps() and int(k["shoes"]) < ValleyHorseKeep.num("offer_below_m"):
			var cp := ValleyHorseKeep.num("shoes_cp")
			choices.append({"id": "%s:shoe:%s" % [PART, hid], "text": word("shoe", w2.merged({"cost": _money(cp)})), "enabled": TownLife.money_of(lv.get(&"session"), slot) >= cp, "hint": word("shoe_hint")})
		if _sells(lv, vm, slot, hid):
			choices.append({"id": "%s:sell:%s" % [PART, hid], "text": word("sell", w2.merged({"cost": _money(gives(hid))})), "enabled": true, "hint": word("sell_hint", w2), "harm": true})
	choices.append({"id": "leave", "text": word("leave"), "enabled": true, "hint": ""})
	var body := said
	if body == "":
		body = word("none", v) if rows.is_empty() else TownModel.fill(yard_line(String(town.get("culture", "")), _season(lv), t.crises_at(lv, String(biz["sid"])), TownLife.today(lv)), v)
	facts_.append({"k": TownCatalog.word("fact_keeper"), "v": String(v["keeper"])})
	facts_.append({"k": TownCatalog.word("fact_purse"), "v": String(v["have"])})      # theme-lint: ok (a key into the theme's words)
	t.open_part_page(lv, biz, PART, {"title": word("title", v), "subtitle": String(town.get("name", "")), "body": body, "facts": facts_, "choices": choices, "show_hints": true})


## What is asked for `hid` in this yard now, -1 when she is not to be had there.
func _price_of(t: TownLife, lv: Node, biz: Dictionary, hid: String) -> int:
	for r: Dictionary in in_yard(t, lv, biz):
		if String(r["hid"]) == hid:
			return int(r["price"])
	var h: Dictionary = (_rec(lv)["hire"] as Dictionary).get(hid, {})
	if String(h.get("bid", "")) == String(biz["bid"]):           # she is on loan from here: her price, less what lies here for her
		return maxi(0, StableYard.worth(StableYard.parts(hid)) - int(h["pledge"]))
	return -1


static func horse_facts(hid: String) -> Array:
	var p := StableYard.parts(hid)
	var out: Array = []
	if not p.is_empty():
		var y := HorseStock.words("yard")
		out.append({"k": String(y.get("age", "")), "v": String(y.get("age_v", "")).format({"n": p["age"]})})
		out.append({"k": String(y.get("fault", "")), "v": String(StableYard.fault_words(hid).get("fact", ""))})
	out.append_array(HorseStock.facts(hid))
	return out


func _horse_page(t: TownLife, lv: Node, biz: Dictionary, hid: String) -> void:
	var vm := _mounts(lv)
	var slot := TownLife._slot(lv)
	var cost := _price_of(t, lv, biz, hid)
	if cost < 0:
		_yard_page(t, lv, biz, "")
		return
	var v := _vars(t, lv, biz, hid)
	var lent := vm.is_lent(slot, hid)
	var purse := TownLife.money_of(lv.get(&"session"), slot)
	var short := "" if purse >= cost else word("poor", v)
	v["cost"] = _money(cost)
	var choices: Array = [{"id": "%s:buy:%s" % [PART, hid], "text": word("buy_lent" if lent else "buy", v), "enabled": purse >= cost, "hint": short if short != "" else word("buy_lent_hint" if lent else "buy_hint", v)}]
	if not lent and not StableYard.parts(hid).is_empty():
		var q := StableYard.terms(hid, int(t.state_of(lv, biz).get("friend", 0)))
		v.merge({"day": _money(int(q["day"])), "pledge": _money(int(q["pledge"])), "days": VoiceWords.count(int(q["days"]), "day")}, true)      # l10n: ok (the word of every span of days)
		var why := ""
		if in_yard(t, lv, biz).any(func(r: Dictionary) -> bool: return bool(r["levy"])):
			why = word("hire_not", v)
		elif not (_rec(lv)["hire"] as Dictionary).is_empty():
			why = word("hire_one")
		elif purse < int(q["pledge"]):
			why = word("poor", v)
		var known := int(q["pledge"]) == 0
		choices.append({"id": "%s:hire:%s" % [PART, hid], "text": word("hire_friend" if known else "hire", v), "enabled": why == "", "hint": why if why != "" else word("hire_friend_hint" if known else "hire_hint")})
	choices.append({"id": PART + ":yard", "text": word("back"), "enabled": true, "hint": ""})
	t.open_part_page(lv, biz, PART, {"title": word("horse_title", v), "subtitle": word("horse_sub", v), "body": told(hid), "facts": horse_facts(hid), "choices": choices, "show_hints": true})      # theme-lint: ok (keys of the theme's own words)


## What her keeper says of her: her breed, her fault, her years.
static func told(hid: String) -> String:
	var p := StableYard.parts(hid)
	var said: Array[String] = [String(HorseStock.vars_of(hid)["told"]), String(StableYard.fault_words(hid).get("told", "")) if not p.is_empty() else ""]
	if int(p.get("age", 0)) >= int(StableYard.num("old_from", 99.0)):
		said.append(String(HorseStock.words("yard").get("old", "")).format({"n": VoiceWords.number(int(p["age"]))}))
	return "\"%s\"" % " ".join(PackedStringArray(said.filter(func(s: String) -> bool: return s != "")))


static func _sells(lv: Node, vm: ValleyMounts, slot: int, hid: String) -> bool:
	return hid in TownHorses._his_to_sell(lv, vm, slot)


## What a loan has cost by `today`: (copper, days).
static func _due(h: Dictionary, today: int) -> Vector2i:
	var n := maxi(1, today - int(h["day"]))
	return Vector2i(int(h["rate"]) * n, n)


# ------------------------------------------------------------------ bargains

func choose(tl: Object, lv: Node, biz: Dictionary, id: String) -> Dictionary:
	var t := tl as TownLife
	var what := id.get_slice(":", 1)
	var hid := id.get_slice(":", 2) if id.get_slice_count(":") > 2 else ""
	if what == "field":
		return _field_buy(t, lv)
	if house_kind(t, lv, biz) == "" or not t.is_open_now(lv, biz):
		return {"ok": false, "text": ""}
	var r := {"ok": true, "text": ""}
	match what:
		"one":
			_horse_page(t, lv, biz, hid)
			return r
		"buy":
			r = _buy(t, lv, biz, hid)
		"hire":
			r = _hire(t, lv, biz, hid)
		"back":
			r = _bring_back(t, lv, biz, hid)
		"sell":
			r = _sell(t, lv, biz, hid)
		"shoe":
			r = _shoe(t, lv, biz, hid)
	_drawn = "?"                      # who stands in the yard is looked at again
	_yard_page(t, lv, biz, String(r["text"]))
	return r


## She is his: made his own, this her stable, and led out to the door.
func _to_him(t: TownLife, lv: Node, hid: String, how: String, home: Dictionary) -> void:
	var vm := _mounts(lv)
	var slot := TownLife._slot(lv)
	vm.grant_horse(slot, hid, how)
	vm.set_home(slot, hid, home)
	_mean(lv, slot, hid)
	vm.lead_out(slot, home["door"], hid)
	(_rec(lv)["got"] as Dictionary)[hid] = TownLife.today(lv)
	TownMemory.note(lv.get(&"session"), slot, int(t.town_of(lv, String(home["sid"])).get("settlement_id", 0)), TownMemory.ALL, "mount", String(MountData.horse(hid).get("name", "")))


func _buy(t: TownLife, lv: Node, biz: Dictionary, hid: String) -> Dictionary:
	var vm := _mounts(lv)
	var slot := TownLife._slot(lv)
	var v := _vars(t, lv, biz, hid)
	var cost := _price_of(t, lv, biz, hid)
	if cost < 0:
		return {"ok": false, "text": ""}
	if TownLife.money_of(lv.get(&"session"), slot) < cost:
		return {"ok": false, "text": word("poor", v)}
	t.pay(lv, -cost)
	var rec := _rec(lv)
	if vm.is_lent(slot, hid):
		(rec["hire"] as Dictionary).erase(hid)
		vm.grant_horse(slot, hid, "bought")
		return {"ok": true, "text": word("bought_lent", v), "price": cost}
	for b: String in rec["sold"]:
		rec["sold"][b] = (rec["sold"][b] as Array).filter(func(s: Array) -> bool: return String(s[0]) != hid)
	_to_him(t, lv, hid, "bought", home_at(biz, v))
	t._friend(t.state_of(lv, biz), 4)
	return {"ok": true, "text": word("bought", v), "price": cost}


func _hire(t: TownLife, lv: Node, biz: Dictionary, hid: String) -> Dictionary:
	var v := _vars(t, lv, biz, hid)
	var rec := _rec(lv)
	var row: Array = in_yard(t, lv, biz).filter(func(r: Dictionary) -> bool: return String(r["hid"]) == hid)
	if row.is_empty() or bool(row[0]["levy"]) or not (rec["hire"] as Dictionary).is_empty() or StableYard.parts(hid).is_empty():
		return {"ok": false, "text": ""}
	var q := StableYard.terms(hid, int(t.state_of(lv, biz).get("friend", 0)))
	if TownLife.money_of(lv.get(&"session"), TownLife._slot(lv)) < int(q["pledge"]):
		return {"ok": false, "text": word("poor", v)}
	t.pay(lv, -int(q["pledge"]))
	var today := TownLife.today(lv)
	_to_him(t, lv, hid, ValleyMounts.LENT, home_at(biz, v))
	(rec["got"] as Dictionary).erase(hid)      # she comes back to her box
	(rec["hire"] as Dictionary)[hid] = {"bid": String(biz["bid"]), "sid": String(biz["sid"]), "stable": String(biz["name"]), "keeper": String(v["keeper"]), "day": today, "until": today + int(q["days"]),      # theme-lint: ok (keys of the record)
		"rate": int(q["day"]), "pledge": int(q["pledge"]), "told": 0}
	v["days"] = VoiceWords.count(int(q["days"]), "day")      # l10n: ok (the word of every span of days)
	return {"ok": true, "text": word("hired", v), "price": int(q["pledge"])}


func _bring_back(t: TownLife, lv: Node, biz: Dictionary, hid: String) -> Dictionary:
	var vm := _mounts(lv)
	var slot := TownLife._slot(lv)
	var hires: Dictionary = _rec(lv)["hire"]
	var h: Dictionary = hires.get(hid, {})
	if h.is_empty() or String(h["bid"]) != String(biz["bid"]) or not (hid in his_here(lv, biz["pos"])):
		return {"ok": false, "text": ""}
	var v := _vars(t, lv, biz, hid)
	var dl := ValleyHorseDealings.of(lv)
	if dl != null and dl.bag_kg(lv, slot, hid) > 0.0:
		return {"ok": false, "text": word("bags_first", v)}
	if not vm.let_go(slot, hid):
		return {"ok": false, "text": ""}
	hires.erase(hid)
	var due := _due(h, TownLife.today(lv))
	v.merge({"n": _money(due.x), "days": VoiceWords.count(due.y, "day"), "back": _money(maxi(0, int(h["pledge"]) - due.x))}, true)      # l10n: ok (the word of every span of days)
	var st := t.state_of(lv, biz)
	var rest := due.x - int(h["pledge"])
	if rest <= 0:
		t.pay(lv, -rest)
		t._friend(st, 3)
		return {"ok": true, "text": word("returned", v)}
	var paid := mini(rest, TownLife.money_of(lv.get(&"session"), slot))
	t.pay(lv, -paid)
	if paid < rest:
		st["debt"] = int(st.get("debt", 0)) + rest - paid      # on his account with this house, as any other debt there
		return {"ok": true, "text": word("returned_short", v)}
	t._friend(st, 3)
	return {"ok": true, "text": word("returned_owe", v)}


func _sell(t: TownLife, lv: Node, biz: Dictionary, hid: String) -> Dictionary:
	var vm := _mounts(lv)
	var slot := TownLife._slot(lv)
	var v := _vars(t, lv, biz, hid)
	if not (hid in his_here(lv, biz["pos"])) or not _sells(lv, vm, slot, hid) or not vm.let_go(slot, hid):
		return {"ok": false, "text": ""}
	t.pay(lv, gives(hid))
	var rec := _rec(lv)
	((rec["sold"] as Dictionary).get_or_add(String(biz["bid"]), []) as Array).append([hid, TownLife.today(lv)])
	return {"ok": true, "text": word("sold", v), "price": gives(hid)}


func _shoe(t: TownLife, lv: Node, biz: Dictionary, hid: String) -> Dictionary:
	var vm := _mounts(lv)
	var v := _vars(t, lv, biz, hid)
	var cp := ValleyHorseKeep.num("shoes_cp")
	if not (hid in his_here(lv, biz["pos"])):
		return {"ok": false, "text": ""}
	if TownLife.money_of(lv.get(&"session"), TownLife._slot(lv)) < cp:
		return {"ok": false, "text": word("poor", v)}
	t.pay(lv, -cp)
	vm.keep_of(TownLife._slot(lv), hid)["shoes"] = ValleyHorseKeep.num("shoes_m")
	return {"ok": true, "text": word("shod", v), "price": cp}


# ------------------------------------------------------------------ a borrowed horse is asked back

## Once a look: a word on the day she is due, another the day after, and when the days of grace are over somebody fetches her: never from
## under him, never from before his eyes.
func _tick_hires(t: TownLife, lv: Node) -> void:
	var hires: Dictionary = _rec(lv)["hire"]
	if hires.is_empty():
		return
	var vm := _mounts(lv)
	var slot := TownLife._slot(lv)
	var today := TownLife.today(lv)
	for hid: String in hires.keys():
		var h: Dictionary = hires[hid]
		if not vm.is_lent(slot, hid):              # bought since, or gone from him some other way
			hires.erase(hid)
			continue
		var late := today - int(h["until"])
		var v := HorseStock.vars_of(hid).merged({"stable": h["stable"], "keeper": h["keeper"]}, true)      # theme-lint: ok (tokens of the theme's own words)
		if late >= 0 and int(h["told"]) == 0:
			h["told"] = 1
			if late == 0:
				vm._keep_tell(slot, hid, word("due", v))
		if late >= 1 and int(h["told"]) == 1:
			h["told"] = 2
			_think(t, lv, String(h["bid"]), int(StableYard.hire("late_friend")))
			vm._keep_tell(slot, hid, word("late", v))
		if late <= int(StableYard.hire("grace_days")) or planted == "no_pledge_kept" or String(vm.riding.get(slot, "")) == hid:
			continue
		var hb := vm.body(slot, hid)
		var a := vm._actor(slot)
		if hb != null and a != null and not vm.is_gone(slot, hid) and hb.mode != &"stabled" and _flat(hb.global_position, a.global_position) < StableYard.hire("not_before_him_m"):
			continue
		var b := HorseBook.of(lv.get(&"session"))
		if b != null and b.is_gone(slot, hid):     # somebody had taken her from him: now it is her owner's matter
			b.st(slot)["theft"] = {}
		_empty_bags(lv, slot, hid)
		if vm.let_go(slot, hid):
			hires.erase(hid)
			_think(t, lv, String(h["bid"]), int(StableYard.hire("fetched_friend")))
			vm._keep_tell(slot, hid, word("fetched" if int(h["pledge"]) > 0 else "fetched_friend", v))
			_drawn = "?"


## What was in her bags is his again: nobody keeps it.
static func _empty_bags(lv: Node, slot: int, hid: String) -> void:
	var dl := ValleyHorseDealings.of(lv)
	var b := HorseBook.of(lv.get(&"session"))
	if dl == null or b == null or not b.has_bags(slot, hid):
		return
	var led := dl._ledger(lv, slot)
	var cid := HorseBook.bag_id(hid)
	ValleyHorseDealings._reconcile(lv, slot)
	for r: Dictionary in led.goods_rows(slot, cid):
		led.move_goods(slot, String(r["id"]), int(r["count"]), cid, "")
	for it: ItemModel in led.list_away(slot, cid):
		led.submit_command(slot, "take_up", {"item_id": it.item_id})
	ValleyHorseDealings._reconcile(lv, slot)
	(b.st(slot)["bags"] as Dictionary).erase(hid)


static func _think(t: TownLife, lv: Node, bid: String, n: int) -> void:
	var biz := t.business(lv, bid)
	if not biz.is_empty():
		t._friend(t.state_of(lv, biz), n)


# ------------------------------------------------------------------ the hamlet's mare

func _field_page(t: TownLife, lv: Node, said: String) -> void:
	if mare_at.is_empty():
		return
	var row: Dictionary = mare_at["row"]
	var hid := String(row["hid"])
	var v := HorseStock.vars_of(hid).merged({"owner": mare_at["owner"], "n": VoiceWords.number(int(StableYard.parts(hid)["age"])) if int(StableYard.parts(hid)["age"]) < 13 else str(StableYard.parts(hid)["age"]),
		"cost": _money(int(row["price"])), "have": _money(TownLife.money_of(lv.get(&"session"), TownLife._slot(lv)))}, true)
	var lines: Array = (doc().get("words", {}) as Dictionary).get("field_yes" if bool(row["parts"]) else "field_no", [])
	var choices: Array = []
	if bool(row["parts"]) and said == "":
		var can := TownLife.money_of(lv.get(&"session"), TownLife._slot(lv)) >= int(row["price"])
		choices.append({"id": PART + ":field", "text": word("buy", v), "enabled": can, "hint": String(StableYard.fault_words(hid).get("told", "")) if can else word("poor", v)})
	choices.append({"id": "leave", "text": word("field_back"), "enabled": true, "hint": ""})
	var body := said if said != "" or lines.is_empty() else TownModel.fill(String(lines[int(row["line"]) % lines.size()]), v)
	t.open_part_page(lv, {"bid": PART + ":mare", "sid": mare_at["sid"], "kind": "", "name": "", "keeper": mare_at["owner"]}, PART, {"title": word("horse_title", v), "subtitle": word("field_sub", v),      # theme-lint: ok (keys of the theme's own words)
		"body": body, "facts": horse_facts(hid), "choices": choices, "show_hints": true})


func _field_buy(t: TownLife, lv: Node) -> Dictionary:
	var row: Dictionary = mare_at.get("row", {})
	if row.is_empty() or not bool(row["parts"]) or TownLife.money_of(lv.get(&"session"), TownLife._slot(lv)) < int(row["price"]):
		return {"ok": false, "text": ""}
	var hid := String(row["hid"])
	var v := HorseStock.vars_of(hid).merged({"owner": mare_at["owner"]}, true)
	t.pay(lv, -int(row["price"]))
	_to_him(t, lv, hid, "bought", {"sid": mare_at["sid"], "stable": String((mare_at["rec"] as Dictionary).get("name", "")), "keeper": mare_at["owner"], "door": mare_at["pos"]})      # theme-lint: ok (keys of the record)
	var said := word("field_bought", v)
	_field_page(t, lv, said)
	_drawn = "?"
	return {"ok": true, "text": said, "price": int(row["price"])}


# ------------------------------------------------------------------ in the open

## Every yard and every hamlet of the country, taken anew when the towns are.
func _take_places(t: TownLife, lv: Node) -> void:
	var rows := t.towns(lv)
	var key := "%s|%d" % [t._towns_key, t.region_plans]
	if key == _yards_key:
		return
	_yards_key = key
	_yards = []
	_fields = []
	for row: Dictionary in rows:
		var town: Dictionary = row["town"]
		for b: Dictionary in row["businesses"]:
			var k := house_kind(t, lv, b)
			if k != "" and b["pos"] is Vector3:
				_yards.append({"biz": b, "house": k, "town": town})
	var d := SettlementServices.design_of(lv)
	for rec: Dictionary in d.settlement_recs if d != null else []:
		if String(rec.get("tier", "")) != String((TownCatalog.top().get("tiers", {}) as Dictionary).get("order", ["", ""])[1]):
			continue
		var sid := "s%d" % int(rec.get("settlement_id", 0))
		var folk: Dictionary = t.town_of(lv, sid).get("people", {})
		var homes: Array = (rec["buildings"] as Array).filter(func(b: Dictionary) -> bool: return b.get("door") is Vector2 and not (folk.get(String(b.get("id", "")), []) as Array).is_empty())
		if homes.is_empty():
			continue
		var ent := ent_of("mare:" + String(rec.get("id", sid)))
		var home: Dictionary = homes[ent % homes.size()]
		_fields.append({"rec": rec, "sid": sid, "door": home["door"], "owner": String(folk[String(home["id"])][0]), "ent": ent})


## The nearest of `rows` within `within` of `at` by the place `of` gives it, {} for none.
static func _nearest(rows: Array, at: Vector2, within: float, of: Callable) -> Dictionary:
	var best := {}
	var bd := within
	for r: Dictionary in rows:
		var q: Vector2 = of.call(r)
		var dd := at.distance_to(q)
		if dd < bd:
			bd = dd
			best = r
	return best


func tick(tl: Object, lv: Node, dt: float) -> void:
	_wait -= dt
	if _wait > 0.0 or not (lv is LivingValley) or (lv as LivingValley).session == null:
		return
	_wait = LOOK_S
	var t := tl as TownLife
	if _mounts(lv) == null or _mounts(lv).terrain == null:
		return
	_tick_hires(t, lv)
	var at := TownCity._where(lv)
	var yard := {}
	var field := {}
	if at.is_finite():
		_take_places(t, lv)
		var m := _show("gone_m" if _drawn != "" else "seen_m")
		yard = _nearest(_yards, at, m, func(r: Dictionary) -> Vector2: return Vector2(r["biz"]["pos"].x, r["biz"]["pos"].z))
		if not yard.is_empty() and not t.is_open_now(lv, yard["biz"]):       # shut in for the night
			yard = {}
		if yard.is_empty():
			field = _nearest(_fields, at, m, func(r: Dictionary) -> Vector2: return r["door"])
	_here = yard
	var rows: Array = in_yard(t, lv, yard["biz"]) if not yard.is_empty() else []
	var mare := _mare_of(t, lv, field) if not field.is_empty() else {}
	var key := ""
	if not rows.is_empty():
		key = "%s|%s" % [yard["biz"]["bid"], str(rows.map(func(r: Dictionary) -> String: return r["hid"]))]
	elif not mare.is_empty():
		key = "%s|%s|%s" % [field["sid"], mare["hid"], mare["parts"]]
	if key == _drawn:
		return
	_drawn = key
	_clear(lv)
	if not rows.is_empty():
		_stand(lv, yard, rows)
	elif not mare.is_empty():
		_stand_mare(lv, field, mare)


func _mare_of(t: TownLife, lv: Node, field: Dictionary) -> Dictionary:
	var rec: Dictionary = field["rec"]
	var mare := StableYard.old_mare(facts(t, lv, t.town_of(lv, String(field["sid"])), rec, int(field["ent"])), TownLife.today(lv))
	return {} if mare.is_empty() or (_rec(lv)["got"] as Dictionary).has(mare["hid"]) else mare


func _clear(lv: Node) -> void:
	stands = []
	mare_at = {}
	var old := lv.get_node_or_null(NODE)
	if old != null:
		old.free()


func _stand(lv: Node, yard: Dictionary, rows: Array) -> void:
	var biz: Dictionary = yard["biz"]
	var n := mini(rows.size(), int(_show("most")))
	var places: Array = []
	while n > 0 and places.is_empty():
		places = row_by(lv, TownHorses._record(lv, String(biz["sid"])), Vector2(biz["pos"].x, biz["pos"].z), n)
		n -= 0 if not places.is_empty() else 1
	var hold := _hold(lv)
	for i in places.size():
		stands.append({"hid": rows[i]["hid"], "pos": places[i]["pos"], "yaw": places[i]["yaw"], "sold": false})
		_body(lv, hold, String(rows[i]["hid"]), places[i]["pos"], float(places[i]["yaw"]))


func _stand_mare(lv: Node, field: Dictionary, mare: Dictionary) -> void:
	var place := row_by(lv, field["rec"], field["door"], 1)
	if place.is_empty():
		return
	mare_at = {"row": mare, "rec": field["rec"], "sid": field["sid"], "owner": field["owner"], "pos": place[0]["pos"]}
	_body(lv, _hold(lv), String(mare["hid"]), place[0]["pos"], float(place[0]["yaw"]))


static func _hold(lv: Node) -> Node3D:
	var hold := Node3D.new()
	hold.name = NODE
	lv.add_child(hold)
	return hold


## A horse as those he can ride, but nobody's yet: she stands and breathes.
static func _body(lv: Node, hold: Node3D, hid: String, at: Vector3, yaw: float) -> void:
	var vm := _mounts(lv)
	var hb := HorseBody.new()
	hb.name = "Yard_" + hid
	hold.add_child(hb)
	hb.setup(hid, vm.terrain, vm.visuals)
	hb.owner_slot = -1
	hb.mode = &"idle"
	hb.place(at, yaw)


## `n` places side by side in the open near `door` in the place `rec`, on dry and even ground, clear of houses, streets, fields and the road's posts:
## [{pos: Vector3, yaw}], [] where there is none. The nearest that fits, the same every time.
static func row_by(lv: Node, rec: Dictionary, door: Vector2, n: int) -> Array:
	var vm := _mounts(lv)
	var posts := TownHorses.posts(lv)
	if rec.is_empty() or vm == null:
		return []
	var gy := vm.terrain.ground_y(door.x, door.y)
	for ring: Vector2 in ROWS:
		for k in 16:
			var out := Vector2.UP.rotated(TAU * k / 16.0)
			var mid := door + out * ring.x
			var row: Array = []
			for i in n:
				var p := mid + out.orthogonal() * (float(i) - (n - 1) * 0.5) * _show("apart_m")
				var y := vm.terrain.ground_y(p.x, p.y)
				if p.distance_to(door) < _show("door_m") or absf(y - gy) > 1.6 or vm.terrain.water_y(Vector3(p.x, y, p.y)) > y or not TownHorses._open_ground(rec, p) \
						or posts.any(func(q: Vector2) -> bool: return p.distance_to(q) < TownHorses.CLEAR_M):
					break
				row.append({"pos": Vector3(p.x, y, p.y), "yaw": atan2(out.x, out.y)})
			if row.size() == n:
				return row
	return []

class_name TownSavedFor
extends RefCounted
## Cloud W, a part of town life (docs/cloud/w/WORTH_WANTING.md): the one or two things of a place he can see, name and save for. The house it
## hangs in says so over its greeting and has a row for it; its page says what it is, what it does, the price, how many good days that is and
## what is wanting. He may set his heart on it: it goes on his map, and he is told when his purse is deep enough. In every other place near by
## somebody owns one and speaks of it (SettlementTalk, ValleyTalk). SavedFor decides which place has which.
##
## Kept per slot in TownLifeLog part "saved_for": {has {sid: [thing ids]}, aim {sid, id, told}, own {"sid|id": day it was bought},
## paid {"sid|id": day it was last collected}, said [talk keys]}. An item bought is the ledger's, a saddle ValleySaddle's.

const PART := "saved_for"
const PREFIX := PART + ":"
const ChartSource := preload("res://ui/map/chart_source.gd")

var _rows: Array = []                 # the country's places as SavedFor asks for them
var _rows_of: Array = []              # the towns they were read from
var _has := {}
var _has_key := ""
var _wait := 0.0
var _felt := {}                       # what -> true, for the ledger's revision `_felt_at`
var _felt_at := []


static func of(lv: Node) -> TownSavedFor:
	var tl := ValleyLife.of(lv).provider("townlife") as TownLife if lv is LivingValley else null
	return tl.handlers.get(PART) as TownSavedFor if tl != null else null


static func _rec(lv: Node) -> Dictionary:
	var r := TownLifeLog.of(lv.get(&"session")).part(TownLife._slot(lv), PART)
	for d: Array in [["has", {}], ["aim", {}], ["own", {}], ["paid", {}], ["said", []]]:
		if typeof(r.get(d[0])) != typeof(d[1]):
			r[d[0]] = d[1]
	return r


# ------------------------------------------------------------------ what hangs where

## {sid: [thing ids]} of the country he is in.
func country(tl: TownLife, lv: Node) -> Dictionary:
	var d := SettlementServices.design_of(lv)
	if d == null:
		return {}
	var towns: Array = tl.towns(lv)
	var key := "%d|%d|%d" % [d.get_instance_id(), TownLife._seed(lv.get(&"session")), TownLife._slot(lv)]
	if key == _has_key and is_same(towns, _rows_of):
		return _has
	var niche := {}
	for rec: Dictionary in d.settlement_recs:
		niche["s%d" % int(rec.get("settlement_id", 0))] = [String(rec.get("niche", ""))] + (rec.get("niche_more", []) as Array)
	_rows = []
	for e: Dictionary in towns:
		var t: Dictionary = e["town"]
		if t["sid"] != TownLife.VALLEY_SID and niche.has(t["sid"]):
			_rows.append({"sid": t["sid"], "niches": niche[t["sid"]], "tier": t.get("tier", ""), "pos": t["centre"],
				"kinds": (e["businesses"] as Array).map(func(b: Dictionary) -> String: return String(b["kind"]))})
	var rec := _rec(lv)
	_has = SavedFor.of_country(_rows, rec["has"])
	rec["has"] = _has.duplicate(true)
	_has_key = key
	_rows_of = towns
	return _has


## The other places that have such a thing, as sids, the nearest to `sid` first. The home valley lies about the middle of the land.
func _near(tl: TownLife, lv: Node, sid: String) -> Array:
	var c := country(tl, lv)
	var at: Variant = tl.town_of(lv, sid).get("centre")
	var mid: Vector2 = at if at is Vector2 else Vector2.ZERO
	var out := _rows.filter(func(r: Dictionary) -> bool: return String(r["sid"]) != sid and not (c.get(r["sid"], []) as Array).is_empty())
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["pos"] as Vector2).distance_squared_to(mid) < (b["pos"] as Vector2).distance_squared_to(mid))
	return out.map(func(r: Dictionary) -> String: return String(r["sid"]))


## The house thing `id` hangs in at `sid`, {} when it stands no longer.
static func house_of(tl: TownLife, lv: Node, sid: String, id: String) -> Dictionary:
	var here := tl.businesses(lv).filter(func(b: Dictionary) -> bool: return String(b["sid"]) == sid)
	var k := SavedFor.house_in(here.map(func(b: Dictionary) -> String: return String(b["kind"])), SavedFor.thing(id))
	for b: Dictionary in here:
		if String(b["kind"]) == k:
			return b
	return {}


## The ids that hang in the house `biz`.
func at_house(tl: TownLife, lv: Node, biz: Dictionary) -> Array:
	var sid := String(biz.get("sid", ""))
	var given: Array = (_rec(lv)["own"] as Dictionary).keys().filter(func(k: String) -> bool: return k.get_slice("|", 0) == sid).map(func(k: String) -> String: return k.get_slice("|", 1))
	var hung: Array = country(tl, lv).get(sid, [])
	return (hung + given.filter(func(id: String) -> bool: return not hung.has(id) and has(lv, sid, id))).filter(func(id: String) -> bool: return String(house_of(tl, lv, sid, id).get("bid", "")) == String(biz["bid"]))


## Everything the words of thing `id` at `sid` may ask for.
static func vars(tl: TownLife, lv: Node, sid: String, id: String) -> Dictionary:
	var t := SavedFor.thing(id)
	var b := house_of(tl, lv, sid, id)
	var v := {"town": String(tl.town_of(lv, sid).get("name", "")), "house": String(b.get("name", "")), "keeper": String(b.get("keeper", "")), "price": int(t["price"]),
		"money": String(TownCatalog.top().get("money_word", ""))}
	v["a"] = TownModel.fill(String(t["a"]), v)
	v["name"] = TownModel.fill(String(t["name"]), v)
	return v


# ------------------------------------------------------------------ is it his

static func _key(sid: String, id: String) -> String:
	return sid + "|" + id


## Whether he owns it for good: a share or a bed by the book, a saddle by the stable's. An item is his to lose, so it is never "had".
static func has(lv: Node, sid: String, id: String) -> bool:
	var g: Dictionary = SavedFor.thing(id).get("gives", {})
	if g.has("tack"):
		var sd := ValleySaddle.find(lv)
		return sd != null and sd.owns_item(TownLife._slot(lv), String(g["tack"]))
	return not g.has("item") and (_rec(lv)["own"] as Dictionary).has(_key(sid, id))


## Days until the next is ready, 0 when one hangs there.
static func bench_days(lv: Node, sid: String, id: String) -> int:
	var own: Dictionary = _rec(lv)["own"]
	if not (SavedFor.thing(id)["gives"] as Dictionary).has("item") or not own.has(_key(sid, id)):
		return 0
	return maxi(0, int(own[_key(sid, id)]) + int(SavedFor.rule("again_days")) - TownLife.today(lv))


## Copper laid by for him at `sid` for the share `id`.
static func laid_by(lv: Node, sid: String, id: String) -> int:
	var sh: Dictionary = (SavedFor.thing(id).get("gives", {}) as Dictionary).get("share", {})
	var paid: Dictionary = _rec(lv)["paid"]
	if sh.is_empty() or not paid.has(_key(sid, id)):
		return 0
	return int(sh["cp"]) * clampi(TownLife.today(lv) - int(paid[_key(sid, id)]), 0, int(sh["most"]))


# ------------------------------------------------------------------ the card

func extra_body(tl: Object, lv: Node, biz: Dictionary, st: Dictionary) -> String:
	var t := tl as TownLife
	if t.banned(st) or not t.is_open_now(lv, biz):
		return ""
	var out: PackedStringArray = []
	for id: String in at_house(t, lv, biz):
		if not has(lv, String(biz["sid"]), id) and bench_days(lv, String(biz["sid"]), id) == 0:
			out.append(TownModel.fill(String(SavedFor.thing(id)["hangs"]), vars(t, lv, String(biz["sid"]), id)))
	return "\n\n".join(out)


func extra_choices(tl: Object, lv: Node, biz: Dictionary, st: Dictionary) -> Array:
	var t := tl as TownLife
	if t.banned(st) or not t.is_open_now(lv, biz) or t.manner_of(lv, biz) == "refuse":
		return []
	var sid := String(biz["sid"])
	var out: Array = []
	for id: String in at_house(t, lv, biz):
		var v := vars(t, lv, sid, id)
		var g: Dictionary = SavedFor.thing(id)["gives"]
		if not has(lv, sid, id):
			out.append({"id": PREFIX + "see:" + id, "text": SavedFor.word("row", v), "enabled": true, "hint": SavedFor.word("row_hint", v)})
		elif g.has("bed"):
			var shut := t.no_bed(lv)
			out.append({"id": PREFIX + "sleep:" + id, "text": SavedFor.word("sleep", v), "enabled": shut == "", "hint": shut if shut != "" else SavedFor.word("sleep_hint", v)})
		elif g.has("share"):
			var n := laid_by(lv, sid, id)
			out.append({"id": PREFIX + "take:" + id, "text": SavedFor.word("collect" if n > 0 else "collect_none", v.merged({"n": n})), "enabled": n > 0, "hint": SavedFor.word("collect_hint", v)})
	return out


## Why he cannot buy it now, "" when he can.
static func why_not(tl: TownLife, lv: Node, sid: String, id: String) -> String:
	var t := SavedFor.thing(id)
	var slot := TownLife._slot(lv)
	var n := bench_days(lv, sid, id)
	if n > 0:
		return SavedFor.word("bench_one" if n == 1 else "bench", {"n": n})
	if String(t.get("needs", "")) == "mount" and not ValleyMounts.of(lv).owns_horse(slot):
		return SavedFor.word("no_mount")
	var have := TownLife.money_of(lv.get(&"session"), slot)
	return "" if have >= int(t["price"]) else SavedFor.word("short", vars(tl, lv, sid, id).merged({"have": have, "left": int(t["price"]) - have}))


func _page(tl: TownLife, lv: Node, biz: Dictionary, id: String, said: String) -> void:
	var sid := String(biz["sid"])
	var t := SavedFor.thing(id)
	var v := vars(tl, lv, sid, id)
	var no := why_not(tl, lv, sid, id)
	var aim: Dictionary = _rec(lv)["aim"]
	var aimed := String(aim.get("sid", "")) == sid and String(aim.get("id", "")) == id
	var choices: Array = [{"id": PREFIX + "buy:" + id, "text": SavedFor.word("buy", v), "enabled": no == "", "hint": no if no != "" else SavedFor.word("buy_hint", v)}]
	choices.append({"id": PREFIX + ("unaim:" if aimed else "aim:") + id, "text": SavedFor.word("unaim" if aimed else "aim", v), "enabled": true, "hint": "" if aimed else SavedFor.word("aim_hint", v)})
	choices.append({"id": "back", "text": TownCatalog.word("back"), "enabled": true, "hint": ""})
	tl.show_page(lv, PART, {"title": _upper(v["name"]), "subtitle": "%s, %s" % [v["keeper"], v["town"]],
		"body": said if said != "" else TownModel.fill(String(t["body"]), v),
		"facts": [{"k": SavedFor.word("fact_does"), "v": TownModel.fill(String(t["does"]), v)},
			{"k": SavedFor.word("fact_price"), "v": "%d %s" % [v["price"], v["money"]]},
			{"k": SavedFor.word("fact_days"), "v": SavedFor.word("days", {"n": SavedFor.days(int(v["price"]))})},
			{"k": SavedFor.word("fact_have"), "v": "%d %s" % [TownLife.money_of(lv.get(&"session"), TownLife._slot(lv)), v["money"]]}],
		"choices": choices, "show_hints": true})


static func _upper(s: String) -> String:
	return s.substr(0, 1).to_upper() + s.substr(1)


func choose(tl: Object, lv: Node, biz: Dictionary, choice: String) -> Dictionary:
	var t := tl as TownLife
	var a := choice.split(":")
	var id := a[2]
	var sid := String(biz["sid"])
	if not at_house(t, lv, biz).has(id):
		return {"ok": false, "text": ""}
	var rec := _rec(lv)
	var v := vars(t, lv, sid, id)
	var out := {"ok": true, "text": ""}
	match a[1]:
		"see":
			_page(t, lv, biz, id, "")
		"aim":
			rec["aim"] = {"sid": sid, "id": id, "told": TownLife.money_of(lv.get(&"session"), TownLife._slot(lv)) >= int(v["price"])}
			ChartSource.set_pin(lv, TownLife._slot(lv), Vector2(biz["pos"].x, biz["pos"].z), "%s: %s" % [v["house"], v["name"]])
			out["text"] = SavedFor.word("aimed", v)
			_page(t, lv, biz, id, out["text"])
		"unaim":
			rec["aim"] = {}
			out["text"] = SavedFor.word("unaimed", v)
			_page(t, lv, biz, id, out["text"])
		"buy":
			out = buy(t, lv, biz, id)
			if bool(out["ok"]):
				t.present_main(lv, out["text"])
			else:
				_page(t, lv, biz, id, out["text"])
		"take":
			var n := laid_by(lv, sid, id)
			var hard := not t.crises_at(lv, sid).is_empty()
			if n > 0 and not hard:
				t.pay(lv, n)
				(rec["paid"] as Dictionary)[_key(sid, id)] = TownLife.today(lv)
			out = {"ok": n > 0 and not hard, "text": SavedFor.word("trouble" if hard else "collected", v.merged({"n": n}))}
			t.present_main(lv, out["text"])
		"sleep":
			out = _to_bed(t, lv, biz, v)
	return out


## Pays for thing `id` and makes it his: {ok, text, item_id?}.
func buy(tl: TownLife, lv: Node, biz: Dictionary, id: String) -> Dictionary:
	var sid := String(biz["sid"])
	var no := SavedFor.word("no_sleep") if has(lv, sid, id) else why_not(tl, lv, sid, id)
	if no != "":
		return {"ok": false, "text": no}
	var s := lv.get(&"session") as ValleySession
	var slot := TownLife._slot(lv)
	var g: Dictionary = SavedFor.thing(id)["gives"]
	var v := vars(tl, lv, sid, id)
	var out := {"ok": true, "text": SavedFor.word("bought_bed" if g.has("bed") else ("bought_share" if g.has("share") else "bought"), v)}
	if g.has("item"):                      # made and in his pack before a copper is taken
		var r := give(lv, id, int(tl.town_of(lv, sid).get("settlement_id", 0)))
		if not bool(r.get("ok", false)):
			return {"ok": false, "text": String(r.get("error", ""))}
		out["item_id"] = int(r["item_id"])
	elif g.has("tack"):
		if not ValleySaddle.of(lv).take(slot, String(g["tack"])):
			return {"ok": false, "text": SavedFor.word("no_mount")}
	tl.pay(lv, -int(v["price"]))
	var rec := _rec(lv)
	(rec["own"] as Dictionary)[_key(sid, id)] = TownLife.today(lv)
	if g.has("share"):
		(rec["paid"] as Dictionary)[_key(sid, id)] = TownLife.today(lv)
	if String((rec["aim"] as Dictionary).get("id", "")) == id and String(rec["aim"]["sid"]) == sid:
		rec["aim"] = {}
	TownMemory.note(s, slot, int(tl.town_of(lv, sid).get("settlement_id", 0)), String(biz.get("keeper", "")), "bought", v["a"])
	return out


## Gives him the thing or gift `id` of the file for nothing: an item into his pack, made in settlement `sid_n`; a bed or a share there is his
## from today. `by`: who made it, and it is called after them ("Maronia's knife"). {ok, name, item_id?}: the name is what one says of it.
## Lane MQ: a village's matter pays with this; the gifts of a niche are SavedFor.gifts_of(rec["niche"]).
static func give(lv: Node, id: String, sid_n: int, by := "") -> Dictionary:
	var s := lv.get(&"session") as ValleySession
	var g: Dictionary = SavedFor.thing(id).get("gives", {})
	if g.has("bed") or g.has("share"):
		return {"ok": own_it(lv, sid_n, id), "name": TownModel.fill(String(SavedFor.thing(id)["a"]), {"town": s.recorded_name(sid_n)})}
	var it := SavedFor.make(s, id, sid_n)
	if it == null:
		return {"ok": false, "error": "", "name": ""}
	if by != "":
		it.display_name = SavedFor.word("by", {"by": by, "noun": String(SavedFor.thing(id).get("noun", SavedFor.thing(id)["name"]))})
	var gear := PlayerGear.of(s, TownLife._slot(lv))
	it.owner_of_record = int(gear.ledger.slot_state(gear.slot).get("person_id", 0))
	return gear.take_new(it).merged({"name": it.display_name})


## A share or a bed made over to him without money (lane MQ: a village's thanks). False when he has it, or it is no such thing.
static func own_it(lv: Node, sid_n: int, id: String) -> bool:
	var sid := "s%d" % sid_n
	var g: Dictionary = SavedFor.thing(id).get("gives", {})
	if not (g.has("bed") or g.has("share")) or has(lv, sid, id):
		return false
	var rec := _rec(lv)
	(rec["own"] as Dictionary)[_key(sid, id)] = TownLife.today(lv)
	(rec["paid"] as Dictionary)[_key(sid, id)] = TownLife.today(lv)
	return true


## A bowl first, then his own bed: the one way to sleep, with no money asked.
func _to_bed(tl: TownLife, lv: Node, biz: Dictionary, v: Dictionary) -> Dictionary:
	var no := tl.no_bed(lv)
	if no != "":
		tl.present_main(lv, no)
		return {"ok": false, "text": no}
	var st := tl.state_of(lv, biz)
	var rows: Array = (TownCatalog.kind(String(biz["kind"])).get("stock", []) as Array).filter(func(r: Dictionary) -> bool: return (r.get("use", {}) as Dictionary).has("eat"))
	if not rows.is_empty():
		tl.apply_effects(lv, biz, st, [{"eat": rows[0]["use"]["eat"]}])
	tl.apply_effects(lv, biz, st, [{"sleep": true}])
	tl.put_down()
	return {"ok": true, "text": SavedFor.word("sleep", v), "slept": true}


# ------------------------------------------------------------------ told of

## What the keepers of `sid` say of the thing their neighbour has (TownAbout), the nearest one's.
func about_more(tl: Object, lv: Node, sid: String) -> Array:
	var t := tl as TownLife
	var c := country(t, lv)
	var out: Array = []
	var from: Array = [sid] if c.has(sid) else []
	from.append_array(_near(t, lv, sid).slice(0, 1))
	for o: String in from:
		for id: String in (c.get(o, []) as Array).slice(0, 1):
			if not house_of(t, lv, o, id).is_empty():
				out.append(_upper(SavedFor.word("about", vars(t, lv, o, id))))
	return out


## The thing the resident `key` owns, {sid, id} or {}: in every place one grown person for each neighbour's first thing.
func owned_by(tl: TownLife, lv: Node, key: String) -> Dictionary:
	var c := country(tl, lv)
	var crowd := SettlementTalk.crowd_of(lv)
	var a := crowd.agent(key) if crowd != null else null
	if a == null or a.age == "child":
		return {}
	var here := "s%d" % int(a.town.rec.get("settlement_id", 0))
	var all: Array = a.town.agents.filter(func(x: SettlementCrowd.Agent) -> bool: return x.age != "child")
	return _owner_at(tl, lv, c, here, all.map(func(x: SettlementCrowd.Agent) -> String: return x.key), key)


func _owner_at(tl: TownLife, lv: Node, c: Dictionary, here: String, keys: Array, key: String) -> Dictionary:
	keys.sort()
	var me := tl.town_of(lv, here)
	var at: Variant = me.get("centre")
	var used := {}
	for r: Dictionary in _rows:
		if String(r["sid"]) == here or keys.is_empty() or (at is Vector2 and (r["pos"] as Vector2).distance_to(at) > SavedFor.rule("owner_near_m")):
			continue
		for id: String in (c.get(r["sid"], []) as Array).slice(0, 1):
			var i := absi(hash("%d|%s|%s|%s" % [TownLife._seed(lv.get(&"session")), here, r["sid"], id])) % keys.size()
			while used.has(i) and used.size() < keys.size():
				i = (i + 1) % keys.size()
			used[i] = true
			if String(keys[i]) == key and not house_of(tl, lv, String(r["sid"]), id).is_empty():
				return {"sid": String(r["sid"]), "id": id}
	return {}


## In the home valley, whose people are named: the file's `home_owners`, one for each neighbour's first thing, the nearest first.
func _owned_at_home(tl: TownLife, lv: Node, key: String) -> Dictionary:
	var c := country(tl, lv)
	var i := (SavedFor.doc().get("home_owners", []) as Array).find(key)
	var near := _near(tl, lv, TownLife.VALLEY_SID) if i >= 0 else []
	if i < 0 or near.size() <= i:
		return {}
	var id := String(c[near[i]][0])
	return {} if house_of(tl, lv, near[i], id).is_empty() else {"sid": near[i], "id": id}


## The home valley's own talk (ValleyTalk): the owner's row, and his answer.
func decorate_talk(tl: Object, lv: Node, out: Dictionary, key: String) -> Dictionary:
	var o := _owned_at_home(tl as TownLife, lv, key)
	return out if o.is_empty() or String(out.get("outcome", "")).begins_with(PART) else _with_row(lv, tl as TownLife, out, o)


func answer(tl: Object, lv: Node, _choice: String) -> Array:
	var talk := ValleyTalk.of(lv)
	var o := _owned_at_home(tl as TownLife, lv, talk._resident_key(talk.talking))
	return [[], ""] if o.is_empty() else [[TownModel.fill(String(SavedFor.thing(o["id"])["owner"]), vars(tl as TownLife, lv, o["sid"], o["id"]))] + _tell(lv, tl as TownLife, o), PART]


static func _with_row(lv: Node, tl: TownLife, resp: Dictionary, o: Dictionary) -> Dictionary:
	var menu: Array = (resp.get("menu", []) as Array).duplicate()
	menu.insert(maxi(0, menu.size() - 1), {"id": PREFIX + "ask", "label": SavedFor.word("ask_owner", vars(tl, lv, o["sid"], o["id"]))})
	resp["menu"] = menu
	return resp


## Who has it, where and for how much; the house goes on his map.
static func _tell(lv: Node, tl: TownLife, o: Dictionary) -> Array:
	var v := vars(tl, lv, o["sid"], o["id"])
	var b := house_of(tl, lv, o["sid"], o["id"])
	ChartSource.set_pin(lv, TownLife._slot(lv), Vector2(b["pos"].x, b["pos"].z), "%s: %s" % [v["house"], v["name"]])
	return [SavedFor.word("owner_tells", v), SavedFor.word("marked", v)]


## What the owner of one says of it by themselves, the first time only: "" for anybody else. It stands in the place of their own small word.
static func speaks(lv: Node, key: String) -> String:
	var me := of(lv)
	var tl := ValleyLife.of(lv).provider("townlife") as TownLife if me != null else null
	var o := me.owned_by(tl, lv, key) if me != null else {}
	if o.is_empty() or (_rec(lv)["said"] as Array).has(key):
		return ""
	(_rec(lv)["said"] as Array).append(key)
	return TownModel.fill(String(SavedFor.thing(o["id"])["owner"]), vars(tl, lv, o["sid"], o["id"]))


## The row to ask an owner where it came from, in a place of the country (SettlementTalk).
static func ask_row(lv: Node, resp: Dictionary, key: String) -> Dictionary:
	var me := of(lv)
	var tl := ValleyLife.of(lv).provider("townlife") as TownLife if me != null else null
	var o := me.owned_by(tl, lv, key) if me != null else {}
	return resp if o.is_empty() else _with_row(lv, tl, resp, o)


## ... and the answer.
static func told(lv: Node, key: String) -> Array:
	var me := of(lv)
	var tl := ValleyLife.of(lv).provider("townlife") as TownLife if me != null else null
	var o := me.owned_by(tl, lv, key) if me != null else {}
	return [] if o.is_empty() else _tell(lv, tl, o)


# ------------------------------------------------------------------ on the frame

## His purse is deep enough for what he set his heart on: said once.
func tick(tl: Object, lv: Node, dt: float) -> void:
	_wait -= dt
	if _wait > 0.0 or lv.get(&"session") == null:
		return
	_wait = SavedFor.rule("poll_s")
	var aim: Dictionary = _rec(lv)["aim"]
	if aim.is_empty() or bool(aim.get("told", false)):
		return
	var id := String(aim["id"])
	if SavedFor.thing(id).is_empty() or TownLife.money_of(lv.get(&"session"), TownLife._slot(lv)) < int(SavedFor.thing(id)["price"]):
		return
	aim["told"] = true
	(tl as TownLife)._toast(lv, SavedFor.word("ready", vars(tl as TownLife, lv, String(aim["sid"]), id)))


## Whether something he wears or has on him does `what` (ValleyPlaces.felt asks): read anew only when his things change.
static func felt(lv: Node, slot: int, what: String) -> bool:
	var me := of(lv)
	var s := lv.get(&"session") as ValleySession if me != null else null
	if s == null or s.m9_world == null or s.m9_world.item_ledger == null:
		return false
	var led: ItemLedger = s.m9_world.item_ledger
	var at := [led.get_instance_id(), led.revision, slot]
	if at != me._felt_at:
		me._felt_at = at
		me._felt = {}
		var gear := PlayerGear.of(s, slot)
		for it: ItemModel in led.list_items(slot):
			if it.craft_spec.has(SavedFor.KEY):
				for w: String in (SavedFor.thing(String(it.craft_spec[SavedFor.KEY])).get("felt", []) as Array):
					if SavedFor.does(it, w, gear.slot_of(it.item_id) != ""):
						me._felt[w] = true
	return me._felt.has(what)

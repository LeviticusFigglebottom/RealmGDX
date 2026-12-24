class_name ValleyOrders
extends RefCounted
## Lane N (docs/cloud/n/reach/month.md): a neighbour's order at the produce buyer. Every few days somebody of Belorgard, by
## name, wants a few measures of one good for a purpose of their own, by a day. Whoever promises it and brings it in time is
## paid what the good is worth with the stalls empty (never the glutted price), the neighbour thinks better of him, and
## some days later tells him to his face what came of it. A promise broken is remembered too. The good asked for is one
## the player has not been selling: that is the reason for a second trade.
##
## The rules here are pure (records and data in, records out); ValleyLand holds the slot's record, shows the choices on the
## buyer's card, takes the goods and pays. Data: data/ai/land.json `orders`. The record (saved by ValleyLandSave):
##   order {id, good, qty, until, pay, taken, and in a country town sid, who}   order_next (day)   thanks {id, day, (sid, who)}   order_last (the ids of the last few, "a,b,c")   orders_done
## Bounded: one order at a time, a gap after each. Draws: RealmRng on ValleyLand's stream, by day and slot.

static func cfg() -> Dictionary:
	return ValleyLand.cfg("orders")


static func kind(id: String) -> Dictionary:
	for k: Dictionary in (cfg().get("kinds", []) as Array) + (cfg().get("town_kinds", []) as Array):
		if String(k["id"]) == id:
			return k
	return {}


## How many of what kind `k` asks for make one measure: 1, or the field's bunches a measure when it counts bunches.
static func per(k: Dictionary) -> int:
	return ValleyLand.per_measure(String(k["good"])) if k.has("bunches") else 1


## What he has of what `k` asks for: `goods` measures in the pack, for bunches with those hanging in the barn (`hung`).
static func have(k: Dictionary, goods: int, hung: int) -> int:
	return goods * per(k) + (hung if k.has("bunches") else 0)


## Handing over `qty` for `k`: [measures out of the pack, bunches left hanging in the barn]. The loose ones go first; a
## measure is opened only for what they lack.
static func hand_over(k: Dictionary, qty: int, hung: int) -> Vector2i:
	if not k.has("bunches"):
		return Vector2i(qty, hung)
	var lack := maxi(0, qty - hung)
	var opened := ceili(float(lack) / float(per(k)))
	return Vector2i(opened, hung + opened * per(k) - qty)


## The order kinds that may be asked now: none of the last few (`last`, "a,b,c"), in season, the asker alive (`lives`: Callable(key) ->
## bool), the good the least glutted first (`glut`: Callable(good) -> int), data order among equals.
static func candidates(last: String, season: String, lives: Callable, glut: Callable) -> Array:
	var out: Array = []
	var recent := last.split(",", false)
	for k: Dictionary in cfg().get("kinds", []):
		if String(k["id"]) in recent or (k.has("seasons") and not (season in (k["seasons"] as Array))):
			continue
		if not bool(lives.call(String(k["who"]))):
			continue
		out.append(k)
	var at := {}
	for i in out.size():
		at[String((out[i] as Dictionary)["id"])] = i
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ga := int(glut.call(String(a["good"])))
		var gb := int(glut.call(String(b["good"])))
		return ga < gb if ga != gb else int(at[String(a["id"])]) < int(at[String(b["id"])]))
	# What he has filled the stalls with is not asked for while anything else is.
	var fresh := out.filter(func(k2: Dictionary) -> bool: return int(glut.call(String(k2["good"]))) < int(ValleyLand.cfg("market").get("notice_at_bp", 1200)))
	return fresh if not fresh.is_empty() else out


## The day's turn for one slot's record on day `d`. Changes `rec`; returns what happened: "" | "lapsed" | "gone" | "asked".
## `draw`: Callable(salt, lo, hi) -> int; `worth`: Callable(good) -> copper a unit with the stalls empty.
static func turn(rec: Dictionary, d: int, cands: Array, draw: Callable, worth: Callable) -> String:
	var c := cfg()
	var o: Dictionary = rec.get("order", {})
	if not o.is_empty():
		if d <= int(o["until"]):
			return ""
		rec["order_last"] = _noted(rec, String(o["id"]))
		rec["order_next"] = d + int(c.get("gap_days", 2))
		rec["order"] = {}
		return "lapsed" if int(o.get("taken", 0)) == 1 else "gone"
	if int(rec.get("order_next", -1)) < 0:
		rec["order_next"] = d + int(c.get("first_after_days", 2))
	if d < int(rec["order_next"]) or cands.is_empty():
		return ""
	# Among the goods the stalls want most: the first half of the list, at least three.
	var k: Dictionary = cands[int(draw.call(1, 0, mini(cands.size(), maxi(3, cands.size() / 2)) - 1))]
	var n: Array = k["n"]
	var qty := int(draw.call(2, int(n[0]), int(n[1])))
	# A wish for bunches is worth its part of a measure.
	var pay := int(round(float(worth.call(String(k["good"])) * qty) / float(per(k)) * (1.0 + float(c.get("pay_over_bp", 500)) / 10000.0)))
	rec["order"] = {"id": String(k["id"]), "good": String(k["good"]), "qty": qty, "until": d + int(k.get("days", c.get("open_days", 5))), "pay": pay, "taken": 0}
	return "asked"


## A wish in a country town `sid` (ValleyTownHouse: asked at the house that buys there), on the day he asks: the same one
## promise at a time and the same gaps as at home, but it waits for nobody to post it. `askers`: {kind id: who wants it},
## the town's own tradesmen. A wish of another town he never promised gives way. "" | "asked".
static func ask_in_town(rec: Dictionary, d: int, sid: int, askers: Dictionary, glut: Callable, draw: Callable, worth: Callable) -> String:
	# The gap is one after an order; before his first nobody makes him wait.
	if int((rec.get("order", {}) as Dictionary).get("taken", 0)) == 1 or (d < int(rec.get("order_next", -1)) and String(rec.get("order_last", "")) != ""):
		return ""
	var recent := String(rec.get("order_last", "")).split(",", false)
	var cands := (cfg().get("town_kinds", []) as Array).filter(func(k: Dictionary) -> bool: return askers.has(String(k["id"])) and not String(k["id"]) in recent)
	var fresh := cands.filter(func(k2: Dictionary) -> bool: return int(glut.call(String(k2["good"]))) < int(ValleyLand.cfg("market").get("notice_at_bp", 1200)))
	if not fresh.is_empty():
		cands = fresh
	if cands.is_empty():
		return ""
	var was := int(rec.get("order_next", -1))
	rec["order_next"] = d
	rec["order"] = {}
	var got := turn(rec, d, cands, draw, worth)
	rec["order_next"] = was
	if got == "asked":
		(rec["order"] as Dictionary).merge({"sid": sid, "who": String(askers[String((rec["order"] as Dictionary)["id"])])})
	return got


static func _noted(rec: Dictionary, id: String) -> String:
	var l := String(rec.get("order_last", "")).split(",", false)
	l.append(id)
	return ",".join(l.slice(-maxi(1, int(cfg().get("recent", 5)))))


## A wish turned down before it was promised: no ill will, and the next one comes after the gap.
static func pass_by(rec: Dictionary, d: int) -> void:
	rec["order_last"] = _noted(rec, String((rec["order"] as Dictionary)["id"]))
	rec["order_next"] = d + int(cfg().get("gap_days", 2))
	rec["order"] = {}


## The order is brought: the record after it, with the thanks still to come.
static func fulfil(rec: Dictionary, d: int) -> void:
	var o: Dictionary = rec["order"]
	rec["order_last"] = _noted(rec, String(o["id"]))
	rec["order_next"] = d + int(cfg().get("gap_days", 2))
	rec["thanks"] = {"id": String(o["id"]), "day": d + int(cfg().get("thanks_after_days", 3))}
	if o.has("sid"):
		(rec["thanks"] as Dictionary).merge({"sid": int(o["sid"]), "who": String(o["who"])})
	rec["orders_done"] = int(rec.get("orders_done", 0)) + 1
	rec["order"] = {}


## A record as a save may hold it: "" when it is well formed.
static func validate(d: Dictionary) -> String:
	for m: String in ["order", "thanks"]:
		if not d.has(m):
			continue
		if not (d[m] is Dictionary):
			return "%s must be a Dictionary" % m  # l10n: ok (a save's fault, for the log)
		var r: Dictionary = d[m]
		if r.is_empty():
			continue
		if not (r.get("id") is String):
			return "%s.id must be text" % m  # l10n: ok (a save's fault, for the log)
		for k: String in (["qty", "until", "pay", "taken"] if m == "order" else ["day"]):
			if not ValleyLandSave._whole(r.get(k)) or int(r[k]) < 0:
				return "%s.%s must be a whole number" % [m, k]  # l10n: ok (a save's fault, for the log)
		if r.has("sid") and (not ValleyLandSave._whole(r["sid"]) or int(r["sid"]) <= 0 or not (r.get("who") is String)):
			return "%s.sid and who must name a town and a person" % m  # l10n: ok (a save's fault, for the log)
	return ""


## The save's part of a slot (only when there is anything to keep, so other saves keep their old bytes), and back.
static func put(out: Dictionary, rec: Dictionary) -> void:
	for m: String in ["order", "thanks"]:
		var r: Dictionary = rec.get(m, {})
		if r.is_empty():
			continue
		var w := {"id": String(r["id"])}
		if m == "order":
			w["good"] = String(r["good"])
		for k: String in (["qty", "until", "pay", "taken"] if m == "order" else ["day"]):
			w[k] = int(r[k])
		if r.has("sid"):        # a country town's wish: which town, and who
			w["sid"] = int(r["sid"])
			w["who"] = String(r["who"])
		out[m] = w
	for i: String in ["order_next", "orders_done"]:
		if int(rec.get(i, -1 if i == "order_next" else 0)) > 0:
			out[i] = int(rec[i])
	if String(rec.get("order_last", "")) != "":
		out["order_last"] = String(rec["order_last"])


static func take(rec: Dictionary, d: Dictionary) -> void:
	put(rec, d)
	if rec.has("order") and kind(String((rec["order"] as Dictionary)["id"])).is_empty():
		rec.erase("order")           # an order the data no longer knows is dropped
	if rec.has("thanks") and kind(String((rec["thanks"] as Dictionary)["id"])).is_empty():
		rec.erase("thanks")

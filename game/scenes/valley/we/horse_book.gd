class_name HorseBook
extends RefCounted
## What a player's dealings in horses have come to (cloud WE, docs/cloud/we/horse.md): whose horse he rode off on and how
## that stands, which of his own wear saddlebags, the sign that somebody had an eye on his, and where she is kept when she was
## taken. Per player slot, plain values only: it is saved inside the slot's horses (ValleyMountSave, TRVL, key `goods`),
## and a slot with nothing here writes nothing, so an old save opens as it was. No nodes and no dice here; the walked
## half is ValleyHorseDealings.

const META := &"we_horse_book"

var _slots: Dictionary = {}


static func of(session: Object) -> HorseBook:
	var zzt := Time.get_ticks_usec()
	if session == null or not is_instance_valid(session):
		return null
	zzt = LoadTrace.zz(zzt, "horse_book.gd of:17")
	if session.has_meta(META):
		return session.get_meta(META) as HorseBook
	zzt = LoadTrace.zz(zzt, "horse_book.gd of:19")
	var b := HorseBook.new()
	zzt = LoadTrace.zz(zzt, "horse_book.gd of:20")
	session.set_meta(META, b)
	zzt = LoadTrace.zz(zzt, "horse_book.gd of:21")
	return b


static func _fresh() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"others": {}, "bags": {}, "theft": {}, "sign_tick": -1, "sign_horse": "", "last_theft": -1, "night": -1,
		"left_tick": -1, "active": ""}


func st(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not _slots.has(slot):
		_slots[slot] = _fresh()
	zzt = LoadTrace.zz(zzt, "horse_book.gd st:32")
	return _slots[slot]


## How another's horse stands with this player: {st: home | taken | sold, ev, tick, known, named, asked, times, paid}.
func other(slot: int, hid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var o: Dictionary = st(slot)["others"]
	zzt = LoadTrace.zz(zzt, "horse_book.gd other:38")
	if not o.has(hid):
		return {"st": "home", "ev": 0, "tick": 0, "known": false, "named": true, "asked": -1, "times": 0, "paid": false}
	zzt = LoadTrace.zz(zzt, "horse_book.gd other:40")
	return o[hid]


func set_other(slot: int, hid: String, row: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	(st(slot)["others"] as Dictionary)[hid] = row


func has_bags(slot: int, hid: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return bool((st(slot)["bags"] as Dictionary).get(hid, false))


## The player's own horse that somebody has ({} none): {horse, tick, at: [x, z], den: [x, z], told, vouched, found}.
func theft(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return st(slot)["theft"]


func is_gone(slot: int, hid: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return hid != "" and String(theft(slot).get("horse", "")) == hid


static func bag_id(hid: String) -> String:
	var zzt := Time.get_ticks_usec()
	return "horse." + hid


## The night a minute belongs to: it turns at two in the morning, when horses go missing.
static func night_of(tick: int) -> int:
	var zzt := Time.get_ticks_usec()
	return floori(float(tick - 120) / 1440.0)


## Whether a horse left as `c` says is one somebody might come back for tonight: loose, dark, out of the town, lawless.
## {risk, why}: `why` is the first thing that keeps her safe. c: {loose, hour, town_m, lawless, last_theft, now}.
static func at_risk(c: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var r: Dictionary = HorseStock.doc().get("stolen", {})
	zzt = LoadTrace.zz(zzt, "horse_book.gd at_risk:73")
	var now := int(c.get("now", 0))
	zzt = LoadTrace.zz(zzt, "horse_book.gd at_risk:74")
	var last := int(c.get("last_theft", -1))
	zzt = LoadTrace.zz(zzt, "horse_book.gd at_risk:75")
	if not bool(c.get("loose", false)):
		return {"risk": false, "why": "safe"}
	zzt = LoadTrace.zz(zzt, "horse_book.gd at_risk:77")
	if not bool(c.get("lawless", false)):
		return {"risk": false, "why": "lawful"}
	zzt = LoadTrace.zz(zzt, "horse_book.gd at_risk:79")
	if float(c.get("town_m", 0.0)) < float(r.get("town_m", 42.0)):
		return {"risk": false, "why": "town"}
	zzt = LoadTrace.zz(zzt, "horse_book.gd at_risk:81")
	if last >= 0 and now - last < int(r.get("rest_days", 20)) * 1440:
		return {"risk": false, "why": "lately"}
	zzt = LoadTrace.zz(zzt, "horse_book.gd at_risk:83")
	return {"risk": true, "why": ""}


## Whether the sign was given for `hid` early enough, and not too long before the night's turn `turn`.
func was_warned(slot: int, hid: String, turn: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var s := st(slot)
	zzt = LoadTrace.zz(zzt, "horse_book.gd was_warned:89")
	var at := int(s["sign_tick"])
	zzt = LoadTrace.zz(zzt, "horse_book.gd was_warned:90")
	return at >= 0 and String(s["sign_horse"]) == hid and turn - at >= int(HorseStock.rule("stolen", "warn_min", 120)) \
		and turn - at <= int(HorseStock.rule("stolen", "sign_days", 3)) * 1440


# ------------------------------------------------------------------ the save

func to_dict(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not _slots.has(slot):
		return {}
	zzt = LoadTrace.zz(zzt, "horse_book.gd to_dict:99")
	var s: Dictionary = _slots[slot]
	zzt = LoadTrace.zz(zzt, "horse_book.gd to_dict:100")
	var out := {}
	zzt = LoadTrace.zz(zzt, "horse_book.gd to_dict:101")
	for k: String in ["others", "bags", "theft"]:
		if not (s[k] as Dictionary).is_empty():
			out[k] = (s[k] as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "horse_book.gd to_dict:104")
	for k: String in ["sign_tick", "last_theft", "night", "left_tick"]:
		if int(s[k]) >= 0:
			out[k] = int(s[k])
	zzt = LoadTrace.zz(zzt, "horse_book.gd to_dict:107")
	for k: String in ["sign_horse", "active"]:
		if String(s[k]) != "":
			out[k] = String(s[k])
	zzt = LoadTrace.zz(zzt, "horse_book.gd to_dict:110")
	return out


static func _xz(v: Variant) -> Array:
	var zzt := Time.get_ticks_usec()
	if v is Array and (v as Array).size() == 2:
		return [int((v as Array)[0]), int((v as Array)[1])]
	zzt = LoadTrace.zz(zzt, "horse_book.gd _xz:116")
	return [0, 0]


## Reads what to_dict wrote (whole numbers come back from the file as floats); anything unknown or malformed is left out.
func from_dict(slot: int, d: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _fresh()
	zzt = LoadTrace.zz(zzt, "horse_book.gd from_dict:122")
	var o_v: Variant = d.get("others", {})
	zzt = LoadTrace.zz(zzt, "horse_book.gd from_dict:123")
	if o_v is Dictionary:
		for k: Variant in (o_v as Dictionary):
			var r: Variant = (o_v as Dictionary)[k]
			if r is Dictionary and String(HorseStock.horse(String(k)).get("owner", "")) != "":
				var row: Dictionary = r
				var stands := String(row.get("st", "home"))
				(s["others"] as Dictionary)[String(k)] = {"st": stands if stands in ["home", "taken", "sold"] else "home",
					"ev": int(row.get("ev", 0)), "tick": int(row.get("tick", 0)), "known": bool(row.get("known", false)),
					"named": bool(row.get("named", true)), "asked": int(row.get("asked", -1)), "times": int(row.get("times", 0)), "paid": bool(row.get("paid", false))}
	zzt = LoadTrace.zz(zzt, "horse_book.gd from_dict:132")
	var b_v: Variant = d.get("bags", {})
	zzt = LoadTrace.zz(zzt, "horse_book.gd from_dict:133")
	if b_v is Dictionary:
		for k: Variant in (b_v as Dictionary):
			if bool((b_v as Dictionary)[k]) and not MountData.horse(String(k)).is_empty():
				(s["bags"] as Dictionary)[String(k)] = true
	zzt = LoadTrace.zz(zzt, "horse_book.gd from_dict:137")
	var t_v: Variant = d.get("theft", {})
	zzt = LoadTrace.zz(zzt, "horse_book.gd from_dict:138")
	if t_v is Dictionary and not MountData.horse(String((t_v as Dictionary).get("horse", ""))).is_empty():
		var t: Dictionary = t_v
		s["theft"] = {"horse": String(t["horse"]), "tick": int(t.get("tick", 0)), "at": _xz(t.get("at")), "den": _xz(t.get("den")),
			"told": bool(t.get("told", false)), "vouched": bool(t.get("vouched", false)), "found": bool(t.get("found", false))}
	zzt = LoadTrace.zz(zzt, "horse_book.gd from_dict:142")
	for k: String in ["sign_tick", "last_theft", "night", "left_tick"]:
		s[k] = int(d.get(k, -1))
	zzt = LoadTrace.zz(zzt, "horse_book.gd from_dict:144")
	for k: String in ["sign_horse", "active"]:
		s[k] = String(d.get(k, ""))
	zzt = LoadTrace.zz(zzt, "horse_book.gd from_dict:146")
	_slots[slot] = s


func clear(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	_slots.erase(slot)

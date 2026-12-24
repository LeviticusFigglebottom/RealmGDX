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
	if session == null or not is_instance_valid(session):
		return null
	if session.has_meta(META):
		return session.get_meta(META) as HorseBook
	var b := HorseBook.new()
	session.set_meta(META, b)
	return b


static func _fresh() -> Dictionary:
	return {"others": {}, "bags": {}, "theft": {}, "sign_tick": -1, "sign_horse": "", "last_theft": -1, "night": -1,
		"left_tick": -1, "active": ""}


func st(slot: int) -> Dictionary:
	if not _slots.has(slot):
		_slots[slot] = _fresh()
	return _slots[slot]


## How another's horse stands with this player: {st: home | taken | sold, ev, tick, known, named, asked, times, paid}.
func other(slot: int, hid: String) -> Dictionary:
	var o: Dictionary = st(slot)["others"]
	if not o.has(hid):
		return {"st": "home", "ev": 0, "tick": 0, "known": false, "named": true, "asked": -1, "times": 0, "paid": false}
	return o[hid]


func set_other(slot: int, hid: String, row: Dictionary) -> void:
	(st(slot)["others"] as Dictionary)[hid] = row


func has_bags(slot: int, hid: String) -> bool:
	return bool((st(slot)["bags"] as Dictionary).get(hid, false))


## The player's own horse that somebody has ({} none): {horse, tick, at: [x, z], den: [x, z], told, vouched, found}.
func theft(slot: int) -> Dictionary:
	return st(slot)["theft"]


func is_gone(slot: int, hid: String) -> bool:
	return hid != "" and String(theft(slot).get("horse", "")) == hid


static func bag_id(hid: String) -> String:
	return "horse." + hid


## The night a minute belongs to: it turns at two in the morning, when horses go missing.
static func night_of(tick: int) -> int:
	return floori(float(tick - 120) / 1440.0)


## Whether a horse left as `c` says is one somebody might come back for tonight: loose, dark, out of the town, lawless.
## {risk, why}: `why` is the first thing that keeps her safe. c: {loose, hour, town_m, lawless, last_theft, now}.
static func at_risk(c: Dictionary) -> Dictionary:
	var r: Dictionary = HorseStock.doc().get("stolen", {})
	var now := int(c.get("now", 0))
	var last := int(c.get("last_theft", -1))
	if not bool(c.get("loose", false)):
		return {"risk": false, "why": "safe"}
	if not bool(c.get("lawless", false)):
		return {"risk": false, "why": "lawful"}
	if float(c.get("town_m", 0.0)) < float(r.get("town_m", 42.0)):
		return {"risk": false, "why": "town"}
	if last >= 0 and now - last < int(r.get("rest_days", 20)) * 1440:
		return {"risk": false, "why": "lately"}
	return {"risk": true, "why": ""}


## Whether the sign was given for `hid` early enough, and not too long before the night's turn `turn`.
func was_warned(slot: int, hid: String, turn: int) -> bool:
	var s := st(slot)
	var at := int(s["sign_tick"])
	return at >= 0 and String(s["sign_horse"]) == hid and turn - at >= int(HorseStock.rule("stolen", "warn_min", 120)) \
		and turn - at <= int(HorseStock.rule("stolen", "sign_days", 3)) * 1440


# ------------------------------------------------------------------ the save

func to_dict(slot: int) -> Dictionary:
	if not _slots.has(slot):
		return {}
	var s: Dictionary = _slots[slot]
	var out := {}
	for k: String in ["others", "bags", "theft"]:
		if not (s[k] as Dictionary).is_empty():
			out[k] = (s[k] as Dictionary).duplicate(true)
	for k: String in ["sign_tick", "last_theft", "night", "left_tick"]:
		if int(s[k]) >= 0:
			out[k] = int(s[k])
	for k: String in ["sign_horse", "active"]:
		if String(s[k]) != "":
			out[k] = String(s[k])
	return out


static func _xz(v: Variant) -> Array:
	if v is Array and (v as Array).size() == 2:
		return [int((v as Array)[0]), int((v as Array)[1])]
	return [0, 0]


## Reads what to_dict wrote (whole numbers come back from the file as floats); anything unknown or malformed is left out.
func from_dict(slot: int, d: Dictionary) -> void:
	var s := _fresh()
	var o_v: Variant = d.get("others", {})
	if o_v is Dictionary:
		for k: Variant in (o_v as Dictionary):
			var r: Variant = (o_v as Dictionary)[k]
			if r is Dictionary and String(HorseStock.horse(String(k)).get("owner", "")) != "":
				var row: Dictionary = r
				var stands := String(row.get("st", "home"))
				(s["others"] as Dictionary)[String(k)] = {"st": stands if stands in ["home", "taken", "sold"] else "home",
					"ev": int(row.get("ev", 0)), "tick": int(row.get("tick", 0)), "known": bool(row.get("known", false)),
					"named": bool(row.get("named", true)), "asked": int(row.get("asked", -1)), "times": int(row.get("times", 0)), "paid": bool(row.get("paid", false))}
	var b_v: Variant = d.get("bags", {})
	if b_v is Dictionary:
		for k: Variant in (b_v as Dictionary):
			if bool((b_v as Dictionary)[k]) and not MountData.horse(String(k)).is_empty():
				(s["bags"] as Dictionary)[String(k)] = true
	var t_v: Variant = d.get("theft", {})
	if t_v is Dictionary and not MountData.horse(String((t_v as Dictionary).get("horse", ""))).is_empty():
		var t: Dictionary = t_v
		s["theft"] = {"horse": String(t["horse"]), "tick": int(t.get("tick", 0)), "at": _xz(t.get("at")), "den": _xz(t.get("den")),
			"told": bool(t.get("told", false)), "vouched": bool(t.get("vouched", false)), "found": bool(t.get("found", false))}
	for k: String in ["sign_tick", "last_theft", "night", "left_tick"]:
		s[k] = int(d.get(k, -1))
	for k: String in ["sign_horse", "active"]:
		s[k] = String(d.get(k, ""))
	_slots[slot] = s


func clear(slot: int) -> void:
	_slots.erase(slot)

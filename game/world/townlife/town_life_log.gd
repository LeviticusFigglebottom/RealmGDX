class_name TownLifeLog
extends RefCounted
## Cloud CT: what each player slot has done in the towns' businesses. Saved as the GameSession subsystem `town_life`
## (PLYR chunk, per slot: to_dict(slot) / from_dict(slot, d)).
##
## Per slot:
##   biz     bid -> {stock {row id: n}, till, day, friend, done {act id: day}, serial, debt}: the shelves and till as
##           this slot last left them (each day they move back toward their mean, TownModel.restock), the keeper's
##           friendship, what was done today, the slot's act serial there (the dice), what is owed
##   buffs   id -> {label, until (valley minute)}: a bargain struck, a blessing, a hot bath; pruned when past
##   fame    town sid -> n: the slot's name in each town (feeds what keepers say and the arena's crowd)
##   bag     keep id -> n: small things bought that are not market goods (a coil of rope, a twist of pepper)
##   parts   part name -> Dictionary: a part's own per-slot record (arena, bank, ownership: each part keeps its own
##           key here, so a part's save is a row of this one)
## Per player slot; the object lives on the session (meta), so a scene rebuild keeps it. No player singletons.

const SUB_NAME := "town_life"
const META := &"town_life_log"
const SCHEMA_VERSION := 1
const BIZ_CAP := 200

var _slots: Dictionary = {}


static func register(session: Object) -> TownLifeLog:
	if session == null:
		return null
	var cur: TownLifeLog = session.get_meta(META) as TownLifeLog if session.has_meta(META) else null
	if cur == null:
		cur = TownLifeLog.new()
		session.set_meta(META, cur)
	var gs: Variant = session.get(&"game_session")
	if gs is Object and gs != null and (gs as Object).call(&"get_subsystem", SUB_NAME) != cur:
		(gs as Object).call(&"register_subsystem", SUB_NAME, cur)
	return cur


static func of(session: Object) -> TownLifeLog:
	return register(session)


static func blank() -> Dictionary:
	return {"biz": {}, "buffs": {}, "fame": {}, "bag": {}, "parts": {}}


func slot(s: int) -> Dictionary:
	if not _slots.has(s):
		_slots[s] = blank()
	return _slots[s]


## The slot's state at business `bid`, {} when never visited.
func biz(s: int, bid: String) -> Dictionary:
	return (slot(s)["biz"] as Dictionary).get(bid, {}) as Dictionary


func set_biz(s: int, bid: String, st: Dictionary) -> void:
	var b: Dictionary = slot(s)["biz"]
	b[bid] = st
	if b.size() > BIZ_CAP:
		# Forget the business visited longest ago (smallest day), never the one just set.
		var oldest := ""
		var od := 1 << 40
		for k: String in b.keys():
			if k != bid and int((b[k] as Dictionary).get("day", 0)) < od:
				od = int((b[k] as Dictionary).get("day", 0))
				oldest = k
		if oldest != "":
			b.erase(oldest)


func add_buff(s: int, id: String, label: String, until_min: float) -> void:
	(slot(s)["buffs"] as Dictionary)[id] = {"label": label, "until": roundi(until_min)}


## Buff ids still running at valley minute `now` (past ones are pruned).
func buffs_at(s: int, now: float) -> Array:
	var b: Dictionary = slot(s)["buffs"]
	var out: Array = []
	for k: String in b.keys():
		if float((b[k] as Dictionary).get("until", 0)) <= now:
			b.erase(k)
		else:
			out.append(k)
	return out


func fame(s: int, sid: String) -> int:
	return int((slot(s)["fame"] as Dictionary).get(sid, 0))


func add_fame(s: int, sid: String, n: int) -> int:
	var f: Dictionary = slot(s)["fame"]
	f[sid] = clampi(int(f.get(sid, 0)) + n, -100, 100)
	return int(f[sid])


func bag(s: int) -> Dictionary:
	return slot(s)["bag"]


func add_bag(s: int, id: String, n: int) -> int:
	var b: Dictionary = slot(s)["bag"]
	b[id] = maxi(0, int(b.get(id, 0)) + n)
	if int(b[id]) == 0:
		b.erase(id)
	return int(b.get(id, 0))


## A part's own per-slot record (created empty on first ask).
func part(s: int, name: String) -> Dictionary:
	var p: Dictionary = slot(s)["parts"]
	if not p.has(name):
		p[name] = {}
	return p[name]


# ------------------------------------------------------------------ GameSession subsystem (PLYR, per slot)

func save_chunk_tag() -> String:
	return "PLYR"


func save_chunk_scope() -> String:
	return "slot"


func on_join_slot(_s: int, _person_id: int = 0, _tick: int = 0) -> void:
	pass


func on_leave_slot(s: int) -> void:
	_slots.erase(s)


func to_dict(s: int = -1) -> Dictionary:
	if s < 0 or not _slots.has(s):
		return {}
	var st: Dictionary = _slots[s]
	return {"schema_version": SCHEMA_VERSION, "biz": (st["biz"] as Dictionary).duplicate(true), "buffs": (st["buffs"] as Dictionary).duplicate(true),
		"fame": (st["fame"] as Dictionary).duplicate(true), "bag": (st["bag"] as Dictionary).duplicate(true),
		"parts": (st["parts"] as Dictionary).duplicate(true)}


func from_dict(s: Variant, d: Variant = null) -> Dictionary:
	if not (s is int):
		return {"ok": false, "error": "PLYR.town_life needs a slot"}
	var si := int(s)
	if not (d is Dictionary):
		return {"ok": false, "error": "PLYR[%d].town_life is not a Dictionary" % si}
	var dd: Dictionary = d
	if dd.is_empty():
		_slots.erase(si)
		return {"ok": true, "error": ""}
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION or not (dd.get("biz") is Dictionary) or not (dd.get("buffs") is Dictionary) \
			or not (dd.get("fame") is Dictionary) or not (dd.get("bag") is Dictionary):
		return {"ok": false, "error": "PLYR[%d].town_life: bad schema" % si}
	var bz: Dictionary = {}
	for k: Variant in (dd["biz"] as Dictionary).keys():
		var v: Variant = (dd["biz"] as Dictionary)[k]
		if not (v is Dictionary):
			continue
		var b: Dictionary = v
		var stock: Dictionary = {}
		for g: Variant in (b.get("stock", {}) as Dictionary).keys():
			stock[String(g)] = int((b["stock"] as Dictionary)[g])     # a save's JSON numbers come back as floats
		var done: Dictionary = {}
		for g: Variant in (b.get("done", {}) as Dictionary).keys():
			done[String(g)] = int((b["done"] as Dictionary)[g])
		bz[String(k)] = {"stock": stock, "till": int(b.get("till", 0)), "day": int(b.get("day", 0)), "friend": int(b.get("friend", 0)),
			"done": done, "serial": int(b.get("serial", 0)), "debt": int(b.get("debt", 0))}
	var buffs: Dictionary = {}
	for k: Variant in (dd["buffs"] as Dictionary).keys():
		var v: Variant = (dd["buffs"] as Dictionary)[k]
		if v is Dictionary:
			buffs[String(k)] = {"label": String((v as Dictionary).get("label", "")), "until": int((v as Dictionary).get("until", 0))}
	var fame: Dictionary = {}
	for k: Variant in (dd["fame"] as Dictionary).keys():
		fame[String(k)] = int((dd["fame"] as Dictionary)[k])
	var bag: Dictionary = {}
	for k: Variant in (dd["bag"] as Dictionary).keys():
		bag[String(k)] = int((dd["bag"] as Dictionary)[k])
	var parts: Dictionary = {}
	if dd.get("parts") is Dictionary:
		for k: Variant in (dd["parts"] as Dictionary).keys():
			if (dd["parts"] as Dictionary)[k] is Dictionary:
				parts[String(k)] = ((dd["parts"] as Dictionary)[k] as Dictionary).duplicate(true)
				if String(k) == TownMatter.PART:   # whole numbers again, so a load gives back what was saved
					parts[String(k)] = TownMatter.norm(parts[String(k)])
	_slots[si] = {"biz": bz, "buffs": buffs, "fame": fame, "bag": bag, "parts": parts}
	return {"ok": true, "error": ""}

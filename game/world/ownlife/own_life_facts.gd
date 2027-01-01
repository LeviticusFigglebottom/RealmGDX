extends RefCounted
## Cloud X (docs/cloud/x/OWN_LIFE.md): what is true of a life somebody takes up, and how hard each thing presses today. Every row asks
## the running game at the moment it is said; nothing is written down here and told later. Pure but for its questions.
##   rows(lv, slot, group) -> [{id, press (0..100), with: {word: value}}], what presses hardest first
## The sentences are data (themes/<theme>/lives/own_life.json, `says`), by the fact's id and the group of the life.

const PRESS := {"siege": 100, "famine": 92, "plague": 85, "war": 75, "war_new": 88, "debt": 60, "trouble": 45, "disliked": 58, "liked": 20, "means_low": 40,
	"means": 16, "house": 14, "mount": 12, "wed_far": 24, "wed": 18, "heir": 9, "heir_own": 9, "shop": 26, "treasury": 42, "court_likes": 15,
	"court_grumbles": 62}
const BREAD_LOW := 30              # days: from here on a town speaks of nothing else
const MEANS_LOW := 60              # coppers
const LIKES := 250                 # of 1000: from here on the ruler's opinion is worth a sentence


static func rows(lv: Node, slot: int, group: String) -> Array:
	var s: ValleySession = lv.get(&"session")
	var ch: Object = s.chronicle
	var me := _me(s)
	var sid := int(s.active_settlement_id)
	var out: Array = []
	var town := {}
	for t: Dictionary in ch.call(&"get_settlements"):
		if int(t["id"]) == sid:
			town = t
	var realm := {}
	var by_id := {}
	for r: Dictionary in ch.call(&"get_realms"):
		by_id[int(r["id"])] = r
	realm = by_id.get(int(town.get("owner", 0)), {})
	var name := s.settlement_name(sid)
	var days := floori(float(town.get("food_days", 99.0)))
	if bool(town.get("besieged", false)):
		_add(out, "siege", {"town": name, "days": days})
	if bool(town.get("famine", false)) or days < BREAD_LOW:
		_add(out, "famine", {"town": name, "days": days}, int(PRESS["famine"]) if bool(town.get("famine", false)) or days < 12 else 65)
	if bool(town.get("plague", false)):
		_add(out, "plague", {"town": name})
	var foes: PackedInt64Array = realm.get("at_war_with", PackedInt64Array())
	if not foes.is_empty() and by_id.has(int(foes[0])):
		var since := maxi(0, (int(ch.call(&"get_tick")) - int((realm["war_since"] as PackedInt64Array)[0])) / 1440)
		_add(out, "war_new" if since < 2 else "war", {"foe": String((by_id[int(foes[0])] as Dictionary)["name"]), "days": since})
	for d: Dictionary in ValleyDebtCollector.debts(s, slot).slice(0, 1):
		_add(out, "debt", {"house": ValleyDebtCollector.place_of(s, d)})
	var told := TownReasons.rows(ch, sid)
	if not told.is_empty() and foes.is_empty():
		_add(out, "trouble", {"what": _told_short(String((told[0] as Dictionary)["text"]))})
	var ruler := int(realm.get("leader", 0))
	if ruler != 0 and ruler != me and ch.has_method(&"realm_standing"):
		var op := int((ch.call(&"realm_standing", int(realm["id"]), me) as Dictionary).get("ruler", 0))
		if absi(op) >= LIKES:
			_add(out, "liked" if op > 0 else "disliked", {"ruler": String(realm["leader_name"])})
	var coin := TownLife.money_of(s, slot)
	_add(out, "means_low" if coin < MEANS_LOW else "means", {"sum": VoiceWords.money(coin)})
	var homes := ValleyHomes.of(s)
	for bid: int in (homes.homes_of(slot) if homes != null else []):
		_add(out, "house", {"house": String(homes.house_by_bid(bid)["label"]), "upkeep": VoiceWords.money(int((homes.house_by_bid(bid)["row"] as Dictionary)["upkeep"]))})
		break
	var shop := TownOwn.start_shop(ValleyLife.of(lv).provider("townlife"), lv)
	if not shop.is_empty() and holds(s, slot, String(shop["bid"])):
		_add(out, "shop", {"shop": String(shop["name"]), "keeper": String(shop.get("keeper", ""))})
	if ruler == me and me != 0:
		_add(out, "treasury", {"sum": str(roundi(float(realm.get("treasury", 0.0)))), "realm": String(realm["name"])})
		var mean := int((ch.call(&"realm_standing", int(realm["id"]), me) as Dictionary).get("officers_mean", 0)) if ch.has_method(&"realm_standing") else 0
		if absi(mean) >= LIKES / 2:
			_add(out, "court_likes" if mean > 0 else "court_grumbles", {"realm": String(realm["name"])})
	var mounts := ValleyMounts.of(lv)
	if mounts != null and mounts.owns_horse(slot):
		_add(out, "mount", {"mount": mounts.own_horse_id(slot).capitalize()})
	for n: Dictionary in ch.call(&"get_notables", 0):
		if int(n["id"]) == me and int(n.get("spouse", 0)) != 0:
			for w: Dictionary in ch.call(&"get_notables", 0):
				if int(w["id"]) == int(n["spouse"]):
					var far := int(w["residence"]) != sid
					_add(out, "wed_far" if far else "wed", {"wed": String(w["name"]).get_slice(" of ", 0), "where": s.settlement_name(int(w["residence"]))})
	if ruler != 0 and group == "rule" and int(realm.get("heir", 0)) != 0 and int(realm["heir"]) != me:
		for h: Dictionary in ch.call(&"get_notables", 0):
			if int(h["id"]) == int(realm["heir"]):
				_add(out, "heir_own" if ruler == me else "heir", {"heir": String(h["name"]), "ruler": String(realm["leader_name"])})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["press"]) > int(b["press"]) or (int(a["press"]) == int(b["press"]) and String(a["id"]) < String(b["id"])))
	return out


## Of a trouble as the town tells it (what, why, what stands behind it) the one sentence that says what happened.
static func _told_short(t: String) -> String:
	for m: RegExMatch in RegEx.create_from_string("[^.!?]+[.!?]+").search_all(t):
		if m.get_string().strip_edges().length() >= 32:
			return m.get_string().strip_edges()
	return t


static func _add(out: Array, id: String, with: Dictionary, press := -1) -> void:
	out.append({"id": id, "press": press if press >= 0 else int(PRESS[id]), "with": with})


## Whether that business is his, by the book that keeps them.
static func holds(s: ValleySession, slot: int, bid: String) -> bool:
	return (((TownLifeLog.of(s).slot(slot)["parts"] as Dictionary).get("own", {}) as Dictionary).get("owned", {}) as Dictionary).has(bid)


static func _me(s: ValleySession) -> int:
	return int((s.journey as Dictionary).get("person_id", 0))


const NO_ARMS := ["feet", "hands", "legs", "cloak", "arms"]      # a mail shirt is told of, boots are not


## The weapons he has by name, then what is made to stop one; clothes are no arms. At most three, "" for bare hands.
static func arms(s: ValleySession, slot: int) -> String:
	var led: ItemLedger = s.m9_world.item_ledger if s.m9_world != null else null
	var by := {&"weapon": [], &"shield": [], &"armour": []}      # theme-lint: ok (kinds of GearCatalog, never shown)
	for it: ItemModel in (led.list_items(slot) if led != null else []):
		var named := it.display_name.left(1).to_lower() + it.display_name.substr(1)
		if by.has(GearCatalog.kind(it)) and GearCatalog.slots_for(it).any(func(w: String) -> bool: return w.get_slice(":", 0) in NO_ARMS):
			continue
		if by.has(GearCatalog.kind(it)) and not (by[GearCatalog.kind(it)] as Array).has(named):
			(by[GearCatalog.kind(it)] as Array).append(named)
	var names: Array = []
	for k: StringName in by:
		names.append_array(by[k])
	names = names.slice(0, 3).map(func(n: String) -> String: return n if n.ends_with("s") or n.ends_with("mail") else ("an " if n.left(1) in ["a", "e", "i", "o", "u"] else "a ") + n)
	return "" if names.is_empty() else (String(names[0]) if names.size() == 1 else "%s and %s" % [", ".join(PackedStringArray(names.slice(0, -1))), names[-1]])

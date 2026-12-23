class_name GrainCarts
extends RefCounted
## Cloud MQ (the lead's order of 23 December 00:05 ET): grain for another town, given into a carter's hands. A load rides on
## one of the carts really on the valley's roads (RoadTraffic, by its traffic id), takes the cart's hours, may be fallen upon
## once on its way, and only on arrival is it there: the caller (ValleyCarters) then books the Chronicle's deed for THAT town.
##
##   send(...)      a load sets out; whether and when somebody falls on it is drawn there and then (RealmRng, the world's seed)
##   advance(now)   what has come due: [{attack: load} | {arrived: load}], each once, in order of time
##   resolve(...)   how an attack ended: by the player's hand, or the guards' alone
## A GameSession subsystem ("grain_loads", TRVL, mixed): loads and the running number. MULTIPLAYER_READY: a load has its slot.

const SUB_NAME := "grain_loads"
const SCHEMA_VERSION := 1
const DATA_PATH := "carters/carters.json"

static var _data: Dictionary = {}

var loads: Array[Dictionary] = []      # {id, slot, sid, name, sent, left, sent_at, due, cart, carter, road, attack_at (-1: none), attack: ""|"on"|"held"|"robbed", with: bool, home}
var seq := 0


static func data() -> Dictionary:
	if _data.is_empty():
		var raw: Variant = DataRoot.load_json(DATA_PATH)
		_data = raw if raw is Dictionary else {}
	return _data


static func rule(key: String) -> float:
	return float((data().get("rules", {}) as Dictionary).get(key, 0.0))


static func word(key: String, args: Dictionary = {}) -> String:
	return String((data().get("words", {}) as Dictionary).get(key, "")).format(args)


static func of(p_session: Object) -> GrainCarts:
	var gs: GameSession = p_session.get(&"game_session") as GameSession if p_session != null else null
	if gs == null:
		return null
	var have: Object = gs.get_subsystem(SUB_NAME)
	if have is GrainCarts:
		return have as GrainCarts
	var g := GrainCarts.new()
	gs.register_subsystem(SUB_NAME, g)
	return g


## Hours a cart takes where a rider takes `ride_hours`.
static func cart_hours(ride_hours: float) -> float:
	return maxf(rule("min_hours"), snappedf(ride_hours * rule("slow"), 0.5))


func send(world_seed: int, slot: int, to: Dictionary, measures: int, cart: Dictionary, hours: float, now: int, danger: float) -> Dictionary:
	seq += 1
	var minutes := int(hours * 60.0)
	var hit := RealmRng.draw_chance(world_seed, seq, RealmRng.STREAM_ECO_CARAVAN, int(to["settlement_id"]) & 0x7fffffff, 41, danger)
	var at := now + RealmRng.draw_int_range(world_seed, seq, RealmRng.STREAM_ECO_CARAVAN, int(to["settlement_id"]) & 0x7fffffff, 42, 20, maxi(21, minutes * 2 / 3))
	var names: Array = cart.get("names", [])
	var l := {"id": seq, "slot": slot, "sid": int(to["settlement_id"]), "name": String(to["name"]), "sent": measures, "left": measures, "sent_at": now, "due": now + minutes,
		"carrier": int(cart.get("id", -1)), "carter": String(names[0]) if not names.is_empty() else "", "road": String(cart.get("road", "")).replace("_", " ").trim_suffix(" road"),
		"attack_at": at if hit else -1, "attack": "", "with": false}
	loads.append(l)
	return l


func advance(now: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for l: Dictionary in loads.duplicate():
		if int(l["attack_at"]) >= 0 and String(l["attack"]) == "" and now >= int(l["attack_at"]):
			if bool(l["with"]):
				l["attack"] = "held"                     # whoever lay in wait saw an armed man walk beside it, and let it pass
			else:
				l["attack"] = "on"
				out.append({"attack": l})
		if String(l["attack"]) != "on" and now >= int(l["due"]):
			loads.erase(l)
			out.append({"arrived": l})
	return out


## `won`: the raiders were beaten off. Else a part of it goes on, seeded by the load.
func resolve(world_seed: int, l: Dictionary, won: bool) -> void:
	l["attack"] = "held" if won else "robbed"
	if not won:
		var part := rule("kept_share") * 2.0 * RealmRng.draw_f01(world_seed, int(l["id"]), RealmRng.STREAM_ECO_CARAVAN, 43)
		l["left"] = mini(int(l["sent"]) - 1, int(floorf(float(l["sent"]) * part)))


## The guards alone, nobody of ours by.
func guards_hold(world_seed: int, l: Dictionary) -> bool:
	return RealmRng.draw_chance(world_seed, int(l["id"]), RealmRng.STREAM_ECO_CARAVAN, 44, 0, rule("hold"))


func on_cart(cart_id: int, slot: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for l: Dictionary in loads:
		if int(l["carrier"]) == cart_id and int(l["slot"]) == slot:
			out.append(l)
	return out


# ------------------------------------------------------------------ save (TRVL, mixed: section 255; docs/SAVES.md)

func save_chunk_tag() -> String:
	return "TRVL"


func save_chunk_scope() -> String:
	return "mixed"


func on_join_slot(_slot: int, _person_id: int = 0, _tick: int = 0) -> void:
	pass


func on_leave_slot(_slot: int) -> void:
	pass


## Settlement ids pass JSON's whole numbers: they go as text.
func save_shared_dict() -> Dictionary:
	var rows: Array = []
	for l: Dictionary in loads:
		var r := l.duplicate()
		r["sid"] = str(int(l["sid"]))
		rows.append(r)
	return {"schema_version": SCHEMA_VERSION, "seq": seq, "loads": rows}


func load_shared_dict(d: Variant) -> Dictionary:
	if not (d is Dictionary) or int((d as Dictionary).get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "TRVL.grain_loads: bad schema"}
	seq = int((d as Dictionary).get("seq", 0))
	loads.clear()
	for r: Variant in (d as Dictionary).get("loads", []):
		if not (r is Dictionary) or String((r as Dictionary).get("sid", "0")).to_int() == 0:
			continue
		var l: Dictionary = (r as Dictionary).duplicate()
		for k: String in ["id", "slot", "sent", "left", "sent_at", "due", "carrier", "attack_at"]:
			l[k] = int(l.get(k, 0))
		l["sid"] = String(l["sid"]).to_int()
		if String(l.get("attack", "")) == "on":
			l["attack"] = ""                             # a fight is not saved: it is fallen upon again after a load
		loads.append(l)
	return {"ok": true, "error": ""}


func to_dict(_slot: int = -1) -> Dictionary:
	return {}


func from_dict(_slot: Variant, _d: Variant = null) -> Dictionary:
	return {"ok": true, "error": ""}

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
	var zzt := Time.get_ticks_usec()
	if _data.is_empty():
		var raw: Variant = DataRoot.load_json(DATA_PATH)
		_data = raw if raw is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "grain_carts.gd data:26")
	return _data


static func rule(key: String) -> float:
	var zzt := Time.get_ticks_usec()
	return float((data().get("rules", {}) as Dictionary).get(key, 0.0))


static func word(key: String, args: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	return String((data().get("words", {}) as Dictionary).get(key, "")).format(args)


static func of(p_session: Object) -> GrainCarts:
	var zzt := Time.get_ticks_usec()
	var gs: GameSession = p_session.get(&"game_session") as GameSession if p_session != null else null
	zzt = LoadTrace.zz(zzt, "grain_carts.gd of:39")
	if gs == null:
		return null
	zzt = LoadTrace.zz(zzt, "grain_carts.gd of:41")
	var have: Object = gs.get_subsystem(SUB_NAME)
	zzt = LoadTrace.zz(zzt, "grain_carts.gd of:42")
	if have is GrainCarts:
		return have as GrainCarts
	zzt = LoadTrace.zz(zzt, "grain_carts.gd of:44")
	var g := GrainCarts.new()
	zzt = LoadTrace.zz(zzt, "grain_carts.gd of:45")
	gs.register_subsystem(SUB_NAME, g)
	zzt = LoadTrace.zz(zzt, "grain_carts.gd of:46")
	return g


## Hours a cart takes where a rider takes `ride_hours`.
static func cart_hours(ride_hours: float) -> float:
	var zzt := Time.get_ticks_usec()
	return maxf(rule("min_hours"), snappedf(ride_hours * rule("slow"), 0.5))


func send(world_seed: int, slot: int, to: Dictionary, measures: int, cart: Dictionary, hours: float, now: int, danger: float) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	seq += 1
	zzt = LoadTrace.zz(zzt, "grain_carts.gd send:56")
	var minutes := int(hours * 60.0)
	zzt = LoadTrace.zz(zzt, "grain_carts.gd send:57")
	var hit := RealmRng.draw_chance(world_seed, seq, RealmRng.STREAM_ECO_CARAVAN, int(to["settlement_id"]) & 0x7fffffff, 41, danger)
	zzt = LoadTrace.zz(zzt, "grain_carts.gd send:58")
	var at := now + RealmRng.draw_int_range(world_seed, seq, RealmRng.STREAM_ECO_CARAVAN, int(to["settlement_id"]) & 0x7fffffff, 42, 20, maxi(21, minutes * 2 / 3))
	zzt = LoadTrace.zz(zzt, "grain_carts.gd send:59")
	var names: Array = cart.get("names", [])
	zzt = LoadTrace.zz(zzt, "grain_carts.gd send:60")
	var l := {"id": seq, "slot": slot, "sid": int(to["settlement_id"]), "name": String(to["name"]), "sent": measures, "left": measures, "sent_at": now, "due": now + minutes,
		"carrier": int(cart.get("id", -1)), "carter": String(names[0]) if not names.is_empty() else "", "road": String(cart.get("road", "")).replace("_", " ").trim_suffix(" road"),
		"attack_at": at if hit else -1, "attack": "", "with": false}
	zzt = LoadTrace.zz(zzt, "grain_carts.gd send:63")
	loads.append(l)
	zzt = LoadTrace.zz(zzt, "grain_carts.gd send:64")
	return l


func advance(now: int) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "grain_carts.gd advance:69")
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
	zzt = LoadTrace.zz(zzt, "grain_carts.gd advance:79")
	return out


## `won`: the raiders were beaten off. Else a part of it goes on, seeded by the load.
func resolve(world_seed: int, l: Dictionary, won: bool) -> void:
	var zzt := Time.get_ticks_usec()
	l["attack"] = "held" if won else "robbed"
	zzt = LoadTrace.zz(zzt, "grain_carts.gd resolve:85")
	if not won:
		var part := rule("kept_share") * 2.0 * RealmRng.draw_f01(world_seed, int(l["id"]), RealmRng.STREAM_ECO_CARAVAN, 43)
		l["left"] = mini(int(l["sent"]) - 1, int(floorf(float(l["sent"]) * part)))


## The guards alone, nobody of ours by.
func guards_hold(world_seed: int, l: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return RealmRng.draw_chance(world_seed, int(l["id"]), RealmRng.STREAM_ECO_CARAVAN, 44, 0, rule("hold"))


func on_cart(cart_id: int, slot: int) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "grain_carts.gd on_cart:97")
	for l: Dictionary in loads:
		if int(l["carrier"]) == cart_id and int(l["slot"]) == slot:
			out.append(l)
	zzt = LoadTrace.zz(zzt, "grain_carts.gd on_cart:100")
	return out


# ------------------------------------------------------------------ save (TRVL, mixed: section 255; docs/SAVES.md)

func save_chunk_tag() -> String:
	var zzt := Time.get_ticks_usec()
	return "TRVL"


func save_chunk_scope() -> String:
	var zzt := Time.get_ticks_usec()
	return "mixed"


func on_join_slot(_slot: int, _person_id: int = 0, _tick: int = 0) -> void:
	var zzt := Time.get_ticks_usec()
	pass


func on_leave_slot(_slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	pass


## Settlement ids pass JSON's whole numbers: they go as text.
func save_shared_dict() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var rows: Array = []
	zzt = LoadTrace.zz(zzt, "grain_carts.gd save_shared_dict:124")
	for l: Dictionary in loads:
		var r := l.duplicate()
		r["sid"] = str(int(l["sid"]))
		rows.append(r)
	zzt = LoadTrace.zz(zzt, "grain_carts.gd save_shared_dict:128")
	return {"schema_version": SCHEMA_VERSION, "seq": seq, "loads": rows}


func load_shared_dict(d: Variant) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (d is Dictionary) or int((d as Dictionary).get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "TRVL.grain_loads: bad schema"}
	zzt = LoadTrace.zz(zzt, "grain_carts.gd load_shared_dict:134")
	seq = int((d as Dictionary).get("seq", 0))
	zzt = LoadTrace.zz(zzt, "grain_carts.gd load_shared_dict:135")
	loads.clear()
	zzt = LoadTrace.zz(zzt, "grain_carts.gd load_shared_dict:136")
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
	zzt = LoadTrace.zz(zzt, "grain_carts.gd load_shared_dict:146")
	return {"ok": true, "error": ""}


func to_dict(_slot: int = -1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {}


func from_dict(_slot: Variant, _d: Variant = null) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"ok": true, "error": ""}

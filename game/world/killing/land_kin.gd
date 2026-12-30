class_name LandKin
extends RefCounted
## One of the dead one's house meets him once, days later, on a road (cloud U; the lead, 30 December): with a word, a blade or an offer. Whether
## he has paid or sat for it makes them gentler, not friends. The meeting itself is a staged one like any other (WildEncounters, the kinds
## kin_word, kin_blade, kin_offer of data/surfacing/wild_encounters.json, which nothing else ever draws); here is only who comes, and when.
## One a place within `gap` days, however many he killed there. Kept in LandDead.kin.

const LOOK_S := 3.0
static var planted_way := ""           # op_lint: static ok, tests only (test_land_kin): how they come
static var planted_nobody := false     # op_lint: static ok, tests only (test_land_kin): nobody ever comes

var lf: WeakRef = null
var _t := 0.0


func _init(p_lf: LandFighters) -> void:
	lf = weakref(p_lf)


static func rules() -> Dictionary:
	return LandDead.doc()["kin"]


## `d` (a row of LandDead.dead) has a name to it: somebody of that house will want to see him.
func owed(d: Dictionary) -> void:
	var f := lf.get_ref() as LandFighters
	@warning_ignore("integer_division")
	var today := TownMemory.tick_of(f.valley().session) / LandDead.DAY
	var list: Array = f.book().kin
	for k: Dictionary in list.duplicate():
		if today - int(k["day"]) > int(rules()["gap"]):
			list.erase(k)
	if list.any(func(k: Dictionary) -> bool: return String(k["sid"]) == String(d["sid"])):
		return
	var span: Array = rules()["days"]
	list.append({"dead": d["name"], "place": d["place"], "sid": d["sid"], "culture": d["culture"], "met": false,
		"day": today + RealmRng.draw_int_range(1, AiData.key_id(String(d["name"])), RealmRng.STREAM_DEM_DEATH, int(d["day"]), 80, int(span[0]), int(span[1]))})


func tick(dt: float) -> void:
	_t -= dt
	if _t > 0.0 or planted_nobody:
		return
	_t = LOOK_S
	var f := lf.get_ref() as LandFighters
	var lv := f.valley()
	@warning_ignore("integer_division")
	var today := TownMemory.tick_of(lv.session) / LandDead.DAY
	for k: Dictionary in f.book().kin:
		if not bool(k["met"]) and today >= int(k["day"]):
			if meet(lv, k):
				k["met"] = true
			return


## They stand before him on the road he is on. False where there is none, near a town, by night or with something else at hand.
func meet(lv: LivingValley, k: Dictionary) -> bool:
	var life := ValleyLife.of(lv)
	var we := life.provider("wild") as WildEncounters if life != null else null
	var at := lv.player_actor.global_position
	var h := TownLife.hour_of(lv)
	if we == null or h < 7.0 or h > 19.0 or lv._is_any_modal_open() or ValleyKeyGate.fight_on(lv) != "":
		return false
	var place := we.place_info(lv, at)
	if not bool(place.get("on_road", false)) or bool(place.get("in_town", false)):
		return false
	return not we.stand_at(lv, way(lv, k), {"vars": {"dead": String(k["dead"]), "place": String(k["place"]), "kin": of_the_house(k),
		"answered": LandDead.line("kin_answered") if answered(lv, k) else ""}}, we.place_ahead(lv, place), 1).is_empty()


## Has he paid or sat for what he did in that place?
static func answered(lv: LivingValley, k: Dictionary) -> bool:
	var blood: Array = (TownMemory.of(lv.session).town(lv.local_slot, int(String(k["sid"]))).get(TownMemory.ALL, {}) as Dictionary).get("blood", [])
	return not blood.is_empty() and int(blood[3]) == TownMemory.PAID


static func way(lv: LivingValley, k: Dictionary) -> String:
	return planted_way if planted_way != "" else pick("answered" if answered(lv, k) else "open", String(k["dead"]))


static func pick(how: String, who: String) -> String:
	var w: Array = rules()[how]
	return String((rules()["ways"] as Array)[maxi(0, RealmRng.pick_weighted(w.map(func(x: Variant) -> float: return float(x)), 1, AiData.key_id(who), RealmRng.STREAM_DEM_DEATH, 81))])


## The name of whoever comes: of the dead one's house, by their people's names.
static func of_the_house(k: Dictionary) -> String:
	var id := AiData.key_id(String(k["dead"])) & 0xFFFFF
	var first := SettlementPeople._name(String(k["culture"]), "given_f" if id % 2 == 0 else "given_m", 1, 400000 + id)
	return ("%s %s" % [first, String(k["dead"]).get_slice(" ", 1)]).strip_edges() if String(k["dead"]).contains(" ") else first

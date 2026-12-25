extends SkHooks
## Cloud SK: the lore skills' uses in the walked valley (learning by doing). See docs/cloud/sk/DESIGN.md and
## docs/cloud/sk/reach/lore.md.
##
##   medicine     a brew finished at the wise-woman's bench (SIM station_craft, station "bench"): "medicine_brew",
##                more for a better brew; a remedy from Matron Edyth that cured something (SIM cure_disease):
##                "medicine_remedy"; herbs foraged (SIM gather_forage that yielded): "medicine_forage", at most
##                FORAGE_DAY_CAP a game day.
##   stewardship  the walked town's houses, read from ValleyHomes each tick (nothing here is saved; the first look
##                after a bind only notes what is there): a house bought "steward_buy", a furnishing set
##                "steward_furnish", a lodger taken "steward_let", a week reckoned "steward_week" (amount = houses kept),
##                upkeep owed paid off "steward_arrears"; a decree issued at the war council table
##                (ValleyActivityStations.station_action_executed, action "decree_<id>"): "steward_decree", at most
##                DECREE_DAY_CAP a game day.
##   elements /   every spell that leaves the hand (ValleySpellCaster.cast_submitted ok) teaches the skill whose data
##   mysteries    lists its school ("elements_cast" / "mysteries_cast"); one that lands on a matter site teaches more
##                ("elements_cast_matter" / "mysteries_cast_matter"). At most CAST_DAY_CAP casts a game day count per
##                skill (Will already bounds the pace; the cap keeps a day of bolts into the air from buying a tier).

const ATTRIBUTE := "lore"
const CAST_DAY_CAP := 60
const FORAGE_DAY_CAP := 8
const DECREE_DAY_CAP := 3
const HOMES_SUB := "valley_homes"

var _caster: Object = null           # the ValleySpellCaster whose cast_submitted is connected
var _stations: Object = null         # the ValleyActivityStations whose station_action_executed is connected
var _day_counts: Dictionary = {}     # "<what>:<day>" -> uses counted that game day
var _homes_seen: Dictionary = {}     # bid -> {sets, lodger, arrears}
var _homes_looked := false
var _weeks_seen := -1


func _on_bind() -> void:
	on_sim(&"station_craft", _on_station_craft)
	on_sim(&"cure_disease", _on_cure)
	on_sim(&"gather_forage", _on_forage)
	_homes_looked = false
	_homes_seen.clear()
	_weeks_seen = -1
	_watch_signals()


func _on_unbind() -> void:
	if _caster != null and is_instance_valid(_caster) and _caster.is_connected(&"cast_submitted", _on_cast):
		_caster.disconnect(&"cast_submitted", _on_cast)
	if _stations != null and is_instance_valid(_stations) and _stations.is_connected(&"station_action_executed", _on_station_action):
		_stations.disconnect(&"station_action_executed", _on_station_action)
	_caster = null
	_stations = null


func tick(_lv: Node, _dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if book == null:
		return
	zzt = LoadTrace.zz(zzt, "sk_hooks_lore.gd tick:56")
	_watch_signals()
	zzt = LoadTrace.zz(zzt, "sk_hooks_lore.gd tick:57")
	_look_at_homes()


## The caster and the activity stations are made (and remade on a world rebuild) by the valley: connect to the live ones.
func _watch_signals() -> void:
	if lv == null or not is_instance_valid(lv):
		return
	var c: Variant = lv.get(&"_spells")
	if c is Object and is_instance_valid(c) and c != _caster and (c as Object).has_signal(&"cast_submitted"):
		if _caster != null and is_instance_valid(_caster) and _caster.is_connected(&"cast_submitted", _on_cast):
			_caster.disconnect(&"cast_submitted", _on_cast)
		_caster = c
		_caster.connect(&"cast_submitted", _on_cast)
	var st: Variant = lv.get(&"activity_stations")
	if st is Object and is_instance_valid(st) and st != _stations and (st as Object).has_signal(&"station_action_executed"):
		if _stations != null and is_instance_valid(_stations) and _stations.is_connected(&"station_action_executed", _on_station_action):
			_stations.disconnect(&"station_action_executed", _on_station_action)
		_stations = st
		_stations.connect(&"station_action_executed", _on_station_action)


func _day() -> int:
	var s := session()
	if s == null or s.chronicle == null:
		return 0
	return int(s.chronicle.call(&"get_tick")) / 1440


## Counts one use of `what` today; false once `cap` uses were counted (the use then teaches nothing).
func _count_today(what: String, cap: int) -> bool:
	var k := "%s:%d" % [what, _day()]
	var n := int(_day_counts.get(k, 0))
	if n >= cap:
		return false
	if _day_counts.size() > 32:
		_day_counts.clear()
	_day_counts[k] = n + 1
	return true


# ------------------------------------------------------------------ medicine

func _on_station_craft(cmd: GameCommand, res: Dictionary) -> void:
	if String(cmd.args.get("station", res.get("station", ""))) != "bench" or not bool(res.get("ok", false)) or not res.has("quality01"):
		return
	use("medicine_brew", 1.0 + clampf(float(res.get("quality01", 0.0)), 0.0, 1.0))


func _on_cure(_cmd: GameCommand, res: Dictionary) -> void:
	var r: Variant = res.get("result", res)
	if bool(res.get("ok", false)) and r is Dictionary and not ((r as Dictionary).get("cured", []) as Array).is_empty():
		use("medicine_remedy")


func _on_forage(_cmd: GameCommand, res: Dictionary) -> void:
	var rv: Variant = res.get("result", res)
	var r: Dictionary = rv if rv is Dictionary else res
	if bool(res.get("ok", false)) and int(r.get("qty", 0)) > 0 and _count_today("forage", FORAGE_DAY_CAP):
		use("medicine_forage")


# ------------------------------------------------------------------ stewardship

## The session's ValleyHomes if the valley made one (never made here).
func _homes() -> ValleyHomes:
	var s := session()
	var gs: GameSession = s.game_session if s != null else null
	return gs.get_subsystem(HOMES_SUB) as ValleyHomes if gs != null else null


func _look_at_homes() -> void:
	var h := _homes()
	if h == null:
		return
	var now: Dictionary = {}
	var kept := 0
	for bid: int in h.homes_of(slot):
		var hs := h.home_state(slot, bid)
		now[bid] = {"sets": int(hs["sets"]), "lodger": String(hs["lodger"]), "arrears": int(h.deed(bid).get("tax_arrears_cp", 0))}
		if not bool(hs["seized"]):
			kept += 1
	var weeks := int(h.to_dict(slot).get("weeks_done", 0))
	if not _homes_looked:
		_homes_looked = true
		_homes_seen = now
		_weeks_seen = weeks
		return
	for bid: Variant in now:
		var cur: Dictionary = now[bid]
		if not _homes_seen.has(bid):
			use("steward_buy")
			continue
		var was: Dictionary = _homes_seen[bid]
		for _i in maxi(0, int(cur["sets"]) - int(was["sets"])):
			use("steward_furnish")
		if String(was["lodger"]) == "" and String(cur["lodger"]) != "":
			use("steward_let")
		if int(was["arrears"]) > 0 and int(cur["arrears"]) == 0:
			use("steward_arrears")
	if weeks > _weeks_seen and kept > 0:
		for _w in mini(4, weeks - _weeks_seen):
			use("steward_week", float(kept))
	_weeks_seen = weeks
	_homes_seen = now


func _on_station_action(slot_id: int, _station_id: String, action_id: String, receipt: Dictionary) -> void:
	if slot_id != slot or not action_id.begins_with("decree_") or not bool(receipt.get("ok", false)):
		return
	if _count_today("decree", DECREE_DAY_CAP):
		use("steward_decree")


# ------------------------------------------------------------------ elements and mysteries

func _on_cast(player_slot: int, result: Dictionary) -> void:
	if player_slot != slot or book == null or not bool(result.get("ok", false)):
		return
	var school := String(result.get("school", result.get("substance", "")))
	var sk := ValleySpellCaster.sk_skill_of(book, school)
	if sk == "" or not _count_today("cast:" + sk, CAST_DAY_CAP):
		return
	if sk == "elements":
		use("elements_cast_matter" if bool(result.get("matter", false)) else "elements_cast")
	elif sk == "mysteries":
		use("mysteries_cast_matter" if bool(result.get("matter", false)) else "mysteries_cast")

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
	var zzt := Time.get_ticks_usec()
	on_sim(&"station_craft", _on_station_craft)
	zzt = LoadTrace.zz(zzt, "sk_hooks_lore.gd _on_bind:36")
	on_sim(&"cure_disease", _on_cure)
	zzt = LoadTrace.zz(zzt, "sk_hooks_lore.gd _on_bind:37")
	on_sim(&"gather_forage", _on_forage)
	zzt = LoadTrace.zz(zzt, "sk_hooks_lore.gd _on_bind:38")
	_homes_looked = false
	zzt = LoadTrace.zz(zzt, "sk_hooks_lore.gd _on_bind:39")
	_homes_seen.clear()
	zzt = LoadTrace.zz(zzt, "sk_hooks_lore.gd _on_bind:40")
	_weeks_seen = -1
	zzt = LoadTrace.zz(zzt, "sk_hooks_lore.gd _on_bind:41")
	_watch_signals()


func _on_unbind() -> void:
	var zzt := Time.get_ticks_usec()
	if _caster != null and is_instance_valid(_caster) and _caster.is_connected(&"cast_submitted", _on_cast):
		_caster.disconnect(&"cast_submitted", _on_cast)
	zzt = LoadTrace.zz(zzt, "sk_hooks_lore.gd _on_unbind:47")
	if _stations != null and is_instance_valid(_stations) and _stations.is_connected(&"station_action_executed", _on_station_action):
		_stations.disconnect(&"station_action_executed", _on_station_action)
	zzt = LoadTrace.zz(zzt, "sk_hooks_lore.gd _on_unbind:49")
	_caster = null
	zzt = LoadTrace.zz(zzt, "sk_hooks_lore.gd _on_unbind:50")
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
	var zzt := Time.get_ticks_usec()
	if lv == null or not is_instance_valid(lv):
		return
	zzt = LoadTrace.zz(zzt, "sk_hooks_lore.gd _watch_signals:64")
	var c: Variant = lv.get(&"_spells")
	zzt = LoadTrace.zz(zzt, "sk_hooks_lore.gd _watch_signals:65")
	if c is Object and is_instance_valid(c) and c != _caster and (c as Object).has_signal(&"cast_submitted"):
		if _caster != null and is_instance_valid(_caster) and _caster.is_connected(&"cast_submitted", _on_cast):
			_caster.disconnect(&"cast_submitted", _on_cast)
		_caster = c
		_caster.connect(&"cast_submitted", _on_cast)
	zzt = LoadTrace.zz(zzt, "sk_hooks_lore.gd _watch_signals:70")
	var st: Variant = lv.get(&"activity_stations")
	zzt = LoadTrace.zz(zzt, "sk_hooks_lore.gd _watch_signals:71")
	if st is Object and is_instance_valid(st) and st != _stations and (st as Object).has_signal(&"station_action_executed"):
		if _stations != null and is_instance_valid(_stations) and _stations.is_connected(&"station_action_executed", _on_station_action):
			_stations.disconnect(&"station_action_executed", _on_station_action)
		_stations = st
		_stations.connect(&"station_action_executed", _on_station_action)


func _day() -> int:
	var zzt := Time.get_ticks_usec()
	var s := session()
	zzt = LoadTrace.zz(zzt, "sk_hooks_lore.gd _day:80")
	if s == null or s.chronicle == null:
		return 0
	zzt = LoadTrace.zz(zzt, "sk_hooks_lore.gd _day:82")
	return int(s.chronicle.call(&"get_tick")) / 1440


## Counts one use of `what` today; false once `cap` uses were counted (the use then teaches nothing).
func _count_today(what: String, cap: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var k := "%s:%d" % [what, _day()]
	zzt = LoadTrace.zz(zzt, "sk_hooks_lore.gd _count_today:88")
	var n := int(_day_counts.get(k, 0))
	zzt = LoadTrace.zz(zzt, "sk_hooks_lore.gd _count_today:89")
	if n >= cap:
		return false
	zzt = LoadTrace.zz(zzt, "sk_hooks_lore.gd _count_today:91")
	if _day_counts.size() > 32:
		_day_counts.clear()
	zzt = LoadTrace.zz(zzt, "sk_hooks_lore.gd _count_today:93")
	_day_counts[k] = n + 1
	zzt = LoadTrace.zz(zzt, "sk_hooks_lore.gd _count_today:94")
	return true


# ------------------------------------------------------------------ medicine

func _on_station_craft(cmd: GameCommand, res: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if String(cmd.args.get("station", res.get("station", ""))) != "bench" or not bool(res.get("ok", false)) or not res.has("quality01"):
		return
	zzt = LoadTrace.zz(zzt, "sk_hooks_lore.gd _on_station_craft:102")
	use("medicine_brew", 1.0 + clampf(float(res.get("quality01", 0.0)), 0.0, 1.0))


func _on_cure(_cmd: GameCommand, res: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var r: Variant = res.get("result", res)
	zzt = LoadTrace.zz(zzt, "sk_hooks_lore.gd _on_cure:107")
	if bool(res.get("ok", false)) and r is Dictionary and not ((r as Dictionary).get("cured", []) as Array).is_empty():
		use("medicine_remedy")


func _on_forage(_cmd: GameCommand, res: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var rv: Variant = res.get("result", res)
	zzt = LoadTrace.zz(zzt, "sk_hooks_lore.gd _on_forage:113")
	var r: Dictionary = rv if rv is Dictionary else res
	zzt = LoadTrace.zz(zzt, "sk_hooks_lore.gd _on_forage:114")
	if bool(res.get("ok", false)) and int(r.get("qty", 0)) > 0 and _count_today("forage", FORAGE_DAY_CAP):
		use("medicine_forage")


# ------------------------------------------------------------------ stewardship

## The session's ValleyHomes if the valley made one (never made here).
func _homes() -> ValleyHomes:
	var zzt := Time.get_ticks_usec()
	var s := session()
	zzt = LoadTrace.zz(zzt, "sk_hooks_lore.gd _homes:123")
	var gs: GameSession = s.game_session if s != null else null
	zzt = LoadTrace.zz(zzt, "sk_hooks_lore.gd _homes:124")
	return gs.get_subsystem(HOMES_SUB) as ValleyHomes if gs != null else null


func _look_at_homes() -> void:
	var zzt := Time.get_ticks_usec()
	var h := _homes()
	zzt = LoadTrace.zz(zzt, "sk_hooks_lore.gd _look_at_homes:129")
	if h == null:
		return
	zzt = LoadTrace.zz(zzt, "sk_hooks_lore.gd _look_at_homes:131")
	var now: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "sk_hooks_lore.gd _look_at_homes:132")
	var kept := 0
	zzt = LoadTrace.zz(zzt, "sk_hooks_lore.gd _look_at_homes:133")
	for bid: int in h.homes_of(slot):
		var hs := h.home_state(slot, bid)
		now[bid] = {"sets": int(hs["sets"]), "lodger": String(hs["lodger"]), "arrears": int(h.deed(bid).get("tax_arrears_cp", 0))}
		if not bool(hs["seized"]):
			kept += 1
	zzt = LoadTrace.zz(zzt, "sk_hooks_lore.gd _look_at_homes:138")
	var weeks := int(h.to_dict(slot).get("weeks_done", 0))
	zzt = LoadTrace.zz(zzt, "sk_hooks_lore.gd _look_at_homes:139")
	if not _homes_looked:
		_homes_looked = true
		_homes_seen = now
		_weeks_seen = weeks
		return
	zzt = LoadTrace.zz(zzt, "sk_hooks_lore.gd _look_at_homes:144")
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
	zzt = LoadTrace.zz(zzt, "sk_hooks_lore.gd _look_at_homes:156")
	if weeks > _weeks_seen and kept > 0:
		for _w in mini(4, weeks - _weeks_seen):
			use("steward_week", float(kept))
	zzt = LoadTrace.zz(zzt, "sk_hooks_lore.gd _look_at_homes:159")
	_weeks_seen = weeks
	zzt = LoadTrace.zz(zzt, "sk_hooks_lore.gd _look_at_homes:160")
	_homes_seen = now


func _on_station_action(slot_id: int, _station_id: String, action_id: String, receipt: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if slot_id != slot or not action_id.begins_with("decree_") or not bool(receipt.get("ok", false)):
		return
	zzt = LoadTrace.zz(zzt, "sk_hooks_lore.gd _on_station_action:166")
	if _count_today("decree", DECREE_DAY_CAP):
		use("steward_decree")


# ------------------------------------------------------------------ elements and mysteries

func _on_cast(player_slot: int, result: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if player_slot != slot or book == null or not bool(result.get("ok", false)):
		return
	zzt = LoadTrace.zz(zzt, "sk_hooks_lore.gd _on_cast:175")
	var school := String(result.get("school", result.get("substance", "")))
	zzt = LoadTrace.zz(zzt, "sk_hooks_lore.gd _on_cast:176")
	var sk := ValleySpellCaster.sk_skill_of(book, school)
	zzt = LoadTrace.zz(zzt, "sk_hooks_lore.gd _on_cast:177")
	if sk == "" or not _count_today("cast:" + sk, CAST_DAY_CAP):
		return
	zzt = LoadTrace.zz(zzt, "sk_hooks_lore.gd _on_cast:179")
	if sk == "elements":
		use("elements_cast_matter" if bool(result.get("matter", false)) else "elements_cast")
	elif sk == "mysteries":
		use("mysteries_cast_matter" if bool(result.get("matter", false)) else "mysteries_cast")

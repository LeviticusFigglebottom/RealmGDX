extends SceneTree
## Cloud CT (handoff step 4): a region town's crises are the Chronicle's, read live. A real Chronicle (the warlike
## preset, wars constant) runs day by day from its first day until an army besieges one of its settlements and until the siege is over.
## The town's business is asked through TownLife with the towns planned once, before the siege, and never again:
##   CL1  before: no siege at the town
##   CL2  the siege is there within the hour, with no replan: dearer, thinner shelves, other words, other hours
##   CL3  a neighbour that is not besieged does not have it
##   CL4  when the army has gone the siege is gone, again with no replan
##   CL5  a fire lit in the Chronicle is a fire in the town
##   planted: the record the town was planned from (the old reading) misses the siege
##
## Run: godot --headless --path game --script res://world/townlife/tests/test_town_crises.gd

const JK := preload("res://core/journey_knobs.gd")
const SEED := 11
const PRESET := "shattered_provinces"
const KNOBS := {"politics.war_frequency": "constant", "time.live_politics_days": 1}
const MAX_DAYS := 1500

var _fails := 0
var _n := 0


class Sess:
	extends RefCounted
	var world_seed := SEED
	var chronicle: Object = null
	var deeds: Object = null
	var game_session: Object = null


class Lv:
	extends Node
	var session := Sess.new()
	var local_slot := 0
	var ai_director: Object = null


## The towns are laid by hand (the planner's records are the towns journey's business): two shops and a gate each.
class Towns:
	extends TownLife
	var laid: Array = []
	var plans := 0

	func towns(lv: Node) -> Array:
		if _towns.is_empty():
			plans += 1
			for t: Dictionary in laid:
				_towns.append({"town": t, "businesses": TownModel.plan_town(SEED, t)})
		return _towns


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String, detail := "") -> void:
	_n += 1
	if not ok:
		_fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _besieged(ch: Object) -> Array:
	var out: Array = []
	for s: Dictionary in (ch.call(&"get_settlements") as Array):
		if bool(s.get("besieged", false)):
			out.append(int(s["id"]))
	return out


func _town(id: int, name: String) -> Dictionary:
	return {"sid": "s%d" % id, "settlement_id": id, "entity": id + 7, "name": name, "tier": "city", "wealth": 2, "culture": "", "family": "anglo",
		"trades": ["grain"], "facts": {"walls": true, "garrison": true}, "crises": [], "buildings": [],
		"places": [{"kind": "general_shop", "pos": Vector3.ZERO, "building_id": "a"}, {"kind": "gatehouse", "pos": Vector3(20, 0, 0), "building_id": "b"}]}


func _biz(tl: TownLife, lv: Node, id: int, kind: String) -> Dictionary:
	for b: Dictionary in tl.businesses(lv):
		if String(b["sid"]) == "s%d" % id and String(b["kind"]) == kind:
			return b
	return {}


func _shelf(b: Dictionary, crises: Array) -> int:
	var n := 0
	for v: Variant in (TownModel.stock_mean(SEED, b, crises) as Dictionary).values():
		n += int(v)
	return n


func _run() -> void:
	# Which settlement falls under siege, and on which day: one Chronicle finds out, its twin is the one the town reads.
	var scout := _grow()
	if scout == null:
		_ok("CL0", false, "the Chronicle grows")
		_end()
		return
	var day := 0
	var hit := 0
	while day < MAX_DAYS and hit == 0:
		var before := _besieged(scout)
		scout.call(&"advance_days", 1)
		day += 1
		for id: int in _besieged(scout):
			if not before.has(id) and before.is_empty():
				hit = id
				break
	_ok("CL0", hit != 0, "the Chronicle besieges a town of its own on day %d" % day)
	if hit == 0:
		_end()
		return
	var ch := _grow()
	ch.call(&"advance_days", day - 1)
	var other := 0
	for s: Dictionary in (ch.call(&"get_settlements") as Array):
		if int(s["id"]) != hit and other == 0:
			other = int(s["id"])
	var lv := Lv.new()
	root.add_child(lv)
	lv.session.chronicle = ch
	var tl := Towns.new()
	tl.laid = [_town(hit, "Hithe"), _town(other, "Overton")]
	var sid := "s%d" % hit
	var shop := _biz(tl, lv, hit, "general_shop")
	var gate := _biz(tl, lv, hit, "gatehouse")
	var c0 := tl.crises_at(lv, sid)
	_ok("CL1", not c0.has("siege"), "the day before, no siege at the town", str(c0))
	ch.call(&"advance_days", 1)
	var c1 := tl.crises_at(lv, sid)
	var row: Dictionary = TownModel.rows_of(shop)[0]
	var p0 := TownModel.price_of(shop, row, c0)
	var p1 := TownModel.price_of(shop, row, c1)
	var w0 := TownModel.greeting(shop, c0, 3)
	var w1 := TownModel.greeting(shop, c1, 3)
	_ok("CL2", c1.has("siege") and p1 > p0 and _shelf(shop, c1) < _shelf(shop, c0) and w1 != w0 and tl.plans == 1
			and str(TownModel.hours_of(gate, c1)) != str(TownModel.hours_of(gate, [])),
		"the siege is in the town's shop with no replan: price %d -> %d, shelves %d -> %d, the gate's hours changed" % [p0, p1, _shelf(shop, c0), _shelf(shop, c1)], str(c1) + " " + w1.left(60))
	_ok("CL3", not tl.crises_at(lv, "s%d" % other).has("siege"), "the neighbour is not besieged", str(tl.crises_at(lv, "s%d" % other)))
	_ok("CL-planted", not ((tl.laid[0] as Dictionary)["crises"] as Array).has("siege"), "planted: the record the towns were planned from misses the siege")
	var days := 0
	while days < 400 and _besieged(ch).has(hit):
		ch.call(&"advance_days", 1)
		days += 1
	var c2 := tl.crises_at(lv, sid)
	_ok("CL4", days < 400 and not c2.has("siege") and tl.plans == 1, "after %d days the army has gone, and the siege with it" % days, str(c2))
	var lit := bool(ch.call(&"debug_ignite", other, 120, 0)) if ch.has_method(&"debug_ignite") else false
	var fire := false
	for _i in 3:
		ch.call(&"run_to_tick", int(ch.call(&"get_tick")) + 60)
		fire = fire or tl.crises_at(lv, "s%d" % other).has("fire")
	_ok("CL5", fire, "a fire lit in the Chronicle is a fire in the town within three hours", "lit %s" % str(lit))
	lv.queue_free()
	_end()


func _grow() -> Object:
	var ch: Object = ClassDB.instantiate("Chronicle")
	ch.call(&"set_threads", 2)
	if not bool(ch.call(&"create_with", DataRoot.preset_path(PRESET), SEED, DataRoot.schema_path(), JK.chronicle_sets(KNOBS))):
		print("create_with failed: ", ch.call(&"get_error"))
		return null
	return ch


func _end() -> void:
	print("TOWN CRISES: %d/%d passed" % [_n - _fails, _n])
	quit(1 if _fails > 0 else 0)

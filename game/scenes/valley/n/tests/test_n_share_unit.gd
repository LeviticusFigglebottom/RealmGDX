extends SceneTree
## Lane N (docs/cloud/n/reach/caravan_share.md): a share in a cart, its rules, on a real session and its Chronicle but no
## walked valley (~1 min).
##   RULES    the set days, what men take, the carriage, the road's danger, a town's purse
##   PARTY    a Chronicle caravan's record read as out, back, home or lost
##   SAVE     the loads go through make -> JSON -> validate -> read unchanged; a slot with none writes nothing
##   BOUND    120 days on three worlds: a man who does nothing but put coin on every cart that pays earns less
##            than an honest day's work (HONEST_DAY_CP), and is not ruined by it
##   ROAD     over those days some carts are stopped, most are not
##   PLANTED  the bound without the cart's room, the glut and the carriage is broken; a caravan lost read as home is caught; half a bale in
##            a save is refused
## Run: godot --headless --path game --script res://scenes/valley/n/tests/test_n_share_unit.gd

const HONEST_DAY_CP := 166      # test_n_mixed_week_e2e: a day of mixed work
const DAYS := 120
const SEEDS := [1, 11, 77]

var _passed := 0
var _failed := 0


class Host extends Node:
	var session: ValleySession = null
	var world: Object = null
	var local_slot := 0
	var living_clock: Object = null


func _initialize() -> void:
	_run()
	print("test_n_share_unit: %d passed, %d failed" % [_passed, _failed])
	quit(_failed)


func _ok(gate: String, label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
	print("  [%s] %s :: %s%s" % ["PASS" if cond else "FAIL", gate, label, (" -- " + detail) if detail != "" else ""])


func _rules() -> void:
	var day := 1440
	_ok("RULES", "she leaves on set days at noon, never in the past", ValleyShare.next_leave(8 * day + 700, 4, 720) == 8 * day + 720
		and ValleyShare.next_leave(8 * day + 720, 4, 720) == 12 * day + 720 and ValleyShare.next_leave(9 * day, 4, 720) == 12 * day + 720)
	var g := {"grain": 7, "cloth": 1}
	var t := ValleyShare.taken(g, 3400)
	_ok("RULES", "men take a third, rounded up, and the rest goes on", t == {"grain": 3, "cloth": 1} and ValleyShare.less(g, t) == {"grain": 4}, str(t))
	_ok("RULES", "the carriage is a tenth, and never more than there is", ValleyShare.carriage(200) == 20 and ValleyShare.carriage(5) == 2 and ValleyShare.carriage(1) == 1 and ValleyShare.carriage(0) == 0)
	_ok("RULES", "a cleared camp halves the danger, and there is a ceiling", ValleyShare.risk_of(0.2, true) < ValleyShare.risk_of(0.2, false) and ValleyShare.risk_of(5.0, false) <= 0.6)
	var m := ValleyLand.cfg("market")
	var path := ValleyLand.path_of(m, "cloth", 10000, 0, 10, false, 4.0)
	var all := ValleyShare.sale("cloth", path, 100000)
	var part := ValleyShare.sale("cloth", path, 60)
	_ok("RULES", "each bale sells for less than the last, and a town's purse ends", int(all["sold"]) == 10 and int(all["sum"]) < 10 * ValleySurfaces._stall_pays(&"cloth", 10000)
		and int(part["sum"]) <= 60 and int(part["sold"]) > 0 and int(ValleyShare.sale("cloth", path.slice(0, int(part["sold"]) + 2), 100000)["sum"]) > 60, "%s %s" % [str(all), str(part)])


func _party_faults(f: Callable) -> Array[String]:
	var bad: Array[String] = []
	var day := 1440
	for c: Array in [[{"status": "trade", "depart": 0, "arrive": 1460}, "out", "out"], [{"status": "return", "depart": 0, "arrive": 1460}, "out", "back"],
			[{"status": "idle", "depart": 0, "arrive": 2 * day}, "back", "home"], [{"status": "idle", "depart": 0, "arrive": 30 * day}, "out", "lost"],
			[{"status": "idle", "depart": 0, "arrive": 30 * day}, "back", "lost"], [{"status": "trade", "depart": 0, "arrive": 1460}, "back", "home"], [{}, "out", "lost"]]:
		if String(f.call(c[0], c[1], day, 0)) != String(c[2]):
			bad.append("%s while %s read as %s" % [str(c[0]), c[1], f.call(c[0], c[1], day, 0)])
	return bad


func _save() -> void:
	var l := {"cart": "caravan", "party": 432345564227567617, "to": 216172782113783810, "stage": "back", "why": "snow", "leaves": 1038960, "way_min": 1469, "home": 1041900,
		"chance": 0.09, "chance_bp": 900, "guarded": 1, "late_min": 1440, "sum": 210, "paid": 189, "cost": 120, "goods": {"cloth": 2}, "taken": {}, "sold": {"cloth": 4}}
	var rec := {"loads": [l], "tell": {"kind": "good", "good": "cloth", "to": 216172782113783810, "day": 721}}
	var sv := ValleyShareSave.make_slot(rec)
	var parsed: Variant = JSON.parse_string(JSON.stringify(sv))
	var back := ValleyShareSave.read_slot(parsed)
	_ok("SAVE", "a load survives JSON, its great ids too", ValleyShareSave.validate(parsed) == "" and JSON.stringify(ValleyShareSave.make_slot(back)) == JSON.stringify(sv)
		and int(back["loads"][0]["party"]) == 432345564227567617 and int(back["tell"]["to"]) == 216172782113783810, ValleyShareSave.validate(parsed))
	_ok("SAVE", "a slot with nothing on the road writes nothing", ValleyShareSave.make_slot({"loads": [], "tell": {}}).is_empty())
	parsed["loads"][0]["goods"]["cloth"] = 1.5
	_ok("PLANTED", "half a bale in a save is refused", ValleyShareSave.validate(parsed) != "")


## `days` of putting coin on every cart that pays, on world `sd`: {net, trips, stopped, lost, worst}.
func _live(sd: int, days: int, greedy: bool) -> Dictionary:
	var h := Host.new()
	h.session = ValleySession.new()
	var s := h.session
	s.boot({"world_seed": sd, "seed": sd})
	root.add_child(h)
	var land := ValleyLand.of(h)
	land.shared = land._new_shared()
	land._bind_surfaces()
	var sh := ValleyShare.of(h)
	sh.set_process(false)
	land.set_process(false)
	if greedy:
		ValleyShare._doc = ValleyShare.doc().duplicate(true)
		ValleyShare._doc.merge({"room": 60, "coin_units": 60, "carriage_bp": 0, "carriage_min_cp": 0, "town_purse_cp": 1000000}, true)
		var m := ValleyLand.cfg("market")
		for k: String in m.keys():
			if k.contains("glut_step_bp") or k.contains("dearth_step_bp"):
				m[k] = {} if m[k] is Dictionary else 0
	var sf := s.surfaces
	sf.credit_coin(0, 2000 - sf.coin_of(0))
	var out := {"net": 0, "trips": 0, "stopped": 0, "lost": 0}
	for d in days:
		for cart: String in ["valley", "caravan"]:
			sh.settle(0)
			var l := sh.load_on(0, cart)
			if String(l.get("stage", "")) in ["home", "lost"]:
				out["trips"] = int(out["trips"]) + 1
				out["stopped"] = int(out["stopped"]) + (1 if String(l["why"]) == "men" else 0)
				out["lost"] = int(out["lost"]) + (1 if String(l["stage"]) == "lost" else 0)
				sh.choose(0, "share:%s:collect" % cart)
				l = {}
			if l.is_empty():
				var o := sh.offer(0, cart)
				var b := sh.best_buy(0, int(o["to"]), int(ValleyShare.doc()["room"])) if not o.is_empty() else {}
				if not b.is_empty():
					sh.choose(0, "share:%s:coin:%s" % [cart, b["g"]])
		s.chronicle.call(&"advance_days", 1)
		s.call(&"sync_place")
		land._catch_up()
		land._apply_market()
	out["net"] = sf.coin_of(0) - 2000
	ValleyShare._doc = {}
	h.free()
	return out


func _run() -> void:
	print("test_n_share_unit: a share in a cart")
	_rules()
	_ok("PARTY", "the Chronicle's record of a caravan is read as it stands", _party_faults(Callable(ValleyShare, &"party_stage")).is_empty(), str(_party_faults(Callable(ValleyShare, &"party_stage"))))
	_ok("PLANTED", "a reader that takes every idle caravan for one come home is caught", not _party_faults(func(p: Dictionary, w: String, n: int, l: int) -> String:
		var r := ValleyShare.party_stage(p, w, n, l)
		return "home" if r == "lost" else r).is_empty())
	_save()
	var per: Array[String] = []
	var worst := 0.0
	var trips := 0
	var stopped := 0
	for sd: int in SEEDS:
		var r := _live(sd, DAYS, false)
		per.append("seed %d %s" % [sd, str(r)])
		worst = maxf(worst, float(r["net"]) / float(DAYS))
		trips += int(r["trips"])
		stopped += int(r["stopped"])
		if int(r["net"]) < -200:
			worst = INF
	_ok("BOUND", "coin on every cart that pays earns less than an honest day's work, and ruins nobody", worst <= HONEST_DAY_CP, "best %.0f a day; %s" % [worst, "; ".join(per)])
	_ok("ROAD", "some carts are stopped, most are not", trips >= 20 and stopped >= 1 and stopped * 2 < trips, "%d of %d" % [stopped, trips])
	var g := _live(77, 60, true)
	_ok("PLANTED", "a cart without end, stalls that never fill and no carriage break the bound", float(g["net"]) / 60.0 > HONEST_DAY_CP, "%.0f a day %s" % [float(g["net"]) / 60.0, str(g)])

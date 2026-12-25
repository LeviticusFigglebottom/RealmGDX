extends SceneTree
## Cloud MQ, GrainCarts: the rules of a load on the road, without a scene.
##   GC1  a load is not there before its hours are over; then once
##   GC2  the same seed, the same road: attack and share are drawn alike; over many loads the danger is what the data says
##   GC3  with an armed man beside it nobody falls on it; planted: without him the same load is fallen upon
##   GC4  robbed: never more comes in than was sent, never all of it; held: all of it
##   GC5  saved on the way and loaded: the same end; a settlement's id survives JSON
##   godot --headless --path game --script res://tests/world/test_grain_carts.gd

const TO := {"settlement_id": 216172782113783809, "name": "Galoford"}

var _failed := 0
var _checks := 0


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_checks += 1
	_failed += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(400)])


func _initialize() -> void:
	var g := GrainCarts.new()
	g.send(11, 0, TO, 5, {"id": 2, "road": "west_road", "names": ["Hob"]}, 6.0, 1000, 0.0)
	var early := g.advance(1000 + 359)
	var there := g.advance(1000 + 360)
	_ok("GC1", early.is_empty() and there.size() == 1 and int((there[0]["arrived"] as Dictionary)["left"]) == 5 and g.advance(9000).is_empty(), "there when its hours are over, once", [early, there])

	var hits := 0
	var same := true
	for k in 400:
		var a := GrainCarts.new()
		var b := GrainCarts.new()
		a.seq = k
		b.seq = k
		var la := a.send(11, 0, TO, 5, {}, 6.0, 0, 0.3)
		var lb := b.send(11, 0, TO, 5, {}, 6.0, 0, 0.3)
		same = same and la == lb and (int(la["attack_at"]) == -1 or int(la["attack_at"]) in range(20, 241))
		hits += int(int(la["attack_at"]) >= 0)
	_ok("GC2", same and hits in range(90, 151), "drawn by the seed, as often as the data says", hits)

	var walks := GrainCarts.new()
	var alone := GrainCarts.new()
	walks.send(11, 0, TO, 5, {}, 6.0, 0, 1.0)["with"] = true
	alone.send(11, 0, TO, 5, {}, 6.0, 0, 1.0)
	var w := walks.advance(300)
	var al := alone.advance(300)
	_ok("GC3", w.is_empty() and String(walks.loads[0]["attack"]) == "held" and al.size() == 1 and al[0].has("attack"), "walked beside, it is let be; alone it is not", [w, al])

	var shares := {}
	for k in 200:
		var r := GrainCarts.new()
		r.seq = k
		var l := r.send(11, 0, TO, 5, {}, 6.0, 0, 1.0)
		r.resolve(11, l, false)
		shares[int(l["left"])] = int(shares.get(int(l["left"]), 0)) + 1
	var h := GrainCarts.new()
	var hl := h.send(11, 0, TO, 5, {}, 6.0, 0, 1.0)
	h.resolve(11, hl, true)
	_ok("GC4", shares.keys().all(func(k: int) -> bool: return k >= 0 and k < 5) and shares.size() >= 3 and int(hl["left"]) == 5, "robbed is robbed, held is held", shares)

	var s := GrainCarts.new()
	s.send(11, 0, TO, 5, {"id": 2}, 6.0, 0, 1.0)
	var back := GrainCarts.new()
	var ok: Dictionary = back.load_shared_dict(JSON.parse_string(JSON.stringify(s.save_shared_dict())))
	var bad: Dictionary = GrainCarts.new().load_shared_dict({"schema_version": 99})
	_ok("GC5", bool(ok["ok"]) and not bool(bad["ok"]) and back.loads == s.loads and int(back.loads[0]["sid"]) == int(TO["settlement_id"]), "saved on the way", [back.loads, bad])
	print("GRAIN CARTS: %s (%d checks, %d failed)" % ["PASS" if _failed == 0 else "FAIL", _checks, _failed])
	quit(1 if _failed > 0 else 0)

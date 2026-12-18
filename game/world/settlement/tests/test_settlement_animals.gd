extends SceneTree
## Gates for the outlying settlements' tame animals (docs/slice/b1/SETTLEMENTS.md section 15): which animals a place
## has comes from data/world/settlement_animals.json by trade, centre and buildings; they live (through YardAnimals and
## the creature kit) only while their settlement is live, inside their pens, on world.ground_y_at, the same for the same
## seed, within the caps; region off (Belorgard) builds none.
## godot --headless --path game --script res://world/settlement/tests/test_settlement_animals.gd

const D := preload("res://world/region/region_design.gd")
const SEEDS: Array[int] = [1, 2]

var fails := 0
var checks := 0


func _ok(c: bool, what: String) -> void:
	checks += 1
	print(("PASS " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


class FakeRegion extends RefCounted:
	var design: RegionDesign = null


class FakeWorld extends Node3D:
	var region: Object = null
	var players: Array = []
	var culture_id := &"hearthfolk"

	func ground_y_at(x: float, z: float) -> float:
		var reg := region as FakeRegion
		return reg.design.sample_height(x, z) if reg != null and reg.design != null else 0.0


class Viewer extends Node3D:
	var crouched := false
	var sprint := false
	var velocity := Vector3.ZERO
	var slot := 0
	var face_yaw := 0.0


func _director(world: FakeWorld, minute: float, crowd := true) -> AiDirector:
	var d := AiDirector.new()
	root.add_child(d)
	d.setup(null, world, {"world_seed": 1, "visuals": true, "threaded_rigs": false, "fixed_minute": minute,
		"ai_residents": false, "ai_traffic": false, "ai_wildlife": false, "ai_yard": false, "ai_settlements": crowd,
		"ai_settlement_animals": true})
	return d


func _world(design: RegionDesign, viewers := 1) -> FakeWorld:
	var w := FakeWorld.new()
	if design != null:
		var r := FakeRegion.new()
		r.design = design
		w.region = r
	root.add_child(w)
	for i in viewers:
		var v := Viewer.new()
		v.slot = i
		w.add_child(v)
		w.players.append(v)
	return w


func _free(d: AiDirector, w: Node) -> void:
	if d != null:
		d.teardown()
		d.get_parent().remove_child(d)
		d.free()
	if w != null:
		w.get_parent().remove_child(w)
		w.free()


static func _set_of(flocks: Array) -> Array:
	var sp := {}
	for f: Dictionary in flocks:
		sp[String(f["species"])] = int(sp.get(String(f["species"]), 0)) + int(f["n"])
	var keys := sp.keys()
	keys.sort()
	return keys.map(func(k: String) -> String: return "%s x%d" % [k, sp[k]])


func _run() -> void:
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(1)
	var doc := SettlementAnimals.data()
	var caps: Dictionary = doc["caps"]
	var cap_n := int(caps["animals_per_settlement"])
	var cap_sp := int(caps["species_per_settlement"])
	var cap_live := int(caps["settlements_with_animals"])
	var rule_of := {}
	for r: Dictionary in doc["rules"]:
		rule_of[String(r["id"])] = r
	for s: int in SEEDS:
		var design := RegionDesign.new()
		design.setup(bel, s, D.make_plan(s, [], 0, {}), true)
		var recs: Array = design.settlement_recs
		_ok(not recs.is_empty(), "seed %d: the region design has %d settlements" % [s, recs.size()])
		if recs.is_empty():
			continue
		# ---- the plan: from data, different by trade, within the caps.
		var by_trade := {}
		var from_data := true
		var plan_caps := true
		for rec: Dictionary in recs:
			var fl := SettlementAnimals.plan(rec, s)
			var tot := 0
			var sp := {}
			for f: Dictionary in fl:
				var rule: Dictionary = rule_of.get(String(f["rule"]), {})
				from_data = from_data and not rule.is_empty() and SettlementAnimals.matches(rule.get("when", {}), rec) \
					and String(rule["species"]) == String(f["species"])
				tot += int(f["n"])
				sp[String(f["species"])] = true
			plan_caps = plan_caps and tot <= cap_n and sp.size() <= cap_sp and tot > 0
			by_trade[String(rec["trade"])] = _set_of(fl)
			print("  seed %d %s (%s, %s, %s): %s" % [s, rec["id"], rec["trade"], rec["centre"], ", ".join((rec["buildings"] as Array).map(func(b: Dictionary) -> String: return String(b["type"])).filter(func(t: String) -> bool: return not t in ["cottage", "croft", "longhouse"])), ", ".join(_set_of(fl))])
		var trades := by_trade.keys()
		var differ := trades.size() >= 2
		for i in trades.size():
			for j in range(i + 1, trades.size()):
				differ = differ and by_trade[trades[i]] != by_trade[trades[j]]
		_ok(from_data, "seed %d: every flock comes from a rule of settlement_animals.json whose `when` the settlement meets" % s)
		_ok(differ, "seed %d: settlements of %d different trades (%s) get different animals" % [s, trades.size(), ", ".join(trades)])
		_ok(plan_caps, "seed %d: every settlement has animals, at most %d animals and %d species each" % [s, cap_n, cap_sp])
		# The calls of the trades and buildings.
		var calls := true
		var call_notes: Array = []
		for rec: Dictionary in recs:
			var sps := {}
			for f: Dictionary in SettlementAnimals.plan(rec, s):
				sps[String(f["species"])] = true
			var types := (rec["buildings"] as Array).map(func(b: Dictionary) -> String: return String(b["type"]))
			if String(rec["centre"]) == "fold" or String(rec["trade"]) == "cloth":
				calls = calls and sps.has("sheep")
				call_notes.append("%s: sheep" % rec["id"])
			if types.has("tavern"):
				calls = calls and (sps.has("horse") or sps.has("mule"))
				call_notes.append("%s inn: horse/mule" % rec["id"])
			if String(rec["trade"]) == "grain":
				calls = calls and sps.has("cow")
				call_notes.append("%s grain: oxen" % rec["id"])
			calls = calls and (sps.has("hen") or sps.has("cat") or sps.has("dog"))
		_ok(calls, "seed %d: the trade and buildings call for their animals (%s)" % [s, "; ".join(call_notes)])

		# ---- live only near a viewer.
		var rec0: Dictionary = recs[0]
		var c: Vector2 = rec0["pos"]
		var w := _world(design)
		var d := _director(w, 10.0 * 60.0 + 30.0)
		var sa := d.settlement_animals
		_ok(sa != null and sa.herds.size() == recs.size() and sa.crowd == d.settlements, "seed %d: the AiDirector mounts SettlementAnimals over every settlement, following the crowd" % s)
		if sa == null:
			_free(d, w)
			continue
		var v := w.players[0] as Viewer
		v.position = Vector3(c.x + 5000.0, 0.0, c.y + 5000.0)
		for _i in 10:
			d.tick(0.05)
		_ok(sa.counts["animals"] == 0 and sa.drawn_mesh_count() == 0 and sa.get_child_count() == 0,
			"seed %d: far viewer: 0 animals, 0 drawn, no nodes" % s)
		var max_us := 0
		var max_draws := 0
		for ri in recs.size():
			var rec: Dictionary = recs[ri]
			var cc: Vector2 = rec["pos"]
			v.position = Vector3(cc.x + 3.0, design.sample_height(cc.x + 3.0, cc.y), cc.y + 3.0)
			var steady := 0
			for k in 160:
				# Walk the viewer round the centre so the shy ones run (and must stay in their pens).
				var ang := float(k) * 0.08
				var p := cc + Vector2(cos(ang), sin(ang)) * 9.0
				v.position = Vector3(p.x, design.sample_height(p.x, p.y), p.y)
				var t0 := Time.get_ticks_usec()
				d.tick(0.05)
				if k > 20:
					steady = maxi(steady, Time.get_ticks_usec() - t0)
				max_draws = maxi(max_draws, sa.drawn_mesh_count())
			max_us = maxi(max_us, steady)
			var ani := sa.animals()
			var mine := ani.filter(func(a: Dictionary) -> bool: return a["settlement"] == String(rec["id"]))
			var planned := 0
			for f: Dictionary in SettlementAnimals.plan(rec, s):
				planned += int(f["n"])
			var in_pen := true
			var on_ground := true
			var walls := true
			var worst := 0.0
			var ctx := SettlementAnimals.clear_of(rec)
			for a: Dictionary in mine:
				var off := (a["pos"] as Vector2).distance_to(a["home"]) - float(a["radius"])
				worst = maxf(worst, off)
				in_pen = in_pen and bool(a["ring"]) and off <= 0.01
				var p2: Vector2 = a["pos"]
				on_ground = on_ground and absf(float(a["y"]) - w.ground_y_at(p2.x, p2.y)) < 0.01
				walls = walls and not SettlementAnimals.blocked(ctx, p2, [], false)
			var species := {}
			for a: Dictionary in mine:
				species[a["species"]] = true
			_ok(sa.counts["live"] >= 1 and mine.size() > 0 and mine.size() <= cap_n and species.size() <= cap_sp and sa.drawn_mesh_count() <= cap_sp,
				"seed %d: viewer at %s (%s): %d of %d planned animals stand, %d species, %d crowds drawn (%d drawn animals)" % [s, rec["id"], rec["trade"], mine.size(), planned, species.size(), sa.drawn_mesh_count(), sa.counts["drawn"]])
			_ok(in_pen and walls, "seed %d: %s: after 8 s with a viewer circling, every animal is inside its pen (worst %.2f m past the fence) and out of the walls" % [s, rec["id"], worst])
			_ok(on_ground, "seed %d: %s: every animal stands on world.ground_y_at" % [s, rec["id"]])
		_ok(max_draws <= cap_sp * cap_live, "seed %d: draw calls of the animals at most %d (cap %d species x %d settlements)" % [s, max_draws, cap_sp, cap_live])
		print("  seed %d: slowest steady tick of the director with the crowd and animals %.2f ms" % [s, max_us / 1000.0])
		# ---- determinism: another director, the same frames, the same animals in the same places.
		var w2 := _world(design)
		var d2 := _director(w2, 10.0 * 60.0 + 30.0)
		var w3 := _world(design)
		var d3 := _director(w3, 10.0 * 60.0 + 30.0)
		for k in 60:
			var p3 := c + Vector2(20.0, float(k) * 0.1)
			(w2.players[0] as Viewer).position = Vector3(p3.x, 0.0, p3.y)
			(w3.players[0] as Viewer).position = Vector3(p3.x, 0.0, p3.y)
			d2.tick(0.05)
			d3.tick(0.05)
		var a2 := d2.settlement_animals.animals()
		var a3 := d3.settlement_animals.animals()
		var same := a2.size() == a3.size() and a2.size() > 0
		for i in mini(a2.size(), a3.size()):
			same = same and a2[i]["species"] == a3[i]["species"] and (a2[i]["pos"] as Vector2) == (a3[i]["pos"] as Vector2)
		var plan_same := true
		for rec: Dictionary in recs:
			plan_same = plan_same and str(SettlementAnimals.plan(rec, s)) == str(SettlementAnimals.plan(rec, s))
		_ok(same and plan_same, "seed %d: same seed, same flocks and the same %d animals in the same places after 3 s" % [s, a2.size()])
		_free(d2, w2)
		_free(d3, w3)
		# ---- caps over many viewers: a viewer in every settlement.
		var wm := _world(design, recs.size())
		var dm := _director(wm, 10.0 * 60.0 + 30.0, false)
		for i in recs.size():
			var pc: Vector2 = recs[i]["pos"]
			(wm.players[i] as Viewer).position = Vector3(pc.x, 0.0, pc.y)
		var max_with := 0
		var max_ani := 0
		var max_dc := 0
		var anim_us := 0
		var anim_sum := 0
		var wake_us := 0
		for i in 70:
			var t2 := Time.get_ticks_usec()
			dm.tick(0.05)
			var dt_us := Time.get_ticks_usec() - t2
			if i >= 10:
				anim_us = maxi(anim_us, dt_us)
				anim_sum += dt_us
			else:
				wake_us = maxi(wake_us, dt_us)
			max_with = maxi(max_with, int(dm.settlement_animals.counts["with_animals"]))
			max_ani = maxi(max_ani, int(dm.settlement_animals.counts["animals"]))
			max_dc = maxi(max_dc, dm.settlement_animals.drawn_mesh_count())
		_ok(int(dm.settlement_animals.counts["live"]) == recs.size() and max_with <= cap_live and max_ani <= cap_live * cap_n and max_dc <= cap_live * cap_sp,
			"seed %d: a viewer in each of %d settlements (own lod, no crowd): %d live, at most %d with animals (cap %d), %d animals (cap %d), %d crowds drawn (cap %d); a tick with only the animals %.2f ms mean, %.2f ms slowest (waking a settlement's animals %.1f ms)" % [s, recs.size(), dm.settlement_animals.counts["live"], max_with, cap_live, max_ani, cap_live * cap_n, max_dc, cap_live * cap_sp, anim_sum / 60000.0, anim_us / 1000.0, wake_us / 1000.0])
		_free(dm, wm)
		# ---- the viewer leaves: no animal, no node.
		v.position = Vector3(c.x + 5000.0, 0.0, c.y + 5000.0)
		d.tick(0.05)
		_ok(sa.counts["animals"] == 0 and sa.animals().is_empty() and sa.get_child_count() == 0 and sa.drawn_mesh_count() == 0,
			"seed %d: the viewer leaves: 0 animals, no nodes left" % s)
		_free(d, w)

	# Region off (Belorgard): none.
	var wb := _world(null)
	var db := _director(wb, 10.0 * 60.0)
	_ok(db.settlement_animals == null and db.get_node_or_null("SettlementAnimals") == null, "region off: the AiDirector builds no SettlementAnimals")
	_free(db, wb)

	print("PASS" if fails == 0 else "FAILED (%d)" % fails)
	print("SUMMARY %d/%d" % [checks - fails, checks])
	quit(0 if fails == 0 else 1)

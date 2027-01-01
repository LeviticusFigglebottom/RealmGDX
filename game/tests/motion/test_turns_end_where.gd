extends SceneTree
## Lane prod-motion: that people step round as they turn is a picture only. The same morning minute is lived three times, with the
## feet that step, without them, and with them again: every resident of Belorgard and everybody drawn in the biggest settlement stands
## at the same place, turned the same way, to a tenth of a millimetre. The two runs alike show that the comparison itself holds still.
##   godot --headless --fixed-fps 60 --path game --script res://tests/motion/test_turns_end_where.gd
##   EW   the end places are equal                                         (planted: one of them moved by a centimetre)

const Walk := preload("res://tests/motion/test_walk_smooth.gd")
const D := preload("res://world/region/region_design.gd")
const SECS := 40.0
const DT := 1.0 / 60.0
var _bad := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(c: bool, what: String) -> void:
	print("%s EW %s" % ["ok  " if c else "FAIL", what])
	_bad += int(not c)


func _live(design: RegionDesign, steps: bool) -> Dictionary:
	RigAnimator.turns_feet = steps
	seed(7)
	var w := Walk.FakeWorld.new()
	var reg := Walk.FakeRegion.new()
	reg.design = design
	w.region = reg
	root.add_child(w)
	var v := Walk.Viewer.new()
	w.add_child(v)
	w.players = [v]
	var fv := Walk.FakeValley.new()
	var sky := Walk.SkyClock.new()
	fv.atmosphere_rig = sky
	root.add_child(fv)
	var d := AiDirector.new()
	root.add_child(d)
	d.setup(fv, w, {"world_seed": 1, "visuals": true, "threaded_rigs": false, "ai_wildlife": false, "ai_yard": false, "ai_settlement_animals": false})
	var out := {}
	var rec: Dictionary = design.settlement_recs[0]
	for r0: Dictionary in design.settlement_recs:
		if (r0["buildings"] as Array).size() > (rec["buildings"] as Array).size():
			rec = r0
	var town: Vector2 = rec["pos"]
	var turning := 0
	for part: Array in [["Belorgard", Vector2(0, 7), 6.9], ["settlement", town, 8.0]]:
		var at: Vector2 = part[1]
		v.position = Vector3(at.x, w.ground_y_at(at.x, at.y), at.y)
		sky.hour = part[2]
		for i in int(SECS / DT):
			if i % 4 == 0:
				await process_frame
			sky.hour = fposmod(sky.hour + DT * 24.0 / (sky.day_length_min * 60.0), 24.0)
			d.tick(DT)
		var who: Array = d.residents.agents if part[0] == "Belorgard" else d.settlements.drawn_agents()
		for a: Object in who:
			var p := a.get("pos") as Vector3
			out["%s %s" % [part[0], a.get("key")]] = Vector4(p.x, p.y, p.z, float(a.get("yaw")))
			var an := a.get("anim") as RigAnimator
			if an != null and not is_nan(an.heading):
				turning += 1
	out[&"turning"] = turning
	d.teardown()
	d.free()
	fv.free()
	w.free()
	return out


func _worst(a: Dictionary, b: Dictionary) -> Array:
	var worst := 0.0
	var who := ""
	for k: Variant in a:
		if not (a[k] is Vector4):
			continue
		var off := INF
		if b.has(k):
			var x := a[k] as Vector4
			var y := b[k] as Vector4
			off = maxf(Vector3(x.x - y.x, x.y - y.y, x.z - y.z).length(), absf(angle_difference(x.w, y.w)))
		if off > worst:
			worst = off
			who = String(k)
	return [worst, who]


func _run() -> void:
	await process_frame
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(1)
	var design := RegionDesign.new()
	design.setup(bel, 1, D.make_plan(1, [], 0, {}), true)
	var one := await _live(design, true)
	var without := await _live(design, false)
	var again := await _live(design, true)
	RigAnimator.turns_feet = true
	var same := _worst(one, again)
	var off := _worst(one, without)
	_ok(one.size() == without.size() and one.size() > 20 and int(one[&"turning"]) > 5, "%d people, %d of them given a heading" % [one.size() - 1, one[&"turning"]])
	_ok(float(same[0]) < 1e-4, "the same minute twice: %.5f at most (%s)" % same)
	_ok(float(off[0]) < 1e-4, "with and without the feet that step: %.5f at most (%s)" % off)
	var moved := one.duplicate()
	for k: Variant in moved:
		if moved[k] is Vector4:
			moved[k] = (moved[k] as Vector4) + Vector4(0.01, 0, 0, 0)
			break
	_ok(float(_worst(moved, without)[0]) > 0.005, "planted: one a centimetre off is seen")
	print("TURNS END WHERE: %s" % ("PASS" if _bad == 0 else "%d FAILED" % _bad))
	quit(int(_bad > 0))

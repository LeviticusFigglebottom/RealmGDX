extends SceneTree
## Cloud Y part 4: WildNests, the populations of the valley's nests and hunting grounds. Pure unit checks.
##   NN1  seasons: spring breeds fastest, winter does not breed and thins; never past the land's keep
##   NN2  hunting thins a ground, which recovers on the logistic (RECOVERY_LOGISTIC) within a season or two
##   NN3  hunting never takes a ground below its hidden breeding pairs (FLOOR_PAIRS)
##   NN4  the world: famine lowers the keep, war raises it, both inside K_BAND; N follows the keep
##   NN5  clearing a nest: no pressure on the roads, a new brood settles once after resettle_days, then regrows
##   NN6  pressure: winter roams wider than summer, noon is quieter than dusk, a driven-off nest is quiet
##   NN7  ten years hunted every three weeks: no convergence to empty, no blow-up, it keeps moving; hunted every
##        day it sinks to its hidden pairs and stays there, never to nothing
##   NN8  planted fault: with growth switched off the ground never recovers (NN2's check fails)
##   NN9  planted fault: with no floor pairs a ground is hunted out (NN3's check fails)
##   NN10 the country's dens and grounds (`country`): every one lives by the same rules: it recovers when hunted thin, a
##        ground keeps its hidden pairs, a nest clears, is quiet and resettles once, all inside K_BAND
##        (planted fault: a kind that does not breed is caught)
##   NN11 the country's data: each beast lives in the biomes the planner gives it, each good has a name, every line a
##        player reads is there, and no two kinds share one (planted faults: a stolen line, a lion on the moor)
##
## Run: godot --headless --path game --script res://tests/wild/test_wild_nests.gd

var checks := 0
var fails := 0
const QUIET := {"famine": false, "war": false}


func _initialize() -> void:
	_run()
	print("WILD NESTS: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


## Day index of the first day of a season in year 2 (WeatherClimateSim: 90 days a season, 360 a year).
static func _day(season: int) -> int:
	return 360 + season * 90


func _grow_over(wn: WildNests, id: String, n0: float, from_day: int, days: int) -> float:
	var st := wn.fresh_state(id)
	st["n"] = n0
	st["day"] = from_day
	wn.advance(id, st, from_day + days, QUIET)
	return float(st["n"])


## Hunted down to the floor at the start of spring: is it back to 70% of K within 180 days?
func _recovers(wn: WildNests, id: String) -> Dictionary:
	var st := wn.fresh_state(id)
	st["day"] = _day(0)
	wn.take(id, st, 999)
	var low := float(st["n"])
	var k := wn.k_eff(id, QUIET)
	var days := -1
	for d in range(1, 181):
		wn.advance(id, st, _day(0) + d, QUIET)
		if float(st["n"]) >= 0.7 * k:
			days = d
			break
	return {"ok": days > 0 and low < 0.5 * k, "days": days, "low": low, "k": k}


func _floor_holds(wn: WildNests, id: String) -> bool:
	var st := wn.fresh_state(id)
	for i in 50:
		wn.take(id, st, 3)
	return float(st["n"]) >= 2.0 and float(st["n"]) > 0.0


func _run() -> void:
	var wn := WildNests.new()
	var g := "stag_hollow"
	var k := float(wn.rec(g)["capacity"])
	_gate("NN0", wn.ids.size() >= 4 and not wn.rec(g).is_empty() and not wn.rec("deepwood_wolf_den").is_empty(), "nests and grounds load", str(wn.ids))

	var spring := _grow_over(wn, g, 4.0, _day(0), 30) - 4.0
	var summer := _grow_over(wn, g, 4.0, _day(1), 30) - 4.0
	var winter := _grow_over(wn, g, 4.0, _day(3), 30) - 4.0
	var full := _grow_over(wn, g, k, _day(0), 80)
	_gate("NN1", spring > summer and summer > 0.0 and winter < 0.0 and full <= k + 0.0001,
		"spring breeds fastest, winter thins, never past the keep", "spring %+.2f summer %+.2f winter %+.2f full %.2f/%.0f" % [spring, summer, winter, full, k])

	var rec := _recovers(wn, g)
	_gate("NN2", bool(rec.ok), "a hunted ground recovers on the logistic", "from %.1f to 70%% of %.1f in %d days (%s)" % [float(rec.low), float(rec.k), int(rec.days), WildNests.RECOVERY_LOGISTIC])

	_gate("NN3", _floor_holds(wn, g) and _floor_holds(wn, "east_warren"), "hunting never takes a ground below its hidden pairs")

	var kf := wn.k_eff(g, {"famine": true})
	var kw := wn.k_eff(g, {"war": true})
	var band: Array = wn.model["k_band"]
	var stf := wn.fresh_state(g)
	stf["day"] = _day(0)
	wn.advance(g, stf, _day(0) + 720, {"famine": true})
	_gate("NN4", kf < k and kw > k and kf >= k * float(band[0]) and kw <= k * float(band[1]) and float(stf["n"]) <= kf + 0.001 and float(stf["n"]) > kf * 0.6,
		"famine lowers the keep, war raises it, inside the band; N follows", "K %.1f famine %.1f war %.1f N %.2f" % [k, kf, kw, float(stf["n"])])

	var den := "deepwood_wolf_den"
	var sd := wn.fresh_state(den)
	sd["day"] = _day(0)
	wn.clear(den, sd, _day(0))
	var p0 := wn.pressure(den, sd, _day(0), 18.0)
	var rs := int(wn.rec(den)["resettle_days"])
	var evs := wn.advance(den, sd, _day(0) + rs - 1, QUIET)
	var before := float(sd["n"])
	evs.append_array(wn.advance(den, sd, _day(0) + rs + 1, QUIET))
	var settled := float(sd["n"])
	wn.advance(den, sd, _day(0) + rs + 60, QUIET)
	var n_resettled := 0
	for e: Dictionary in evs:
		if String(e.get("kind", "")) == "resettled":
			n_resettled += 1
	_gate("NN5", p0 == 0.0 and before == 0.0 and settled >= float(wn.rec(den)["founders"]) and n_resettled == 1 and float(sd["n"]) > settled,
		"a cleared nest is quiet, a new brood settles once, then grows", "p0 %.2f before %.1f settled %.2f later %.2f resettled %d" % [p0, before, settled, float(sd["n"]), n_resettled])

	var sp := wn.fresh_state(den)
	var pw := wn.pressure(den, sp, _day(3) + 5, 18.0)
	var ps := wn.pressure(den, sp, _day(1) + 5, 18.0)
	var pn := wn.pressure(den, sp, _day(1) + 5, 12.0)
	wn.pause(sp, _day(1) + 15)
	var pp := wn.pressure(den, sp, _day(1) + 5, 18.0)
	_gate("NN6", pw > ps and pn < ps and pp == 0.0, "winter roams wider, noon is quiet, a driven-off nest is quiet",
		"winter %.2f summer %.2f noon %.2f paused %.2f" % [pw, ps, pn, pp])

	var soak := _soak(wn, g, 21)
	var hard := _soak(wn, g, 1)
	_gate("NN7", float(soak.lo) >= 2.0 and float(soak.hi) <= k + 0.001 and float(soak.mean) > 0.4 * k and float(soak.mean) < k and float(soak.hi) - float(soak.lo) > 0.5 \
		and float(hard.lo) > 1.0 and float(hard.mean) < 0.5 * k,
		"ten years hunted: neither empty nor flooded nor frozen", "every 3 weeks %s; every day %s; K %.0f" % [str(soak), str(hard), k])

	var dead := WildNests.load_data().duplicate(true)
	(dead["model"] as Dictionary)["season_growth"] = {"spring": 0.0, "summer": 0.0, "autumn": 0.0, "winter": 0.0}
	_gate("NN8", not bool(_recovers(WildNests.new(dead), g).ok), "planted fault: no growth, no recovery (NN2 catches it)")

	var nofloor := WildNests.load_data().duplicate(true)
	(nofloor["model"] as Dictionary)["floor_pairs"] = 0
	_gate("NN9", not _floor_holds(WildNests.new(nofloor), g), "planted fault: no hidden pairs, the ground is hunted out (NN3 catches it)")
	_country()


func _soak(wn: WildNests, g: String, every: int) -> Dictionary:
	var soak := wn.fresh_state(g)
	soak["day"] = 0
	var lo := INF
	var hi := -INF
	var sum := 0.0
	var nsum := 0
	for d in range(1, 3601):
		wn.advance(g, soak, d, QUIET)
		if d % every == 0:
			wn.take(g, soak, 1)
		if d > 360:
			lo = minf(lo, float(soak["n"]))
			hi = maxf(hi, float(soak["n"]))
			sum += float(soak["n"])
			nsum += 1
	return {"lo": snappedf(lo, 0.01), "hi": snappedf(hi, 0.01), "mean": snappedf(sum / float(nsum), 0.01)}


# ------------------------------------------------------------------ the wide country's own (WildCountryNests)

static func _country_rows(d: Dictionary) -> Array:
	var rows: Array = []
	for list: String in ["nests", "grounds"]:
		for r: Dictionary in (d["country"] as Dictionary)[list]:
			rows.append(WildCountryNests._row({"id": String(r["id"]), "kind": "nest" if list == "nests" else "ground", "rec": r}, Vector3.ZERO, "", "road", 30.0))
	return rows


## The kinds that do not live as the basin's do.
func _life_faults(d: Dictionary) -> Array[String]:
	var wn := WildNests.new(d)
	wn.set_country(_country_rows(d))
	var out: Array[String] = []
	for id: String in wn.ids:
		if not wn.is_country(id):
			continue
		var r := wn.rec(id)
		var st := wn.fresh_state(id)
		st["day"] = _day(0)
		if float(st["n"]) <= 0.0 or float(st["n"]) > float(r["capacity"]):
			out.append(id + " starts outside its keep")
		if String(r["kind"]) == "ground":
			if not _floor_holds(wn, id):
				out.append(id + " can be hunted out")
			wn.take(id, st, 999)
			var low := float(st["n"])
			wn.advance(id, st, _day(0) + 270, QUIET)
			if float(st["n"]) < low + 0.25 * (float(r["capacity"]) - low):
				out.append(id + " does not come back")
		else:
			wn.clear(id, st, _day(0))
			if wn.pressure(id, st, _day(0), 18.0) != 0.0:
				out.append(id + " raids though cleared")
			var again := 0
			for e: Dictionary in wn.advance(id, st, _day(0) + 260, QUIET):
				again += 1 if String(e["kind"]) == "resettled" else 0
			if again != 1 or float(st["n"]) <= float(r["founders"]):
				out.append("%s resettled %d times, then %.1f" % [id, again, float(st["n"])])
		wn.advance(id, st, _day(0) + 3600, {"war": true})
		if float(st["n"]) > wn.k_eff(id, {"war": true}) + 0.001:
			out.append(id + " outgrows its keep")
	return out


## What is wrong with the country's data ([] = nothing).
static func _data_faults(d: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var species: Dictionary = WildPlaces.load_json("monsters/species.json")["species"]
	var names: Dictionary = WildPlaces.load_json(WildPlaces.DATA_REL)["items"]
	var props: Dictionary = WildPlaces.load_json("ai/voxel_props.json")["assemblies"]
	var said := {}
	for list: String in ["nests", "grounds"]:
		var kind := "nest" if list == "nests" else "ground"
		for r: Dictionary in (d["country"] as Dictionary)[list]:
			var id := String(r["id"])
			var at := WildCountryNests.biomes_of(r, kind)
			if at.is_empty():
				out.append(id + " lives nowhere")
			for b: Variant in r.get("biomes", []):
				if not at.has(String(b)):
					out.append("%s does not live in %s" % [id, b])
			if kind == "nest" and not species.has(String(r["species"])):
				out.append("%s: no species %s" % [id, r["species"]])
			if not props.has(String(r["prop"])):
				out.append("%s: no model %s" % [id, r["prop"]])
			var goods: Array = (r["yield"] as Array).duplicate() if kind == "ground" else (r["loot"] as Array) + (r["find"]["goods"] as Array) + (r["left"]["goods"] as Array)
			for g: Dictionary in goods:
				if not names.has(String(g["id"])):
					out.append("%s: %s has no name" % [id, g["id"]])
			var w: Dictionary = r["words"]
			var lines := {"name": w.get("name", ""), "prompt": w.get("prompt", ""), "sign": w.get("sign", "")}
			var want: Array = ["stalk_ok", "stalk_miss"] if kind == "ground" else ["scout", "fight_card", "fight_clear", "drive_ok"]
			for k: String in want:
				lines[k] = (w["say"] as Dictionary).get(k, "")
			if kind == "nest":
				lines["find"] = r["find"]["text"]
				lines["left"] = r["left"]["text"]
				if not (String(lines["fight_card"]).contains("{killed} {beasts_or_beast}") and String(lines["drive_ok"]).contains("{days}")):
					out.append(id + ": the fight or the drive does not say what came of it")
			elif not String(lines["stalk_ok"]).contains("{yield}"):
				out.append(id + ": the stalk does not say what was taken")
			for k: Variant in lines.keys():
				var t := String(lines[k])
				if t == "":
					out.append("%s has no %s" % [id, k])
				elif said.has(t):
					out.append("%s and %s say the same: %s" % [id, said[t], t.left(40)])
				said[t] = id
	return out


func _country() -> void:
	var d := WildNests.load_data()
	var bad := _life_faults(d)
	var barren := d.duplicate(true)
	barren["country"]["grounds"][0]["growth_r"] = 0.0
	barren["country"]["nests"][0]["growth_r"] = 0.0
	var caught := _life_faults(barren)
	_gate("NN10", bad.is_empty() and caught.size() == 2, "the country's dens and grounds live by the same rules (planted fault: two that do not breed are caught)",
		"%d kinds, faults %s, planted %s" % [_country_rows(d).size(), str(bad.slice(0, 4)), str(caught)])
	var bad2 := _data_faults(d)
	var wrong := d.duplicate(true)
	wrong["country"]["nests"][1]["words"]["sign"] = wrong["country"]["nests"][0]["words"]["sign"]
	wrong["country"]["nests"][2]["species"] = "lion"
	wrong["country"]["nests"][2]["biomes"] = ["highland_moor"]
	var caught2 := _data_faults(wrong)
	_gate("NN11", bad2.is_empty() and caught2.size() == 3, "the country's data: beasts where they live, goods with names, no two kinds alike (planted faults caught)",
		"faults %s, planted %s" % [str(bad2.slice(0, 4)), str(caught2)])

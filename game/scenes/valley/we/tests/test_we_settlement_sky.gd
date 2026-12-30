extends SceneTree
## Cloud WE: the people of the other settlements answer the same sky as Belorgard's (SettlementCrowd.sky, told by
## WeWeatherLife), in two settlements of two seeds:
##   SS1  fair weather changes nothing: everybody is where the schedule has them
##   SS2  hard weather at noon: within two hours whoever has a roof and no post is under it
##   SS3  plain rain sends in only those with no work and the children
##   SS4  it passes: at the next hour everybody is where they would have been
##   SS5  a storm that was there before the place woke: nobody walks for it, they are in already
##   SS6  the drawn ones walk in: no step longer than a hurried walk through the whole turn
##   SS7  the turn wears off: a day later the same minute shows no second walk
##   SS11 a plague on it: the sick and the idle keep in, the sick walk slowly; over, all is as it was
##   SS10 asked, one of them says what the weather will do, in the same words as in Belorgard
##   SS8  WeWeatherLife tells them: a storm of the live sim reaches the crowd
## WE_SKY_PLANT=deaf  PLANTED: nobody knows a roof; SS2, SS3, SS5 and SS11 must fail
## Run: godot --headless --path game --script res://scenes/valley/we/tests/test_we_settlement_sky.gd

const D := preload("res://world/region/region_design.gd")
const SEEDS: Array[int] = [1, 4]

var checks := 0
var fails := 0
var deaf := OS.get_environment("WE_SKY_PLANT") == "deaf"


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


class FakeSession extends RefCounted:
	var chronicle: Object = null
	var weather_sim: WeatherClimateSim = null


class FakeValley extends Node:
	var session: Object = null
	var ai_director: AiDirector = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, c: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += 0 if c else 1
	print("%s %s %s  [%s]" % ["PASS" if c else "FAIL", id, what, str(detail)])


func _director(w: FakeWorld, minute: float, valley: Node) -> AiDirector:
	var d := AiDirector.new()
	root.add_child(d)
	d.setup(valley, w, {"world_seed": 1, "visuals": true, "threaded_rigs": false, "fixed_minute": minute,
		"ai_residents": false, "ai_traffic": false, "ai_wildlife": false, "ai_yard": false, "ai_settlement_animals": false})
	return d


func _out(rows: Array) -> Array:
	return rows.filter(func(r: Dictionary) -> bool: return r["phase"] != "indoors").map(func(r: Dictionary) -> String: return r["key"])


func _where(rows: Array) -> Dictionary:
	var out := {}
	for r: Dictionary in rows:
		out[r["key"]] = [r["phase"], r["entry"], r["pos"]]
	return out


func _run() -> void:
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(1)
	for s: int in SEEDS:
		var design := RegionDesign.new()
		design.setup(bel, s, D.make_plan(s, [], 0, {}), true)
		var rec: Dictionary = design.settlement_recs[0]
		var c: Vector2 = rec["pos"]
		var reg := FakeRegion.new()
		reg.design = design
		var w := FakeWorld.new()
		w.region = reg
		root.add_child(w)
		var eye := Viewer.new()
		w.add_child(eye)
		w.players = [eye]
		eye.position = Vector3(c.x + 3.0, design.sample_height(c.x + 3.0, c.y), c.y + 3.0)
		var vale := FakeValley.new()
		var ses := FakeSession.new()
		ses.weather_sim = WeatherClimateSim.new()
		ses.weather_sim.weather_state = "clear"
		vale.session = ses
		root.add_child(vale)
		var d := _director(w, 11.0 * 60.0, vale)
		for _i in 40:
			d.tick(0.05)
		var sc := d.settlements
		var tw: SettlementCrowd.Town = sc.live_towns()[0]
		if VillageDay.has_day(tw.rec):        # the day a small place is given in the game (TownCity): without one its people keep the bare schedule, at home till ten
			sc.day_of_town(tw.idx, {"absent": {}, "season": 1, "feast": false, "sorrow": false, "crises": [], "rest": false, "market": false}, VillageDay.context(tw.rec, tw.cast, sc.seed_val))
			for _i2 in 60:
				d.tick(0.05)
		if deaf:
			for a: SettlementCrowd.Agent in tw.agents:
				a.under_roof = -1
		var late := _where(sc.roster_at(17.0 * 60.0 + 59.0))
		var astray := 0
		for a: SettlementCrowd.Agent in tw.agents:
			astray += int(a.hours != a.by_hour)
		_ok("SS1", astray == 0 and _out(sc.roster_at(11.0 * 60.0)).size() > 3, "seed %d: fair: everybody by their own day" % s,
			"%d people, %d out at 11:00" % [tw.agents.size(), _out(sc.roster_at(11.0 * 60.0)).size()])

		var talk := SettlementTalk.new()
		talk.crowd_override = sc
		talk.host = vale
		vale.ai_director = d
		root.add_child(talk)
		talk.mount(0, null, null, String(rec.get("culture", "hearthfolk")))
		var resp := talk.talk_to_key((sc.drawn_agents()[0] as SettlementCrowd.Agent).key)
		var row: Array = (resp.get("menu", []) as Array).filter(func(m: Dictionary) -> bool: return m["id"] == WeWeatherLife.ASK_ID)
		var ans := talk.choose(WeWeatherLife.ASK_ID)
		var line := String(((ans.get("lines", [{}]) as Array)[0] as Dictionary).get("text", ""))
		_ok("SS10", row.size() == 1 and line.length() > 10 and not line.contains("{") and not (ans.get("menu", []) as Array).is_empty(),
			"seed %d: asked, they say what the weather will do" % s, line)
		talk.close()
		root.remove_child(talk)
		talk.free()

		# plain rain
		sc.sky(&"wet", 11.0 * 60.0)
		var wet_out := _out(sc.roster_at(12.0 * 60.0 + 59.0))
		var idle_out := wet_out.filter(func(k: String) -> bool: return sc.agent(k).idle)
		_ok("SS3", idle_out.is_empty() and not wet_out.is_empty(), "seed %d: rain: the idle and the children are in, whoever works is out" % s,
			"%d out, %d of them idle" % [wet_out.size(), idle_out.size()])
		sc.sky(&"", 11.0 * 60.0)

		# the Chronicle's plague on it (ValleySickness.take_in): three of those who are out lie sick
		var ill := {}
		var about := _out(sc.roster_at(10.0 * 60.0 + 30.0))
		var hale := about.filter(func(k: String) -> bool: return not sc.agent(k).idle).size()      # who has work and could go on with it
		for i in range(0, about.size(), 2):
			var works: bool = not sc.agent(about[i]).idle
			if ill.size() < 3 and not sc.agent(about[i]).on_duty and not (works and hale <= 1):      # in a hamlet of 19 one of them stays hale
				ill[about[i]] = 2000
				hale -= int(works)
		sc.ail(tw.idx, true, ill)
		var morning := _out(sc.roster_at(10.0 * 60.0 + 30.0))
		var noon := sc.roster_at(12.0 * 60.0 + 59.0)
		var kept := morning.filter(func(k: String) -> bool: return ill.has(k) or (sc.agent(k).idle and not sc.agent(k).on_duty))
		_ok("SS11", not ill.is_empty() and morning.size() < about.size() and kept.is_empty() and not morning.is_empty() and not _out(noon).is_empty(), "seed %d: a plague: the sick, the idle and the children keep in, the rest go on" % s,
			"%d out of %d, %d sick, %d out who should not be; %d at noon" % [morning.size(), about.size(), ill.size(), kept.size(), _out(noon).size()])
		_ok("SS11", sc._pace(sc.agent(ill.keys()[0])) < 0.8 * float(SettlementCrowd.WALK_SPEED.get(sc.agent(ill.keys()[0]).age, 1.44)), "seed %d: and the sick walk like it" % s)
		sc.ail(tw.idx, false, {})
		_ok("SS11", _where(sc.roster_at(17.0 * 60.0 + 59.0)) == late, "seed %d: it is over: everybody by their own day" % s)

		# a storm at 11
		sc.sky(&"hard", 11.0 * 60.0)
		var at_once := _out(sc.roster_at(11.0 * 60.0))
		var hard_out := _out(sc.roster_at(12.0 * 60.0 + 59.0))
		var free := hard_out.filter(func(k: String) -> bool: return not sc.agent(k).on_duty)
		_ok("SS2", at_once.size() > 3 and free.is_empty(), "seed %d: a storm: they leave one by one, and within two hours all are under a roof" % s,
			"%d out as it breaks, %d at 12:59" % [at_once.size(), free.size()])

		# and over
		sc.sky(&"", 16.0 * 60.0)
		_ok("SS4", _where(sc.roster_at(17.0 * 60.0 + 59.0)) == late, "seed %d: it has passed: everybody where they would have been" % s)

		# drawn, walked through frame by frame: a storm breaks among them, the clock at the game's pace
		sc.roster_at(11.0 * 60.0)
		d.clock.set_free_running(11.0 * 60.0)
		for _i in 40:
			d.tick(1.0 / 30.0)
		var was := {}
		var worst := 0.0
		var walkers := 0
		ses.weather_sim.weather_state = "storm"
		for i in 30 * 60:
			d.tick(1.0 / 30.0)
			for a: SettlementCrowd.Agent in sc.drawn_agents():
				if was.has(a.key) and int((was[a.key] as Array)[1]) == i - 1:
					var step := a.pos2.distance_to((was[a.key] as Array)[0])
					worst = maxf(worst, step * 30.0)
				was[a.key] = [a.pos2, i]
				walkers = maxi(walkers, int(sc.counts["walking"]))
		_ok("SS8", sc.sky_asks == &"hard", "seed %d: the storm of the live sky reached them" % s, sc.sky_asks)
		_ok("SS6", worst > 0.5 and worst < 3.2, "seed %d: the drawn walk in, nobody is set down elsewhere" % s,
			"fastest %.2f m/s, at most %d walking at once, %d still out" % [worst, walkers, sc.drawn_agents().size()])

		# a day later the turn is long over
		for h in 30:
			d.clock.set_minute(fposmod(12.0 * 60.0 + h * 60.0, 1440.0))
			d.tick(0.05)
		_ok("SS7", sc.sky_since < 0.0 and _out(sc.roster_at(11.0 * 60.0 + 10.0)).filter(func(k: String) -> bool: return not sc.agent(k).on_duty).is_empty(),
			"seed %d: a day later nobody walks in a second time" % s, sc.sky_since)
		d.teardown()
		root.remove_child(d)
		d.free()

		# woken in the storm
		var d2 := _director(w, 11.0 * 60.0, vale)
		if deaf:
			d2.settlements.sky(&"", 0.0, true)
		for _i in 40:
			d2.tick(0.05)
		_ok("SS5", _out(d2.settlements.roster_at(11.0 * 60.0)).filter(func(k: String) -> bool: return not d2.settlements.agent(k).on_duty).is_empty() \
			and d2.settlements.sky_since < 0.0, "seed %d: come upon in a storm: they are in already" % s, d2.settlements.sky_asks)
		d2.teardown()
		root.remove_child(d2)
		d2.free()
		for n: Node in [w, vale]:
			root.remove_child(n)
			n.free()
	for _i in 4:
		await process_frame
	var orph := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_ok("SS9", orph == 0, "no orphan nodes", orph)
	print("test_we_settlement_sky: %d/%d" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)

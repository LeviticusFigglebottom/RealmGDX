extends SceneTree
## WS6 gates in the valley's MatterSim context (a Belorgard cottage from the valley site plan, ValleySpellCaster):
##   1. "Soak then shock works with no special-case code" (GAME_PLAN M2 gate). Two residents stand 0.7 m apart in the
##      cottage yard. DRY: Storm (player slot 1) strikes A; B is untouched. WET: Tide (player slot 0) soaks both first;
##      the same Storm strike now reaches B; B's harm is Storm's with Tide as instrument. Nothing in the valley
##      caster or the site names the combo (grep at the end).
##   2. "Burning a door opens a route" (M2 gate). Flame (player slot 0) at the cottage's front door: the leaf (lit low:
##      fire climbs) burns,
##      MatterWatch reports the route open, attributed to the caster's cast, and a Vandalism deed carries the cause
##      {player_slot, actor, act, blame_slot}.
##   3. Cast cost: the 30 Hz matter step (MagicSystem + MatterSim + bodies + watch + fire response) is timed for the
##      3 s after the Flame cast (windup, flight, impact, first flames); the median must fit one 30 Hz frame
##      (33.3 ms). The cost once the house is alight (the last 3 s of the run) is reported, not gated: it is the
##      M0_PERF "heavy fire" case, and the frame it costs is owed on the PC (README "Frames owed").
##   4. Budgets: a cast above magic.cell_cap is refused with a reason; the site steps only within
##      perf.matter_radius_m of the players (focus radius 24 m).
## Run: godot --headless --path game --script res://scenes/valley/tests/test_valley_spell_matter.gd  (exit = failures)

const Rig := preload("res://scenes/valley/tests/valley_magic_rig.gd")
const A := 101
const B := 102
const TIDE_ACTOR := 201
const STORM_ACTOR := 202
const P_ACTOR := 1
const BOLD := 11
const TIMID := 12
const CAST_WINDOW := 90             # steps (3 s): windup, flight, impact and the first flames

var checks := 0
var fails := 0


func _initialize() -> void:
	var reg := MatterRegistry.new().load_all()
	var data := MagicData.new().load_all()
	var dry := _soak_shock(reg, data, false)
	var wet := _soak_shock(reg, data, true)
	_ok(dry.a_shock > 0.5, "DRY: Storm's bolt hurts the struck resident (%.1f hp shock)" % dry.a_shock)
	_ok(dry.b_shock == 0.0, "DRY: the resident 0.7 m away takes no shock (%.2f)" % dry.b_shock)
	_ok(wet.a_soak > 0.3 and wet.b_soak > 0.3, "WET: Tide soaked both (A %.2f, B %.2f)" % [wet.a_soak, wet.b_soak])
	_ok(wet.b_shock > 2.0, "WET: the same strike now reaches B through the wet yard and A's soaked body (%.1f hp)" % wet.b_shock)
	_ok(wet.a_shock > dry.a_shock, "WET: soaked A conducts better and is hurt more (%.1f > %.1f)" % [wet.a_shock, dry.a_shock])
	_ok(wet.b_agent == STORM_ACTOR and wet.b_instruments.has(TIDE_ACTOR),
		"WET: B's harm is Storm's (agent %d) with Tide as instrument %s" % [wet.b_agent, wet.b_instruments])
	_ok(wet.wound_b.size() == 1 and int(wet.wound_b[0].player_slot) == 1 and (wet.wound_b[0].instruments as Array).has(TIDE_ACTOR),
		"WET: Deed Wound(B) recorded for player slot 1 with Tide as instrument %s" % [wet.wound_b.map(func(d: Dictionary) -> String: return "%s slot %d ins %s" % [d.kind_name, d.player_slot, d.instruments])])
	var offenders := _grep_special_cases()
	_ok(offenders.is_empty(), "no special-case code in the valley caster or site (no combo names or spell ids in logic) %s" % [offenders])
	_door_burn(reg, data)
	_budgets(reg, data)
	print("SUMMARY %s %d/%d" % ["PASS" if fails == 0 else "FAIL", checks - fails, checks])
	quit(fails)


func _soak_shock(reg: MatterRegistry, data: MagicData, soak_first: bool) -> Dictionary:
	var r: RefCounted = Rig.new()
	r.setup({}, reg, data)
	var site: ValleyMatterSite = r.site
	r.caster.add_resident(A, r.yard(-0.35, 2.5), {bold = 50})
	r.caster.add_resident(B, r.yard(0.35, 2.5), {bold = 50})
	r.player(0, TIDE_ACTOR, r.yard(-1.0, 5.5))
	r.player(1, STORM_ACTOR, r.yard(3.0, 5.5))
	r.caster.select_spell(0, 1)       # Tide
	r.caster.select_spell(1, 2)       # Storm
	r.run(10)
	var chest_a: Vector3 = r.yard(-0.35, 2.5, 1.0)
	var chest_b: Vector3 = r.yard(0.35, 2.5, 1.0)
	if soak_first:
		var c1: Dictionary = r.cast_at(0, chest_a)
		r.run(45)
		var c2: Dictionary = r.cast_at(0, chest_b)
		r.run(75)
		print("tide casts %s %s" % [c1, c2])
	var a_soak: float = site.actors.body(A).soak
	var b_soak: float = site.actors.body(B).soak
	var c3: Dictionary = r.cast_at(1, chest_a)
	r.run(40)
	var ba: Dictionary = site.actors.body(A)
	var bb: Dictionary = site.actors.body(B)
	var at: Dictionary = site.actors.attribution_for(B)
	print("%s: storm cast %s | A %s soak %.2f | B %s soak %.2f | deeds %s" % ["WET" if soak_first else "DRY", c3, ba.by_kind, a_soak,
		bb.by_kind, b_soak, r.caster.deed_log.map(func(d: Dictionary) -> String: return "%s(agent %d slot %d)" % [d.kind_name, d.agent, d.player_slot])])
	var out := {a_shock = float(ba.by_kind.get(&"shock", 0.0)), b_shock = float(bb.by_kind.get(&"shock", 0.0)),
		a_soak = a_soak, b_soak = b_soak, b_agent = int(at.get("agent", 0)), b_instruments = at.get("instruments", []),
		wound_b = r.caster.deed_log.filter(func(d: Dictionary) -> bool: return int(d.kind) == MatterDeeds.Kind.WOUND and (d.targets as Array).has(B))}
	r.free_all()
	return out


func _door_burn(reg: MatterRegistry, data: MagicData) -> void:
	var r: RefCounted = Rig.new()
	r.setup({}, reg, data)
	var site: ValleyMatterSite = r.site
	_ok(not site.door.is_empty(), "the valley cottage has a front door leaf (cells %s..%s), site built in %d ms" % [site.door.get("from"), site.door.get("to"), site.build_ms])
	r.player(0, P_ACTOR, r.yard(1.5, 4.0))
	r.caster.add_resident(BOLD, r.yard(-3.0, 5.0), {bold = 80})
	r.caster.add_resident(TIMID, r.yard(3.0, 2.5), {bold = 20})
	var opened := []
	r.caster.route_opened.connect(func(sid: String, n: StringName, o: Dictionary) -> void: opened.append([sid, n, o.duplicate(), site.region.tick]))
	_ok(not site.watch.is_open(site.opening_name), "before: the front door is shut")
	r.caster.select_spell(0, 0)       # Flame
	var c: Dictionary = r.cast_at(0, r.door_low_world())
	_ok(bool(c.ok) and bool(c.matter) and String(c.spell) == "ember_dart" and String(c.site) == Rig.SITE.id,
		"Flame casts ember_dart as a bus command onto the cottage's matter site %s" % [c])
	var cast_step: int = r.caster.steps
	var t_open := -1
	var cast_window := {}
	for k in 1800:
		r.run(1)
		if k == CAST_WINDOW - 1:
			cast_window = r.caster.perf_report(CAST_WINDOW, "step")
		if t_open < 0 and not opened.is_empty():
			t_open = site.region.tick
		if t_open >= 0 and k >= CAST_WINDOW and site.region.tick - t_open >= 30:
			break
	var fire_window: Dictionary = r.caster.perf_report(CAST_WINDOW, "step")
	var fire_sim: Dictionary = r.caster.perf_report(CAST_WINDOW, "sim")
	var magic: MagicSystem = r.caster.magic_of[site.site_id]
	print("cast log %s" % [magic.log])
	print("deeds %s" % [r.caster.deed_log.map(func(d: Dictionary) -> String: return "%s(agent %d slot %d cause %s)" % [d.kind_name, d.agent, d.player_slot, d.cause])])
	print("CAST_COST cast window (first %d steps = %.1f s after the cast): step_ms median=%.2f p95=%.2f max=%.2f" % [CAST_WINDOW, CAST_WINDOW / 30.0, cast_window.median, cast_window.p95, cast_window.max])
	print("CAST_COST fire window (last %d steps, %.1f s after the cast, %.0f burning cells): step_ms median=%.2f p95=%.2f max=%.2f | sim_ms median=%.2f p95=%.2f | throws %d" % [
		CAST_WINDOW, (r.caster.steps - cast_step) / 30.0, site.burning_estimate(), fire_window.median, fire_window.p95, fire_window.max, fire_sim.median, fire_sim.p95, site.fire.throws])
	_ok(not opened.is_empty(), "the door burned through: route_opened (tick %d, %.1f s after the cast)" % [t_open, t_open / 30.0])
	if not opened.is_empty():
		var o: Dictionary = opened[0][2]
		_ok(int(o.agent) == P_ACTOR and String(o.act) == "spell.ember_dart", "the opened route is the caster's (agent %d, %s)" % [o.agent, o.act])
	_ok(site.watch.is_open(site.opening_name), "the doorway is passable now (MatterWatch.is_open)")
	var vand: Array = r.caster.deed_log.filter(func(d: Dictionary) -> bool: return int(d.kind) == MatterDeeds.Kind.VANDALISM)
	_ok(not vand.is_empty() and int(vand[0].player_slot) == 0 and int(vand[0].cause.blame_slot) > 0 and String(vand[0].cause.act) == "spell.ember_dart",
		"Deed Vandalism (the door) carries the cause {player_slot 0, blame slot, spell.ember_dart} %s" % [vand.map(func(d: Dictionary) -> Dictionary: return d.cause)])
	_ok(int(cast_window.get("n", 0)) == CAST_WINDOW and float(cast_window.median) < 33.3,
		"cast cost: the median matter step over the %d steps after the cast fits a 30 Hz frame (%.2f ms; p95 %.2f, max %.2f)" % [CAST_WINDOW, cast_window.get("median", -1.0), cast_window.get("p95", -1.0), cast_window.get("max", -1.0)])
	r.free_all()


func _budgets(reg: MatterRegistry, data: MagicData) -> void:
	var r: RefCounted = Rig.new()
	r.setup({"magic.cell_cap": 50}, reg, data)
	r.player(0, P_ACTOR, r.yard(1.5, 4.0))
	var refused := []
	r.caster.cast_refused.connect(func(ps: int, sp: String, why: String) -> void: refused.append([ps, sp, why]))
	r.cast_at(0, r.door_world())
	r.run(5)
	_ok(refused.size() == 1 and int(refused[0][0]) == 0 and String(refused[0][2]).begins_with("too many cells"),
		"a cast above magic.cell_cap (50) is refused with a reason for its player slot %s" % [refused])
	var magic: MagicSystem = r.caster.magic_of[r.site.site_id]
	_ok(magic.log.is_empty(), "the refused cast touched no cells")
	_ok(is_equal_approx(r.site.region.focus_radius_m, 24.0), "the site's MatterSim focus radius is perf.matter_radius_m (%.1f m)" % r.site.region.focus_radius_m)
	# a site with no player within SLEEP_M does not step
	r.caster.players[0].getter = func() -> Vector3: return r.site.xf.origin + Vector3(200, 0, 0)
	var t0: int = r.site.region.tick
	r.run(10)
	_ok(r.site.region.tick == t0, "a site with no player within %.0f m sleeps (tick %d -> %d)" % [ValleySpellCaster.SLEEP_M, t0, r.site.region.tick])
	r.free_all()
	_prewarm(reg, data)


## Live path: the valley site plan's cottage is built on a worker thread when a player comes near (prewarm), then
## attached on the main thread; a cast at it afterwards lands on that site.
func _prewarm(reg: MatterRegistry, data: MagicData) -> void:
	var c := ValleySpellCaster.new().setup({registry = reg, data = data})
	c.plan_sites = [Rig.SITE]
	var xf: Transform3D = c.site_xf(Rig.SITE)
	var stand := xf.origin + Vector3(0, 0, 20)
	c.register_player(0, P_ACTOR, 0, func() -> Vector3: return stand)
	var sid := c.prewarm_near(stand)
	_ok(sid == Rig.SITE.id and c.sites.is_empty(), "a player 20 m from %s starts its site on a worker thread (%s)" % [Rig.SITE.id, sid])
	var tc := Time.get_ticks_msec()
	var early := c.cast(0, stand + Vector3(0, 1.4, 0), xf.origin + Vector3(0, 1.0, 0))
	_ok(not bool(early.matter) and String(early.why) == "still waking" and Time.get_ticks_msec() - tc < 500,
		"a cast at it while it is still building never waits for it (no matter effect, %d ms) %s" % [Time.get_ticks_msec() - tc, early])
	var t0 := Time.get_ticks_msec()
	while c.sites.is_empty() and Time.get_ticks_msec() - t0 < 120000:
		c.tick(1.0 / 30.0)
		OS.delay_msec(20)
	_ok(c.sites.size() == 1 and not c.sites[0].door.is_empty(), "the prewarmed site is attached on the main thread (%d ms, door %s)" % [Time.get_ticks_msec() - t0, c.sites[0].door if not c.sites.is_empty() else {}])
	if not c.sites.is_empty():
		var res := c.cast(0, stand + Vector3(0, 1.4, 0), c.sites[0].to_world(c.sites[0].door_centre()))
		_ok(bool(res.matter) and String(res.site) == Rig.SITE.id, "a cast at that cottage lands on the prewarmed site %s" % [res])
	c.free()


func _grep_special_cases() -> Array:
	var out := []
	for path in ["res://scenes/valley/valley_spell_caster.gd", "res://scenes/valley/valley_matter_site.gd"]:
		var code: String = Rig.code_of(path)
		for tok in ["soak", "shock", "conduct", "lightning", "water_jet", "ember_dart", "discharge", "\"spell."]:
			if code.find(tok) >= 0:
				out.append("%s: %s" % [path.get_file(), tok])
	return out


func _ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
	print(("ok   " if c else "FAIL ") + what)

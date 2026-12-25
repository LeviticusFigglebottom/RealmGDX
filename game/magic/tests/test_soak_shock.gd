extends SceneTree
## M2 gate "soak then shock works with no special-case code" (GAME_PLAN §6 M2).
## Two villagers stand 0.7 m apart (shoulders 0.1 m apart, not touching) in the cottage yard. A Storm caster casts `lightning` at villager A.
##   DRY: A is hurt; B (not touching, dry ground between) is not.
##   WET: a Tide caster first casts `water_jet` at both. The same lightning now reaches B through the wet
##        ground and A's soaked body: B is shocked, the Wound is the Storm caster's, the Tide caster is the
##        instrument (MAGIC.md §7: combos credit the setup).
## Nothing in game/magic or game/matter names this combo; the grep at the end proves it.
## Run: godot --headless --path game --script res://magic/tests/test_soak_shock.gd   (exit code = failures)

const H := preload("res://magic/tests/harness.gd")
const A := 101
const B := 102
const TIDE := 201
const STORM := 202


func _initialize() -> void:
	var reg := MatterRegistry.new().load_all()
	var data := MagicData.new().load_all()
	var dry := _scenario(reg, data, false)
	var wet := _scenario(reg, data, true)
	var h: RefCounted = H.new()
	h.ok(dry.a_shock > 0.5, "DRY: the struck villager is hurt by the bolt (%.1f hp shock+heat %.1f)" % [dry.a_shock, dry.a_total])
	h.ok(dry.b_shock == 0.0, "DRY: the villager 0.7 m away (not touching) takes no shock (%.2f)" % dry.b_shock)
	h.ok(wet.a_soak > 0.3 and wet.b_soak > 0.3, "WET: water_jet soaked both (A %.2f, B %.2f)" % [wet.a_soak, wet.b_soak])
	h.ok(wet.ground_wet, "WET: the yard ground under them holds water (puddle or soak)")
	h.ok(wet.b_shock > 2.0, "WET: the same lightning now reaches B through the wet ground and A's soaked body (%.1f hp)" % wet.b_shock)
	h.ok(wet.a_shock > dry.a_shock, "WET: soaked A conducts better and is hurt more (%.1f > %.1f)" % [wet.a_shock, dry.a_shock])
	h.ok(wet.b_agent == STORM, "WET: B's harm is attributed to the Storm caster (agent %d)" % wet.b_agent)
	h.ok(wet.b_instruments.has(TIDE), "WET: the Tide caster is an instrument %s" % [wet.b_instruments])
	h.ok(wet.wound_b.size() == 1 and int(wet.wound_b[0].agent) == STORM and (wet.wound_b[0].instruments as Array).has(TIDE),
		"WET: Deed Wound(B) agent=Storm, instruments=[Tide] %s" % [_brief(wet.wound_b)])
	h.ok(wet.energized_max > dry.energized_max, "WET: the charge flood is wider (%d cells vs %d)" % [wet.energized_max, dry.energized_max])
	# no special-case code: neither module mentions soak+shock (or spell ids) in its logic
	var offenders := _grep_special_cases()
	h.ok(offenders.is_empty(), "no special-case code (no spell ids / combo names in game/magic or game/matter logic) %s" % [offenders])
	print("SUMMARY %s %d/%d" % ["PASS" if h.fails == 0 else "FAIL", h.checks - h.fails, h.checks])
	quit(h.fails)


func _scenario(reg: MatterRegistry, data: MagicData, soak_first: bool) -> Dictionary:
	var h: RefCounted = H.new()
	h.setup(reg, data)
	var fx = h.fx
	h.body(A, fx.yard(-0.35, 2.5))
	h.body(B, fx.yard(0.35, 2.5))
	h.body(TIDE, fx.yard(-1.0, 5.5), true)
	h.body(STORM, fx.yard(3.0, 5.5), true)
	h.run(10)
	if soak_first:
		h.cast(TIDE, "water_jet", {target = A})
		h.run(45)
		h.cast(TIDE, "water_jet", {target = B})
		h.run(75)
	var a_soak: float = fx.actors.body(A).soak
	var b_soak: float = fx.actors.body(B).soak
	var ground: Dictionary = fx.region.count_box(fx.region.cell_of(fx.yard(-0.9, 2.0)) - Vector3i(0, 2, 0), fx.region.cell_of(fx.yard(0.9, 3.0)) + Vector3i(0, 2, 0))
	var wet_cells := int(ground.liquid)
	var probe: Dictionary = fx.region.sim.probe(fx.region.cell_of(fx.yard(0.0, 2.5)) - Vector3i(0, 1, 0))
	var e_max := 0
	h.cast(STORM, "lightning", {target = A})
	for k in 40:
		h.run(1)
		e_max = maxi(e_max, int(fx.region.sim.get_stats().energized))
	var ba: Dictionary = fx.actors.body(A)
	var bb: Dictionary = fx.actors.body(B)
	var at: Dictionary = fx.actors.attribution_for(B)
	print("%s: A %s soak %.2f | B %s soak %.2f | ground liquid %d soak %.2f | energized max %d | deeds %s" % [
		"WET" if soak_first else "DRY", ba.by_kind, a_soak, bb.by_kind, b_soak, wet_cells, float(probe.soak), e_max, _brief(fx.deeds.log)])
	return {a_shock = float(ba.by_kind.get(&"shock", 0.0)), a_total = float(ba.by_kind.get(&"heat", 0.0)),
		b_shock = float(bb.by_kind.get(&"shock", 0.0)), a_soak = a_soak, b_soak = b_soak,
		ground_wet = wet_cells > 0 or float(probe.soak) > 0.05,
		b_agent = int(at.get("agent", 0)), b_instruments = at.get("instruments", []),
		wound_b = fx.deeds.log.filter(func(d: Dictionary) -> bool: return int(d.kind) == MatterDeeds.Kind.WOUND and (d.targets as Array).has(B)),
		energized_max = e_max}


func _brief(ds: Array) -> String:
	var out := []
	for d: Dictionary in ds:
		out.append("%s(agent %d -> %s, ins %s, %s)" % [d.kind_name, d.agent, d.targets, d.instruments, d.subkind])
	return ", ".join(out)


## Logic files must not name spells, or combine soak with shock/charge in one condition.
func _grep_special_cases() -> Array:
	var data := MagicData.new().load_all()
	var out := []
	for dir: String in ["res://magic", "res://matter"]:
		for f in DirAccess.get_files_at(dir):
			if not f.ends_with(".gd"):
				continue
			var lines := FileAccess.get_file_as_string(dir.path_join(f)).split("\n")
			for i in lines.size():
				var l := lines[i].strip_edges()
				if l.begins_with("#"):
					continue
				var code := l.get_slice("#", 0)
				for sid: String in data.spells:
					if code.contains("\"%s\"" % sid) or code.contains("&\"%s\"" % sid):
						out.append("%s:%d %s" % [f, i + 1, sid])
				if code.begins_with("if") and code.contains("soak") and (code.contains("charge") or code.contains("shock")):
					out.append("%s:%d soak+shock condition" % [f, i + 1])
	return out

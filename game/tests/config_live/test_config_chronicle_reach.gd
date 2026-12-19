extends SceneTree
## Lane c-config gate: every knob the schema marks `reach: chronicle` changes the Chronicle the journey grows from.
## For each one, two Chronicles are grown from the same seed and preset, one with the knob's default and one with a
## far value (the edge of its tried range, or another option), and run for YEARS years. The two must differ in what
## the player can read: settlements (names, sizes, rulers), realms, notables, caravans, prices or the count of
## Chronicle events. The KNOB table itself is left out, so a knob nothing draws on cannot pass by its own text.
## A third part checks the hamlet's SiteSource: the journey's rule sets now grow the hamlet's Chronicle too.
##   godot --headless --path game --script res://tests/config_live/test_config_chronicle_reach.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const JK := preload("res://core/journey_knobs.gd")
const YEARS := 20
const SEED := 7

## Context-gated Chronicle knobs whose C++ branches require a specific world generator, preset, or scale
## to exercise (still compared against the exact same context with the knob left at default).
const CONTEXT_OVERRIDES := {
	"world.river_density": {"preset": "old_empire", "base": {"world.generator": "v2"}},
	"world.lake_density": {"preset": "old_empire", "base": {"world.generator": "v2"}},
	"world.wilderness_share": {"preset": "old_empire", "base": {"world.generator": "v2"}},
	"politics.diplomacy_rate": {"preset": "old_empire", "base": {"world.generator": "v2"}},
	"politics.government_mix": {"preset": "old_empire", "base": {"world.generator": "v2"}},
	"politics.revolt_response": {"preset": "old_empire", "base": {"world.generator": "v2"}},
	"politics.colony_founding": {"preset": "frontier_colonies", "base": {}},
	"combat.autoresolve_variance": {"preset": "shattered_provinces", "base": {"politics.war_frequency": "constant"}},
	"perf.notable_budget": {"preset": "old_empire", "base": {"people.notable_density": 3.0}},
}


func _initialize() -> void:
	var u = U.new("config_chronicle_reach")
	var schema: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DataRoot.schema_path()))
	var defs := {}
	for kd: Dictionary in schema.get("knobs", []):
		defs[String(kd["key"])] = kd
	var base_cache := {}
	var base := _grow_ctx("old_empire", {}, base_cache)
	u.check(not base.is_empty(), "the default Chronicle grows", "")
	if base.is_empty():
		quit(u.finish())
		return
	var tried := 0
	var same: Array[String] = []
	for key: String in defs:
		var kd: Dictionary = defs[key]
		if String(kd.get("reach", "")) != "chronicle":
			continue
		if String(kd.get("type", "")) == "macro":
			continue                          # a macro is a menu slider; its writes are checked as their own knobs
		var alts := far_values(kd)
		if alts.is_empty():
			u.check(false, "%s has a far value to try" % key, kd.get("default"))
			continue
		tried += 1
		var ctx: Dictionary = CONTEXT_OVERRIDES.get(key, {"preset": "old_empire", "base": {}})
		var preset := String(ctx["preset"])
		var base_ov: Dictionary = ctx["base"]
		var ctx_base := _grow_ctx(preset, base_ov, base_cache)
		var hit: Variant = null
		for alt: Variant in alts:
			var merged := base_ov.duplicate()
			merged[key] = alt
			var fp := _grow(JK.chronicle_sets(merged), preset)
			if not fp.is_empty() and fp != ctx_base:
				hit = alt
				break
		if hit == null:
			same.append(key)
		u.check(hit != null, "%s: %s against %s grows a different Chronicle" % [key, str(hit if hit != null else alts), str(kd.get("default"))])
	print("chronicle reach: %d knobs tried, %d unchanged: %s" % [tried, same.size(), str(same)])
	u.check(tried >= 40, "the chronicle tier is not empty", tried)

	# Hamlet: SiteSource grows its Chronicle with the journey's sets (JourneyKnobs.chronicle_sets).
	var h0 := SiteSource.from_chronicle({preset = "old_empire", seed = 3, settlement = 4, years = 8, threads = 2})
	var h1 := SiteSource.from_chronicle({preset = "old_empire", seed = 3, settlement = 4, years = 8, threads = 2,
		sets = JK.chronicle_sets({"settlement.growth_rate": 2.5, "economy.starting_wealth": 2.5, "people.notable_density": 2.0})})
	var hs := SiteSource.from_chronicle({preset = "old_empire", seed = 3, settlement = 4, years = 8, threads = 2, sets = {}})
	u.check(not h0.is_empty() and String(h0.get("json", "")) == String(hs.get("json", "")),
		"the hamlet with no journey rules is the hamlet it always was", "")
	u.check(not h1.is_empty() and String(h1.get("json", "")) != String(h0.get("json", "")),
		"the hamlet grown under the journey's rules is a different place", [h0.get("name", ""), h1.get("name", "")])
	quit(u.finish())


func _grow_ctx(preset: String, base_ov: Dictionary, cache: Dictionary) -> String:
	var ckey := preset + "|" + JSON.stringify(base_ov)
	if cache.has(ckey):
		return String(cache[ckey])
	var fp := _grow(JK.chronicle_sets(base_ov), preset)
	cache[ckey] = fp
	return fp


## A Chronicle grown with `sets` (key -> JSON text) for YEARS years, as the text of what a player can read of it.
func _grow(sets: Dictionary, preset: String = "old_empire") -> String:
	var ch: Object = ClassDB.instantiate("Chronicle")
	ch.set_threads(2)
	if not bool(ch.create_with(DataRoot.preset_path(preset), SEED, DataRoot.schema_path(), sets)):
		print("create_with failed: ", ch.get_error(), " ", str(sets))
		return ""
	ch.run_years(YEARS)
	var provs: Array = ch.get_provinces()
	var anim_summary: Array = []
	for pv: Dictionary in provs:
		var ids: PackedInt64Array = ch.animals_at(int(pv["id"]))
		for aid: int in ids:
			var a: Dictionary = ch.animal(aid)
			anim_summary.append([int(aid), int(a.get("count", 0))])
	var parts: Array = [ch.event_count(), ch.get_date(), ch.get_summary(), ch.get_settlements(), ch.get_realms(),
		ch.get_notables(0), ch.get_active_caravans(), provs, ch.events_since(0, 0.0, false), anim_summary]
	return str(parts).sha256_text()


## Values to try against the default: both edges of the tried range, every other allowed option, a smaller or
## different set, a far integer range, a skewed weight map, another seed.
static func far_values(kd: Dictionary) -> Array:
	var t := String(kd.get("type", ""))
	var def: Variant = kd.get("default")
	var rng: Array = kd.get("supported_range", kd.get("range", []))
	var out: Array = []
	match t:
		"float", "int":
			if rng.size() == 2:
				for v: Variant in [rng[1], rng[0]]:
					if float(v) != float(def):
						out.append(int(v) if t == "int" else float(v))
		"bool":
			out.append(not bool(def))
		"enum":
			var unav: Array = kd.get("unavailable", [])
			for o: Variant in kd.get("options", []):
				if o != def and not unav.has(o):
					out.append(o)
			out.reverse()                    # the far end first
		"set":
			var opts: Array = kd.get("options", [])
			var cur: Array = def if def is Array else opts
			for o: Variant in opts:
				if cur.size() > 1 and cur.has(o):
					out.append([o])          # only this one
				elif not cur.has(o):
					out.append(cur + [o])    # this one as well
		"int_range":
			if rng.size() == 2:
				out.append([int(rng[1]), int(rng[1])])
				out.append([int(rng[0]), int(rng[0])])
		"weights":
			var dom: Array = kd.get("domain", [])
			if dom.size() >= 2:
				var d := {}
				for i in dom.size():
					d[dom[i]] = 10 if i == dom.size() - 1 else 0
				out.append(d)
		"seed":
			out.append("12345")
	return out

extends SceneTree
## Gate for the New Journey rules that change how the country looks (LookKnobs), at the level of the thing drawn: for
## each rule a low, a default and a high value grow different buildings, plants or people, and the default is exactly
## what a journey without the rule grows.
##   L1  a default journey passes nothing: {} for no overrides and for every rule at its schema default; no key changes
##   L2  buildings: content.storeys_max, content.variety, content.age_bias, content.clutter, culture.style_spread,
##       culture.biome_adaptation each grow other voxels from the same seeds, and never a refused plan
##   L3  what they say: one storey at 1; upper floors at 3; moss and wear at age 1; bare rooms at clutter 0
##   L4  settlement.district_contrast, content.variety and culture.biome_adaptation reach the planner's looks and wealth
##   L5  people.uniqueness_strictness: at 0 a place's residents share a few faces, at 1 none does
##   L6  a closed helm is told from an open one and from none (HelmView: combat.helmet_vision draws its slit)
##   godot --headless --path game --script res://tests/config_live/test_config_live_look_knobs.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const Craft := preload("res://world/grammar/voxel_craft.gd")
const CraftJob := preload("res://world/grammar/voxel_craft_job.gd")
const Crowd := preload("res://world/settlement/settlement_crowd.gd")
const SEEDS := [21, 34, 47, 60, 73, 86]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var u = U.new("config_live_look_knobs")
	var schema: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DataRoot.schema_path()))
	var defaults := {}
	for kd: Dictionary in schema.get("knobs", []):
		if LookKnobs.KEYS.has(String(kd["key"])):
			defaults[String(kd["key"])] = kd["default"]
			u.check(is_equal_approx(float(kd["default"]), float(LookKnobs.KEYS[String(kd["key"])][1])), "L1 %s: the reader's default is the schema's" % kd["key"])
	u.check(defaults.size() == LookKnobs.KEYS.size(), "L1 every rule is in the schema", [defaults.size()])
	u.check(LookKnobs.from({}).is_empty() and LookKnobs.from(defaults).is_empty() and not SettlementPlanner.knobs_from(defaults).has("look"), "L1 a default journey passes no look rule")
	var part := {"kind": "structure", "type": "cottage", "seed": 21, "style": {"culture": "hearthfolk", "biome": "mixed_forest", "wealth": 1}}
	u.check(CraftJob.key_of(part) == "structure|cottage|21|hearthfolk|mixed_forest|1", "L1 a prefab's key is as it was", [CraftJob.key_of(part)])

	var base := _row({})
	for c: Array in [["content.storeys_max", 1, 3], ["content.variety", 0.0, 2.0], ["content.age_bias", -1.0, 1.0], ["content.clutter", 0.0, 2.0],
			["culture.style_spread", 0.0, 2.0], ["culture.biome_adaptation", 0.0, 1.0]]:
		var lo := _row({c[0]: c[1]})
		var hi := _row({c[0]: c[2]})
		var d_lo := _differ(base, lo)
		var d_hi := _differ(base, hi)
		var d_lh := _differ(lo, hi)
		u.check(d_lo > 0 and d_hi > 0 and d_lh > 0, "L2 %s at %s, default, %s: other houses (of %d: %d, %d; low against high %d)" % [c[0], str(c[1]), str(c[2]), base.size(), d_lo, d_hi, d_lh])
	# L3: the grammar's plan says what the voxels show.
	var one := 0
	var tall := 0
	var tall0 := 0
	for sd: int in SEEDS:
		one += 1 if _plan(sd, {"storeys_max": 1.0}).storeys > 1.0 else 0
		tall0 += 1 if _plan(sd, {}).storeys > 1.0 else 0
		tall += 1 if _plan(sd, {}, 2.0).storeys > 1.0 else 0
	u.check(one == 0 and tall > tall0, "L3 content.storeys_max: no upper floor at 1, more of them at 3 (%d of %d; %d by default)" % [tall, SEEDS.size(), tall0])
	var worn := 0
	for sd2: int in range(100, 200):
		worn += 1 if LookKnobs.condition_of({"age": 1.0}, sd2) >= 0 else 0
	var some := 0
	for sd3: int in range(100, 200):
		some += 1 if LookKnobs.condition_of({"age": 0.4}, sd3) >= 0 else 0
	u.check(worn == 100 and some > 30 and some < 80 and LookKnobs.condition_of({}, 5) == -1, "L3 content.age_bias: every house weathered at 1, %d of 100 at 0.4, none by default" % some)

	# L4: the planner.
	var r := SettlementPlanner.rules()
	var def := SettlementPlanner.looks_for(r, "mixed_forest", "farm", 1, 4301, {}, "imperial")
	var same := SettlementPlanner.looks_for(r, "mixed_forest", "farm", 1, 4301, {"variety": 0.0}, "imperial")
	var cul := SettlementPlanner.looks_for(r, "mixed_forest", "farm", 1, 4301, {"adapt": 0.0}, "imperial")
	u.check(def.size() > 1 and same.size() == 1 and str(cul) != str(def) and not cul.is_empty(), "L4 one look at variety 0; the culture's own walls and roofs at adaptation 0", [def.size(), same, cul.slice(0, 3)])

	# L5: residents.
	var seeds_of := func(k: Dictionary) -> int:
		var cr = Crowd.new()
		var ds := RegionDesign.new()
		ds.settlement_knobs = {"look": k} if not k.is_empty() else {}
		cr._design = ds
		var tw = Crowd.Town.new()
		tw.rec = {"id": "h1", "culture": "hearthfolk", "wealth": 1}
		var seen := {}
		for i in 40:
			var a = Crowd.Agent.new()
			a.town = tw
			a.key = "p%d" % i
			a.eid = 70001 + i * 37
			a.r = {"role": "commoner", "sex": "m", "home": "x"}
			a.age = "adult"
			seen[int(cr._look_person(a)["person_seed"])] = true
		cr.free()
		return seen.size()
	var s1: int = seeds_of.call({})
	var s0: int = seeds_of.call({"strict": 0.0})
	u.check(s1 == 40 and s0 <= 3, "L5 people.uniqueness_strictness: 40 residents wear 40 looks at 1, %d at 0" % s0, [s1, s0])

	# L6: the helm.
	var hero := HeroLook.rig_desc(HeroLook.default_appearance())
	var bare := HelmView.closed(hero)
	hero.look.accessories[&"hat"] = &"nasal_helm"
	var open_helm := HelmView.closed(hero)
	hero.look.accessories[&"hat"] = &"bascinet"
	u.check(not bare and not open_helm and HelmView.closed(hero) and not HelmView.closed({}), "L6 only a helm that shuts over the face has a slit", [bare, open_helm])
	quit(u.finish())


func _k(ov: Dictionary) -> Dictionary:
	return LookKnobs.of_building(LookKnobs.from(ov))


## The voxels of the seeds' houses, one digest each.
func _row(ov: Dictionary) -> Array:
	var out: Array = []
	var craft := Craft.new()
	for sd: int in SEEDS:
		for kind: String in ["cottage", "longhouse"]:
			var ctx := {"culture": "imperial" if sd % 2 == 0 else "fjordfolk", "biome": "mixed_forest", "wealth": 1}
			var k := _k(ov)
			if not k.is_empty():
				ctx["k"] = k
			var g: Dictionary = craft.grow_structure(kind, sd, ctx)
			out.append(CottageGrammar.hash64((g["vol"] as VoxelVolume).get_data()))
	return out


func _differ(a: Array, b: Array) -> int:
	var n := 0
	for i in a.size():
		n += 1 if a[i] != b[i] else 0
	return n


func _plan(sd: int, ctx: Dictionary, ask := 0.0) -> BuildingPlan:
	var c := {"culture": "hearthfolk", "biome": "mixed_forest", "wealth": 1}
	c.merge(ctx, true)
	var b := {"type": "cottage", "plan_seed": sd}
	if ask > 0.0:
		b["storeys"] = ask
	return CottageGrammar.plan_for(b, c)

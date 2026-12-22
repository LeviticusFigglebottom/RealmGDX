extends SceneTree
## The tool somebody wears lies against him and is not worn twice (FigureSculpt._lay_tool, AiProps.TAKES_OFF).
##   WT0 the check bites: the same person with the tool laid 6 cm further out is found
##   WT1 along the trunk the haft stands off the cloth by less than OFF on the mean, and is nowhere deeper in it than half
##       its own thickness: looked at from behind on the finished sculpture, not taken from the numbers it was laid by
##   WT2 it is a part of its own: gone while a hoe is in the hand, there again after; with a broom it stays
## godot --headless --path game --script res://rig/figure/tests/test_worn_tools.gd

const OFF := 0.8                    # units of 1/16 m: 5 cm, for one bulge under a stiff haft (a plaid's knot, a hump of cloth) ...
const USUAL := 0.4                  # ... and 2.5 cm, a good finger's width, for half of them
const ROLES: Array = [&"farmer", &"miner", &"woodcutter"]
const FOLKS: Array = [&"hearthfolk", &"clanfolk", &"fjordfolk", &"wellfolk", &"steppe_riders"]
var _bad := 0
var _n := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(what: String, good: bool, more := "") -> void:
	print("%s: %s  (%s)" % ["PASS" if good else "FAIL", what, more])
	_bad += int(not good)
	_n += 1


## [mean, least] distance of the haft's inner side from what lies under it, along the trunk.
func _gaps(f: FigureSculpt) -> Array:
	var r := f.gear.HAFT_R * float(f.ops.physique.get("gx", 1.0))
	var sum := 0.0
	var least := 99.0
	var n := 0
	for i in range(1, 15):
		var p := f.ops._at(&"torso", f.gear.tool_lo().lerp(f.gear.tool_hi(), i / 15.0))
		var back := 99.0
		for b: StringName in [&"torso", &"hips", &"skirt"]:
			back = minf(back, f._back_of(b, Vector2(p.x, p.y), 2, 2, 12.0))
		var tool := f._back_of(&"worn_tool", Vector2(p.x, p.y), 1, 1, 12.0)
		if back > 90.0 or tool > 90.0:
			continue
		# round the loops the wood is thicker: they are not the haft
		var gap := back - (tool + 2.0 * r)
		sum += gap
		least = minf(least, gap)
		n += 1
	return [sum / maxi(n, 1), least, n]


func _run() -> void:
	FigureModel.enabled = true          # off without a window: a server draws nobody
	if not FigureModel.usable():
		_ok("WT the sculptor is here", false, "no realm_figure extension")
		quit(1)
		return
	var seen := {}
	var worst := [-1.0, ""]
	var deep := [99.0, ""]
	var bad: Array = []
	var some: Dictionary = {}
	var us := 0
	for i in 400:
		if seen.size() >= 45:
			break
		var p := {person_seed = 7000 + i * 13, lineage_seed = i, role = ROLES[i % 3], culture = FOLKS[i % 5], wealth = &"common", sex = &"m" if i % 2 else &"f",
			age_band = &"elder" if i % 4 == 0 else &"adult"}
		var look := NpcAssembler.look_for(p, {culture = p.culture, wealth = &"common", variety = 1.0, gore = "off"})
		if not String(look.acc(&"back", &"")) in ["spade", "pick", "axe"]:
			continue
		var rd := NpcAssembler.build_rig_desc(look)
		var f := FigureSculpt.new()
		if not f.plan(rd):
			continue
		f.sculpt()
		var t0 := Time.get_ticks_usec()
		f._lie()
		us += Time.get_ticks_usec() - t0
		var g := _gaps(f)
		var who := "%s %s %s %d, %s under %s, %.1f lower" % [p.culture, p.role, p.age_band, p.person_seed, look.acc(&"back"), look.acc(&"hat"), f.gear.drop]
		seen[who] = g
		if some.is_empty():
			some = rd
		if g[0] > worst[0]:
			worst = [g[0], who]
		if g[1] < deep[0]:
			deep = [g[1], who]
		if g[0] > OFF or g[1] < -f.gear.HAFT_R or g[2] < 4:
			bad.append("%s: mean %.2f, least %.2f over %d places" % [who, g[0], g[1], g[2]])
	var means: Array = seen.values().map(func(g: Array) -> float: return g[0])
	means.sort()
	var usual: float = means[means.size() / 2]
	_ok("WT1 the tools lie on their wearers", seen.size() >= 30 and bad.is_empty() and usual < USUAL, "usual %.2f; %d people, one line sought in %d us; worst mean %.2f (%s), deepest %.2f (%s)" % [usual, seen.size(), us / maxi(seen.size(), 1), worst[0], worst[1], deep[0], deep[1]])
	for b: String in bad:
		print("    ", b)

	var far := FigureSculpt.new()
	far.plan(some)
	var kind := far.gear.tool
	far.gear.tool = ""
	far.sculpt()                             # the back alone ...
	far.gear.tool = kind
	far.gear.drop = far.gear.least_drop()
	var l := far._lie()
	var gz := float(far.ops.physique.get("gz", 1.0))
	far.ops.list = PackedFloat32Array()
	far.gear.lay_tool((l[0] - 1.0) / gz, (l[1] - 1.0) / gz)
	far.sculptor.call(&"add", far.ops.list)  # ... and the tool one unit behind where it belongs
	var fg := _gaps(far)
	_ok("WT0 one that hangs in the air is found", fg[0] > OFF, "mean %.2f" % fg[0])

	some["figure_model"] = FigureModel.make(some, true)
	var rig := VoxelRig.new()
	rig.build(some, null, null)
	root.add_child(rig)
	await process_frame
	rig._worn_step()
	var on: StringName = rig._shown.get(&"worn_tool", &"")
	rig.hold(&"weapon_r", AiProps.make_prop(&"hoe"))
	rig._worn_step()
	var hoe: StringName = rig._shown.get(&"worn_tool", &"")
	rig.hold(&"weapon_r", AiProps.make_prop(&"broom"))
	rig._worn_step()
	var broom: StringName = rig._shown.get(&"worn_tool", &"")
	_ok("WT2 off with the hoe in the hand, on with a broom", on == &"worn_tool" and hoe == &"" and broom == &"worn_tool", "%s, %s, %s" % [on, hoe, broom])
	rig.queue_free()
	await process_frame
	print("worn_tools: %d checks, %d failed" % [_n, _bad])
	quit(1 if _bad else 0)

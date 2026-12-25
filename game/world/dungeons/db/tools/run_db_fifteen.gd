extends SceneTree
## DB's fifteen kinds of place (docs/cloud/PLACE_BODIES.md) played whole by the bots, each as it stands in the countries of real
## seeds: its own size, tier, land, people and neighbours (SiteDungeonRoster.rows_of).
##   godot --headless --path game --script res://world/dungeons/db/tools/run_db_fifteen.gd -- [--count=1] [--each=5] [--worlds=60] \
##     [--pois=crypt,barrow] [--skills=looker] [--on=0,2] [--out=<results .jsonl>]
## `on`: the hero is fit for the place's tier and so many tiers more (bots.json `fit`): 0 as he first finds it, 2 one row of `fit` on.
## `count`: only say how many each kind has.

const FIFTEEN := ["abandoned_mine", "cave_mouth", "ice_cave", "lava_tube", "sinkhole", "buried_city", "sunken_temple", "overgrown_ziggurat",
	"geode_grotto", "crypt", "ossuary", "barrow", "necromancer_tower", "sacrificial_altar", "blight_heart"]


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _arg(name: String, def := "") -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % name):
			return a.substr(name.length() + 3)
	return def


## {poi: [[record, world seed]]}, at most `each`, from the countries of seeds 1, 2, 3 ...; no two of a kind from one country while others are left.
static func places(pois: Array, each: int, worlds: int) -> Dictionary:
	var out := {}
	for p: String in pois:
		out[p] = []
	for w in range(1, worlds + 1):
		var plan := RegionDesign.make_plan(w, [], 0, {})
		var ro := DungeonRoster.plan(plan.get("sites", []), w, DungeonRoster.resolve_knobs(), DungeonRoster.load_kinds())
		var here := {}
		for r: Array in SiteDungeonRoster.rows_of(plan, ro):
			var poi := String(r[0].poi)
			if out.has(poi) and not here.has(poi) and (out[poi] as Array).size() < each:
				here[poi] = true
				(out[poi] as Array).append([r[0], w])
		if out.values().all(func(l: Array) -> bool: return l.size() >= each):
			break
	return out


func _run() -> void:
	var pois: Array = Array(_arg("pois").split(",", false)) if _arg("pois") != "" else FIFTEEN.duplicate()
	var got := places(pois, int(_arg("each", "5")), int(_arg("worlds", "60")))
	for p: String in pois:
		print("PLACES %s %d: %s" % [p, (got[p] as Array).size(), (got[p] as Array).map(func(r: Array) -> String: return "w%d t%d" % [r[1], int(r[0].tier)])])
	if _arg("count") == "1":
		quit(0)
		return
	var f: FileAccess = FileAccess.open(_arg("out"), FileAccess.WRITE) if _arg("out") != "" else null
	var vs := DelveBotRun.boot("")
	var world := DelveBotWorld.new()
	world.name = "DelveBotWorld"
	root.add_child(world)
	world.setup(vs)
	var knobs := DungeonRoster.resolve_knobs({})
	for p: String in pois:
		for r: Array in got[p]:
			for on: String in _arg("on", "0").split(",", false):
				var plan := SiteDungeonPlanner.plan(r[0], knobs)
				var cfg := DelveBotRun.config().duplicate(true)
				cfg["fit_up"] = int(on)
				var row := {plan = plan, kind = String(plan.kind), size = String(plan.size), tier = int(plan.tier), seed = int(r[1]), minutes_band = []}
				DelveBotRun.play(world, [row], Array(_arg("skills", "looker").split(",", false)), cfg, "", func(x: Dictionary) -> void:
					x["poi"] = p
					x["on"] = int(on)
					var js := JSON.stringify(DelveBotRun.json_safe(x))
					print("BOT_ROW " + js)
					if f != null:
						f.store_line(js)
						f.flush(), "_on%s" % on)
	world.release()
	root.remove_child(world)
	world.free()
	vs.release()
	quit(0)

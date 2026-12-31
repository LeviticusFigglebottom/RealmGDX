extends SceneTree
## Every piece of a puzzle under ground is heard as what it is (SitePuzzleStage, data/themes/<theme>/dungeons/puzzle_hands.json
## `sounds`): the places laid out by hand and those of seed 1's region.
##   PS1 each thing one can work, worked by the hand, asks for the sound of its own kind at its own place; a move that does
##       nothing asks for "no" and nothing else
##   PS2 a thing laid out by hand has its own: a bell that is a chair rings as a glass, one that is a face speaks as a pipe
##   PS3 every sound asked for has a file, taken in by the living valley; planted: one that nobody made is found
##   PS4 planted: a stage whose rows are the old ones (a lever told as metal) is found
##   godot --headless --path game --script res://world/dungeons/tests/test_puzzle_sounds.gd

## What a piece must be heard as: its kind, or its kind and shape -> the rows of puzzle_hands.json, one of which is asked for.
const HEARD := {
	"bell": ["bell"], "bell.face": ["bell.face"], "bell.chair": ["bell.chair"], "fire": ["fire", "out"], "mirror": ["grind"], "ring": ["grind"], "dial": ["grind"], "gutter": ["grind"],
	"weight": ["lift"], "pan": ["tilt"], "niche": ["bones"], "niche.peg": ["bones.peg"], "lever": ["lever"], "handle": ["needle"], "key": ["key"],
	"tap": ["water"], "plug": ["water"], "gate": ["water"], "winch": ["wheel"], "statue": ["scrape"], "plate": ["plate"], "heart": ["strain"], "tablet": ["lift"],
}
const HAND_MADE := ["borrowed_supper", "drowned_choir", "house_that_counts", "last_shift", "tower_downward", "widows_light"]

var _passed := 0
var _failed := 0
var _stands := ""


func _ok(id: String, cond: bool, what: String) -> void:
	print("  [%s] %s %s" % ["PASS" if cond else "FAIL", id, what])
	_passed += int(cond)
	_failed += int(not cond)


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _places() -> Dictionary:
	var out := {}
	for id: String in HAND_MADE:
		out[id] = SitePresetProof.plan_for(id)
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(1)
	var d := RegionDesign.new()
	d.setup(bel, 1, RegionDesign.make_plan(1, [], 0, {}), true)
	var by: Dictionary = SiteDungeonRoster.from_region_plan(d.plan, DungeonRoster.resolve_knobs({}), {}, {}).plans_by_site_id
	for id2: String in by:
		out["s1_" + id2] = by[id2]
	return out


func _mount(world: DelveBotWorld, plan: Dictionary, tag: String, lv: int) -> SitePuzzleStage:
	var p := plan.duplicate(true)
	p.site_id = "ps_%s" % tag
	if _stands == "%s@%d" % [tag, lv]:                 # (one level holds several puzzles: it is not built again for each)
		return world.site_dungeons.puzzle_stage(1)
	_stands = "%s@%d" % [tag, lv]
	world.site_dungeons.unmount(1)
	world.set_sites([{site_id = p.site_id, plan = p, slot = 1}])
	world.mount(1, lv)
	return world.site_dungeons.puzzle_stage(1)


static func _kind_of(piece: Dictionary) -> String:
	var own := "%s.%s" % [String(piece.kind), String(piece.get("shape", ""))]
	return own if HEARD.has(own) else String(piece.kind)


## "" or what is wrong with what was asked for (`made`: [when, cue, where]) as `kind` was worked at `at`.
static func _wrong(kind: String, made: Array, at: Vector3) -> String:
	var fit := made.filter(func(h: Array) -> bool: return (HEARD[kind] as Array).has(h[0]))
	if fit.is_empty():
		return "%s heard as %s" % [kind, made.map(func(h: Array) -> String: return String(h[0]))]
	return "" if (fit[0][2] as Vector3).distance_to(at) < 2.2 else "%s heard %.1f m away" % [kind, (fit[0][2] as Vector3).distance_to(at)]


## The cues of `rows` that no manifest of the sound bank has a file for.
static func _unmade(rows: Dictionary) -> Array:
	var bank := SoundBank.new()
	bank.setup()
	for f: String in ["moment_sounds", "deed_sounds"]:
		bank.add_manifest("res://audio/%s.json" % f)
	var out: Array = []
	for when: String in rows:
		for v: StringName in [StringName(String((rows[when] as Array)[0]))]:
			if bank.variants_of(v).is_empty() or String(bank.resolve_stream_info(v)["source"]) != "disk":
				out.append("%s: %s" % [when, v])
	bank.free()
	return out


func _run() -> void:
	print("=== PUZZLE SOUNDS ===")
	var plans := _places()
	var vs := DelveBotRun.boot("")
	var world := DelveBotWorld.new()
	root.add_child(world)
	world.setup(vs)
	var worked := {}                                   # kind -> times
	var bad: Array = []
	var noes := 0
	var sorts := {}                                    # sort of puzzle -> how many of the region's were worked
	for name: String in plans:
		for pz: Dictionary in (SiteLive.site(plans[name]).puzzles as Dictionary).get("puzzles", []):
			if name.begins_with("s1_"):                    # the region has the same sorts over and over: one of each, the hand-made ones all
				var sort := String(pz.family)
				sorts[sort] = int(sorts.get(sort, 0)) + 1
				if int(sorts[sort]) > 1:
					continue
			var st := _mount(world, plans[name], name, int(pz.level))
			var pid := String(pz.id)
			if not st._by_id.has(pid):
				continue
			for piece: Dictionary in ((st._by_id[pid] as Dictionary).pieces as Array).duplicate():
				var kind := _kind_of(piece)
				if not HEARD.has(kind) or bool(st.state_of(pid).solved):
					continue
				st.sounds_made.clear()
				var at := st._at(st._by_id[pid], piece)
				var r := st.use("%s/%s" % [pid, String(piece.id)], 0)
				var made: Array = st.sounds_made.duplicate(true)
				if not bool(r.ok):
					noes += 1
					if made.size() != 1 or made[0][0] != "no":
						bad.append("%s %s: refused, heard as %s" % [name, piece.id, made])
				elif not made.is_empty() or kind != "plate":
					worked[kind] = int(worked.get(kind, 0)) + 1
					var w := _wrong(kind, made, at)
					if w != "":
						bad.append("%s %s: %s" % [name, piece.id, w])
	_ok("PS1", bad.is_empty() and worked.size() >= 12, "%d kinds of things worked in %d places %s, %d moves refused, the region's puzzles %s %s" % [worked.size(), plans.size(), worked, noes, sorts, bad.slice(0, 6)])
	_ok("PS2", worked.has("bell.chair") and worked.has("bell.face") and worked.has("niche.peg"), "the chairs, the faces and the pegs are among them")
	var rows: Dictionary = SitePuzzleStage.words().get("sounds", {})
	_ok("PS3", _unmade(rows).is_empty() and rows.size() >= 20, "all %d sounds have a file %s" % [rows.size(), _unmade(rows)])
	_ok("PS3", _unmade({"wood": ["hand_nobody_made_it", 1.0, 0.0]}).size() == 1, "planted: a cue nobody made is found")
	_ok("PS4", _wrong("lever", [["metal", "clang_metal", Vector3.ZERO]], Vector3.ZERO) != "" and _wrong("lever", [["lever", "hand_lever", Vector3.ZERO]], Vector3.ZERO) == "" and _wrong("lever", [["lever", "hand_lever", Vector3(9, 0, 0)]], Vector3.ZERO) != "",
		"planted: a lever told as metal, and one heard across the room, are found")
	world.release()
	root.remove_child(world)
	world.free()
	vs.release()
	print("SUMMARY: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)

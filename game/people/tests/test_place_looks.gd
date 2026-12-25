extends SceneTree
## Nobody is his neighbour's twin (game/people/place_looks.gd, FigureGarb `turn`). Headless.
##   PL1  in every settlement of eight valleys, two people of a sex and an age whose homes are within 40 m never have the
##        hair and the main cloth of each other, as their drawn figures have it, where their people's wardrobe has the
##        colours for it; the check bites: as each drew them, without a turn, they do
##   PL2  what FigureGarb.seen says of a person is what his figure wears, for every people, rank and calling
##   PL3  the same place gives the same turns again (after a load), and nobody's face, hair or build is changed by one
##   PL4  most people keep the clothes they drew
##   godot --headless --path game --script res://people/tests/test_place_looks.gd

const D := preload("res://world/region/region_design.gd")
const SEEDS: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8]
const PEOPLES: Array[String] = ["hearthfolk", "fjordfolk", "wellfolk", "fenfolk", "canopy_kin", "forgefolk", "imperial", "clanfolk", "hedgefolk", "steppe_riders"]
const COVERS: Array[String] = ["coat", "cloak", "fur_cloak", "wrap_coat", "plaid", "mantle"]

var _n := 0
var _bad := 0


func _ok(id: String, good: bool, what: String, detail := "") -> void:
	_n += 1
	_bad += int(not good)
	print("%s %s %s%s" % ["PASS" if good else "FAIL", id, what, "  [%s]" % detail if detail != "" else ""])


func _initialize() -> void:
	_run.call_deferred()


## One body to hang the clothes on (its build costs, and the clothes do not ask for it).
static var _body := {}


## The colour a figure's clothes show from afar, read off the figure and not off the table.
static func cloth_of(look: NpcLook) -> String:
	if _body.is_empty():
		_body = NpcAssembler.build_rig_desc(look)
	var ops := FigureOps.new()
	var s := FigureSpec.from_desc(_body.merged({&"look": look, &"gear_kit": GearLayers.npc_kit_for(look)}, true), ops)
	var m: Dictionary = s.mats
	var part := &"over" if String(s.over) in COVERS or (s.extras as Dictionary).has("apron_dress") else &"skirt" if String(s.garb) in ["kilt", "wrap_skirt"] else &"tunic"
	return str(ops.ramp_of(int(m[part]))) if m.has(part) else ""


## Pairs of neighbours who look alike: [all pairs near each other, those alike, some of them by name].
func _twins(people: Array, homes: PackedVector2Array, turns: PackedInt32Array, names: Array) -> Array:
	var seen: Array = []
	for i in people.size():
		var p: Dictionary = (people[i][0] as Dictionary).duplicate()
		p["turn"] = turns[i]
		var look := NpcAssembler.look_for(p, people[i][1])
		seen.append([PlaceLooks.sort_of(look), cloth_of(look) if not FigureGarb.seen(look, 0).is_empty() else "own%d" % i,
				"%s %s turn %d %s" % [p["role"], p["wealth"], turns[i], FigureGarb.seen(look, turns[i])]])
	var pairs := 0
	var alike := 0
	var who: Array = []
	for i in seen.size():
		for j in i:
			if homes[i].distance_to(homes[j]) > 40.0 or seen[i][0] != seen[j][0]:
				continue
			pairs += 1
			if seen[i][1] == seen[j][1]:
				alike += 1
				who.append("%s = %s (%s, %s: %s and %s)" % [names[j], names[i], seen[i][0], (people[i][0] as Dictionary)["culture"], seen[j][2], seen[i][2]])
	return [pairs, alike, who]


func _run() -> void:
	var wrong: Array = []
	var looks := 0
	for folk: String in PEOPLES:
		for wealth: StringName in [&"poor", &"common", &"wealthy"]:
			for role: StringName in [&"commoner", &"farmer", &"merchant", &"healer", &"miller", &"priest"]:
				for sd in 4:
					var p := {person_seed = 90 + sd * 7, lineage_seed = 5 + sd, culture = StringName(folk), role = role, wealth = wealth, sex = &"f" if sd % 2 == 1 else &"m", age_band = &"adult" if sd < 3 else &"child"}
					var ctx := {culture = StringName(folk), wealth = wealth, variety = 1.0, gore = "off"}
					var a := NpcAssembler.look_for(p, ctx)
					var say := FigureGarb.seen(a, 0)
					if say.is_empty():
						continue
					for t in mini(3, int(say["turns"])):
						var b := NpcAssembler.look_for(p.merged({"turn": t}), ctx)
						looks += 1
						var same_word: bool = FigureGarb.seen(b, t)["cloth"] == say["cloth"]
						if same_word != (cloth_of(b) == cloth_of(a)):
							wrong.append("%s %s %s %d turn %d: %s then %s" % [folk, wealth, role, sd, t, say["cloth"], FigureGarb.seen(b, t)["cloth"]])
	_ok("PL2", wrong.is_empty() and looks > 500, "the table's word and the figure agree on %d looks" % looks, "; ".join(wrong.slice(0, 6)) + " (%d)" % wrong.size())

	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(1)
	var pairs := 0
	var before := 0
	var after := 0
	var who: Array = []
	var folk_n := 0
	var kept := 0
	var again := true
	var same_face := true
	var places := 0
	for s in SEEDS:
		var d := D.new()
		d.setup(bel, s, D.make_plan(s, [], 0, {}), true)
		var crowd := SettlementCrowd.new()
		crowd.setup(null, ValleyClock.new(), d, {"visuals": false})
		for tw: SettlementCrowd.Town in crowd.towns:
			places += 1
			var t0 := Time.get_ticks_usec()
			var turns := crowd.turns_of(tw)
			var ms := float(Time.get_ticks_usec() - t0) / 1000.0
			again = again and turns == crowd.turns_of(tw) and turns.size() == (tw.cast["residents"] as Array).size()
			var at := {}
			for b: Dictionary in tw.rec["buildings"]:
				at[String(b["id"])] = b["pos"]
			var people: Array = []
			var homes := PackedVector2Array()
			var names: Array = []
			for r: Dictionary in tw.cast["residents"]:
				people.append([crowd._person_of(tw.rec, r), crowd._ctx_of(tw.rec, r)])
				homes.append(at.get(String(r["home"]), Vector2.ZERO))
				names.append(String(r["id"]))
			var flat := PackedInt32Array()
			flat.resize(turns.size())
			var was := _twins(people, homes, flat, names)
			var now := _twins(people, homes, turns, names)
			print("  seed %d %s (%s): %d people, %d pairs of neighbours, alike %d -> %d, %.1f ms" % [s, tw.rec["id"], tw.rec.get("culture", ""), turns.size(), now[0], was[1], now[1], ms])
			pairs += now[0]
			before += was[1]
			after += now[1]
			who.append_array(now[2])
			folk_n += turns.size()
			for i in turns.size():
				kept += int(turns[i] == 0)
				if turns[i] != 0 and i % 5 == 0:
					var a := NpcAssembler.look_for(people[i][0], people[i][1])
					var b := NpcAssembler.look_for((people[i][0] as Dictionary).merged({"turn": turns[i]}), people[i][1])
					same_face = same_face and a.slots == b.slots and a.face == b.face and a.body == b.body
		crowd.teardown()
		crowd.free()
	_ok("PL1", after == 0 and pairs > 0, "%d pairs of neighbours in %d places: %d alike" % [pairs, places, after], "; ".join(who.slice(0, 8)))
	_ok("PL1", before > 0, "without a turn %d of them are" % before)
	_ok("PL3", again, "the same place gives the same turns again")
	_ok("PL3", same_face, "a turn changes neither face, hair nor build")
	_ok("PL4", kept * 2 > folk_n, "%d of %d keep the clothes they drew" % [kept, folk_n])
	print("test_place_looks: %d/%d passed" % [_n - _bad, _n])
	quit(0 if _bad == 0 else 1)

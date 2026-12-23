extends SceneTree
## Cloud DB "kinds and sizes" (docs/cloud/db/KINDS.md): the twelve new kinds and the size bands, at plan level.
##   K0 25 kinds; each new kind has its entrance recipe, mood, puzzle weights, programme, names and text; every faction
##      row names species of data/monsters/species.json; SiteSize.lint is clean on the shipped data
##   K1 each new kind is reachable in the region: some POI tagged dungeon_entry maps to it (poi_kind), and over 400
##      region-like records (those POIs x their biome families) every new kind is planned at least once
##   K2 dens: a kind with a den share gives dens at tier 1 (and never above it), each one level of 2-3 rooms with no
##      stair link, lint clean; tiers 1-6 read as hold, hold, delve, delve, deep delve, deep delve
##   K3 the mouth line names the kind and the band for every band; the entrance piece of a den stands smaller than a
##      deep delve's, and the waymarks grow with the band
##   K4 each new kind plans at tiers 1-6 over 30 seeds lint clean with its own purposes in its rooms
##   K6 no boss's hall is laid out under 4.0 m high (25 kinds, tiers 1 to 6, the hand-made ones); F7 planted: one of 3.6 m
## Planted faults (each check fails on bad data): F1 a band without text, F2 a kind without a_name, F3 a den plan
## with 5 rooms (DEN_TOO_BIG), F4 a kind no region POI maps to, F5 a faction row naming a species that does not exist.
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_kinds.gd

const NEW := ["crypt", "dragon_roost", "beast_nest", "insect_hive", "oubliette", "smugglers_cove", "haunted_manor",
	"ice_cavern", "fey_hollow", "cult_shrine", "siege_tunnel", "vault_library"]
const POIS_REL := "biomes/_pois.json"

var _pass := 0
var _fail := 0


func _ok(id: String, ok: bool, what: String, got: String = "") -> void:
	print("  [%s] [%s] %s%s" % ["PASS" if ok else "FAIL", id, what, (" -- " + got) if got != "" else ""])
	if ok:
		_pass += 1
	else:
		_fail += 1


func _initialize() -> void:
	call_deferred("_run")


## Kinds a region can place: the POIs tagged dungeon_entry and the kinds their poi_kind rows name with weight > 0.
static func region_kinds(TH: Dictionary) -> Dictionary:
	var out := {}
	var v: Variant = DataRoot.load_json(POIS_REL)
	for p: Variant in (v as Dictionary).get("pois", []) if v is Dictionary else []:
		if not (p is Dictionary) or not ((p as Dictionary).get("tags", []) as Array).has("dungeon_entry"):
			continue
		var w: Dictionary = (TH.get("poi_kind", {}) as Dictionary).get(String(p.id), {})
		for k: String in w.keys():
			if float(w[k]) > 0.0:
				out[k] = true
	return out


const BOSS_H_MIN := 4.0

## How high each hall of a plan is, floor to roof, in metres, where a boss's pack stands.
static func boss_halls(p: Dictionary) -> Array:
	var out: Array = []
	for pk: Dictionary in (p.get("occupants", {}) as Dictionary).get("packs", []):
		if String(pk.get("role", "")) != "boss":
			continue
		var r: Dictionary = ((p.levels[int(pk.level)] as Dictionary).rooms as Dictionary).get(String(pk.room), {})
		if not r.is_empty():
			out.append(float((r.hi as Vector3i).y - int(r.floor_y)) / 16.0)
	return out


static func missing_species(TH: Dictionary, species: Dictionary) -> Array:
	var bad: Array = []
	for f: String in (TH.factions as Dictionary).keys():
		var F: Dictionary = TH.factions[f]
		var rows: Array = [F]
		for sw: Variant in (F.get("biome_swap", {}) as Dictionary).values():
			rows.append(sw)
		for r: Dictionary in rows:
			for role: String in ["guard", "lair", "boss"]:
				for s: Variant in r.get(role, []):
					if not species.has(String(s)):
						bad.append("%s.%s:%s" % [f, role, String(s)])
		if F.has("live") and not species.has(String(F.live)):
			bad.append("%s.live:%s" % [f, String(F.live)])
	return bad


func _run() -> void:
	print("=== DB KINDS AND SIZES ===")
	var RU := SiteDungeonPlanner.rules()
	var TH := SiteDungeonPlanner.theme_kinds()
	var T := SiteDungeonStory.text()
	var knobs := DungeonRoster.resolve_knobs({"dungeon.depth": [1, 6]})
	var kinds: Dictionary = TH.kinds
	# K0
	var ED := SiteDungeonEntrance.data()
	var moods: Variant = ThemeData.load_json("dungeons/moods.json")
	var puzzles: Variant = ThemeData.load_json("dungeons/puzzles.json")
	var lib := RoomBlueprints.library()
	var miss: Array = []
	for k: String in NEW:
		if not kinds.has(k):
			miss.append("kind:" + k)
			continue
		if not (ED.entrances as Dictionary).has(String(kinds[k].entrance)):
			miss.append("entrance:" + k)
		if not ((moods as Dictionary).get("kinds", {}) as Dictionary).has(k):
			miss.append("mood:" + k)
		if not ((puzzles as Dictionary).get("kind_weights", {}) as Dictionary).has(k):
			miss.append("puzzles:" + k)
		if not ((lib.get("programmes", {}) as Dictionary).has(k)):
			miss.append("programme:" + k)
	miss.append_array(SiteDungeonStory.lint(TH, T))
	var sp_v: Variant = DataRoot.load_json("monsters/species.json")
	var species: Dictionary = ((sp_v as Dictionary).get("species", sp_v)) as Dictionary
	miss.append_array(missing_species(TH, species))
	miss.append_array(SiteSize.lint(RU, TH, T))
	_ok("K0", kinds.size() == 25 and miss.is_empty(), "25 kinds; the twelve new ones have entrance, mood, puzzles, programme, text, real species; size text clean",
		"%d kinds, missing %s" % [kinds.size(), str(miss.slice(0, 6))])
	# K1 reachable in a region
	var rk := region_kinds(TH)
	var unreached: Array = []
	for k: String in NEW:
		if not rk.has(k):
			unreached.append(k)
	var seen := {}
	var pois: Array = []
	var v: Variant = DataRoot.load_json(POIS_REL)
	for p: Variant in (v as Dictionary).get("pois", []):
		if p is Dictionary and ((p as Dictionary).get("tags", []) as Array).has("dungeon_entry"):
			pois.append(String(p.id))
	pois.sort()
	var fams := ["temperate", "cold", "coastal", "wetland", "volcanic", "arid", "dark", "arcane", "highland", "tropical"]
	for s in 440:
		var r := SiteDungeonRecord.from_dict({site_id = "r%d" % s, seed = 3000 + s * 13, poi = String(pois[s % pois.size()]),
			tier = 1 + s % 3, family = String(fams[(s / pois.size()) % fams.size()])})
		var R := SiteRng.new(int(r.seed), 0x51D3)
		seen[SiteDungeonPlanner.choose_kind(r, String(r.family), TH, R.fork(SiteDungeonPlanner.K_KIND))] = true
	var never: Array = []
	for k: String in NEW:
		if not seen.has(k):
			never.append(k)
	_ok("K1", unreached.is_empty() and never.is_empty(), "every new kind is placed by a region dungeon POI and turns up over 440 region-like sites",
		"unmapped %s, never planned %s; %d kinds seen" % [str(unreached), str(never), seen.size()])
	# K2 dens and bands
	var dens := 0
	var den_bad: Array = []
	var den_above := 0
	for k: String in kinds.keys():
		var share := float(((kinds[k] as Dictionary).get("sizes", {}) as Dictionary).get("den", 0.0))
		for s in 30:
			for tier in [1, 2]:
				var p := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "n%d" % s, seed = 800 + s * 37, kind = k, tier = tier, biome = "mixed_forest"}), knobs, RU, TH)
				if String(p.size) != "den":
					continue
				if tier > 1 or share <= 0.0:
					den_above += 1
				dens += 1
				var links := 0
				for l: Dictionary in p.links:
					if String(l.kind) != "surface" and not bool(l.get("shortcut", false)):
						links += 1
				var lint := SiteDungeonLint.lint(p, RU)
				if (p.levels as Array).size() != 1 or int(p.stats.rooms) < 2 or int(p.stats.rooms) > 3 or links > 0 or not bool(lint.ok):
					den_bad.append("%s s%d: %d rooms %d levels %s" % [k, s, int(p.stats.rooms), (p.levels as Array).size(), str(lint.violations)])
	var bands := []
	for t in range(1, 7):
		bands.append(SiteSize.band_of_tier(RU, t))
	_ok("K2", dens >= 40 and den_bad.is_empty() and den_above == 0 and bands == ["hold", "hold", "delve", "delve", "deep_delve", "deep_delve"],
		"dens at tier 1 only, 2-3 rooms on one level, no stair, lint clean; tiers read as named bands",
		"%d dens, bad %s, above tier 1 %d, bands %s" % [dens, str(den_bad.slice(0, 2)), den_above, str(bands)])
	# K3 legible from outside
	var lines: Array = []
	var line_bad: Array = []
	for b: String in ["den", "hold", "delve", "deep_delve"]:
		var rec := SiteDungeonRecord.from_dict({site_id = "m", seed = 4711, kind = "ice_cavern", tier = 1 if b in ["den", "hold"] else (3 if b == "delve" else 5), biome = "glacier"})
		rec["size"] = b
		var p := SiteDungeonPlanner.plan(rec, knobs, RU, TH)
		var ml := SiteSize.mouth_line(p)
		lines.append(ml)
		var bname := String(((T.sizes as Dictionary)[b] as Dictionary).name)
		if not ml.contains(String(T.kinds.ice_cavern.a_name)) or not ml.contains(bname) or ml.contains("{"):
			line_bad.append(ml)
	var den_p := SiteDungeonPlanner.plan(_forced("beast_nest", 5, 1, "den"), knobs, RU, TH)
	var deep_p := SiteDungeonPlanner.plan(_forced("beast_nest", 5, 5, ""), knobs, RU, TH)
	var e_den := SiteDungeonEntrance.build(den_p)
	var e_deep := SiteDungeonEntrance.build(deep_p)
	var bigger := not e_den.is_empty() and not e_deep.is_empty() and float(e_den.scale) < float(e_deep.scale) and int(e_den.marks) < int(e_deep.marks)
	_ok("K3", line_bad.is_empty() and bigger, "the mouth line names kind and band; a den's entrance stands smaller with fewer waymarks than a deep delve's",
		"%s | scale %.2f vs %.2f, marks %d vs %d" % [str(lines.slice(0, 2)), float(e_den.get("scale", 0)), float(e_deep.get("scale", 0)), int(e_den.get("marks", -1)), int(e_deep.get("marks", -1))])
	# K4 each new kind plans clean at every tier, with its own purposes
	for k: String in NEW:
		var bad := 0
		var first := ""
		var own := 0
		var all := 0
		var table := {}
		for role: String in (kinds[k].purposes as Dictionary).keys():
			for pp: Variant in kinds[k].purposes[role]:
				table[String(pp)] = true
		for s in 30:
			var p := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "k%d" % s, seed = 9100 + s * 7919, kind = k, tier = 1 + s % 6, biome = "mixed_forest"}), knobs, RU, TH)
			var l := SiteDungeonLint.lint(p, RU)
			if not bool(l.ok):
				bad += 1
				if first == "":
					first = str((l.violations as Array).slice(0, 3))
			for L: Dictionary in p.levels:
				if String(L.kind) != k:
					continue
				for r: Dictionary in (L.rooms as Dictionary).values():
					all += 1
					if table.has(String(r.purpose)):
						own += 1
		_ok("K4:%s" % k, bad == 0 and own == all and all > 0, "30 seeds x tiers 1-6 lint clean, every room of its own levels has one of its purposes", first if bad > 0 else "%d rooms" % all)
	# K5: no dragon below its least tier, and nobody else's draw is touched by the rule
	var free_th: Dictionary = TH.duplicate(true)
	(free_th.kinds.dragon_roost as Dictionary).erase("tier_min")
	var roosts := {}                       # [tier, ruled] -> how many of 400 lava tubes are roosts
	var other := 0
	for tier5: int in [1, 4]:
		for sd5 in 400:
			var r5 := SiteDungeonRecord.from_dict({site_id = "k5", seed = 9000 + sd5, poi = "lava_tube", tier = tier5, biome = "ashlands"})
			var ruled := SiteDungeonPlanner.choose_kind(r5, "volcanic", TH, SiteRng.new(9000 + sd5, 0x51D3))
			var free := SiteDungeonPlanner.choose_kind(r5, "volcanic", free_th, SiteRng.new(9000 + sd5, 0x51D3))
			roosts[[tier5, true]] = int(roosts.get([tier5, true], 0)) + int(ruled == "dragon_roost")
			roosts[[tier5, false]] = int(roosts.get([tier5, false], 0)) + int(free == "dragon_roost")
			other += int(ruled != free and free != "dragon_roost")
	_ok("K5", int(roosts[[1, true]]) == 0 and int(roosts[[4, true]]) > 0 and other == 0, "no dragon at tier 1 (%d of 400 lava tubes; tier 4: %d), no other site's kind moved (%d)" % [int(roosts[[1, true]]), int(roosts[[4, true]]), other])
	_ok("F6", int(roosts[[1, false]]) > 0, "planted: without the rule %d of 400 tier 1 lava tubes hold a dragon" % int(roosts[[1, false]]))
	# K6: no boss hall under 4.0 m, wherever a boss is planned
	var low: Array = []
	var halls := 0
	var least := INF
	for k6: String in (TH.kinds as Dictionary).keys():
		for s6 in 8:
			for t6 in range(1, 7):
				var p6 := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "h%d" % s6, seed = 40 + s6 * 977, kind = k6, tier = t6, biome = "mixed_forest"}), knobs, RU, TH)
				var h6 := boss_halls(p6)
				halls += h6.size()
				for h: float in h6:
					least = minf(least, h)
					if h < BOSS_H_MIN:
						low.append("%s t%d %.2f m" % [k6, t6, h])
	for pid: String in SitePreset.ids():
		var pp6 := SitePreset.plan({site_id = pid, seed = 4242, preset = pid, biome = "mixed_forest"}, knobs, RU, TH)
		for h: float in boss_halls(pp6):
			halls += 1
			least = minf(least, h)
			if h < BOSS_H_MIN:
				low.append("%s %.2f m" % [pid, h])
	_ok("K6", halls > 1000 and low.is_empty() and BOSS_H_MIN == float((DbBossBook.rules().get("arena", {}) as Dictionary).get("boss_h_min_m", 0.0)) and DungeonSpace.BOSS_H == int(BOSS_H_MIN * 16.0),
		"every boss hall is at least 4.0 m high (%d halls, 25 kinds, tiers 1 to 6; the lowest %.2f m)" % [halls, least], "" if low.is_empty() else "%d low: %s" % [low.size(), str(low.slice(0, 6))])
	var sunk: Dictionary = SiteDungeonPlanner.plan(_forced("crypt", 5, 1, "den"), knobs, RU, TH).duplicate(true)
	for L6: Dictionary in sunk.levels:
		for r6: Dictionary in (L6.rooms as Dictionary).values():
			r6["hi"] = Vector3i((r6.hi as Vector3i).x, int(r6.floor_y) + 58, (r6.hi as Vector3i).z)
	_ok("F7", boss_halls(sunk).any(func(h: float) -> bool: return h < BOSS_H_MIN), "planted: the hag's old hall of 3.6 m is caught")
	# planted faults
	var T2: Dictionary = T.duplicate(true)
	(T2.sizes as Dictionary).erase("delve")
	_ok("F1", not SiteSize.lint(RU, TH, T2).is_empty(), "planted: a band without text is caught")
	var T3: Dictionary = T.duplicate(true)
	(T3.kinds.crypt as Dictionary).erase("a_name")
	_ok("F2", SiteSize.lint(RU, TH, T3).has("a_name:crypt"), "planted: a kind without a_name is caught")
	var big := SiteDungeonPlanner.plan(_forced("cave", 77, 2, ""), knobs, RU, TH)
	big["size"] = "den"
	_ok("F3", str(SiteDungeonLint.lint(big, RU).violations).contains("DEN_TOO_BIG"), "planted: a 'den' of many rooms fails the lint (DEN_TOO_BIG)")
	var TH2: Dictionary = TH.duplicate(true)
	for poi: String in (TH2.poi_kind as Dictionary).keys():
		(TH2.poi_kind[poi] as Dictionary).erase("oubliette")
	_ok("F4", not region_kinds(TH2).has("oubliette"), "planted: a kind no region POI maps to is caught")
	var TH3: Dictionary = TH.duplicate(true)
	(TH3.factions.swarm.guard as Array).append("no_such_beast")
	_ok("F5", missing_species(TH3, species).has("swarm.guard:no_such_beast"), "planted: a faction naming a missing species is caught")
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_pass, _pass + _fail, _fail])
	quit(1 if _fail > 0 else 0)


func _forced(kind: String, seed: int, tier: int, size: String) -> Dictionary:
	var r := SiteDungeonRecord.from_dict({site_id = "f", seed = seed, kind = kind, tier = tier, biome = "mixed_forest"})
	if size != "":
		r["size"] = size
	return r

extends SceneTree
## Does one place play like the next? (the lead's order of 31 December). The dungeons of one world as a new journey meets them, nearest to
## the start first: one row each of what makes a visit, and for every two neighbours in how many columns they say the same.
##   why     the errand's reason        who    who lives there        alone  what he does there and nowhere else (own thing, moment)
##   riddles their families             course how the rooms hang together        size rooms, levels, minutes        hard tier
##   home    what he brings home        end    the lord, how else it can end, the way out
## Built from the plans, as the planner of today makes them for that world: what a man thinks of it says only a play.
## --kinds: instead one row a kind of place, over twenty plans.
## godot --headless --path game --script res://world/dungeons/db/tools/run_db_ten.gd -- [--world=1] [--n=10] [--worlds=1,2,3 (counts only)]

const COLS := ["why", "who", "alone", "riddles", "course", "size", "hard", "home", "end"]


func _initialize() -> void:
	_run.call_deferred()


static func _arg(name: String, def := "") -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % name):
			return a.substr(name.length() + 3)
	return def


## One row a kind of place, from SEEDS plans over tiers 1 to 5: for whoever lays out places and asks what is there already (DUNGEONS_TABLE.md).
func _kinds() -> void:
	const SEEDS := 20
	var knobs := DungeonRoster.resolve_knobs({})
	for kind: String in SiteDungeonPlanner.theme_kinds().kinds:
		var got := {}
		for s in SEEDS:
			var p := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "k%d" % s, seed = 500 + s * 131, kind = kind, tier = 1 + s % 5, biome = "mixed_forest"}), knobs)
			var w := row(p, {}, 0.0)
			for f: Array in [["lord", w.key.end[0]], ["shape", w.key.course[0]], ["style", String(p.style)], ["size", w.key.size], ["moment", w.alone[1]], ["out", w.end[3]], ["ending", str(w.end[2])],
					["levels", str((p.levels as Array).size())]]:
				var c: Dictionary = got.get_or_add(f[0], {})
				c[f[1]] = int(c.get(f[1], 0)) + 1
			for list: Array in [["riddles", w.riddles], ["home", w.home.keys()], ["own", [w.alone[0]]]]:
				var d: Dictionary = got.get_or_add(list[0], {})
				for x: Variant in list[1]:
					d[String(x)] = int(d.get(String(x), 0)) + 1
			var rooms: Array = got.get_or_add("rooms", [])
			rooms.append(int(String(w.size).get_slice(" ", 0)))
		print("TEN_KIND " + JSON.stringify({kind = kind, got = got}))


func _run() -> void:
	if OS.get_cmdline_user_args().has("--kinds"):
		_kinds()
		quit(0)
		return
	var worlds: Array = Array(_arg("worlds", _arg("world", "1")).split(","))
	var loud := worlds.size() == 1
	var pairs := {}
	for w: String in worlds:
		var rows := ten(int(w), int(_arg("n", "10")))
		for i in rows.size():
			if loud:
				print("TEN_ROW " + JSON.stringify(rows[i]))
			if i > 0:
				var same := alike(rows[i - 1], rows[i])
				print("TEN_PAIR world %s: %s, %s: %d of %d the same: %s" % [w, rows[i - 1].name, rows[i].name, same.size(), COLS.size(), ", ".join(PackedStringArray(same))])
				for c: String in same:
					pairs[c] = int(pairs.get(c, 0)) + 1
				pairs["of"] = int(pairs.get("of", 0)) + 1
				if same.size() * 2 > COLS.size():
					pairs["twins"] = int(pairs.get("twins", 0)) + 1
		# what he meets twice in one world, wherever on the road it lies: the lord, and what a kind always brings (its moment, its other end, its way out)
		for what: String in ["lord", "kind"]:
			var by := {}
			for i in rows.size():
				(by.get_or_add(String(rows[i].key.end[0]) if what == "lord" else String(rows[i].kind), []) as Array).append(i + 1)
			for id: String in by:
				if (by[id] as Array).size() > 1:
					print("TEN_TWICE world %s: %s %s at the places %s on the road" % [w, what, id, str(by[id])])
					pairs[what + "_twice"] = int(pairs.get(what + "_twice", 0)) + 1
	print("TEN_SUM " + JSON.stringify(pairs))
	quit(0)


## The columns in which two places say the same. `key` holds of each column what is compared (the words are for the reader).
static func alike(a: Dictionary, b: Dictionary) -> Array:
	return COLS.filter(func(c: String) -> bool: return a.key[c] == b.key[c])


static func ten(world: int, n: int) -> Array:
	var plan := RegionDesign.make_plan(world, [], 0, {})
	plan["country_rev"] = int(_arg("country", str(RegionSwitch.NEW_JOURNEYS)))      # (--country=5: with the second lords)
	var r := SiteDungeonRoster.from_region_plan(plan, DungeonRoster.resolve_knobs({}))
	var at := {}
	for s: Dictionary in plan.sites:
		at[String(s.id)] = (s.pos as Vector2).length()
	var ids: Array = (r.plans_by_site_id as Dictionary).keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return float(at.get(a, INF)) < float(at.get(b, INF)))
	return ids.slice(0, n).map(func(id: String) -> Dictionary: return row(r.plans_by_site_id[id], r.near_by_site_id.get(id, {}), float(at.get(id, 0.0))))


static func row(p: Dictionary, near: Dictionary, far: float) -> Dictionary:
	var M: Dictionary = p.mission
	var card := DbBossBook.card(p, near)
	var own := SiteOwnThings.of(p)
	var fams: Array = ((SiteLive.site(p).puzzles as Dictionary).get("puzzles", []) as Array).map(func(z: Dictionary) -> String: return String(z.family))
	fams.sort()
	var kinds := {}
	for w: Dictionary in M.get("rewards", []):
		kinds[String(w.kind)] = int(kinds.get(String(w.kind), 0)) + 1
	var rooms := 0
	for l: Dictionary in p.levels:
		rooms += (l.rooms as Dictionary).size()
	var course := _course(p)
	var ends: Array = ((card.get("def", {}) as Dictionary).get("endings", []) as Array).map(func(e: Dictionary) -> String: return String(e.get("id", ""))) if not card.is_empty() else []
	var moment := String((M.get("moment", {}) as Dictionary).get("type", "-"))
	var out := String((M.get("way_out", {}) as Dictionary).get("type", "-"))
	var laid := String(p.get("preset", ""))
	return {
		name = SiteDungeonStory.title_name(p, near), site = String(p.site_id), kind = String(p.kind), laid = laid, far_m = roundi(far),
		why = SiteDungeonStory.journal(p, "open", near), who = String(p.faction), alone = [own.get("id", "-"), moment], riddles = fams, course = course.words,
		size = "%d rooms, %d levels, %s min" % [rooms, (p.levels as Array).size(), str(SiteSize.minutes(p))], hard = int(p.tier), home = kinds,
		end = [String(card.get("name", "-")), String((M.get("choice", {}) as Dictionary).get("type", "-")), ends, out],
		key = {why = String((p.get("story", {}) as Dictionary).get("reason", "")), who = String(p.faction), alone = [own.get("id", "-"), moment] if laid == "" else [laid], riddles = fams,
			course = course.key, size = SiteSize.band(p), hard = int(p.tier), home = kinds.keys(), end = [String((card.get("def", {}) as Dictionary).get("id", "-")), out]}}


## How the rooms hang together on the ways a man walks: a line, a tree (a trunk with dead ends) or rings, and down how many floors.
static func _course(p: Dictionary) -> Dictionary:
	var rings := 0
	var dead := 0
	var rooms := 0
	for l: Dictionary in p.levels:
		var deg := {}
		var edges := 0
		for e: Dictionary in _edges(l):
			edges += 1
			for k: String in ["a", "b"]:
				deg[String(e[k])] = int(deg.get(String(e[k]), 0)) + 1
		var n: int = (l.rooms as Dictionary).size()
		rooms += n
		rings += maxi(0, edges - n + 1)
		for id: String in deg:
			dead += int(int(deg[id]) == 1)
	var spine: int = (p.mission.get("spine", []) as Array).size()
	var shape := "rings" if rings >= 2 else ("one ring" if rings == 1 else ("line" if dead <= 2 * (p.levels as Array).size() else "tree"))
	return {key = [shape, (p.levels as Array).size()], words = "%s: %d rings, %d dead ends, %d of %d rooms on the way to the lord" % [shape, rings, dead, spine, rooms]}


static func _edges(l: Dictionary) -> Array:
	var e: Variant = l.get("edges", [])
	return (e as Dictionary).values() if e is Dictionary else e as Array

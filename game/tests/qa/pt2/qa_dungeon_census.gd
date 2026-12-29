extends SceneTree
## QA, rows 5 and 6, no world and no player: what the region puts behind its mouths over many journey seeds (kind, size,
## tier, boss, the surface's name against the place's own), what the mouth would say of the danger, and which puzzles on
## the way in or guarding its lock do not yield to the interact key (the only verb a player has: ValleySiteDungeons.use_point
## looks, then strikes where the puzzle has a `force` way; there is no puzzle panel).
##   ... --script res://tests/qa/pt2/qa_dungeon_census.gd -- --seeds=12

const D := preload("res://world/region/region_design.gd")


func _initialize() -> void:
	_run.call_deferred()


## Puzzles of `plan`: [{id, family, force, main, holds: the lock it guards}].
func _puzzles(plan: Dictionary) -> Array:
	var out: Array = []
	for pz: Dictionary in (SiteLive.site(plan).puzzles as Dictionary).get("puzzles", []):
		var o: Dictionary = pz.get("opens", {})
		var lock := String(o.get("lock", ""))
		out.append({id = String(pz.get("authored", pz.id)), family = String(pz.family), force = (pz.alts as Dictionary).has("force"), main = bool(pz.main),
			holds = lock if lock != "" and SitePreset.guard_of(plan, lock) != "" else ""})
	return out


func _row(plan: Dictionary) -> Dictionary:
	var r := DelveDanger.reading(plan, {id = "wayfarer", is_default = true, danger_k = 1.0}, 1, 0, "")
	var pz := _puzzles(plan)
	return {kind = String(plan.kind), size = SiteSize.band(plan), tier = int(plan.tier), danger = float(plan.get("danger", 0.0)), says = String(r.danger_line), ratio = float(r.ratio),
		boss = String(DbBossBook.pick(plan).get("id", "(none)")), body = String(DbBossBook.boss_pack(plan).get("species", "")), preset = String(plan.get("preset", "")),
		shut = pz.filter(func(z: Dictionary) -> bool: return not bool(z.force) and String(z.holds) != "").map(func(z: Dictionary) -> String: return "%s (%s)" % [z.id, z.family]),
		dumb = pz.filter(func(z: Dictionary) -> bool: return not bool(z.force)).size(), puzzles = pz.size()}


func _run() -> void:
	var seeds := 12
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--dump="):               # --dump=seed:slot  the plan of one site: its ways, locks, secrets
			var q := a.trim_prefix("--dump=").split(":")
			var b0 := ValleyLandscapeBuilder.new()
			b0.prepare(int(q[0]))
			var d0 := RegionDesign.new()
			d0.setup(b0, int(q[0]), D.make_plan(int(q[0]), [], 0, {}), true)
			var r0 := SiteDungeonRoster.from_region_plan(d0.plan, DungeonRoster.resolve_knobs({}), {}, {})
			for id: Variant in (r0.slots_by_site_id as Dictionary).keys():
				if int(r0.slots_by_site_id[id]) != int(q[1]):
					continue
				var pl: Dictionary = r0.plans_by_site_id[id]
				for L: Dictionary in pl.levels:
					for e: Dictionary in L.edges:
						print("DUMP edge %s %s-%s %s" % [e.id, e.a, e.b, e.kind])
				print("DUMP locks %s" % JSON.stringify(pl.mission.get("locks", [])))
				print("DUMP secrets %s" % JSON.stringify(pl.mission.get("secrets", [])))
				print("DUMP links %s" % JSON.stringify(pl.links))
				print("DUMP boss %s spine %s" % [JSON.stringify(pl.mission.get("boss", {})), str(pl.mission.get("spine", []))])
				print("DUMP puzzles %s" % JSON.stringify(_puzzles(pl)))
			quit(0)
			return
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--seeds="):
			seeds = int(a.trim_prefix("--seeds="))
	for id: String in SitePreset.ids():
		var doc := SitePreset.doc(id)
		var rec := SiteDungeonRecord.from_dict({site_id = "qa_" + id, seed = 1, kind = String(doc.kind), tier = int(doc.tier), preset = id})
		rec["preset"] = id
		var plan := SiteDungeonPlanner.plan(rec, DungeonRoster.resolve_knobs({}))
		print("CENSUS_PRESET %s %s | %s" % [id, JSON.stringify(_row(plan)), JSON.stringify(_puzzles(plan))])
	var kinds := {}
	var bosses := {}
	for s in range(1, seeds + 1):
		var bel := ValleyLandscapeBuilder.new()
		bel.prepare(s)
		var d := RegionDesign.new()
		d.setup(bel, s, D.make_plan(s, [], 0, {}), true)
		var ro := SiteDungeonRoster.from_region_plan(d.plan, DungeonRoster.resolve_knobs({}), {}, {})
		for e: Dictionary in d.entrances:
			for id: Variant in (ro.slots_by_site_id as Dictionary).keys():
				if int(ro.slots_by_site_id[id]) != int(e.slot):
					continue
				var plan: Dictionary = (ro.plans_by_site_id as Dictionary).get(id, {})
				if plan.is_empty():
					print("CENSUS_SITE seed %d slot %d EMPTY PLAN" % [s, int(e.slot)])
					continue
				var row := _row(plan)
				row["surface"] = SettlementEntrances.site_name(e)
				row["inside"] = SiteDungeonStory.title_name(plan, (ro.get("near_by_site_id", {}) as Dictionary).get(id, {}))
				row["km"] = snappedf((e.pos as Vector2).length() / 1000.0, 0.1)
				kinds[row.kind] = int(kinds.get(row.kind, 0)) + 1
				bosses[row.boss] = int(bosses.get(row.boss, 0)) + 1
				print("CENSUS_SITE seed %d slot %d %s" % [s, int(e.slot), JSON.stringify(row)])
	print("CENSUS_KINDS %d %s" % [kinds.size(), JSON.stringify(kinds)])
	print("CENSUS_BOSSES %d %s" % [bosses.size(), JSON.stringify(bosses)])
	quit(0)

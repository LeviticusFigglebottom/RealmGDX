extends SceneTree
## Lane creatures: what a player meets of every species today, printed as one JSON line a species (docs/prod/creatures/ROSTER.md
## is written from it). Counts the site dungeons' own plans over many seeds, and says what draws each species.
##   godot --headless --path game --script res://tools/creatures/roster_probe.gd [-- plans=60]

func _initialize() -> void:
	var plans := 60
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("plans="):
			plans = int(a.substr(6))
	var md := MonsterData.new()
	md.load_all()
	var rb := MonsterRigBuilder.new(MonsterPalette.new())
	var met := {}
	var kinds := SiteDungeonPlanner.theme_kinds()
	var fac: Dictionary = kinds.get("factions", {})
	for f: Variant in fac:
		for role: String in ["guard", "lair", "boss"]:
			for s: Variant in (fac[f] as Dictionary).get(role, []):
				_put(met, String(s), "%s %s" % [f, role])
		for b: Variant in ((fac[f] as Dictionary).get("biome_swap", {}) as Dictionary):
			var sw: Dictionary = fac[f]["biome_swap"][b]
			for role2: Variant in sw:
				for s2: Variant in sw[role2]:
					_put(met, String(s2), "%s %s (%s)" % [f, role2, b])
	var ids := md.species.keys()
	ids.sort()
	for sid: Variant in ids:
		var rig := rb.build(String(sid), 1, &"none")
		print("ROSTER " + JSON.stringify({"id": sid, "resolves": bool(md.resolve_species(String(sid)).get("ok", false)), "old_rig": bool(rig.get("ok", false)),
			"creature": CreatureLibrary.has(String(DungeonBestiary.CREATURE_OF.get(String(sid), sid))), "dungeon": met.get(sid, [])}))
	quit(0)


static func _put(m: Dictionary, k: String, v: String) -> void:
	if not m.has(k):
		m[k] = []
	if not (m[k] as Array).has(v):
		(m[k] as Array).append(v)

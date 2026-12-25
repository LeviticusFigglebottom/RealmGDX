extends SceneTree
## QA AUDIT_11, point 3: every door locked with a key, behind every mouth of seeds 1 to seeds=N: on which level the lock is, on which its key,
## and so whether "It is locked. The key must be somewhere below." is true where he stands. No world, no player.
const D := preload("res://world/region/region_design.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var seeds := 8
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			seeds = int(a.trim_prefix("seeds="))
	var t := {"above": 0, "here": 0, "below": 0, "no_level": 0}
	for s in range(1, seeds + 1):
		var bel := ValleyLandscapeBuilder.new()
		bel.prepare(s)
		var d := RegionDesign.new()
		d.setup(bel, s, D.make_plan(s, [], 0, {}), true)
		var ro := SiteDungeonRoster.from_region_plan(d.plan, DungeonRoster.resolve_knobs({}), {}, {})
		for id: Variant in (ro.slots_by_site_id as Dictionary).keys():
			var plan: Dictionary = (ro.plans_by_site_id as Dictionary).get(id, {})
			if plan.is_empty():
				continue
			var row: Array = []
			for lk: Dictionary in (plan.get("mission", {}) as Dictionary).get("locks", []):
				if String(lk.get("kind", "key")) != "key":
					continue
				var kl := int(lk.get("key_level", -1))
				var ll := int(lk.get("level", 0))
				var w := "no_level" if kl < 0 else ("above" if kl < ll else ("below" if kl > ll else "here"))
				t[w] = int(t[w]) + 1
				row.append("%s: lock on %d, key on %d" % [lk.id, ll, kl])
			print("LOCKS seed %d slot %d %s, %s, %d levels: %s" % [s, int(ro.slots_by_site_id[id]), String(plan.kind), SiteSize.band(plan), (plan.levels as Array).size(), str(row)])
	print("LOCKS_TOTAL %s" % str(t))
	quit(0)

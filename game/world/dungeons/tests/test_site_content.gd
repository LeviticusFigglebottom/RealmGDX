extends SceneTree
## The floor of content under every dungeon (SiteContent, data/dungeons/content_floor.json), over every kind, every tier and
## many seeds, plans only:
##   SC1  no plan falls short of the floor of its size
##   SC2  the hand-made places stand on it too
##   SC3  every boss's hall is as high as its lord needs (kinds.json `boss_ceil`)
## Told: how many fall short, per kind and size, and of what. Plant (`-- --plant=bare`): plans without their side rooms' finds
## and secrets; SC1 must go red.
## godot --headless --path game --script res://world/dungeons/tests/test_site_content.gd -- [--seeds=12] [--kinds=a,b]

const TIERS := [["den", 1], ["hold", 1], ["hold", 2], ["delve", 3], ["delve", 4], ["deep_delve", 5], ["deep_delve", 6]]
var _p := 0
var _f := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", id, what])
	_p += int(ok)
	_f += int(not ok)


func _run() -> void:
	var seeds := 12
	var plant := ""
	var kinds: Array = (SiteDungeonPlanner.theme_kinds().kinds as Dictionary).keys()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seeds="):
			seeds = int(a.substr(8))
		elif a.begins_with("--kinds="):
			kinds = Array(a.substr(8).split(","))
		elif a.begins_with("--plant="):
			plant = a.substr(8)
	kinds.sort()
	var total := 0
	var short := 0
	var ms := 0.0
	var worst := 0.0
	var low: Array[String] = []
	var by_what := {}
	var knobs := DungeonRoster.resolve_knobs({})
	for kind: String in kinds:
		var cols: Array[String] = []
		for row: Array in TIERS:
			var fails := 0
			var why := {}
			var sum := {riddles = 0, hidden = 0, finds = 0, ways = 0}
			for s in seeds:
				var rec := SiteDungeonRecord.from_dict({site_id = "content_%s_%d" % [kind, s], seed = 100 + s * 7919, kind = kind, tier = row[1], size = row[0]})
				rec["size"] = row[0]
				var t0 := Time.get_ticks_usec()
				var p := SiteDungeonPlanner.plan(rec, knobs)
				var took := (Time.get_ticks_usec() - t0) / 1000.0
				ms += took
				worst = maxf(worst, took)
				if String(p.size) != String(row[0]):
					continue
				if plant == "bare":
					p.mission.secrets = []
					p.mission.rewards = []
				var br := SiteMission.room(p, String(p.mission.boss.room))
				var need := int((SiteDungeonPlanner.theme_kinds().kinds[kind] as Dictionary).get("boss_ceil", SiteLayouts.BOSS_CEIL))
				if (br.hi as Vector3i).y - (br.lo as Vector3i).y < need:
					low.append("%s %s %d: %d of %d" % [kind, row[0], s, (br.hi as Vector3i).y - (br.lo as Vector3i).y, need])
				var h := SiteContent.of(p)
				for k: String in sum:
					sum[k] += int(h[k])
				var l := SiteContent.lacks(p, h)
				total += 1
				fails += int(not l.is_empty())
				for x in l:
					var w := x.get_slice(" ", 0)
					why[w] = int(why.get(w, 0)) + 1
					by_what["%s %s" % [row[0], w]] = int(by_what.get("%s %s" % [row[0], w], 0)) + 1
			short += fails
			cols.append("%s%d %d/%d %s r%.1f h%.1f f%.1f w%.1f" % [row[0], row[1], fails, seeds, str(why).replace(" ", "").replace("\"", ""), sum.riddles / float(seeds), sum.hidden / float(seeds), sum.finds / float(seeds), sum.ways / float(seeds)])
		print("CONTENT %s | %s" % [kind, " | ".join(cols)])
	print("CONTENT lacking, by size: %s" % str(by_what))
	print("CONTENT a plan takes %.0f ms, the longest %.0f ms" % [ms / maxi(1, total), worst])
	_ok("SC1", total > 0 and short == 0, "%d of %d plans fall short" % [short, total])
	_ok("SC3", low.is_empty(), "%d halls too low: %s" % [low.size(), ", ".join(low.slice(0, 12))])
	var bad: Array[String] = []
	var n := 0
	for id: String in SitePreset.ids():
		var p2 := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = id, seed = 7, preset = id}), knobs)
		n += 1
		var l2 := SiteContent.lacks(p2)
		if not l2.is_empty():
			bad.append("%s (%s): %s" % [id, p2.size, ", ".join(l2)])
	_ok("SC2", n > 0 and bad.is_empty(), "%d hand-made; %s" % [n, "; ".join(bad)])
	print("SUMMARY test_site_content: %d passed, %d failed" % [_p, _f])
	quit(int(_f > 0))

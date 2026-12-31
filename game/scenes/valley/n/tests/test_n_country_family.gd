extends SceneTree
## Lane N: who may be courted in the country's towns, without a journey (docs/cloud/n/reach/country_family.md).
##   CF1 FREE     in the near country of each seed every village and town has somebody free (a hamlet of a few houses may have nobody); nobody under twenty, no husband and
##                no wife among them
##   CF2 WORDS    the town's words fill their names
## Planted: "couples" (nobody asks who is wed): CF1 finds them
##   godot --headless --path game --script res://scenes/valley/n/tests/test_n_country_family.gd [-- seeds=1,2,3]

const Cost := preload("res://world/region/tools/wide_cost.gd")

var passed := 0
var failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(c: bool, what: String, detail := "") -> void:
	passed += int(c)
	failed += int(not c)
	print("  [%s] %s%s" % ["PASS" if c else "FAIL", what, "" if detail == "" else " -- " + detail])


## [places without anybody free, faults, how many are free]
func _look(seeds: String) -> Array:
	var none := PackedStringArray()
	var wrong := PackedStringArray()
	var n := 0
	for sd in seeds.split(","):
		for rec: Dictionary in _recs(int(sd)):
			var cast := SettlementPeople.cast(rec, int(sd))
			var here := 0
			for r: Dictionary in cast["residents"]:
				if not ValleyFamily.free_to_wed(cast, r):
					continue
				here += 1
				var hh: Dictionary = (cast["households"] as Array).filter(func(h: Dictionary) -> bool: return String(h["id"]) == String(r["household"]))[0]
				if String(r["age_band"]) == "child" or int(r["age"]) < 20 or ((hh["members"] as Array).find(String(r["id"])) < 2 and not bool(r.get("lodger", false))):
					wrong.append("%s, %s of %d" % [r["name"], r["age_band"], int(r["age"])])
			n += here
			print("NOTE seed %s, %s (%s): %d of %d are free" % [sd, rec["name"], rec["tier"], here, (cast["residents"] as Array).size()])
			if here == 0 and String(rec["tier"]) != "hamlet":
				none.append("%s of seed %s" % [rec["name"], sd])
	return [none, wrong, n]


func _recs(sd: int) -> Array:
	var out := ((Cost.lay("old_empire", sd, 0) as Dictionary)["design"] as RegionDesign).settlement_recs.filter(func(r: Dictionary) -> bool: return int(r.get("settlement_id", 0)) != 0)
	return out


func _run() -> void:
	var seeds := "1,2,3"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			seeds = a.trim_prefix("seeds=")
	var got := _look(seeds)
	_ok((got[0] as PackedStringArray).is_empty() and (got[1] as PackedStringArray).is_empty() and int(got[2]) > 0, "CF1 every village and town has somebody free to be courted, none of them wed or too young", "%d free; without: %s; wrong: %s" % [got[2], ", ".join(got[0]), ", ".join(got[1])])
	ValleyFamily.planted = "couples"
	var bad := _look(seeds.get_slice(",", 0))
	ValleyFamily.planted = ""
	_ok(not (bad[1] as PackedStringArray).is_empty(), "CF1 planted: husbands and wives among them are found", "%d" % (bad[1] as PackedStringArray).size())
	var words := PackedStringArray()
	for k: Array in [["prompt_wedding_town", ["Draunbrook"]], ["notice_wed_town", ["A", "B", "Draunbrook"]], ["toast_wed_town", ["B", "B", "Draunbrook"]]]:
		var t := String(ValleyFamily.word(k[0]))
		if t == "" or t == k[0] or t.count("%s") != (k[1] as Array).size() or (t % k[1]).contains("%"):
			words.append(k[0])
	_ok(words.is_empty(), "CF2 the words of a town's wedding fill their names", ", ".join(words))
	print("SUMMARY %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)

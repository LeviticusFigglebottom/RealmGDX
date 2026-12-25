extends SceneTree
## How long the houses of the country's town and city take to grow, from nothing (run it with an empty user folder: XDG_DATA_HOME=<new dir>):
##   godot --headless --path game --script res://world/region/tools/town_kinds.gd -- seed=1 preset=old_empire [grow=20]
## The sites and house kinds of each, how many of those the home villages do not have, and the milliseconds `grow` of them take one after another.

const Cost := preload("res://world/region/tools/wide_cost.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		a[s.get_slice("=", 0)] = s.get_slice("=", 1)
	var got := Cost.lay(String(a.get("preset", "old_empire")), int(a.get("seed", "1")), 1)
	var d: RegionDesign = got["design"]
	var of := {}                          # place -> {sites, kinds: key -> part}
	for st: Dictionary in d.sites:
		var best := ""
		var best_d := 260.0
		for h: Dictionary in got["plan"]["hamlets"]:
			var hd := Vector2(h["pos"][0], h["pos"][1]).distance_to(st["pos"])
			if hd < best_d:
				best_d = hd
				best = "%s %s" % [h["id"], h.get("part", "")]
		if best == "":
			best = "elsewhere"
		var e: Dictionary = of.get_or_add(best, {"sites": 0, "kinds": {}})
		e["sites"] += 1
		for p: Dictionary in st["parts"]:
			e["kinds"][RegionSites.part_key(p)] = p
	var kit := RegionSites.new()
	for name: String in of:
		var kinds: Dictionary = of[name]["kinds"]
		var own := kinds.keys().filter(func(k: String) -> bool: return not of.keys().any(func(o: String) -> bool: return o != name and (of[o]["kinds"] as Dictionary).has(k)))
		print("KINDS %s: %d sites, %d kinds, %d nowhere else" % [name, of[name]["sites"], kinds.size(), own.size()])
		if not (name.ends_with("city") or name.ends_with("town")):
			continue
		own.sort()
		var n := mini(int(a.get("grow", "20")), own.size())
		var ms := PackedInt32Array()
		for i in n:
			var t := Time.get_ticks_msec()
			kit.prefab(kinds[own[i * own.size() / n]])
			ms.append(Time.get_ticks_msec() - t)
		var sum := 0
		for v in ms:
			sum += v
		var srt := ms.duplicate()
		srt.sort()
		if n > 0:
			print("GROW %s: %d kinds, mean %d ms, median %d, worst %d -> all %d would take %d s on one thread" % [name, n, sum / n, srt[n / 2], srt[-1], own.size(), sum / n * own.size() / 1000])
	quit(0)

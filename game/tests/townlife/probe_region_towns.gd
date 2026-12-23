extends SceneTree
## Probe (not a test): with REALM_REGION=1, the region's settlement records and what town life plans in each.
const TD := preload("res://tests/townlife/town_drive.gd")

func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()

func _run() -> void:
	var seed_v := 11
	var knobs := {}
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			seed_v = int(a.get_slice("=", 1))
		elif a.begins_with("k:"):
			var val := a.get_slice("=", 1)
			knobs[a.substr(2).get_slice("=", 0)] = int(val) if val.is_valid_int() else (float(val) if val.is_valid_float() else val)
	var D = TD.new(self, "probe_%d" % seed_v)
	var j: Dictionary = await D.boot("", seed_v, knobs)
	var v: LivingValley = D.v
	print("BOOT ", j)
	var d := SettlementServices.design_of(v)
	if d == null:
		print("NO DESIGN")
		quit(1)
		return
	var p: Vector3 = v.player_actor.global_position
	print("player at ", p, " place ", v.session.call("settlement_name"))
	var tl: TownLife = ValleyLife.of(v).provider("townlife") as TownLife
	for t: Dictionary in tl.towns(v):
		var tw: Dictionary = t["town"]
		var kinds: Array = []
		for b: Dictionary in (t["businesses"] as Array):
			kinds.append("%s(%s)" % [b["kind"], b["keeper"]])
		print("TOWN %s %s tier=%s w=%s cult=%s fam=%s trades=%s facts=%s crises=%s nb=%d" % [tw["sid"], tw["name"], tw["tier"], tw["wealth"], tw["culture"], tw["family"], tw["trades"], (tw["facts"] as Dictionary).keys().filter(func(k): return tw["facts"][k]), tw.get("crises", []), (tw["buildings"] as Array).size()])
		print("   ", kinds)
		if tw.has("identity"):
			print("   ID ", tw["identity"])
			for l: String in TownIdentity.about(tw, tl.towns(v), 0, false):
				print("   > ", l)
	for r: Dictionary in d.settlement_recs:
		var types := {}
		for b: Dictionary in r["buildings"]:
			var k := "%s/%s" % [b.get("type", ""), b.get("role", "")]
			types[k] = int(types.get(k, 0)) + 1
		var pos: Vector2 = r["pos"]
		print("REC %s %s tier=%s cult=%s w=%s trade=%s dist=%.0f plan=%s walls=%s districts=%s" % [r["hamlet_id"], r["name"], r.get("tier", "-"), r["culture"], r["wealth"], r["trade"], Vector2(p.x, p.z).distance_to(pos), (r.get("plan", {}) as Dictionary).get("kind_id", "-"), str(r.get("walls", "-")).left(80), str(r.get("districts", "-")).left(120)])
		print("   ", types)
		var kept := {}
		for t2: Dictionary in tl.towns(v):
			if String((t2["town"] as Dictionary)["sid"]) == "s%d" % int(r.get("settlement_id", 0)):
				for b2: Dictionary in (t2["businesses"] as Array):
					kept[String(b2["building_id"])] = String(b2["kind"])
		var empty: Array = []
		for b3: Dictionary in r["buildings"]:
			if String(b3.get("role", "")) in ["work", "inn", "landmark"] and not kept.has(String(b3["id"])):
				empty.append("%s/%s" % [b3.get("type", ""), b3.get("role", "")])
		empty.sort()
		print("EMPTY %s %s %s kept %d empty %d %s" % [r["name"], r.get("tier", "-"), r["culture"], kept.size(), empty.size(), str(empty)])
	D.finish()
	await D.frames(4)
	quit(0)

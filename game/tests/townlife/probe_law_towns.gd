extends SceneTree
## Tool (cloud X roles), not a test: what the generated towns of a country have for the law and for homes.
const TD := preload("res://tests/townlife/town_drive.gd")


func _initialize() -> void:
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _run() -> void:
	var d := TD.new(self, "probe_law")
	await d.boot("", 5, TD.COUNTRY)
	var v: LivingValley = d.v
	var tl := ValleyLife.of(v).provider("townlife") as TownLife
	var ch: Object = v.session.chronicle
	print("P home ", v.session.active_settlement_id, " ", v.session.settlement_name(), " realm ", ch.call(&"settlement", v.session.active_settlement_id) if ch.has_method(&"settlement") else "?")
	for r: Dictionary in SettlementServices.design_of(v).settlement_recs:
		var kinds := {}
		for b: Dictionary in r["buildings"]:
			var k := "%s/%s" % [b.get("type", ""), b.get("role", "")]
			kinds[k] = int(kinds.get(k, 0)) + 1
		print("P ", r["id"], " sid ", r["settlement_id"], " ", r["name"], " ", r.get("tier", "-"), " wealth ", r["wealth"], " r ", r["radius"], " planrealm ", (r.get("plan", {}) as Dictionary).get("realm", "-"), " pos ", r["pos"])
		print("P   ", kinds)
		var c := SettlementServices.cast_of(r, SettlementServices.design_of(v).seed_val)
		var roles := {}
		for p: Dictionary in c["residents"]:
			roles[p["role"]] = int(roles.get(p["role"], 0)) + 1
		var empty := 0
		for b: Dictionary in r["buildings"]:
			if b.get("role", "") == "home" and not (c["residents"] as Array).any(func(p: Dictionary) -> bool: return p["home"] == b["id"]):
				empty += 1
		print("P   people ", (c["residents"] as Array).size(), " ", roles, " empty homes ", empty, " stalls ", (c["stalls"] as Array).size())
		for t: Dictionary in tl.towns(v):
			if String(t["town"]["sid"]) == "s%d" % int(r["settlement_id"]):
				print("P   biz ", (t["businesses"] as Array).map(func(b: Dictionary) -> String: return "%s:%s(%s)" % [b["kind"], b["keeper"], b.get("building_id", "")]))
		if ch.has_method(&"settlement"):
			print("P   chron ", str(ch.call(&"settlement", int(r["settlement_id"]))).left(400))
	print("P methods ", ch.get_method_list().map(func(m: Dictionary) -> String: return m["name"]).filter(func(n: String) -> bool: return n.contains("settle") or n.contains("realm") or n.contains("view")))
	d.finish()
	await d.frames(4)
	quit(0)

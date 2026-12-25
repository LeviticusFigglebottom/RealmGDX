extends "res://tests/qa/pt6/pq_day.gd"
## QA AUDIT_9: everybody the player can see, wherever they belong: Belorgard's people, the residents of the country's settlements
## (SettlementCrowd) and the parties on the roads (RoadLife). The older drivers knew only the first.


func folk_all() -> Array:
	var out: Array = p.v._deeds_presenter().observers().duplicate()
	var sc := SettlementTalk.crowd_of(p.v)
	if sc != null:
		for a: Variant in sc.drawn_agents():
			out.append({"id": "crowd:" + String(a.key), "name": "%s (%s, %s)" % [a.name, a.r.get("role", ""), a.age], "pos": a.pos})
	var rl := ValleyLife.of(p.v).provider("roadlife") as RoadLife
	if rl != null:
		for q: Dictionary in rl.near():
			out.append({"id": "road:" + String(q["sid"]), "name": "road %s" % String(q["kind"]), "pos": q["pos"]})
	var we := ValleyLife.of(p.v).provider("wild") as WildEncounters
	var e: Dictionary = we.live_of(0) if we != null else {}
	if not e.is_empty() and e.get("pos") is Vector3:                   # who waits for him by the way (cloud Y's walk-ins)
		out.append({"id": "wild:" + str(e.get("id", "")), "name": "walk-in %s" % e.get("kind", "?"), "pos": e["pos"]})
	return out


func where_now(id: String) -> Vector3:
	for o: Dictionary in folk_all():
		if str(o.id) == id:
			return o.pos
	return Vector3.INF

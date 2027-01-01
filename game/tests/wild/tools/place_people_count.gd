extends SceneTree
## Cloud Y (the same place twice): which kinds of place stand in which land and among which people, over many new journeys, planned
## without building a valley. Places of the design and dungeons' mouths whose kind has a moment; the dens are not in it. For reading.
##   godot --headless --path game --script res://tests/wild/tools/place_people_count.gd -- journeys=old_empire:1,dark_age:10
## One line a place: PLACE <world> <seed> <kind> <people> <land> <metres from home>

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("journeys="):
			for j: String in a.get_slice("=", 1).split(","):
				_one(j.get_slice(":", 0), int(j.get_slice(":", 1)))
	quit(0)


func _one(world: String, seed_n: int) -> void:
	var s := ValleySession.new()
	var boot := s.boot({"seed": seed_n, "player_slots": [0], "preset": world, "config_overrides": {}})
	if not bool(boot.get("ok", false)):
		print("JOURNEY %s %d failed: %s" % [world, seed_n, boot.get("error", "")])
		return
	var h: Dictionary = s.valley_map.hamlets[0]
	var land := ValleyLandscapeBuilder.new()
	land.prepare(int(s.world_seed), StringName(String(h["biome"])), false)
	var plan := RegionDesign.plan_for(s, int(h["settlement_id"]), int(s.world_seed), {})
	var settle := SettlementPlanner.journey_inputs(s, plan)
	var d := RegionDesign.new()
	d.settlement_facts = settle.get("facts", {})
	d.settlement_knobs = settle.get("knobs", {})
	d.setup(land, int(s.world_seed), plan, true)
	var rows: Array = d.places.map(func(p: Dictionary) -> Array: return [String(p["poi"]), Vector2((p["pos"] as Vector3).x, (p["pos"] as Vector3).z)] if p["pos"] is Vector3 else [String(p["poi"]), p["pos"]])
	for e: Dictionary in d.entrances:
		rows.append([String(e["poi"]), e["mouth"]])
	# The valley's own, in the land of the home town's people.
	var vp := ValleyPlaces.new()
	var home := s.settlement_culture(int(h["settlement_id"]))
	for r: Dictionary in vp.layout(land, s)["places"]:
		var at: Vector3 = r["pos"]
		print("PLACE %s %d %s %s %s %.0f" % [world, seed_n, r["poi"], home, "valley", Vector2(at.x, at.z).length()])
	print("JOURNEY %s %d home %s, %s; %d places" % [world, seed_n, s.settlement_culture(int(h["settlement_id"])), h["biome"], rows.size()])
	for r: Array in rows:
		var q: Vector2 = r[1]
		var land_at := String(d.biome_at(q.x, q.y))
		print("PLACE %s %d %s %s %s %.0f" % [world, seed_n, r[0], PoiSetpiecePlan._culture(d, q, land_at, int(s.world_seed), hash(Vector2i(int(q.x), int(q.y)))), land_at, q.length()])
	s.release()

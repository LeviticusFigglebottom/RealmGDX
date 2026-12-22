extends SceneTree
const LJ := preload("res://tests/life/life_journey.gd")
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	for sd: int in [11, 13, 3]:
		var j: Dictionary = await LJ.begin(self, "dump%d" % sd, "old_empire", sd)
		var v: LivingValley = j["v"]
		for _i in 30:
			await process_frame
		var pl: ValleyPlaces = ValleyLife.of(v).provider("places")
		for p: Dictionary in pl.plan_list:
			print("PLACE %d %s anchor=%s %s" % [sd, p["poi"], p.get("anchor", false), str(p["pos"])])
		for n: Dictionary in pl.nest_list:
			print("NEST %d %s %s %s" % [sd, n["id"], n["kind"], str(n["pos"])])
		print("VILLAINS %d %s" % [sd, str(ValleyLife.of(v).provider("villains").spots(v))])
		var hs := ValleyHomes.of(v.session)
		for id: String in ["cottage_e", "cottage_back_se"]:
			print("HOUSE %s" % str(hs.house(id)))
		print("LAW %s" % str(ValleyLife.of(v).provider("law").places(v)))
		print("HALL %s" % str(ValleyLife.of(v).provider("factions").hall_pos(v)))
		for b: Dictionary in v.world.landscape.building_records:
			print("BLD %s %s yaw=%s size=%s" % [b.get("name", ""), str(b.get("pos")), str(b.get("yaw", "")), str(b.get("size", b.get("half", "")))])
		for q: Vector3 in [Vector3.ZERO]:
			for c: Dictionary in v.interact_candidates():
				print("CAND %s %s" % [c.get("id"), str(c.get("pos"))])
		for ch: Node in v.get_children():
			print("CHILD %s %s" % [ch.name, ch.get_class()])
		await LJ.finish(self, j)
		if sd == 11: continue
	quit()

extends SceneTree
## Cloud W: where in the first weeks do beasts stop a cart by the first town? One boot, then the Chronicle's days; no gate.
##   PROBE_SEED, PROBE_PRESET (the realm's card), PROBE_DAYS
const TD := preload("res://tests/townlife/town_drive.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	var D: RefCounted = TD.new(self, "road_den_probe_" + OS.get_environment("PROBE_SEED"))
	var preset := OS.get_environment("PROBE_PRESET")
	await D.boot("", int(OS.get_environment("PROBE_SEED")), {"preset": preset} if preset != "" else {})
	var v: LivingValley = D.v
	await D.frames(30)
	var pl := ValleyLife.of(v).provider("places") as ValleyPlaces
	print("ROW seed ", OS.get_environment("PROBE_SEED"), " ", preset, " home ", v.session.settlement_name(ValleyPlaces.home_sid(v.session)), " den ", pl.history_den(v), " nest ", RoadDen.nest_id(v))
	var r := {}
	RoadDen.listen(v.session, r)
	for d in int(OS.get_environment("PROBE_DAYS")):
		v.session.chronicle.call(&"advance_days", 1)
		var was := int((r.get("ev", {}) as Dictionary).get("id", 0))
		RoadDen.listen(v.session, r)
		if int((r.get("ev", {}) as Dictionary).get("id", 0)) != was:
			print("ROW   day ", d + 1, " ", r["ev"], " bread ", RoadDen.staple_price(v.session))
	await D.finish()
	quit(0)

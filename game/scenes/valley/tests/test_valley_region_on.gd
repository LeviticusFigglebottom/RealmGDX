extends SceneTree
## ValleyWorld.region_on(): the one static answer to "does a new valley get the country round Belorgard", the switch
## build_valley reads when it is not told (RegionSwitch: REALM_REGION if set, else the journey's own number, a new one's at the title), and the answer JourneyPlaces.region_on() forwards to.
## No world is built. Exit 0 on pass.
##   godot --headless --path game --script res://scenes/valley/tests/test_valley_region_on.gd

const VALLEY_WORLD := "res://scenes/valley/valley_world.gd"
const JOURNEY_PLACES := "res://scenes/menu/journey_places.gd"

var fails := 0


func _initialize() -> void:
	call_deferred(&"_run")


func _ok(cond: bool, what: String) -> void:
	print("[%s] %s" % ["PASS" if cond else "FAIL", what])
	if not cond:
		fails += 1


func _run() -> void:
	var vw := load(VALLEY_WORLD) as GDScript
	var jp := load(JOURNEY_PLACES) as GDScript
	var was := OS.get_environment("REALM_REGION")
	var has := false
	for m: Dictionary in vw.get_script_method_list():
		if String(m["name"]) == "region_on":
			has = (int(m.get("flags", 0)) & METHOD_FLAG_STATIC) != 0
	_ok(has, "ValleyWorld.region_on is a static method")
	for v: String in ["1", "0", ""]:
		OS.set_environment("REALM_REGION", v)
		var want := v == "1" or (v == "" and RegionSwitch.NEW_JOURNEYS >= RegionSwitch.NEAR)
		_ok(bool(vw.call(&"region_on")) == want, "REALM_REGION=%s: ValleyWorld.region_on() is %s" % [v, want])
		_ok(bool(jp.call(&"region_on")) == want, "REALM_REGION=%s: JourneyPlaces.region_on() agrees" % v)
	OS.set_environment("REALM_REGION", was)
	print("VALLEY REGION ON: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)

extends SceneTree
## Cloud Z, QA LOOK_1 no. 1 (the lead, 23 December): the card a journey opens with names the hour it opens at, and the lamps
## burn only when the light is going.
##   OH1  for every way to begin and every preset the wizard's own journey opens at the hour its card names
##   OH2  over all 24 hours the card speaks of burning lamps when the sky's night factor is up, and of none by day
##   OH3  the windows' glow: out (day = 1) at every opening hour of the wizard, burning at 21:00; the forge's coals have no part in it
##   OH4  planted: the old sentence at 15:00 is caught by OH2's rule
##   godot --headless --path game --script res://tests/z/test_z_opening_hour.gd

const JS := preload("res://scenes/valley/journey_start.gd")
const OLD := "The road ends at dusk, at a village with its lamps already lit."

var _failed := 0
var _checks := 0


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_checks += 1
	_failed += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(500)])


func _initialize() -> void:
	_go.call_deferred()


## "" when `line` fits `hour`, else what is wrong with it.
static func wrong(line: String, hour: float) -> String:
	var night := AtmosphereRig.night_factor_for_hour(hour)
	var lit := line.contains("lamps already lit") or line.contains("one lamp still lit")
	if lit and night <= 0.0 and hour < 18.5:
		return "lamps by day"
	if not lit and night >= 0.99:
		return "no lamp by night"
	for w: Array in [["morning", 6.0, 12.0], ["midday", 11.0, 14.5], ["afternoon", 12.0, 19.0], ["dusk", 18.0, 21.0]]:
		if line.contains(String(w[0])) and (hour < float(w[1]) or hour > float(w[2])):
			return "says %s at %.1f" % [w[0], hour]
	return ""


func _go() -> void:
	var bad: Array = []
	var hours := {}
	for f: String in DirAccess.get_files_at(DataRoot.path("config/presets")):
		if not f.ends_with(".json"):
			continue
		var h: float = JS.start_hour_from_config({"preset": f.get_basename(), JS.START_HOUR_KEY: float(JS.START_HOUR)})
		hours[f.get_basename()] = h
		var w := wrong(JS.opening_line(h), h)
		if w != "":
			bad.append([f, w])
	_ok("OH1", bad.is_empty() and hours.size() >= 6, "every preset's card names its hour", [bad, hours, JS.opening_line(float(JS.START_HOUR))])

	var off: Array = []
	for i in 240:
		var h := float(i) / 10.0
		var w := wrong(JS.opening_line(h), h)
		if w != "":
			off.append([h, w])
	_ok("OH2", off.is_empty(), "at every hour of the day the card fits the sky", off.slice(0, 6))

	var ow := VoxelOverworld.new()
	root.add_child(ow)
	var seen: Array = []
	for h: float in [15.0, 21.0, 9.0]:
		ow.set_night(AtmosphereRig.night_factor_for_hour(h))
		seen.append(float(ow.glow_material().get_shader_parameter(&"day")))
	_ok("OH3", seen[0] == 1.0 and seen[1] == 0.0 and seen[2] == 1.0, "the panes are out by day and burn at night", seen)
	ow.queue_free()

	_ok("OH4", wrong(OLD, 15.0) != "" and wrong(OLD, 19.5) == "", "planted: the old card at 15:00 is caught", [wrong(OLD, 15.0), wrong(OLD, 19.5)])
	print("OPENING HOUR: %d/%d passed" % [_checks - _failed, _checks])
	await process_frame
	quit(1 if _failed > 0 else 0)

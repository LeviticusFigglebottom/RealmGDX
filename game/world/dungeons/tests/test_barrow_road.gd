extends SceneTree
## How hard the road of the Last Procession is, by the proof bots (DelveBot), three journeys a skill, under the wayfarer's setting.
##   BR1  everybody comes before the lord
##   BR2  a careful beginner falls twice at the most on the way through (the mean of the journeys), a steady player not once in three
##   BR3  nobody dies of a blow he was not told of
## The careful beginner fights as the bots' novice does (one tell in three read, no parry), but sits down by a fire when he is half gone and
## drinks before he is dying; the novice himself, who does neither, goes too and is printed, not judged.
## It prints every row, and where they fell. The bots' numbers are the journey's own (data/dungeons/db/bots.json).
## godot --headless --path game --script res://world/dungeons/tests/test_barrow_road.gd [-- --id=last_procession]

const SEEDS := [11, 12, 13]
const FALLS := {"careful": 2.0, "steady": 0.34}
const CAREFUL := {"drink_at": 0.35, "bind_at": 0.5, "posts": {"rest_at": 0.55}}      # over the novice's own numbers

var _bad := 0
var _good := 0


func _ok(c: bool, what: String) -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + what)
	_good += int(c)
	_bad += int(not c)


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(3000.0).timeout.connect(func() -> void:
		print("FAIL watchdog: the test ran past 3000 s")
		quit(2))
	_run.call_deferred()


func _run() -> void:
	var id := "last_procession"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--id="):
			id = a.trim_prefix("--id=")
	var D := SitePreset.doc(id)
	var vs := DelveBotRun.boot("wayfarer")
	var world := DelveBotWorld.new()
	world.name = "DelveBotWorld"
	root.add_child(world)
	world.setup(vs)
	var rows: Array = []
	for sd: int in SEEDS:
		rows.append({kind = String(D.kind), size = String(D.size), tier = int(D.tier), seed = sd, preset = id, size_own = false,
			minutes_band = SiteSize.minutes({size = String(D.size), tier = int(D.tier)})})
	var cfg: Dictionary = DelveBotRun.config().duplicate(true)
	var careful: Dictionary = (cfg.skills["novice"] as Dictionary).duplicate(true)
	for k: String in CAREFUL:
		if CAREFUL[k] is Dictionary:
			(careful[k] as Dictionary).merge(CAREFUL[k], true)
		else:
			careful[k] = CAREFUL[k]
	cfg.skills["careful"] = careful
	var results := DelveBotRun.play(world, rows, FALLS.keys() + ["novice"], cfg, "wayfarer", func(r: Dictionary) -> void:
		print("BOT_ROW " + JSON.stringify(DelveBotRun.json_safe(r))))
	world.release()
	root.remove_child(world)
	world.free()
	vs.release()
	print("BOT_TABLE\n" + DelveBotRun.table_md(results))
	for skill: String in FALLS:
		var mine := results.filter(func(r: Dictionary) -> bool: return String(r.skill) == skill)
		var fell := 0
		var untold := 0
		var there := 0
		for r: Dictionary in mine:
			fell += int(r.deaths)
			untold += int(r.untold_deaths)
			there += int(bool(r.boss_reached))
		_ok(mine.size() == SEEDS.size() and there == mine.size(), "BR1 %s: %d of %d came before the lord (%s)" % [skill, there, mine.size(), str(mine.map(func(r: Dictionary) -> String: return String(r.ended)))])
		_ok(fell <= float(FALLS[skill]) * SEEDS.size() + 0.01, "BR2 %s: %d falls in %d journeys" % [skill, fell, mine.size()])
		_ok(untold == 0, "BR3 %s: %d falls to a blow nobody told of" % [skill, untold])
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_good, _good + _bad, _bad])
	quit(0 if _bad == 0 else 1)

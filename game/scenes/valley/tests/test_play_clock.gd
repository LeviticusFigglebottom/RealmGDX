extends SceneTree
## What decides something in the world goes by the time that has been played and not by the machine's clock: a pause, or a run whose
## frames come faster than the clock, changes nothing.
##   PC1  the land whose weather he has: standing over the border, he gets it after so much play, however long the machine has run
##   PC2  the town whose law he stands under is looked up again after a quarter second of play
##   PC3  how warm he is dressed is read again after a second of play
##   PC4  a door that was knocked at is wanted open by the world's time
##   godot --headless --path game --script res://scenes/valley/tests/test_play_clock.gd

var fails := 0


class Land extends RegionBiomeLook:
	func weights_at(_pos: Vector3) -> Dictionary:
		return {"meadow": 1.0, "fen": 1.0}


class Works extends ValleyWorks:
	var door := Door.new()

	func _door_node(_key: String) -> WorksDoor:
		return door


class Door extends WorksDoor:
	func toggle() -> void:
		is_open = not is_open


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, cond: bool, what: String) -> void:
	fails += int(not cond)
	print("%s %s %s" % ["PASS" if cond else "FAIL", id, what])


func _run() -> void:
	var lv := LivingValley.new()
	lv.session = ValleySession.new()
	lv.session.weather_sim = null
	lv._weather_carry = RegionWeatherCarry.new({"switch_weight": 0.6, "settle_s": 0.4, "hold_s": 90.0, "fade_s": 6.0})
	var land := Land.new()
	var towns := ValleyLawTowns.new(lv)
	var we := ValleyWeRoads.new()
	we.name = ValleyWeRoads.NODE_NAME
	lv.add_child(we)
	lv._play_s = 10.0
	lv._carry_weather_biome(land, Vector3.ZERO, "meadow")
	lv._carry_weather_biome(land, Vector3.ZERO, "fen")
	towns.here()
	var asked := towns._here_ms
	we._warm_at[0] = lv.play_ms()
	we._warm[0] = 0.77
	HandBars.clock_ms = 5000.0
	HandBars._lane[HandBars.cell(Vector2.ZERO)] = "a door"
	HandBars.knock(Vector2.ZERO, Vector2.ZERO)
	var works := Works.new()
	OS.delay_msec(1300)                       # the machine's clock runs on, nothing is played
	var paused := lv._carry_weather_biome(land, Vector3.ZERO, "fen")
	towns.here()
	_ok("PC2", asked == 10000 and towns._here_ms == asked, "nothing played: the town is not looked up again (%d, %d)" % [asked, towns._here_ms])
	_ok("PC3", is_equal_approx(ValleyWeRoads.insulation_of(lv, 0), 0.77), "nothing played: his clothes are not read again")
	works._doors()
	_ok("PC4", works.door.is_open, "nothing played: the knock is as fresh as it was, and the door opens")
	HandBars.clock_ms += 60000.0
	works._doors()
	_ok("PC4", not works.door.is_open and HandBars.knocks.is_empty(), "a minute played: the door is to again")
	lv._play_s += 0.5
	var played := lv._carry_weather_biome(land, Vector3.ZERO, "fen")
	_ok("PC1", paused == "meadow" and played == "fen", "nothing played: still %s; half a second played: %s" % [paused, played])
	towns.here()
	_ok("PC2", towns._here_ms == 10500, "half a second played: the town is looked up again")
	# a load takes no play: what was kept for a moment of play is forgotten by it
	var law := ValleyLawLife.of(lv)
	law.towns_of(lv)._here = {"sid": 7, "name": "the town he left"}
	law.towns_of(lv)._here_ms = lv.play_ms()
	HandBars.knock(Vector2.ZERO, Vector2.ZERO)
	we._warm_at[0] = lv.play_ms()
	var held := String(law.towns_of(lv).here()["name"])
	lv._forget_moments()
	we.on_loaded()
	works._doors()
	_ok("PC5", held != "" and String(law.towns_of(lv).here()["name"]) == "", "a load: the town is asked again (was '%s')" % held)
	_ok("PC5", not works.door.is_open, "a load: a knock from before it opens no door")
	_ok("PC5", we._warm_at.is_empty(), "a load: his clothes are read again")
	_ok("PC5", lv._weather_carry == null and not lv._carry_at.is_finite(), "a load: the weather's last look is forgotten")
	HandBars.knocks.clear()
	HandBars._lane.clear()
	works.door.free()
	works.free()
	lv.free()
	print("PLAY CLOCK: %d failed" % fails)
	quit(mini(fails, 1))

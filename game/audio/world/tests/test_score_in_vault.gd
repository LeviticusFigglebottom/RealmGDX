extends SceneTree
## The real Sunken Vault: one music (the score's), no meadow and no birds under ground, the people's layer and the mix.
##   REALM_WORLD_SOUND=1 godot --headless --path game --script res://audio/world/tests/test_score_in_vault.gd

var _fails := 0
var _n := 0


func _check(ok: bool, what: String) -> void:
	_n += 1
	if not ok:
		_fails += 1
		print("FAIL ", what)


func _initialize() -> void:
	_run.call_deferred()


## Players of `under` that are heard now.
static func _sounding(under: Node) -> Array[String]:
	var out: Array[String] = []
	for p: Node in under.find_children("*", "AudioStreamPlayer", true, false):
		if (p as AudioStreamPlayer).playing and (p as AudioStreamPlayer).volume_db > -60.0:
			out.append("%s %.0f dB" % [p.name, (p as AudioStreamPlayer).volume_db])
	return out


func _secs(s: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < s * 1000.0:
		await process_frame


func _run() -> void:
	OS.set_environment("REALM_WORLD_SOUND", "1")
	AudioServer.set_bus_mute(0, true)
	var d: Node = (load("res://scenes/dungeon/dungeon.tscn") as PackedScene).instantiate()
	d.set("player_session_override", 1)
	root.add_child(d)
	for i in 90:
		await physics_frame
	await _secs(3.0)
	var stage := d.get_node_or_null(^"ScoreStage") as ScoreStage
	_check(stage != null, "the Vault has the score's stage")
	if stage == null:
		quit(1)
		return
	var hud := d.get(&"vault_hud") as WorldHudOrchestrator
	_check(hud != null and stage.ws.hud() == hud, "the world's sound finds the Vault's HUD")
	var md := hud.music_director
	var ad := hud.acoustics_director
	_check(md.yields and _sounding(md).is_empty(), "the older music gives way: %s" % [_sounding(md)])
	_check(_sounding(ad).is_empty(), "no meadow under ground: %s" % [_sounding(ad)])
	_check((d.get(&"_audio") as DungeonAudio).music_on == false, "and the rooms' own music gives way too")
	_check(ad.heard_fn.is_valid() and not bool(ad.heard_fn.call(&"dawn_birds")) and bool(ad.heard_fn.call(&"cavern_drips")), "no caption of birds here, one of drips")
	_check(stage.ws.layer(&"people") != null and stage.ws.layers.keys().back() == &"mix", "people and mix: %s" % [stage.ws.layers.keys()])
	var hero := d.get(&"vault_hero") as RigActor
	var pv := stage.ws.layer(&"people")
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 20000 and not bool(pv.call(&"has_base", "pe_step_stone_common")):
		await process_frame
	var heard: Array[String] = []
	stage.ws.bank.sound_played.connect(func(r: Dictionary) -> void: heard.append(String(r["cue"])))
	hero.noise.emit(&"footstep", hero.global_position)
	hero.noise.emit(&"jump", hero.global_position)
	await process_frame
	_check(heard.any(func(c: String) -> bool: return c.begins_with("pe_")), "his feet are heard on the Vault's floor: %s" % [heard])
	var vf := d.get(&"vault_fight") as VaultFight
	_check(vf.feel != null and vf.feel.call(&"_prop", "audio_bridge") == stage.ws.bridge, "a blow in the Vault finds the bridge")
	# Planted: the HUD not found and its acoustics not hushed, as it was.
	stage.set_process(false)
	stage.ws.set_process(false)
	md.yields = false
	ad.set_live_synth_muted(false)
	ad.heard_fn = Callable()
	ad.set_environment("temperate_meadow", "clear", &"", 12)
	for i in 12:
		ad.tick(0.25)
		md.tick_music(0.25)
		await process_frame
	_check(not _sounding(ad).is_empty(), "planted: an acoustics director that is not hushed is heard")
	print("score_in_vault: %d checks, %d failed" % [_n, _fails])
	d.queue_free()
	await process_frame
	await process_frame
	quit(1 if _fails else 0)

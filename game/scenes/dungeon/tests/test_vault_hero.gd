extends SceneTree
## Scenes lane: in a player's session the Sunken Vault (the launcher's dungeon, dungeon.tscn) puts the player's own
## created hero on the floor: their body, the creator's weapon in hand, driven by a PlayerController, with the
## vault's prompts measured from where the hero stands. Headless, ~1 min.
##   godot --headless --path game --script res://scenes/dungeon/tests/test_vault_hero.gd

var _passed := 0
var _failed := 0


func _ok(tag: String, cond: bool, detail: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS][%s] %s" % [tag, detail])
	else:
		_failed += 1
		printerr("  [FAIL][%s] %s" % [tag, detail])
		print("  [FAIL][%s] %s" % [tag, detail])


func _initialize() -> void:
	call_deferred(&"_run")


func _run() -> void:
	print("== test_vault_hero ==")
	var cr: Dictionary = CreatorRules.default_creator()
	# A discipline whose first weapon is not the vault's old default, so the hand shows the creator's choice.
	for dv: Variant in CreatorRules.disciplines():
		var did := String((dv as Dictionary).get("id", "")) if dv is Dictionary else String(dv)
		var c2 := cr.duplicate(true)
		c2["discipline"] = did
		c2 = CreatorRules.finalize(c2)
		var lr: Array = (c2.get("derived", {}) as Dictionary).get("loadout", [])
		if not lr.is_empty() and String((lr[0] as Array)[0]) != "arming_sword":
			cr = c2
			break
	cr["name"] = "Test Hero"
	cr["appearance"] = HeroLook.random_appearance(77)
	HeroLook.set_creator_for_slot(0, cr)
	var der: Dictionary = cr.get("derived", {})
	var rows: Array = der.get("loadout", [])
	var d: Node = load("res://scenes/dungeon/dungeon.tscn").instantiate()
	d.set("player_session_override", 1)
	root.add_child(d)
	for i in 90:
		await physics_frame
	_ok("player_mode", bool(d.get("vault_player_mode")), "a --player-session vault is a player's session")
	var hero: RigActor = d.get("vault_hero")
	_ok("hero", hero != null and is_instance_valid(hero) and hero.is_inside_tree(), "the hero is in the vault: %s" % (str(hero.name) if hero else "none"))
	if hero == null:
		_finish()
		return
	var want: Dictionary = HeroLook.rig_desc_for(cr, 0)
	_ok("body", not want.is_empty() and not CreatorJourney.slot_desc_or(0, {"fallback": true}).has("fallback") and hero.rig != null,
		"the hero is built from the slot's creator (the same rig desc the valley, inn and hamlet use)")
	var y0 := hero.global_position.y
	for i in 30:
		await physics_frame
	_ok("stands", hero.is_on_floor() and absf(hero.global_position.y - y0) < 0.2,
		"the hero stands on the vault floor (on_floor=%s, dy=%.3f)" % [hero.is_on_floor(), hero.global_position.y - y0])
	var lo: WeaponLoadoutController = d.get("vault_loadout")
	var arch := String(lo.get_active_loadout().get("archetype", "")) if lo != null else ""
	var want_arch := String((rows[0] as Array)[0]) if not rows.is_empty() and not (rows[0] as Array).is_empty() else "arming_sword"
	_ok("weapon", hero.weapon != null and arch == want_arch, "in hand: %s (creator's first: %s)" % [arch, want_arch])
	var pc: PlayerController = d.get("vault_hero_pc")
	_ok("controller", pc != null and pc.actor == hero and pc.slot == 0, "a PlayerController drives the hero on slot 0")
	var walker: CharacterBody3D = d.get("_walker")
	var moved_to := hero.global_position + Vector3(0.6, 0.0, 0.0)
	hero.global_position = moved_to
	for i in 4:
		await process_frame
	_ok("proxy", walker != null and walker.global_position.distance_to(hero.global_position) < 0.05,
		"the walker proxy follows the hero (%.3f m)" % (walker.global_position.distance_to(hero.global_position) if walker else -1.0))
	var cap: CollisionShape3D = d.get("_capsule_node")
	_ok("no_double_body", cap != null and cap.disabled, "the walker's capsule no longer collides")
	_ok("vitals", (d.get("vault_player_hud") as Node) != null, "the player HUD is mounted")
	# The interact key at the altar, from where the hero stands.
	var ap: Vector3 = d.call("get_reliquary_altar_position")
	var sp: Dictionary = d.call("dungeon_safe_spawn", ap + Vector3(1.2, 0.4, 0.6))
	if bool(sp.get("ok", false)):
		hero.global_position = sp["position"]
		for i in 6:
			await process_frame
		var ev := InputEventAction.new()
		ev.action = &"interact"
		ev.pressed = true
		d.call("_unhandled_input", ev)
		for i in 3:
			await process_frame
		_ok("interact", bool(d.call("is_reliquary_open")), "the interact key opens the reliquary altar from the hero's place (%.2f m)" % hero.global_position.distance_to(ap))
		d.call("action_close_reliquary")
	else:
		_ok("interact", false, "no safe spot by the altar")
	# A9: a page that goes without a word gives the keys back within a few frames.
	var pause: CanvasLayer = d.get("vault_pause")
	for how: String in ["shown", "gone"]:
		pause.visible = how == "shown"
		for i in 5:
			await process_frame
		_ok("keys_" + how, pc.input_enabled == (how == "gone"), "the pause menu is %s, the hero %s" % [how, "hears the keys" if pc.input_enabled else "is deaf"])
	_ok("no_mannequins", d.get_node_or_null(^"ScaleFigure_0") == null, "no scale figures in a player's session")

	# trap_words (round eleven): a trap that catches him says so in plain words with his name, no slot label, no HP,
	# no brackets; a bare re-registration of the slot (the warden does one on every step) keeps his name.
	var hw: Node = d.get("hazards_warden")
	var line := ""
	if hw != null:
		hw.call("register_slot", 0)
		var sim: LockpickTrapStealthSim = hw.get("stealth_sim")
		var tid := String(DungeonHazardsWarden.TRAP_ORDER[0])
		var res: Dictionary = sim.trigger_trap(0, tid)
		for rec: Dictionary in sim.get_caption_log(0):
			if String(rec.caption_text).contains("catches") or String(rec.caption_text).contains(" Slot "):
				line = String(rec.caption_text)
		var shown := CaptionStrip._format_caption_text(line, "", true, SoundBank.BUS_SFX, false)
		_ok("trap_words", bool(res.get("ok", false)) and line.contains("Test") and not line.contains("Slot")
			and not line.contains("HP") and shown == line,
			"the trap's caption reads '%s' (shown as '%s')" % [line, shown])
	else:
		_ok("trap_words", false, "no hazards warden in the vault")
	# planted: a slot label is never shown; a sound caption is still a bracketed tag.
	_ok("trap_words_planted", LockpickTrapStealthSim.caption_name("Delver Slot 0") == "the delver"
		and CaptionStrip._format_caption_text("Rain on the roof", "", true, SoundBank.BUS_SFX, false) == "[Rain on the roof]"
		and CaptionStrip._format_caption_text("Delver Slot 0 suffers trap impact (-22 HP)", "", true, SoundBank.BUS_SFX, false).begins_with("["),
		"'Delver Slot 0' is called '%s'; a sound tag and the old line are still bracketed" % LockpickTrapStealthSim.caption_name("Delver Slot 0"))
	_finish()


func _finish() -> void:
	print("test_vault_hero: %d passed, %d failed" % [_passed, _failed])
	HeroLook.clear_slots()
	quit(0 if _failed == 0 else 1)

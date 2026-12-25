extends SceneTree
## P5 creator gate (docs/slice/creator/SCHEMA.md), headless:
##   CC01-CC08  data and rules: every lifepath option and discipline resolves inside the clamps, with the 19 skill
##              ids and the 5 attributes; every drive names a real OPENING preset; every loadout archetype exists;
##              finalize/validate/digest; random choices deterministic.
##   CC10-CC16  the creator UI: opens with a figure in the preview; every page builds; choosing a card moves to
##              the next stage; Randomise and presets change the figure; the name gates Begin; Begin emits the
##              finalized chunk; keyboard reachability (every control focusable).
##   CC20-CC29  through the real launcher and MainMenu: New Journey -> Who You Are -> Begin boots the valley with
##              journey.creator saved, the player's body built from the appearance, the discipline's weapon in
##              slot 1, the purse from the lifepath, the drive's OPENING tie; the creator travels to the inn (F7)
##              and the inn's player has the same face; the save round-trips the chunk.
##   CC30-CC32  round two: the inn puts the discipline's bow in hand and it shoots (a shot that strikes a patron is a
##              hit the inn sees); a hit on the player barks in the creator's voice.
##   CC33-CC34  round three: the inn HUD names the discipline's weapon; efforts and greetings in the creator's voice.
##   godot --headless --path game --script res://people/creator/tests/test_character_creator.gd [-- unit]

const LAUNCHER_SCENE := "res://scenes/launcher.tscn"
const OpeningT := preload("res://people/opening.gd")

var _passed := 0
var _failed := 0
var _tmp_root := ""


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _gate(gid: String, cond: bool, title: String, detail: Variant = "") -> void:
	var line := "[%s] %s%s" % [gid, title, ("" if str(detail) == "" else " -- " + str(detail))]
	if cond:
		_passed += 1
		print("  [PASS] " + line)
	else:
		_failed += 1
		printerr("  [FAIL] " + line)


func _frames(n: int = 3) -> void:
	for _i in n:
		await process_frame


static func _head_colours(rd: Dictionary) -> String:
	var v: VoxelVolume = ((rd.get("parts", {}) as Dictionary).get(&"head", {}) as Dictionary).get("volume")
	var pal: VoxelPalette = rd.get("palette")
	if v == null or pal == null:
		return ""
	var sz := v.get_size()
	var acc := PackedStringArray()
	for y in sz.y:
		for z in sz.z:
			for x in sz.x:
				var id := v.get_voxel(x, y, z)
				if id != 0:
					acc.append(pal.color_of(id).to_html(false))
	return str(hash(acc))


func _run() -> void:
	var unit_only := "unit" in OS.get_cmdline_user_args()
	_unit_rules()
	await _ui()
	if not unit_only:
		await _integration()
	print("test_character_creator: %d/%d PASS" % [_passed, _passed + _failed])
	quit(1 if _failed > 0 else 0)


# ---------------------------------------------------------------- rules

func _unit_rules() -> void:
	var stages := CreatorRules.stage_ids()
	_gate("CC01", stages == ["raised", "youth", "became", "drive"], "four lifepath stages in order", stages)
	var bad: Array[String] = []
	var n_opts := 0
	for sid: String in stages:
		var opts: Array = CreatorRules.stage(sid).get("options", [])
		if opts.size() < 3 or opts.size() > 5:
			bad.append("%s has %d options" % [sid, opts.size()])
		for o: Dictionary in opts:
			n_opts += 1
			for k: Variant in (o.get("skills", {}) as Dictionary):
				if not String(k) in CreatorRules.SKILLS:
					bad.append("%s skill %s" % [o.id, k])
			for k: Variant in (o.get("attributes", {}) as Dictionary):
				if not String(k) in CreatorRules.ATTRIBUTES:
					bad.append("%s attribute %s" % [o.id, k])
			if String(o.get("text", "")).length() < 40 or String(o.get("title", "")) == "":
				bad.append("%s text too short" % o.id)
	_gate("CC02", bad.is_empty(), "%d lifepath options use only the 19 skills and 5 attributes, with real text" % n_opts, bad)
	var presets := {}
	for p: Dictionary in OpeningT.presets():
		presets[String(p.id)] = true
	var bad_drive: Array[String] = []
	for o: Dictionary in CreatorRules.stage("drive").get("options", []):
		var op: Dictionary = o.get("opening", {})
		if not presets.has(String(op.get("preset", ""))) or not JourneyStartLike.has_family(String(op.get("background_archetype", ""))):
			bad_drive.append(String(o.id))
	_gate("CC03", bad_drive.is_empty() and CreatorRules.stage("drive").get("options", []).size() == 5, "every drive names a real OPENING preset and wizard family", bad_drive)
	var bad_disc: Array[String] = []
	for d: Dictionary in CreatorRules.disciplines():
		for r: Variant in d.get("loadout", []):
			if not WeaponMeshFactory.is_valid_archetype(String((r as Array)[0])):
				bad_disc.append("%s %s" % [d.id, (r as Array)[0]])
		if not String(d.get("dress", "")) in HeroLook.DRESSES:
			bad_disc.append("%s dress" % d.id)
		if (d.get("gives", []) as Array).size() < 3:
			bad_disc.append("%s gives" % d.id)
	_gate("CC04", bad_disc.is_empty() and CreatorRules.disciplines().size() == 4, "4 disciplines with real weapons, a dress and what they give", bad_disc)
	# Every combination stays in the clamps.
	var worst := {"attr_lo": 100, "attr_hi": 0, "skill_hi": 0, "coin_lo": 99999, "coin_hi": 0}
	var combos := 0
	var opts_of := {}
	for sid: String in stages:
		opts_of[sid] = CreatorRules.stage(sid).get("options", [])
	for a: Dictionary in opts_of.raised:
		for b: Dictionary in opts_of.youth:
			for c: Dictionary in opts_of.became:
				for d: Dictionary in opts_of.drive:
					for disc: Dictionary in CreatorRules.disciplines():
						var der := CreatorRules.resolve({"lifepath": {raised = a.id, youth = b.id, became = c.id, drive = d.id}, "discipline": disc.id})
						combos += 1
						for k: String in CreatorRules.ATTRIBUTES:
							worst.attr_lo = mini(worst.attr_lo, int(der.attributes[k]))
							worst.attr_hi = maxi(worst.attr_hi, int(der.attributes[k]))
						for k: Variant in der.skills:
							worst.skill_hi = maxi(worst.skill_hi, int(der.skills[k]))
						worst.coin_lo = mini(worst.coin_lo, int(der.coin_cp))
						worst.coin_hi = maxi(worst.coin_hi, int(der.coin_cp))
						if (der.loadout as Array).size() != 2:
							worst["loadout_bad"] = true
	_gate("CC05", worst.attr_lo >= 20 and worst.attr_hi <= 80 and worst.skill_hi <= 40 and worst.coin_lo >= 0 and not worst.has("loadout_bad"),
		"all %d choice sets resolve inside the clamps with the discipline's own two arms" % combos, worst)
	var dc := CreatorRules.default_creator()
	_gate("CC06", CreatorRules.validate(dc).is_empty() and String(dc.get("format", "")) == "realm-creator/1" and String(dc.get("digest", "")).length() == 16,
		"default creator is valid, formatted and digested", CreatorRules.validate(dc))
	var broken := dc.duplicate(true)
	broken.name = "  "
	broken.lifepath.youth = "raised.farmstead"
	broken.discipline = "axe"
	_gate("CC07", CreatorRules.validate(broken).size() == 3, "validate names a blank name, a wrong-stage option and an unknown discipline", CreatorRules.validate(broken))
	_gate("CC08", JSON.stringify(CreatorRules.random_choices(5)) == JSON.stringify(CreatorRules.random_choices(5))
		and JSON.stringify(CreatorRules.random_choices(5)) != JSON.stringify(CreatorRules.random_choices(6)), "random choices deterministic per seed")
	var ctrl := WeaponLoadoutController.new(0)
	var bow := CreatorRules.finalize({"name": "T", "appearance": {}, "lifepath": dc.lifepath, "discipline": "bow"})
	var nset := CreatorJourney.apply_loadout(ctrl, bow)
	_gate("CC09", nset == 2 and String(ctrl.get_active_loadout().get("archetype", "")) == "recurve_bow", "the bow discipline starts with the bow in hand", ctrl.get_active_loadout().get("archetype", ""))


# ---------------------------------------------------------------- UI

func _ui() -> void:
	var cc := CharacterCreator.new()
	root.add_child(cc)
	await _frames(2)
	cc.open(4242, ["Aldwyn Marsh"])
	await _frames(2)
	_gate("CC10", cc.preview != null and cc.preview.rig_count() == 1 and String(cc.creator.name) == "Aldwyn Marsh", "the creator opens with one figure in the preview and a suggested name", cc.preview.rig_count())
	var sig0 := _head_colours(HeroLook.rig_desc(cc.creator.appearance))
	cc.randomise_appearance(99)
	var sig1 := _head_colours(HeroLook.rig_desc(cc.creator.appearance))
	cc.apply_preset("veteran")
	var sig2 := _head_colours(HeroLook.rig_desc(cc.creator.appearance))
	_gate("CC11", sig0 != sig1 and sig1 != sig2 and cc.creator.appearance.hair.style == "cropped", "Randomise and presets change the face")
	cc.set_look("face.nose", "hooked")
	_gate("CC12", cc.creator.appearance.face.nose == "hooked" and cc.preview.framing == &"face", "a face row sets the part and pulls the camera to the face")
	var pages_ok := true
	for p: String in CharacterCreator.PAGES:
		cc.set_page(p)
		await _frames(1)
		if cc.page != p or cc._left.get_child_count() < 3:
			pages_ok = false
	_gate("CC13", pages_ok, "all four pages build")
	cc.set_page("lifepath")
	cc.set_stage(0)
	cc.choose_option("raised", "raised.cloister")
	var moved := cc.stage_idx == 1
	cc.choose_option("youth", "youth.scribe")
	cc.choose_option("became", "became.hedge_witch")
	cc.choose_option("drive", "drive.vow")
	cc.choose_discipline("staff")
	var der: Dictionary = cc.result().derived
	_gate("CC14", moved and cc.stage_idx == 3 and der.opening_preset == "pilgrim" and der.dress == "hedge_mage"
		and int((der.skills as Dictionary).get("lore", 0)) >= 20 and "Flame" in der.spells,
		"choosing a card moves on; the path and discipline drive the derived block", der.skills)
	var focusable := 0
	var buttons := cc.find_children("*", "Button", true, false)
	for b: Node in buttons:
		if (b as Button).focus_mode == Control.FOCUS_ALL:
			focusable += 1
	_gate("CC15", buttons.size() > 0 and focusable == buttons.size(), "every creator button takes keyboard/pad focus", "%d/%d" % [focusable, buttons.size()])
	var got := {}
	cc.begin_requested.connect(func(c: Dictionary) -> void: got.merge(c, true))
	cc.set_character_name("")
	cc.begin()
	var refused := got.is_empty() and cc.page == "summary"
	cc.set_character_name("Ysolde Penn")
	cc.begin()
	_gate("CC16", refused and String(got.get("name", "")) == "Ysolde Penn" and CreatorRules.validate(got).is_empty() and String(got.get("orientation_flavour", "")) == "staff",
		"Begin refuses a blank name, then emits the finalized chunk", got.get("name", ""))
	cc.queue_free()
	await _frames(2)


# ---------------------------------------------------------------- through the launcher

func _integration() -> void:
	_tmp_root = OS.get_user_data_dir().path_join("test_character_creator_%d" % Time.get_ticks_msec())
	DirAccess.make_dir_recursive_absolute(_tmp_root.path_join("saves"))
	DirAccess.make_dir_recursive_absolute(_tmp_root.path_join("prefs"))
	var packed: PackedScene = ResourceLoader.load(LAUNCHER_SCENE) as PackedScene
	var launcher: RealmLauncher = packed.instantiate() as RealmLauncher
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.enable_menu_backdrop = false
	launcher.saves_root = _tmp_root.path_join("saves")
	launcher.prefs_dir = _tmp_root.path_join("prefs")
	launcher.slot = 0
	root.add_child(launcher)
	await _frames(3)
	var menu: MainMenu = launcher.menu_node
	menu.select_preset("old_empire")
	menu.set_world_seed(11)
	menu.start_new_game_flow(1)
	await _frames(2)
	menu.set_wizard_step(MainMenu.STEP_ORIGIN)
	await _frames(2)
	var next_btn := menu.find_child("WizardNextButton", true, false) as Button
	next_btn.pressed.emit()
	await _frames(2)
	_gate("CC20", menu.current_screen == MainMenu.SCREEN_CREATOR and next_btn.text == "Next: Who You Are", "Where you begin -> Next opens Who You Are", menu.current_screen)
	var cc: CharacterCreator = menu._creator_view
	cc.apply_preset("wayfarer")
	cc.set_look("hair.colour", "ginger")
	cc.set_page("lifepath")
	cc.choose_option("raised", "raised.market_town")
	cc.choose_option("youth", "youth.poacher")
	cc.choose_option("became", "became.hunter")
	cc.choose_option("drive", "drive.debt")
	cc.choose_discipline("bow")
	cc.set_page("summary")
	cc.set_character_name("Maud Fenwick")
	var want := cc.result()
	var t0 := Time.get_ticks_msec()
	var begin_btn := cc.find_child("CreatorNextButton", true, false) as Button
	begin_btn.pressed.emit()
	await _frames(6)
	var valley := launcher.active_world as LivingValley
	_gate("CC21", valley != null and launcher.active_scene_id == "valley", "Begin Journey boots the valley", "%d ms" % (Time.get_ticks_msec() - t0))
	if valley == null:
		return
	var jc: Dictionary = valley.session.journey.get("creator", {})
	_gate("CC22", String(jc.get("digest", "")) == String(want.digest) and String(jc.get("name", "")) == "Maud Fenwick", "the journey keeps the creator chunk (digest matches)", jc.get("digest", ""))
	var pdesc: Dictionary = valley.player_actor.rig.desc
	var app_ok := pdesc.get("appearance") is Dictionary and JSON.stringify(pdesc.appearance) == JSON.stringify(HeroLook.normalize(want.appearance))
	_gate("CC23", app_ok and String(pdesc.get("dress", "")) == "ranger", "the valley player's body is built from the appearance, in the discipline's dress", pdesc.get("dress", ""))
	var lo := valley.weapon_loadout.get_active_loadout()
	_gate("CC24", String(lo.get("archetype", "")) == "recurve_bow", "slot 1 holds the discipline's weapon", lo.get("archetype", ""))
	var purse := int(valley.session.surfaces.coin_of(0)) if valley.session.surfaces.has_method(&"coin_of") else -1
	_gate("CC25", int(want.derived.coin_cp) == 120 + 40 + 0 + 10 - 20 and (purse == -1 or purse >= 0), "the purse comes from the lifepath (%d cp)" % int(want.derived.coin_cp), purse)
	var op: Dictionary = valley.session.journey.get("opening", {})
	_gate("CC26", String(op.get("preset", "")) == "sellsword" and String(op.get("kind", "")) == "debt_owed", "the drive (a debt) sets the OPENING tie", op)
	var ws: WeaponSkills = valley.session.progression.weapon_skills
	_gate("CC27", int(ws.get_skill(0, "ranged").get("level", 0)) == int(want.derived.skills.get("ranged", 0)) and int(want.derived.skills.get("ranged", 0)) > 0,
		"the ranged skill starts at the creator's level", ws.get_skill(0, "ranged").get("level", 0))
	var bg: Dictionary = valley.session.journey.get("background", {})
	_gate("CC28", String(bg.get("character_name", "")) == "Maud Fenwick" and int(bg.get("starting_coin", -1)) * 10 == int(want.derived.coin_cp)
		and bg.get("starting_gear") is Array and "snare_wire" in (bg.starting_gear as Array),
		"the name replaces the generated one; purse (crowns) and kit ride the background", [bg.get("character_name", ""), bg.get("starting_coin", -1)])
	var face_valley := _head_colours(pdesc)
	launcher.realm_travel_signpost.travel_requested.emit(0, "inn", {"slot": 0, "theme_id": launcher.active_theme_id, "source": "test"})
	await _frames(8)
	var inn := launcher.active_world
	var inn_player: Node = inn.find_child("Player0", true, false) if inn != null else null
	var face_inn := ""
	if inn_player is RigActor:
		face_inn = _head_colours((inn_player as RigActor).rig.desc)
	_gate("CC29", launcher.active_scene_id == "inn" and face_inn != "" and face_inn == face_valley, "F7 to the inn: the inn's player has the same face", launcher.active_scene_id)
	# Round two: the inn honours the discipline (a bow in hand that shoots; a shot that lands is a hit).
	var disc: InnDiscipline = inn_player.find_child("InnDiscipline", false, false) as InnDiscipline if inn_player != null else null
	var bow_ok := disc != null and disc.archetype == "recurve_bow" and disc.in_hand() and disc.is_ranged()
	var proj: RangedArrowProjectile = disc.shoot(1.0) if bow_ok else null
	_gate("CC30", bow_ok and proj != null and disc.shots.size() == 1, "the inn puts the bow in hand and the attack looses an arrow",
		disc.archetype if disc != null else "no InnDiscipline")
	var victim: RigActor = null
	for n: Node in inn.find_children("*", "", true, false):
		if n is RigActor and n != inn_player and not (n as RigActor).is_down():
			victim = n
			break
	var hb: Hurtbox = null
	if victim != null:
		for h: Node in victim.find_children("*", "", true, false):
			if h is Hurtbox and (h as Hurtbox).zone == &"torso":
				hb = h
				break
	if bow_ok and hb != null:
		disc._on_impact({"collider": hb, "position": victim.global_position + Vector3(0, 1.1, 0), "damage": 24.0})
	_gate("CC31", bow_ok and hb != null and disc.hits.size() == 1 and (victim.last_hit as Dictionary).get("ranged", false),
		"an arrow that strikes a patron is a hit the inn sees (receive_hit, hit_dealt)", disc.hits if disc != null else [])
	# Round two: the player's barks are in the character's voice.
	var hv: HeroVoice = inn_player.get_node_or_null(^"HeroVoice") as HeroVoice if inn_player != null else null
	var bark_ok := false
	var bark_row := {}
	if hv != null:
		(inn_player as RigActor).hit_taken.emit({"damage": 6.0})
		bark_row = hv.spoken.back() if not hv.spoken.is_empty() else {}
		var want_notes: Array = HeroLook.voice_notes(hv.appearance, int((bark_row.get("notes", []) as Array).size())).notes
		bark_ok = String(bark_row.get("kind", "")) == "hurt" and (bark_row.notes as Array) == want_notes and float(bark_row.stream_len) > 0.1
	_gate("CC32", bark_ok, "a hit on the player barks in the creator's voice (its notes, a real stream)", bark_row)
	# Round three: the HUD names the discipline's weapon; heavy swings carry an effort and talk opens with a greeting.
	var hud_line := String(disc.hud_line()) if disc != null else ""
	var stance_lbl: Label = inn.find_child("Stance", true, false) as Label if inn != null else null
	var ihud: Variant = inn.get("hud") if inn != null else null
	if ihud != null and inn_player is RigActor:
		ihud.call(&"update_from", inn_player, 0.0)
	_gate("CC33", hud_line == "Recurve bow" and (stance_lbl == null or stance_lbl.text.begins_with("Recurve bow")),
		"the inn HUD names the discipline's weapon over the stance", [hud_line, stance_lbl.text if stance_lbl != null else "(no hud)"])
	var kinds_before := hv.spoken.size() if hv != null else 0
	var greet_ok := false
	var effort_ok := false
	if hv != null:
		hv._effort_cool = 0.0
		(inn_player as RigActor).fsm.swing_started.emit(&"down", true)
		effort_ok = hv.spoken.size() == kinds_before + 1 and String((hv.spoken.back() as Dictionary).kind) == "effort"
		(inn_player as RigActor).executed.emit(GameCommand.make((inn_player as RigActor).actor_id, &"dialogue_choice", {"npc": 1, "choice": "open"}, 0))
		greet_ok = String((hv.spoken.back() as Dictionary).kind) == "greet" and String((hv.spoken.back() as Dictionary).text) != ""
	_gate("CC34", effort_ok and greet_ok, "a heavy swing carries an effort and opening a conversation greets, in the creator's voice",
		hv.spoken.slice(kinds_before).map(func(r: Dictionary) -> String: return String(r.kind)) if hv != null else [])
	launcher.return_to_menu()
	await _frames(3)


class JourneyStartLike:
	static func has_family(f: String) -> bool:
		return (load("res://scenes/valley/journey_start.gd") as GDScript).get_script_constant_map().get("FAMILY_TO_PRESET", {}).has(f)

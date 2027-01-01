extends SceneTree
## Cloud DB "kinds and sizes", end to end (docs/cloud/db/REACH.md "Kinds and sizes"): in the living valley with the
## region on (seed 1, as New Journey makes it), by player commands only (teleport to stand, the interact key):
##   DK1 the region places a dungeon of one of the twelve new kinds; the player stands at its mouth
##   DK2 the interact prompt at the mouth names the site by its title and, in the reading's line under it, the kind
##       and the size band ("[@interact] Go down into <title>" / "<signs>: a crypt and mausoleum; a hold, ...; <danger>")
##   DK3 the mouth's key takes the player down into that site's level 0
##   DK4 the entry room's banner names the kind and the band (kind_label), and the size band is the plan's
##   DK5 the entry toast the player reads carries it
##   DK9 a room says its name once a visit: over its threshold and back tells nothing twice; planted: a visit that forgets
##   DK10 the mouth says it while he can turn back when he has nothing that feeds or mends him, or has it in the pack only;
##       with bread on the quick bar it says nothing (planted: the bar emptied again)
##   DK8 one place, one name: the toasts, the fall below, the town's talk and the banner
##   DK7 a stair or door that holds the player stops his foes too
##   DK6 below ground the HUD shows what the key does (it showed nothing there from 17 to 23 December)
## Planted faults: a plan of a kind the theme has no words for gives no mouth line (the check fails), and a banner
## whose label names another kind fails the banner check.
## [NEEDS PC GPU REVIEW] nothing here is a look.
## godot --headless --path game --script res://scenes/valley/tests/test_db_kinds_e2e.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const WAIT_MS := 300000
const NEW := ["crypt", "dragon_roost", "beast_nest", "insect_hive", "oubliette", "smugglers_cove", "haunted_manor",
	"ice_cavern", "fey_hollow", "cult_shrine", "siege_tunnel", "vault_library"]

var wanted: Array = NEW          # the kinds looked for (test_pack_dungeon_e2e.gd: a mod's)
var fails := 0
var passes := 0
var _tmp_dirs: Array[String] = []


func _ok(c: bool, what: String) -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + what)
	if c:
		passes += 1
	else:
		fails += 1


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(1500.0).timeout.connect(func() -> void:
		print("FAIL watchdog: the test ran past 1500 s")
		quit(2))
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame


func _tmp(tag: String) -> String:
	var p := OS.get_user_data_dir().path_join("db_kinds_" + tag)
	DirAccess.make_dir_recursive_absolute(p)
	_tmp_dirs.append(p)
	return p


## True when `text` names the plan's kind (its a_name) and its size band's name: what the player must be able to read.
static func names_kind_and_size(text: String, plan: Dictionary) -> bool:
	var kn := SiteSize.kind_name(plan)
	var bn := SiteSize.band_name(plan)
	return kn != "" and bn != "" and text.to_lower().contains(kn.to_lower()) and text.to_lower().contains(bn.to_lower())


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var ps: PackedScene = ResourceLoader.load(VALLEY_SCENE)
	var lv: LivingValley = ps.instantiate() as LivingValley
	lv.valley_seed = 1
	lv.autosave_root = _tmp("saves")
	lv.prefs_dir = _tmp("prefs")
	lv.enable_autosave = false
	lv.quick_save_base = _tmp("quick").path_join("quick.rlmsav")
	root.add_child(lv)
	await _frames(6)
	var vw: ValleyWorld = lv.world
	if vw == null or vw.region == null:
		_ok(false, "DK1 the valley is up with the region on")
		_end()
		return
	vw.arrival_timeout_s = 280.0
	# the roster is read through a reader of its own until the world makes its site dungeons (it does so as the
	# player walks up to a mouth: interact_candidates -> prefetch_site_dungeon)
	var reader: ValleySiteDungeons = vw.site_dungeons if vw.site_dungeons != null else ValleySiteDungeons.new(vw)
	# DK1: the first mouth (in slot order) whose site is one of the new kinds; the kinds of all are printed
	var ents: Array = (vw.region.design.entrances as Array).duplicate()
	ents.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["slot"]) < int(b["slot"]))
	var pick: Dictionary = {}
	var plan: Dictionary = {}
	var seen: Array = []
	for e: Dictionary in ents:
		var site := reader.site_for_slot(int(e["slot"]))
		if site.is_empty():
			continue
		var p: Dictionary = site.plan
		seen.append("%d:%s/%s(%s)" % [int(e["slot"]), String(e.get("poi", "")), String(p.kind), String(p.get("size", ""))])
		if pick.is_empty() and String(p.kind) in wanted:
			pick = e
			plan = p
	print("     region sites: %s" % ", ".join(PackedStringArray(seen)))
	_ok(not pick.is_empty(), "DK1 the region places a site of a kind looked for (%s, %s, slot %d)" % [plan.get("kind", "-"), plan.get("size", "-"), int(pick.get("slot", -1))])
	if pick.is_empty():
		_end(lv)
		return
	var slot := int(pick["slot"])
	# stand at the mouth, facing the arch
	var m: Vector2 = pick["mouth"]
	var to_arch := ((pick["pos"] as Vector2) - m).normalized()
	vw.teleport_player(lv.player_actor, Vector3(m.x - to_arch.x * 0.5, vw.ground_y_at(m.x, m.y) + 0.4, m.y - to_arch.y * 0.5))
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < WAIT_MS and vw.is_held(lv.player_actor):
		await physics_frame
	await _frames(20)
	lv.player_actor.face_yaw = atan2(to_arch.x, to_arch.y)
	lv.player_ctrl.cam_yaw = lv.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
	lv.player_actor.rotation.y = lv.player_actor.face_yaw
	await _frames(2)
	# DK2: the prompt
	var prompt := lv.interact_prompt()
	print("     prompt: %s" % prompt)
	var title := SiteDungeonStory.title_name(plan, reader.site_for_slot(slot).get("near", {}))
	_ok(prompt.begins_with("[@interact] Go down into %s" % title) and prompt.contains("\n") and names_kind_and_size(prompt.get_slice("\n", 3), plan),
		"DK2 the mouth's prompt names the site by its title, and the kind and the size band in the reading under it")
	# DK10: his stores, read at the mouth
	var gear: PlayerGear = lv.valley_gear.gear
	var LW: Dictionary = DelveSettings.text().get("larder", {})
	for it: ItemModel in gear.ledger.list_items(gear.slot).duplicate():
		if QuickBar.feeds_or_mends(it):
			gear.ledger.remove_item(gear.slot, it.item_id)
	var bare := lv.interact_prompt()
	var bread := GearMaker.make(gear.ledger.data, "bread", GearMaker.context(lv.session, 0, "middling", 71))
	gear.take_new(bread, false)
	var packed := lv.interact_prompt()
	var cell := 7
	var had := gear.quick(cell).duplicate()
	gear.set_quick(cell, {"kind": "item", "item_id": bread.item_id})
	var ready := lv.interact_prompt()
	gear.set_quick(cell, {})
	var again := lv.interact_prompt()
	gear.set_quick(cell, had)
	print("     stores: '%s' | '%s'" % [bare.get_slice("\n", 2), packed.get_slice("\n", 2)])
	var reads := DelveLive.reading_at(lv, pick)
	var rows := func(s: String) -> bool: return s.count("\n") == 3 and s.get_slice("\n", 1).to_lower().begins_with(String(reads.danger_line))
	_ok(String(LW.get("none", "")) != "" and bool(reads.calm) and bare.to_lower().contains(String(LW["none"])) and packed.to_lower().contains(String(LW["in_pack"])) and ready == "%s\n%s" % [prompt.get_slice("\n", 0), String(reads.line)]
		and [prompt, bare, packed, ready].all(rows), "DK10 where there is nothing to warn of the mouth tells him that he carries nothing to eat or to bind with, or has it out of reach, in place of the sign, and never more than three rows")
	_ok(again.to_lower().contains(String(LW["in_pack"])), "DK10 planted: the bread off the bar again is told")
	# DK3: in by the key
	var sd: ValleySiteDungeons = vw.site_dungeons
	_ok(sd != null, "DK2 walking up to the mouth made the world's site dungeons (prefetch)")
	if sd == null:
		_end(lv)
		return
	lv.action_context_interact()
	var t_hold := Time.get_ticks_msec()   # the stepped builder may hold him at the door while the level is finished (SiteDescent)
	while SiteDescent.is_waiting(lv) and Time.get_ticks_msec() - t_hold < 180000:
		await physics_frame
	await _frames(20)
	var entry := vw.dungeon_entry(slot).origin
	var inside := lv.player_actor.global_position
	_ok(lv._in_dungeon and ValleyWorld.dungeon_slot_at(inside) == slot and inside.distance_to(entry) < 2.0, "DK3 the mouth's key takes the player into slot %d" % slot)
	# DK4: the entry banner
	var st := sd.state(slot)
	var entry_room := String((st.get("built", {}) as Dictionary).get("entry", ""))
	var b := sd.banner(slot, entry_room, lv.local_slot)
	print("     banner: %s | %s | %s" % [b.get("title", ""), b.get("room_label", ""), b.get("kind_label", "")])
	_ok(names_kind_and_size(String(b.get("kind_label", "")), plan) and String(b.get("size_band", "")) == String(plan.size),
		"DK4 the entry room's banner names the kind and the band (%s)" % b.get("kind_label", ""))
	# DK5: the toast the player reads on the way in (the room tick names the entry room)
	lv._site_room = ""
	lv._site_lines.clear()
	lv.hud.toasts_anew()
	lv._site_room_t = 1.0
	lv.site_dungeon_room_tick(1.0)
	var toast := " ".join(PackedStringArray([lv.hud._status_toast_lbl.text] + lv.hud._place_words))      # one line now, the others after it
	print("     toast: %s" % toast)
	_ok(names_kind_and_size(toast, plan) and lv.hud._status_toast_lbl.text.contains(String(b.get("title", "?"))), "DK5 the words at the way in name the place, the kind and the size")
	# DK9: the threshold crossed again
	var shown := int(lv.hud.get(&"toasts_shown"))
	for i in 3:
		lv._site_room = ""
		lv.site_dungeon_room_tick(1.0)
	var twice := int(lv.hud.get(&"toasts_shown")) - shown
	lv._site_lines.clear()
	lv._site_room = ""
	lv.site_dungeon_room_tick(1.0)
	_ok(twice == 0 and lv._site_room != "", "DK9 a room he comes into again says nothing twice (%d lines)" % twice)
	_ok(int(lv.hud.get(&"toasts_shown")) == shown + 1, "DK9 planted: a visit that forgets what was said says it again")
	# DK8: one place, one name: going in, coming out, the fall below, the town's talk and the mouth all say the banner's
	var near_d: Dictionary = reader.site_for_slot(slot).get("near", {})
	var said := {toast_in = SettlementEntrances.enter_line(lv, "FALLBACK"), place = SettlementEntrances.place_name(lv, pick),
		town = DelveLive._town_name(plan, near_d), fall = String(DelveLive.fall_story(lv, {}).get("text", "")), banner = String(b.get("title", ""))}
	var own := SiteDungeonStory.name(plan, near_d)
	print("     names: %s" % str(said))
	_ok(_not_named(said, own).is_empty(), "DK8 one place, one name (\"%s\"): not said by %s" % [own, _not_named(said, own)])
	SettlementEntrances.by_plan = false
	_ok(_not_named({toast_in = SettlementEntrances.enter_line(lv, "FALLBACK")}, own).size() == 1, "planted: a toast that names the POI instead is caught (%s)" % SettlementEntrances.enter_line(lv, "FALLBACK"))
	SettlementEntrances.by_plan = true
	# DK6: below ground too the HUD says what the key does: at the mouth the way out, at a thing that can be used its words
	var way := hud_words(lv)
	var used := {}
	for id: Variant in ((st.built as Dictionary).get("mission_points", {}) as Dictionary).keys():
		if not ValleySiteDungeons.USABLE.has(String(id).get_slice(":", 0)):
			continue
		vw.teleport_player(lv.player_actor, sd._stand_world(slot, (st.built.mission_points[id] as Dictionary).pos as Vector3i))
		await _frames(4)
		for _i in 60:                    # (the HUD asks again a few times a second, not every frame)
			if hud_words(lv) == lv.interact_prompt():
				break
			await _frames(1)
		used[lv.interact_prompt()] = hud_words(lv)
	used.erase("")
	print("     below ground: \"%s\"; %s" % [way, str(used)])
	_ok(way == UiPanelModel.shared_strings().tr_marked(LivingValley.WAY_OUT_WORDS) and not used.is_empty() and used.keys().all(func(w: Variant) -> bool: return String(used[w]) == String(w)),
		"DK6 below ground the HUD shows the key's words, at the mouth and at %d things to use" % used.size())
	# DK7: while a stair or door holds him behind its card, the foes' clock stands still
	var bst: DungeonBestiary = st.get("bestiary", null)
	if bst != null:
		var hold := Node.new()
		hold.name = SiteDescent.NODE_NAME
		lv.add_child(hold)
		var c0 := bst.sim_time
		lv._tick_foes(bst, 0.1, false)
		var c1 := bst.sim_time
		lv.remove_child(hold)
		hold.free()
		lv._tick_foes(bst, 0.1, false)
		_ok(is_equal_approx(c0, c1) and bst.sim_time > c1, "DK7 behind the card of a stair nobody strikes him (their clock %.2f, %.2f; without the card %.2f)" % [c0, c1, bst.sim_time])
	lv.hud._prompt_panel.visible = false
	_ok(hud_words(lv) == "", "planted: a HUD that keeps its words to itself is not read as showing them")
	# planted faults
	var bad_plan := plan.duplicate()
	bad_plan["kind"] = "no_such_kind"
	_ok(not names_kind_and_size(SiteSize.mouth_line(bad_plan), bad_plan), "planted: a kind the theme has no words for gives no mouth line (caught)")
	var other := "beast_nest" if String(plan.kind) != "beast_nest" else "crypt"
	var bad_b := plan.duplicate()
	bad_b["kind"] = other
	_ok(not names_kind_and_size(SiteSize.label(bad_b), plan), "planted: a banner naming another kind fails the banner check")
	_end(lv)


## Which of `said` do not say the name `own`.
static func _not_named(said: Dictionary, own: String) -> Array:
	return said.keys().filter(func(k: Variant) -> bool: return not String(said[k]).to_lower().contains(own.to_lower()))


## The words on the player's screen for the interact key ("" when none are shown).
static func hud_words(lv: LivingValley) -> String:
	return lv.hud.prompt_text() if lv.hud != null and lv.hud.is_prompt_visible() else ""


func _end(lv: LivingValley = null) -> void:
	if lv != null and is_instance_valid(lv):
		root.remove_child(lv)
		lv.free()
	for d in _tmp_dirs:
		OS.move_to_trash(d)
	print("SUMMARY: %d/%d PASS, %d FAIL" % [passes, passes + fails, fails])
	quit(0 if fails == 0 else 1)

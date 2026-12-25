extends SceneTree
## docs/VISION.md section 2.1 (owner direction 2026-12-21): a player who rules can take their realm to war, and the
## reach of what a player does grows with who they are. The journey takes over the ruler of the realm that owns the
## valley (old_empire, seed 42, as test_directive_desk_live does for an official):
##   RW1  the war-council table's decrees offer "Declare war on <realm>" for each realm that borders theirs
##        (Chronicle.war_targets), open to the ruler; an official of the same realm sees them refused ("Only the ruler")
##   RW2  pressing one declares the war at once: the realm is at war with that realm, the PolicyEnacted event reads
##        "<ruler> takes <realm> to war against <realm>", and asking why the war began (why_events) leads to the decree
##   RW3  the war goes on after the decree: within 120 days the realm has a host in the field or a battle has been
##        fought (the court carries the war without the player)
##   godot --headless --path game --script res://world/realm/tests/test_ruler_war.gd   (exit = failures)

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const U := preload("res://people/tests/t_util.gd")
const SEED := 42


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _settle(n := 3) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _choice(lv: LivingValley, prefix: String) -> Button:
	var card: Control = lv.hud_orchestrator.interaction_card
	for i in 16:
		var b: Button = card.call(&"choice_button_at", i) as Button if card != null else null
		if b != null and String(b.get_meta(&"choice_id", "")).begins_with(prefix):
			return b
	return null


## The valley's realm, its ruler and one of its officials, from a twin of the session's world (same ids).
func _pick() -> Dictionary:
	var probe := ValleySession.new()
	var r := probe.boot({"preset": "old_empire", "seed": SEED, "jump_in_year": 2, "player_slots": [0], "threads": 2})
	var out := {}
	if bool(r.get("ok", false)):
		var ch: Object = probe.chronicle
		var owner := 0
		for s_v: Variant in ch.call(&"get_settlements"):
			if int((s_v as Dictionary)["id"]) == probe.active_settlement_id:
				owner = int((s_v as Dictionary)["owner"])
		for rl: Dictionary in ch.call(&"get_realms"):
			if int(rl.get("id", 0)) == owner:
				out["ruler"] = int(rl.get("leader", rl.get("ruler", 0)))
		for n_v: Variant in ch.call(&"get_notables", 0):
			var n: Dictionary = n_v
			if int(n["liege"]) == owner and String(n["role"]) in ["official", "noble"] and not out.has("official"):
				out["official"] = int(n["id"])
			if int(n["liege"]) == owner and String(n["role"]) == "ruler" and int(out.get("ruler", 0)) == 0:
				out["ruler"] = int(n["id"])
		out["realm"] = owner
		if out.has("official"):
			out["official_targets"] = ch.call(&"war_targets", int(out["official"]))
	probe.release()
	return out


func _run() -> void:
	var u = U.new("ruler_war")
	root.size = Vector2i(1600, 900)
	await _settle(2)
	var pick := _pick()
	u.check(int(pick.get("ruler", 0)) > 0 and int(pick.get("realm", 0)) > 0, "the valley's realm has a ruler to take over", pick)
	var off_rows: Array = pick.get("official_targets", [])
	u.check(not off_rows.is_empty() and off_rows.all(func(t: Dictionary) -> bool: return not bool(t.get("ok", true)) and String(t.get("reason", "")) == "not_ruler"),
		"RW1: an official sees every war refused: only the ruler declares war", off_rows)

	var tmp := OS.get_user_data_dir().path_join("ruler_war_test")
	DirAccess.make_dir_recursive_absolute(tmp)
	var lv: LivingValley = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.apply_session_config({"seed": SEED, "adopt_person": int(pick.get("ruler", 0)), "saves_root": tmp, "prefs_dir": tmp,
		"enable_autosave": false})
	root.add_child(lv)
	await _settle(6)
	var s: ValleySession = lv.session
	var ch: Object = s.chronicle
	var desk := s.directive_desk()
	u.check(desk.person_of(0) == int(pick.get("ruler", 0)), "slot 0 plays the ruler", desk.person_of(0))
	var wars := desk.options(0).filter(func(o: Dictionary) -> bool: return String(o["id"]).begins_with("declare_war:"))
	var open := wars.filter(func(o: Dictionary) -> bool: return bool(o["enabled"]))
	u.check(not open.is_empty() and String(open[0]["label"]).begins_with("Declare war on "),
		"RW1: the desk offers war on %d bordering realm(s), %d open to the ruler" % [wars.size(), open.size()], wars)
	var opened := lv.action_open_activity_station("war_council_table")
	await _settle(2)
	var on_card := false
	if bool(opened.get("ok", false)) and lv.hud_orchestrator.is_interaction_card_open():
		var dec := _choice(lv, "realm_decrees")
		if dec != null:
			dec.pressed.emit()
			await _settle(2)
			on_card = _choice(lv, "decree_declare_war:") != null
	var target_town := int(open[0]["target"]) if not open.is_empty() else 0
	var enemy := 0
	for st: Dictionary in ch.call(&"get_settlements"):
		if int(st["id"]) == target_town:
			enemy = int(st["owner"])
	# RW4: the Realm Ledger's card names the realm, and its verb goes over the bus to the desk.
	var war_id := String(open[0]["id"]) if not open.is_empty() else "declare_war"
	var civic := CivicCardsModel.new(s, 0)
	var war_card := {}
	for c: Dictionary in civic.directive_cards():
		if String(c["directive"]) == war_id:
			war_card = c
	u.check(not open.is_empty() and String(war_card.get("title", "")) == "Declare war on %s" % String(open[0]["realm_name"])
		and bool(war_card.get("enabled", false)), "RW4: the ledger's decree card names the realm", war_card)
	var ev0 := int(ch.call(&"event_count"))
	civic.submit("set_directive", {"directive": war_id})
	var res := desk.last_result(0)
	var realm := int(pick.get("realm", 0))
	var at_war := false
	for t: Dictionary in ch.call(&"war_targets", int(pick.get("ruler", 0))):
		if int(t.get("realm", 0)) == enemy:
			at_war = bool(t.get("at_war", false))
	var enacted := false
	var declared_by_decree := false
	var policy_ev := int(res.get("event_id", 0))
	for e_v: Variant in ch.call(&"events_since", ev0, 0.0, false):
		var e: Dictionary = e_v
		var kname := String(DirectiveDesk._event_kind_name(int(e.get("kind", 0))))
		if kname == "PolicyEnacted":
			enacted = true
		if kname == "WarDeclared" and policy_ev != 0:
			for wy: Dictionary in ch.call(&"why_events", int(e.get("id", 0))):
				declared_by_decree = declared_by_decree or int(wy.get("id", 0)) == policy_ev
	u.check(bool(res.get("ok", false)) and enacted and enemy != 0 and String(res.get("text", "")).contains("to war against"),
		"RW2: the decree is enacted (%s)" % String(res.get("text", "")), res)
	u.check(at_war and declared_by_decree, "RW2: the realm is at war with the realm named, the decree its cause (at_war=%s, cause=%s)" % [at_war, declared_by_decree])
	u.check(on_card, "RW1: the war-council table's decrees page lists the war")
	var t0 := int(ch.call(&"get_tick"))
	ch.call(&"run_to_tick", t0 + 120 * 1440)
	var host := int((ch.call(&"get_realm_policy", realm) as Dictionary).get("army_troops", 0)) > 0
	var battle := false
	for e_v: Variant in ch.call(&"events_since", ev0, 0.0, false):
		var kname := String(DirectiveDesk._event_kind_name(int((e_v as Dictionary).get("kind", 0))))
		battle = battle or kname in ["Battle", "SettlementCaptured", "ArmyRaised", "Sacked"]
	u.check(host or battle, "RW3: 120 days on the court carries the war (host in the field=%s, battle or siege=%s)" % [host, battle])
	quit(u.finish())

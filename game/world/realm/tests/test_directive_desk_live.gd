extends SceneTree
## P5 gate: a leader's directive from the live Living Valley session reaches Chronicle and shows in the world.
##   godot --headless --path game --script res://world/realm/tests/test_directive_desk_live.gd
## The journey adopts an official (or noble) sworn to the realm that owns the valley, as the New Journey's
## "adopted notable" background does; a newcomer's desk is locked with the court's reason. At the retinue's map
## table (war_council_table) the card's "Realm decrees" page issues "Raise the taxes" through the session's
## CommandBus -> Chronicle.submit_directive; the test then sees the PolicyEnacted event (DECREE line naming the
## issuer), the active directive, the realm's tax rate up by politics.directive_tax_raise, the realm line in the
## F11 book (treasury, tax, host, decree), and the same decree again refused ("a decree of this kind already holds") on the card, another kind open.

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const U := preload("res://people/tests/t_util.gd")
const _Log := preload("res://ai/tests/ai_test_log.gd")
const _PropMats := preload("res://world/foliage/organic_prop_materials.gd")
const SEED := 42


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _settle(n := 3) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _press(lv: LivingValley, id: String) -> bool:
	var card: Control = lv.hud_orchestrator.interaction_card
	if card == null:
		return false
	for i in 12:
		var b: Button = card.call(&"choice_button_at", i) as Button
		if b != null and String(b.get_meta(&"choice_id", "")) == id:
			if b.disabled:
				return false
			b.pressed.emit()
			return true
	return false


func _choice(lv: LivingValley, id: String) -> Button:
	var card: Control = lv.hud_orchestrator.interaction_card
	for i in 12:
		var b: Button = card.call(&"choice_button_at", i) as Button if card != null else null
		if b != null and String(b.get_meta(&"choice_id", "")) == id:
			return b
	return null


## The valley's realm and an official or noble sworn to it, from a twin of the session's world (same preset, seed and
## history: the ids are the session's own).
func _pick_officer() -> Dictionary:
	var probe := ValleySession.new()
	var r := probe.boot({"preset": "old_empire", "seed": SEED, "jump_in_year": 2, "player_slots": [0], "threads": 2})
	var out := {}
	if bool(r.get("ok", false)):
		var ch: Object = probe.chronicle
		var owner := 0
		for s_v: Variant in ch.call(&"get_settlements"):
			if int((s_v as Dictionary)["id"]) == probe.active_settlement_id:
				owner = int((s_v as Dictionary)["owner"])
		var players: Array = ch.call(&"players")
		var me := int((players[0] as Dictionary).get("person", 0)) if not players.is_empty() else 0
		for n_v: Variant in ch.call(&"get_notables", 0):
			var n: Dictionary = n_v
			if int(n["liege"]) == owner and int(n["id"]) != me and String(n["role"]) in ["official", "noble"]:
				out = {"realm": owner, "person": int(n["id"]), "role": String(n["role"]), "newcomer_check": ch.call(&"directive_check", me, 1, 0)}
				break
	probe.release()
	return out


func _run() -> void:
	var u = U.new("directive_desk_live")
	var log := _Log.new()
	OS.add_logger(log)
	root.size = Vector2i(1600, 900)
	await _settle(2)
	var pick := _pick_officer()
	u.check(not pick.is_empty(), "the valley's realm has an official or noble to adopt", pick)
	var nc: Dictionary = pick.get("newcomer_check", {})
	u.check(not bool(nc.get("ok", true)) and String(nc.get("reason", "")) == "not_officer",
		"a newcomer sworn to the realm may not direct it (Chronicle: not_officer)", nc)

	var tmp := OS.get_user_data_dir().path_join("directive_desk_live_test")
	DirAccess.make_dir_recursive_absolute(tmp)
	var lv: LivingValley = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.apply_session_config({"seed": SEED, "adopt_person": int(pick.get("person", 0)), "saves_root": tmp, "prefs_dir": tmp,
		"enable_autosave": false})
	root.add_child(lv)
	await _settle(6)
	var s: ValleySession = lv.session
	var ch: Object = s.chronicle
	var desk := s.directive_desk()
	u.check(desk.person_of(0) == int(pick.get("person", 0)), "slot 0 plays the adopted notable", desk.person_of(0))
	var before := desk.realm_state(0)
	u.check(int(before.get("faction", 0)) == int(pick.get("realm", -1)) and bool(before.get("station", false)),
		"the desk sees the realm and the person's station (officer by role: no ledger rank needed)", before)
	var opts := desk.options(0)
	var raise_ok := false
	for o: Dictionary in opts:
		if String(o["id"]) == "raise_taxes":
			raise_ok = bool(o["enabled"])
	u.check(raise_ok, "Raise the taxes is open to the slot", opts)
	u.check(desk.options(7)[0]["reason"] == "no_slot", "a slot that never joined has no desk")

	# ---- at the retinue's map table, by the card ----
	var opened := lv.action_open_activity_station("war_council_table")
	await _settle(2)
	u.check(bool(opened.get("ok", false)) and lv.hud_orchestrator.is_interaction_card_open(), "the map table's card opens", opened)
	u.check(_press(lv, "realm_decrees"), "the card offers the realm decrees")
	await _settle(2)
	u.check(_choice(lv, "decree_raise_taxes") != null and _choice(lv, "decrees_back") != null, "the decrees page lists the directives")
	var ev_before := int(ch.call(&"event_count"))
	u.check(_press(lv, "decree_raise_taxes"), "the player raises the taxes")
	await _settle(2)
	var dirs: Array = ch.call(&"get_directives")
	u.check(dirs.size() == 1 and String((dirs[0] as Dictionary)["kind_token"]) == "raise_taxes"
		and int((dirs[0] as Dictionary)["issuer"]) == desk.person_of(0), "Chronicle holds the directive, issued by the player", dirs)
	var enacted := {}
	for ev_v: Variant in ch.call(&"events_since", ev_before, 0.0, false):
		if String((ev_v as Dictionary)["text"]).begins_with("DECREE"):
			enacted = ev_v
	u.check(not enacted.is_empty() and float(enacted["importance"]) >= 0.5 and String(enacted["text"]).contains("raises the taxes"),
		"a PolicyEnacted event names the issuer and the directive", enacted)
	var receipt := lv.activity_stations.get_last_action_receipt()
	u.check(String(receipt.get("badge", "")) == "DECREE" and String(receipt.get("notice_line", "")).begins_with("Decree:"),
		"the card's notice reads the decree", receipt.get("notice_line", ""))
	var after := desk.realm_state(0)
	u.check(float(after.get("tax_rate", 0.0)) > float(before.get("tax_rate", 0.0)) * 1.4,
		"the realm's tax rate rises (politics.directive_tax_raise)", "%.4f -> %.4f" % [float(before.get("tax_rate", 0.0)), float(after.get("tax_rate", 0.0))])

	# ---- the F11 book's realm line ----
	var book := s.build_chronicle_book(0)
	var pol: Dictionary = book.get("realm_policy", {})
	u.check((pol.get("directive", {}) as Dictionary).get("kind_token", "") == "raise_taxes", "the book carries the realm's decree", pol)
	var txt := ChronicleBook.export_plain_text_from_data(book)
	u.check(txt.contains("Realm: Treasury") and txt.contains("Tax ") and txt.contains("decree: raise taxes"),
		"the book prints treasury, tax, host and the decree", txt.get_slice("\n", 2))

	# ---- one decree of each kind at a time: the same kind again is refused with the court's reason ----
	u.check(_press(lv, "realm_decrees"), "the decrees page opens again")
	await _settle(2)
	var b2 := _choice(lv, "decree_raise_taxes")
	u.check(b2 != null and b2.disabled, "a second decree of the same kind is locked while one holds")
	var b3 := _choice(lv, "decree_muster")
	u.check(b3 != null and not b3.disabled, "a decree of another kind is open beside it")
	var r2 := desk.issue(0, "raise_taxes")
	u.check(not bool(r2["ok"]) and String(r2["reason"]) == "active", "the desk refuses it: a decree of this kind already holds", r2)

	# ---- cloud W (AUDIT_2 lord R3-L2): the card's price in numbers is what the treasury then pays ----
	var rx := RegEx.create_from_string("Price: (\\d+) (?:coin|from the treasury)")
	for id: String in ["build_wall", "muster"]:
		var row := {}
		for o: Dictionary in desk.options(0):
			if String(o["id"]) == id:
				row = o
		var m := rx.search(String(row.get("hint", "")))
		var was := desk.realm_state(0)
		if id == "muster" and (int(was.get("army_troops", 0)) > 0 or desk.muster_men(0) < DirectiveDesk.HOST_MIN_MEN):
			u.check(m == null and String(row["hint"]).contains("no coin now"), "a muster that costs nothing says so", row["hint"])
			continue
		if not bool(row.get("enabled", false)):
			u.check(String(row.get("reason", "")) in ["treasury", "walls_max", "bad_settlement"], "%s is shut for a reason of the realm's" % id, row)
			continue
		var res := desk.issue(0, id)
		var paid := float(was["treasury"]) - float(desk.realm_state(0)["treasury"])
		u.check(m != null and bool(res["ok"]) and absf(paid - float(m.get_string(1) if m != null else "0")) <= 2.0 and paid > 0.0,
			"%s: the treasury pays the price on the card" % id, "%s; paid %.1f" % [String(row["hint"]), paid])
	for o2: Dictionary in desk.options(0):
		if String(o2["id"]) == "lower_taxes":
			var told := RegEx.create_from_string("to ([0-9.]+) in the hundred").search(String(o2["hint"]))
			desk.issue(0, "lower_taxes")
			var rate := float(desk.realm_state(0)["tax_rate"]) * 100.0
			u.check(told != null and absf(rate - float(told.get_string(1) if told != null else "-9")) <= 0.06, "Lower the taxes: the rate is the one the card named", "%s; now %.3f" % [o2["hint"], rate])

	# ---- a month on: the treasury has gathered the higher tax ----
	var t0 := float(desk.realm_state(0).get("treasury", 0.0))
	ch.call(&"advance_days", 32)
	var later := desk.realm_state(0)
	u.check(float(later.get("treasury", 0.0)) != t0, "a month on the treasury has moved (income at the raised rate)",
		"%.0f -> %.0f" % [t0, float(later.get("treasury", 0.0))])
	lv.action_close_activity_station()
	await _settle(2)
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	await _settle(3)
	_PropMats.clear_cache()
	WeaponMeshFactory.clear_cache()
	AiData.clear_cache()
	await _settle(3)
	var errs := log.call(&"error_count") as int
	u.check(errs == 0, "zero script errors", "errors=%d %s" % [errs, String(log.call(&"first_errors", 4))])
	OS.remove_logger(log)
	quit(u.finish())

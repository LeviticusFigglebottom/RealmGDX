extends SceneTree
## One event, one notice: what he has, who saw it, what comes of it. What people cry stands with them (the lead, 31 December: five
## lines after one theft). In the live valley, a purse taken before somebody's eyes.
##   OE1  the notice is one short sentence; the eye stands open without repeating it; "is asking after you" does not come on top
##   OE2  the cry stands over the head of who cried it and in no notice; out of sight it stands at the edge on his side, with his name
##   OE3  it goes by itself, and one mouth has one word at a time
##   OE4  planted, as it was: the cry is a notice again
##   OE5  a lord's fall is told once: the card tells it, "A fight won" of the same fall comes neither after it nor stays beside it, and it is
##        in the journal all the same; another's fall is told; planted: both again
##   godot --headless --path game --script res://tests/ui/test_one_event_one_notice.gd

const Host := preload("res://tests/ui/text_fit_host.gd")

var h: Host
var v: LivingValley


func _initialize() -> void:
	_go.call_deferred()


func _notices() -> String:
	return "\n".join(PackedStringArray([v.hud._status_toast_lbl.text] + v.hud._toasts_waiting))


func _go() -> void:
	h = Host.new(self)
	v = await h.open_valley("one_event")
	ValleyTalk.of(v).close()
	v.hud_orchestrator.close_interaction_card()
	v.hud_orchestrator.close_screens()
	v.atmosphere_rig.set_hour(11.0, true)
	v.ai_director.set_hour(11.0)
	v.sync_modal_input_state(true)
	await h.settle(30)
	var pr: ValleyDeedsPresenter = v._deeds_presenter()
	var dl := v.session.deeds as ValleyDeeds
	var rows := pr.observers().filter(func(o: Dictionary) -> bool: return int(o["id"]) > 0)
	h.ok(rows.size() >= 3, "somebody is about (%d)" % rows.size())
	var who: Dictionary = rows[0]
	(v.world as ValleyWorld).teleport_player(v.player_actor, (who["pos"] as Vector3) + Vector3(1.2, 0.05, 0))
	await h.settle(20)
	rows = pr.observers()
	v.hud.forget_toasts()
	v.hud._status_toast_lbl.text = ""
	var rec := dl.record(0, &"Pickpocket", {"victim": int(rows[1]["id"]), "pos": v.player_actor.global_position, "observers": rows, "los": pr._los, "magnitude": 0.4,
		"coin": 3, "subkind": "purse", "place_key": "market"})
	ValleyThiefLife.of(v)._tell(v, rec, "Odile's purse, 3 coppers.")
	var said := _notices()
	print("  the notice: ", said, "  | in full: ", pr.last_stand, "  | the record: ", rec.get("witnesses", []), " ", rec.get("hue_and_cry", ""))
	h.ok(said.split("\n").size() == 1 and said.length() < 110 and said.begins_with("Odile's purse"), "OE1 one short notice: %s" % said)
	h.ok(said.ends_with("Realm, Crime.") and not pr.where_you_stand(rec).contains("Realm, Crime"), "OE1 the first time it names the page where it stands, never again")
	h.ok(said.contains("the watch is coming") == (String(rec.get("hue_and_cry", "")) != "" and not (rec.get("witnesses", []) as Array).is_empty()), "OE1 it says of the watch what the record says")
	for _i in 90:
		await h.settle(1)
	h.ok(not _notices().contains("asking after you") or String(rec.get("hue_and_cry", "")) == "", "OE1 nothing on top of it: %s" % _notices())
	h.ok(not v.hud.awareness_eye.words().contains("saw what you did"), "OE1 the eye does not repeat it: '%s'" % v.hud.awareness_eye.words())
	# OE2, OE3
	for planted: bool in [false, true]:
		ValleyDeedsPresenter.planted_cry_in_notice = planted
		v.hud.forget_toasts()
		v.hud._status_toast_lbl.text = ""
		v.hud._update_said(9.0)                  # what the theft itself made them cry is over
		pr._cry_over(int(who["id"]), "Maelis", "Hey! That's not yours!")
		if planted:
			h.ok(_notices().contains("not yours"), "OE4 planted: the cry is a notice again")
			continue
		h.ok(not _notices().contains("not yours") and v.hud.said_over().any(func(l: String) -> bool: return l.contains("not yours")), "OE2 the cry stands with her: %s" % str(v.hud.said_over()))
		pr._cry_over(int(who["id"]), "Maelis", "Stop, thief!")
		h.ok(v.hud.said_over().filter(func(l: String) -> bool: return l.contains("yours") or l.contains("thief")).size() == 1, "OE3 one mouth, one word at a time")
		var cam := v.get_viewport().get_camera_3d()
		if cam != null:
			var fwd := -cam.global_basis.z
			var at := cam.global_position + fwd * 5.0 - Vector3.UP * 2.05
			v.hud.say_over(func() -> Vector3: return at, "Ahead", "Over here!")
			var back := cam.global_position - fwd * 5.0
			v.hud.say_over(func() -> Vector3: return back, "Behind", "Wait!")
			var now := v.hud.said_over()
			h.ok(now.has("Over here!") and now.has("Behind: Wait!"), "OE2 in sight without the name, out of sight with it: %s" % str(now))
			var room := Rect2(Vector2.ZERO, v.hud._root.size)
			h.ok(v.hud._said_over.all(func(d: Dictionary) -> bool: return room.encloses((d["lbl"] as Control).get_rect())), "OE2 all of it on the picture")
		v.hud._update_said(9.0)
		h.ok(v.hud.said_over().is_empty(), "OE3 it goes by itself")
	ValleyDeedsPresenter.planted_cry_in_notice = false
	await _one_fall()
	quit(await h.finish("ONE_EVENT_SUMMARY"))


func _one_fall() -> void:
	var bar: NoticeToastBar = v.hud_orchestrator.notice_toast_bar
	var feed := bar.feed
	bar.set_held(false)
	var n := 0
	for how: String in ["card first", "notice first", "another", "planted"]:
		bar.clear_toasts()
		NoticeToastBar.planted_says_twice = how == "planted"
		n += 1
		var lord := "Lord Number%s" % ["One", "Two", "Three", "Four"][n - 1]
		var line := "%s lies among the hearth-men, and this time stays there." % lord
		v.hud.show_combat_target(lord, 0.0, "Down", 5.0)
		if how != "notice first":
			bar.card_tells("Somebody Else" if how == "another" else lord)
		feed.push_deed(0, "Defeat", {"event_id": (15 << 56) | (900 + n), "settlement_id": 0, "player_settlement_id": 0, "in_settlement": true, "is_actor": true, "toast_when_override": true, "witnessed": true,
			"tick": 500 + n, "now_ms": bar._elapsed_ms + 5000, "importance": 0.98, "text": line, "player_caused": true})
		bar.poll(bar._elapsed_ms + 60000)
		var stood := "\n".join(PackedStringArray(bar.active_toast_texts())).contains(lord)
		if how == "notice first":
			h.ok(stood, "OE5 %s: it stands until the card comes" % how)
			bar.card_tells(lord)
			stood = "\n".join(PackedStringArray(bar.active_toast_texts())).contains(lord)
		h.ok(stood == (how in ["another", "planted"]), "OE5 %s: %s" % [how, str(bar.active_toast_texts())])
		h.ok((v.hud._target_timer > 0.0) == (how in ["another", "planted"]), "OE5 %s: the bar with \"Down\" %s" % [how, "goes" if v.hud._target_timer <= 0.0 else "stays"])
		h.ok(str(feed.get_journal(0)).contains(lord), "OE5 %s: the journal has it" % how)
	NoticeToastBar.planted_says_twice = false

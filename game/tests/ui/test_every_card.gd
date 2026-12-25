extends SceneTree
## Every card the lanes of the one tree put before a player (docs/cloud/t/SCREENS.md has the table), in the real valley,
## by its own lane's opener and with the words and numbers of a running world. For each, on each screen measured:
##
##   opens     the card stands, on the shared interaction card
##   words     no word cut, off the page or broken in two (TextFitAudit) at the player's text size
##   shape     it keeps the safe margin and the middle frame, is no strip, and its lines can be read (PageShapeAudit)
##   focus     something on it has the focus, and that thing is in view
##   pad       the d-pad reaches everything on it (PadReachAudit)
##   stop      while it stands the hero does not walk; B puts it away and he walks again
##
## Screens: 1600x900 and 2100x900 (16:9 and 21:9) at text 1.0, and the largest text on its smallest canvas.
##   PF        planted faults: a card stuck to the far side of a wide screen, a strip, a line without end, a card that
##             keeps the hero standing after B: each is caught
##   godot --headless --path game --script res://tests/ui/test_every_card.gd   (exit = failures)
##   CARD_ONLY="court" in the environment walks only the cards whose name holds the word.

const Host := preload("res://tests/ui/text_fit_host.gd")
const Shape := preload("res://polish/page_shape_audit.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")
const EXEMPT := {"Close": "B closes the card"}
const SCREENS := [{"text": 1.0, "canvas": Vector2i(1600, 900), "pad": true}, {"text": 1.0, "canvas": Vector2i(2100, 900), "pad": false},
	{"text": 1.75, "canvas": Vector2i.ZERO, "pad": true}]

var h: Host
var v: LivingValley
var pad_too := true
var walked := {}
var only := ""
var nobody := {}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	print("=== test_every_card ===")
	only = OS.get_environment("CARD_ONLY")
	h = Host.new(self)
	v = await h.open_valley("every_card")
	v.atmosphere_rig.set_hour(10.0, true)
	v.ai_director.set_hour(10.0)
	await h.settle(20)
	_ready_the_world()
	for row: Dictionary in SCREENS:
		var canvas: Vector2i = row["canvas"]
		if canvas == Vector2i.ZERO:
			canvas = Vector2i(AccessibilityLive.smallest_canvas(float(row["text"])))
		await h.set_row(float(row["text"]), canvas)
		h.row_tag = "%.2f %dx%d " % [h.TEXT_MAX, h.CANVAS.x, h.CANVAS.y]
		pad_too = bool(row["pad"])
		for c: Array in _cards():
			if only == "" or String(c[0]).contains(only):
				await _walk(String(c[0]), c[1])
	if only == "":
		await _planted()
		h.ok(walked.size() >= 60, "ALL %d different cards were opened and walked" % walked.size())
	quit(await h.finish("EVERY_CARD_SUMMARY"))


func _p(name: String) -> Object:
	return ValleyLife.of(v).provider(name)


## Coin for the priced choices, and what must have begun before a card has anything to say.
func _ready_the_world() -> void:
	var s: ValleySession = v.session
	s.surfaces.credit_coin(0, 900)
	if s.purse != null:
		s.purse.reconcile(0)


# ------------------------------------------------------------------ the walk

func _card() -> Control:
	var c: Control = v.hud_orchestrator.interaction_card
	return c if c != null and bool(c.call(&"is_open")) else null


func _put_away() -> void:
	ValleyTalk.of(v).close()
	for _i in 3:
		if _card() == null:
			break
		await h.pad(JOY_BUTTON_B)
	if _card() != null:
		v.hud_orchestrator.close_interaction_card()
	v.sync_modal_input_state(true)
	await h.settle(1)


func _walk(tag: String, opener: Callable) -> void:
	await _put_away()
	opener.call()
	await h.settle(3)
	var c := _card()
	if c == null and nobody.has(tag.get_slice(" / ", 1)):
		return
	if not h.ok(c != null, h.row_tag + tag + ": the card opens"):
		return
	walked[tag] = true
	var win := c.get(&"window") as Control
	await h.fit(tag, win)
	var shape: Array = Shape.scan(win, c.call(&"card_rect"), Vector2(h.CANVAS))
	h.ok(shape.is_empty(), "%s%s: stands well on the screen%s" % [h.row_tag, tag, (": " + Shape.summary(shape)) if not shape.is_empty() else ""])
	_focus(tag, c)
	h.ok(not v.player_ctrl.input_enabled, h.row_tag + tag + ": the hero stands while it is read")
	if pad_too:
		var r: Dictionary = await Host.Reach.reach(win, h.vp, EXEMPT)
		var un: Array = r["unreachable"]
		h.ok(r["start"] != null and un.is_empty(), "%s%s: %d things on it, all reached by the d-pad%s" % [h.row_tag, tag, (r["interactive"] as Array).size(),
			" MISSED " + String(r["unreachable_names"]) if not un.is_empty() else ""])
	await h.pad(JOY_BUTTON_B)
	await h.settle(2)
	h.ok(_card() == null and v.player_ctrl.input_enabled, "%s%s: B puts it away and he walks again (card %s, walks %s)" % [h.row_tag, tag,
		"gone" if _card() == null else "stands", str(v.player_ctrl.input_enabled)])


## The focus is on the card and what holds it can be seen (a scroll box shows it).
func _focus(tag: String, c: Control) -> void:
	var fo := h.vp.gui_get_focus_owner()
	var on := fo != null and c.is_ancestor_of(fo)
	var seen := on and Rect2(Vector2.ZERO, Vector2(h.CANVAS)).grow(1.0).encloses(fo.get_global_rect())
	var p: Node = fo.get_parent() if on else null
	while p != null and p != c:
		if p is ScrollContainer:
			var box := (p as Control).get_global_rect().grow(2.0)
			var r := fo.get_global_rect()
			seen = seen and (box.encloses(r) or (r.size.y > box.size.y and box.intersects(r)))
		p = p.get_parent()
	h.ok(seen, "%s%s: the focus stands where it is seen (%s)" % [h.row_tag, tag, String(fo.name) if fo != null else "nowhere"])


# ------------------------------------------------------------------ the cards, lane by lane

func _cards() -> Array:
	var out: Array = []
	_people(out)
	_town(out)
	_realm(out)
	_wild(out)
	_road(out)
	_life(out)
	return out


func _people(out: Array) -> void:
	var cl := _p("companions") as ValleyCompanionLife
	var cp: CompanionParty = cl.party(v)
	for cid: String in cp.catalog.keys():
		if not (cl.call(&"_cand_def", cid) as Dictionary).is_empty():
			out.append(["companion asks to join " + cid, cl.open_recruit_card.bind(v, cid)])
			if not ((cl.call(&"_cand_def", cid) as Dictionary).get("talk", {}) as Dictionary).is_empty():
				out.append(["companion's question " + cid, cl.open_talk_card.bind(v, cid)])
	if cp.get_party(0).is_empty():
		cp.recruit_companion(0, "comp_bram")
	if not cp.get_party(0).is_empty():
		var who := String((cp.get_party(0)[0] as Dictionary)["companion_id"])
		out.append(["companion", cl.open_companion_card.bind(v, who)])
		out.append(["companion's gear", cl.open_gear_card.bind(v, who)])
	var sl := _p("skills") as ValleySkillsLife
	out.append(["drill-master", sl.open_trainer_card.bind(v)])
	var sb := _p("skill_book") as ValleySkillBookLife
	out.append(["choice by the fire", func() -> void:
		sb.ensure(v)
		var book: SkillBook = sb.get(&"_book")
		if book != null and not bool(sb.call(&"_has_choices")):
			for i in 60:
				book.practise(0, String(book.skill_order[0]), 400.0, "every_card_%d" % i)
		sb.open_choice_card(v)])


func _town(out: Array) -> void:
	var hall := _p("factions") as ValleyFactionHall
	hall.set(&"lv", v)
	out.append(["council hall", hall.open_hall])
	out.append(["council hall / motions", hall.call.bind(&"_open_motions_card")])
	out.append(["council hall / members' room", hall.call.bind(&"_open_room")])
	out.append(["council hall / whom to win over", func() -> void:
		_motion(hall)
		hall.call(&"_open_lobby_card")])
	out.append(["council hall / vote", func() -> void:
		_motion(hall)
		hall.call(&"_open_vote_card")])
	var hl := _p("property") as ValleyHomesLife
	var homes: ValleyHomes = hl.call(&"_homes", v)
	hl.set(&"_lv", v)
	var bids: Array = homes.site_ids().map(func(site: String) -> int: return int(homes.house(site)["bid"]))
	if not bids.is_empty():
		var bid := int(bids[0])
		out.append(["house for sale", hl.open_sale.bind(v, bid)])
		out.append(["home", hl.open_home.bind(v, bid)])
		out.append(["home taken for tax", hl.open_seized.bind(v, bid)])
		out.append(["home's chest", hl.open_chest.bind(v, bid)])
	var tl := _p("townlife") as TownLife
	var kinds := {}
	for b: Dictionary in tl.businesses(v):
		if not kinds.has(String(b["kind"])):
			kinds[String(b["kind"])] = true
			out.append(["business " + String(b["kind"]), tl.open_card.bind(v, b)])
	var law := _p("law") as ValleyLawLife
	out.append(["lock-up", law.open_cell.bind(v)])
	out.append(["assize", law.open_court.bind(v)])
	out.append(["assize / verdict", law.open_verdict.bind(v, "Guilty", "You are fined forty copper and sent on your way with a warning before the whole square.", false)])
	out.append(["behind the Flagon", law.open_fence.bind(v)])
	var ct := ValleyCourt.of(v)
	out.append(["magistrate's bench", ct.open_card.bind("court_bench", 0)])
	out.append(["stocks", ct.open_card.bind("stocks", 0)])
	var dk: Array = ct.docket(int(ct.call(&"_sid")))
	if not dk.is_empty():
		out.append(["case before the bench", ct.call.bind(&"_present", ct.call(&"_case_spec", dk[0]))])
		out.append(["judgment", ct.call.bind(&"_present", ct.call(&"_done_spec", {"case": dk[0], "coin": 40, "kin_names": "Marta Fenn, Oswin Fenn", "kin_delta": -4, "verdict_words": "fined"}))])
	else:
		h.ok(false, h.row_tag + "court: the docket has a case to read")
	var lw := ValleyLordWorks.of(v)
	for ref: String in ["tax_notice", "levy", "works_scaffold", "works_rampart"]:
		out.append(["lord's works " + ref, lw.open_card.bind(ref)])
	for ws: Dictionary in v.pillar_hub.list_waystones():
		out.append(["waystone " + String(ws.get("id", "")), v.action_interact_waystone.bind(String(ws.get("id", "")), false)])


## A motion lies before the council (the lobby and the vote have one to speak of).
func _motion(hall: ValleyFactionHall) -> void:
	var c := hall.council()
	var fid := c.home(0)
	if c.open_motions(fid).is_empty():
		var fl := c.ledger()
		var rep: Dictionary = ((fl.get(&"_slots") as Dictionary)[0]["factions"] as Dictionary)[fid]
		rep["rank_index"] = 5
		rep["standing"] = 700
		var r := fl.propose_motion(0, fid, String(ValleyCouncil.wired_motions()[0]))
		if not bool(r.get("ok", false)):
			print("  INFO no motion lies before the council of '%s': %s" % [fid, str(r)])


func _realm(out: Array) -> void:
	var sg := ValleySiege.of(v)
	out.append(["siege", func() -> void:
		if not sg.is_besieged():
			var s: Object = v.session
			var sid := int(v.session.active_settlement_id)
			sg.begin(s, sid, 0, 0, 0, Vector2(1, 0), true)
		sg.open_card(0)])
	out.append(["notice board", v.deeds_presenter.open_board])
	out.append(["granary", v.deeds_presenter.open_granary])
	var wc := ValleyWarCampaign.of(v)
	for row: Array in _war_specs(wc):
		out.append(["war / " + String(row[0]), _war_card.bind(wc, String(row[0]), row[1])])
	out.append(["muster field", ValleyMusterField.of(v).open_card.bind(0)])
	out.append(["sellswords", ValleySellswords.of(v).open_card.bind(0)])
	out.append(["war band", ValleyWarBand.of(v).open_muster_card.bind(0)])
	var rv := v.get_node_or_null(RealmArrivalsView.NODE_NAME) as RealmArrivalsView
	if rv != null and rv.collectors() != null:
		var rc := rv.collectors()
		out.append(["tax collector", _spec_card.bind(rv, func() -> Dictionary:
			if not rc.collector_here():
				rc.call(&"_open_visit", int(v.session.chronicle.call(&"get_tick"))) if not rc.visit.is_empty() else null
			return rc.tithe_card(0))])
		out.append(["bridge-warden", _spec_card.bind(rv, rc.toll_card.bind(0))])
		out.append(["refugee", _spec_card.bind(rv, rc.refugee_card.bind({"name": "Osgyth Pennywhistle", "from": "Queniathas", "why": "the siege",
			"kin": "a sister at the mill"}))])


## The war's own cards, put on its own card as `_show_next` does (their moments last days).
func _war_card(wc: ValleyWarCampaign, kind: String, spec: Dictionary) -> void:
	var q: Array = wc.get(&"_queue")
	q.clear()
	wc.set(&"_card_kind", kind)
	_spec_card(wc, func() -> Dictionary: return spec)


## Puts a lane's spec on a presenter of its owner's kind, bound as they all are.
func _spec_card(owner_node: Node, make: Callable) -> void:
	var pr := owner_node.get_node_or_null("EveryCard") as InteractionCardPresenter
	if pr == null:
		pr = InteractionCardPresenter.new()
		pr.name = "EveryCard"
		owner_node.add_child(pr)
		pr.dismissed.connect(func() -> void: v.sync_modal_input_state(true))
	pr.bind(v.hud_orchestrator, 0)
	pr.present(make.call())
	v.sync_modal_input_state(true)


func _war_specs(wc: ValleyWarCampaign) -> Array:
	var q: Array = wc.get(&"_queue")
	q.clear()
	var war := {"key": "w", "enemy_name": "Empire of Norunric", "score": 12, "won": 3, "lost": 1, "upkeep_day": 140, "town": 1, "row": {"answer": [
		{"realm_name": "Kingdom of Queniathas", "men": 1200}, {"realm_name": "League of the Salt Fords", "men": 640}]}}
	wc.call(&"_offer_news", 0, "fallen", "w", "the crown of Belorgard has fallen to the Empire of Norunric, and its banners come down at first light.")
	wc.call(&"_offer_news", 0, "dictated", "w", "peace is dictated by the Empire of Norunric: two towns change hands and the treasury pays 1,250 crowns.")
	var out: Array = []
	for one: Dictionary in q:
		out.append([String(one["kind"]), one["spec"]])
	q.clear()
	out.append(["answer", {"title": ValleyWarCampaign.words("answer.title"), "subtitle": "Kingdom of Queniathas against %s" % war["enemy_name"],
		"body": ValleyWarCampaign.words("answer.body") % [DirectiveDesk.answer_names(war["row"]["answer"]), String(war["enemy_name"])],
		"facts": [{"k": "Our host", "v": "900 men"}, {"k": String(war["enemy_name"]), "v": "1400 men"}, {"k": "Kingdom of Queniathas", "v": "1200 men"}, {"k": "League of the Salt Fords", "v": "640 men"}],
		"choices": [{"id": "stand", "text": ValleyWarCampaign.words("answer.stand"), "hint": ValleyWarCampaign.words("answer.stand.hint"), "enabled": true},
			{"id": "recall", "text": ValleyWarCampaign.words("answer.recall"), "hint": ValleyWarCampaign.words("answer.recall.hint"), "enabled": true}],
		"show_hints": true, "realm_material": ValleyWarCampaign.words("card_material")}])
	out.append(["terms", {"title": "%s sues for peace" % war["enemy_name"], "subtitle": "Terms of peace", "body": ValleyWarCampaign.words("terms_body_won") % String(war["enemy_name"]),
		"facts": [{"k": "The war", "v": "3 won, 1 lost (score 12)"}, {"k": "The treasury", "v": ValleyWarCampaign.words("treasury") % 12400}, {"k": "It costs", "v": ValleyWarCampaign.words("a_day") % 140}],
		"choices": [{"id": "a", "text": "Take the town of Queniathas and end the war", "hint": "They give up the town and its lands", "enabled": true},
			{"id": "b", "text": "Take tribute for a year", "hint": "Forty crowns a month", "enabled": true}, {"id": "fight_on", "text": "Fight on", "hint": ValleyWarCampaign.words("fight_on.hint") % 140, "enabled": true}],
		"show_hints": true, "realm_material": ValleyWarCampaign.words("card_material")}])
	return out


func _wild(out: Array) -> void:
	var vp := _p("places") as ValleyPlaces
	vp.live_to_today(v)
	var pk := {}
	for row: Dictionary in vp.plan_list:
		pk[String(row.get("poi", ""))] = row
	for poi: String in pk:
		out.append(["wild place " + poi, vp.open_card.bind(v, "place", String((pk[poi] as Dictionary)["id"]), {})])
	var nk := {}
	for n: Dictionary in vp.nest_list:
		if not nk.has(String(n["kind"])):
			nk[String(n["kind"])] = true
			out.append(["wild " + String(n["kind"]), vp.open_card.bind(v, String(n["kind"]), String(n["id"]), {})])
	var vl := _p("villains") as ValleyVillains
	vl.sync(v)
	var roll: VillainRoll = vl.call(&"_roll", v)
	if roll != null and not roll.order.is_empty():
		for spot: String in ["board", "lair", "patrol", "contact"]:
			out.append(["villain / " + spot, func() -> void:
				vl.set(&"_lv_ref", weakref(v))
				vl.set(&"_ctx", {"spot": spot, "vid": roll.order[0]})
				vl.set(&"last_result", {})
				vl.call(&"_present", v)])
	var we := _p("wild") as WildEncounters
	var doc := WildEncounterDirector.doc()
	for kind: String in (doc.get("kinds", {}) as Dictionary).keys():
		out.append(["met on the way / " + kind, func() -> void:
			var pos := v.player_actor.global_position
			var place := we.place_info(v, pos)
			var read := we.read_world(v, place)
			var e: Dictionary = we.call(&"_make", v, kind, read, place, {}, 0, RoadLife.now_min(v), pos + Vector3(4, 0, 0))
			if e.is_empty():
				print("  INFO %s: nobody here to cast it with" % kind)
				nobody[kind] = true
			else:
				(we.get(&"_live") as Dictionary)[0] = e
				we.open_card(v)])


func _road(out: Array) -> void:
	var rl := _p("roadlife") as RoadLife
	var seen := {}
	for p: Dictionary in rl.parties_near(v, v.player_actor.global_position, 4000.0):
		var kind := String(p.get("kind", ""))
		if seen.has(kind):
			continue
		seen[kind] = true
		out.append(["on the road / " + kind, rl.open_card.bind(v, p)])
		if seen.size() == 1:
			out.append(["on the road / trade", func() -> void:
				rl.open_card(v, p)
				rl.call(&"_present_trade", v, "")])
	var rt := ValleyRoadTravel.of(v)
	out.append(["waypost", rt.open_post.bind(0)])
	out.append(["counting house", rt.open_bank.bind(0)])
	out.append(["ferry", func() -> void:
		if not bool(rt.open_ferry(0).get("ok", true)):
			rt.open_post(0)])
	out.append(["news of the road", rt.call.bind(&"_present_news", 0, {"to_name": "Queniathas", "from_name": "Belorgard", "date": "Day 4, month 8",
		"news": {"lead": "You come in by the north gate with the dust of three days on your boots.", "heard": ["The salt ford is held by a new warden.", "Two carts were lost at the milestone."],
			"prices": ["Salt is dear here: 9 against 5 at home."]}}, "The road was quiet.")])
	var eb := ValleyEconomyBinding.of(v)
	if eb != null and eb.caravans != null:
		var cv: Array = eb.caravans.parties()
		if not cv.is_empty():
			out.append(["caravan", eb.open_caravan_card.bind(int((cv[0] as Dictionary).get("traffic_id", 0)))])
	var ws := _p("wayside") as WaysideLife
	var wk := {}
	for sc: Dictionary in ws.scenes_now(v):
		if not wk.has(String(sc["kind"])):
			wk[String(sc["kind"])] = true
			out.append(["wayside " + String(sc["kind"]), ws.open_card.bind(v, sc)])


func _life(out: Array) -> void:
	var fam := ValleyFamily.of(v)
	for kind: String in ["table", "stage", "wedding"]:
		out.append(["family / " + kind, fam.open_card.bind(0, kind)])
	var land := ValleyLand.of(v)
	for id: String in land.places.keys():
		out.append(["land / " + id, land.open_card.bind(0, id)])
	var st := _p("stories") as ValleyStories
	st.sync(v)
	var e: StoryEngine = ValleyStories._engine(v)
	var snap := ValleyStories.snapshot(v.session)
	for lid: String in e.line_ids():
		var def := StoryEngine.line(lid)
		for sid: String in (def.get("stages", {}) as Dictionary).keys():
			# On the wide screen and with large words the longest stage of each story stands for the rest of it.
			if not pad_too or h.TEXT_MAX > 1.0:
				if sid != _longest_stage(def):
					continue
			out.append(["story %s / %s" % [lid, sid], _story.bind(st, e, snap, lid, sid)])
	out.append(["singer", func() -> void: st.use_interact_target(v, {"singer": true})])


static func _longest_stage(def: Dictionary) -> String:
	var best := ""
	var n := -1
	for sid: String in (def.get("stages", {}) as Dictionary).keys():
		var st: Dictionary = (def["stages"] as Dictionary)[sid]
		var size := String(st.get("body", "")).length() + 60 * (st.get("choices", []) as Array).size()
		if size > n:
			n = size
			best = sid
	return best


func _story(st: ValleyStories, e: StoryEngine, snap: Dictionary, lid: String, sid: String) -> void:
	var was: Dictionary = e.runs(0).duplicate()
	var cast := e.cast_line(snap, lid)
	var past: Dictionary = snap.get("past", {})
	e.runs(0)[lid] = {"line": lid, "state": "active", "stage": sid, "cast": cast,
		"vars": {"past": String(past.get("preset", "")), "tie": String(past.get("tie", "")), "family": String(past.get("family", ""))},
		"started": e.day - 40, "stage_day": e.day - 40, "clock_due": -1, "history": [], "ending": "", "notes": [], "world": {}, "seen": e.day}
	st.set(&"_lv_ref", weakref(v))
	st.set(&"_ctx", {"line": lid})
	st.set(&"last_result", {})
	st.call(&"_present", v)
	e.runs(0).clear()
	e.runs(0).merge(was)


# ------------------------------------------------------------------ planted faults

func _planted() -> void:
	await h.set_row(1.0, Vector2i(2100, 900))
	h.row_tag = "PF "
	var canvas := Vector2(h.CANVAS)
	var kinds := func(found: Array) -> Array: return found.map(func(f: Dictionary) -> String: return String(f["kind"]))
	h.ok((kinds.call(Shape.scan(null, Rect2(1528, 60, 540, 700), canvas)) as Array) == ["aside"], "PF1 a card stuck to the far side of a 21:9 screen is caught")
	h.ok((kinds.call(Shape.scan(null, Rect2(900, 40, 200, 800), canvas)) as Array) == ["thin"], "PF2 a strip of a card is caught")
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.text = "A road that has no end is a hard thing to walk, and a line that has no end is as hard to read, for ".repeat(12)
	l.size = Vector2(1900, 200)
	h.vp.add_child(l)
	await h.settle(2)
	var holder := Control.new()
	h.vp.remove_child(l)
	holder.add_child(l)
	h.vp.add_child(holder)
	await h.settle(2)
	h.ok((kinds.call(Shape.scan(holder, Rect2(400, 100, 1000, 600), canvas)) as Array) == ["long"], "PF3 lines without end are caught (%s)" % str(Shape.scan(holder, Rect2(400, 100, 1000, 600), canvas)))
	holder.queue_free()
	# A lane that hides its card without telling the valley leaves the hero standing.
	v.deeds_presenter.open_board()
	await h.settle(2)
	v.hud_orchestrator.interaction_card.visible = false
	await h.settle(2)
	h.ok(not v.player_ctrl.input_enabled, "PF4 a card hidden behind the valley's back keeps the hero standing, and the walk's check sees it")
	v.hud_orchestrator.interaction_card.visible = true
	await _put_away()

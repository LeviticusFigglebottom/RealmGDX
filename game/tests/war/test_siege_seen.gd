extends "res://tests/w_travel/test_w_far_haggle_live.gd"
## Cloud U (lead, INBOX_U 29 December): what a player sees of a siege, from New Journey, in a town of the open country, by the interact
## key and the cards' buttons: its prices, its shut stalls, its empty streets and fields, its talk, the camp, and its end.
##   SS1  before: the stall trades at the town's price, people are out in the early afternoon
##   SS2  besieged: the camp stands round that town; the stall's card says why nobody trades and sells nothing
##   SS3  hardly anybody is out of doors at the same hour (planted: the peaceful day's count fails the row)
##   SS4  whoever is met in the hour they come out speaks of it
##   SS5  at the lines he buys a truce; the stall opens, and food is dearer than before by more than the price itself moved
##        (planted: with the country's stalls blind to a siege, as they were, food costs the town's plain price)
##   SS6  forty men do not offer battle to nine hundred round the town he stands in; six hundred do (planted: the old rule)
##   SS7  the town falls: the camp is gone, the stall trades, food is still dearer than plain; people are out again
##   SS8  what the siege did to the prices is there after a quick save and load
##   SS10 the end is told as the Chronicle has it: sacked where the host stormed the town and left it (test_siege_sack), lifted else
##   SS9  the console's `siege` (debug builds, for a film) does the same in a town of the country: the stall shut, the people in; `siege lift` ends it
##   godot --headless --path game --script res://tests/war/test_siege_seen.gd

const WW := preload("res://tests/war/war_worlds.gd")
const HOUR := 14
const DAYS := 40

var sid := 0


## The parent's journey, in the first world where a town with food on its stalls can be besieged.
func _run() -> void:
	print("== what a player sees of a siege ==")
	_tmp_root = OS.get_user_data_dir().path_join("siege_seen_tmp")
	_rm_tree(_tmp_root)
	DirAccess.make_dir_recursive_absolute(_tmp_root)
	OS.set_environment("REALM_REGION", "1")
	for sd: int in [3, 5, 7, 11, 2]:
		var la := _make_launcher("s%d" % sd)
		await _frames(3)
		v = await _land_at_war(la, sd)
		if v != null:
			await _dismiss_start_question(v)
			await _frames(10)
			sf = v.session.surfaces
			at = _besiegeable(v.session.chronicle)
			print("  SETUP: seed %d, %s" % [sd, ("%s can be besieged" % v.session.settlement_name(at)) if at != 0 else "no town for it"])
			if at != 0:
				_gate("SS0", true, "New Journey boots the valley, the country on")
				await _far()
		la.return_to_menu()
		await _frames(3)
		if at != 0:
			break
		la.queue_free()
		await _frames(3)
	_gate("SS0", at != 0, "a world with a town for it")
	_rm_tree(_tmp_root)
	print("SIEGE SEEN: %d/%d passed" % [_passed, _passed + _failed])
	quit(0 if _failed == 0 else 1)


var at := 0


## New Journey, "A Land at War" (its hosts are in the field: in a realm at peace none comes as far as these towns within weeks).
func _land_at_war(la: RealmLauncher, sd: int) -> LivingValley:
	var menu := la.menu_node
	menu.select_experience("war")
	menu.set_world_seed(sd)
	menu.start_watch_world(5)
	var ch0: Object = menu.watch_mode.ch
	var gen := menu.spawn_picker.generate_backgrounds(ch0, int((menu.spawn_picker.inspect_settlements(ch0)[0] as Dictionary).id), 0)
	menu.spawn_picker.select_background(0, String(((gen.get("backgrounds", []) as Array)[0] as Dictionary).id))
	menu.launch_new_world()
	await _frames(6)
	return la.active_world as LivingValley


func _vs() -> ValleySiege:
	return ValleySiege.of(v)


func _hour_to(h: float) -> void:
	var now := posmod(ValleyOrientation.visible_minute(v), 1440)
	ValleyOrientation.pass_minutes(v, posmod(int(h * 60.0) - now, 1440))
	await _frames(90)


func _town() -> SettlementCrowd.Town:
	var c := SettlementTalk.crowd_of(v)
	for t: SettlementCrowd.Town in (c.towns if c != null else []):
		if int(t.rec.get("settlement_id", 0)) == sid:
			return t
	return null


## [out of doors, all] of those who live there, the watch left out.
func _out() -> Array:
	var tw := _town()
	if tw == null:
		return [0, 0]
	var folk := tw.agents.filter(func(a: SettlementCrowd.Agent) -> bool: return not a.r.has("watch"))
	return [folk.filter(func(a: SettlementCrowd.Agent) -> bool: return a.phase != SettlementCrowd.PH_INDOORS).size(), folk.size()]


func _besieged() -> bool:
	return _vs().is_besieged() and int(_vs().state().siege.sid) == sid


## The first stall of the town whose card opens by the key; its food (or whatever it sells) and price: [point, good, price].
func _counter(want := "") -> Array:
	for pt: Dictionary in _stalls():
		var ids := await _open(pt)
		for id: String in ids:
			var g := id.trim_prefix("buy:")
			if id.begins_with("buy:") and (g == want or (want == "" and g in ["grain", "meat_fish"])):
				var w := _ware(id)
				await _shut()
				return [pt, g, int(w[1])]
		await _shut()
	return []


## As the parent's, with whatever card the days brought put away first, and more than one try: people stand about a stall that is kept.
func _open(pt: Dictionary) -> Array[String]:
	var seen: Array = []
	for _try in 4:
		await _esc_out(v)
		var ids := await super(pt)
		if ids.any(func(x: String) -> bool: return x.begins_with("buy:")):
			return ids
		seen.append("%s %s" % [v.interact_prompt(), str(ids)])
		await _frames(120)
	print("  no trade at %s: %s" % [str((pt["pos"] as Vector3).round()), str(seen)])
	return []


## What he reads at the stall, by the key, while nobody trades.
func _refused(pt: Dictionary) -> String:
	var spot: Vector3 = pt["pos"]
	for k in 8:
		await _stand(v, spot + Vector3(sin(TAU * k / 8.0), 0.0, cos(TAU * k / 8.0)) * 1.6, spot)
		if v.interact_prompt().contains("Trade"):
			await _press_action(&"interact")
			for _i in 10:
				await _frames(1)
				var read := _screen()
				if read.contains("under siege"):
					return read
			return _screen()
	return "no prompt: " + v.interact_prompt()


## The words on the HUD now.
func _screen() -> String:
	var out: PackedStringArray = []
	for n: Node in v.hud.find_children("*", "Label", true, false):
		if (n as Label).is_visible_in_tree() and (n as Label).text != "":
			out.append((n as Label).text)
	return " / ".join(out)


## What the town's price would be without any siege (the Chronicle's and its land's, in season).
func _plain(good: String) -> int:
	var was := ValleySiege.planted_blind_stalls
	ValleySiege.planted_blind_stalls = true
	ValleySiege.apply_market(v.session)
	var rec: Dictionary = v.session.place_lands[sid]
	var p := sf.buy_price_for(v.local_slot, StringName(good), SettlementServices.open_market(sf, rec, v.session.chronicle, v.session))
	ValleySiege.planted_blind_stalls = was
	ValleySiege.apply_market(v.session)
	SettlementServices.open_market(sf, rec, v.session.chronicle, v.session)
	return p


## No seed promises a siege of a given town, so each is tried on a copy. A town of the country whose stalls sell food and which a copy of `ch` sees besieged within DAYS; 0: none.
func _besiegeable(ch: Object) -> int:
	var path := _tmp_root.path_join("try.chr")
	print("  copy: %s" % str(ch.call(&"save_snapshot", path)))
	for i in range(1, v.session.valley_map.hamlets.size()):
		var id := int((v.session.valley_map.hamlets[i] as Dictionary).get("settlement_id", 0))
		if not v.world.hamlet_in_country(i) or id == 0:
			continue
		var shelf: Dictionary = SettlementServices.shelves_of(v, id, ch, v.session).get("goods", {})
		if not (shelf.has("grain") or shelf.has("meat_fish")):
			print("  %s sells no food: %s" % [v.session.settlement_name(id), str(shelf.keys())])
			continue
		var c2: Object = ClassDB.instantiate("Chronicle")
		var got: Variant = c2.call(&"load_snapshot", path, DataRoot.schema_path())
		var d := WW.besiege(c2, id, 900, DAYS)
		print("  try %s: %s, besieged after %d days" % [v.session.settlement_name(id), str(got), d])
		if d >= 0:
			return id
	return 0


func _far() -> void:
	var s := v.session
	var slot := v.local_slot
	var ch: Object = s.chronicle
	v.enable_autosave = false
	_set_purse(v, 3000)
	var stall: Array = []
	var calm := [0, 0]
	var good := ""
	for i in range(1, s.valley_map.hamlets.size()):
		if at == 0 or int((s.valley_map.hamlets[i] as Dictionary).get("settlement_id", 0)) != at:
			continue
		var went := await _trip_via_waystone(v, i)
		await _settle_road(v, ValleyRoadTravel.find(v), slot)
		sid = int(s.active_settlement_id)
		if sid != at or _town() == null:
			print("  no way to %d: %s" % [i, str(went.get("error", ""))])
			break
		await _hour_to(HOUR)
		stall = await _counter()
		calm = _out()
		good = String(stall[1]) if not stall.is_empty() else ""
	_gate("SS1", not stall.is_empty() and int(calm[0]) >= 4, "in %s a stall sells food and people are out of doors" % s.settlement_name(sid), "%s; out %s" % [str(stall.slice(1)), str(calm)])
	if stall.is_empty():
		return
	print("  SETUP: besieged after %d days" % WW.besiege(ch, sid, 900, DAYS))
	s.sync_all()
	await _frames(60)
	await _hour_to(HOUR)
	for _i in 200:
		if _besieged() and _vs().props != null:
			break
		await _frames(1)
	var d := Vector2(_vs().camp_pos().x - _vs().middle().x, _vs().camp_pos().z - _vs().middle().z).length()
	var said := await _refused(stall[0])
	var sells := _card_ids(v).filter(func(x: String) -> bool: return x.begins_with("buy:") or x.begins_with("sell:"))
	await _shut()
	_gate("SS2", _besieged() and _vs().props != null and d > 40.0 and sells.is_empty() and said.contains("under siege"),
		"the camp lies round the town and the stall says why it sells nothing", "camp %.0f m out; %s; card '%s'" % [d, str(sells), said.replace("\n", " / ").left(200)])
	if not _besieged():
		return
	print("  PHOTO %s, seed %d, %s: town %s, camp %s, lines %s, works %s, watch %s, stall %s" % [s.settlement_name(sid), int(s.world_seed), str(ch.call(&"get_date")), str(_vs().middle().round()), str(_vs().camp_pos().round()),
		str(_vs().lines_pos().round()), str(_vs().wall_pos().round()), str(ValleySiegeLook.of(v).look.get("gate", "")), str((stall[0]["pos"] as Vector3).round())])
	print("  TOLD when it began: %s" % str(_vs().caption_log))
	print("  TOLD by the realm: %s" % str(s.realm_watch.log.slice(-6).map(func(l: Dictionary) -> String: return String(l.get("text", ""))) if s.realm_watch != null and s.realm_watch.get(&"log") is Array else []).left(1500))
	var ringed := _out()
	var empty := func(n: Array) -> bool: return int(n[0]) * 2 <= int(calm[0])
	_gate("SS3", empty.call(ringed), "hardly anybody is out of doors at the same hour", "%s before, %s now" % [str(calm), str(ringed)])
	_gate("SS3p", not empty.call(calm), "planted: the peaceful day fails that row")
	await _heard()
	await _truce(stall[0], good)
	await _odds(ch)
	await _end(ch, stall[0], good, int(calm[0]))


## SS4: in the hour they fetch water he speaks to those he meets, by the key.
func _heard() -> void:
	await _hour_to(10.7)
	print("  PHOTO the hour they come out: %s of doors" % str(_out()))
	var lines: Array = []
	var told := ""
	var words: Array = (JSON.parse_string(FileAccess.get_file_as_string(DataRoot.path("themes/fantasy/settlements/voices.json"))) as Dictionary).values().filter(func(x: Variant) -> bool: return x is Array)
	var of_siege: Array = []
	for rows: Array in words:
		for r: Variant in rows:
			if r is Dictionary and String((r as Dictionary).get("matter", "")) == "siege":
				of_siege.append(String(r["t"]).get_slice("{", 0).left(18))
	var talk := SettlementTalk.of(v)
	for a: SettlementCrowd.Agent in _town().agents.duplicate():
		if told != "" or lines.size() >= 24:
			break
		if a.phase == SettlementCrowd.PH_INDOORS or a.r.has("watch"):
			continue
		await _stand(v, Vector3(a.pos2.x + 1.3, 0.0, a.pos2.y), Vector3(a.pos2.x, 0.0, a.pos2.y))
		if not v.interact_prompt().contains("Talk"):
			continue
		await _press_action(&"interact")
		await _frames(6)
		for l: Dictionary in talk.last_response.get("lines", []):
			var t := String(l.get("text", ""))
			lines.append(t)
			if t.to_lower().contains("siege") or of_siege.any(func(w: String) -> bool: return w != "" and t.contains(w)):
				told = t
		await _esc_out(v)
		await _frames(4)
	_gate("SS4", told != "", "whoever he meets speaks of the siege", told if told != "" else str(lines).left(700))


func _lines_card() -> bool:
	for r: float in [0.8, 0.0, 1.6]:
		await _stand(v, _vs().lines_pos() + _vs().dir() * r, _vs().camp_pos())
		for _i in 60:
			await _frames(1)
			if _vs().last_prompt != "":
				await _press_action(&"interact")
				await _frames(4)
				if _vs()._card_open():
					return true
	return false


func _truce(pt: Dictionary, good: String) -> void:
	ValleyOrientation.pass_minutes(v, 3 * 1440)       # three days on
	await _hour_to(HOUR)
	var sev := ValleySiege.severity(v.session)
	var card := await _lines_card()
	var b := _vs()._card.has_method(&"is_open") and card and _vs().choices(v.local_slot).any(func(c: Dictionary) -> bool: return String(c.id) == "bargain" and bool(c.enabled))
	var c0 := sf.coin_of(v.local_slot)
	_vs()._card.choice_selected.emit("bargain")
	await _frames(4)
	_vs()._card.dismiss()
	await _frames(4)
	var paid := c0 - sf.coin_of(v.local_slot)
	await _open(pt)
	var now := int(_ware("buy:" + good)[1])
	await _shut()
	var plain := _plain(good)
	under = now
	var top: int = int(ValleySurfaces.BASE_PRICES[StringName(good)]) * ValleySurfaces.MAX_PRICE_MULT_BP / ValleySurfaces.BP
	var dear := func(p: int) -> bool: return p >= mini(top, plain + maxi(1, plain / 5))
	_gate("SS5", card and b and paid > 0 and sev >= 0.2 and dear.call(now) and now > 0, "under the truce he bought the stall trades, and food is dear",
		"ransom %d, severity %.2f, %s at %d, plain %d" % [paid, sev, good, now, plain])
	ValleySiege.planted_blind_stalls = true
	v.session.sync_all()
	await _open(pt)
	var blind := int(_ware("buy:" + good)[1])
	await _shut()
	ValleySiege.planted_blind_stalls = false
	v.session.sync_all()
	_gate("SS5p", plain >= top or not dear.call(blind), "planted: with stalls that know nothing of a siege it costs the plain price", "%d" % blind)


var under := 0


## The realm's battles with the two hosts set down before the town: theirs, 900 men, and the town's own of `men`.
class Field extends RealmBattle:
	var sid := 0
	var men := 40
	var foe := 0

	func armies() -> Dictionary:
		var t: Dictionary = _settlements().get(sid, {})
		var out := {}
		for r: Array in [[1, int(t.owner), men], [2, foe, 900]]:
			out[r[0]] = {"id": r[0], "owner": r[1], "troops": r[2], "x": int(t.x), "z": int(t.z), "goal": sid, "in_bubble": false}
		return out


## SS6: the town's own host beside the besiegers. The places of the hosts are by hand, the rule and the war are the game's.
func _odds(_ch: Object) -> void:
	var f := Field.new(v.session)
	f.sid = sid
	f.foe = int(_vs().state().siege.besieger_realm)
	var got: Array = []
	for r: Array in [[40, false], [600, false], [40, true]]:
		f.men = r[0]
		RealmBattle.planted_hopeless = r[1]
		got.append(not f.find_meeting(v.local_slot).is_empty())
	RealmBattle.planted_hopeless = false
	_gate("SS6", got == [false, true, true], "forty men offer no battle to nine hundred, six hundred do (planted: by the old rule forty did)", str(got))


func _end(ch: Object, pt: Dictionary, good: String, calm: int) -> void:
	# SETUP: their hosts are made ten times as strong, so that this siege ends soon, and in the common way: the town falls.
	var owner := int(ValleySiege.town_row(v.session, sid).get("owner", 0))
	for d in 90:
		if not _besieged():
			break
		for p: Dictionary in ch.call(&"get_parties"):
			if String(p.get("kind", "")) == "army" and int(p.owner) != owner:
				ch.call(&"debug_set_host_troops", int(p.id), 9000)
		ValleyOrientation.pass_minutes(v, 1440)
		if d % 10 == 0:
			print("  day %d of the end: %s" % [d, str(_vs().state().siege)])
		await _frames(40)
	# A day of rain, of rest or of a feast keeps people in as well: the week after shows it.
	var now := -1
	var plain := 0
	var out := [0, 0]
	for k in 7:
		await _hour_to(HOUR)
		var tw := _town()
		var tl := ValleyLife.of(v).provider("townlife") as TownLife
		await _open(pt)
		var asks := int(_ware("buy:" + good)[1])
		await _shut()
		var n := _out()
		print("  after, day %d: %s at %d, out %s; crises %s, day %s; row %s; the stall: '%s'" % [k, good, asks, str(n), str(tl.crises_at(v, "s%d" % sid)), str(tw.day).left(400),
			str(ValleySiege.town_row(v.session, sid)).left(420), SettlementServices.of(v).shut_line(pt)])
		if asks > now:
			now = asks
			plain = _plain(good)
		if int(n[0]) > int(out[0]):
			out = n
		if now > 0 and int(out[0]) * 2 > calm:
			break
		await _hour_to(HOUR - 1)
	var said := str(_vs().caption_log.slice(-2))
	_gate("SS7", not _besieged() and _vs().props == null and _vs()._ruins != null and now > plain and sf.closed_reason(StringName(SettlementServices.market_id(pt["rec"]))) == "" and int(out[0]) * 2 > calm,
		"the siege is over: the camp gone, the stall open, food still dear, people out again", "%s at %d (siege %d, plain %d); out %s; %s" % [good, now, under, plain, str(out), said])
	var sacks := (ch.call(&"events_since", 0, 0.5, false) as Array).filter(func(ev: Dictionary) -> bool: return String(PeopleEnums.EVENT_KINDS[int(ev.kind)]) == "Sacked"
		and int(ev.place) == sid and int(ev.tick) >= int(ValleySiege.aftermath(v.session, sid).get("since_tick", 1 << 60))).size()
	var ended := String(ValleySiege.aftermath(v.session, sid).get("outcome", ""))
	_gate("SS10", (sacks > 0) == (ended == "sacked") and said.contains("sacked") == (sacks > 0), "how it ended is told as the Chronicle has it", "%d sacks written, '%s'; %s" % [sacks, ended, said])
	print("  PHOTO after: works in ruins %s, burnt %s, %s" % [str(_vs()._ruins != null), str(ValleySiege.burnt_sites(v.session, sid)), str(ValleySiege.aftermath(v.session, sid))])
	var press := str(sf.siege_press)
	await _press_action(&"quick_save")
	await _frames(6)
	await _press_action(&"quick_load")
	await _frames(40)
	sf = v.session.surfaces
	_gate("SS8", press != "{}" and str(sf.siege_press) == press, "quick save and load keep what the siege did to the prices", "%s, then %s" % [press, str(sf.siege_press)])
	await _by_console(pt)


func _by_console(pt: Dictionary) -> void:
	await _hour_to(HOUR)
	var free := _out()
	var lk := ValleySiegeLook.of(v)
	var none: Array[String] = []
	var said: Dictionary = lk._console_siege(none, null)
	await _hour_to(HOUR)
	for _i in 200:
		if _vs().props != null:
			break
		await _frames(1)
	var told := await _refused(pt)
	var ringed := _out()
	var stood := _vs().props != null
	var word: Array[String] = ["lift"]
	var lifted: Dictionary = lk._console_siege(word, null)
	await _frames(30)
	_gate("SS9", bool(said.get("ok", false)) and stood and told.contains("under siege") and int(ringed[0]) < int(free[0]) and bool(lifted.get("ok", false)) and _vs().props == null,
		"a siege by the console is seen in the country too", "%s; out %s, then %s; '%s'" % [str(said), str(free), str(ringed), told.left(160)])

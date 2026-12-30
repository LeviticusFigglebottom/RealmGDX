extends SceneTree
## Cloud U laws (docs/cloud/u/LAWS.md): a law that costs and a law that forbids, played from New Journey.
##
## Title -> New Journey -> "The Open World" -> Begin Journey by button clicks (QA's driver); the player walks (its
## stepping walk), presses keys (Input.parse_input_event) and clicks card buttons.
##   READ     E at the notice board, "Read the laws of ...": four to six laws by name, why, whom they please; the laws abroad
##   PAYS     onto the bridge: the purse is lighter by the toll and the law is named; the warden's card names it too
##   FORBID   a spell worked in the square without the licence, by the cast key: a charge on the watch's sheet, the
##            law's own fine, the law named; F5/F9 keeps the charge; a second cast in the same hour is not charged again
##   LICENCE  bought at the board out of the one purse; F5/F9 keeps it; the next hour's spell is nobody's business
##   CURFEW   out in the square after the bell: the bell's words, the watch's question, "say you are going in"; out again:
##            the fine, paid; the law named each time; F5/F9 keeps the night's answer
##   WELL     the bucket costs a copper and says why
## Setup that is not a player act is printed as [SETUP]: the coin in the purse; which laws stand, where this world's
## realm has not the one the leg is about; the hour.
##   godot --headless --path game --script res://tests/laws/test_laws_journey.gd

const LJ := preload("res://tests/life/life_journey.gd")
const QP := preload("res://tests/qa/qa_play_common.gd")
const SEED := 11

var _checks := 0
var _fails := 0
var v: LivingValley = null
var p: QP = null
var heard: Array = []          # every toast the HUD showed


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(gate: String, what: String, cond: bool, detail := "") -> bool:
	_checks += 1
	if not cond:
		_fails += 1
		if v != null and is_instance_valid(v):       # where it stopped: the card, what the key means, where he stands
			print("     at %s, %s; modal %s; key: %s; card: %s" % [str(v.player_actor.global_position), p.clock(), v._is_any_modal_open(), str(v.interact_target().get("id", "")), str(p.read_card()).left(300)])
	print("%s [%s] %s%s" % ["PASS" if cond else "FAIL", gate, what, ("  (" + detail + ")") if detail != "" else ""])
	return cond


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _b() -> RealmLawBook:
	return RealmLawBook.of(v.session)


func _life() -> RealmLawLife:
	return RealmLawLife.of(v)


func _have() -> int:
	return p.purse()


func _purse_to(cp: int) -> void:
	ValleyManor.of(v.session).purse_move(v.local_slot, cp - _have())
	print("[SETUP] the purse holds %d" % _have())


## The laws this leg is about: the realm's own where they stand, else set beside its first ones.
func _need(tag: String) -> void:
	if _b().stands(tag):
		print("     %s stands here by the realm's own book" % tag)
		return
	var keep: Array = _b().here().map(func(l: Dictionary) -> String: return String(l.tag)).slice(0, 3)
	_b().pins = {0: keep + [tag]}
	_b().check(_b()._now())
	print("[SETUP] this realm has no such law; now it stands: %s" % String(_b().law(tag).name))


func _name(tag: String) -> String:
	return String(_b().law(tag).get("name", "?"))


func _board() -> bool:
	await p.close_all()
	var at := ValleyDeeds.NOTICE_BOARD_POS
	await p.run_to(at, 1.4)
	LJ.face(v, at)
	await _frames(3)
	await p.press(&"interact")
	await _frames(4)
	if String(p.read_card().get("title", "")) == "" or not JSON.stringify(p.read_card()).contains("\"laws\""):
		# The collector or a passer-by stood nearer: a step round the board.
		await p.close_all()
		LJ.stand(v, at + Vector3(0.0, 0.0, 1.2), at)
		await _frames(3)
		await p.press(&"interact")
		await _frames(4)
	var read: Dictionary = p.read_card()
	var got: String = await p.click_choice(["laws"])
	await _frames(4)
	print("     board: '%s' -> '%s' -> '%s'" % [str(read).left(260), got, str(p.read_card().get("title", ""))])
	return got == "laws"


func _spec() -> Dictionary:
	return p.card().get(&"_spec") as Dictionary if p.card_open() else {}


func _run() -> void:
	print("== the realm's laws, played ==")
	p = QP.new(self, "u_laws")
	var b: Dictionary = await p.boot("sandbox", SEED)
	v = p.v
	if not _ok("BOOT", "New Journey, \"The Open World\"", bool(b.get("ok", false)) and v != null):
		quit(1)
		return
	v.enable_autosave = false
	await _frames(20)
	print("     laws: %s" % ", ".join(PackedStringArray(_b().here().map(func(l: Dictionary) -> String: return "%s (%s)" % [l.name, l.tag]))))
	await _read()
	await _pays()
	await _forbid()
	await _curfew()
	await _well()
	print("laws_journey: %d/%d checks pass" % [_checks - _fails, _checks])
	p.launcher.queue_free()
	await _frames(4)
	quit(1 if _fails > 0 or _checks == 0 else 0)


# ------------------------------------------------------------------ READ

func _read() -> void:
	var opened: bool = await _board()
	if not _ok("READ", "E at the notice board, and a click on the laws", opened and _life().card_kind() == "page", str(p.read_card())):
		return
	var sp := _spec()
	var fs: Array = sp.get("facts", [])
	_ok("READ", "four to six laws, and the one on spells where that people has it, each by its name", fs.size() == _b().here().size() and fs.size() >= 4 and fs.size() <= 6 + int(_b().stands("magic_license")), String(sp.title))
	for f: Dictionary in fs:
		print("       %s: %s" % [f.k, f.v])
	_ok("READ", "what it asks, why it stands, whom it pleases", fs.all(func(f: Dictionary) -> bool: return String(f.v).contains("It pleases") and String(f.v).contains("galls") and not String(f.v).contains("{")))
	await p.click_choice(["abroad"])
	_ok("READ", "the laws of other realms", _life().card_kind() == "abroad" and (_spec().get("facts", []) as Array).size() >= 1, str(_spec().get("facts", [])).left(220))
	await p.click_choice(["back"])
	_ok("READ", "and back", _life().card_kind() == "page")
	p._press_on(p.card(), "leave")
	await _frames(6)
	_ok("READ", "and away", not p.card_open() and not v._is_any_modal_open())
	# Planted fault: without WorldHudOrchestrator.interaction_card_chosen_from the page of the second reading closes at once.
	_ok("READ", "and read again", await _board() and _life().card_kind() == "page", str(p.read_card()).left(200))
	await p.close_all()


# ------------------------------------------------------------------ PAYS

func _pays() -> void:
	_purse_to(80)
	_need("tolls")
	var rc := RealmCollectors.of(v.session)
	var q := rc.toll_quote(v.local_slot)
	var bc := ValleyLandscapeBuilder.BRIDGE_CENTER
	var c0 := _have()
	p.new_toasts()
	# He comes on as a player does, and stops when he is stopped: run on past the warden, the question was a refusal (rightly).
	await p.run_to(Vector3(bc.x + 24.0, 0.0, bc.y))
	for step in 20:
		if p.card_open():
			break
		await p.run_to(Vector3(bc.x + 23.0 - step, 0.0, bc.y))
		await _frames(4)
	_ok("PAYS", "the warden asks first (G075; test_stop_and_ask.gd has the rest)", _have() == c0 and p.card_open())
	p._press_on(p.card(), "pay")
	await _frames(10)
	var said := String((rc.log.back() as Dictionary).get("text", "")) if not rc.log.is_empty() else ""
	_ok("PAYS", "the bridge takes its toll", _have() == c0 - int(q.amount) and int(q.amount) > 0, "%d -> %d" % [c0, _have()])
	_ok("PAYS", "and says by what law", said.contains(_name("tolls")) and " ".join(PackedStringArray(p.new_toasts())).contains(_name("tolls")), said)
	await p.run_to(Vector3(bc.x + 40.0, 0.0, bc.y))
	await p.run_to(Vector3(bc.x, 0.0, bc.y))
	await _frames(5)
	_ok("PAYS", "once a day", _have() == c0 - int(q.amount))


# ------------------------------------------------------------------ FORBID, LICENCE

func _sheet() -> Array:
	return ValleyLaw.of(v.session).open_charges(v.local_slot)


## Before somebody's eyes and with the most room round it: 5 to 8 m in front of one of those about, by how far off the nearest of all is.
## `spoilt`: where a bolt was a touch whichever way he looked (an eave, a wall); within 3 m of those he does not try again.
func _clear_spot(spoilt: Array[Vector3] = []) -> Vector3:
	var about: Array = (v._deeds_presenter().observers() as Array).filter(func(o: Dictionary) -> bool: return (o.pos as Vector3).length() < 40.0)
	var best := Vector3(2.0, 0.0, -9.0)
	var room := -1.0
	for o: Dictionary in about:
		for m: float in [5.0, 6.5, 8.0]:
			for turn: float in [0.0, 0.4, -0.4]:
				var at := (o.pos as Vector3) + (o.facing as Vector3).rotated(Vector3.UP, turn) * m
				if spoilt.any(func(b: Vector3) -> bool: return Vector2(b.x - at.x, b.z - at.z).length() < 3.0):
					continue
				var near := INF
				for q: Dictionary in about:
					near = minf(near, Vector2((q.pos as Vector3).x - at.x, (q.pos as Vector3).z - at.z).length())
				if near > room:
					room = near
					best = at
	print("     a clear spot %s, the nearest %.1f m off, %d about" % [best, room, about.size()])
	return best


## A bolt into the open sky from among people (into the ground at his feet it is a touch, and a mild one): he goes to where they
## are, to a spot with nobody within arm's length (batch 10's square is fuller: whoever stands there turns a bolt into a touch), and
## casts until the law has made something of it, or six tries.
func _cast_in_square() -> bool:
	const J := preload("res://tests/sk/sk_magic_journey.gd")
	var sent := false
	var spoilt: Array[Vector3] = []
	for _try in 6:
		await p.close_all()
		var spot := _clear_spot(spoilt)
		await p.run_to(spot)
		var pool: Dictionary = v._valley_spells().will_of(v.player_actor.actor_id)
		var end := Time.get_ticks_msec() + 60000
		while float(pool.cur) < 30.0 and Time.get_ticks_msec() < end:
			await _frames(10)
		await J.staff(self, v)
		for a in 8:
			await J.look(self, v, v.player_actor.global_position + Vector3(sin(TAU * a / 8.0) * 14.0, 12.0, cos(TAU * a / 8.0) * 14.0))
			if not v.spell_touch_wanted():
				break
		var ml := ValleyMagicLife.of(v)
		ml.last_law = {}
		sent = bool((await J.cast(self, v)).get("ok", false)) or sent
		print("     a spell: %s, %s of it" % [str(ml.last_law.get("form", "?")), str(ml.last_law.get("what", "nothing"))])
		if String(ml.last_law.get("what", "")) in ["warned", "charged", "lawful"] and String(ml.last_law.get("form", "")) != "touch":
			break
		if String(ml.last_law.get("form", "")) == "touch":
			spoilt.append(spot)
	return sent


func _mine() -> Array:
	return (v.session.deeds.log as Array).filter(func(r: Dictionary) -> bool: return String(r.get("kind", "")) == "IllegalCasting")


func _forbid() -> void:
	_need("magic_license")
	v.action_equip_weapon_in_slot(3, "spell_staff")
	print("[SETUP] a staff in his hand")
	await _frames(10)
	var ok: bool = await _cast_in_square()
	if not _ok("FORBID", "a spell in the square, by the cast key", ok):
		return
	# One law on spells since 2026-12-23 (MagicLaw, cloud SK): the first one seen is warned of, the next is a deed.
	_ok("FORBID", "the first one seen is only warned of", _mine().is_empty() and SpellCraft.of(v.session).warned(v.local_slot))
	p.new_toasts()
	await _cast_in_square()
	var recs := _mine()
	_ok("FORBID", "it is a deed the town saw", recs.size() == 1 and not (recs[0].witnesses as Array).is_empty(), "%d deeds" % recs.size())
	var pr: ValleyDeedsPresenter = v._deeds_presenter()
	var told := " ".join(PackedStringArray(p.new_toasts()))
	_ok("FORBID", "the player is told what he lacks", told.to_lower().contains("licence"), told)
	var ch := _sheet()
	_ok("FORBID", "the watch's sheet has it at the law's own fine", ch.size() == 1 and String(ch[0].kind) == "IllegalCasting" and int(ch[0].bounty) == _b().n_of("magic_license", "fine_cp"), str(ch))
	await p.close_all()
	var due := _sheet().size()
	await p.quick_save_load()
	v = p.v
	_need("magic_license")                          # the pin is the test's own and in no save: set again after each load
	_ok("FORBID", "F5, F9: still on the sheet", _sheet().size() == due and due >= 1)
	# The watch comes for it, or he goes to the assize: here he pays the watch when it comes.
	# He walks to the player at a man's pace, in the game's own time: counted so, for with three games on one box a second on the wall is far less.
	var t := Engine.get_physics_frames() + 90 * Engine.physics_ticks_per_second
	var wall := Time.get_ticks_msec()
	while pr._card_kind != "arrest" and Engine.get_physics_frames() < t:
		pr = v._deeds_presenter()
		await process_frame
	if _ok("FORBID", "a guard comes for it", pr._card_kind == "arrest", "%s; %d s on the wall, %d s left" % [_guards(), (Time.get_ticks_msec() - wall) / 1000, (t - Engine.get_physics_frames()) / Engine.physics_ticks_per_second]):
		var said := JSON.stringify(_spec().get("facts", []))
		_ok("FORBID", "and his sheet names the law", said.contains(_name("magic_license")), said.left(300))
		var c0 := _have()
		await p.click_choice(["arrest:pay"])
		_ok("FORBID", "the fine is paid and the matter closed", _have() < c0 and _sheet().is_empty(), "%d -> %d" % [c0, _have()])
	_purse_to(60)
	var opened: bool = await _board()
	_ok("LICENCE", "the clerk sells it", opened and await p.click_choice(["licence"]) == "licence")
	_ok("LICENCE", "for fifty copper, by name", _have() == 10 and _life().last_line.contains(_name("magic_license")), _life().last_line)
	await p.close_all()
	await p.quick_save_load()
	v = p.v
	_ok("LICENCE", "F5, F9: it holds", _b().days_left(v.local_slot, "cast_until") >= 89 and _have() == 10, "%d days" % _b().days_left(v.local_slot, "cast_until"))
	_need("magic_license")
	var n := _mine().size()
	ValleyLawLife.pass_minutes(v, 120)
	print("[SETUP] two hours on")
	await _cast_in_square()
	_ok("LICENCE", "with it the spell is nobody's business", _mine().size() == n and _sheet().is_empty())


# ------------------------------------------------------------------ CURFEW

func _hour_to(h: float) -> void:
	await p.close_all()
	var m := posmod(int(h * 60.0) - int(TownLife.hour_of(v) * 60.0), 1440)
	ValleyLawLife.pass_minutes(v, m)
	await _frames(20)
	print("[SETUP] the clock runs on to %s" % p.clock())


## Stands by the nearest guard out of doors until he asks, at most `sec` seconds.
## Who of the watch is about, and how far (for a red row).
func _guards() -> String:
	var st: Object = v.session.deeds.store
	var out: Array = []
	for o: Dictionary in v._deeds_presenter().observers():
		if st.token(int(st.persons[int(o.id)].role)) == &"role.guard":
			out.append("%d m" % roundi((o.pos as Vector3).distance_to(v.player_actor.global_position)))
	return "hour %.1f, guards about: %s, of %d people; card %s" % [v.hour() if v.has_method(&"hour") else -1.0, str(out), v._deeds_presenter().observers().size(), v._deeds_presenter()._card_kind]


func _meet_watch(sec: float) -> bool:
	var end := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < end:
		if _life().card_kind() == "curfew":
			return true
		var best := {}
		var st: Object = v.session.deeds.store
		var me := v.player_actor.global_position
		for o: Dictionary in v._deeds_presenter().observers():
			if st.token(int(st.persons[int(o.id)].role)) == &"role.guard" and Vector2(o.pos.x, o.pos.z).length() < 80.0 \
					and (best.is_empty() or (o.pos as Vector3).distance_to(me) < (best.pos as Vector3).distance_to(me)):
				best = o
		if not best.is_empty() and Vector2(best.pos.x - me.x, best.pos.z - me.z).length() > 4.0:
			await p.run_to(best.pos, 2.5)
		await _frames(10)
	return false


func _curfew() -> void:
	_need("curfew")
	_purse_to(40)
	await _hour_to(22.5)
	await p.run_to(Vector3(2.0, 0.0, -9.0))
	await _frames(60)
	var cf: Dictionary = _b().slot_state(v.local_slot).curfew
	_ok("CURFEW", "the bell is told", int(cf.get("bell", 0)) == 1, _b().line("curfew_bell", "curfew"))
	if not _ok("CURFEW", "a guard who sees him asks", await _meet_watch(60.0), "%s; %s" % [str(_life().stops), _guards()]):
		return
	_ok("CURFEW", "by the law's name", String(_spec().body).contains(_name("curfew")), String(_spec().body))
	_ok("CURFEW", "no light, no lie: that answer is shut", not bool((_spec().choices as Array).filter(func(c: Dictionary) -> bool: return c.id == "light")[0].enabled) or RealmLawLife.has_light(v, v.local_slot))
	await p.click_choice(["home"])
	_ok("CURFEW", "\"I am going in\": let go, for an hour", not p.card_open() and int(cf.home_by) > 0 and _have() == 40, _life().last_line)
	_ok("CURFEW", "and not asked again within it", not await _meet_watch(8.0))
	await _hour_to(23.99)
	if not _ok("CURFEW", "still out an hour later: he is asked again", await _meet_watch(60.0)):
		return
	_ok("CURFEW", "and may not say it twice", (_spec().choices as Array).filter(func(c: Dictionary) -> bool: return c.id == "home").is_empty(), String(_spec().body))
	await p.click_choice(["pay"])
	_ok("CURFEW", "he pays, and the law is named", _have() == 40 - _b().n_of("curfew", "fine_cp") and _life().last_line.contains(_name("curfew")), _life().last_line)
	await p.quick_save_load()
	v = p.v
	_need("curfew")
	_ok("CURFEW", "F5, F9: the night is paid for", int((_b().slot_state(v.local_slot).curfew as Dictionary).get("clear", 0)) == 1 and not await _meet_watch(8.0))


# ------------------------------------------------------------------ WELL

func _well() -> void:
	_ok("WELL", "where nobody thirsts no realm sells its water", not _b().stands("water_rights"))
	v.session.player_needs_mode = FullNeedsDiseaseSim.MODE_FULL
	print("[SETUP] hunger and thirst are played (player.needs full)")
	_need("water_rights")
	var pt: Dictionary = (ValleyNeeds.of(v)._points as Dictionary).get("well", {})
	if not _ok("WELL", "the town has a well", not pt.is_empty()):
		return
	await p.close_all()
	var at: Vector3 = pt.pos
	for k in 8:                                    # round the well until the key means it (who stands by it goes first)
		var a := TAU * k / 8.0
		LJ.stand(v, at + Vector3(cos(a), 0.0, sin(a)) * 1.6, at)
		await _frames(3)
		if String(v.interact_target().get("id", "")) == "needs:well":
			break
	var pm := v.interact_prompt()
	var c0 := _have()
	p.new_toasts()
	await p.press(&"interact")
	await _frames(6)
	var said := " ".join(PackedStringArray(p.new_toasts()))
	_ok("WELL", "the price is on the prompt", pm.contains("1 copper"), pm)
	_ok("WELL", "and the bucket costs it, by name", _have() == c0 - 1 and said.contains(_name("water_rights")), said)

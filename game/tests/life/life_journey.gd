extends RefCounted
## B2 cloud X: shared helpers for the life tests that start from New Journey and drive the walked valley by player
## commands only (walk, face, press an action, press a card's button). Not a test: preload it, never --script it.
##
##   const LJ := preload("res://tests/life/life_journey.gd")
##   var j := await LJ.begin(self, "tag")          # Title -> New Journey -> the valley; {ok, launcher, v, error}
##   await LJ.walk_to(self, v, target)             # steps the player's body along the ground at walking pace
##   await LJ.press(self, v, &"interact")          # the real InputEventAction through LivingValley._unhandled_input
##   LJ.card_ids(v) / LJ.press_card(v, "choice")   # the open interaction card's buttons, pressed as a click would
##
## Walking is honest about what it is: the body is placed on the ground one physics frame at a time at WALK_MPS
## along a straight line (the same as test_m_warband_live's _walk), not driven by the move keys and the controller.

const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const ScreenWordsT := preload("res://ui/kit/screen_words.gd")
const StallHand := preload("res://tests/life/stall_hand.gd")
const WALK_MPS := 4.0


static func begin(tree: SceneTree, tag: String, preset := "old_empire", seed_val := 11, family := "market_craft") -> Dictionary:
	var tmp := OS.get_user_data_dir().path_join("life_tmp_" + tag)
	DirAccess.make_dir_recursive_absolute(tmp)
	var launcher: RealmLauncher = FD.make_launcher(tree, tmp, tag)
	for _i in 3:
		await tree.process_frame
	var j: Dictionary = FD.wizard_journey(launcher, preset, seed_val, 0, family)
	for _i in 4:
		await tree.process_frame
	var v := launcher.active_world as LivingValley
	if not bool(j.get("ok", false)) or v == null or v.session == null:
		return {"ok": false, "launcher": launcher, "v": v, "error": String(j.get("error", "no valley"))}
	_read_on(tree, launcher)
	return {"ok": true, "launcher": launcher, "v": v, "tmp": tmp, "journey": j}


## The first line has cards that only tell him something and ask for nothing but "Go on" (ValleyOrientation: "Marta has been watching the door
## since I came"). One comes up by itself, a day later if need be, and holds every key until it is sent away: a player reads it and goes on, and so
## do these journeys. A test about such a card sets this to false before it begins. A card with a choice on it is never answered here.
static var reads_on := true
const READ_FRAMES := 60


static func _read_on(tree: SceneTree, launcher: RealmLauncher) -> void:
	var stood := [0]
	var at: WeakRef = weakref(launcher)                 # (a freed launcher in a lambda is an error every frame)
	var look := func() -> void:
		var la := at.get_ref() as RealmLauncher
		var w: Variant = la.active_world if la != null else null
		if not reads_on or not (w is LivingValley) or not is_instance_valid(w) or not ValleyOrientation.is_asking(w):
			stood[0] = 0
			return
		stood[0] += 1
		var card := ValleyOrientation.of(w).get(&"_choice") as RoadChoicePanel
		if stood[0] >= READ_FRAMES and card != null and card.is_told() and not card.buttons.is_empty():
			stood[0] = 0
			print("  (he reads the card, and goes on)")
			card.buttons[0].pressed.emit()
	tree.process_frame.connect(look)


static func ground(v: LivingValley, p: Vector3) -> Vector3:
	# The world's ground, not the valley's landscape: past Belorgard's page (REALM_REGION=1) that one lies under the floor,
	# and a body stepped along it fell through (FallNet; seen at (297, -9), 2.2 m down). Inside the page they are the same.
	return Vector3(p.x, float(v.world.ground_y_at(p.x, p.z)) + 0.1, p.z)


static func stand(v: LivingValley, p: Vector3, face_to: Vector3 = Vector3.INF) -> void:
	v.world.teleport_player(v.player_actor, ground(v, p))
	v.player_actor.velocity = Vector3.ZERO
	if face_to != Vector3.INF:
		face(v, face_to)


static func face(v: LivingValley, to: Vector3) -> void:
	var p := v.player_actor.global_position
	v.player_actor.face_yaw = atan2(to.x - p.x, to.z - p.z)
	v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look


## Walks to `to` (stopping `stop_short` metres before it) and faces it.
static func walk_to(tree: SceneTree, v: LivingValley, to: Vector3, stop_short := 1.2) -> void:
	StallHand.shut(v)                      # nobody walks off with the trade window open
	var from := v.player_actor.global_position
	var flat := Vector2(to.x - from.x, to.z - from.z)
	var d := maxf(0.0, flat.length() - stop_short)
	var dir := flat.normalized() if flat.length() > 0.001 else Vector2.ZERO
	var dt := 1.0 / float(Engine.physics_ticks_per_second)
	var n := maxi(1, ceili(d / (WALK_MPS * dt)))
	for i in range(1, n + 1):
		var f := d * float(i) / n
		stand(v, Vector3(from.x + dir.x * f, 0.0, from.z + dir.y * f), to)
		await tree.physics_frame
	face(v, to)
	await tree.physics_frame


## A dry day, for a test of fire that is not one of weather: in rain, or with the thatch soaked, a fire only smokes and
## goes out (cloud WE, WeatherActs.thatch_refuses; test_we_fire_journey plays that).
static func dry_sky(v: LivingValley) -> void:
	v.set_live_weather("clear")
	dry_session(v.session)


## The same for a session without its valley.
static func dry_session(s: ValleySession) -> void:
	s.set_weather_mode("clear")
	s.weather_sim.ground_soak_bps = 0
	s.weather_sim.ground_snow_bps = 0


static func action_event(action_id: StringName, pressed := true) -> InputEventAction:
	var ev := InputEventAction.new()
	ev.action = action_id
	ev.pressed = pressed
	ev.strength = 1.0 if pressed else 0.0
	return ev


## One press and release of an action, as the player's key would send it.
## Who sees a card that only tells him something reads it before he presses another key (`reads_on`; without this a press
## in that second was lost, and the suites went red by chance). A card with a choice on it is not waited for.
static func read_first(tree: SceneTree, v: LivingValley) -> void:
	for _i in 600:
		if not reads_on or not ValleyOrientation.is_asking(v):
			return
		var card := ValleyOrientation.of(v).get(&"_choice") as RoadChoicePanel
		if card == null or not card.is_told():
			return
		await tree.process_frame


static func press(tree: SceneTree, v: LivingValley, action_id: StringName) -> void:
	await read_first(tree, v)
	if action_id == &"interact" and v.hud != null:
		v.hud.ask_prompt_now()           # he reads what stands on the screen where he stands now: a press on the words of the spot he has just left is for nobody
	v._unhandled_input(action_event(action_id, true))
	await tree.process_frame
	v._unhandled_input(action_event(action_id, false))
	await tree.process_frame


## The Flagon's card after E: by day, "until dusk" in the common room, then E again, so the card offers the night.
static func wait_to_night(tree: SceneTree, v: LivingValley) -> void:
	var rq := ValleyRest.of(v)
	for _f in 4:
		if rq.card_open():
			break
		await tree.process_frame
	for _n in 7:                           # until the room is let: dusk where it is offered, else the hour before it
		if rq.card_open() and rq.choice_ids().has("sleep"):
			return
		if not rq.card_open():
			if _n == 0:
				return
			await stand_for_rest(tree, v)      # the key went to somebody who stood nearer: he steps up again, as a player does
			await press(tree, v, &"interact")
			for _f in 3:
				await tree.process_frame
			continue
		var id := "wait_dusk" if rq.choice_ids().has("wait_dusk") else "wait_hour"
		if not rq.choice_ids().has(id):
			return
		rq._card.choice_selected.emit(id)
		for _f in 3:
			await tree.process_frame
		await stand_for_rest(tree, v)      # somebody may have stepped into the way meanwhile
		await press(tree, v, &"interact")
		for _f in 3:
			await tree.process_frame


## Lane N time (QA audit 1 item 8): E at the Flagon asks for the room on a card. Answers it as a player would: by night
## "sleep"; by day "until dusk" in the common room, then E again and "sleep". True when a night was taken.
static func answer_inn(tree: SceneTree, v: LivingValley) -> bool:
	await wait_to_night(tree, v)
	var rq := ValleyRest.of(v)
	var sleep_on := rq.card_choices.any(func(c: Dictionary) -> bool: return String(c["id"]) == "sleep" and bool(c.get("enabled", true)))
	if rq.card_open() and sleep_on:          # a player cannot press a shut button
		rq._card.choice_selected.emit("sleep")
		for _f in 3:
			await tree.process_frame
		return true
	return false


## Stands where the HUD offers the Flagon's room: a few spots before its door, again a moment later when somebody in the
## way has the key (a player steps aside, or waits; pressing E on the door step without the words walks in). False when
## the words never came. In a journey of the town's own hall the bed is asked for at the bar's end, inside.
static func stand_for_rest(tree: SceneTree, v: LivingValley, tries := 12) -> bool:
	if FlagonDoor.of(v).own_hall():
		return await _stand_at_the_bar(tree, v, tries)
	var e := FlagonDoor.of(v).entry()
	var door: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	for _t in tries:
		for dist: float in [2.0, 1.5, 2.6]:
			await walk_to(tree, v, door + od * dist, 0.0)
			for turn: float in [0.0, PI, 2.5, -2.5]:         # what he looks at has the key: with others about him he looks at the door
				face(v, door + od * dist + od.rotated(Vector3.UP, turn) * 4.0)
				for _f in 3:
					await tree.process_frame
				if v.hud.prompt_text().to_lower().contains("rest at the tavern"):
					break
			if not v.hud.prompt_text().to_lower().contains("rest at the tavern"):
				continue
			# He stands, and whoever he stands before has the key after a moment (first_hour.json stands_s): one who walks
			# with him may take it from the door, so the words count only when they are still there then.
			for _f in 45:
				await tree.process_frame
			if v.hud.prompt_text().to_lower().contains("rest at the tavern"):
				return true
		var who := v.interact_target()
		print("  no word of the rest at %s: '%s' (%s, %.1f m, %.0f degrees off his look)" % [v.player_actor.global_position.snappedf(0.1), v.hud.prompt_text(), who.get("id", "nothing"), float(who.get("distance_m", 0.0)), float(who.get("angle_deg", 0.0))])
		if String(who.get("id", "")).ends_with("kin:caller"):     # one who has called him asks until he is heard: he hears him out, and puts it off
			Input.parse_input_event(action_event(&"interact", true))
			await tree.physics_frame
			await tree.physics_frame
			Input.parse_input_event(action_event(&"interact", false))
			for _f in 10:
				await tree.process_frame
			press_card(v, "leave")
			for _f in 240:
				await tree.process_frame
		for _f in 60:
			await tree.process_frame
	return false


## His first visit, by day: Marta has the first word in her hall, and the bed at the bar is there for him after it. He goes in, hears
## her greeting and says goodbye; what she has to tell him of Wilkin he leaves for later. True when she knows him then.
static func meet_marta(tree: SceneTree, v: LivingValley) -> bool:
	var e := FlagonDoor.of(v).entry()
	var door: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	var talk := ValleyTalk.of(v)
	for _t in 4:
		if (v.player_actor.global_position - door).dot(od) > -0.5:
			await walk_to(tree, v, door + od * 2.0, 0.0)
			await walk_to(tree, v, door - od * 1.4, 0.0)
		var she := v.ai_director.residents.agent("marta_quillfeather")
		if she != null and not talk.is_open():                      # (she may have called him over by herself)
			await walk_to(tree, v, she.pos, 1.6)
			face(v, she.pos)
			for _f in 20:
				await tree.process_frame
			if not talk.is_open():
				await press(tree, v, &"interact")
		for _f in 20:
			await tree.process_frame
		if talk.is_open() and talk.talking_key == "marta_quillfeather":
			talk.choose("farewell")
		for _f in 240:
			if not talk.is_open():
				break
			await tree.process_frame
		if talk.is_open():
			talk.close()
		if not FlagonDoor.of(v).first_visit():
			return true
	print("  Marta has not welcomed him: %s" % str(talk.last_response).left(300))
	return false


static func _stand_at_the_bar(tree: SceneTree, v: LivingValley, tries: int) -> bool:
	var e := FlagonDoor.of(v).entry()
	var door: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	var words := ScreenWordsT.w("valley.hall.prompt_bed").to_lower()
	if FlagonDoor.of(v).first_visit():
		await meet_marta(tree, v)
	if absf(v.player_actor.global_position.y - float(e["floor_y"])) > 1.5 and (v.player_actor.global_position - door).dot(od) < 0.0:
		stand(v, door - od * 1.4)          # he woke in his room upstairs: set down in the taproom (test_night_in_the_hall walks the stair by W)
	for _t in tries:
		if (v.player_actor.global_position - door).dot(od) > -0.5:         # from the street: in by the door
			await walk_to(tree, v, door + od * 2.0, 0.0)
			await walk_to(tree, v, door - od * 1.4, 0.0)
		await walk_to(tree, v, FlagonDoor.of(v).rest_point(Vector3.ZERO), 0.0)
		face(v, FlagonHall.of(v).at("bed"))
		for _f in 45:
			await tree.process_frame
		# He comes for the first time by night: then the bed is there at once, and Marta calls him over by herself. He hears her out first.
		var talk := ValleyTalk.of(v)
		for _k in 3:
			if not talk.is_open():
				break
			talk.choose("farewell")
			for _f in 240:
				if not talk.is_open():
					break
				await tree.process_frame
			if talk.is_open():
				talk.close()
			face(v, FlagonHall.of(v).at("bed"))
			for _f in 45:
				await tree.process_frame
		if v.hud.prompt_text().to_lower().contains(words):
			return true
		var who := v.interact_target()
		print("  no word of the bed at %s: '%s' (%s, %.1f m, %.0f degrees off his look)" % [v.player_actor.global_position.snappedf(0.1), v.hud.prompt_text(), who.get("id", "nothing"), float(who.get("distance_m", 0.0)), float(who.get("angle_deg", 0.0))])
		if _t == 0:
			print("    what there is to have: %s" % str(v.interact_candidates().map(func(c: Dictionary) -> Array: return [c.get("id", ""), snappedf(Vector2((c["pos"] as Vector3).x - v.player_actor.global_position.x, (c["pos"] as Vector3).z - v.player_actor.global_position.z).length(), 0.1), c.get("bias_deg", 0.0), c.get("waits", false)])))
		for _f in 60:
			await tree.process_frame
	return false


static func _homes_life(v: LivingValley) -> ValleyHomesLife:
	return ValleyLife.of(v).provider("property") as ValleyHomesLife


static func _in_house(v: LivingValley, hs: Dictionary) -> bool:
	return ValleyHouseRoom.in_house(_homes_life(v).room.frame(v, String(hs["site"])), v.player_actor.global_position)


## Out of a house he owns by the key at its doorway (nothing when he stands outside already).
static func out_of_house(tree: SceneTree, v: LivingValley, hs: Dictionary) -> void:
	if not _in_house(v, hs):
		return
	var f := _homes_life(v).room.frame(v, String(hs["site"]))
	v.world.teleport_player(v.player_actor, (f["door"] as Vector3) - (f["out"] as Vector3) * 0.6 + Vector3(0.0, 0.1, 0.0))
	face(v, (f["door"] as Vector3) + (f["out"] as Vector3) * 3.0)
	for _i in 3:
		await tree.process_frame
	await press(tree, v, &"interact")
	for _i in 4:
		await tree.process_frame


## Uses `what` of a house he owns, by the interact key where he stands for it: "in" (through the door), "bed", "chest",
## "hearth" (inside; he goes in first), "deed" (on the wall beside the door; he goes out first). True when the key's words
## were that thing's. Inside he is set down at the piece's own place (ValleyWorld.home_inside), not walked to it.
static func at_home(tree: SceneTree, v: LivingValley, hs: Dictionary, what: String) -> bool:
	var life := _homes_life(v)
	var f := life.room.frame(v, String(hs["site"]))
	if f.is_empty():
		return false
	if what == "deed":
		await out_of_house(tree, v, hs)
		await walk_to(tree, v, ValleyHomesLife.door_point(hs), 0.6)
		face(v, ValleyHomesLife.deed_point(f))
	elif not _in_house(v, hs):
		await walk_to(tree, v, ValleyHomesLife.door_point(hs), 0.9)
		face(v, f["door"] as Vector3)
		await tree.physics_frame
		await press(tree, v, &"interact")
		for _i in 6:
			await tree.physics_frame
	if what == "in":
		return _in_house(v, hs)
	if what != "deed":
		var at := ValleyHouseRoom.look_at_kind(f, what)
		if not at.is_finite():
			return false
		v.world.teleport_player(v.player_actor, at + Vector3(0.0, 0.1, 0.0))
		v.player_actor.velocity = Vector3.ZERO
		for lk: Dictionary in f["looks"]:
			if (lk["pos"] as Vector3) == at:
				v.player_actor.face_yaw = float(lk.get("yaw", 0.0))
				v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
	for _i in 4:
		await tree.physics_frame
	var right := String(v.interact_target().get("do", "")) == what
	await press(tree, v, &"interact")
	for _i in 2:
		await tree.process_frame
	return right


## Lane N waking: when a party near his camp has broken the night, he lies still, says nothing if they find him, and
## sleeps (or waits) on until first light. Nothing to do on a whole night. True when he was woken.
static func through_night(tree: SceneTree, v: LivingValley) -> bool:
	var wk := ValleyWaking.of(v)
	var woken := false
	for _i in 4:
		await tree.process_frame
		if not wk.card_open():
			break
		woken = true
		for id: String in ["sleep_on", "wait_on", "hide", "lie"]:
			if card_ids(v).has(id):
				press_card(v, id)
				break
		for _f in 3:
			await tree.process_frame
	return woken


static func card_ids(v: LivingValley) -> PackedStringArray:
	if StallHand.is_open(v):
		return StallHand.ids(v)
	var card: Control = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	if card == null or not bool(card.call(&"is_open")):
		return PackedStringArray()
	return card.call(&"choice_ids") as PackedStringArray


## The words under the open card's button `id`: its hint, or, when it is shut, why. "" when it is not there.
static func hint_of(v: LivingValley, id: String) -> String:
	if StallHand.is_open(v):
		for c: Dictionary in StallHand.spec(v)["choices"]:
			if String(c["id"]) == id:
				return String(c.get("hint", ""))
		return ""
	var card: Control = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	if card != null and bool(card.call(&"is_open")):
		for c: Variant in (card.get(&"_spec") as Dictionary).get("choices", []):
			if String((c as Dictionary).get("id", "")) == id:
				return String((c as Dictionary).get("hint", ""))
	return ""


static func press_card(v: LivingValley, id: String) -> bool:
	if StallHand.is_open(v):
		return StallHand.press(v, id)
	var card: Control = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	if card == null:
		return false
	for i in (card.call(&"choice_ids") as PackedStringArray).size():      # however many it has: a shop's card in Belorgard has fourteen now
		var b: Button = card.call(&"choice_button_at", i) as Button
		if b != null and String(b.get_meta(&"choice_id", "")) == id:
			if b.disabled:
				return false
			b.pressed.emit()
			through_counter(v)
			return true
	if id != "card:more" and "card:more" in card_ids(v) and press_card(v, "card:more"):      # what does not fit stands on the next page
		return press_card(v, id)
	return false


## A press on a stall's good opens the trade window with that line framed: as a player who wants just the one does, one press
## on its button and Escape; the stall's card stands there again two frames later. Nothing when no such window is open.
static func through_counter(v: LivingValley) -> void:
	if ValleyDeedsPresenter.stall_straight:      # no card leads to the window now: one that stands after a card (a price struck) is his to use
		return
	if v == null or not (v.get("valley_gear") is ValleyGear) or not v.valley_gear.is_exchange_open():
		return
	var w: ExchangeWindow = v.valley_gear._exchange
	if String((w.get(&"shop") as Object).get(&"keeper") if w.get(&"shop") != null else "") != "stall":
		return
	var b := w.find_child("ActButton", true, false) as Button
	if b != null and not b.disabled:
		b.pressed.emit()
	w.close()


## Somebody of the realm's who walks up and will not let him by without an answer (RealmArrivalsView: the bridge's toll, the
## tithe): paid, as a man on his way does; what he cannot pay he owes, or refuses. True when there was such a question.
static func answer_official(tree: SceneTree, v: LivingValley) -> bool:
	var ids := card_ids(v)
	if not ids.has("refuse") or not (ids.has("pay") or ids.has("owe")):
		return false
	for say: String in ["pay", "owe", "refuse"]:
		if press_card(v, say):
			print("  STOPPED by the realm's man => %s" % say)
			break
	for _i in 6:
		await tree.process_frame
	var view := v.get_node_or_null(RealmArrivalsView.NODE_NAME) as RealmArrivalsView
	if view != null and view._card != null and view._card.is_open():      # his receipt
		view._card.dismiss()
	for _i in 4:
		await tree.process_frame
	return true


## The yes on the forge's card (E there asks first); false when no such card is open.
static func take_shift(v: LivingValley) -> bool:
	return card_ids(v).has("shift_yes") and press_card(v, "shift_yes")


static func prompt(v: LivingValley) -> String:
	return v.interact_prompt()


static func finish(tree: SceneTree, j: Dictionary) -> void:
	var launcher: Node = j.get("launcher", null)
	if launcher != null and is_instance_valid(launcher):
		launcher.queue_free()
	for _i in 3:
		await tree.process_frame

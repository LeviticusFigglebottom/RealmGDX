extends SceneTree
## Cloud Y, the hunt by keys (docs/cloud/y/HUNT.md; ledger A05, G150): New Journey through the wizard by clicks; then E, the
## move keys, the crouch, a quick key, the mouse button and card buttons. Set by code, and said so: the hour (morning), a
## fresh wind, one placing upwind (HJ5), one in the lee (HJ5b) and the arrow that only wounds (HJ7).
##   HJ0  New Journey boots; a morning (that no herd stands yet is asked no more: the journey now wakes inside the 185 m at which
##        a herd is set down; that it is out of sight is HJ3's)
##   HJ1  the warden: a bow for his price, a real one on a quick key, and where the deer stand, on one card
##   HJ2  the spoor post says the same without a card
##   HJ3  at Stag Hollow a herd of the ground's own stands out of sight; prints lead to it; E reads them without a card
##   HJ4  read again from beside them it is still the truth
##   HJ5  before the wind they lift their heads, then go, though he does not stir, and they go together (planted: with no nose they stay)
##   HJ5b run at from the lee side they hear him; HJ6's stalk, crouched to within a shot, they do not
##   HJ6  by keys, crouched and against the wind, he comes within a shot; the bow, drawn and loosed, brings one down; the
##        ground is one short
##   HJ7  one hit on the run leaves a trail that ends where it lies
##   HJ8  what lies there and the ground's number come back with F9; E dresses it: meat and a hide
##   HJ9  the produce buyer takes all of it off one card, the same day
##   HJ10 the hollow hunted down to its hidden pairs: old prints and no herd; a year on there is game again (planted: no
##        growth, none)
##   HJ11 0 script errors
## Run: godot --headless --fixed-fps 60 --path game --script res://tests/wild/test_wild_hunt_journey.gd   (minutes)

const QP := preload("res://tests/qa/qa_play_lib.gd")
const G := "stag_hollow"

var checks := 0
var fails := 0
var p: Variant = null
var v: LivingValley = null
var pl: ValleyPlaces = null
var land: ValleyLand = null
var h: WildHunt = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _bind() -> void:
	v = p.v
	pl = ValleyLife.of(v).provider("places") as ValleyPlaces
	pl.ensure_plan(v)
	land = ValleyLand.of(v)
	h = pl.hunt


func _me() -> Vector2:
	return Vector2(v.player_actor.global_position.x, v.player_actor.global_position.z)


func _at(q: Vector2) -> Vector3:
	return Vector3(q.x, v.world.ground_y_at(q.x, q.y), q.y)


func _n() -> float:
	return float(pl.nest_state(v, G)["n"])


func _herd() -> Array[WildlifeHerds.Animal]:
	return h.members(land.hunt.herds(), G)


func _wind() -> Dictionary:
	var ws: WeatherClimateSim = v.session.weather_sim
	ws.weather_state = "clear"
	ws.wind_speed_dkts = maxi(ws.wind_speed_dkts, 100)
	return WildScent.wind_of(ws)


func _pack(id: String) -> int:
	return p.ledger().goods_count(v.local_slot, id)


func _meat() -> int:
	return land._goods(v.local_slot, &"meat_fish")


## Walks by keys to a place of the land's and presses E with its own prompt up.
func _use(place_id: String, near := 1.6) -> bool:
	var at := land.place_pos(place_id)
	if not at.is_finite():
		return false
	for _try in 4:
		await p.go(at, near)
		p.look_at(at)
		await p.frames(8)
		if String(v.interact_target().get("ref", "")) == place_id:
			await p.key("E")
			await p.frames(6)
			return true
		near = maxf(0.7, near * 0.6)
	print("  not used: %s, HUD '%s', target %s" % [place_id, p.hud_prompt(), str(v.interact_target())])
	return false


## The camera laid on `to` as a mouse would, both ways.
func _aim(to: Vector3) -> void:
	p.look_at(to)
	var eye := v.player_ctrl.cam.global_position
	v.player_ctrl.cam_yaw = atan2(eye.x - to.x, eye.z - to.z)       # over the shoulder, not from the body's middle
	v.player_ctrl.cam_pitch = clampf(atan2(to.y - eye.y, Vector2(to.x - eye.x, to.z - eye.z).length()), -1.2, 1.2)


func _nearest() -> WildlifeHerds.Animal:
	var best: WildlifeHerds.Animal = null
	for a in _herd():
		if best == null or a.pos.distance_to(_me()) < best.pos.distance_to(_me()):
			best = a
	return best


## Draws on the beast with the mouse button held, the crosshair kept on it, and looses.
func _loose(a: WildlifeHerds.Animal) -> void:
	land.hunt.last_hit = {}
	for pressed: bool in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		for _i in 3:
			_aim(Vector3(a.pos.x, a.y + 0.75, a.pos.y))
			await p.frames(1)
		Input.parse_input_event(ev)
		for _i in 70 if pressed else 50:
			if land.hunt.herds().animals.has(a):
				_aim(Vector3(a.pos.x, a.y + 0.75, a.pos.y))
			await p.frames(1)


func _dbg(what: String) -> void:
	var a := _nearest()
	print("  stalk %s: he %s, herd %s, nearest %s, wind to %s, frights %s, clock %s, wall %d s" % [what, str(_me().round()), str(h.where(land.hunt.herds(), G).round()),
		"%.0f m, state %d" % [a.pos.distance_to(_me()), a.state] if a != null else "none", str((_wind()["to"] as Vector2).snappedf(0.01)), str(h.frights), p.clock_str(), Time.get_ticks_msec() / 1000])


## By keys, bent low, to within a shot of them, coming from where the wind carries nothing to them.
func _stalk() -> WildlifeHerds.Animal:
	for _try in 6:
		_dbg("try")
		var to := h.where(land.hunt.herds(), G)
		if not to.is_finite():
			return null
		var wind: Vector2 = _wind()["to"]
		var from := to + wind * 34.0                      # they blow to him, not he to them
		var side := Vector2(-wind.y, wind.x)
		if (_me() - to).dot(wind) < 0.0:                  # he is on the wrong side: round them at a distance
			await p.go(_at(to + side * (46.0 if (_me() - to).dot(side) > 0.0 else -46.0)), 5.0)
		_dbg("round")
		await p.go(_at(from), 4.0, false)
		_dbg("downwind")
		Input.action_press(&"crouch")
		await p.frames(10)
		for _leg in 14:
			var a := _nearest()
			if a == null or a.pos.distance_to(_me()) < 14.0:
				break
			await p.walk_keys(_at(a.pos), 13.0, 3.0)
		_dbg("close")
		var b := _nearest()
		if b != null and b.state != WildlifeHerds.FLEE and b.pos.distance_to(_me()) < 22.0:
			return b
		Input.action_release(&"crouch")
		await p.idle(6.0)
	return null


func _run() -> void:
	p = QP.new(self, "y_hunt")
	if not bool(await p.boot(true)):
		_gate("HJ0", false, "New Journey boots")
		_end()
		return
	_bind()
	land.pass_time(posmod(8 * 60 - int(ValleyPlaces.hour(v) * 60.0), 1440))      # code: the next morning
	await p.frames(60)
	_wind()
	# HARNESS (cloud WE): the hollow's deer are Ser Aldric's, and since the hunt tells the law a man without a licence is wanted for them before
	# noon and sells nothing in the village. This one hunts with leave; the poacher's day is test_we_poaching_e2e's.
	ValleyHuntingLaw.of(v).page(v, v.local_slot)["licence_until"] = ValleyPlaces.today(v) + 30
	_gate("HJ0", h != null and land.hunt != null and absf(ValleyPlaces.hour(v) - 8.0) < 1.0, "New Journey, a morning, the hunt at hand", p.clock_str())

	# HARNESS: he hunts here with the clerk's licence. Stag Hollow is a kept ground: without one the watch takes him in for the second deer
	# before the day is out (cloud WE, test_we_poaching_e2e), and the rows below are of the hunt and not of the law.
	var hl := ValleyHuntingLaw.of(v)
	hl.page(v, v.local_slot)["licence_until"] = ValleyPlaces.today(v) + 30

	# The one way in.
	await _use("hunt")
	var ids: PackedStringArray = p.card_ids()
	var c0: int = p.purse()
	await p.press_card("buy:bow")
	var price := int(ValleyLand.tool_row("bow")["price_cp"])
	var bow := land.tool_item(v.local_slot, "bow")
	var paid: int = c0 - int(p.purse())
	await p.press_card("where")
	var told := String(land.last_result.get("line", ""))
	var cell := PlayerGear.of(v.session, v.local_slot).quick_cell_of(bow.item_id) if bow != null else 0
	_gate("HJ1", "where" in ids and "buy:bow" in ids and paid == price and bow != null and ValleyLand.is_bow(bow) and cell > 0 and told.contains("Stag Hollow") and told.contains("quick key %d" % cell) and pl.is_discovered(v, G),
		"one card: a real bow for its price, and where the deer stand", "%s; %d copper of %d; %s" % [str(ids), paid, c0, told])
	await p.close_all()

	var post: Variant = null
	for r: Dictionary in ValleyEconomyBinding.of(v).rehost_points(v.player_actor.global_position):
		if String(r["id"]) == "hunters_trailhead":
			post = r["pos"]
	h.last_line = ""
	await p.go(post, 1.0)
	p.look_at(post)
	await p.frames(8)
	var pr: String = p.hud_prompt()
	await p.key("E")
	await p.frames(6)
	_gate("HJ2", pr.contains("spoor post") and h.last_line.contains("Stag Hollow") and p.panel() == "", "the spoor post sends him the same way, no card", "%s: %s %s" % [pr, h.last_line, p.panel()])
	await p.close_all()

	# The ground.
	var hollow := pl.pos_of(v, G)
	var hollow2 := Vector2(hollow.x, hollow.z)
	await p.go(hollow, 5.0)
	p.look_at(hollow)
	await p.frames(30)
	var n0 := _n()
	_dbg("at the ground")
	var herd0 := _herd()
	var where0 := h.where(land.hunt.herds(), G)
	var marks := h.tracks.of(G, "print")
	var first: Vector3 = marks[0]["pos"] if not marks.is_empty() else Vector3.INF
	var last: Vector3 = marks[-1]["pos"] if not marks.is_empty() else Vector3.INF
	pr = p.hud_prompt()
	p.toasts.clear()
	await p.key("E")
	await p.frames(6)
	var said := [String(pl.last_outcome.get("text", "")), String(pl.last_outcome.get("wind", ""))]
	_gate("HJ3", herd0.size() >= 3 and herd0.size() == h.about(v, G) and where0.distance_to(hollow2) > 30.0 and Vector2(first.x, first.z).distance_to(hollow2) < 8.0
		and Vector2(last.x, last.z).distance_to(where0) < 16.0 and pr.contains("Stag Hollow") and p.panel() == "" and String(said[0]).contains("prints") and String(said[1]).contains("wind"),
		"a herd of the ground's own, prints that lead to it, E reads them in two lines", "%d deer %.0f m off, %d prints; %s | %s" % [herd0.size(), where0.distance_to(hollow2), marks.size(), said[0], said[1]])

	# Before the wind, still as a stone: code sets him upwind; he does not stir.
	var w := land.hunt.herds()
	var wind: Dictionary = _wind()
	Input.action_press(&"crouch")
	await p.teleport(_at(where0 - (wind["to"] as Vector2) * 24.0))
	await p.frames(20)
	var nose: Dictionary = WildHunt.doc()["nose_m"]
	var keep := float(nose["deer"])
	var smelled0 := int(h.frights["smelled"])
	nose["deer"] = 0.0                                    # planted: no nose
	await p.frames(60 * 6)
	var stay := _herd().all(func(a: WildlifeHerds.Animal) -> bool: return a.state != WildlifeHerds.FLEE) and int(h.frights["smelled"]) == smelled0
	nose["deer"] = keep
	var up := false
	var gone := false
	for _i in 60 * 12:
		await p.frames(1)
		_wind()
		up = up or _herd().any(func(a: WildlifeHerds.Animal) -> bool: return a.state == WildlifeHerds.WARY)
		if int(h.frights["smelled"]) > smelled0:
			gone = true
			break
	await p.frames(60 * 8)
	Input.action_release(&"crouch")
	var where1 := h.where(w, G)
	var spread := 0.0                                      # run together, not to every side (70 m apart, before the repair)
	for a: WildlifeHerds.Animal in _herd():
		spread = maxf(spread, a.pos.distance_to(where1))
	_gate("HJ5", stay and up and gone and where1.distance_to(where0) > 12.0 and spread < 14.0, "the wind tells them: heads up, then off (planted: with no nose they stay)", "stayed %s; %.0f m on, within %.0f m of each other's middle; %s" % [str(stay), where1.distance_to(where0), spread, h.last_line])
	# Their ears: from the lee side, where nothing carries his scent; code sets him there, the feet are his own keys.
	_wind()
	await p.teleport(_at(where1 + (wind["to"] as Vector2) * 34.0))
	await p.idle(9.0)                                     # they have settled
	var heard0 := int(h.frights["heard"])
	var scent0 := int(h.frights["smelled"])
	var mid := h.where(w, G)
	await p.walk_keys(_at(mid), 24.0, 20.0, true)
	var early := int(h.frights["heard"]) - heard0         # at a sprint and still outside their hearing: nothing yet
	await p.walk_keys(_at(mid), 9.0, 20.0, true)
	await p.frames(30)
	var ran := int(h.frights["heard"]) - heard0
	_gate("HJ5b", early == 0 and ran >= 1 and int(h.frights["smelled"]) == scent0, "run at them from the lee and they hear him, though the wind tells nothing (HJ6: crouched he comes within a shot unheard)", "%d at 24 m, %d at the end; %s" % [early, ran, h.last_line])
	await p.frames(60 * 8)
	await p.go(hollow, 5.0)
	await p.key("E")
	await p.frames(4)
	var to2: Vector2 = pl.last_outcome.get("to", Vector2.INF)
	var end2: Vector3 = h.tracks.of(G, "print")[-1]["pos"]
	_gate("HJ4", to2.distance_to(h.where(w, G)) < 6.0 and Vector2(end2.x, end2.z).distance_to(to2) < 16.0,
		"read again, the prints tell where they are now", String(pl.last_outcome.get("text", "")))

	# The stalk and the shot, by keys.
	for pressed: bool in [true, false]:                # (the QA player's own key list ends at 3; the bow is on 4)
		var qk := InputEventKey.new()
		qk.keycode = (KEY_0 + cell) as Key
		qk.physical_keycode = qk.keycode
		qk.pressed = pressed
		Input.parse_input_event(qk)
		await p.frames(2)
	await p.frames(30)
	var in_hand := v._active_archetype()
	var shots := 0
	var clean := {}
	var heard1 := 0
	var nearest_m := 0.0
	while clean.is_empty() and shots < 8:
		var heard_before := int(h.frights["heard"])
		var a: WildlifeHerds.Animal = await _stalk()
		if a == null:
			break
		nearest_m = a.pos.distance_to(_me())
		heard1 = int(h.frights["heard"]) - heard_before
		shots += 1
		await _loose(a)
		print("  shot %d with %s at %.0f m: %s" % [shots, v._active_archetype(), nearest_m, str(land.hunt.last_hit)])
		Input.action_release(&"crouch")
		for _i in 60 * 20:                            # hit but not down: it bleeds; he waits it out
			if land.hunt.carcasses.size() > 0:
				clean = land.hunt.carcasses.values()[0]
				break
			if land.hunt.hp.is_empty():
				break
			await p.frames(1)
	await p.frames(40)
	_gate("HJ6", in_hand == "recurve_bow" and heard1 == 0 and not clean.is_empty() and _n() <= n0 - 0.9 and _n() > n0 - 1.6, "stalked by keys, shot with the bow in hand; the ground is one short",
		"%s, %d shots, from %.0f m; %.2f -> %.2f; last hit %s" % [in_hand, shots, nearest_m, n0, _n(), str(land.hunt.last_hit)])

	# One hit on the run (code looses it): the blood ends where it lies.
	var hurt := _nearest()
	var hit_at := Vector2.INF
	var mark_tag := ""
	if hurt != null:
		mark_tag = "wound:%d" % hurt.id
		for k in 10:
			hurt.state = WildlifeHerds.GRAZE
			w._bolt(hurt, _me(), 0.0, w._doc["reactions"])
			var foot := Vector3(hurt.pos.x, hurt.y, hurt.pos.y)
			var from := foot + Vector3(sin(TAU * k / 10.0), 0.0, cos(TAU * k / 10.0)) * 6.0 + Vector3(0, 1.3, 0)
			var shot := RangedArrowProjectile.new("arrow", "steel")
			v.world.add_child(shot)
			shot.launch(from, (foot + Vector3(0, 0.7, 0) - from).normalized() * 58.0)
			await p.frames(20)
			if land.hunt.hp.has(hurt.id) or land.hunt.carcasses.has(hurt.id):
				hit_at = Vector2(foot.x, foot.z)
				break
		for _i in 60 * 40:
			if land.hunt.carcasses.has(hurt.id):
				break
			await p.frames(1)
		await p.frames(30)
	var blood := h.tracks.of(mark_tag)
	var lies: Vector3 = land.hunt.carcasses[hurt.id]["pos"] if hurt != null and land.hunt.carcasses.has(hurt.id) else Vector3.INF
	var worst := 0.0
	for i in range(1, blood.size()):
		worst = maxf(worst, (blood[i]["pos"] as Vector3).distance_to(blood[i - 1]["pos"]))
	_gate("HJ7", hit_at.is_finite() and lies.is_finite() and blood.size() >= 4 and String(blood[0]["kind"]) == "blood" and worst < 6.0 and (blood[-1]["pos"] as Vector3).distance_to(lies) < 3.0 and _n() <= n0 - 1.9,
		"a wounded one can be followed: the marks end where it lies", "%d marks, widest gap %.1f m, %.0f m from the shot; ground %.2f" % [blood.size(), worst, Vector2(lies.x, lies.z).distance_to(hit_at) if lies.is_finite() else -1.0, _n()])

	# Kept, then dressed.
	var n1 := _n()
	var lie0 := land.hunt.carcasses.keys()
	lie0.sort()
	await p.key("F5")
	await p.frames(30)
	pl.nest_state(v, G)["n"] = 5.0
	for cid: int in lie0:
		land.hunt._clear_away(cid)
	await p.frames(30)
	await p.key("F9")
	await p.frames(90)
	_bind()
	await p.frames(40)
	var lie1 := land.hunt.carcasses.keys()
	lie1.sort()
	var meat0 := _meat()
	var hide0 := _pack("beast_hide")
	var dressed: Array[String] = []
	for cid: int in lie1:
		if await _use(ValleyHunt.PREFIX + str(cid), 1.2):
			dressed.append(String(land.last_result.get("line", "")))
	var meat1 := _meat()
	_gate("HJ8", lie0.size() >= 2 and lie1 == lie0 and absf(_n() - n1) < 0.01 and dressed.size() == lie0.size() and meat1 >= meat0 + 4 and _pack("beast_hide") == hide0 + lie0.size() and land.hunt.carcasses.is_empty(),
		"F9 brings back what lies there and the ground's number; dressed: meat and two hides", "%s -> %s; n %.2f %.2f; meat %d -> %d, hides %d; %s" % [str(lie0), str(lie1), n1, _n(), meat0, meat1, _pack("beast_hide"), str(dressed)])

	var c1: int = p.purse()
	await _use("buyer")
	var rows: PackedStringArray = p.card_ids()
	await p.press_card("sell:meat_fish")
	var c2: int = p.purse()
	await p.press_card(WildHunt.SELL)
	var c3: int = p.purse()
	_gate("HJ9", WildHunt.SELL in rows and c2 > c1 and c3 > c2 and _meat() == 0 and _pack("beast_hide") == 0 and ValleyPlaces.hour(v) < 20.0, "one buyer takes the meat and the hides, the same afternoon",
		"%d for the meat, %d for the hides; %s; %s" % [c2 - c1, c3 - c2, p.clock_str(), String(land.last_result.get("line", ""))])
	await p.close_all()

	# Hunted down to its hidden pairs, and a year on.
	var ns := pl.nest_state(v, G)
	var y := ns.duplicate()
	while pl.wn.take(G, y, 1) == 1:
		pass
	ns["n"] = y["n"]
	land.hunt.herds().remove_herd(int((h.herds.get(G, {"herd": -1}) as Dictionary)["herd"]))
	h.herds.erase(G)
	var bare := h.about(v, G)
	h.tracks.drop(G)
	await p.go(pl.pos_of(v, G), 5.0)
	await p.key("E")
	await p.frames(4)
	var cold := String(pl.last_outcome.get("text", ""))
	var none := _herd().is_empty()
	var grown := ns.duplicate()
	pl.wn.advance(G, grown, int(grown["day"]) + 360, {})
	var still := ns.duplicate()
	var frozen := WildNests.new(_no_growth(pl.wn.data))
	frozen.advance(G, still, int(still["day"]) + 360, {})
	_gate("HJ10", bare == 0 and none and cold.contains("Old prints") and float(grown["n"]) > float(ns["n"]) + 2.0 and float(still["n"]) <= float(ns["n"]), "hunted down, the hollow is quiet; a year brings them back (planted: no growth, none)",
		"%.1f, a year on %.1f; %s" % [float(ns["n"]), float(grown["n"]), cold])
	_gate("HJ11", p.trap.count == 0, "0 script errors", str(p.trap.lines.slice(0, 4)))
	print("  how %s" % str(p.how))
	_end()


static func _no_growth(d: Dictionary) -> Dictionary:
	var out: Dictionary = d.duplicate(true)
	for g: Dictionary in out["grounds"]:
		g["growth_r"] = 0.0
	return out


func _end() -> void:
	print("test_wild_hunt_journey: %d/%d passed" % [checks - fails, checks])
	await p.finish()
	quit(1 if fails > 0 else 0)

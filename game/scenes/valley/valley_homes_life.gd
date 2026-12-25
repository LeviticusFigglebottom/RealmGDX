class_name ValleyHomesLife
extends RefCounted
## B2 property (cloud X): the walked-town side of ValleyHomes, a ValleyLife provider ("property").
##   - The door of each house in data/progression/valley_homes.json is on the interact key: "For sale" with its price
##     to anyone while it is the town's; "Your home" to its owner; "locked" to everyone else; a repossession notice to
##     an owner in arrears too long. A companion's own house says who lives there; one left to you by a will opens the
##     will's card, which takes it for the town's tenth (ValleyHomes.claim).
##   - The sale card (price, standing asked, upkeep, your purse) buys through ValleyHomes.buy (PropertyDeeds); a
##     refusal is said with its reason.
##   - E at his own door takes him in (ValleyHouseRoom): inside, the same key is the bed's, the chest's, the hearth's (warmth;
##     whom the house goes to), a piece of his furniture's (move it, put it by), the free floor's (furnish it) and the
##     doorway's. The deed hangs on the wall beside the door outside: what is owed, the lodger, the front of the house.
##   - Sleep until first light (free, sets the hearth home, moves the living clock like the tavern's
##     bed), the chest (money and market goods in and out, PropertyDeeds' stash), the front (a bought set placed
##     as props by the door, at most furnish.max_sets), let the spare room, pay the upkeep owed.
##   - on_valley_tick runs the weekly reckoning on the Chronicle's day and toasts its lines, and keeps the placed
##     furnishings in step with the state (rebuilt after a load or a world rebuild).
## Per player slot: everything reads lv.local_slot. No RNG.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const CARD_NODE := "ValleyHomesCard"
const DECOR_NODE := "ValleyHomesDecor"
const DOOR_REACH_M := 2.4
const NEAR_M := 8.0
const DOOR_BIAS_DEG := 12.0             # the way in before the deed beside it, unless he looks at the deed
const LATER_S := 6.0
const PIECE_AHEAD_M := 0.7
const ROOM_BIAS_DEG := 120.0            # "furnish the room" answers only where nothing else does

var last_text := ""                     # the last thing said (toast), for tests and tools
var last_result: Dictionary = {}
var _lv: Node = null
var _card: InteractionCardPresenter = null
var _card_bid := 0
const CHEST_ROWS := 7                    # goods and item rows on one page of the chest's card
var _chest_page := 0
var _card_kind := ""                    # sale | will | knock | home | chest | seized | room | piece | held | hearth | heir
var _decor_sig := ""
var room := ValleyHouseRoom.new()       # the inside of his houses
var _piece_i := -1
var _wait_lines: Array[Dictionary] = []      # what a death leaves, until the death has been read
var _wait_s := 0.0
var _tick_acc := 0.0


func _homes(lv: Node) -> ValleyHomes:
	var _qt := ValleyLife.QB()
	var _qr: ValleyHomes = _homes_q76(lv)
	ValleyLife.QE("valley_homes_life._homes", _qt)
	return _qr


func _homes_q76(lv: Node) -> ValleyHomes:
	var s: Variant = lv.get(&"session") if lv != null else null
	if s == null:
		return null
	var h := ValleyHomes.of(s as Object)
	if h != null:
		var body: Variant = lv.get(&"player_actor")
		h.ensure_houses(lv.get(&"world") as Object, (body as Node3D).global_position if body is Node3D and is_instance_valid(body) and (body as Node3D).is_inside_tree() else Vector3.INF)
		_real_doors(lv, h)
	return h


## The plan knows a cottage's door as the middle of its front; the raised house has it where its grammar put it. From
## then on every reader of ValleyHomes.houses (the prompts, the props, the family's doorstep) has the doorway itself.
func _real_doors(lv: Node, h: ValleyHomes) -> void:
	var _qt := ValleyLife.QB()
	_real_doors_q76(lv, h)
	ValleyLife.QE("valley_homes_life._real_doors", _qt)


func _real_doors_q76(lv: Node, h: ValleyHomes) -> void:
	for site: String in h.site_ids():
		var hs := h.house(site)
		if hs.has("raised"):
			continue
		var f := room.frame(lv, site)
		if not f.is_empty():
			hs["door"] = f["door"]
			hs["out"] = f["out"]
			hs["side"] = f["side"]
			hs["raised"] = true


func _slot(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _slot_q76(lv)
	ValleyLife.QE("valley_homes_life._slot", _qt)
	return _qr


func _slot_q76(lv: Node) -> int:
	return int(lv.get(&"local_slot"))


func _say(lv: Node, text: String) -> void:
	var _qt := ValleyLife.QB()
	_say_q76(lv, text)
	ValleyLife.QE("valley_homes_life._say", _qt)


func _say_q76(lv: Node, text: String) -> void:
	if text == "":
		return
	last_text = text
	var hud: Variant = lv.get(&"hud")
	if hud != null and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", text)


# ------------------------------------------------------------------ ValleyLife provider

func interact_candidates(lv: Node, pos: Vector3, fwd: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = interact_candidates_q76(lv, pos, fwd)
	ValleyLife.QE("valley_homes_life.interact_candidates", _qt)
	return _qr


func interact_candidates_q76(lv: Node, pos: Vector3, fwd: Vector3) -> Array:
	var out: Array = []
	var h := _homes(lv)
	if h == null or AwayTown.is_away(lv):   # cloud Y: his house and the houses for sale are the home town's
		return out
	for site: String in h.site_ids():
		var hs := h.house(site)
		var at: Vector3 = door_point(hs)
		if Vector2(pos.x - at.x, pos.z - at.z).length() > NEAR_M:
			continue
		var bid := int(hs["bid"])
		if h.is_ruin_for_nobody(bid):
			continue
		var f := room.frame(lv, site)
		if ValleyHouseRoom.in_house(f, pos):
			return _inside_candidates(lv, h, site, bid, f, pos, fwd)
		if f.is_empty() or not h.door_open_for(_slot(lv), bid):
			out.append({"id": "home:" + site, "site": site, "bid": bid, "pos": Vector3(at.x, pos.y, at.z),
				"reach": DOOR_REACH_M, "fixed": true})
		else:
			# His own open doorway: he looks into it to go in, and at the wall beside it for the deed.
			var dw: Vector3 = f["door"]
			out.append({"id": "home:" + site, "site": site, "bid": bid, "pos": Vector3(dw.x, pos.y, dw.z),
				"reach": DOOR_REACH_M + 0.6, "fixed": true, "bias_deg": DOOR_BIAS_DEG})
			var by := deed_point(f)
			out.append({"id": "home_deed:" + site, "site": site, "bid": bid, "do": "deed", "pos": Vector3(by.x, pos.y, by.z), "reach": DOOR_REACH_M, "fixed": true})
	return out


## Where the deed hangs: on the wall beside his doorway.
static func deed_point(f: Dictionary) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = deed_point_q76(f)
	ValleyLife.QE("valley_homes_life.deed_point", _qt)
	return _qr


static func deed_point_q76(f: Dictionary) -> Vector3:
	return (f["door"] as Vector3) + (f["side"] as Vector3) * (float(f["w"]) * 0.5 + 0.55)


## Under his own roof: the piece in his arms before all else; then the doorway, the bed, the chest, the hearth and his
## own pieces, as he stands by them; on the free floor, the furnishing of it.
func _inside_candidates(lv: Node, h: ValleyHomes, site: String, bid: int, f: Dictionary, pos: Vector3, fwd: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _inside_candidates_q76(lv, h, site, bid, f, pos, fwd)
	ValleyLife.QE("valley_homes_life._inside_candidates", _qt)
	return _qr


func _inside_candidates_q76(lv: Node, h: ValleyHomes, site: String, bid: int, f: Dictionary, pos: Vector3, fwd: Vector3) -> Array:
	var out: Array = []
	var mine := h.door_open_for(_slot(lv), bid)
	var add := func(what: String, at: Vector3, reach: float, bias: float, more: Dictionary = {}) -> void:
		var c := {"id": "home_%s:%s" % [what, site], "site": site, "bid": bid, "do": what, "pos": Vector3(at.x, pos.y, at.z), "reach": reach, "fixed": true, "bias_deg": bias}
		c.merge(more, true)
		out.append(c)
	if mine and room.held != "":
		add.call("put", pos + fwd * 0.6, 2.0, InteractPick.PRIORITY_DEG)
		return out
	var sill := (f["door"] as Vector3) - (f["out"] as Vector3) * 0.3
	if Vector2(sill.x - pos.x, sill.z - pos.z).length() <= HomeVisits.OUT_REACH_M:
		add.call("out", sill, HomeVisits.OUT_REACH_M, HomeVisits.OUT_BIAS_DEG)
	if not mine:
		return out
	for lk: Dictionary in f["looks"]:
		var kind := HomeVisits.plain_kind(String(lk["kind"]))
		var lp: Vector3 = lk["pos"]
		var m := Vector2(lp.x - pos.x, lp.z - pos.z).length()
		if kind in ["bed", "chest", "hearth"] and absf(lp.y - pos.y) < HomeVisits.FLOOR_H_M and m <= HomeVisits.LOOK_REACH_M:
			var yaw := float(lk.get("yaw", 0.0))     # toward the piece itself, from the spot one uses it at
			add.call(kind, lp + Vector3(sin(yaw), 0.0, cos(yaw)) * PIECE_AHEAD_M, HomeVisits.LOOK_REACH_M + PIECE_AHEAD_M, -12.0)      # a person he looks at comes first
	for p: Dictionary in room.pieces_near(f, h.pieces_of(_slot(lv), bid), pos):
		add.call("piece", p["at"], float(p["reach"]), 0.0, {"id": "home_piece:%s:%d" % [site, int(p["i"])], "i": int(p["i"]), "piece": String(p["kind"])})
	for c: Dictionary in room.kids:
		var cp: Vector3 = c["pos"]
		if int(c["person"]) != 0:
			add.call("child", cp, ResidentTalk.TALK_REACH_M, 0.0, {"id": "home_child:" + String(c["key"]), "fixed": false, "child": c})
	add.call("room", pos + fwd * 0.6, 2.0, -ROOM_BIAS_DEG)
	return out


## The spot just outside the house's door where the interact key reaches it.
static func door_point(hs: Dictionary) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = door_point_q76(hs)
	ValleyLife.QE("valley_homes_life.door_point", _qt)
	return _qr


static func door_point_q76(hs: Dictionary) -> Vector3:
	return (hs["door"] as Vector3) + (hs["out"] as Vector3) * 0.6


func interact_prompt(lv: Node, t: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = interact_prompt_q76(lv, t)
	ValleyLife.QE("valley_homes_life.interact_prompt", _qt)
	return _qr


func interact_prompt_q76(lv: Node, t: Dictionary) -> String:
	var h := _homes(lv)
	if h == null:
		return ""
	var bid := int(t.get("bid", 0))
	var hs := h.house_by_bid(bid)
	var label := String(hs.get("label", ""))
	var slot := _slot(lv)
	match String(t.get("do", "")):
		"":
			pass
		"piece":
			return ValleyHomes.word("prompt_piece", {"the": String(ValleyHomes.piece_def(String(t["piece"]))["the"])})
		"put":
			var fits := bool(room.spot(lv, room.frame(lv, String(t["site"])), room.held).get("fits", false))
			return ValleyHomes.word("prompt_put" if fits else "prompt_no_room", {"the": String(ValleyHomes.piece_def(room.held).get("the", ""))})
		"child":
			return "[@interact] " + ScreenWords.w("hamlet.demo.talk_to", {"nm": String((t["child"] as Dictionary)["name"])})
		_:
			return ValleyHomes.word("prompt_" + String(t["do"]), {"label": label})
	match h.standing_at_door(slot, bid):
		"sale":
			return ValleyHomes.word("prompt_sale", {"label": label, "price": int(h.deed(bid).get("deed_value", 0))})
		"held":
			return ValleyHomes.word("prompt_held", {"label": label, "holder": h.holder_name(bid)})
		"will":
			return ValleyHomes.word("prompt_will", {"label": label, "holder": h.holder_name(bid)})
		"owned", "will_other", "shut":
			return ValleyHomes.word("prompt_locked", {"label": label})
	if h.is_seized(slot, bid):
		return ValleyHomes.word("prompt_seized", {"label": label})
	return ValleyHomes.word("prompt_home", {"label": label})


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = use_interact_target_q76(lv, t)
	ValleyLife.QE("valley_homes_life.use_interact_target", _qt)
	return _qr


func use_interact_target_q76(lv: Node, t: Dictionary) -> bool:
	var h := _homes(lv)
	if h == null:
		return false
	_lv = lv
	var bid := int(t.get("bid", 0))
	if h.house_by_bid(bid).is_empty():
		return false
	var slot := _slot(lv)
	if String(t.get("do", "")) != "":
		return _use_inside(lv, h, t)
	var door := h.standing_at_door(slot, bid)
	match door:
		"sale":
			open_sale(lv, bid)
		"will":
			open_will(lv, bid)
		"mine":
			if h.is_seized(slot, bid):
				open_seized(lv, bid)
			elif not go_in(lv, bid):
				open_home(lv, bid)           # a house without an inside in this world: all of it on one card
		"held":
			knock(lv, bid)
		_:
			last_result = {"ok": false, "error": "locked"}
			_say(lv, ValleyHomes.word(door if door in ["held", "will_other"] else "locked", {"holder": h.holder_name(bid)}))
			WorldSound.tell(lv, "door:locked", Vector3.INF)   # cloud AU
	return true


## Through his own door; the household says a word as he comes in. False where the house has no inside.
func go_in(lv: Node, bid: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = go_in_q76(lv, bid)
	ValleyLife.QE("valley_homes_life.go_in", _qt)
	return _qr


func go_in_q76(lv: Node, bid: int) -> bool:
	var h := _homes(lv)
	var site := String(h.house_by_bid(bid).get("site", ""))
	if not room.step(lv, site, true):
		return false
	last_result = {"ok": true, "text": ""}
	_say(lv, ValleyWeave.town_door_greeting(lv, _slot(lv), site))
	return true


func _use_inside(lv: Node, h: ValleyHomes, t: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _use_inside_q76(lv, h, t)
	ValleyLife.QE("valley_homes_life._use_inside", _qt)
	return _qr


func _use_inside_q76(lv: Node, h: ValleyHomes, t: Dictionary) -> bool:
	var bid := int(t["bid"])
	var slot := _slot(lv)
	match String(t["do"]):
		"deed":
			open_home(lv, bid)
		"out":
			room.step(lv, String(t["site"]), false)
		"bed":
			last_result = rest(lv, bid)
			_say(lv, String(last_result.get("text", "")))
		"chest":
			_chest_page = 0
			open_chest(lv, bid)
		"hearth":
			open_hearth(lv, bid)
		"room":
			open_room(lv, bid)
		"piece":
			_piece_i = int(t["i"])
			open_piece(lv, bid, String(t["piece"]))
		"put":
			var s := room.spot(lv, room.frame(lv, String(t["site"])), room.held)
			if not bool(s["fits"]):
				open_held(lv, bid, String(s.get("why", "")))
				return true
			last_result = h.put_piece(slot, bid, room.held, s["at"], int(s["turn"]))
			room.let_go()
			room.sync(lv, h)
			_say(lv, String(last_result.get("text", "")))
		"child":
			var c: Dictionary = t["child"]
			var talk := ValleyTalk.of(lv)
			if talk.is_open():
				return false
			talk.talking_key = String(c["key"])
			return not talk.talk_to(int(c["person"])).is_empty()
		_:
			return false
	return true


func on_valley_tick(lv: Node, dt: float) -> void:
	var _qt := ValleyLife.QB()
	on_valley_tick_q76(lv, dt)
	ValleyLife.QE("valley_homes_life.on_valley_tick", _qt)


func on_valley_tick_q76(lv: Node, dt: float) -> void:
	if room.held != "":
		var hk := _homes(lv)
		if hk == null or int(hk.store_of(_slot(lv), room.held_bid).get(room.held, 0)) <= 0:
			room.let_go()                      # a load, or the house gone: it is not his to carry
		room.carry(lv, room.frame(lv, String(hk.house_by_bid(room.held_bid).get("site", ""))) if hk != null and room.held != "" else {})
	elif room.has_ghost():
		room.carry(lv, {})
	_tick_acc += dt
	if _tick_acc < 0.25:
		return
	_tick_acc = 0.0
	var h := _homes(lv)
	if h == null:
		return
	var slot := _slot(lv)
	h.reckon(slot, h.today())
	for line: Variant in h.take_news(slot):
		_say(lv, String(line))
	for left: Dictionary in h.take_later(slot):
		_wait_lines.append(left)
		_wait_s = LATER_S
	if not _wait_lines.is_empty():
		_wait_s -= 0.25
		if _wait_s <= 0.0:
			for told: Dictionary in _wait_lines:
				if h.standing_at_door(slot, int(told["bid"])) == String(told["door"]):      # not after a load to before it
					_say(lv, String(told["text"]))
			_wait_lines.clear()
	_found_in(lv, h)
	sync_decor(lv)
	if not AwayTown.is_away(lv):
		room.sync(lv, h)


# ------------------------------------------------------------------ the house of one who lives

## Where the holder of house `bid` is: "with" (he follows the player), "asleep" (at home, by night) or "out".
func holder_state(lv: Node, bid: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = holder_state_q76(lv, bid)
	ValleyLife.QE("valley_homes_life.holder_state", _qt)
	return _qr


func holder_state_q76(lv: Node, bid: int) -> String:
	var h := _homes(lv)
	var cid := String((h.house_by_bid(bid).get("row", {}) as Dictionary).get("holder", ""))
	var life := ValleyLife.of(lv).provider("companions") as ValleyCompanionLife
	var cp := life.party(lv) if life != null else null
	if cp == null:
		return "out"
	if not cp.get_companion(_slot(lv), cid).is_empty():
		return "with"
	return "asleep" if ValleyHomes.sleeps_at_home(lv, cid) and life.candidate_body(cid) == null else "out"


## The town's rule for a home (HomeVisits): the latch is up while he is out, and by night, with him asleep in it, going in
## is a Trespass. He who travels with the player has told him to go in.
func knock(lv: Node, bid: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = knock_q76(lv, bid)
	ValleyLife.QE("valley_homes_life.knock", _qt)
	return _qr


func knock_q76(lv: Node, bid: int) -> Dictionary:
	var h := _homes(lv)
	_lv = lv
	var st := holder_state(lv, bid)
	var key: String = {"with": "go_in", "out": "go_in_empty", "asleep": "go_in_night"}[st]
	_card_kind = "knock"
	_card_bid = bid
	_ensure_card(lv)
	return _card.present({"title": String(h.house_by_bid(bid).get("label", "")), "subtitle": HomeVisits.word("sub_night" if st == "asleep" else "sub_out"),
		"body": ValleyHomes.word("held_with", {"holder": h.holder_name(bid)}) if st == "with" else HomeVisits.word("night" if st == "asleep" else "nobody"),
		"facts": [{"k": HomeVisits.word("fact_people"), "v": h.holder_name(bid)}], "show_hints": true, "realm_material": "manuscript", "choices": [
			{"id": "home_visit", "text": HomeVisits.word(key), "enabled": true, "hint": HomeVisits.word(key + "_hint")},
			{"id": "home_leave", "text": ValleyHomes.word("leave"), "enabled": true, "hint": ""}]})


## A man found by night in the house of its sleeping holder, however he came in: said, and a Trespass once a night.
func _found_in(lv: Node, h: ValleyHomes) -> void:
	var _qt := ValleyLife.QB()
	_found_in_q76(lv, h)
	ValleyLife.QE("valley_homes_life._found_in", _qt)


func _found_in_q76(lv: Node, h: ValleyHomes) -> void:
	var pc := lv.get(&"player_actor") as Node3D
	var hv := ValleyLife.of(lv).provider("home_visits") as HomeVisits
	if pc == null or hv == null:
		return
	for site: String in h.site_ids():
		var bid := int(h.house(site)["bid"])
		if h.standing_at_door(_slot(lv), bid) != "held" or not ValleyHouseRoom.in_house(room.frame(lv, site), pc.global_position) or holder_state(lv, bid) != "asleep":
			continue
		var key := "holder:" + String((h.house(site)["row"] as Dictionary)["holder"])
		hv.wake(lv, site, HomeVisits.word("woken", {"sleeper": h.holder_name(bid)}), key, _holder_person(lv, key, h.holder_name(bid)))


## The holder among the town's people, so that a deed has somebody it was done to.
static func _holder_person(lv: Node, key: String, named: String) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _holder_person_q76(lv, key, named)
	ValleyLife.QE("valley_homes_life._holder_person", _qt)
	return _qr


static func _holder_person_q76(lv: Node, key: String, named: String) -> int:
	var deeds := (lv.get(&"session") as Object).get(&"deeds") as ValleyDeeds
	if deeds == null:
		return 0
	var st: Object = deeds.ensure()
	var pid := int(st.call(&"person_by_key", StringName(key)))
	if pid == 0:
		pid = int(st.call(&"add_person", {"name": named, "first": named.split(" ")[0], "sex": "x", "role": "role.guard", "traits": [0, 0, 0, 0, 0, 0, 0, 0],
			"wealth": 5, "key": StringName(key), "location": int(st.get(&"venue")), "flags": PeopleEnums.P_ALIVE | PeopleEnums.P_PERMANENT}))
	return pid


# ------------------------------------------------------------------ cards

func _ensure_card(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_ensure_card_q76(lv)
	ValleyLife.QE("valley_homes_life._ensure_card", _qt)


func _ensure_card_q76(lv: Node) -> void:
	var orch: Variant = lv.get(&"hud_orchestrator")
	if _card == null or not is_instance_valid(_card):
		_card = lv.get_node_or_null(CARD_NODE) as InteractionCardPresenter
		if _card == null:
			_card = InteractionCardPresenter.new()
			_card.name = CARD_NODE
			lv.add_child(_card)
		if not _card.choice_selected.is_connected(_on_choice):
			_card.choice_selected.connect(_on_choice)
	_card.bind(orch as Object if orch != null and is_instance_valid(orch) else null, _slot(lv))


func close_card() -> void:
	var _qt := ValleyLife.QB()
	close_card_q76()
	ValleyLife.QE("valley_homes_life.close_card", _qt)


func close_card_q76() -> void:
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
	_card_kind = ""


func _money(n: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _money_q76(n)
	ValleyLife.QE("valley_homes_life._money", _qt)
	return _qr


func _money_q76(n: int) -> String:
	return VoiceWords.money(n)


func open_sale(lv: Node, bid: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = open_sale_q76(lv, bid)
	ValleyLife.QE("valley_homes_life.open_sale", _qt)
	return _qr


func open_sale_q76(lv: Node, bid: int) -> Dictionary:
	var h := _homes(lv)
	var slot := _slot(lv)
	var d := h.deed(bid)
	var label := String(h.house_by_bid(bid).get("label", ""))
	var price := int(d.get("deed_value", 0))
	var facts: Array = [
		{"k": ValleyHomes.word("fact_price"), "v": _money(price)},
		{"k": ValleyHomes.word("fact_upkeep"), "v": _money(h.upkeep_of(bid))},
		{"k": ValleyHomes.word("fact_purse"), "v": _money(maxi(0, h.purse_of(slot)))},
	]
	var need := h.min_standing_of(bid)
	if need > 0:
		# The town's standing, not the realm's the hall's book keeps: named as such (ValleyRankVerbs.standing_words).
		facts.append({"k": ValleyHomes.word("fact_standing", {"place": h.town_name(bid)}),
			"v": ValleyHomes.word("fact_standing_v", {"need": need, "have": h.standing_of(slot, bid)})})
	var no := h.buy_refusal(slot, bid)      # a sale the town would refuse is a shut button with the town's reason on it
	_card_kind = "sale"
	_card_bid = bid
	_ensure_card(lv)
	return _card.present({"title": ValleyHomes.word("sale_title", {"label": label}), "subtitle": h.town_name(bid),
		"body": ValleyHomes.word("sale_body"), "facts": facts, "show_hints": true, "realm_material": "manuscript",
		"choices": [
			{"id": "home_buy", "text": ValleyHomes.word("buy"), "enabled": no == "",
				"hint": no if no != "" else ValleyHomes.word("buy_hint", {"price": price, "upkeep": h.upkeep_of(bid)})},
			{"id": "home_leave", "text": ValleyHomes.word("leave"), "enabled": true, "hint": ""},
		]})


## The will on the door of a house left to the slot: what it costs to take, and what it costs to keep.
func open_will(lv: Node, bid: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = open_will_q76(lv, bid)
	ValleyLife.QE("valley_homes_life.open_will", _qt)
	return _qr


func open_will_q76(lv: Node, bid: int) -> Dictionary:
	var h := _homes(lv)
	var tax := h.inheritance_tax_of(bid)
	_card_kind = "will"
	_card_bid = bid
	_ensure_card(lv)
	return _card.present({"title": ValleyHomes.word("will_title", {"label": String(h.house_by_bid(bid).get("label", ""))}),
		"subtitle": h.town_name(bid),
		"body": ValleyHomes.word("will_body", {"holder": h.holder_name(bid)}), "facts": [
			{"k": ValleyHomes.word("fact_tenth"), "v": _money(tax)},
			{"k": ValleyHomes.word("fact_upkeep"), "v": _money(h.upkeep_of(bid))},
			{"k": ValleyHomes.word("fact_purse"), "v": _money(maxi(0, h.purse_of(_slot(lv))))},
		], "show_hints": true, "realm_material": "manuscript", "choices": [
			_row(h, _slot(lv), bid, "claim", ValleyHomes.word("claim"), ValleyHomes.word("claim_hint", {"tax": tax, "upkeep": h.upkeep_of(bid)})),
			{"id": "home_leave", "text": ValleyHomes.word("leave"), "enabled": true, "hint": ""},
		]})


## A deed of the house as a button: shut, with the house's own refusal under it, when it would be refused.
static func _row(h: ValleyHomes, slot: int, bid: int, act: String, text: String, hint: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _row_q76(h, slot, bid, act, text, hint)
	ValleyLife.QE("valley_homes_life._row", _qt)
	return _qr


static func _row_q76(h: ValleyHomes, slot: int, bid: int, act: String, text: String, hint: String) -> Dictionary:
	var no := h.refusal(slot, bid, act)
	return {"id": "home_" + act, "text": text, "enabled": no == "", "hint": no if no != "" else hint}


func open_home(lv: Node, bid: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = open_home_q76(lv, bid)
	ValleyLife.QE("valley_homes_life.open_home", _qt)
	return _qr


func open_home_q76(lv: Node, bid: int) -> Dictionary:
	var h := _homes(lv)
	var slot := _slot(lv)
	var hs := h.home_state(slot, bid)
	var label := String(h.house_by_bid(bid).get("label", ""))
	var sets := int(hs["sets"])
	var max_sets := ValleyHomes.max_sets_for(LoreSk.book(h.session), slot)   # cloud SK: stewardship's sets
	var owed := int(h.deed(bid).get("tax_arrears_cp", 0))
	var lodger := String(hs["lodger"])
	var facts: Array = [
		{"k": ValleyHomes.word("fact_upkeep"), "v": _money(h.upkeep_of(bid))},
		{"k": ValleyHomes.word("fact_comfort"), "v": "%d / %d" % [sets, max_sets]},
		{"k": ValleyHomes.word("fact_stash"), "v": _stash_line(h.stash_of(slot, bid))},
	]
	if lodger != "":
		facts.append({"k": ValleyHomes.word("fact_lodger"), "v": "%s, %s" % [lodger, _money(h.rent_of(slot, bid))]})
	if owed > 0:
		facts.append({"k": ValleyHomes.word("fact_arrears"), "v": _money(owed)})
	var fprice := ValleyHomes.furnish_price_for(LoreSk.book(h.session), slot)   # cloud SK: stewardship's price
	var no_bed := rest_refusal(lv, bid)
	var choices: Array = []
	var bare := room.frame(lv, String(h.house_by_bid(bid).get("site", ""))).is_empty()     # no room to walk into: bed and chest here
	if bare:
		choices.append({"id": "home_rest", "text": ValleyHomes.word("rest"), "enabled": no_bed == "", "hint": no_bed if no_bed != "" else ValleyHomes.word("rest_hint")})
		choices.append({"id": "home_chest", "text": ValleyHomes.word("chest"), "enabled": true, "hint": ValleyHomes.word("chest_hint")})
	choices.append(_row(h, slot, bid, "furnish", ValleyHomes.word("furnish", {"price": fprice}) if sets < max_sets else ValleyHomes.word("furnish_full"), ValleyHomes.word("furnish_hint")))
	if lodger == "":
		choices.append(_row(h, slot, bid, "let", ValleyHomes.word("let", {"rent": h.rent_of(slot, bid)}), ValleyHomes.word("let_hint")))
	else:
		if h.may_ask_ahead(slot, bid):      # cloud SK act: stewardship.act_ahead
			choices.append({"id": "home_ahead", "text": SkActs.words(h.session, "act.stewardship.ahead", {"n": h.rent_ahead_of(slot, bid, ValleyHomes.AHEAD_WEEKS)}),
				"enabled": true, "hint": SkActs.words(h.session, "act.stewardship.ahead.hint", {"weeks": ValleyHomes.AHEAD_WEEKS})})
		choices.append(_row(h, slot, bid, "evict", ValleyHomes.word("evict", {"lodger": lodger}), ""))
	if owed > 0:
		choices.append(_row(h, slot, bid, "pay", ValleyHomes.word("pay_arrears", {"owed": owed}), ""))
	choices.append({"id": "home_leave", "text": ValleyHomes.word("leave"), "enabled": true, "hint": ""})
	_card_kind = "home"
	_card_bid = bid
	_ensure_card(lv)
	var body := ValleyHomes.word("home_body_lodger", {"lodger": lodger}) if lodger != "" else ValleyHomes.word("home_body")
	var greet := ValleyWeave.town_door_greeting(lv, slot, String(h.house_by_bid(bid).get("site", "")))   # the family who live here
	if greet != "":
		body = greet + " " + body
	return _card.present({"title": ValleyHomes.word("home_title" if bare else "home_deed_title", {"label": label}), "subtitle": h.town_name(bid),
		"body": body, "facts": facts, "choices": choices, "show_hints": true, "realm_material": "manuscript"})


func open_seized(lv: Node, bid: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = open_seized_q76(lv, bid)
	ValleyLife.QE("valley_homes_life.open_seized", _qt)
	return _qr


func open_seized_q76(lv: Node, bid: int) -> Dictionary:
	var h := _homes(lv)
	var slot := _slot(lv)
	var label := String(h.house_by_bid(bid).get("label", ""))
	var owed := int(h.deed(bid).get("tax_arrears_cp", 0))
	_card_kind = "seized"
	_card_bid = bid
	_ensure_card(lv)
	return _card.present({"title": ValleyHomes.word("seized_title", {"label": label}), "subtitle": h.town_name(bid),
		"body": ValleyHomes.word("seized_body", {"owed": owed}),
		"facts": [{"k": ValleyHomes.word("fact_arrears"), "v": _money(owed)}, {"k": ValleyHomes.word("fact_stash"), "v": _stash_line(h.stash_of(slot, bid))}],
		"choices": [
			_row(h, slot, bid, "pay", ValleyHomes.word("pay_arrears", {"owed": owed}), ""),
			{"id": "home_chest", "text": ValleyHomes.word("chest"), "enabled": true, "hint": ValleyHomes.word("chest_hint")},
			{"id": "home_leave", "text": ValleyHomes.word("leave"), "enabled": true, "hint": ""},
		], "show_hints": true, "realm_material": "manuscript"})


func open_chest(lv: Node, bid: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = open_chest_q76(lv, bid)
	ValleyLife.QE("valley_homes_life.open_chest", _qt)
	return _qr


func open_chest_q76(lv: Node, bid: int) -> Dictionary:
	var h := _homes(lv)
	var slot := _slot(lv)
	var label := String(h.house_by_bid(bid).get("label", ""))
	var stash := h.stash_of(slot, bid)
	var step := ValleyHomes.num("stash_step", 10)
	var held := int(stash.get(ValleyHomes.MONEY_KEY, 0))
	var choices: Array = [
		{"id": "chest_put_money", "text": ValleyHomes.word("put_money", {"n": step}), "enabled": h.purse_of(slot) >= step, "hint": ""},
		{"id": "chest_take_money", "text": ValleyHomes.word("take_money", {"n": mini(step, held) if held > 0 else step}), "enabled": held > 0, "hint": ""},
	]
	# Everything the slot owns goes in and out by the same rows (cloud W ledger): market goods, herbs, barter goods,
	# stolen wares (their mark goes with them) and single items; a page at a time.
	var rows := chest_rows(lv, bid)
	var pages := maxi(1, int(ceil(float(rows.size()) / float(CHEST_ROWS))))
	_chest_page = posmod(_chest_page, pages)
	choices.append_array(rows.slice(_chest_page * CHEST_ROWS, (_chest_page + 1) * CHEST_ROWS))
	if pages > 1:
		choices.append({"id": "chest_more", "text": ValleyHomes.word("chest_more", {"page": _chest_page + 1, "pages": pages}), "enabled": true, "hint": ""})
	choices.append({"id": "chest_back", "text": ValleyHomes.word("back"), "enabled": true, "hint": ""})
	_card_kind = "chest"
	_card_bid = bid
	_ensure_card(lv)
	return _card.present({"title": ValleyHomes.word("chest_title", {"label": label}), "subtitle": h.town_name(bid),
		"body": ValleyHomes.word("chest_body"), "facts": [{"k": ValleyHomes.word("fact_stash"), "v": _stash_line(stash)},
			{"k": ValleyHomes.word("fact_purse"), "v": _money(maxi(0, h.purse_of(slot)))}],
		"choices": choices, "show_hints": true, "realm_material": "manuscript"})


## The chest card's rows for goods and items: what lies in the chest and what is carried, one row each way.
func chest_rows(lv: Node, bid: int) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = chest_rows_q76(lv, bid)
	ValleyLife.QE("valley_homes_life.chest_rows", _qt)
	return _qr


func chest_rows_q76(lv: Node, bid: int) -> Array:
	var out: Array = []
	var h := _homes(lv)
	var slot := _slot(lv)
	var stash := h.stash_of(slot, bid)
	var surf: ValleySurfaces = lv.get(&"session").get(&"surfaces") as ValleySurfaces
	var carried := {}
	var ids: Array[String] = []
	for g: StringName in ValleyPurse.GOODS:
		ids.append(String(g))
		carried[String(g)] = surf.goods_of(slot, g) if surf != null else 0
	var book := h.deeds_book()
	var led: ItemLedger = book.item_ledger if book != null else null
	var others := {}
	if led != null and led.is_slot_active(slot):
		for r: Dictionary in led.goods_rows(slot):
			if not String(r["id"]) in ids:
				carried[String(r["id"])] = int(carried.get(String(r["id"]), 0)) + int(r["count"])
				others[String(r["id"])] = true
	for k: Variant in stash:
		var gid := String(k).trim_prefix(ValleyHomes.GOOD_PREFIX)
		if String(k) != ValleyHomes.MONEY_KEY and not gid in ids:
			others[gid] = true
	var more: Array = others.keys()
	more.sort()
	for m: Variant in more:
		ids.append(String(m))
	for g2: String in ids:
		if int(carried.get(g2, 0)) > 0:
			out.append({"id": "chest_put:" + g2, "text": ValleyHomes.word("put_good", {"good": good_word(g2)}), "enabled": true, "hint": ""})
		if int(stash.get(ValleyHomes.GOOD_PREFIX + g2, 0)) > 0:
			out.append({"id": "chest_take:" + g2, "text": ValleyHomes.word("take_good", {"good": good_word(g2)}), "enabled": true, "hint": ""})
	if led == null or not led.is_slot_active(slot):
		return out
	for it: ItemModel in book.stash_items(bid):
		out.append({"id": "chest_take_item:%d" % it.item_id, "text": ValleyHomes.word("take_item", {"item": it.display_name}), "enabled": true, "hint": ""})
	var worn: Array = (led.slot_state(slot).get("equipment", {}) as Dictionary).values()
	for it2: ItemModel in led.list_items(slot):
		if not led.is_away(slot, it2.item_id) and not it2.item_id in worn:
			out.append({"id": "chest_put_item:%d" % it2.item_id, "text": ValleyHomes.word("put_item", {"item": it2.display_name}), "enabled": true, "hint": ""})
	return out


## A good's word on the chest's rows ("meat fish" stays as the card had it; the rest by their own names).
static func good_word(id: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = good_word_q76(id)
	ValleyLife.QE("valley_homes_life.good_word", _qt)
	return _qr


static func good_word_q76(id: String) -> String:
	return id.trim_prefix("flora_").replace("_", " ")


func _stash_line(stash: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _stash_line_q76(stash)
	ValleyLife.QE("valley_homes_life._stash_line", _qt)
	return _qr


func _stash_line_q76(stash: Dictionary) -> String:
	if stash.is_empty():
		return "-"
	var parts: Array = []
	var ks: Array = stash.keys()
	ks.sort()
	for k: Variant in ks:
		var key := String(k)
		if key == ValleyHomes.MONEY_KEY:
			parts.append(_money(int(stash[k])))
		else:
			parts.append("%d %s" % [int(stash[k]), key.trim_prefix(ValleyHomes.GOOD_PREFIX).replace("_", " ")])
	return ", ".join(parts)


func _on_choice(id: String) -> void:
	var _qt := ValleyLife.QB()
	_on_choice_q76(id)
	ValleyLife.QE("valley_homes_life._on_choice", _qt)


func _on_choice_q76(id: String) -> void:
	var lv := _lv
	if lv == null or not is_instance_valid(lv):
		return
	var h := _homes(lv)
	var slot := _slot(lv)
	var bid := _card_bid
	var r: Dictionary = {}
	match id:
		"home_leave":
			close_card()
			return
		"home_visit":
			close_card()
			room.step(lv, String(h.house_by_bid(bid).get("site", "")), true)
			return
		"home_buy":
			r = h.buy(slot, bid)
			close_card()
		"home_claim":
			r = h.claim(slot, bid)
			close_card()
		"home_rest":
			close_card()
			r = rest(lv, bid)
		"home_chest":
			_chest_page = 0
			open_chest(lv, bid)
			return
		"chest_back":
			if not room.frame(lv, String(h.house_by_bid(bid).get("site", ""))).is_empty() and h.door_open_for(slot, bid):
				close_card()                 # he stands at the chest, in his house
			elif h.door_open_for(slot, bid):
				open_home(lv, bid)
			else:
				open_seized(lv, bid)
			return
		"home_furnish":
			r = h.furnish(slot, bid)
			sync_decor(lv)
			open_home(lv, bid)
		"home_let":
			r = h.let_room(slot, bid)
			open_home(lv, bid)
		"home_ahead":
			r = h.ask_ahead(slot, bid)
			open_home(lv, bid)
		"home_evict":
			r = h.evict(slot, bid)
			open_home(lv, bid)
		"home_pay":
			r = h.pay_arrears(slot, bid)
			if h.door_open_for(slot, bid):
				open_home(lv, bid)
			else:
				close_card()
		"chest_put_money", "chest_take_money":
			var step := ValleyHomes.num("stash_step", 10)
			var qty := step
			if id == "chest_take_money":
				qty = mini(step, int(h.stash_of(slot, bid).get(ValleyHomes.MONEY_KEY, 0)))
			r = h.stash_move(slot, bid, ValleyHomes.MONEY_KEY, qty, id == "chest_put_money")
			open_chest(lv, bid)
		"chest_more":
			_chest_page += 1
			open_chest(lv, bid)
			return
		"piece_move":
			r = h.take_piece(slot, bid, _piece_i)
			close_card()
			if bool(r["ok"]):
				room.hold(bid, String(r["kind"]))
				r["text"] = ValleyHomes.word("piece_moved", {"the": String(ValleyHomes.piece_def(String(r["kind"]))["the"])})
			room.sync(lv, h)
		"piece_store":
			r = h.take_piece(slot, bid, _piece_i)
			close_card()
			room.sync(lv, h)
		"held_store":
			r = {"ok": true, "text": ValleyHomes.word("piece_stored", {"the": String(ValleyHomes.piece_def(room.held).get("the", ""))})}
			room.let_go()
			close_card()
		"hearth_warm":
			close_card()
			r = warm(lv)
		"hearth_will":
			open_heir(lv, bid)
			return
		_:
			if id.begins_with("room_buy:") or id.begins_with("room_set:"):
				var kind := id.get_slice(":", 1)
				r = h.buy_piece(slot, bid, kind) if id.begins_with("room_buy:") \
					else {"ok": int(h.store_of(slot, bid).get(kind, 0)) > 0, "text": ValleyHomes.word("room_bought", {"a": String(ValleyHomes.piece_def(kind).get("word", ""))})}
				if bool(r["ok"]):
					close_card()
					room.hold(bid, kind)
				else:
					open_room(lv, bid)
			elif id.begins_with("heir:"):
				r = name_heir(lv, bid, id.trim_prefix("heir:"))
				close_card()
			elif id.begins_with("chest_put_item:") or id.begins_with("chest_take_item:"):
				r = h.stash_item(slot, bid, int(id.get_slice(":", 1)), id.begins_with("chest_put_item:"))
				open_chest(lv, bid)
			elif id.begins_with("chest_put:") or id.begins_with("chest_take:"):
				var put := id.begins_with("chest_put:")
				var good := id.trim_prefix("chest_put:") if put else id.trim_prefix("chest_take:")
				r = h.stash_move(slot, bid, ValleyHomes.GOOD_PREFIX + good, 1, put)
				open_chest(lv, bid)
			else:
				return
	last_result = r
	_say(lv, String(r.get("text", "")))


# ------------------------------------------------------------------ the room's cards

func _show(lv: Node, bid: int, kind: String, title: String, body: String, facts: Array, choices: Array) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _show_q76(lv, bid, kind, title, body, facts, choices)
	ValleyLife.QE("valley_homes_life._show", _qt)
	return _qr


func _show_q76(lv: Node, bid: int, kind: String, title: String, body: String, facts: Array, choices: Array) -> Dictionary:
	_card_kind = kind
	_card_bid = bid
	_lv = lv
	_ensure_card(lv)
	choices.append({"id": "home_leave", "text": ValleyHomes.word("leave"), "enabled": true, "hint": ""})
	return _card.present({"title": title, "subtitle": String(_homes(lv).house_by_bid(bid).get("label", "")), "body": body, "facts": facts,
		"choices": choices, "show_hints": true, "realm_material": "manuscript"})


## On the free floor: what lies put by is set out, else a new piece is bought; either way he carries it to its place.
func open_room(lv: Node, bid: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = open_room_q76(lv, bid)
	ValleyLife.QE("valley_homes_life.open_room", _qt)
	return _qr


func open_room_q76(lv: Node, bid: int) -> Dictionary:
	var h := _homes(lv)
	var slot := _slot(lv)
	var store := h.store_of(slot, bid)
	var most := int(ValleyHomes.room_num("max_pieces", 12))
	var full := h.pieces_owned(slot, bid) >= most
	var choices: Array = []
	for kind: String in ValleyHomes.piece_kinds():
		var d := ValleyHomes.piece_def(kind)
		var n := int(store.get(kind, 0))
		if n > 0:
			choices.append({"id": "room_set:" + kind, "text": ValleyHomes.word("room_set", {"a": String(d["word"])}), "enabled": true, "hint": ValleyHomes.word("room_set_hint", {"n": n})})
		else:
			choices.append({"id": "room_buy:" + kind, "text": ValleyHomes.word("room_buy", {"a": String(d["word"]), "price": int(d["price"])}), "enabled": not full,
				"hint": ValleyHomes.word("room_full" if full else "room_buy_hint")})
	return _show(lv, bid, "room", ValleyHomes.word("room_title", {"label": String(h.house_by_bid(bid).get("label", ""))}), ValleyHomes.word("room_body"), [
		{"k": ValleyHomes.word("fact_pieces"), "v": ValleyHomes.word("fact_pieces_v", {"n": h.pieces_of(slot, bid).size(), "max": most})},
		{"k": ValleyHomes.word("fact_purse"), "v": _money(maxi(0, h.purse_of(slot)))}], choices)


func open_piece(lv: Node, bid: int, kind: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = open_piece_q76(lv, bid, kind)
	ValleyLife.QE("valley_homes_life.open_piece", _qt)
	return _qr


func open_piece_q76(lv: Node, bid: int, kind: String) -> Dictionary:
	var a := String(ValleyHomes.piece_def(kind).get("word", kind))
	return _show(lv, bid, "piece", ValleyHomes.word("piece_title", {"a": a.substr(0, 1).to_upper() + a.substr(1)}), ValleyHomes.word("piece_body"), [], [
		{"id": "piece_move", "text": ValleyHomes.word("piece_move"), "enabled": true, "hint": ""},
		{"id": "piece_store", "text": ValleyHomes.word("piece_store"), "enabled": true, "hint": ""}])


## The piece in his arms does not go where he looks.
func open_held(lv: Node, bid: int, why: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = open_held_q76(lv, bid, why)
	ValleyLife.QE("valley_homes_life.open_held", _qt)
	return _qr


func open_held_q76(lv: Node, bid: int, why: String) -> Dictionary:
	last_result = {"ok": false, "error": "no_room", "why": why}
	return _show(lv, bid, "held", ValleyHomes.word("held_title"), ValleyHomes.word("why_door" if why == "door" else "held_body"), [], [
		{"id": "held_store", "text": ValleyHomes.word("piece_store"), "enabled": true, "hint": ""}])


# ------------------------------------------------------------------ the hearth: warmth, and the will

func _family_of(lv: Node) -> ValleyFamily:
	var _qt := ValleyLife.QB()
	var _qr: ValleyFamily = _family_of_q76(lv)
	ValleyLife.QE("valley_homes_life._family_of", _qt)
	return _qr


func _family_of_q76(lv: Node) -> ValleyFamily:
	return lv.get_node_or_null(ValleyFamily.NODE_NAME) as ValleyFamily


func open_hearth(lv: Node, bid: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = open_hearth_q76(lv, bid)
	ValleyLife.QE("valley_homes_life.open_hearth", _qt)
	return _qr


func open_hearth_q76(lv: Node, bid: int) -> Dictionary:
	var choices: Array = [{"id": "hearth_warm", "text": ValleyHomes.word("hearth_warm"), "enabled": true, "hint": ""}]
	var vf := _family_of(lv)
	if vf != null and not (vf.state(_slot(lv)).get("children", []) as Array).is_empty():
		choices.append({"id": "hearth_will", "text": ValleyHomes.word("will_row"), "enabled": true, "hint": ""})
	return _show(lv, bid, "hearth", ValleyHomes.word("hearth_title"), ValleyHomes.word("hearth_body"), [], choices)


## Half an hour by the fire: warm and dry.
func warm(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = warm_q76(lv)
	ValleyLife.QE("valley_homes_life.warm", _qt)
	return _qr


func warm_q76(lv: Node) -> Dictionary:
	var slot := _slot(lv)
	ValleyOrientation.pass_minutes(lv, ValleyHomes.num("room.warm_min", 30))
	var surf: ValleySurfaces = (lv.get(&"session") as Object).get(&"surfaces") as ValleySurfaces
	if surf != null and surf.get(&"needs") is Object:
		(surf.get(&"needs") as Object).call(&"warm_and_dry", slot)
	var needs: Variant = (lv.get(&"session") as Object).get(&"needs")
	if needs is NeedsSim:
		(needs as NeedsSim).warm_and_dry(slot)
	return {"ok": true, "text": ValleyHomes.word("hearth_warmed")}


## The will (G156): which child the house, its chest and the family's road go to. It is the family's own named heir
## (family_designate_heir): the succession reads it, by choice or after his death.
func open_heir(lv: Node, bid: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = open_heir_q76(lv, bid)
	ValleyLife.QE("valley_homes_life.open_heir", _qt)
	return _qr


func open_heir_q76(lv: Node, bid: int) -> Dictionary:
	var st := _family_of(lv).state(_slot(lv))
	var named := String(st.get("designated_heir_id", ""))
	var facts: Array = []
	var choices: Array = []
	for c: Dictionary in st.get("children", []):
		var hid := String(c.get("heir_id", ""))
		var nm := String(c.get("given_name", ""))
		if hid == named:
			facts.append({"k": ValleyHomes.word("will_now"), "v": nm})
		if choices.size() < 8:
			choices.append({"id": "heir:" + hid, "text": ValleyHomes.word("will_child", {"name": nm}), "enabled": true, "hint": ""})
	return _show(lv, bid, "heir", ValleyHomes.word("will_room_title"), ValleyHomes.word("will_room_body"), facts, choices)


func name_heir(lv: Node, bid: int, heir_id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = name_heir_q76(lv, bid, heir_id)
	ValleyLife.QE("valley_homes_life.name_heir", _qt)
	return _qr


func name_heir_q76(lv: Node, bid: int, heir_id: String) -> Dictionary:
	var vf := _family_of(lv)
	var slot := _slot(lv)
	var st := vf.state(slot) if vf != null else {}
	for c: Dictionary in st.get("children", []):
		if String(c.get("heir_id", "")) != heir_id:
			continue
		var args := {"name": String(c.get("given_name", "")), "label": String(_homes(lv).house_by_bid(bid).get("label", ""))}
		if String(st.get("designated_heir_id", "")) == heir_id:
			return {"ok": true, "text": ValleyHomes.word("will_same", args)}
		var r := vf.submit(slot, &"family_designate_heir", {"heir_id": heir_id})
		if bool(r.get("ok", false)):
			return {"ok": true, "text": ValleyHomes.word("will_named", args)}
	return {"ok": false, "text": ValleyHomes.word("claim_refused")}


# ------------------------------------------------------------------ the bed

## Why nobody sleeps there now ("" when the bed is free to use): asked by the button and by rest().
func rest_refusal(lv: Node, bid: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = rest_refusal_q76(lv, bid)
	ValleyLife.QE("valley_homes_life.rest_refusal", _qt)
	return _qr


func rest_refusal_q76(lv: Node, bid: int) -> String:
	var h := _homes(lv)
	if h == null or not h.door_open_for(_slot(lv), bid):
		return ValleyHomes.word("locked")
	if not ValleyOrientation.may_sleep(lv):  # lane N time (QA audit 1 item 8): beds are for the night, one sleep a night
		return ValleyHomes.word("not_night")
	return ValleyRest.fight_refusal(lv, _slot(lv))       # lane N: one rule for every bed


## Sleeps in the slot's own bed until the next first light (at least an hour away; at most a day): free, heals, warm
## and dry, and the house becomes the hearth home. The living clock moves as the tavern bed moves it.
func rest(lv: Node, bid: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = rest_q76(lv, bid)
	ValleyLife.QE("valley_homes_life.rest", _qt)
	return _qr


func rest_q76(lv: Node, bid: int) -> Dictionary:
	var h := _homes(lv)
	var slot := _slot(lv)
	var no := rest_refusal(lv, bid)
	if no != "":
		return {"ok": false, "text": no}
	var s: Object = lv.get(&"session")
	var t0 := int((s.get(&"chronicle") as Object).call(&"get_tick"))
	# Cloud Z: one way to sleep. A night in an owned house takes the same path as the Flagon's room and lane N's
	# homestead bed (ValleySurfaces.rest_at_home, then ValleyOrientation.after_rest runs the clock to first light, then
	# ValleyNeeds.after_sleep rests the needs). Before, the house moved the clock by its own code and the needs never
	# heard of the night (test_z_long_play / docs/cloud/STATUS_Z.md).
	var surf0: ValleySurfaces = s.get(&"surfaces") as ValleySurfaces
	var before := int(surf0.player_state(slot).get("rest_count", 0)) if surf0 != null and surf0.has_player(slot) else 0
	var rr: Dictionary = surf0.rest_at_home(slot, &"house", 8) if surf0 != null else {"ok": false}
	if not bool(rr.get("ok", false)):
		return {"ok": false, "text": ValleyHomes.word("locked")}
	var out := {"ok": true, "text": "", "from_tick": t0}
	var moved := ValleyOrientation.after_rest(lv, before, _woken.bind(lv, bid, before, out))
	out["passing"] = bool(moved.get("passing", false))
	return out


## The wake in one's own house. `out` is `rest`'s answer: its words stand in it when the night passed in that call, else
## they are said here.
func _woken(lv: Node, bid: int, before: int, out: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_woken_q76(lv, bid, before, out)
	ValleyLife.QE("valley_homes_life._woken", _qt)


func _woken_q76(lv: Node, bid: int, before: int, out: Dictionary) -> void:
	var h := _homes(lv)
	var slot := _slot(lv)
	var s: Object = lv.get(&"session")
	ValleyNeeds.of(lv).after_sleep(slot, before)
	var t1 := int((s.get(&"chronicle") as Object).call(&"get_tick"))
	var surf: ValleySurfaces = s.get(&"surfaces") as ValleySurfaces
	if surf != null and surf.has_player(slot):
		surf.set_hp(slot, int(surf.player_state(slot).get("max_hp", 100)))
		if surf.get(&"needs") is Object:
			(surf.get(&"needs") as Object).call(&"warm_and_dry", slot)
	h.set_hearth(slot, bid)
	h.reckon(slot, h.today())
	for line: Variant in h.take_news(slot):
		_say(lv, String(line))
	var comfy := h.sets_of(slot, bid) > 0 or not h.pieces_of(slot, bid).is_empty()
	var hud: Variant = lv.get(&"hud")
	if hud != null and is_instance_valid(hud) and (hud as Object).has_method(&"refresh"):
		(hud as Object).call(&"refresh", s, lv.get(&"world"), lv.call(&"current_camera_label"), bool(lv.get(&"_in_dungeon")))
	out.merge({"text": ValleyHomes.word("rested_comfort" if comfy else "rested"), "to_tick": t1, "advanced_min": t1 - int(out["from_tick"])}, true)
	if bool(out.get("passing", false)):
		_say(lv, String(out["text"]))


# ------------------------------------------------------------------ the placed furnishings

## Keeps one prop group per furnished house by its door (set 1: a bench and a planter; set 2: a lamp post and a
## barrel): the town's own voxel furniture (AiVoxelModels), no collision.
func sync_decor(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	sync_decor_q76(lv)
	ValleyLife.QE("valley_homes_life.sync_decor", _qt)


func sync_decor_q76(lv: Node) -> void:
	var h := _homes(lv)
	if h == null:
		return
	var sig_parts: Array = []
	for site: String in h.site_ids():
		var bid := int(h.house(site)["bid"])
		var owner := h.owner_of(bid)
		sig_parts.append("%s=%d" % [site, h.sets_of(owner, bid) if owner >= 0 else 0])
	var sig := ",".join(sig_parts)
	var root := lv.get_node_or_null(DECOR_NODE) as Node3D
	if root != null and sig == _decor_sig:
		return
	_decor_sig = sig
	if root == null:
		root = Node3D.new()
		root.name = DECOR_NODE
		lv.add_child(root)
	for c in root.get_children():
		root.remove_child(c)
		c.queue_free()
	var world: Object = lv.get(&"world") as Object
	for site: String in h.site_ids():
		var hs := h.house(site)
		var bid := int(hs["bid"])
		var owner := h.owner_of(bid)
		var sets := h.sets_of(owner, bid) if owner >= 0 else 0
		if sets <= 0:
			continue
		var g := Node3D.new()
		g.name = "Decor_" + site
		root.add_child(g)
		_build_set(g, world, hs, sets)


## How many furnishing pieces stand by the door of `site` (tests and the photo list read it).
func decor_count(lv: Node, site: String) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = decor_count_q76(lv, site)
	ValleyLife.QE("valley_homes_life.decor_count", _qt)
	return _qr


func decor_count_q76(lv: Node, site: String) -> int:
	var root := lv.get_node_or_null(DECOR_NODE)
	var g := root.get_node_or_null("Decor_" + site) if root != null else null
	return g.get_child_count() if g != null else 0


func _furnish(parent: Node3D, world: Object, at: Vector3, model: String, yaw: float) -> void:
	var _qt := ValleyLife.QB()
	_furnish_q76(parent, world, at, model, yaw)
	ValleyLife.QE("valley_homes_life._furnish", _qt)


func _furnish_q76(parent: Node3D, world: Object, at: Vector3, model: String, yaw: float) -> void:
	var mi := AiVoxelModels.make(model, true)
	if not is_instance_valid(mi):
		return
	mi.position = StandIns.low_ground(world, at)
	mi.rotation.y = yaw
	parent.add_child(mi)


func _build_set(g: Node3D, world: Object, hs: Dictionary, sets: int) -> void:
	var _qt := ValleyLife.QB()
	_build_set_q76(g, world, hs, sets)
	ValleyLife.QE("valley_homes_life._build_set", _qt)


func _build_set_q76(g: Node3D, world: Object, hs: Dictionary, sets: int) -> void:
	var door: Vector3 = hs["door"]
	var out: Vector3 = hs["out"]
	var side: Vector3 = hs["side"]
	var yaw := atan2(out.x, out.z)
	# Against the front wall, either side of the door, and clear of the way in.
	_furnish(g, world, door + out * 0.30 + side * 1.75, "bench", yaw)
	_furnish(g, world, door + out * 0.28 - side * 1.25, "planter", yaw)
	_furnish(g, world, door + out * 0.28 - side * 2.55, "planter", yaw)
	if sets < 2:
		return
	_furnish(g, world, door + out * 0.55 + side * 2.75, "patrol_lantern_pole", yaw)
	_furnish(g, world, door + out * 0.42 + side * 0.95, "barrel", yaw)

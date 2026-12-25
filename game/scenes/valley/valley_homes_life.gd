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
	var zzt := Time.get_ticks_usec()
	var s: Variant = lv.get(&"session") if lv != null else null
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _homes:48")
	if s == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _homes:50")
	var h := ValleyHomes.of(s as Object)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _homes:51")
	if h != null:
		var body: Variant = lv.get(&"player_actor")
		h.ensure_houses(lv.get(&"world") as Object, (body as Node3D).global_position if body is Node3D and is_instance_valid(body) and (body as Node3D).is_inside_tree() else Vector3.INF)
		_real_doors(lv, h)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _homes:55")
	return h


## The plan knows a cottage's door as the middle of its front; the raised house has it where its grammar put it. From
## then on every reader of ValleyHomes.houses (the prompts, the props, the family's doorstep) has the doorway itself.
func _real_doors(lv: Node, h: ValleyHomes) -> void:
	var zzt := Time.get_ticks_usec()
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
	var zzt := Time.get_ticks_usec()
	return int(lv.get(&"local_slot"))


func _say(lv: Node, text: String) -> void:
	var zzt := Time.get_ticks_usec()
	if text == "":
		return
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _say:80")
	last_text = text
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _say:81")
	var hud: Variant = lv.get(&"hud")
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _say:82")
	if hud != null and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", text)


# ------------------------------------------------------------------ ValleyLife provider

func interact_candidates(lv: Node, pos: Vector3, fwd: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd interact_candidates:90")
	var h := _homes(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd interact_candidates:91")
	if h == null or AwayTown.is_away(lv):   # cloud Y: his house and the houses for sale are the home town's
		return out
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd interact_candidates:93")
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
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd interact_candidates:114")
	return out


## Where the deed hangs: on the wall beside his doorway.
static func deed_point(f: Dictionary) -> Vector3:
	var zzt := Time.get_ticks_usec()
	return (f["door"] as Vector3) + (f["side"] as Vector3) * (float(f["w"]) * 0.5 + 0.55)


## Under his own roof: the piece in his arms before all else; then the doorway, the bed, the chest, the hearth and his
## own pieces, as he stands by them; on the free floor, the furnishing of it.
func _inside_candidates(lv: Node, h: ValleyHomes, site: String, bid: int, f: Dictionary, pos: Vector3, fwd: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _inside_candidates:126")
	var mine := h.door_open_for(_slot(lv), bid)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _inside_candidates:127")
	var add := func(what: String, at: Vector3, reach: float, bias: float, more: Dictionary = {}) -> void:
		var c := {"id": "home_%s:%s" % [what, site], "site": site, "bid": bid, "do": what, "pos": Vector3(at.x, pos.y, at.z), "reach": reach, "fixed": true, "bias_deg": bias}
		c.merge(more, true)
		out.append(c)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _inside_candidates:131")
	if mine and room.held != "":
		add.call("put", pos + fwd * 0.6, 2.0, InteractPick.PRIORITY_DEG)
		return out
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _inside_candidates:134")
	var sill := (f["door"] as Vector3) - (f["out"] as Vector3) * 0.3
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _inside_candidates:135")
	if Vector2(sill.x - pos.x, sill.z - pos.z).length() <= HomeVisits.OUT_REACH_M:
		add.call("out", sill, HomeVisits.OUT_REACH_M, HomeVisits.OUT_BIAS_DEG)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _inside_candidates:137")
	if not mine:
		return out
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _inside_candidates:139")
	for lk: Dictionary in f["looks"]:
		var kind := HomeVisits.plain_kind(String(lk["kind"]))
		var lp: Vector3 = lk["pos"]
		var m := Vector2(lp.x - pos.x, lp.z - pos.z).length()
		if kind in ["bed", "chest", "hearth"] and absf(lp.y - pos.y) < HomeVisits.FLOOR_H_M and m <= HomeVisits.LOOK_REACH_M:
			var yaw := float(lk.get("yaw", 0.0))     # toward the piece itself, from the spot one uses it at
			add.call(kind, lp + Vector3(sin(yaw), 0.0, cos(yaw)) * PIECE_AHEAD_M, HomeVisits.LOOK_REACH_M + PIECE_AHEAD_M, -12.0)      # a person he looks at comes first
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _inside_candidates:146")
	for p: Dictionary in room.pieces_near(f, h.pieces_of(_slot(lv), bid), pos):
		add.call("piece", p["at"], float(p["reach"]), 0.0, {"id": "home_piece:%s:%d" % [site, int(p["i"])], "i": int(p["i"]), "piece": String(p["kind"])})
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _inside_candidates:148")
	for c: Dictionary in room.kids:
		var cp: Vector3 = c["pos"]
		if int(c["person"]) != 0:
			add.call("child", cp, ResidentTalk.TALK_REACH_M, 0.0, {"id": "home_child:" + String(c["key"]), "fixed": false, "child": c})
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _inside_candidates:152")
	add.call("room", pos + fwd * 0.6, 2.0, -ROOM_BIAS_DEG)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _inside_candidates:153")
	return out


## The spot just outside the house's door where the interact key reaches it.
static func door_point(hs: Dictionary) -> Vector3:
	var zzt := Time.get_ticks_usec()
	return (hs["door"] as Vector3) + (hs["out"] as Vector3) * 0.6


func interact_prompt(lv: Node, t: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var h := _homes(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd interact_prompt:163")
	if h == null:
		return ""
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd interact_prompt:165")
	var bid := int(t.get("bid", 0))
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd interact_prompt:166")
	var hs := h.house_by_bid(bid)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd interact_prompt:167")
	var label := String(hs.get("label", ""))
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd interact_prompt:168")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd interact_prompt:169")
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
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd interact_prompt:181")
	match h.standing_at_door(slot, bid):
		"sale":
			return ValleyHomes.word("prompt_sale", {"label": label, "price": int(h.deed(bid).get("deed_value", 0))})
		"held":
			return ValleyHomes.word("prompt_held", {"label": label, "holder": h.holder_name(bid)})
		"will":
			return ValleyHomes.word("prompt_will", {"label": label, "holder": h.holder_name(bid)})
		"owned", "will_other", "shut":
			return ValleyHomes.word("prompt_locked", {"label": label})
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd interact_prompt:190")
	if h.is_seized(slot, bid):
		return ValleyHomes.word("prompt_seized", {"label": label})
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd interact_prompt:192")
	return ValleyHomes.word("prompt_home", {"label": label})


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var h := _homes(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd use_interact_target:197")
	if h == null:
		return false
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd use_interact_target:199")
	_lv = lv
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd use_interact_target:200")
	var bid := int(t.get("bid", 0))
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd use_interact_target:201")
	if h.house_by_bid(bid).is_empty():
		return false
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd use_interact_target:203")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd use_interact_target:204")
	if String(t.get("do", "")) != "":
		return _use_inside(lv, h, t)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd use_interact_target:206")
	var door := h.standing_at_door(slot, bid)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd use_interact_target:207")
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
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd use_interact_target:223")
	return true


## Through his own door; the household says a word as he comes in. False where the house has no inside.
func go_in(lv: Node, bid: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var h := _homes(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd go_in:229")
	var site := String(h.house_by_bid(bid).get("site", ""))
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd go_in:230")
	if not room.step(lv, site, true):
		return false
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd go_in:232")
	last_result = {"ok": true, "text": ""}
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd go_in:233")
	_say(lv, ValleyWeave.town_door_greeting(lv, _slot(lv), site))
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd go_in:234")
	return true


func _use_inside(lv: Node, h: ValleyHomes, t: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var bid := int(t["bid"])
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _use_inside:239")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _use_inside:240")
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
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _use_inside:276")
	return true


func on_valley_tick(lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if room.held != "":
		var hk := _homes(lv)
		if hk == null or int(hk.store_of(_slot(lv), room.held_bid).get(room.held, 0)) <= 0:
			room.let_go()                      # a load, or the house gone: it is not his to carry
		room.carry(lv, room.frame(lv, String(hk.house_by_bid(room.held_bid).get("site", ""))) if hk != null and room.held != "" else {})
	elif room.has_ghost():
		room.carry(lv, {})
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd on_valley_tick:287")
	_tick_acc += dt
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd on_valley_tick:288")
	if _tick_acc < 0.25:
		return
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd on_valley_tick:290")
	_tick_acc = 0.0
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd on_valley_tick:291")
	var h := _homes(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd on_valley_tick:292")
	if h == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd on_valley_tick:294")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd on_valley_tick:295")
	h.reckon(slot, h.today())
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd on_valley_tick:296")
	for line: Variant in h.take_news(slot):
		_say(lv, String(line))
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd on_valley_tick:298")
	for left: Dictionary in h.take_later(slot):
		_wait_lines.append(left)
		_wait_s = LATER_S
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd on_valley_tick:301")
	if not _wait_lines.is_empty():
		_wait_s -= 0.25
		if _wait_s <= 0.0:
			for told: Dictionary in _wait_lines:
				if h.standing_at_door(slot, int(told["bid"])) == String(told["door"]):      # not after a load to before it
					_say(lv, String(told["text"]))
			_wait_lines.clear()
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd on_valley_tick:308")
	_found_in(lv, h)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd on_valley_tick:309")
	sync_decor(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd on_valley_tick:310")
	if not AwayTown.is_away(lv):
		room.sync(lv, h)


# ------------------------------------------------------------------ the house of one who lives

## Where the holder of house `bid` is: "with" (he follows the player), "asleep" (at home, by night) or "out".
func holder_state(lv: Node, bid: int) -> String:
	var zzt := Time.get_ticks_usec()
	var h := _homes(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd holder_state:319")
	var cid := String((h.house_by_bid(bid).get("row", {}) as Dictionary).get("holder", ""))
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd holder_state:320")
	var life := ValleyLife.of(lv).provider("companions") as ValleyCompanionLife
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd holder_state:321")
	var cp := life.party(lv) if life != null else null
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd holder_state:322")
	if cp == null:
		return "out"
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd holder_state:324")
	if not cp.get_companion(_slot(lv), cid).is_empty():
		return "with"
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd holder_state:326")
	return "asleep" if ValleyHomes.sleeps_at_home(lv, cid) and life.candidate_body(cid) == null else "out"


## The town's rule for a home (HomeVisits): the latch is up while he is out, and by night, with him asleep in it, going in
## is a Trespass. He who travels with the player has told him to go in.
func knock(lv: Node, bid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var h := _homes(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd knock:333")
	_lv = lv
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd knock:334")
	var st := holder_state(lv, bid)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd knock:335")
	var key: String = {"with": "go_in", "out": "go_in_empty", "asleep": "go_in_night"}[st]
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd knock:336")
	_card_kind = "knock"
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd knock:337")
	_card_bid = bid
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd knock:338")
	_ensure_card(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd knock:339")
	return _card.present({"title": String(h.house_by_bid(bid).get("label", "")), "subtitle": HomeVisits.word("sub_night" if st == "asleep" else "sub_out"),
		"body": ValleyHomes.word("held_with", {"holder": h.holder_name(bid)}) if st == "with" else HomeVisits.word("night" if st == "asleep" else "nobody"),
		"facts": [{"k": HomeVisits.word("fact_people"), "v": h.holder_name(bid)}], "show_hints": true, "realm_material": "manuscript", "choices": [
			{"id": "home_visit", "text": HomeVisits.word(key), "enabled": true, "hint": HomeVisits.word(key + "_hint")},
			{"id": "home_leave", "text": ValleyHomes.word("leave"), "enabled": true, "hint": ""}]})


## A man found by night in the house of its sleeping holder, however he came in: said, and a Trespass once a night.
func _found_in(lv: Node, h: ValleyHomes) -> void:
	var zzt := Time.get_ticks_usec()
	var pc := lv.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _found_in:349")
	var hv := ValleyLife.of(lv).provider("home_visits") as HomeVisits
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _found_in:350")
	if pc == null or hv == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _found_in:352")
	for site: String in h.site_ids():
		var bid := int(h.house(site)["bid"])
		if h.standing_at_door(_slot(lv), bid) != "held" or not ValleyHouseRoom.in_house(room.frame(lv, site), pc.global_position) or holder_state(lv, bid) != "asleep":
			continue
		var key := "holder:" + String((h.house(site)["row"] as Dictionary)["holder"])
		hv.wake(lv, site, HomeVisits.word("woken", {"sleeper": h.holder_name(bid)}), key, _holder_person(lv, key, h.holder_name(bid)))


## The holder among the town's people, so that a deed has somebody it was done to.
static func _holder_person(lv: Node, key: String, named: String) -> int:
	var zzt := Time.get_ticks_usec()
	var deeds := (lv.get(&"session") as Object).get(&"deeds") as ValleyDeeds
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _holder_person:363")
	if deeds == null:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _holder_person:365")
	var st: Object = deeds.ensure()
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _holder_person:366")
	var pid := int(st.call(&"person_by_key", StringName(key)))
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _holder_person:367")
	if pid == 0:
		pid = int(st.call(&"add_person", {"name": named, "first": named.split(" ")[0], "sex": "x", "role": "role.guard", "traits": [0, 0, 0, 0, 0, 0, 0, 0],
			"wealth": 5, "key": StringName(key), "location": int(st.get(&"venue")), "flags": PeopleEnums.P_ALIVE | PeopleEnums.P_PERMANENT}))
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _holder_person:370")
	return pid


# ------------------------------------------------------------------ cards

func _ensure_card(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var orch: Variant = lv.get(&"hud_orchestrator")
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _ensure_card:377")
	if _card == null or not is_instance_valid(_card):
		_card = lv.get_node_or_null(CARD_NODE) as InteractionCardPresenter
		if _card == null:
			_card = InteractionCardPresenter.new()
			_card.name = CARD_NODE
			lv.add_child(_card)
		if not _card.choice_selected.is_connected(_on_choice):
			_card.choice_selected.connect(_on_choice)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _ensure_card:385")
	_card.bind(orch as Object if orch != null and is_instance_valid(orch) else null, _slot(lv))


func close_card() -> void:
	var zzt := Time.get_ticks_usec()
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd close_card:391")
	_card_kind = ""


func _money(n: int) -> String:
	var zzt := Time.get_ticks_usec()
	return VoiceWords.money(n)


func open_sale(lv: Node, bid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var h := _homes(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_sale:400")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_sale:401")
	var d := h.deed(bid)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_sale:402")
	var label := String(h.house_by_bid(bid).get("label", ""))
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_sale:403")
	var price := int(d.get("deed_value", 0))
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_sale:404")
	var facts: Array = [
		{"k": ValleyHomes.word("fact_price"), "v": _money(price)},
		{"k": ValleyHomes.word("fact_upkeep"), "v": _money(h.upkeep_of(bid))},
		{"k": ValleyHomes.word("fact_purse"), "v": _money(maxi(0, h.purse_of(slot)))},
	]
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_sale:409")
	var need := h.min_standing_of(bid)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_sale:410")
	if need > 0:
		# The town's standing, not the realm's the hall's book keeps: named as such (ValleyRankVerbs.standing_words).
		facts.append({"k": ValleyHomes.word("fact_standing", {"place": h.town_name(bid)}),
			"v": ValleyHomes.word("fact_standing_v", {"need": need, "have": h.standing_of(slot, bid)})})
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_sale:414")
	var no := h.buy_refusal(slot, bid)      # a sale the town would refuse is a shut button with the town's reason on it
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_sale:415")
	_card_kind = "sale"
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_sale:416")
	_card_bid = bid
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_sale:417")
	_ensure_card(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_sale:418")
	return _card.present({"title": ValleyHomes.word("sale_title", {"label": label}), "subtitle": h.town_name(bid),
		"body": ValleyHomes.word("sale_body"), "facts": facts, "show_hints": true, "realm_material": "manuscript",
		"choices": [
			{"id": "home_buy", "text": ValleyHomes.word("buy"), "enabled": no == "",
				"hint": no if no != "" else ValleyHomes.word("buy_hint", {"price": price, "upkeep": h.upkeep_of(bid)})},
			{"id": "home_leave", "text": ValleyHomes.word("leave"), "enabled": true, "hint": ""},
		]})


## The will on the door of a house left to the slot: what it costs to take, and what it costs to keep.
func open_will(lv: Node, bid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var h := _homes(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_will:430")
	var tax := h.inheritance_tax_of(bid)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_will:431")
	_card_kind = "will"
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_will:432")
	_card_bid = bid
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_will:433")
	_ensure_card(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_will:434")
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
	var zzt := Time.get_ticks_usec()
	var no := h.refusal(slot, bid, act)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _row:449")
	return {"id": "home_" + act, "text": text, "enabled": no == "", "hint": no if no != "" else hint}


func open_home(lv: Node, bid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var h := _homes(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_home:454")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_home:455")
	var hs := h.home_state(slot, bid)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_home:456")
	var label := String(h.house_by_bid(bid).get("label", ""))
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_home:457")
	var sets := int(hs["sets"])
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_home:458")
	var max_sets := ValleyHomes.max_sets_for(LoreSk.book(h.session), slot)   # cloud SK: stewardship's sets
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_home:459")
	var owed := int(h.deed(bid).get("tax_arrears_cp", 0))
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_home:460")
	var lodger := String(hs["lodger"])
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_home:461")
	var facts: Array = [
		{"k": ValleyHomes.word("fact_upkeep"), "v": _money(h.upkeep_of(bid))},
		{"k": ValleyHomes.word("fact_comfort"), "v": "%d / %d" % [sets, max_sets]},
		{"k": ValleyHomes.word("fact_stash"), "v": _stash_line(h.stash_of(slot, bid))},
	]
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_home:466")
	if lodger != "":
		facts.append({"k": ValleyHomes.word("fact_lodger"), "v": "%s, %s" % [lodger, _money(h.rent_of(slot, bid))]})
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_home:468")
	if owed > 0:
		facts.append({"k": ValleyHomes.word("fact_arrears"), "v": _money(owed)})
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_home:470")
	var fprice := ValleyHomes.furnish_price_for(LoreSk.book(h.session), slot)   # cloud SK: stewardship's price
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_home:471")
	var no_bed := rest_refusal(lv, bid)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_home:472")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_home:473")
	var bare := room.frame(lv, String(h.house_by_bid(bid).get("site", ""))).is_empty()     # no room to walk into: bed and chest here
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_home:474")
	if bare:
		choices.append({"id": "home_rest", "text": ValleyHomes.word("rest"), "enabled": no_bed == "", "hint": no_bed if no_bed != "" else ValleyHomes.word("rest_hint")})
		choices.append({"id": "home_chest", "text": ValleyHomes.word("chest"), "enabled": true, "hint": ValleyHomes.word("chest_hint")})
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_home:477")
	choices.append(_row(h, slot, bid, "furnish", ValleyHomes.word("furnish", {"price": fprice}) if sets < max_sets else ValleyHomes.word("furnish_full"), ValleyHomes.word("furnish_hint")))
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_home:478")
	if lodger == "":
		choices.append(_row(h, slot, bid, "let", ValleyHomes.word("let", {"rent": h.rent_of(slot, bid)}), ValleyHomes.word("let_hint")))
	else:
		if h.may_ask_ahead(slot, bid):      # cloud SK act: stewardship.act_ahead
			choices.append({"id": "home_ahead", "text": SkActs.words(h.session, "act.stewardship.ahead", {"n": h.rent_ahead_of(slot, bid, ValleyHomes.AHEAD_WEEKS)}),
				"enabled": true, "hint": SkActs.words(h.session, "act.stewardship.ahead.hint", {"weeks": ValleyHomes.AHEAD_WEEKS})})
		choices.append(_row(h, slot, bid, "evict", ValleyHomes.word("evict", {"lodger": lodger}), ""))
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_home:485")
	if owed > 0:
		choices.append(_row(h, slot, bid, "pay", ValleyHomes.word("pay_arrears", {"owed": owed}), ""))
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_home:487")
	choices.append({"id": "home_leave", "text": ValleyHomes.word("leave"), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_home:488")
	_card_kind = "home"
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_home:489")
	_card_bid = bid
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_home:490")
	_ensure_card(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_home:491")
	var body := ValleyHomes.word("home_body_lodger", {"lodger": lodger}) if lodger != "" else ValleyHomes.word("home_body")
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_home:492")
	var greet := ValleyWeave.town_door_greeting(lv, slot, String(h.house_by_bid(bid).get("site", "")))   # the family who live here
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_home:493")
	if greet != "":
		body = greet + " " + body
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_home:495")
	return _card.present({"title": ValleyHomes.word("home_title" if bare else "home_deed_title", {"label": label}), "subtitle": h.town_name(bid),
		"body": body, "facts": facts, "choices": choices, "show_hints": true, "realm_material": "manuscript"})


func open_seized(lv: Node, bid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var h := _homes(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_seized:501")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_seized:502")
	var label := String(h.house_by_bid(bid).get("label", ""))
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_seized:503")
	var owed := int(h.deed(bid).get("tax_arrears_cp", 0))
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_seized:504")
	_card_kind = "seized"
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_seized:505")
	_card_bid = bid
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_seized:506")
	_ensure_card(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_seized:507")
	return _card.present({"title": ValleyHomes.word("seized_title", {"label": label}), "subtitle": h.town_name(bid),
		"body": ValleyHomes.word("seized_body", {"owed": owed}),
		"facts": [{"k": ValleyHomes.word("fact_arrears"), "v": _money(owed)}, {"k": ValleyHomes.word("fact_stash"), "v": _stash_line(h.stash_of(slot, bid))}],
		"choices": [
			_row(h, slot, bid, "pay", ValleyHomes.word("pay_arrears", {"owed": owed}), ""),
			{"id": "home_chest", "text": ValleyHomes.word("chest"), "enabled": true, "hint": ValleyHomes.word("chest_hint")},
			{"id": "home_leave", "text": ValleyHomes.word("leave"), "enabled": true, "hint": ""},
		], "show_hints": true, "realm_material": "manuscript"})


func open_chest(lv: Node, bid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var h := _homes(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_chest:519")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_chest:520")
	var label := String(h.house_by_bid(bid).get("label", ""))
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_chest:521")
	var stash := h.stash_of(slot, bid)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_chest:522")
	var step := ValleyHomes.num("stash_step", 10)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_chest:523")
	var held := int(stash.get(ValleyHomes.MONEY_KEY, 0))
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_chest:524")
	var choices: Array = [
		{"id": "chest_put_money", "text": ValleyHomes.word("put_money", {"n": step}), "enabled": h.purse_of(slot) >= step, "hint": ""},
		{"id": "chest_take_money", "text": ValleyHomes.word("take_money", {"n": mini(step, held) if held > 0 else step}), "enabled": held > 0, "hint": ""},
	]
	# Everything the slot owns goes in and out by the same rows (cloud W ledger): market goods, herbs, barter goods,
	# stolen wares (their mark goes with them) and single items; a page at a time.
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_chest:530")
	var rows := chest_rows(lv, bid)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_chest:531")
	var pages := maxi(1, int(ceil(float(rows.size()) / float(CHEST_ROWS))))
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_chest:532")
	_chest_page = posmod(_chest_page, pages)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_chest:533")
	choices.append_array(rows.slice(_chest_page * CHEST_ROWS, (_chest_page + 1) * CHEST_ROWS))
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_chest:534")
	if pages > 1:
		choices.append({"id": "chest_more", "text": ValleyHomes.word("chest_more", {"page": _chest_page + 1, "pages": pages}), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_chest:536")
	choices.append({"id": "chest_back", "text": ValleyHomes.word("back"), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_chest:537")
	_card_kind = "chest"
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_chest:538")
	_card_bid = bid
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_chest:539")
	_ensure_card(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_chest:540")
	return _card.present({"title": ValleyHomes.word("chest_title", {"label": label}), "subtitle": h.town_name(bid),
		"body": ValleyHomes.word("chest_body"), "facts": [{"k": ValleyHomes.word("fact_stash"), "v": _stash_line(stash)},
			{"k": ValleyHomes.word("fact_purse"), "v": _money(maxi(0, h.purse_of(slot)))}],
		"choices": choices, "show_hints": true, "realm_material": "manuscript"})


## The chest card's rows for goods and items: what lies in the chest and what is carried, one row each way.
func chest_rows(lv: Node, bid: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd chest_rows:549")
	var h := _homes(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd chest_rows:550")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd chest_rows:551")
	var stash := h.stash_of(slot, bid)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd chest_rows:552")
	var surf: ValleySurfaces = lv.get(&"session").get(&"surfaces") as ValleySurfaces
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd chest_rows:553")
	var carried := {}
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd chest_rows:554")
	var ids: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd chest_rows:555")
	for g: StringName in ValleyPurse.GOODS:
		ids.append(String(g))
		carried[String(g)] = surf.goods_of(slot, g) if surf != null else 0
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd chest_rows:558")
	var book := h.deeds_book()
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd chest_rows:559")
	var led: ItemLedger = book.item_ledger if book != null else null
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd chest_rows:560")
	var others := {}
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd chest_rows:561")
	if led != null and led.is_slot_active(slot):
		for r: Dictionary in led.goods_rows(slot):
			if not String(r["id"]) in ids:
				carried[String(r["id"])] = int(carried.get(String(r["id"]), 0)) + int(r["count"])
				others[String(r["id"])] = true
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd chest_rows:566")
	for k: Variant in stash:
		var gid := String(k).trim_prefix(ValleyHomes.GOOD_PREFIX)
		if String(k) != ValleyHomes.MONEY_KEY and not gid in ids:
			others[gid] = true
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd chest_rows:570")
	var more: Array = others.keys()
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd chest_rows:571")
	more.sort()
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd chest_rows:572")
	for m: Variant in more:
		ids.append(String(m))
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd chest_rows:574")
	for g2: String in ids:
		if int(carried.get(g2, 0)) > 0:
			out.append({"id": "chest_put:" + g2, "text": ValleyHomes.word("put_good", {"good": good_word(g2)}), "enabled": true, "hint": ""})
		if int(stash.get(ValleyHomes.GOOD_PREFIX + g2, 0)) > 0:
			out.append({"id": "chest_take:" + g2, "text": ValleyHomes.word("take_good", {"good": good_word(g2)}), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd chest_rows:579")
	if led == null or not led.is_slot_active(slot):
		return out
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd chest_rows:581")
	for it: ItemModel in book.stash_items(bid):
		out.append({"id": "chest_take_item:%d" % it.item_id, "text": ValleyHomes.word("take_item", {"item": it.display_name}), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd chest_rows:583")
	var worn: Array = (led.slot_state(slot).get("equipment", {}) as Dictionary).values()
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd chest_rows:584")
	for it2: ItemModel in led.list_items(slot):
		if not led.is_away(slot, it2.item_id) and not it2.item_id in worn:
			out.append({"id": "chest_put_item:%d" % it2.item_id, "text": ValleyHomes.word("put_item", {"item": it2.display_name}), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd chest_rows:587")
	return out


## A good's word on the chest's rows ("meat fish" stays as the card had it; the rest by their own names).
static func good_word(id: String) -> String:
	var zzt := Time.get_ticks_usec()
	return id.trim_prefix("flora_").replace("_", " ")


func _stash_line(stash: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	if stash.is_empty():
		return "-"
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _stash_line:598")
	var parts: Array = []
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _stash_line:599")
	var ks: Array = stash.keys()
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _stash_line:600")
	ks.sort()
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _stash_line:601")
	for k: Variant in ks:
		var key := String(k)
		if key == ValleyHomes.MONEY_KEY:
			parts.append(_money(int(stash[k])))
		else:
			parts.append("%d %s" % [int(stash[k]), key.trim_prefix(ValleyHomes.GOOD_PREFIX).replace("_", " ")])
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _stash_line:607")
	return ", ".join(parts)


func _on_choice(id: String) -> void:
	var zzt := Time.get_ticks_usec()
	var lv := _lv
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _on_choice:612")
	if lv == null or not is_instance_valid(lv):
		return
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _on_choice:614")
	var h := _homes(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _on_choice:615")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _on_choice:616")
	var bid := _card_bid
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _on_choice:617")
	var r: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _on_choice:618")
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
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _on_choice:721")
	last_result = r
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _on_choice:722")
	_say(lv, String(r.get("text", "")))


# ------------------------------------------------------------------ the room's cards

func _show(lv: Node, bid: int, kind: String, title: String, body: String, facts: Array, choices: Array) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	_card_kind = kind
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _show:729")
	_card_bid = bid
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _show:730")
	_lv = lv
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _show:731")
	_ensure_card(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _show:732")
	choices.append({"id": "home_leave", "text": ValleyHomes.word("leave"), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _show:733")
	return _card.present({"title": title, "subtitle": String(_homes(lv).house_by_bid(bid).get("label", "")), "body": body, "facts": facts,
		"choices": choices, "show_hints": true, "realm_material": "manuscript"})


## On the free floor: what lies put by is set out, else a new piece is bought; either way he carries it to its place.
func open_room(lv: Node, bid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var h := _homes(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_room:740")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_room:741")
	var store := h.store_of(slot, bid)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_room:742")
	var most := int(ValleyHomes.room_num("max_pieces", 12))
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_room:743")
	var full := h.pieces_owned(slot, bid) >= most
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_room:744")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_room:745")
	for kind: String in ValleyHomes.piece_kinds():
		var d := ValleyHomes.piece_def(kind)
		var n := int(store.get(kind, 0))
		if n > 0:
			choices.append({"id": "room_set:" + kind, "text": ValleyHomes.word("room_set", {"a": String(d["word"])}), "enabled": true, "hint": ValleyHomes.word("room_set_hint", {"n": n})})
		else:
			choices.append({"id": "room_buy:" + kind, "text": ValleyHomes.word("room_buy", {"a": String(d["word"]), "price": int(d["price"])}), "enabled": not full,
				"hint": ValleyHomes.word("room_full" if full else "room_buy_hint")})
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_room:753")
	return _show(lv, bid, "room", ValleyHomes.word("room_title", {"label": String(h.house_by_bid(bid).get("label", ""))}), ValleyHomes.word("room_body"), [
		{"k": ValleyHomes.word("fact_pieces"), "v": ValleyHomes.word("fact_pieces_v", {"n": h.pieces_of(slot, bid).size(), "max": most})},
		{"k": ValleyHomes.word("fact_purse"), "v": _money(maxi(0, h.purse_of(slot)))}], choices)


func open_piece(lv: Node, bid: int, kind: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var a := String(ValleyHomes.piece_def(kind).get("word", kind))
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_piece:760")
	return _show(lv, bid, "piece", ValleyHomes.word("piece_title", {"a": a.substr(0, 1).to_upper() + a.substr(1)}), ValleyHomes.word("piece_body"), [], [
		{"id": "piece_move", "text": ValleyHomes.word("piece_move"), "enabled": true, "hint": ""},
		{"id": "piece_store", "text": ValleyHomes.word("piece_store"), "enabled": true, "hint": ""}])


## The piece in his arms does not go where he looks.
func open_held(lv: Node, bid: int, why: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	last_result = {"ok": false, "error": "no_room", "why": why}
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_held:768")
	return _show(lv, bid, "held", ValleyHomes.word("held_title"), ValleyHomes.word("why_door" if why == "door" else "held_body"), [], [
		{"id": "held_store", "text": ValleyHomes.word("piece_store"), "enabled": true, "hint": ""}])


# ------------------------------------------------------------------ the hearth: warmth, and the will

func _family_of(lv: Node) -> ValleyFamily:
	var zzt := Time.get_ticks_usec()
	return lv.get_node_or_null(ValleyFamily.NODE_NAME) as ValleyFamily


func open_hearth(lv: Node, bid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var choices: Array = [{"id": "hearth_warm", "text": ValleyHomes.word("hearth_warm"), "enabled": true, "hint": ""}]
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_hearth:780")
	var vf := _family_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_hearth:781")
	if vf != null and not (vf.state(_slot(lv)).get("children", []) as Array).is_empty():
		choices.append({"id": "hearth_will", "text": ValleyHomes.word("will_row"), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_hearth:783")
	return _show(lv, bid, "hearth", ValleyHomes.word("hearth_title"), ValleyHomes.word("hearth_body"), [], choices)


## Half an hour by the fire: warm and dry.
func warm(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd warm:789")
	ValleyOrientation.pass_minutes(lv, ValleyHomes.num("room.warm_min", 30))
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd warm:790")
	var surf: ValleySurfaces = (lv.get(&"session") as Object).get(&"surfaces") as ValleySurfaces
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd warm:791")
	if surf != null and surf.get(&"needs") is Object:
		(surf.get(&"needs") as Object).call(&"warm_and_dry", slot)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd warm:793")
	var needs: Variant = (lv.get(&"session") as Object).get(&"needs")
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd warm:794")
	if needs is NeedsSim:
		(needs as NeedsSim).warm_and_dry(slot)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd warm:796")
	return {"ok": true, "text": ValleyHomes.word("hearth_warmed")}


## The will (G156): which child the house, its chest and the family's road go to. It is the family's own named heir
## (family_designate_heir): the succession reads it, by choice or after his death.
func open_heir(lv: Node, bid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st := _family_of(lv).state(_slot(lv))
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_heir:803")
	var named := String(st.get("designated_heir_id", ""))
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_heir:804")
	var facts: Array = []
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_heir:805")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_heir:806")
	for c: Dictionary in st.get("children", []):
		var hid := String(c.get("heir_id", ""))
		var nm := String(c.get("given_name", ""))
		if hid == named:
			facts.append({"k": ValleyHomes.word("will_now"), "v": nm})
		if choices.size() < 8:
			choices.append({"id": "heir:" + hid, "text": ValleyHomes.word("will_child", {"name": nm}), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd open_heir:813")
	return _show(lv, bid, "heir", ValleyHomes.word("will_room_title"), ValleyHomes.word("will_room_body"), facts, choices)


func name_heir(lv: Node, bid: int, heir_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var vf := _family_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd name_heir:818")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd name_heir:819")
	var st := vf.state(slot) if vf != null else {}
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd name_heir:820")
	for c: Dictionary in st.get("children", []):
		if String(c.get("heir_id", "")) != heir_id:
			continue
		var args := {"name": String(c.get("given_name", "")), "label": String(_homes(lv).house_by_bid(bid).get("label", ""))}
		if String(st.get("designated_heir_id", "")) == heir_id:
			return {"ok": true, "text": ValleyHomes.word("will_same", args)}
		var r := vf.submit(slot, &"family_designate_heir", {"heir_id": heir_id})
		if bool(r.get("ok", false)):
			return {"ok": true, "text": ValleyHomes.word("will_named", args)}
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd name_heir:829")
	return {"ok": false, "text": ValleyHomes.word("claim_refused")}


# ------------------------------------------------------------------ the bed

## Why nobody sleeps there now ("" when the bed is free to use): asked by the button and by rest().
func rest_refusal(lv: Node, bid: int) -> String:
	var zzt := Time.get_ticks_usec()
	var h := _homes(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd rest_refusal:837")
	if h == null or not h.door_open_for(_slot(lv), bid):
		return ValleyHomes.word("locked")
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd rest_refusal:839")
	if not ValleyOrientation.may_sleep(lv):  # lane N time (QA audit 1 item 8): beds are for the night, one sleep a night
		return ValleyHomes.word("not_night")
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd rest_refusal:841")
	return ValleyRest.fight_refusal(lv, _slot(lv))       # lane N: one rule for every bed


## Sleeps in the slot's own bed until the next first light (at least an hour away; at most a day): free, heals, warm
## and dry, and the house becomes the hearth home. The living clock moves as the tavern bed moves it.
func rest(lv: Node, bid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var h := _homes(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd rest:848")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd rest:849")
	var no := rest_refusal(lv, bid)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd rest:850")
	if no != "":
		return {"ok": false, "text": no}
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd rest:852")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd rest:853")
	var t0 := int((s.get(&"chronicle") as Object).call(&"get_tick"))
	# Cloud Z: one way to sleep. A night in an owned house takes the same path as the Flagon's room and lane N's
	# homestead bed (ValleySurfaces.rest_at_home, then ValleyOrientation.after_rest runs the clock to first light, then
	# ValleyNeeds.after_sleep rests the needs). Before, the house moved the clock by its own code and the needs never
	# heard of the night (test_z_long_play / docs/cloud/STATUS_Z.md).
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd rest:858")
	var surf0: ValleySurfaces = s.get(&"surfaces") as ValleySurfaces
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd rest:859")
	var before := int(surf0.player_state(slot).get("rest_count", 0)) if surf0 != null and surf0.has_player(slot) else 0
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd rest:860")
	var rr: Dictionary = surf0.rest_at_home(slot, &"house", 8) if surf0 != null else {"ok": false}
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd rest:861")
	if not bool(rr.get("ok", false)):
		return {"ok": false, "text": ValleyHomes.word("locked")}
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd rest:863")
	var out := {"ok": true, "text": "", "from_tick": t0}
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd rest:864")
	var moved := ValleyOrientation.after_rest(lv, before, _woken.bind(lv, bid, before, out))
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd rest:865")
	out["passing"] = bool(moved.get("passing", false))
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd rest:866")
	return out


## The wake in one's own house. `out` is `rest`'s answer: its words stand in it when the night passed in that call, else
## they are said here.
func _woken(lv: Node, bid: int, before: int, out: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var h := _homes(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _woken:873")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _woken:874")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _woken:875")
	ValleyNeeds.of(lv).after_sleep(slot, before)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _woken:876")
	var t1 := int((s.get(&"chronicle") as Object).call(&"get_tick"))
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _woken:877")
	var surf: ValleySurfaces = s.get(&"surfaces") as ValleySurfaces
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _woken:878")
	if surf != null and surf.has_player(slot):
		surf.set_hp(slot, int(surf.player_state(slot).get("max_hp", 100)))
		if surf.get(&"needs") is Object:
			(surf.get(&"needs") as Object).call(&"warm_and_dry", slot)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _woken:882")
	h.set_hearth(slot, bid)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _woken:883")
	h.reckon(slot, h.today())
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _woken:884")
	for line: Variant in h.take_news(slot):
		_say(lv, String(line))
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _woken:886")
	var comfy := h.sets_of(slot, bid) > 0 or not h.pieces_of(slot, bid).is_empty()
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _woken:887")
	var hud: Variant = lv.get(&"hud")
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _woken:888")
	if hud != null and is_instance_valid(hud) and (hud as Object).has_method(&"refresh"):
		(hud as Object).call(&"refresh", s, lv.get(&"world"), lv.call(&"current_camera_label"), bool(lv.get(&"_in_dungeon")))
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _woken:890")
	out.merge({"text": ValleyHomes.word("rested_comfort" if comfy else "rested"), "to_tick": t1, "advanced_min": t1 - int(out["from_tick"])}, true)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _woken:891")
	if bool(out.get("passing", false)):
		_say(lv, String(out["text"]))


# ------------------------------------------------------------------ the placed furnishings

## Keeps one prop group per furnished house by its door (set 1: a bench and a planter; set 2: a lamp post and a
## barrel): the town's own voxel furniture (AiVoxelModels), no collision.
func sync_decor(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var h := _homes(lv)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd sync_decor:901")
	if h == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd sync_decor:903")
	var sig_parts: Array = []
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd sync_decor:904")
	for site: String in h.site_ids():
		var bid := int(h.house(site)["bid"])
		var owner := h.owner_of(bid)
		sig_parts.append("%s=%d" % [site, h.sets_of(owner, bid) if owner >= 0 else 0])
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd sync_decor:908")
	var sig := ",".join(sig_parts)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd sync_decor:909")
	var root := lv.get_node_or_null(DECOR_NODE) as Node3D
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd sync_decor:910")
	if root != null and sig == _decor_sig:
		return
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd sync_decor:912")
	_decor_sig = sig
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd sync_decor:913")
	if root == null:
		root = Node3D.new()
		root.name = DECOR_NODE
		lv.add_child(root)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd sync_decor:917")
	for c in root.get_children():
		root.remove_child(c)
		c.queue_free()
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd sync_decor:920")
	var world: Object = lv.get(&"world") as Object
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd sync_decor:921")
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
	var zzt := Time.get_ticks_usec()
	var root := lv.get_node_or_null(DECOR_NODE)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd decor_count:937")
	var g := root.get_node_or_null("Decor_" + site) if root != null else null
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd decor_count:938")
	return g.get_child_count() if g != null else 0


func _furnish(parent: Node3D, world: Object, at: Vector3, model: String, yaw: float) -> void:
	var zzt := Time.get_ticks_usec()
	var mi := AiVoxelModels.make(model, true)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _furnish:943")
	if not is_instance_valid(mi):
		return
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _furnish:945")
	mi.position = StandIns.low_ground(world, at)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _furnish:946")
	mi.rotation.y = yaw
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _furnish:947")
	parent.add_child(mi)


func _build_set(g: Node3D, world: Object, hs: Dictionary, sets: int) -> void:
	var zzt := Time.get_ticks_usec()
	var door: Vector3 = hs["door"]
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _build_set:952")
	var out: Vector3 = hs["out"]
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _build_set:953")
	var side: Vector3 = hs["side"]
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _build_set:954")
	var yaw := atan2(out.x, out.z)
	# Against the front wall, either side of the door, and clear of the way in.
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _build_set:956")
	_furnish(g, world, door + out * 0.30 + side * 1.75, "bench", yaw)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _build_set:957")
	_furnish(g, world, door + out * 0.28 - side * 1.25, "planter", yaw)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _build_set:958")
	_furnish(g, world, door + out * 0.28 - side * 2.55, "planter", yaw)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _build_set:959")
	if sets < 2:
		return
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _build_set:961")
	_furnish(g, world, door + out * 0.55 + side * 2.75, "patrol_lantern_pole", yaw)
	zzt = LoadTrace.zz(zzt, "valley_homes_life.gd _build_set:962")
	_furnish(g, world, door + out * 0.42 + side * 0.95, "barrel", yaw)

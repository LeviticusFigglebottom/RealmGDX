class_name ValleyHomesLife
extends RefCounted
## B2 property (cloud X): the walked-town side of ValleyHomes, a ValleyLife provider ("property").
##   - The door of each house in data/progression/valley_homes.json is on the interact key: "For sale" with its price
##     to anyone while it is the town's; "Your home" to its owner; "locked" to everyone else; a repossession notice to
##     an owner in arrears too long.
##   - The sale card (price, standing asked, upkeep, your purse) buys through ValleyHomes.buy (PropertyDeeds); a
##     refusal is said with its reason.
##   - The home card: sleep until first light (free, sets the hearth home, moves the living clock like the tavern's
##     bed), the chest (money and market goods in and out, PropertyDeeds' stash), furnish (a bought set placed as
##     props by the door, at most furnish.max_sets), let the spare room, pay the upkeep owed.
##   - on_valley_tick runs the weekly reckoning on the Chronicle's day and toasts its lines, and keeps the placed
##     furnishings in step with the state (rebuilt after a load or a world rebuild).
## Per player slot: everything reads lv.local_slot. No RNG.

const CARD_NODE := "ValleyHomesCard"
const DECOR_NODE := "ValleyHomesDecor"
const DOOR_REACH_M := 2.4
const NEAR_M := 8.0

var last_text := ""                     # the last thing said (toast), for tests and tools
var last_result: Dictionary = {}
var _lv: Node = null
var _card: InteractionCardPresenter = null
var _card_bid := 0
var _card_kind := ""                    # sale | home | chest | seized
var _decor_sig := ""
var _tick_acc := 0.0


func _homes(lv: Node) -> ValleyHomes:
	var s: Variant = lv.get(&"session") if lv != null else null
	if s == null:
		return null
	var h := ValleyHomes.of(s as Object)
	if h != null:
		h.ensure_houses(lv.get(&"world") as Object)
	return h


func _slot(lv: Node) -> int:
	return int(lv.get(&"local_slot"))


func _say(lv: Node, text: String) -> void:
	if text == "":
		return
	last_text = text
	var hud: Variant = lv.get(&"hud")
	if hud != null and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", text)


# ------------------------------------------------------------------ ValleyLife provider

func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var out: Array = []
	var h := _homes(lv)
	if h == null:
		return out
	for site: String in h.site_ids():
		var hs := h.house(site)
		var at: Vector3 = door_point(hs)
		if Vector2(pos.x - at.x, pos.z - at.z).length() > NEAR_M:
			continue
		out.append({"id": "home:" + site, "site": site, "bid": int(hs["bid"]), "pos": Vector3(at.x, pos.y, at.z),
			"reach": DOOR_REACH_M, "fixed": true})
	return out


## The spot just outside the house's door where the interact key reaches it.
static func door_point(hs: Dictionary) -> Vector3:
	return (hs["door"] as Vector3) + (hs["out"] as Vector3) * 0.6


func interact_prompt(lv: Node, t: Dictionary) -> String:
	var h := _homes(lv)
	if h == null:
		return ""
	var bid := int(t.get("bid", 0))
	var hs := h.house_by_bid(bid)
	var label := String(hs.get("label", ""))
	var owner := h.owner_of(bid)
	var slot := _slot(lv)
	if owner < 0:
		return ValleyHomes.word("prompt_sale", {"label": label, "price": int(h.deed(bid).get("deed_value", 0))})
	if owner != slot:
		return ValleyHomes.word("prompt_locked", {"label": label})
	if h.is_seized(slot, bid):
		return ValleyHomes.word("prompt_seized", {"label": label})
	return ValleyHomes.word("prompt_home", {"label": label})


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var h := _homes(lv)
	if h == null:
		return false
	_lv = lv
	var bid := int(t.get("bid", 0))
	if h.house_by_bid(bid).is_empty():
		return false
	var owner := h.owner_of(bid)
	var slot := _slot(lv)
	if owner < 0:
		open_sale(lv, bid)
	elif owner != slot:
		last_result = {"ok": false, "error": "locked"}
		_say(lv, ValleyHomes.word("locked"))
	elif h.is_seized(slot, bid):
		open_seized(lv, bid)
	else:
		open_home(lv, bid)
	return true


func on_valley_tick(lv: Node, dt: float) -> void:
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
	sync_decor(lv)


# ------------------------------------------------------------------ cards

func _ensure_card(lv: Node) -> void:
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
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
	_card_kind = ""


func _money(n: int) -> String:
	return "%d %s" % [n, String(ValleyHomes.cfg().get("money_word", "money"))]


func open_sale(lv: Node, bid: int) -> Dictionary:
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
		facts.append({"k": ValleyHomes.word("fact_standing"), "v": "%d (%d)" % [need, h.standing_of(slot)]})
	_card_kind = "sale"
	_card_bid = bid
	_ensure_card(lv)
	return _card.present({"title": ValleyHomes.word("sale_title", {"label": label}), "subtitle": String(lv.get(&"session").call(&"settlement_name")),
		"body": ValleyHomes.word("sale_body"), "facts": facts, "show_hints": true, "realm_material": "manuscript",
		"choices": [
			{"id": "home_buy", "text": ValleyHomes.word("buy"), "enabled": true,
				"hint": ValleyHomes.word("buy_hint", {"price": price, "upkeep": h.upkeep_of(bid)})},
			{"id": "home_leave", "text": ValleyHomes.word("leave"), "enabled": true, "hint": ""},
		]})


func open_home(lv: Node, bid: int) -> Dictionary:
	var h := _homes(lv)
	var slot := _slot(lv)
	var hs := h.home_state(slot, bid)
	var label := String(h.house_by_bid(bid).get("label", ""))
	var sets := int(hs["sets"])
	var max_sets := ValleyHomes.num("furnish.max_sets", 2)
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
	var fprice := ValleyHomes.num("furnish.price", 30)
	var choices: Array = [
		{"id": "home_rest", "text": ValleyHomes.word("rest"), "enabled": true, "hint": ValleyHomes.word("rest_hint")},
		{"id": "home_chest", "text": ValleyHomes.word("chest"), "enabled": true, "hint": ValleyHomes.word("chest_hint")},
		{"id": "home_furnish", "text": ValleyHomes.word("furnish", {"price": fprice}) if sets < max_sets else ValleyHomes.word("furnish_full"),
			"enabled": sets < max_sets, "hint": ValleyHomes.word("furnish_hint")},
	]
	if lodger == "":
		choices.append({"id": "home_let", "text": ValleyHomes.word("let", {"rent": h.rent_of(slot, bid)}), "enabled": true,
			"hint": ValleyHomes.word("let_hint") if sets >= ValleyHomes.num("lodger.min_sets", 1) else ValleyHomes.word("let_needs_furnish")})
	else:
		choices.append({"id": "home_evict", "text": ValleyHomes.word("evict", {"lodger": lodger}), "enabled": true, "hint": ""})
	if owed > 0:
		choices.append({"id": "home_pay", "text": ValleyHomes.word("pay_arrears", {"owed": owed}), "enabled": true, "hint": ""})
	choices.append({"id": "home_leave", "text": ValleyHomes.word("leave"), "enabled": true, "hint": ""})
	_card_kind = "home"
	_card_bid = bid
	_ensure_card(lv)
	var body := ValleyHomes.word("home_body_lodger", {"lodger": lodger}) if lodger != "" else ValleyHomes.word("home_body")
	return _card.present({"title": ValleyHomes.word("home_title", {"label": label}), "subtitle": String(lv.get(&"session").call(&"settlement_name")),
		"body": body, "facts": facts, "choices": choices, "show_hints": true, "realm_material": "manuscript"})


func open_seized(lv: Node, bid: int) -> Dictionary:
	var h := _homes(lv)
	var slot := _slot(lv)
	var label := String(h.house_by_bid(bid).get("label", ""))
	var owed := int(h.deed(bid).get("tax_arrears_cp", 0))
	_card_kind = "seized"
	_card_bid = bid
	_ensure_card(lv)
	return _card.present({"title": ValleyHomes.word("seized_title", {"label": label}), "subtitle": String(lv.get(&"session").call(&"settlement_name")),
		"body": ValleyHomes.word("seized_body", {"owed": owed}),
		"facts": [{"k": ValleyHomes.word("fact_arrears"), "v": _money(owed)}, {"k": ValleyHomes.word("fact_stash"), "v": _stash_line(h.stash_of(slot, bid))}],
		"choices": [
			{"id": "home_pay", "text": ValleyHomes.word("pay_arrears", {"owed": owed}), "enabled": true, "hint": ""},
			{"id": "home_chest", "text": ValleyHomes.word("chest"), "enabled": true, "hint": ValleyHomes.word("chest_hint")},
			{"id": "home_leave", "text": ValleyHomes.word("leave"), "enabled": true, "hint": ""},
		], "show_hints": true, "realm_material": "manuscript"})


func open_chest(lv: Node, bid: int) -> Dictionary:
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
	var surf: ValleySurfaces = lv.get(&"session").get(&"surfaces") as ValleySurfaces
	for g: StringName in ValleyPurse.GOODS:
		if choices.size() >= 10:
			break
		if surf != null and surf.goods_of(slot, g) > 0:
			choices.append({"id": "chest_put:" + String(g), "text": ValleyHomes.word("put_good", {"good": String(g).replace("_", " ")}), "enabled": true, "hint": ""})
		if int(stash.get(ValleyHomes.GOOD_PREFIX + String(g), 0)) > 0:
			choices.append({"id": "chest_take:" + String(g), "text": ValleyHomes.word("take_good", {"good": String(g).replace("_", " ")}), "enabled": true, "hint": ""})
	choices.append({"id": "chest_back", "text": ValleyHomes.word("back"), "enabled": true, "hint": ""})
	_card_kind = "chest"
	_card_bid = bid
	_ensure_card(lv)
	return _card.present({"title": ValleyHomes.word("chest_title", {"label": label}), "subtitle": String(lv.get(&"session").call(&"settlement_name")),
		"body": ValleyHomes.word("chest_body"), "facts": [{"k": ValleyHomes.word("fact_stash"), "v": _stash_line(stash)},
			{"k": ValleyHomes.word("fact_purse"), "v": _money(maxi(0, h.purse_of(slot)))}],
		"choices": choices, "show_hints": true, "realm_material": "manuscript"})


func _stash_line(stash: Dictionary) -> String:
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
		"home_buy":
			r = h.buy(slot, bid)
			close_card()
		"home_rest":
			close_card()
			r = rest(lv, bid)
		"home_chest":
			open_chest(lv, bid)
			return
		"chest_back":
			if h.door_open_for(slot, bid):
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
		_:
			if id.begins_with("chest_put:") or id.begins_with("chest_take:"):
				var put := id.begins_with("chest_put:")
				var good := id.trim_prefix("chest_put:") if put else id.trim_prefix("chest_take:")
				r = h.stash_move(slot, bid, ValleyHomes.GOOD_PREFIX + good, 1, put)
				open_chest(lv, bid)
			else:
				return
	last_result = r
	_say(lv, String(r.get("text", "")))


# ------------------------------------------------------------------ the bed

## Sleeps in the slot's own bed until the next first light (at least an hour away; at most a day): free, heals, warm
## and dry, and the house becomes the hearth home. The living clock moves as the tavern bed moves it.
func rest(lv: Node, bid: int) -> Dictionary:
	var h := _homes(lv)
	var slot := _slot(lv)
	if h == null or not h.door_open_for(slot, bid):
		return {"ok": false, "text": ValleyHomes.word("locked")}
	var s: Object = lv.get(&"session")
	var ch: Object = s.get(&"chronicle")
	var t0 := int(ch.call(&"get_tick"))
	var minute := posmod(t0, 1440)
	var rig: Variant = lv.get(&"atmosphere_rig")
	if rig is AtmosphereRig and is_instance_valid(rig):
		minute = clampi(int(floor((rig as AtmosphereRig).get_hour() * 60.0 + 0.0001)), 0, 1439)
	var to_wake := posmod(ValleyOrientation.WAKE_HOUR * 60 - minute, 1440)
	if to_wake < 60:
		to_wake += 1440
	var target := t0 - posmod(t0, 1440) + minute + to_wake
	var clock: Variant = lv.get(&"living_clock")
	if clock is LivingClock and is_instance_valid(clock):
		(clock as LivingClock).advance_minutes(target - t0)
		(clock as LivingClock).flush_jobs()
	else:
		ch.call(&"run_to_tick", target)
		s.call(&"sync_all")
	var t1 := int(ch.call(&"get_tick"))
	if rig is AtmosphereRig and is_instance_valid(rig):
		var ar := rig as AtmosphereRig
		ar.set_hour(float(posmod(target, 1440)) / 60.0, ar.is_clock_held())
		ar.acknowledge_tick(t1)
	if clock is LivingClock and is_instance_valid(clock):
		(clock as LivingClock).set(&"_pending_minutes", float(clampi(target - t1, 0, maxi((clock as LivingClock).step_minutes - 1, 0))))
	var surf: ValleySurfaces = s.get(&"surfaces") as ValleySurfaces
	if surf != null and surf.has_player(slot):
		surf.set_hp(slot, int(surf.player_state(slot).get("max_hp", 100)))
		if surf.get(&"needs") is Object:
			(surf.get(&"needs") as Object).call(&"warm_and_dry", slot)
	h.set_hearth(slot, bid)
	h.reckon(slot, h.today())
	for line: Variant in h.take_news(slot):
		_say(lv, String(line))
	var comfy := h.sets_of(slot, bid) > 0
	var hud: Variant = lv.get(&"hud")
	if hud != null and is_instance_valid(hud) and (hud as Object).has_method(&"refresh"):
		(hud as Object).call(&"refresh", s, lv.get(&"world"), lv.call(&"current_camera_label"), bool(lv.get(&"_in_dungeon")))
	return {"ok": true, "text": ValleyHomes.word("rested_comfort" if comfy else "rested"), "from_tick": t0, "to_tick": t1, "advanced_min": t1 - t0}


# ------------------------------------------------------------------ the placed furnishings

## Keeps one prop group per furnished house by its door (set 1: a bench and a planter; set 2: a lamp post and a
## barrel). Plain meshes, no collision. [NEEDS PC GPU REVIEW] their look.
func sync_decor(lv: Node) -> void:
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
	var root := lv.get_node_or_null(DECOR_NODE)
	var g := root.get_node_or_null("Decor_" + site) if root != null else null
	return g.get_child_count() if g != null else 0


static func _mat(c: Color, glow := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	if glow:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 1.5
	return m


func _piece(parent: Node3D, world: Object, at: Vector3, mesh: Mesh, c: Color, yaw: float, lift: float, glow := false) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(c, glow)
	var gy := at.y
	if world != null and world.has_method(&"ground_y_at"):
		gy = float(world.call(&"ground_y_at", at.x, at.z))
	mi.position = Vector3(at.x, gy + lift, at.z)
	mi.rotation.y = yaw
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)


func _build_set(g: Node3D, world: Object, hs: Dictionary, sets: int) -> void:
	var door: Vector3 = hs["door"]
	var out: Vector3 = hs["out"]
	var side: Vector3 = hs["side"]
	var yaw := atan2(out.x, out.z)
	var wood := Color(0.45, 0.30, 0.17)
	var bench := BoxMesh.new()
	bench.size = Vector3(1.4, 0.45, 0.42)
	_piece(g, world, door + out * 0.45 + side * 1.7, bench, wood, yaw, 0.225)
	var planter := BoxMesh.new()
	planter.size = Vector3(0.9, 0.32, 0.34)
	_piece(g, world, door + out * 0.4 - side * 1.6, planter, Color(0.38, 0.24, 0.14), yaw, 0.16)
	var leaves := BoxMesh.new()
	leaves.size = Vector3(0.82, 0.26, 0.28)
	_piece(g, world, door + out * 0.4 - side * 1.6, leaves, Color(0.30, 0.52, 0.22), yaw, 0.45)
	if sets < 2:
		return
	var post := CylinderMesh.new()
	post.top_radius = 0.06
	post.bottom_radius = 0.08
	post.height = 2.1
	_piece(g, world, door + out * 1.3 + side * 2.6, post, Color(0.22, 0.20, 0.18), 0.0, 1.05)
	var lamp := BoxMesh.new()
	lamp.size = Vector3(0.22, 0.28, 0.22)
	_piece(g, world, door + out * 1.3 + side * 2.6, lamp, Color(1.0, 0.78, 0.42), 0.0, 2.2, true)
	var barrel := CylinderMesh.new()
	barrel.top_radius = 0.3
	barrel.bottom_radius = 0.3
	barrel.height = 0.8
	_piece(g, world, door + out * 0.5 - side * 2.6, barrel, wood, 0.0, 0.4)

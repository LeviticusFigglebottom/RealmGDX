extends SceneTree
## Who asks what the interact key would use (some 12 ms of looking round), and who stands posed where nobody sees him.
##   AS1 RIDE    on the move the band's view never asks, with a band and without
##   AS2 ALONE   standing with nobody at his side it never asks
##   AS3 STANDS  standing with a follower it asks, and the one met is the key's pick, as before
##   AS4 CARD    a card opened on the move: the one met is what the key just used; a target far behind him is not
##   AS5 CAPTAIN the sellswords' captain near a player moves each frame; far off in longer steps, and lives the same seconds
##   AS6 CARTS   the nearest cart, and which cart carries which caravan, are those of listing every party at every look
##   AS7 ROWS    a planned place is found by its name as by walking the list, also after the list has changed
## Planted: "always" (it asks at every look, as it was before): AS1 and AS2 red. "still" (the captain far off is left out): AS5 red.
## "bound" (a cart without a caravan is passed over like the others): AS6 red.
##   godot --headless --path game --script res://scenes/valley/n/tests/test_band_view_asks.gd [-- planted=always|still|bound]

var passed := 0
var failed := 0
var planted := ""


class Band extends WarBand:
	var with_him := 0

	func living(_slot: int) -> Array:
		var out: Array = []
		for i in with_him:
			out.append({"id": str(i), "alive": true})
		return out


class Bodies extends ValleyWarBand:
	var b := Band.new(1)

	func _ready() -> void:
		pass

	func band() -> WarBand:
		return b


class View extends ValleyBandView:
	var always := false

	func _process(_dt: float) -> void:
		pass

	func _followed() -> bool:
		return always or super()


class Director extends AiDirector:
	var who: Array = []

	func _players() -> Array:
		return who


class Man extends EncounterActor:
	var steps := 0
	var lived := 0.0

	func _ready() -> void:
		pass

	func encounter_tick(dt: float) -> Vector3:
		steps += 1
		lived += dt
		return Vector3.ZERO


class Swords extends ValleySellswords:
	var b := WarBand.new(1)

	func band() -> WarBand:
		return b

	func _process(_dt: float) -> void:
		pass

	func _sync_camp() -> void:
		pass

	func _sync_prompt() -> void:
		pass


class Carts extends ValleyCaravanParties:
	var bound := false

	func _chronicle_caravans() -> Array:
		return [{"id": 41, "destination": 3, "origin": 1}, {"id": 57, "destination": 5, "origin": 1}, {"id": 63, "destination": 3, "origin": 2}]

	func _nobody_near(roster: Array, on_road: Dictionary, pos: Vector3, radius_m: float) -> bool:
		if bound:
			for g: Dictionary in roster:
				if (g["pos"] as Vector3).distance_to(pos) <= radius_m:
					return false
			return true
		return super(roster, on_road, pos, radius_m)


class Host extends Node:
	var player_actor: Node3D = null
	var ai_director: AiDirector = null
	var local_slot := 0
	var asked := 0
	var modal := false
	var _in_dungeon := false
	var pick := {"id": "talk:hilda", "pos": Vector3(1.0, 0.0, 1.0)}
	var last_interact_target := {}

	func _is_any_modal_open() -> bool:
		return modal

	func key_use() -> Dictionary:
		asked += 1
		last_interact_target = pick
		return {"words": "Talk", "pick": pick}


func _ok(row: String, what: String, good: bool, said := "") -> void:
	passed += int(good)
	failed += int(not good)
	print("  [%s] %s :: %s%s" % ["PASS" if good else "FAIL", row, what, "" if said == "" else " -- " + said])


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("planted="):
			planted = a.get_slice("=", 1)
	_run.call_deferred()


func _host() -> Host:
	var h := Host.new()
	h.player_actor = Node3D.new()
	h.add_child(h.player_actor)
	root.add_child(h)
	return h


func _view(h: Host, followers: int) -> View:
	var wb := Bodies.new()
	wb.name = ValleyWarBand.NODE_NAME
	wb.b.with_him = followers
	h.add_child(wb)
	var v := View.new()
	v.name = ValleyBandView.NODE_NAME
	v.host = h
	v.always = planted == "always"
	h.add_child(v)
	return v


## `n` looks of a tenth of a second, `metres` further on at each.
func _go(h: Host, v: View, n: int, metres: float) -> void:
	for i in n:
		h.player_actor.global_position.x += metres
		h.pick["pos"] = h.player_actor.global_position + Vector3(1.0, 0.0, 1.0)
		if v.always:
			v.still_t = 1.0
			h.player_actor.global_position.x -= metres
		v.tick_focus(0.1)


func _run() -> void:
	for n: int in [0, 2]:
		var h := _host()
		var v := _view(h, n)
		_go(h, v, 40, 0.6)
		_ok("AS1", "forty looks on the move with %d at his side: the key is not asked" % n, h.asked == 0 and not v.focus_active, "%d times" % h.asked)
		h.queue_free()
	var alone := _host()
	var va := _view(alone, 0)
	_go(alone, va, 40, 0.0)
	_ok("AS2", "forty looks standing alone: the key is not asked", alone.asked == 0, "%d times" % alone.asked)
	alone.queue_free()

	var h3 := _host()
	var v3 := _view(h3, 1)
	_go(h3, v3, 2, 0.0)
	var early := v3.focus_active
	_go(h3, v3, 10, 0.0)
	_ok("AS3", "standing with a follower the one met is the key's pick", not early and v3.focus_active and v3.focus_id == "talk:hilda" and v3.focus.is_equal_approx(h3.pick["pos"]),
		"asked %d times, %s" % [h3.asked, v3.focus_id])
	h3.modal = true
	_go(h3, v3, 5, 0.0)
	_ok("AS3", "and stays so while the card is open", v3.focus_active and v3.focus_id == "talk:hilda")
	h3.queue_free()

	var h4 := _host()
	var v4 := _view(h4, 1)
	_go(h4, v4, 10, 0.6)
	h4.key_use()
	h4.modal = true
	v4.tick_focus(0.1)
	_ok("AS4", "a card opened on the move is about what the key just used", v4.focus_active and v4.focus_id == "talk:hilda", v4.focus_id)
	h4.modal = false
	_go(h4, v4, 40, 0.6)
	h4.last_interact_target = {"id": "talk:old", "pos": Vector3.ZERO}
	h4.modal = true
	v4.tick_focus(0.1)
	_ok("AS4", "a target far behind him is not the one met", not v4.focus_active, v4.focus_id)
	h4.queue_free()

	var h5 := _host()
	h5.ai_director = Director.new()
	(h5.ai_director as Director).who = [h5.player_actor]
	var sw := Swords.new()
	sw.host = h5
	var man := Man.new()
	h5.add_child(man)
	h5.add_child(sw)
	sw.captain = man
	for i in 60:
		sw.tick(1.0 / 60.0)
	var near := man.steps
	var near_s := man.lived
	man.steps = 0
	man.lived = 0.0
	h5.player_actor.global_position = Vector3(900.0, 0.0, 0.0)
	for i in 60:
		if planted != "still":
			sw.tick(1.0 / 60.0)
	_ok("AS5", "the captain near a player moves in every frame", near == 60 and absf(near_s - 1.0) < 0.01, "%d steps, %.2f s" % [near, near_s])
	_ok("AS5", "nine hundred metres off he lives the same second in a few steps", man.steps >= 3 and man.steps <= 5 and man.lived > 0.7, "%d steps, %.2f s" % [man.steps, man.lived])
	h5.player_actor.global_position = Vector3(20.0, 0.0, 0.0)
	sw.tick(1.0 / 60.0)
	_ok("AS5", "and nothing is lost when a player comes", absf(man.lived - 61.0 / 60.0) < 0.01, "%.3f s" % man.lived)
	if h5.ai_director is Object and not (h5.ai_director as Object is RefCounted):
		(h5.ai_director as Object).free()
	h5.queue_free()
	_carts()
	_rows()
	await process_frame
	print("BAND VIEW ASKS: %d passed, %d failed" % [passed, failed])
	print("BAND VIEW ASKS: " + ("PASS" if failed == 0 and passed > 0 else "FAIL"))
	quit(1 if failed > 0 else 0)


func _carts() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var parted := 0
	var met := 0
	for w in 60:
		var roster: Array = []
		var a := Carts.new(null, func() -> Array: return roster)
		var b := Carts.new(null, func() -> Array: return roster)
		b.every_party = true
		a.bound = planted == "bound"
		for f in 40:
			if f % 10 == 0:                               # carts come and go
				roster.clear()
				for i in rng.randi_range(0, 6):
					roster.append({"id": rng.randi_range(1, 9) * 10 + i, "type": ValleyCaravanParties.CART_TYPES[0] if i % 3 != 2 else "pilgrims",
						"pos": Vector3(rng.randf_range(-40, 40), 0, rng.randf_range(-40, 40)), "moving": rng.randf() < 0.7, "wreck": rng.randf() < 0.1, "names": []})
			var at := Vector3(rng.randf_range(-40, 40), 0, rng.randf_range(-40, 40))
			var na := a.nearest(at, 8.0)
			var nb := b.nearest(at, 8.0)
			met += int(not nb.is_empty())
			if na != nb:
				parted += 1
		if a.parties() != b.parties():
			parted += 1
	_ok("AS6", "2400 looks: the same cart, and each cart keeps the caravan it would have", parted == 0 and met > 100, "%d part, a cart in reach %d times" % [parted, met])


func _rows() -> void:
	var pl := ValleyPlaces.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var parted := 0
	for f in 4000:
		if f % 20 == 0:
			var id := "p%d" % rng.randi_range(0, 60)
			var had := pl.plan_list.filter(func(r: Dictionary) -> bool: return r["id"] == id)
			if had.is_empty():
				pl.plan_list.insert(rng.randi_range(0, pl.plan_list.size()), {"id": id, "poi": "x"})
			else:
				pl.plan_list.erase(had[0])
		var ask := "p%d" % rng.randi_range(0, 62)
		var by_walk := {}
		for r: Dictionary in pl.plan_list:
			if r["id"] == ask:
				by_walk = r
				break
		if not is_same(pl.plan_row(ask), by_walk) and not (by_walk.is_empty() and pl.plan_row(ask).is_empty()):
			parted += 1
	_ok("AS7", "4000 names asked of a list that changes: the same rows as by walking it", parted == 0 and pl.plan_list.size() > 5, "%d part" % parted)
	if not (pl as Object) is RefCounted:
		(pl as Object).free()

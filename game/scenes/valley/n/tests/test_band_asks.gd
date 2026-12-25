extends SceneTree
## The band's places are laid aside for whomever he meets; for that the view asks what the key would use, a search through all that is near
## (4 ms a time in a full country). Without a band nobody has to stand aside, so it is not asked.
##   BA1  without a band: four seconds walking and standing, and it asked nothing
##   BA2  without a band a card opens: it is asked once, and the view knows whom the card was opened on (who joins him over that card stands aside)
##   BA3  with a band, on the same way with the same people and cards: at every step the same one met as before the change
## That the real band is seen (has_band) is test_n_band_e2e's MEET. -- --planted: asks always, as it was (BA1 is red).
##   godot --headless --path game --script res://scenes/valley/n/tests/test_band_asks.gd

var failed := 0


class Host extends Node:
	var player_actor: Node3D = null
	var local_slot := 0
	var modal := false

	## Somebody stands at every fourth metre of the way.
	func key_use() -> Dictionary:
		var x := player_actor.position.x
		var k := roundi(x / 4.0)
		return {"pick": {"id": "talk:%d" % k, "pos": Vector3(float(k) * 4.0, 0.0, 1.0)}} if absf(x - float(k) * 4.0) < 1.2 else {}

	func _is_any_modal_open() -> bool:
		return modal


class View extends ValleyBandView:
	var men := false

	func has_band() -> bool:
		return asks_always or men


func _initialize() -> void:
	_run.call_deferred()


func _ok(c: bool, what: String) -> void:
	failed += 0 if c else 1
	print("%s %s" % ["ok  " if c else "FAIL", what])


## Walks, stands, opens a card and shuts it, eight times over; what the view knew at every tenth of a second.
func _way(v: View, h: Host, cards: bool) -> PackedStringArray:
	var out := PackedStringArray()
	h.player_actor.position = Vector3.ZERO
	for i in 160:
		var t := i % 20
		if t < 10:
			h.player_actor.position.x += 0.4
		h.modal = cards and t >= 15
		v.tick_focus(0.1)
		out.append("%s %s %s" % [v.focus, v.focus_id, v.focus_active])
	h.modal = false
	return out


func _view(h: Host, men: bool, always: bool) -> View:
	var v := View.new()
	v.host = h
	v.men = men
	v.asks_always = always
	return v


func _run() -> void:
	var planted := OS.get_cmdline_user_args().has("--planted")
	var h := Host.new()
	h.player_actor = Node3D.new()
	h.add_child(h.player_actor)
	root.add_child(h)
	var alone := _view(h, false, planted)
	_way(alone, h, false)
	_ok(alone.asked == 0, "BA1 nobody with him, no card: asked %d times" % alone.asked)
	var was := _view(h, false, true)
	var a := _way(alone, h, true)
	var b := _way(was, h, true)
	var other := 0
	var open := 0
	for i in a.size():
		if i % 20 >= 15:
			open += 1
			other += int(a[i] != b[i])
	_ok(other == 0 and open == 40 and a[16].contains("talk:"), "BA2 whom the open card is about: the same in %d of %d looks (%s)" % [open - other, open, a[16]])
	var with := _view(h, true, false)
	_ok(_way(with, h, true) == _way(_view(h, true, true), h, true) and with.asked > 0, "BA3 with a band the one met is the same all the way (asked %d times)" % with.asked)
	print("BAND ASKS: %s" % ("PASS" if failed == 0 else "FAIL"))
	quit(0 if failed == 0 else 1)

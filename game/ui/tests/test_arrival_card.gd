extends SceneTree
## B1 safety (docs/slice/b1/SAFETY.md): the loading card over a long arrival hold (ui/arrival_card.gd), headless.
##   C1 the clock: a hold shows the card from 0.4 s on, not before; a release ends it; the longest hold counts.
##   C2 the card on a world's signals: up once a local player's hold has lasted 0.4 s, down on `arrival_released`;
##      a remote player's hold never raises it; two local players: up while either waits; a hold the world ends
##      without a release (the body set down by another arrival) lowers it too; a new world is followed.
## godot --headless --path game --script res://ui/tests/test_arrival_card.gd

const ArrivalCardT := preload("res://ui/arrival_card.gd")

var fails := 0
var passes := 0


class FakeWorld extends Node:
	signal arrival_held(body: Node3D, at: Vector3)
	signal arrival_released(body: Node3D, at: Vector3, corrected: bool)
	signal arrival_moved(body: Node3D, wanted: Vector3, to: Vector3, why: StringName)
	var words := ""

	func arrival_words(_b: Node3D) -> String:
		return words
	var held := {}

	func hold(b: Node3D) -> void:
		held[b.get_instance_id()] = true
		arrival_held.emit(b, Vector3(600, 20, 100))

	func release(b: Node3D) -> void:
		held.erase(b.get_instance_id())
		arrival_released.emit(b, Vector3(600, 20, 100), false)

	func is_held(b: Node3D) -> bool:
		return held.has(b.get_instance_id())


class FakeHost extends Node:
	var world: Node = null
	var player_actor: Node3D = null
	var second: Node3D = null
	var said: Array[String] = []

	func say_over_page(text: String, _seconds := 3.5) -> void:
		said.append(text)

	func is_local(b: Node) -> bool:
		return b == player_actor or b == second


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if c:
		passes += 1
	else:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# C1: the clock alone.
	var ck: RefCounted = ArrivalCardT.Clock.new()
	ck.held(1, 10.0)
	_ok(not ck.showing(10.0) and not ck.showing(10.39), "C1 a hold under 0.4 s shows nothing")
	_ok(ck.showing(10.4) and ck.showing(25.0), "C1 from 0.4 s on the card is up")
	ck.held(1, 10.3)
	_ok(absf(ck.longest(10.5) - 0.5) < 1e-6, "C1 a second arrival while held goes on with the same wait")
	ck.held(2, 10.45)
	ck.released(1)
	_ok(not ck.showing(10.6) and ck.showing(10.86), "C1 with two holds the one still running counts from its own start")
	ck.released(2)
	_ok(not ck.showing(99.0) and ck.longest(99.0) == 0.0, "C1 released, nothing shows")

	# C2: the card on a world.
	var host := FakeHost.new()
	host.name = "Host"
	root.add_child(host)
	var w := FakeWorld.new()
	host.add_child(w)
	host.world = w
	var me := Node3D.new()
	var mate := Node3D.new()
	var remote := Node3D.new()
	for b: Node3D in [me, mate, remote]:
		host.add_child(b)
	host.player_actor = me
	host.second = mate
	var card: Node = ArrivalCardT.of(host)
	card.set(&"is_local", host.is_local)     # two players on one screen
	await process_frame
	_ok(ArrivalCardT.of(host) == card and card.get(&"veil") != null, "C2 one card per host, with its loading card")
	card.call(&"watch", w)
	var t0 := 100.0
	w.hold(remote)
	(card.get(&"clock") as RefCounted).set(&"since", {})       # times below are the test's own clock
	card.call(&"update", t0 + 5.0)
	_ok(not card.call(&"is_showing"), "C2 a remote player's hold never raises the card")
	w.release(remote)
	w.hold(me)
	var ckc: RefCounted = card.get(&"clock")
	ckc.set(&"since", {me.get_instance_id(): t0})
	card.call(&"update", t0 + 0.2)
	_ok(not card.call(&"is_showing"), "C2 0.2 s into a hold: no card")
	card.call(&"update", t0 + 0.41)
	_ok(card.call(&"is_showing"), "C2 0.41 s into a hold: the card is up")
	w.release(me)
	_ok(not card.call(&"is_showing"), "C2 arrival_released lowers it at once")
	# Two local players.
	w.hold(me)
	w.hold(mate)
	ckc.set(&"since", {me.get_instance_id(): t0, mate.get_instance_id(): t0 + 0.3})
	card.call(&"update", t0 + 0.5)
	_ok(card.call(&"is_showing"), "C2 two local players: up while the first has waited 0.5 s")
	w.release(me)
	card.call(&"update", t0 + 0.6)
	_ok(not card.call(&"is_showing"), "C2 the first set down, the second has waited 0.3 s: down")
	card.call(&"update", t0 + 0.75)
	_ok(card.call(&"is_showing"), "C2 the second's wait passes 0.4 s: up again")
	# A hold the world ends without a signal (another arrival set the body down at once).
	w.held.erase(mate.get_instance_id())
	card.call(&"update", t0 + 0.8)
	_ok(not card.call(&"is_showing") and ckc.get(&"since").is_empty(), "C2 a hold the world ended without a release lowers it too")
	# A new world is followed (a rebuild or a load).
	var w2 := FakeWorld.new()
	host.add_child(w2)
	host.world = w2
	await process_frame
	w.hold(me)
	_ok(ckc.get(&"since").is_empty(), "C2 the old world's holds are not heard once the host has a new world")
	w2.hold(me)
	_ok(ckc.get(&"since").has(me.get_instance_id()), "C2 the new world's are")
	w2.release(me)
	# C3: slow ground is told on the card; who is set down elsewhere hears where he stands and why, once the card is down, and only he.
	w2.words = "The land there is still being laid, hill by hill."
	w2.hold(me)
	ckc.set(&"since", {me.get_instance_id(): t0})
	card.call(&"update", t0 + 1.0)
	card.call(&"update", t0 + 1.1)
	_ok(String(((card.get(&"veil") as Node).get(&"_doing") as Label).text) == w2.words, "C3 the card says that the land is still being laid")
	w2.arrival_moved.emit(remote, Vector3.ZERO, Vector3(50, 0, 0), &"stuck")
	_ok(String(card.get(&"last_told")) == "", "C3 nobody is told of a remote player's move")
	w2.arrival_moved.emit(me, Vector3(600, 0, 100), Vector3(640, 0, 70), &"failed")
	var before := host.said.size()
	w2.release(me)
	card.call(&"update", t0 + 1.2)
	_ok(before == 0 and host.said.size() == 1 and host.said[0] == "The ground where you were bound would not hold. You were set down on firm land, some 50 paces north-east of it.",
		"C3 he is told where he stands and why, after the card (%s)" % [host.said])
	host.queue_free()
	await process_frame
	print("ARRIVAL CARD: %s (%d passed, %d failed)" % ["PASS" if fails == 0 else "FAILED", passes, fails])
	quit(0 if fails == 0 else 1)

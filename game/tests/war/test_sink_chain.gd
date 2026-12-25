extends SceneTree
## Cloud U: the decree desk and the realm battle each put themselves on the command bus. In any order, as often as they
## like, each stands in the chain once and every command reaches the router below (found by play: a decree after a
## battle made the two call each other until the stack ran out, and every later command of the journey was lost).
##   godot --headless --path game --script res://tests/war/test_sink_chain.gd
## Planted fault: sink_has always false (the old rule, by hand) -> CHAIN fails with a stack overflow.

class Host extends RefCounted:
	var bus := CommandBus.new()

var _got := 0


func _init() -> void:
	var gs := Host.new()
	gs.bus.sim_sink = func(_c: GameCommand) -> void: _got += 1
	var desk := DirectiveDesk.new(null)
	var battle := RealmBattle.new(null)
	var ok := true
	for who: String in ["desk", "battle", "desk", "battle", "battle", "desk"]:
		(desk if who == "desk" else battle).call(&"_ensure_sink", gs)
		_got = 0
		gs.bus.sim_sink.call(GameCommand.make(1, &"wait", {}, 0, 1))
		ok = ok and _got == 1
	print("%s [CHAIN] a command reaches the router once after desk, battle, desk, battle, battle, desk" % ("PASS" if ok else "FAIL"))
	quit(0 if ok else 1)

extends SceneTree
## Headless checks for the command bus. Exit code = number of failures.

var fails := 0
var checks := 0


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print("FAIL ", what)
	else:
		print("ok   ", what)


func _init() -> void:
	var slots := PlayerSlots.new()
	var bus := CommandBus.new(slots)
	var s0 := slots.join(1001)
	var s1 := slots.join(1002)
	ok(s0 == 0 and s1 == 1 and slots.count() == 2, "two slots join as 0 and 1")
	var got: Array = []
	bus.register_actor(1001, func(c: GameCommand) -> void: got.append(c))
	bus.register_actor(1002, func(c: GameCommand) -> void: got.append(c))
	var sims: Array = []
	bus.sim_sink = func(c: GameCommand) -> void: sims.append(c)
	bus.arrival = 7
	var a := CommandSource.new(bus, 1001, s0)
	var b := CommandSource.new(bus, 1002, s1)
	ok(a.send(&"jump") == "", "slot 0 jump accepted")
	ok(b.send(&"attack_press", {"dir": &"right"}) == "", "slot 1 attack accepted")
	ok(a.send(&"move", {"dir": Vector3(1, 0, 0)}) == "", "slot 0 move accepted")
	ok(a.send(&"move", {"dir": 3}) != "", "wrong arg type rejected")
	ok(a.send(&"bogus") != "", "unknown op rejected")
	ok(a.send(&"craft", {"recipe": &"bread"}) == "", "sim op accepted")
	var forged := GameCommand.make(1002, &"jump", {}, s0, a.seq() + 1)
	ok(bus.submit(forged) != "", "slot 0 cannot drive slot 1's actor")
	var dup := GameCommand.make(1001, &"jump", {}, s0, a.seq())
	ok(bus.submit(dup) != "", "duplicate client_seq rejected")
	var gap := GameCommand.make(1001, &"jump", {}, s0, a.seq() + 2)
	ok(bus.submit(gap) != "", "client_seq gap rejected")
	var npc := GameCommand.make(1001, &"jump")
	ok(bus.submit(npc) != "", "NPC issuer cannot drive a player's actor")
	ok(bus.submit(GameCommand.make(2000, &"shove")) == "", "NPC issuer drives its own actor")
	var nd := Node.new()
	ok(a.send(&"move", {"dir": Vector3.ZERO, "who": nd}) != "", "non-plain args rejected")
	nd.free()
	bus.flush()
	ok(got.size() == 3 and sims.size() == 1, "dispatch: 3 bubble (NPC 2000 has no executor) + 1 sim (got %d/%d)" % [got.size(), sims.size()])
	ok((got[0] as GameCommand).slot == 0 and (got[2] as GameCommand).slot == 1, "sorted by (arrival, slot, seq)")
	ok((got[0] as GameCommand).arrival == 7, "arrival stamped")
	var rt := GameCommand.decode((got[2] as GameCommand).encode())
	ok(rt.op == &"attack_press" and rt.args["dir"] == &"right" and rt.slot == 1 and rt.client_seq == 1, "encode/decode round trip")
	ok(bus.journal.size() == 5, "journal holds every dispatched command")
	# playtest 3, A9: a page (the pack, the bench, the market) sends for the same slot; the player's own source is heard after it
	ok(bus.submit(GameCommand.make(1001, &"equip", {"family": &"blade"}, s0, int(slots.row(s0).get("last_client_seq", 0)) + 1)) == "", "a page puts something on")
	ok(a.send(&"move", {"dir": Vector3(0, 0, 1)}) == "", "and he still walks")
	ok(a.send(&"jump") == "" and a.seq() == int(slots.row(s0)["last_client_seq"]), "one counter for one slot")
	bus.flush()
	slots.leave(s1)
	ok(b.send(&"jump") != "" and slots.count() == 1, "left slot rejected")
	ok(CommandOps.register(&"test_op", CommandOps.Route.BUBBLE, ["x"]) and CommandOps.has(&"test_op"), "runtime op register")
	# determinism: the same scripted inputs give the same journal hash
	var h := []
	for run in 2:
		var sl := PlayerSlots.new()
		var bb := CommandBus.new(sl)
		var p := CommandSource.new(bb, 5, sl.join(5))
		var q := CommandSource.new(bb, 6, sl.join(6))
		for t in 30:
			q.send(&"look", {"yaw": t * 0.1, "pitch": 0.0})
			p.send(&"move", {"dir": Vector3(0, 0, -1)})
			bb.step(t)
		h.append(bb.journal_hash())
	ok(h[0] == h[1], "journal hash deterministic")
	print("SUMMARY %d/%d" % [checks - fails, checks])
	quit(fails)

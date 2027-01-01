extends SceneTree
## MULTIPLAYER_READY gate (M2): two PlayerSlots in one Bubble, each driven by scripted GameCommands through
## the CommandBus (no keyboard, no controller singleton), plus an NPC on the same bus. Checks slot
## ownership, seq rules, per-player prefs, isolation, combat between the two with slot-attributed deeds,
## the delta encoder, leave/rejoin, and that two runs give bit-identical state and journal hashes.
## Run: godot --headless --fixed-fps 60 --path game --script res://actors/player/tests/test_two_players.gd
## Exit code = number of failed checks.

const A_ID := 0x0001_0000_0000_0065    # 64-bit EntityIds (Person ids)
const B_ID := 0x0001_0000_0000_00CA
const N_ID := 0x0002_0000_0000_012F
const FRAMES := 240

var results: Array = []


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, msg: String) -> void:
	results.append({ok = ok, msg = msg})
	print(("    ok " if ok else "    x ") + msg)


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var r1: Dictionary = await _match(true)
	var r2: Dictionary = await _match(false)
	check(r1.hashes == r2.hashes and r1.hashes.size() == FRAMES, "two runs: identical per-frame state hashes (%d frames)" % r1.hashes.size())
	check(r1.journal == r2.journal and r1.journal != 0, "two runs: identical command journal hash (%d)" % r1.journal)
	check(r1.deeds == r2.deeds, "two runs: identical deed streams (%d deeds)" % (r1.deeds as Array).size())
	var fails := 0
	for r: Dictionary in results:
		if not r.ok:
			fails += 1
	print("TWO PLAYERS: %d checks, %d failed" % [results.size(), fails])
	quit(fails)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


## One scripted match. `verbose` = run the checks (the second run only feeds the determinism comparison).
func _match(verbose: bool) -> Dictionary:
	var arena := RigArena.new()
	root.add_child(arena)
	var host := ActorHost.new()
	host.paused = true                     # stepped explicitly below
	arena.add_child(host)
	var a := RigWorld.spawn_actor(arena, arena.ground(60, 100, 0.5), PI, arena.mat, arena.glow, RigParts.villager(RigWorld.look(0)), &"blade", A_ID)
	var b := RigWorld.spawn_actor(arena, arena.ground(60, 72, 0.5), 0.0, arena.mat, arena.glow, RigParts.villager(RigWorld.look(1)), &"blade", B_ID)
	var n := RigWorld.spawn_dummy(arena, arena.ground(20, 40, 0.5), 0.0, arena.mat, arena.glow, RigWorld.look(2), 7, &"", &"default", {}, N_ID)
	n.patrol = [arena.ground(20, 40, 0.5), arena.ground(20, 70, 0.5)]
	var sa := host.join_player(a)
	var sb := host.join_player(b)
	host.add_actor(n)
	var src_a := host.source_for(sa)
	var src_b := host.source_for(sb)
	var deeds: Array = []
	host.deeds.deed.connect(func(d: Dictionary) -> void: deeds.append([d.kind, d.agent, d.targets, d.slot, d.bubble_seq]))
	var rejects: Array = []
	host.bus.rejected.connect(func(c: GameCommand, why: String) -> void: rejects.append([c.actor_id, c.slot, c.op, why]))
	await _frames(2)
	for i in 15:                           # settle onto the floor (spawned half a voxel up)
		host.step(1.0 / 60.0)
		await _frames(1)
	if verbose:
		check(sa == 0 and sb == 1 and host.slots.count() == 2, "two players joined: slots %d and %d" % [sa, sb])
		check(a.slot == 0 and b.slot == 1 and a.is_player() and b.is_player() and not n.is_player(), "actors know their slots; the NPC has none")
	# Per-player prefs: A plays simple, B directional (combat.style is player scope).
	src_a.send(&"prefs", {"style": &"simple"})
	src_b.send(&"prefs", {"style": &"directional"})
	# Slot 1 tries to drive player A's actor: rejected at the bus, A untouched.
	var forged := CommandSource.new(host.bus, A_ID, sb)
	var why := forged.send(&"move", {"dir": Vector3(1, 0, 0)})
	# A duplicate / skipped client_seq is rejected too.
	var dup := GameCommand.make(B_ID, &"jump", {}, sb, src_b.seq())          # seq already used
	var why_dup := host.bus.submit(dup)
	# An NPC brain (slot -1) cannot drive a player's actor.
	var why_npc := host.bus.submit(GameCommand.make(B_ID, &"jump", {}, -1))
	if verbose:
		check(why != "" and why_dup != "" and why_npc != "", "forged slot (%s), stale seq (%s) and NPC-on-player (%s) commands rejected" % [why, why_dup, why_npc])
	var hashes: Array = []
	var a0 := a.global_position
	var b0 := b.global_position
	var max_delta_ok := true
	var prev_snap := {}
	var b_still_at_40 := 0.0
	var a_moved_at_40 := 0.0
	for f in range(1, FRAMES + 1):
		# Scripted inputs (both players, same frame, no shared state).
		match f:
			1:
				src_a.send(&"move", {"dir": Vector3(0, 0, -1)})
			30:
				src_a.send(&"move", {"dir": Vector3.ZERO})
			60:
				src_a.send(&"attack_press", {"dir": &"auto"})
			62:
				src_a.send(&"attack_release")
			70:
				src_b.send(&"stance", {"stance": &"flow"})
			120:
				src_b.send(&"attack_press", {"dir": &"left"})
			124:
				src_b.send(&"attack_release")
			125:
				src_a.send(&"block", {"on": true, "dir": &""})
			200:
				src_a.send(&"block", {"on": false, "dir": &""})
		host.step(1.0 / 60.0)
		await _frames(1)
		if f == 40:
			b_still_at_40 = b.global_position.distance_to(b0)
			a_moved_at_40 = a.global_position.distance_to(a0)
		hashes.append(host.state_hash())
		var snap := a.snapshot()
		if not prev_snap.is_empty():
			var dl := RigActor.encode_delta(prev_snap, snap)
			if RigActor.apply_delta(prev_snap, dl) != snap:
				max_delta_ok = false
		prev_snap = snap
	var journal := host.bus.journal_hash()
	if verbose:
		check(a.input_style == &"simple" and b.input_style == &"directional", "per-player prefs: A %s, B %s" % [a.input_style, b.input_style])
		check(a_moved_at_40 > 0.5 and b_still_at_40 < 0.001, "isolation: A walked %.2f m while B stayed put (%.4f m)" % [a_moved_at_40, b_still_at_40])
		check(b.stance == &"flow" and a.stance == &"guard", "B's stance command changed only B (A %s, B %s)" % [a.stance, b.stance])
		var a_hits := a.hits_log.filter(func(h: Dictionary) -> bool: return h.target_id == B_ID)
		var b_hits := b.hits_log.filter(func(h: Dictionary) -> bool: return h.target_id == A_ID)
		check(not a_hits.is_empty() and a_hits[0].result == &"hit" and b.hp < b.max_hp, "A's cut lands on B (%s, B hp %.0f)" % [a_hits[0].result if not a_hits.is_empty() else "miss", b.hp])
		check(not b_hits.is_empty() and b_hits[0].result in [&"blocked", &"parried"], "B's directional cut meets A's guard (%s)" % [b_hits[0].result if not b_hits.is_empty() else "miss"])
		var assault := deeds.filter(func(d: Array) -> bool: return d[0] == CombatDeeds.ASSAULT and d[1] == A_ID)
		check(assault.size() == 1 and assault[0][3] == sa and assault[0][4] >= 1, "A's first blow: one Assault deed attributed to slot %d (seq %s)" % [sa, assault[0][4] if not assault.is_empty() else "-"])
		check(max_delta_ok, "delta encoder: apply_delta(prev, encode_delta(prev, cur)) == cur every frame")
		var idle := RigActor.encode_delta(a.snapshot(), a.snapshot())
		check(int(idle.mask) == 0 and (idle.values as Array).is_empty(), "an unchanged actor encodes an empty delta")
		check(n.global_position.distance_to(arena.ground(20, 40, 0.5)) > 0.3, "the NPC patrols through the same bus (moved %.2f m)" % n.global_position.distance_to(arena.ground(20, 40, 0.5)))
		check(rejects.size() == 3, "exactly the three bad commands were rejected (%d) %s" % [rejects.size(), rejects])
		# Leave and rejoin: the slot's commands stop; the lowest free slot is reused.
		host.leave_player(sb)
		var late := src_b.send(&"jump")
		check(late != "" and b.slot == -1, "after leaving, slot %d's commands are rejected (%s)" % [sb, late])
		var s2 := host.join_player(b)
		check(s2 == sb, "rejoin takes the lowest free slot (%d)" % s2)
		var src_b2 := host.source_for(s2)
		check(src_b2.send(&"jump") == "", "the rejoined slot drives its actor again")
	var out := {hashes = hashes, journal = journal, deeds = deeds}
	arena.queue_free()
	await _frames(2)
	return out

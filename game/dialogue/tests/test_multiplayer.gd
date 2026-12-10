extends SceneTree
## MULTIPLAYER_READY gate for people/ + dialogue/: two players in one inn, every action through the CommandBus.
##   - both players talk through `dialogue_choice` commands (bus.sim_sink -> DialogueService.handle_command, else
##     PersonStore.submit); the bus validates slot ownership and seqs;
##   - knowledge is per player: player 1 lifts a purse; NPCs raise it with player 1 only; the guard arrests player
##     1 only; player 2's DialogueMemory never sees player 1's lines;
##   - a forged command (player 2's slot driving player 1) is rejected;
##   - the whole run is deterministic: the same commands give the same state hash and the same lines; the
##     bus journal hash matches too;
##   - a store rebuilt from the keyframe + deltas matches the live store (late join / client mirror).
##   godot --headless --path game --script res://dialogue/tests/test_multiplayer.gd

const Seed := preload("res://people/inn_seed.gd")
const W := preload("res://people/crime_witness.gd")
const Layout := preload("res://people/inn_layout.gd")
const Svc := preload("res://dialogue/dialogue_service.gd")
const Store := preload("res://people/person_store.gd")
const U := preload("res://people/tests/t_util.gd")


func _init() -> void:
	var u = U.new("multiplayer")
	var a := _run(u)
	var b := _run(null)
	u.check(a.hash == b.hash and a.lines == b.lines, "two identical runs: same state hash and same dialogue lines", "%d/%d" % [a.hash, b.hash])
	u.check(a.journal == b.journal, "same bus journal hash", a.journal)
	quit(u.finish())


func _run(u: Variant) -> Dictionary:
	var ok := func(c: bool, what: String, d: Variant = "") -> void:
		if u != null:
			u.check(c, what, d)
	var s = Seed.build()
	var p1: int = s.player_join(0, "Aaron Wayfarer", {"location": s.venue, "look_phrase": "a red hood"})
	var p2: int = s.player_join(1, "Bea Holloway", {"location": s.venue, "look_phrase": "a green scarf"})
	var key: PackedByteArray = s.snapshot()
	s.encode_delta()
	var deltas: Array = []
	var slots := PlayerSlots.new()
	slots.join(p1, s.tick, 0)
	slots.join(p2, s.tick, 1)
	var bus := CommandBus.new(slots)
	var svc = Svc.new(s)
	var heard := {p1: [], p2: []}
	svc.response.connect(func(pid: int, resp: Dictionary) -> void:
		for l in resp.lines:
			heard[pid].append(l.text))
	bus.sim_sink = func(c: GameCommand) -> void:
		if not svc.handle_command(c):
			s.submit(c.actor_id, c.op, c.args, c.client_seq)
	var src1 := CommandSource.new(bus, p1, 0)
	var src2 := CommandSource.new(bus, p2, 1)
	var marta: int = s.person_by_key(&"marta")
	var tobble: int = s.person_by_key(&"tobble")
	var rusk: int = s.person_by_key(&"rusk")
	var mags: int = s.person_by_key(&"mags")
	src1.send(&"dialogue_choice", {"npc": marta, "choice": "open"})
	src2.send(&"dialogue_choice", {"npc": marta, "choice": "open"})
	bus.flush()
	ok.call(heard[p1].size() >= 1 and heard[p2].size() >= 1, "both players hear Marta's greeting", [heard[p1], heard[p2]])
	ok.call(svc.memory(p1) != svc.memory(p2), "separate DialogueMemory per player")
	var forged := GameCommand.make(p1, &"dialogue_choice", {"npc": marta, "choice": "farewell"}, 1, 99)
	ok.call(bus.submit(forged) != "", "a forged command (slot 1 driving player 1) is rejected", bus.reject_log.back() if bus.reject_log.size() else "")
	src1.send(&"dialogue_choice", {"npc": marta, "choice": "farewell"})
	src2.send(&"dialogue_choice", {"npc": marta, "choice": "farewell"})
	bus.flush()
	s.advance_to(s.tick + 60)
	deltas.append(s.encode_delta())
	# Player 1 steals; the Bubble resolves witnesses and submits the Deed.
	var obs := Layout.observers(s)
	var wit: Array = W.witnesses(s, p1, tobble, Layout.eye_m(Layout.seats()[&"sleeper"]), obs)
	s.submit_deed(W.deed("Theft", p1, [tobble], s.venue, 0.6, wit, 2, [5, 0], 0, "purse"))
	s.advance_to((s.day_of(s.tick) + 1) * 1440 + 19 * 60)
	deltas.append(s.encode_delta())
	var h1: int = heard[p1].size()
	var h2: int = heard[p2].size()
	src1.send(&"dialogue_choice", {"npc": mags, "choice": "open"})
	src2.send(&"dialogue_choice", {"npc": mags, "choice": "open"})
	src1.send(&"dialogue_choice", {"npc": rusk, "choice": "open"})
	src2.send(&"dialogue_choice", {"npc": rusk, "choice": "open"})
	bus.flush()
	var new1: Array = heard[p1].slice(h1)
	var new2: Array = heard[p2].slice(h2)
	print("  to player 1: ", new1)
	print("  to player 2: ", new2)
	var crime_words := ["purse", "fingers", "thief", "fine", "cells", "stole", "took", "robbed", "light"]
	var p2_clean := true
	for t: String in new2:
		for w in crime_words:
			if t.to_lower().contains(w):
				p2_clean = false
	ok.call(p2_clean, "player 2 hears nothing about player 1's theft")
	var p1_hit := false
	for t: String in new1:
		for w in ["fine", "cells"]:
			p1_hit = p1_hit or t.to_lower().contains(w)
	ok.call(p1_hit, "the guard confronts player 1 with the arrest")
	ok.call(StringName(s.goals_of(rusk).get("goal", "")) == &"arrest" and int(s.goals_of(rusk).target) == p1, "the arrest goal targets player 1 only")
	ok.call(s.opinion(tobble, p1) < s.opinion(tobble, p2), "the victim's opinion differs per player", "%d vs %d" % [s.opinion(tobble, p1), s.opinion(tobble, p2)])
	var m2: Dictionary = svc.memory(p2).to_dict()
	var m1: Dictionary = svc.memory(p1).to_dict()
	ok.call(var_to_str(m1) != var_to_str(m2), "per-player said-sets diverge")
	src1.send(&"dialogue_choice", {"npc": rusk, "choice": "arrest:pay"})
	bus.flush()
	s.advance_ticks(1)
	deltas.append(s.encode_delta())
	ok.call(s.goals_of(rusk).is_empty(), "player 1 pays the fine through the bus; the goal clears")
	var rep = Store.new()
	rep.load_snapshot(key)
	for d in deltas:
		rep.apply_delta(d)
	ok.call(rep.state_hash() == s.state_hash(), "keyframe + deltas reproduce the host state (client mirror)")
	return {"hash": s.state_hash(), "lines": var_to_str(heard), "journal": bus.journal_hash()}

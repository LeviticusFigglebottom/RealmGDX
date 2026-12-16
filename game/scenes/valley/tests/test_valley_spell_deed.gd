extends SceneTree
## WS6 gate: a spell fire on a valley building emits a deed with the player as cause (P1, MAGIC.md §7).
## A ValleySession is booted (live Chronicle, player slot 0 joined), the caster is bound to it (bind_session: the
## valley's deed path QuestDirector.submit_deed_for_slot), and player slot 0 casts Flame at a Belorgard cottage's
## door. Nothing else is scripted: the door's planks catch, a resident in the yard sees the fire, MatterWatch
## resolves Arson from the blame slot, and the caster records it and submits DEED_BURN_BUILDING for slot 0.
## Checks: the local Arson deed's agent is the player's actor, its cause is {player_slot 0, spell.ember_dart, the
## cast's blame slot}; the Chronicle accepted DEED_BURN_BUILDING with agent = the slot's Chronicle person and
## slot = 0; only one Chronicle burn deed per player per building.
## Run: godot --headless --path game --script res://scenes/valley/tests/test_valley_spell_deed.gd  (exit = failures)

const Rig := preload("res://scenes/valley/tests/valley_magic_rig.gd")
## sim.fire_response_delay_s (schema default 20 s): residents act this long after first seeing a fire. 4 s keeps the
## test short; the brain and the numbers are the same at any delay.
const RESPONSE_DELAY_S := 4.0
const P_ACTOR := 7001
const WATCHER := 31

var checks := 0
var fails := 0


func _initialize() -> void:
	var sess := ValleySession.new()
	var boot: Dictionary = sess.boot({preset = "old_empire", seed = 42, jump_in_year = 2, player_slots = [0]})
	_ok(bool(boot.get("ok", false)), "ValleySession booted (Chronicle live) %s" % [boot.get("error", "")])
	if not bool(boot.get("ok", false)):
		_finish(null, sess)
		return
	var person := int(sess.game_session.slots.person_of(0))
	var r: RefCounted = Rig.new()
	r.setup({"sim.fire_response_delay_s": RESPONSE_DELAY_S}, null, null)
	r.caster.bind_session(sess)
	r.player(0, P_ACTOR, r.yard(1.5, 4.0), person)
	r.caster.add_resident(WATCHER, r.yard(-2.5, 5.0), {bold = 20})
	var ev0 := int(sess.chronicle.call(&"event_count"))
	r.caster.select_spell(0, 0)
	var c: Dictionary = r.cast_at(0, r.door_low_world())
	_ok(bool(c.matter), "player slot 0 cast Flame (%s) onto the cottage site" % c.spell)
	var arson := []
	for k in 2400:
		r.run(1)
		arson = r.caster.deed_log.filter(func(d: Dictionary) -> bool: return int(d.kind) == MatterDeeds.Kind.ARSON)
		if not arson.is_empty() and k > 30:
			break
	r.run(30)
	print("deeds %s" % [r.caster.deed_log.map(func(d: Dictionary) -> String: return "%s(agent %d slot %d cause %s)" % [d.kind_name, d.agent, d.player_slot, d.cause])])
	print("chronicle %s" % [r.caster.chronicle_log])
	_ok(not arson.is_empty(), "Arson was resolved from the fire (a resident saw it)")
	if not arson.is_empty():
		var d: Dictionary = arson[0]
		var magic: MagicSystem = r.caster.magic_of[r.site.site_id]
		var cast_slot: int = int(magic.log[0].slot) if not magic.log.is_empty() else -1
		_ok(int(d.agent) == P_ACTOR and int(d.player_slot) == 0 and int(d.person) == person,
			"the Arson's agent is player slot 0's actor (agent %d, slot %d, person %d)" % [d.agent, d.player_slot, d.person])
		_ok(int(d.cause.player_slot) == 0 and String(d.cause.act) == "spell.ember_dart" and int(d.cause.blame_slot) == cast_slot and cast_slot > 0,
			"the deed's cause is the cast: %s (cast blame slot %d)" % [d.cause, cast_slot])
		var sunk := []
		r.caster.deed_sink = func(x: Dictionary) -> void: sunk.append(x)
		var door_w: Vector3 = r.door_world()
		_ok(int(d.slot) == 0 and int(d.kind) == MatterDeeds.Kind.ARSON and String(d.kind_name) == "Arson" and d.place is Vector3
			and (d.place as Vector3).distance_to(door_w) < 4.0 and d.has("magnitude") and d.has("subkind"),
			"the record has the fields ValleyDeedsPresenter.on_matter_deed reads (slot %d, kind_name %s, world place %s near the door %s)" % [d.slot, d.kind_name, d.place, door_w])
		var ch: Dictionary = d.chronicle
		_ok(bool(ch.get("ok", false)) and String(ch.get("action", "")) == "DEED_BURN_BUILDING",
			"the Chronicle accepted DEED_BURN_BUILDING through QuestDirector.submit_deed_for_slot %s" % [ch])
		var deed: Dictionary = ch.get("deed", {})
		_ok(int(deed.get("agent", 0)) == person and int(deed.get("slot", -1)) == 0 and int(ch.get("actor_id", 0)) == person,
			"the Chronicle deed's agent is the slot's person %d (agent %d, slot %d)" % [person, int(deed.get("agent", 0)), int(deed.get("slot", -1))])
		_ok(int(deed.get("place", 0)) == sess.active_settlement_id, "the deed's place is the valley settlement (%d)" % int(deed.get("place", 0)))
	r.run(300)
	var burns: Array = r.caster.chronicle_log.filter(func(x: Dictionary) -> bool: return String(x.get("action", "")) == "DEED_BURN_BUILDING")
	_ok(burns.size() == 1, "one Chronicle burn deed per player per building (%d after 10 more seconds of fire)" % burns.size())
	sess.chronicle.call(&"advance_days", 1)
	print("chronicle events %d -> %d" % [ev0, int(sess.chronicle.call(&"event_count"))])
	_finish(r, sess)


func _finish(r: RefCounted, _sess: ValleySession) -> void:
	if r != null:
		r.free_all()
	print("SUMMARY %s %d/%d" % ["PASS" if fails == 0 else "FAIL", checks - fails, checks])
	quit(fails)


func _ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
	print(("ok   " if c else "FAIL ") + what)

extends SceneTree
## How long a dodge and a parry protect the hero, first person beside third, the SAME weapon in his hand: a real body, a
## blow offered at every tick. It prints a table and holds the body to data/combat/profiles.json; which numbers are right
## is not its business.
##   VD1  the dodge protects as many ticks as the table says, for every weapon in both views
##   VD2  the parry window is the table's (as the vault and the valley ask it), for every weapon in both views
##   VD3  the window a body without a judge falls back to (CombatRules.parry_window: the bots that measured the bosses)
##        is printed beside it: it is not what a player has
##   VD4  the guard is the table's: first person's covers 140 degrees where third's covers 120, and a blow on it costs
##        and lets through as much less as profiles.json says, for every weapon
##   VDF  planted: a body bound to the other view is noticed
## godot --headless --fixed-fps 60 --path game --script res://combat/tests/test_view_defence.gd

const DT := 1.0 / 60.0
const VIEWS := ["fp", "tp"]
var _p := 0
var _f := 0
var a: RigActor


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	print("  [%s] [%s] %s" % ["PASS" if ok else "FAIL", id, what])
	_p += int(ok)
	_f += int(not ok)


func _blow() -> StringName:
	var ahead := a.global_transform.basis.z
	return a.receive_hit({attacker = null, attacker_id = 0, target = a, target_id = a.actor_id, zone = &"torso", bone = &"", point = a.global_position + Vector3.UP,
		local_point = Vector3.UP, zone_gap = 0.0, from = a.global_position + ahead, dir = -ahead, push = -ahead, swing = &"right", heavy = false, family = &"blade",
		kind = &"swing", style = &"simple", stance = &"guard", from_back = false, damage = 1.0, dtype = "cut", knock = 0.0, guard_break = false, poise = 0.0,
		riposte = false, clip_t = 0.0, counter = false, attack_id = "t", attacker_name = "t"})


func _calm() -> void:
	a._set_block(false, &"")
	for i in 150:
		a.tick(DT)
	a.vitals.reset()


func _bind(arch: String, view: String) -> void:
	_calm()
	CombatProfiles.bind(a.fsm, arch, StringName(view))
	a.tick(DT)


## Ticks for which a blow passes through him, what he had moved by then and in all, what it cost, when he may do it again.
func _dodge() -> Dictionary:
	var from := a.global_position
	var wind := a.vitals.stamina
	if not a.dodge(-a.global_transform.basis.z):
		return {n = -1, moved = 0.0, whole = 0.0, cost = 0.0, again = 0.0}
	var cost := wind - a.vitals.stamina
	var n := 0
	while n < 60 and _blow() == &"dodged":
		n += 1
		a.tick(DT)
	var moved := Vector2(a.global_position.x - from.x, a.global_position.z - from.z).length()
	_calm()                                       # and once more, let be: the blow that ended the first cut it short
	from = a.global_position
	a.dodge(-a.global_transform.basis.z)
	var t := 0
	while t < 120 and (a.fsm.state != ActionFSM.State.IDLE or a.fsm.dodge_cd > 0.0):
		a.tick(DT)
		t += 1
	return {n = n, moved = moved, whole = Vector2(a.global_position.x - from.x, a.global_position.z - from.z).length(), cost = cost, again = t * DT}


## Ticks after the guard goes up in which a blow is parried. `win` < 0: no judge, the body's own fallback.
func _parry(win: float) -> int:
	a.parry_judge = (func() -> bool: return a._block_t <= win) if win >= 0.0 else Callable()
	var n := 0
	for k in 40:                                  # a fresh guard each time: a blow met ends it
		_calm()
		a._set_block(true, &"")
		for i in k:
			a.tick(DT)
		if _blow() != &"parried":
			break
		n += 1
	a.parry_judge = Callable()
	return n


## One blow of 20 on the raised guard from `deg` off his front: {how, wind, lost}.
func _guard(deg: float) -> Dictionary:
	_calm()
	a.parry_judge = func() -> bool: return false
	a._set_block(true, &"")
	a.tick(DT)
	var from := a.global_transform.basis.z.rotated(Vector3.UP, deg_to_rad(deg))
	var wind := a.vitals.stamina
	var hp := a.vitals.hp
	var how := a.receive_hit({attacker = null, attacker_id = 0, target = a, target_id = a.actor_id, zone = &"torso", bone = &"", point = a.global_position + Vector3.UP,
		local_point = Vector3.UP, zone_gap = 0.0, from = a.global_position + from, dir = -from, push = -from, swing = &"right", heavy = false, family = &"blade",
		kind = &"swing", style = &"simple", stance = &"guard", from_back = false, damage = 20.0, dtype = "cut", knock = 0.0, guard_break = false, poise = 0.0,
		riposte = false, clip_t = 0.0, counter = false, attack_id = "t", attacker_name = "t"})
	a.parry_judge = Callable()
	return {how = how, wind = wind - a.vitals.stamina, lost = hp - a.vitals.hp}


func _guards() -> void:
	var bad: Array[String] = []
	print("| weapon | wind tp / fp | goes through tp / fp | from 65 degrees tp / fp |\n|---|---|---|---|")
	for arch: String in CombatProfiles.archetype_keys():
		var t: Dictionary = CombatProfiles.resolve(arch, "tp").block
		var f: Dictionary = CombatProfiles.resolve(arch, "fp").block
		_bind(arch, "tp")
		var g := _guard(0.0)
		var side := _guard(65.0)
		_bind(arch, "fp")
		var h := _guard(0.0)
		var side_f := _guard(65.0)
		var past := _guard(75.0)
		print("| %s | %.1f / %.1f | %.2f / %.2f | %s / %s |" % [arch, g.wind, h.wind, g.lost, h.lost, side.how, side_f.how])
		var kw := float(f.stamina) / float(t.stamina) if t.has("stamina") else 1.0
		var kc := float(f.chip) / float(t.chip) if t.has("chip") else 1.0
		if g.how != &"blocked" or h.how != &"blocked" or absf(float(h.wind) - float(g.wind) * kw) > 0.02 or absf(float(h.lost) - float(g.lost) * kc) > 0.02:
			bad.append("%s: %s" % [arch, str([g, h])])
		if side.how != &"hit" or side_f.how != &"blocked" or past.how != &"hit":
			bad.append("%s: from the side %s, %s, %s" % [arch, side.how, side_f.how, past.how])
	_ok("VD4", bad.is_empty(), "the guard is worth what the table says in both views %s" % str(bad))
	_bind("arming_sword", "fp")
	(a.fsm.tuning["block"] as Dictionary)["arc_cos"] = 0.5
	var blind := _guard(65.0)
	CombatProfiles.reload()
	_ok("VDF", blind.how == &"hit", "planted: a guard that does not read its view's arc is noticed")


func _run() -> void:
	PlayerController._ensure_actions()
	var arena := RigArena.new()
	root.add_child(arena)
	for i in 2:
		await process_frame
	var pc := RigWorld.spawn_player(arena, arena.ground(60, 100, 0.5), 0.0, arena.mat, arena.glow)
	pc.hosted = true
	a = pc.actor
	for i in 8:
		await physics_frame
	pc.set_physics_process(false)
	a.set_physics_process(false)
	var bad_d: Array[String] = []
	var bad_p: Array[String] = []
	print("| weapon | view | dodge s | table | moved then / in all m | wind | next dodge after s | parry s | table | without a judge s |\n|---|---|---|---|---|---|---|---|---|---|")
	for arch: String in CombatProfiles.archetype_keys():
		for view: String in VIEWS:
			var r := CombatProfiles.resolve(arch, view)
			var want_d := int((r.dodge as Dictionary).iframes_f)
			var want_p := CombatProfiles.parry_window_sec(arch, view, a.stance)
			_bind(arch, view)
			var d := _dodge()
			_bind(arch, view)
			var p := _parry(want_p) if int(r.parry_f) > 0 else 0
			var q := _parry(-1.0)
			if absi(int(d.n) - want_d) > 1:
				bad_d.append("%s %s: %d for %d" % [arch, view, d.n, want_d])
			if absf(p - want_p / DT) > 1.5:
				bad_p.append("%s %s: %d for %.1f" % [arch, view, p, want_p / DT])
			print("| %s | %s | %.2f | %.2f | %.2f / %.2f | %.0f | %.2f | %.2f | %.2f | %.2f |" % [arch, view, int(d.n) * DT, want_d * DT, d.moved, d.whole, d.cost, d.again, p * DT, want_p, q * DT])
	_ok("VD1", bad_d.is_empty(), "the dodge protects as long as the table says %s" % str(bad_d))
	_ok("VD2", bad_p.is_empty(), "the parry window is the table's %s" % str(bad_p))
	_guards()
	_bind("rondel_dagger", "tp")
	var wrong := _dodge()
	_ok("VDF", absi(int(wrong.n) - int((CombatProfiles.resolve("rondel_dagger", "fp").dodge as Dictionary).iframes_f)) > 1, "planted: the other view's body is noticed (%d ticks)" % int(wrong.n))
	print("VIEW_DEFENCE_SUMMARY: passed=%d failed=%d" % [_p, _f])
	arena.queue_free()
	await process_frame
	quit(1 if _f > 0 else 0)

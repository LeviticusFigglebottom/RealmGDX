extends SceneTree
## How long a dodge and a parry protect the hero, first person beside third, the SAME weapon in his hand: a real body, a
## blow offered at every tick. It prints a table and holds the body to data/combat/profiles.json, and the two views to each
## other: the view is a matter of taste, never of advantage.
##   VD1  the dodge protects as many ticks as the table says, for every weapon in both views
##   VD2  the parry window is the table's (as the vault and the valley ask it), for every weapon in both views
##   VD3  a body without a judge (a foe, a villager) parries as long as its own weapon does: bound to a table, and by the
##        weapon in its hand alone
##   VD4  the same weapon protects equally long in both views, dodge and parry, and a dodge costs the same
##   VD5  a held blow costs the same wind and health in both views, from in front and from as far round
##   VD6  what the guard is held with tells: a bare sword costs more than one with a shield, a bare dagger lets more through
##   VDF  planted: a body bound to another weapon, first person's table as it was until 2026-12-23, and one time for every
##        weapon (0.18 s) are each told apart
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


## First person's rows as they stood until 2026-12-23: [parry frames, protected frames of the step, wind of a blocked blow].
const WAS := {"one_hand_shield": [7, 6, 10], "two_hand_heavy": [4, 5, 14], "polearm": [5, 6, 12], "dagger": [7, 8, 16], "unarmed": [4, 8, 18],
	"bow": [0, 7, 0], "staff": [6, 6, 12]}


static func plant_old_table() -> void:
	CombatProfiles.reload()
	var d := CombatProfiles.doc()
	for fam: String in WAS:
		var fp: Dictionary = d.families[fam].fp
		fp["parry_f"] = WAS[fam][0]
		fp.dodge["iframes_f"] = WAS[fam][1]
		if int(WAS[fam][2]) > 0:
			fp["block"] = {"stamina": WAS[fam][2]}
	d.shared.fp["dodge_stamina"] = 12


## What the two views do not have in common of what protects him, for every weapon.
static func apart() -> Array[String]:
	var out: Array[String] = []
	for arch: String in CombatProfiles.archetype_keys():
		for of: Array in [["parry", func(v: String) -> float: return CombatProfiles.parry_window_sec(arch, v)],
				["parry of the live judge", func(v: String) -> float: return CombatSysData.parry_ticks(arch, &"guard", v)],
				["dodge", func(v: String) -> float: return CombatProfiles.iframes_sec(arch, v)],
				["price of a dodge", func(v: String) -> float: return CombatSysData.dodge_cost(v)],
				["price of a guard", func(v: String) -> float: return CombatSysData.block_cost(arch, false, v)]]:
			var t := float((of[1] as Callable).call("tp"))
			var f := float((of[1] as Callable).call("fp"))
			if not is_equal_approx(t, f):
				out.append("%s: %s %.3f third, %.3f first" % [arch, of[0], t, f])
	return out


## One blow of 20 on the raised guard from `deg` off his front: {how, wind, lost}.
func _guard(deg := 0.0) -> Dictionary:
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
	return {how = how, wind = snappedf(wind - a.vitals.stamina, 0.001), lost = snappedf(hp - a.vitals.hp, 0.001)}


## The weapon and the shield themselves in his hands ("" none).
func _hands(arch: String, shield: String) -> void:
	a.weapon = WeaponMeshFactory.build_weapon(arch)
	a.rig.hold(&"weapon_r", a.weapon)
	a.rig.hold(&"weapon_l", WeaponMeshFactory.build_shield_item(shield, WeaponMeshFactory.map_shield_id_to_kind(shield)) if shield != "" else null)


func _guards() -> void:
	var bad: Array[String] = []
	var worth := {}
	print("| guard held with | wind of a blow of 20 | health |\n|---|---|---|")
	for arch: String in CombatProfiles.archetype_keys():
		for shield: String in ["shd.heater", ""]:
			if arch == "unarmed":
				continue
			_hands(arch, shield)
			var by := {}
			for view: String in VIEWS:
				_bind(arch, view)
				by[view] = [_guard(), _guard(55.0), _guard(65.0), _guard(75.0)]
			if str(by.fp) != str(by.tp) or by.tp[0].how != &"blocked" or by.tp[1].how != &"blocked" or by.tp[2].how != &"hit":
				bad.append("%s %s: %s" % [arch, shield, str(by)])
			worth["%s|%s" % [arch, shield]] = by.tp[0]
			print("| %s%s | %.1f | %.1f |" % [arch, " and a heater" if shield != "" else ", bare", by.tp[0].wind, by.tp[0].lost])
	_ok("VD5", bad.is_empty(), "a held blow costs the same in both views, from in front and from the side %s" % str(bad))
	var sh: Dictionary = worth["arming_sword|shd.heater"]
	var sw: Dictionary = worth["arming_sword|"]
	var dg: Dictionary = worth["rondel_dagger|"]
	_ok("VD6", float(sw.wind) > float(sh.wind) and float(sw.lost) > float(sh.lost) and float(dg.lost) > float(sw.lost), "shield %s, bare sword %s, bare dagger %s" % [sh, sw, dg])


## Ticks after the guard goes up in which a blow is parried. `win` < 0: no judge, the body's own rule.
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
	var bad_q: Array[String] = []
	var same: Array[String] = []
	var one_time := 0                            # weapons whose own time is not the old one for all
	print("| weapon | view | dodge s | table | moved then / in all m | wind | next dodge after s | parry s | table | without a judge s |\n|---|---|---|---|---|---|---|---|---|---|")
	for arch: String in CombatProfiles.archetype_keys():
		var seen := {}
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
			if q != p:
				bad_q.append("%s %s: %d for %d" % [arch, view, q, p])
			one_time += int(absf(q - 0.18 / DT) > 1.5)
			seen[view] = [d.n, p, q, d.cost]
			print("| %s | %s | %.2f | %.2f | %.2f / %.2f | %.0f | %.2f | %.2f | %.2f | %.2f |" % [arch, view, int(d.n) * DT, want_d * DT, d.moved, d.whole, d.cost, d.again, p * DT, want_p, q * DT])
		if str(seen.fp) != str(seen.tp):
			same.append("%s: %s" % [arch, seen])
	_ok("VD1", bad_d.is_empty(), "the dodge protects as long as the table says %s" % str(bad_d))
	_ok("VD2", bad_p.is_empty(), "the parry window is the table's %s" % str(bad_p))
	var by_hand: Array[String] = []
	a.fsm.clear_tuning()
	for arch: String in CombatProfiles.archetype_keys():
		if arch != "unarmed":
			_hands(arch, "")
			if not is_equal_approx(a.parry_sec(), CombatProfiles.parry_window_sec(arch, "tp", a.stance)):
				by_hand.append("%s %.3f" % [arch, a.parry_sec()])
	_ok("VD3", bad_q.is_empty() and by_hand.is_empty(), "without a judge he parries for his weapon's own time %s %s" % [bad_q, by_hand])
	_ok("VDF", one_time >= 8, "planted: one time for every weapon would show (%d rows are not 0.18 s)" % one_time)
	var differ := apart()
	_ok("VD4", same.is_empty() and differ.is_empty(), "both views protect alike %s %s" % [same, differ])
	_guards()
	_bind("rondel_dagger", "tp")
	var wrong := _dodge()
	_ok("VDF", absi(int(wrong.n) - int((CombatProfiles.resolve("arming_sword", "tp").dodge as Dictionary).iframes_f)) > 1, "planted: another weapon's body is noticed (%d ticks)" % int(wrong.n))
	plant_old_table()
	var old := apart()
	_bind("arming_sword", "fp")
	var short := _dodge()
	_ok("VDF", old.size() >= 13 * 4 and int(short.n) <= 7 and is_equal_approx(short.cost, 12.0), "planted: first person's old table is told apart (%d differences, the body's dodge %d ticks for %.0f)" % [old.size(), short.n, short.cost])
	print("VIEW_DEFENCE_SUMMARY: passed=%d failed=%d" % [_p, _f])
	arena.queue_free()
	await process_frame
	quit(1 if _f > 0 else 0)

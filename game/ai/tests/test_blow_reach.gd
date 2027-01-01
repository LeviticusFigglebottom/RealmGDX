extends SceneTree
## Whom the blows of the valley's fighters strike, and how they look: each blow of data/ai/combat_enemies.json that a weapon in the hand
## strikes, played by the real body through the real clip, against a ring of bodies round him.
##   BLOW   where the tip is at the held coil, how it travels while it is live, and whether a parry turns it (the rule)
##   RING   per direction (degrees, + = his left) the distances struck, with the moment and the zone
## One language for all of them (the lead, 31 December): what may be parried comes from above, what may not comes low.
##   BR1 each blow of the table tells its rule by the height of the held weapon (planted: the cleaver's two as they were)
##   BR2 whom a blow strikes, when and where on the body is what it was before it was drawn another way (`strikes_as`)
##   BR3 and the blade that is seen comes near whoever it hurts
## godot --headless --fixed-fps 60 --path game --script res://ai/tests/test_blow_reach.gd [-- ring=bandit_cleaver]

const DT := 1.0 / 60.0
## Below this part of his height the held weapon is low. A boot is always low, and may be parried: it is not wide, and it is named here.
const LOW := 0.62
const NAMED := ["bandit_marksman kick"]
const NEAR_M := 0.55
const DISTS := [0.8, 1.0, 1.2, 1.4, 1.6, 1.8, 2.0, 2.2, 2.4, 2.6, 2.8, 3.0, 3.2]


class Probe extends EncounterActor:
	var struck := {}                       # RigActor -> [seconds since the blow began, zone, multiplier]
	var clock := 0.0

	func _try_hit(r: Dictionary, _fam: Dictionary, _seg: Array, _space: PhysicsDirectSpaceState3D, _prev: Array = []) -> bool:
		var hb: Hurtbox = r.hurtbox
		if not struck.has(hb.actor):
			struck[hb.actor] = [clock, String(hb.zone), hb.multiplier()]
		return false


var _p := 0
var _f := 0


func _ok(id: String, ok: bool, what: String) -> void:
	print("  [%s] [%s] %s" % ["PASS" if ok else "FAIL", id, what])
	_p += int(ok)
	_f += int(not ok)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ring := "bandit_cleaver"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("ring="):
			ring = a.substr(5)
	var stage := Node3D.new()
	root.add_child(stage)
	var style := load("res://rig/styles/default.tres") as RigStyle
	var marks: Array[RigActor] = []
	for i in DISTS.size():
		var t := EncounterActor.new()
		stage.add_child(t)
		t.setup_fighter(RigParts.villager(), style, "unarmed", "steel", "", 300)
		marks.append(t)
	var ce := ValleyCombatEncounters.new()
	var rows: Array = (JSON.parse_string(FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../data/ai/combat_enemies.json"))) as Dictionary)["enemies"]
	var x := 20.0
	for e: Dictionary in rows:
		if e.get("weapon", null) == null or String(e.get("kind", "")) == "wolf":
			continue
		var p := Probe.new()
		stage.add_child(p)
		p.setup_fighter(RigParts.villager(), style, String(e.weapon), "steel", "", 80)
		p.way_known = false
		x += 20.0
		p.place(Vector3(x, 0.0, 0.0), 0.0)
		for i in 20:
			p.encounter_tick(DT)
		for a: Dictionary in e["attacks"]:
			if bool(a.get("projectile", false)):
				continue
			for n in (2 if String(a.id) == "strike" else 1):
				var f := {"id": e.id, "attack_id": a.id, "windup_sec": a.windup_s, "active_sec": a.active_s, "recover_sec": a.recover_s,
					"attack_damage": 10.0, "attack_poise": 10.0, "guard_break": bool(a.get("guard_break", false)), "swings": n}
				var spec: Dictionary = ce.call(&"_attack_spec", f)
				var at := _look(p, String(e.id), spec)
				var nm := "%s %s %s" % [e.id, a.id, spec.dir]
				if not NAMED.has("%s %s" % [e.id, a.id]):
					_ok("BR1", (at < LOW) == bool(spec.guard_break), "%s: %s, the weapon is held at %.2f of his height" % [nm, "no parry" if bool(spec.guard_break) else "parry", at])
				if spec.has("strikes_as"):
					var was := spec.duplicate()
					was["dir"] = spec.strikes_as
					was.erase("strikes_as")
					was.erase("guard_as")
					if String(a.id) != "sweep":
						var before := _look(p, String(e.id) + " (as it was)", was)
						_ok("BR1", (before < LOW) != bool(spec.guard_break), "planted: %s as it was drawn before says the opposite (%.2f)" % [nm, before])
					var old := _ring(p, was, marks, false)
					var now := _ring(p, spec, marks, String(e.id) == ring)
					_ok("BR2", str(old.struck) == str(now.struck) and not (old.struck as Dictionary).is_empty(), "%s strikes %d places, as before, at the same moment and the same spot" % [nm, (now.struck as Dictionary).size()])
					_ok("BR3", float(now.far) <= NEAR_M, "%s: the blade one sees comes within %.2f m of whoever it hurts (as it was: %.2f); off: %s" % [nm, now.far, old.far, now.off])
		p.queue_free()
	ce.free()
	print("test_blow_reach: %d passed, %d failed" % [_p, _f])
	quit(mini(_f, 1))


func _blow(p: Probe, spec: Dictionary, each := Callable()) -> void:
	var left := 0
	while p.fsm.state != ActionFSM.State.IDLE and left < 400:
		p.encounter_tick(DT)
		left += 1
	p.struck.clear()
	p.clock = 0.0
	if not p.begin(spec):
		print("BLOW did not begin: ", spec)
		return
	while p.fsm.state in [ActionFSM.State.WINDUP, ActionFSM.State.ACTIVE] and p.clock < 4.0:
		p.clock += DT
		p.encounter_tick(DT)
		if each.is_valid():
			each.call()


## How high the tip is at the held coil, as a part of his height.
func _look(p: Probe, who: String, spec: Dictionary) -> float:
	var inv := p.global_transform.affine_inverse()
	p.targets = []
	var wind: Array = []
	var live: Array = []
	_blow(p, spec, func() -> void:
		var tip: Vector3 = inv * (p._segment()[1] as Vector3)
		(wind if p.fsm.state == ActionFSM.State.WINDUP else live).append(tip))
	if wind.is_empty() or live.is_empty():
		return -1.0
	var coil: Vector3 = wind[int(wind.size() * 0.84)]
	var down := 0.0
	var side := 0.0
	var prev: Vector3 = wind.back()
	for t: Vector3 in live:
		down += maxf(prev.y - t.y, 0.0)
		side += Vector2(t.x - prev.x, t.z - prev.z).length()
		prev = t
	print("BLOW %s %s dir %s heavy %s: parry %s, tip at the coil (%.2f %.2f %.2f) of %.2f m, live down %.2f m and across %.2f m, ends at %.2f, %d ticks wind %d live"
		% [who, spec.id, spec.dir, spec.heavy, "NO" if bool(spec.guard_break) else "yes", coil.x, coil.y, coil.z, p.figure_height, down, side, (live.back() as Vector3).y, wind.size(), live.size()])
	return coil.y / p.figure_height


func _ring(p: Probe, spec: Dictionary, marks: Array[RigActor], say: bool) -> Dictionary:
	var struck := {}
	var far := 0.0
	var off: Array[String] = []
	for deg in range(-180, 180, 15):
		var at := Vector3(sin(deg_to_rad(deg)), 0.0, cos(deg_to_rad(deg)))
		for i in marks.size():
			(marks[i] as EncounterActor).place(p.global_position + at * float(DISTS[i]), deg_to_rad(deg) + PI)
			marks[i].force_update_transform()
		p.targets = marks.duplicate()
		var near: Array[float] = []
		near.resize(marks.size())
		near.fill(9.0)
		_blow(p, spec, func() -> void:
			if p.fsm.state != ActionFSM.State.ACTIVE:
				return
			var sg: Array = p._segment()
			for i in marks.size():
				var feet := marks[i].global_position
				var c := Geometry3D.get_closest_points_between_segments(sg[0], sg[1], feet + Vector3(0, 0.1, 0), feet + Vector3(0, 1.55, 0))
				near[i] = minf(near[i], (c[0] as Vector3).distance_to(c[1])))
		var line := ""
		for i in marks.size():
			if p.struck.has(marks[i]):
				var s: Array = p.struck[marks[i]]
				struck["%d %.1f" % [deg, DISTS[i]]] = [snappedf(s[0], 0.001), s[1], s[2]]
				far = maxf(far, near[i])
				if near[i] > NEAR_M:
					off.append("%d at %.1f m: %.2f" % [deg, DISTS[i], near[i]])
				line += " %.1f@%.2f%s(%.2f)" % [DISTS[i], s[0], s[1], near[i]]
		if line != "" and say:
			print("RING %s %4d:%s" % [spec.id, deg, line])
	p.targets = []
	return {struck = struck, far = far, off = off}

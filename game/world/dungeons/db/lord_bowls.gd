class_name LordBowls
extends Node3D
## A lord whose dark is answered with fire: the bowls of his hall (a place laid out by hand: SitePreset `mission.lord`).
## When his dark phase begins he puts them out, and while they are out a blade hardly hurts him (the fight's ward: a fifth gets
## through, never nothing). A bearer stands over each, one taller than the next; they take fire from the smallest to the tallest,
## as everywhere in that place. A bowl out of its turn does not hold its flame, and costs nothing but the time. The last one ends
## his dark and staggers him; so does waiting: after `dark_s` the dark ends by itself, and nobody is ever stuck.
##   lord {pieces: [{id, kind: "bowl", at: [x, z], tall, states: ["lit", "cold"], on: {key: "lit"}}, ...] , dark_s, intro,
##   (the pieces of a hall that have a state: the form is DB's and ours together; here only bowls are read, the smallest `tall` first) prompt, early, lit, done, glance, waited}
## DbBossLive owns it: `dark()` as the phase begins, `tick` with the fight's clock, `glance` when a blow slid off him.

const S := 0.0625
const COLD := Color("6fb4ff")
const FIRE := Color("ffb45c")
const GLANCE_S := 1.4
const AGAIN_S := 30.0                    # after he has lost his dark, how long until he puts them out again

var live: DbBossLive
var row: Dictionary
var cells: Array[Vector3i] = []
var lit := 0
var until := -1.0                        # while >= 0: he is in his dark, until this sim time
var _bearers: Array[StandardMaterial3D] = []
var _lights: Array[OmniLight3D] = []
var _flames: Array[MeshInstance3D] = []
var _glance_until := -1.0
var _said := false


static func of(plan: Dictionary) -> Dictionary:
	return (((plan.get("mission", {}) as Dictionary).get("boss", {}) as Dictionary).get("lord", {}) as Dictionary)


static func bowls_in(spec: Dictionary) -> Array:
	var out: Array = (spec.get("pieces", []) as Array).filter(func(p: Dictionary) -> bool: return String(p.kind) == "bowl")
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.tall) < int(b.tall))
	return out


static func make(of_live: DbBossLive, spec: Dictionary) -> LordBowls:
	var n := LordBowls.new()
	n.name = "LordBowls"
	n.live = of_live
	n.row = spec
	var rm: Dictionary = (of_live.built.rooms as Dictionary).get(String(of_live.card.room), {})
	var origin: Vector3i = of_live.built.get("origin", Vector3i.ZERO)
	for piece: Dictionary in bowls_in(spec):
		var q: Array = piece.at
		n.cells.append(Vector3i(int(q[0]) + origin.x, int(rm.floor_y), int(q[1]) + origin.z))
	return n


func _ready() -> void:
	top_level = true
	var mid := live._centre_world()
	for i in cells.size():
		var at := live.sd._stand_world(live.slot, cells[i])
		var out := Vector3(at.x - mid.x, 0.0, at.z - mid.z).normalized()
		var tall := 1.5 + 0.45 * i
		var stone := StandardMaterial3D.new()
		stone.albedo_color = Color("b9b4a6")
		stone.roughness = 0.95
		stone.emission_enabled = true
		stone.emission = COLD
		stone.emission_energy_multiplier = 0.0
		_bearers.append(stone)
		var foot := at + out * 0.85
		_block(foot + Vector3(0, tall * 0.5, 0), Vector3(0.5, tall, 0.31), out, stone)
		_block(foot + Vector3(0, tall + 0.16, 0), Vector3(0.31, 0.31, 0.31), out, stone)
		var fm := StandardMaterial3D.new()
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fm.albedo_color = FIRE
		_flames.append(_block(at + Vector3(0, 1.15, 0), Vector3(0.25, 0.44, 0.25), out, fm))
		var l := OmniLight3D.new()
		l.light_color = FIRE
		l.light_energy = 2.2
		l.omni_range = 7.0
		l.shadow_enabled = false
		add_child(l)
		l.global_position = at + Vector3(0, 1.7, 0)
		_lights.append(l)
	_show(cells.size())


func _block(at: Vector3, size: Vector3, face: Vector3, mat: StandardMaterial3D) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	var m := MeshInstance3D.new()
	m.mesh = b
	m.material_override = mat
	add_child(m)
	m.global_position = at
	m.rotation.y = atan2(face.x, face.z)
	return m


func _show(n: int) -> void:
	for i in cells.size():
		_flames[i].visible = i < n
		_lights[i].visible = i < n


## He puts them out.
func dark(now: float) -> void:
	lit = 0
	until = now + float(row.get("dark_s", 45.0))
	_said = false
	_show(0)
	live.fight.raise_ward(false)
	live.fight.anchors_left = cells.size()
	_points()


func _points() -> void:
	for i in cells.size():
		live.points.erase("bowl:%d" % i)
		if until >= 0.0 and i >= lit:
			live.points["bowl:%d" % i] = {kind = "bowl", n = i, cell = cells[i]}


## The key at bowl `n`: {text, last}.
func kindle(n: int) -> Dictionary:
	if until < 0.0:
		return {text = "", last = false}
	if n != lit:
		_glance_until = live.best.sim_time + GLANCE_S
		return {text = String(row.get("early", "")), last = false}
	lit += 1
	live.fight.break_anchor()
	_show(lit)
	_points()
	return {text = String(row.get("done" if lit == cells.size() else "lit", "")), last = lit == cells.size()}


## Fire flew into the hall: the bowl it struck, if any, as if by the key.
func struck_at(at: Vector3, who: int) -> void:
	for i in range(lit, cells.size()):
		if until >= 0.0 and (live.sd._stand_world(live.slot, cells[i]) + Vector3(0, 0.9, 0)).distance_to(at) < 0.9:
			live.use("bowl:%d" % i, who)
			return


## With the fight's clock. True on the tick his dark runs out by itself.
func tick(now: float) -> bool:
	var g := clampf((_glance_until - now) / GLANCE_S, 0.0, 1.0)
	for i in _bearers.size():
		_bearers[i].emission = FIRE if i < lit or until < 0.0 else COLD
		_bearers[i].emission_energy_multiplier = (0.35 if until >= 0.0 and i == lit else 0.12) + 2.6 * g
	return until >= 0.0 and now >= until


## His dark is over: every bowl burns.
func over() -> void:
	until = -1.0
	lit = cells.size()
	live.fight.warded = false
	_show(cells.size())
	_points()


## A blow slid off him: the bearers flare, once with words.
func glance(at: Vector3) -> void:
	if until < 0.0:
		return
	_glance_until = live.best.sim_time + GLANCE_S
	var v: Variant = live.sd.get(&"host")
	var bank: Variant = (v as Object).get(&"sound_bank") if v is Object and is_instance_valid(v) else null
	if bank is SoundBank and is_instance_valid(bank):
		(bank as SoundBank).play_3d(&"block_metal", at, SoundBank.BUS_SFX, 7, live.slot, 1.25, 2.0, 28.0, "")
	if not _said:
		_said = true
		live._say(String(row.get("glance", "")))

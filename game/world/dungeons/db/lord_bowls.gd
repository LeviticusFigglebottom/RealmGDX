class_name LordBowls
extends Node3D
## A lord whose dark is answered with fire: the bowls of his hall (a place laid out by hand: SitePreset `mission.lord`).
## When his dark phase begins he puts them out, and while they are out a blade hardly hurts him (the fight's ward: a fifth gets
## through, never nothing). A bearer stands over each, one taller than the next; they take fire from the smallest to the tallest,
## as everywhere in that place. A bowl out of its turn does not hold its flame, and costs nothing but the time. The last one ends
## his dark and staggers him; so does waiting: after `dark_s` the dark ends by itself, and nobody is ever stuck.
##   lord {pieces: [{id, kind: "bowl", at: [x, z], tall, states: ["lit", "cold"], on: {key: "lit"}}, ...] , dark_s, intro,
##   (the pieces of a hall that have a state: the form is DB's and ours together; here only bowls are read, the smallest `tall` first) prompt, early, lit, done, glance, waited}; a bowl's `hand`: where the flame of its bearer stands,
##   [x, height over the floor, z]
## DbBossLive owns it: `dark()` as the phase begins, `tick` with the fight's clock, `glance` when a blow slid off him.

const S := 0.0625
const COLD := Color("6fb4ff")
const BOWL_Y := 0.94                      # where the fire stands in a bowl on its foot (SiteShapes "bowl")
const FIRE := Color("ffb45c")
const GLANCE_S := 1.4
const AGAIN_S := 30.0                    # after he has lost his dark, how long until he puts them out again

var live: DbBossLive
var row: Dictionary
var cells: Array[Vector3i] = []
var lit := 0
var until := -1.0                        # while >= 0: he is in his dark, until this sim time
var _flames: Array[Node3D] = []            # in the bowls
var _carried: Array[Node3D] = []           # in the bearers' hands
var _dark_at := 0.0
var _glance_until := -1.0
var _said := false
var gone := {}                             # bowls he has swept out of his own accord (LordBier), till his dark is over
var by_hand := false                     # the last one was kindled, not waited for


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
	var pieces := bowls_in(row)
	var origin: Vector3i = live.built.get("origin", Vector3i.ZERO)
	for i in cells.size():
		var at := live.sd._stand_world(live.slot, cells[i])
		_flames.append(_flame(at + Vector3(0, BOWL_Y, 0), 2.2, 7.0))
		var h: Array = (pieces[i] as Dictionary).get("hand", [])            # the bowl the stone man above it holds out
		var hand := at + Vector3(0, 2.0, 0)
		if h.size() == 3:
			var foot := live.sd._stand_world(live.slot, Vector3i(int(h[0]) + origin.x, cells[i].y, int(h[2]) + origin.z))
			hand = Vector3(foot.x, at.y + int(h[1]) * S, foot.z)
		_carried.append(_flame(hand, 1.6, 5.0))
	_show(cells.size())


## A flame of the bearers' fires, with its light.
func _flame(at: Vector3, energy: float, range_m: float) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.global_position = at
	var mesh := SitePuzzleShapes._cut("flame", live.built.pal) as ArrayMesh
	if mesh != null and mesh.get_surface_count() > 0:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		ValleySiteDungeons._dress_mesh(mi, live.sd.world.get(&"dungeon_view"))
		n.add_child(mi)
	var l := OmniLight3D.new()
	l.name = "Light"
	l.light_color = FIRE
	l.light_energy = energy
	l.omni_range = range_m
	l.shadow_enabled = false
	l.position.y = 0.5
	n.add_child(l)
	return n


## The first `n` bowls burn, and their bearers carry fire. In his dark the next one's hand shows a small flame: it is his turn.
func _show(n: int) -> void:
	for i in cells.size():
		_flames[i].visible = i < n and not gone.has(i)
		_carried[i].visible = i <= n and not gone.has(i)
		_carried[i].scale = Vector3.ONE * (1.0 if i < n else 0.45)
		var l := _carried[i].get_node(^"Light") as OmniLight3D
		l.light_color = FIRE
		l.light_energy = 1.6
		l.omni_range = 5.0


## Does bowl `i` burn?
func burns(i: int) -> bool:
	return not gone.has(i) and (until < 0.0 or i < lit)


## He sweeps one out: it stays out until they all take fire again.
func put_out(i: int) -> void:
	gone[i] = true
	if is_inside_tree():
		_show(lit if until >= 0.0 else cells.size())


## He puts them out.
func dark(now: float) -> void:
	lit = 0
	gone.clear()
	by_hand = false
	until = now + float(row.get("dark_s", 45.0))
	_dark_at = now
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
		_wrong(n)
		return {text = String(row.get("early", "")), last = false}
	lit += 1
	by_hand = lit == cells.size()
	live.fight.break_anchor()
	_show(lit)
	_points()
	return {text = String(row.get("done" if lit == cells.size() else "lit", "")), last = lit == cells.size()}


## A bowl out of its turn: it is heard, and the flame does not stand.
func _wrong(n: int) -> void:
	var v: Variant = live.sd.get(&"host")
	var bank: Variant = (v as Object).get(&"sound_bank") if v is Object and is_instance_valid(v) else null
	if bank is SoundBank and is_instance_valid(bank):
		(bank as SoundBank).play_3d(&"impact_stone", _flames[n].global_position, SoundBank.BUS_SFX, 11, live.slot, 0.4, 3.0, 28.0, "")
	_flames[n].visible = true
	var tw := create_tween()
	tw.tween_property(_flames[n], ^"scale", Vector3(0.7, 0.1, 0.7), 0.9).from(Vector3.ONE * 1.2)
	tw.tween_callback(func() -> void:
		_flames[n].scale = Vector3.ONE
		_flames[n].visible = n < lit)


## Fire flew into the hall: the bowl it struck, if any, as if by the key.
func struck_at(at: Vector3, who: int) -> void:
	for i in range(lit, cells.size()):
		if until >= 0.0 and (live.sd._stand_world(live.slot, cells[i]) + Vector3(0, 0.9, 0)).distance_to(at) < 0.9:
			live.use("bowl:%d" % i, who)
			return


## With the fight's clock. True on the tick his dark runs out by itself.
func tick(now: float) -> bool:
	var g := clampf((_glance_until - now) / GLANCE_S, 0.0, 1.0)
	for i in _carried.size():                 # a blow slid off him: the cold hands flare, all of them, for a moment
		var cold := until >= 0.0 and i >= lit
		var l := _carried[i].get_node(^"Light") as OmniLight3D
		_carried[i].visible = (not cold or i == lit or g > 0.0) and not gone.has(i)
		l.light_color = COLD if cold and g > 0.0 else FIRE
		l.light_energy = 1.6 + (3.0 * g if cold else 0.0)
		l.omni_range = 5.0 if not cold or g > 0.0 else 2.2
	return until >= 0.0 and now >= until


## His dark is over: every bowl burns.
func over() -> void:
	until = -1.0
	gone.clear()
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
	if not _said and live.best.sim_time > _dark_at + 3.0:      # after his own words have been read
		_said = true
		live._say(String(row.get("glance", "")))

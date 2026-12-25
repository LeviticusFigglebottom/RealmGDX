class_name ValleyWeIce
extends Node3D
## Ice on the still water (cloud WE; docs/cloud/we/roads.md): the millpond. The river above and below it runs and stays
## open. Nothing is kept here but how far the ice he stands on has cracked: whether there is ice, and how thick, is the
## weather's own saved ground (WeatherActs), so a save made standing on it opens standing on it.
##   thick enough for a man (ice_bears): a floor he walks on, pale, hard under foot, and it groans while it is young
##   thin (`ice.shows` up to that): it is there to be seen and heard; it cracks under him for `ice.warn_s` and says so,
##   and then goes: he is in cold water beside the hole and can swim and climb out as from any water
## One rule and one voice for all the ice there is (the lead, 24 December): the pond by the weather; in a land of deep winter the slab and the
## thin shelf that are laid out on its river (VoxelOverworld._ice_at); in the country the shore ice drawn on slack water. `kind_at` says
## which. What bears says so once a day; what is thin carries him while it cracks, says so, and goes. Under a foot all of it is glass.
## A horse and a cart go by the ground's own water (HorseTerrain): the ice never carries them.

const NODE_NAME := "ValleyWeIce"
const RADIUS := 17.0
const CELL := 0.5
const THICK := 0.3
const COLD_BATH := 55.0
const SHALLOW_M := 0.5
const HOLE_M := 2.6                 # so wide round where he went in it is open water till it freezes over
const RAFT := Vector3(1.6, 0.25, 1.6)
const PALETTE: Array[Color] = [Color("#9cc8da"), Color("#b8dcea"), Color("#82b2c8")]

var host: Node = null
var floor_body: StaticBody3D = null
var skin: MeshInstance3D = null
var broken_until := -1             # the valley's minute the hole freezes over again
var cracked := 0.0                 # seconds thin ice has been cracking under him
var creaks := 0
var breaks := 0
var last_word := ""
var raft: StaticBody3D = null       # the piece of thin ice under his own feet, wherever thin ice is drawn
var holes: Array = []              # [Vector2, the minute it is closed again]: in thin ice off the pond
var lands_ice := true              # tests: false = the drawn ice of the lands is nobody's, as it was
var _creak_in := 0.0
var _said := -1000000
var _white := -1
var _made_us := 0
var _open_s := 0.0


static func of(p_host: Node) -> ValleyWeIce:
	var _qt := ValleyLife.QB()
	var _qr: ValleyWeIce = of_q96(p_host)
	ValleyLife.QE("valley_we_ice.of", _qt)
	return _qr


static func of_q96(p_host: Node) -> ValleyWeIce:
	var n := p_host.get_node_or_null(NODE_NAME) as ValleyWeIce if p_host != null else null
	if n != null:
		return n
	n = ValleyWeIce.new()
	n.name = NODE_NAME
	n.host = p_host
	p_host.add_child(n)
	n.settle(true)
	return n


static func centre() -> Vector2:
	var _qt := ValleyLife.QB()
	var _qr: Vector2 = centre_q96()
	ValleyLife.QE("valley_we_ice.centre", _qt)
	return _qr


static func centre_q96() -> Vector2:
	return ValleyLandscapeBuilder.MILLPOND_CENTER


static func over_pond(p: Vector3) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = over_pond_q96(p)
	ValleyLife.QE("valley_we_ice.over_pond", _qt)
	return _qr


static func over_pond_q96(p: Vector3) -> bool:
	return Vector2(p.x, p.z).distance_to(centre()) <= RADIUS


func _session() -> ValleySession:
	var _qt := ValleyLife.QB()
	var _qr: ValleySession = _session_q96()
	ValleyLife.QE("valley_we_ice._session", _qt)
	return _qr


func _session_q96() -> ValleySession:
	return host.get(&"session") as ValleySession if host != null and is_instance_valid(host) else null


func _world() -> ValleyWorld:
	var _qt := ValleyLife.QB()
	var _qr: ValleyWorld = _world_q96()
	ValleyLife.QE("valley_we_ice._world", _qt)
	return _qr


func _world_q96() -> ValleyWorld:
	return host.get(&"world") as ValleyWorld if host != null and is_instance_valid(host) else null


static func _num(key: String, d: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _num_q96(key, d)
	ValleyLife.QE("valley_we_ice._num", _qt)
	return _qr


static func _num_q96(key: String, d: float) -> float:
	return float((WeatherActs.rules().get("ice", {}) as Dictionary).get(key, d))


## The land's own ice at `p`, off the weather's pond: "sound", "thin" or "" (open water, or none of it drawn).
func kind_at(p: Vector3) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = kind_at_q96(p)
	ValleyLife.QE("valley_we_ice.kind_at", _qt)
	return _qr


func kind_at_q96(p: Vector3) -> String:
	var w := _world()
	if w == null or not lands_ice or w.in_dungeon(p):
		return ""
	if w.overworld != null and int(w.overworld.stats.get("ice_boxes", 0)) > 0 and ValleyLandscapeBuilder.WORLD_BOUNDS.has_point(Vector2(p.x, p.z)):
		return "sound" if w.overworld.on_ice(Vector3(p.x, w.water_level, p.z)) else ("thin" if w.overworld.thin_ice(p.x, p.z) else "")
	if w.region == null or w.region.look == null or w.region.design == null or ValleyLandscapeBuilder.WORLD_BOUNDS.has_point(Vector2(p.x, p.z)):
		return ""
	var top := w.region.water_y(p.x, p.z)
	if top < -900.0:
		return ""
	var slack := 1.0 - smoothstep(0.25, 0.7, w.river_current(p).length())
	var shore := 1.0 - smoothstep(1.2, 3.4, -float((w.region.design._query_river_info(p.x, p.z) as Vector2).x))
	return "thin" if w.region.look.shore_ice(p.x, top, p.z) * slack * shore > 0.45 else ""


## Water worth falling into: at the very rim he goes through to the bed, and nobody need tell him to swim.
func _deep(p: Vector3, top: float) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _deep_q96(p, top)
	ValleyLife.QE("valley_we_ice._deep", _qt)
	return _qr


func _deep_q96(p: Vector3, top: float) -> bool:
	return top - _world().ground_y_at(p.x, p.z) >= SHALLOW_M


## The top of the water at `p`, as a foot on its ice has it.
func _top_at(p: Vector3) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _top_at_q96(p)
	ValleyLife.QE("valley_we_ice._top_at", _qt)
	return _qr


func _top_at_q96(p: Vector3) -> float:
	var w := _world()
	if ValleyLandscapeBuilder.WORLD_BOUNDS.has_point(Vector2(p.x, p.z)) or w.region == null:
		return w.water_level + 0.02
	return w.region.water_y(p.x, p.z) + 0.02


## In a land of deep winter the mill's bay has the land's own slab: the weather lays no second one over it.
func _slab_there() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _slab_there_q96()
	ValleyLife.QE("valley_we_ice._slab_there", _qt)
	return _qr


func _slab_there_q96() -> bool:
	var w := _world()
	return lands_ice and w != null and w.overworld != null and int(w.overworld.stats.get("ice_boxes", 0)) > 0


## "" no ice, "thin", or "sound" (it bears a man).
static func state(from: Variant) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = state_q96(from)
	ValleyLife.QE("valley_we_ice.state", _qt)
	return _qr


static func state_q96(from: Variant) -> String:
	if WeatherActs.ice_bears(from, &"man"):
		return "sound"
	var ws := WeatherActs.sim_of(from)
	if ws == null or WeatherActs.strength(ws) <= 0.0 or float(ws.ground_ice_bps) / 10000.0 < _num("shows", 0.12):
		return ""
	return "thin"


## Whether he stands on the ice at `p` (his feet at its top), whosever it is.
func carries(p: Vector3) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = carries_q96(p)
	ValleyLife.QE("valley_we_ice.carries", _qt)
	return _qr


func carries_q96(p: Vector3) -> bool:
	if _on_land_ice(p) != "":
		return true
	return is_whole() and over_pond(p) and p.y > _top() - 0.12 and p.y < _top() + 0.5 and _world() != null \
		and is_finite(_world().query_water_y(Vector3(p.x, _top() - 0.3, p.z)))


func _on_land_ice(p: Vector3) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _on_land_ice_q96(p)
	ValleyLife.QE("valley_we_ice._on_land_ice", _qt)
	return _qr


func _on_land_ice_q96(p: Vector3) -> String:
	var k := kind_at(p)
	if k == "" or absf(p.y - _top_at(p)) > 0.3 or k == "thin" and (raft == null or raft.collision_layer == 0):
		return ""
	return k


func is_whole() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = is_whole_q96()
	ValleyLife.QE("valley_we_ice.is_whole", _qt)
	return _qr


func is_whole_q96() -> bool:
	return floor_body != null and floor_body.collision_layer != 0


func _top() -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _top_q96()
	ValleyLife.QE("valley_we_ice._top", _qt)
	return _qr


func _top_q96() -> float:
	var w := _world()
	return (w.water_level if w != null else 0.0) + 0.03


func _physics_process(dt: float) -> void:
	var _qt := ValleyLife.QB()
	_physics_process_q96(dt)
	ValleyLife.QE("valley_we_ice._physics_process", _qt)


func _physics_process_q96(dt: float) -> void:
	if host == null or not bool(host.get(&"_ready_done")):
		return
	settle()
	var a := host.get(&"player_actor") as RigActor
	if a != null and is_instance_valid(a) and _lands(a, dt):
		return
	if a == null or not is_instance_valid(a) or not is_whole() or a.carrier != null or not over_pond(a.global_position) or not carries(a.global_position):
		cracked = 0.0
		return
	_under(a, dt)


## The lands' own ice under him: true when it is that he has to do with, and not the pond.
func _lands(a: RigActor, dt: float) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _lands_q96(a, dt)
	ValleyLife.QE("valley_we_ice._lands", _qt)
	return _qr


func _lands_q96(a: RigActor, dt: float) -> bool:
	var s := _session()
	var now := s.weather_sim.current_tick
	holes = holes.filter(func(h: Array) -> bool: return int(h[1]) > now)
	var p := a.global_position
	var k := kind_at(p) if a.carrier == null else ""
	var next := k
	if a.carrier == null and k == "":                          # the step from the bank onto it
		next = kind_at(p + Vector3(a.velocity.x, 0.0, a.velocity.z) * 0.12)
	var here := Vector2(p.x, p.z)
	var open := holes.any(func(h: Array) -> bool: return (h[0] as Vector2).distance_to(here) < HOLE_M)
	var top := _top_at(p) if next != "" else 0.0
	# A swimmer's feet hang deep under it: he breaks through. (`in_water` is no answer here: where the bank dips a hand under the water before
	# the ice begins, his feet are wet for a frame as it takes him up, and asking it let him fall through what had just carried him.)
	var holds := next == "thin" and not open and p.y > top - 0.15 and p.y < top + 1.0
	_lay(holds, Vector3(p.x, top - RAFT.y * 0.5, p.z))
	if k == "" or absf(p.y - top) > 0.3 or k == "thin" and not holds:
		if k != "":
			cracked = 0.0
		return k != ""
	_creak_in -= dt
	if k == "sound":
		cracked = 0.0
		_say("ice_holds", s)
		return true
	if not a.is_on_floor():
		return true
	if cracked == 0.0:
		_say("ice_thin", s, true)
	_cracks(a, dt)
	if cracked >= _num("warn_s", 2.5):
		holes.append([here, now + int(_num("hole_min", 180.0))])
		_lay(false, Vector3.ZERO)
		if _deep(p, top):
			_goes(a, s)
		else:                                                  # to his shins: wet boots, and a word that is true
			breaks += 1
			cracked = 0.0
			_sound(&"splash", p, -6.0, 1.3)
			s.needs.chill(a.slot, COLD_BATH * 0.3)
			_say("ice_rim", s, true)
	return true


func _lay(on: bool, at: Vector3) -> void:
	var _qt := ValleyLife.QB()
	_lay_q96(on, at)
	ValleyLife.QE("valley_we_ice._lay", _qt)


func _lay_q96(on: bool, at: Vector3) -> void:
	if raft == null:
		if not on:
			return
		raft = StaticBody3D.new()
		raft.name = "ThinIce"
		raft.collision_mask = 0
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = RAFT
		cs.shape = bx
		raft.add_child(cs)
		add_child(raft)
	raft.collision_layer = 1 if on else 0
	if on:
		raft.global_position = at


## The ice as the weather has it now: there, gone, or the hole he made. `at_once`: a journey just opened.
func settle(at_once := false) -> void:
	var _qt := ValleyLife.QB()
	settle_q96(at_once)
	ValleyLife.QE("valley_we_ice.settle", _qt)


func settle_q96(at_once := false) -> void:
	var s := _session()
	var w := _world()
	if s == null or w == null or w.landscape == null:
		return
	var st := state(s) if not _slab_there() else ""
	var hole := s.weather_sim != null and broken_until > s.weather_sim.current_tick
	if st == "" or hole:
		if floor_body != null:
			floor_body.collision_layer = 0
			skin.visible = hole and st != ""
		if st == "":
			broken_until = -1
		return
	var a := host.get(&"player_actor") as RigActor
	var boats := host.get_node_or_null(ValleyWater.NODE_NAME) as ValleyWater
	if boats != null and not boats.aboard.is_empty() and not is_whole():
		return                                   # nor under a boat that is being rowed
	if a != null and is_instance_valid(a) and over_pond(a.global_position) and a.global_position.y < _top() - 0.12 and not is_whole() \
			and is_finite(w.query_water_y(a.global_position)):
		if st != "sound" or not (at_once or _opened()):
			return                               # it does not close over a swimmer's head
		a.global_position.y = _top() + 0.05      # he had stood on it when the journey was saved; the ground's height is the pond's bed
		a.velocity = Vector3.ZERO
	if floor_body == null:
		_make()
	floor_body.collision_layer = 1
	skin.visible = true
	skin.scale = Vector3.ONE
	var white := int(WeatherActs.snow01(s) * 4.0)
	if white != _white:
		_white = white
		(skin.material_override as StandardMaterial3D).albedo_color = Color(1, 1, 1, 0.82 if st == "thin" else 0.95).lerp(Color(1.25, 1.22, 1.18, 1.0), white * 0.2)


## A journey was opened in the same valley: the hole he made in the one before is not in this one.
func on_loaded() -> void:
	var _qt := ValleyLife.QB()
	on_loaded_q96()
	ValleyLife.QE("valley_we_ice.on_loaded", _qt)


func on_loaded_q96() -> void:
	broken_until = -1
	cracked = 0.0
	holes = []
	_said = -1000000
	_open_s = 0.0
	settle(true)


## The first moments after the valley stands (a load puts him where he was).
func _opened() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _opened_q96()
	ValleyLife.QE("valley_we_ice._opened", _qt)
	return _qr


func _opened_q96() -> bool:
	return _open_s < 3.0


func _process(dt: float) -> void:
	var _qt := ValleyLife.QB()
	_process_q96(dt)
	ValleyLife.QE("valley_we_ice._process", _qt)


func _process_q96(dt: float) -> void:
	if host != null and bool(host.get(&"_ready_done")):
		_open_s += dt


func _under(a: RigActor, dt: float) -> void:
	var _qt := ValleyLife.QB()
	_under_q96(a, dt)
	ValleyLife.QE("valley_we_ice._under", _qt)


func _under_q96(a: RigActor, dt: float) -> void:
	var s := _session()
	var thick := float(s.weather_sim.ground_ice_bps) / 10000.0
	var bears := WeatherActs.ice_bears(s, &"man")
	_creak_in -= dt
	if bears:
		cracked = 0.0
		if thick < _num("groans", 0.45) and _creak_in <= 0.0:
			_creak(a, -8.0, 0.8)
			_creak_in = 3.5
		_say("ice_holds", s)
		return
	if cracked == 0.0:
		_say("ice_thin", s, true)
	_cracks(a, dt)
	if cracked >= _num("warn_s", 2.5):
		_break(a, s)


func _cracks(a: RigActor, dt: float) -> void:
	var _qt := ValleyLife.QB()
	_cracks_q96(a, dt)
	ValleyLife.QE("valley_we_ice._cracks", _qt)


func _cracks_q96(a: RigActor, dt: float) -> void:
	cracked += dt
	if _creak_in <= 0.0:
		_creak(a, -2.0 + cracked * 2.0, 1.0 + cracked * 0.1)
		_creak_in = 0.55


## It goes under him: cold water, never a silent end. The hole stays open for some hours.
func _break(a: RigActor, s: ValleySession) -> void:
	var _qt := ValleyLife.QB()
	_break_q96(a, s)
	ValleyLife.QE("valley_we_ice._break", _qt)


func _break_q96(a: RigActor, s: ValleySession) -> void:
	broken_until = s.weather_sim.current_tick + int(_num("hole_min", 180.0))
	floor_body.collision_layer = 0
	_goes(a, s)


func _goes(a: RigActor, s: ValleySession) -> void:
	var _qt := ValleyLife.QB()
	_goes_q96(a, s)
	ValleyLife.QE("valley_we_ice._goes", _qt)


func _goes_q96(a: RigActor, s: ValleySession) -> void:
	breaks += 1
	cracked = 0.0
	_sound(&"splash", a.global_position, 0.0, 1.0)
	_sound(&"clink_glass", a.global_position, -2.0, 0.6)
	s.needs.chill(a.slot, COLD_BATH)
	_say("ice_breaks", s, true)


func _creak(a: RigActor, db: float, pitch: float) -> void:
	var _qt := ValleyLife.QB()
	_creak_q96(a, db, pitch)
	ValleyLife.QE("valley_we_ice._creak", _qt)


func _creak_q96(a: RigActor, db: float, pitch: float) -> void:
	creaks += 1
	_sound(&"clink_glass", a.global_position, db, 0.42 * pitch)
	_sound(&"impact_wood", a.global_position, db - 6.0, 0.55 * pitch)


func _sound(cue: StringName, p: Vector3, db: float, pitch: float) -> void:
	var _qt := ValleyLife.QB()
	_sound_q96(cue, p, db, pitch)
	ValleyLife.QE("valley_we_ice._sound", _qt)


func _sound_q96(cue: StringName, p: Vector3, db: float, pitch: float) -> void:
	var br: Variant = host.get(&"audio_bridge")
	if br is WorldAudioBridge and is_instance_valid(br):
		(br as WorldAudioBridge).on_mount_sound(cue, p, int(host.get(&"local_slot")), db, 30.0, pitch)


func _say(key: String, s: ValleySession, always := false) -> void:
	var _qt := ValleyLife.QB()
	_say_q96(key, s, always)
	ValleyLife.QE("valley_we_ice._say", _qt)


func _say_q96(key: String, s: ValleySession, always := false) -> void:
	if not always and s.weather_sim.current_tick - _said < 1440 and s.weather_sim.current_tick >= _said:
		return
	_said = s.weather_sim.current_tick
	last_word = ValleyRoadTravel.word(key)
	ValleyRoadTravel.of(host)._toast(last_word)


func _make() -> void:
	var _qt := ValleyLife.QB()
	_make_q96()
	ValleyLife.QE("valley_we_ice._make", _qt)


func _make_q96() -> void:
	var t0 := Time.get_ticks_usec()
	var w := _world()
	var c := centre()
	var top := _top()
	floor_body = StaticBody3D.new()
	floor_body.name = "IceFloor"
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = RADIUS
	cyl.height = THICK
	cs.shape = cyl
	floor_body.add_child(cs)
	floor_body.position = Vector3(c.x, top - THICK * 0.5, c.y)
	add_child(floor_body)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var n := int(RADIUS / CELL)
	for i in range(-n, n):
		for j in range(-n, n):
			var x := (float(i) + 0.5) * CELL
			var z := (float(j) + 0.5) * CELL
			if x * x + z * z > RADIUS * RADIUS or w.landscape.sample_grid_height(c.x + x, c.y + z) >= w.water_level + 0.05:
				continue
			var h := absi((i * 73856093) ^ (j * 19349663))
			st.set_color(PALETTE[(h >> 3) % 3].lightened(float((h >> 7) % 5) * 0.03))
			var y := float((h >> 11) % 3) * 0.008
			var x0 := x - CELL * 0.5
			var z0 := z - CELL * 0.5
			for v: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				st.add_vertex(Vector3(x0 + v.x * CELL, y, z0 + v.y * CELL))
	skin = MeshInstance3D.new()
	skin.name = "IceSkin"
	skin.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.16
	m.metallic_specular = 0.7
	skin.material_override = m
	skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	skin.position = Vector3(c.x, top, c.y)
	add_child(skin)
	_made_us = Time.get_ticks_usec() - t0

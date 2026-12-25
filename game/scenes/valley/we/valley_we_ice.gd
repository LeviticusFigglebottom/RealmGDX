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
	var zzt := Time.get_ticks_usec()
	var n := p_host.get_node_or_null(NODE_NAME) as ValleyWeIce if p_host != null else null
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd of:44")
	if n != null:
		return n
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd of:46")
	n = ValleyWeIce.new()
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd of:47")
	n.name = NODE_NAME
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd of:48")
	n.host = p_host
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd of:49")
	p_host.add_child(n)
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd of:50")
	n.settle(true)
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd of:51")
	return n


static func centre() -> Vector2:
	var zzt := Time.get_ticks_usec()
	return ValleyLandscapeBuilder.MILLPOND_CENTER


static func over_pond(p: Vector3) -> bool:
	var zzt := Time.get_ticks_usec()
	return Vector2(p.x, p.z).distance_to(centre()) <= RADIUS


func _session() -> ValleySession:
	var zzt := Time.get_ticks_usec()
	return host.get(&"session") as ValleySession if host != null and is_instance_valid(host) else null


func _world() -> ValleyWorld:
	var zzt := Time.get_ticks_usec()
	return host.get(&"world") as ValleyWorld if host != null and is_instance_valid(host) else null


static func _num(key: String, d: float) -> float:
	var zzt := Time.get_ticks_usec()
	return float((WeatherActs.rules().get("ice", {}) as Dictionary).get(key, d))


## The land's own ice at `p`, off the weather's pond: "sound", "thin" or "" (open water, or none of it drawn).
func kind_at(p: Vector3) -> String:
	var zzt := Time.get_ticks_usec()
	var w := _world()
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd kind_at:77")
	if w == null or not lands_ice or w.in_dungeon(p):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd kind_at:79")
	if w.overworld != null and int(w.overworld.stats.get("ice_boxes", 0)) > 0 and ValleyLandscapeBuilder.WORLD_BOUNDS.has_point(Vector2(p.x, p.z)):
		return "sound" if w.overworld.on_ice(Vector3(p.x, w.water_level, p.z)) else ("thin" if w.overworld.thin_ice(p.x, p.z) else "")
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd kind_at:81")
	if w.region == null or w.region.look == null or w.region.design == null or ValleyLandscapeBuilder.WORLD_BOUNDS.has_point(Vector2(p.x, p.z)):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd kind_at:83")
	var top := w.region.water_y(p.x, p.z)
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd kind_at:84")
	if top < -900.0:
		return ""
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd kind_at:86")
	var slack := 1.0 - smoothstep(0.25, 0.7, w.river_current(p).length())
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd kind_at:87")
	var shore := 1.0 - smoothstep(1.2, 3.4, -float((w.region.design._query_river_info(p.x, p.z) as Vector2).x))
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd kind_at:88")
	return "thin" if w.region.look.shore_ice(p.x, top, p.z) * slack * shore > 0.45 else ""


## Water worth falling into: at the very rim he goes through to the bed, and nobody need tell him to swim.
func _deep(p: Vector3, top: float) -> bool:
	var zzt := Time.get_ticks_usec()
	return top - _world().ground_y_at(p.x, p.z) >= SHALLOW_M


## The top of the water at `p`, as a foot on its ice has it.
func _top_at(p: Vector3) -> float:
	var zzt := Time.get_ticks_usec()
	var w := _world()
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _top_at:99")
	if ValleyLandscapeBuilder.WORLD_BOUNDS.has_point(Vector2(p.x, p.z)) or w.region == null:
		return w.water_level + 0.02
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _top_at:101")
	return w.region.water_y(p.x, p.z) + 0.02


## In a land of deep winter the mill's bay has the land's own slab: the weather lays no second one over it.
func _slab_there() -> bool:
	var zzt := Time.get_ticks_usec()
	var w := _world()
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _slab_there:107")
	return lands_ice and w != null and w.overworld != null and int(w.overworld.stats.get("ice_boxes", 0)) > 0


## "" no ice, "thin", or "sound" (it bears a man).
static func state(from: Variant) -> String:
	var zzt := Time.get_ticks_usec()
	if WeatherActs.ice_bears(from, &"man"):
		return "sound"
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd state:114")
	var ws := WeatherActs.sim_of(from)
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd state:115")
	if ws == null or WeatherActs.strength(ws) <= 0.0 or float(ws.ground_ice_bps) / 10000.0 < _num("shows", 0.12):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd state:117")
	return "thin"


## Whether he stands on the ice at `p` (his feet at its top), whosever it is.
func carries(p: Vector3) -> bool:
	var zzt := Time.get_ticks_usec()
	if _on_land_ice(p) != "":
		return true
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd carries:124")
	return is_whole() and over_pond(p) and p.y > _top() - 0.12 and p.y < _top() + 0.5 and _world() != null \
		and is_finite(_world().query_water_y(Vector3(p.x, _top() - 0.3, p.z)))


func _on_land_ice(p: Vector3) -> String:
	var zzt := Time.get_ticks_usec()
	var k := kind_at(p)
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _on_land_ice:130")
	if k == "" or absf(p.y - _top_at(p)) > 0.3 or k == "thin" and (raft == null or raft.collision_layer == 0):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _on_land_ice:132")
	return k


func is_whole() -> bool:
	var zzt := Time.get_ticks_usec()
	return floor_body != null and floor_body.collision_layer != 0


func _top() -> float:
	var zzt := Time.get_ticks_usec()
	var w := _world()
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _top:141")
	return (w.water_level if w != null else 0.0) + 0.03


func _physics_process(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if host == null or not bool(host.get(&"_ready_done")):
		return
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _physics_process:147")
	settle()
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _physics_process:148")
	var a := host.get(&"player_actor") as RigActor
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _physics_process:149")
	if a != null and is_instance_valid(a) and _lands(a, dt):
		return
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _physics_process:151")
	if a == null or not is_instance_valid(a) or not is_whole() or a.carrier != null or not over_pond(a.global_position) or not carries(a.global_position):
		cracked = 0.0
		return
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _physics_process:154")
	_under(a, dt)


## The lands' own ice under him: true when it is that he has to do with, and not the pond.
func _lands(a: RigActor, dt: float) -> bool:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _lands:160")
	var now := s.weather_sim.current_tick
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _lands:161")
	holes = holes.filter(func(h: Array) -> bool: return int(h[1]) > now)
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _lands:162")
	var p := a.global_position
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _lands:163")
	var k := kind_at(p) if a.carrier == null else ""
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _lands:164")
	var next := k
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _lands:165")
	if a.carrier == null and k == "":                          # the step from the bank onto it
		next = kind_at(p + Vector3(a.velocity.x, 0.0, a.velocity.z) * 0.12)
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _lands:167")
	var here := Vector2(p.x, p.z)
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _lands:168")
	var open := holes.any(func(h: Array) -> bool: return (h[0] as Vector2).distance_to(here) < HOLE_M)
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _lands:169")
	var top := _top_at(p) if next != "" else 0.0
	# A swimmer's feet hang deep under it: he breaks through. (`in_water` is no answer here: where the bank dips a hand under the water before
	# the ice begins, his feet are wet for a frame as it takes him up, and asking it let him fall through what had just carried him.)
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _lands:172")
	var holds := next == "thin" and not open and p.y > top - 0.15 and p.y < top + 1.0
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _lands:173")
	_lay(holds, Vector3(p.x, top - RAFT.y * 0.5, p.z))
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _lands:174")
	if k == "" or absf(p.y - top) > 0.3 or k == "thin" and not holds:
		if k != "":
			cracked = 0.0
		return k != ""
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _lands:178")
	_creak_in -= dt
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _lands:179")
	if k == "sound":
		cracked = 0.0
		_say("ice_holds", s)
		return true
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _lands:183")
	if not a.is_on_floor():
		return true
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _lands:185")
	if cracked == 0.0:
		_say("ice_thin", s, true)
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _lands:187")
	_cracks(a, dt)
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _lands:188")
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
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _lands:199")
	return true


func _lay(on: bool, at: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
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
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _lay:215")
	raft.collision_layer = 1 if on else 0
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _lay:216")
	if on:
		raft.global_position = at


## The ice as the weather has it now: there, gone, or the hole he made. `at_once`: a journey just opened.
func settle(at_once := false) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd settle:223")
	var w := _world()
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd settle:224")
	if s == null or w == null or w.landscape == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd settle:226")
	var st := state(s) if not _slab_there() else ""
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd settle:227")
	var hole := s.weather_sim != null and broken_until > s.weather_sim.current_tick
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd settle:228")
	if st == "" or hole:
		if floor_body != null:
			floor_body.collision_layer = 0
			skin.visible = hole and st != ""
		if st == "":
			broken_until = -1
		return
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd settle:235")
	var a := host.get(&"player_actor") as RigActor
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd settle:236")
	var boats := host.get_node_or_null(ValleyWater.NODE_NAME) as ValleyWater
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd settle:237")
	if boats != null and not boats.aboard.is_empty() and not is_whole():
		return                                   # nor under a boat that is being rowed
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd settle:239")
	if a != null and is_instance_valid(a) and over_pond(a.global_position) and a.global_position.y < _top() - 0.12 and not is_whole() \
			and is_finite(w.query_water_y(a.global_position)):
		if st != "sound" or not (at_once or _opened()):
			return                               # it does not close over a swimmer's head
		a.global_position.y = _top() + 0.05      # he had stood on it when the journey was saved; the ground's height is the pond's bed
		a.velocity = Vector3.ZERO
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd settle:245")
	if floor_body == null:
		_make()
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd settle:247")
	floor_body.collision_layer = 1
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd settle:248")
	skin.visible = true
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd settle:249")
	skin.scale = Vector3.ONE
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd settle:250")
	var white := int(WeatherActs.snow01(s) * 4.0)
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd settle:251")
	if white != _white:
		_white = white
		(skin.material_override as StandardMaterial3D).albedo_color = Color(1, 1, 1, 0.82 if st == "thin" else 0.95).lerp(Color(1.25, 1.22, 1.18, 1.0), white * 0.2)


## A journey was opened in the same valley: the hole he made in the one before is not in this one.
func on_loaded() -> void:
	var zzt := Time.get_ticks_usec()
	broken_until = -1
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd on_loaded:259")
	cracked = 0.0
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd on_loaded:260")
	holes = []
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd on_loaded:261")
	_said = -1000000
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd on_loaded:262")
	_open_s = 0.0
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd on_loaded:263")
	settle(true)


## The first moments after the valley stands (a load puts him where he was).
func _opened() -> bool:
	var zzt := Time.get_ticks_usec()
	return _open_s < 3.0


func _process(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if host != null and bool(host.get(&"_ready_done")):
		_open_s += dt


func _under(a: RigActor, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _under:278")
	var thick := float(s.weather_sim.ground_ice_bps) / 10000.0
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _under:279")
	var bears := WeatherActs.ice_bears(s, &"man")
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _under:280")
	_creak_in -= dt
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _under:281")
	if bears:
		cracked = 0.0
		if thick < _num("groans", 0.45) and _creak_in <= 0.0:
			_creak(a, -8.0, 0.8)
			_creak_in = 3.5
		_say("ice_holds", s)
		return
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _under:288")
	if cracked == 0.0:
		_say("ice_thin", s, true)
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _under:290")
	_cracks(a, dt)
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _under:291")
	if cracked >= _num("warn_s", 2.5):
		_break(a, s)


func _cracks(a: RigActor, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	cracked += dt
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _cracks:297")
	if _creak_in <= 0.0:
		_creak(a, -2.0 + cracked * 2.0, 1.0 + cracked * 0.1)
		_creak_in = 0.55


## It goes under him: cold water, never a silent end. The hole stays open for some hours.
func _break(a: RigActor, s: ValleySession) -> void:
	var zzt := Time.get_ticks_usec()
	broken_until = s.weather_sim.current_tick + int(_num("hole_min", 180.0))
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _break:305")
	floor_body.collision_layer = 0
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _break:306")
	_goes(a, s)


func _goes(a: RigActor, s: ValleySession) -> void:
	var zzt := Time.get_ticks_usec()
	breaks += 1
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _goes:311")
	cracked = 0.0
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _goes:312")
	_sound(&"splash", a.global_position, 0.0, 1.0)
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _goes:313")
	_sound(&"clink_glass", a.global_position, -2.0, 0.6)
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _goes:314")
	s.needs.chill(a.slot, COLD_BATH)
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _goes:315")
	_say("ice_breaks", s, true)


func _creak(a: RigActor, db: float, pitch: float) -> void:
	var zzt := Time.get_ticks_usec()
	creaks += 1
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _creak:320")
	_sound(&"clink_glass", a.global_position, db, 0.42 * pitch)
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _creak:321")
	_sound(&"impact_wood", a.global_position, db - 6.0, 0.55 * pitch)


func _sound(cue: StringName, p: Vector3, db: float, pitch: float) -> void:
	var zzt := Time.get_ticks_usec()
	var br: Variant = host.get(&"audio_bridge")
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _sound:326")
	if br is WorldAudioBridge and is_instance_valid(br):
		(br as WorldAudioBridge).on_mount_sound(cue, p, int(host.get(&"local_slot")), db, 30.0, pitch)


func _say(key: String, s: ValleySession, always := false) -> void:
	var zzt := Time.get_ticks_usec()
	if not always and s.weather_sim.current_tick - _said < 1440 and s.weather_sim.current_tick >= _said:
		return
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _say:333")
	_said = s.weather_sim.current_tick
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _say:334")
	last_word = ValleyRoadTravel.word(key)
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _say:335")
	ValleyRoadTravel.of(host)._toast(last_word)


func _make() -> void:
	var zzt := Time.get_ticks_usec()
	var t0 := Time.get_ticks_usec()
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _make:340")
	var w := _world()
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _make:341")
	var c := centre()
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _make:342")
	var top := _top()
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _make:343")
	floor_body = StaticBody3D.new()
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _make:344")
	floor_body.name = "IceFloor"
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _make:345")
	var cs := CollisionShape3D.new()
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _make:346")
	var cyl := CylinderShape3D.new()
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _make:347")
	cyl.radius = RADIUS
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _make:348")
	cyl.height = THICK
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _make:349")
	cs.shape = cyl
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _make:350")
	floor_body.add_child(cs)
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _make:351")
	floor_body.position = Vector3(c.x, top - THICK * 0.5, c.y)
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _make:352")
	add_child(floor_body)
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _make:353")
	var st := SurfaceTool.new()
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _make:354")
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _make:355")
	st.set_normal(Vector3.UP)
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _make:356")
	var n := int(RADIUS / CELL)
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _make:357")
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
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _make:370")
	skin = MeshInstance3D.new()
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _make:371")
	skin.name = "IceSkin"
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _make:372")
	skin.mesh = st.commit()
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _make:373")
	var m := StandardMaterial3D.new()
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _make:374")
	m.vertex_color_use_as_albedo = true
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _make:375")
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _make:376")
	m.roughness = 0.16
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _make:377")
	m.metallic_specular = 0.7
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _make:378")
	skin.material_override = m
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _make:379")
	skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _make:380")
	skin.position = Vector3(c.x, top, c.y)
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _make:381")
	add_child(skin)
	zzt = LoadTrace.zz(zzt, "valley_we_ice.gd _make:382")
	_made_us = Time.get_ticks_usec() - t0

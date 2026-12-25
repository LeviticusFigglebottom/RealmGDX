class_name ValleyAngling
extends RefCounted
## Lane N (docs/cloud/n/reach/angling.md): fishing with the rod in hand. The line goes out, the float lies on the water;
## now and then it trembles, and once it goes under. The interact key then strikes: in time and the fish is on, too soon
## and the fish is scared, too late and only the worm is gone. When it bites, how often, and what, follows the hour, the
## season, the water and what is left in it (ValleyLand's rules for a cast); the hand on the rod decides the rest. Who does
## not care for it lays a line by the card, as before, and gets fewer.
##
## The run of one cast is pure (plan, press, step); the instance is ValleyLand's (land.angling): while the line is out the
## place's words on the HUD are this cast's own, so the key does what they say. Real seconds, as a hand feels them; the cast
## costs the game minutes any cast does. Data: data/ai/land.json `angling`. Nothing of a cast is saved: a load finds the
## line drawn in. Draws: RealmRng on ValleyLand's stream, by the minute of the cast.

const WAIT := &"wait"
const TREMBLE := &"tremble"
const BITE := &"bite"

var land: ValleyLand = null
var slot := -1                       # -1: no line out
var place_id := ""
var plan: Dictionary = {}
var t := 0.0
var last_end := ""                   # how the last cast ended: "caught" | "early" | "late" | "none" | "left"
var _float: MeshInstance3D = null
var _float_at := Vector3.ZERO
var _heard: StringName = WAIT


func _init(p_land: ValleyLand) -> void:
	var zzt := Time.get_ticks_usec()
	land = p_land


static func cfg() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return ValleyLand.cfg("angling")


# ------------------------------------------------------------------ one cast (pure)

## One cast's course: `trembles` [seconds], `bite` (second it goes under, -1: nothing bites) and `end` (the second the hand
## gives up). `draw`: Callable(salt, lo, hi) -> int in milliseconds.
static func make_plan(bites: bool, window_s: float, draw: Callable) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var c := cfg()
	zzt = LoadTrace.zz(zzt, "valley_angling.gd make_plan:43")
	var w: Array = c["wait_ms"]
	zzt = LoadTrace.zz(zzt, "valley_angling.gd make_plan:44")
	var at := int(draw.call(1, int(w[0]), int(w[1])))
	zzt = LoadTrace.zz(zzt, "valley_angling.gd make_plan:45")
	var out := {"trembles": [], "bite": -1.0, "end": float(c["give_up_s"]), "window": window_s}
	zzt = LoadTrace.zz(zzt, "valley_angling.gd make_plan:46")
	var n := int(draw.call(2, 0, int(c["trembles_max"])))
	zzt = LoadTrace.zz(zzt, "valley_angling.gd make_plan:47")
	for i in n:
		var s := int(draw.call(10 + i, 700, maxi(800, at - 600)))
		(out["trembles"] as Array).append(float(s) / 1000.0)
	zzt = LoadTrace.zz(zzt, "valley_angling.gd make_plan:50")
	(out["trembles"] as Array).sort()
	zzt = LoadTrace.zz(zzt, "valley_angling.gd make_plan:51")
	if bites:
		out["bite"] = float(at) / 1000.0
		out["end"] = float(at) / 1000.0 + window_s
	zzt = LoadTrace.zz(zzt, "valley_angling.gd make_plan:54")
	return out


## What the float does at second `at`.
static func state_at(p: Dictionary, at: float) -> StringName:
	var zzt := Time.get_ticks_usec()
	if float(p["bite"]) >= 0.0 and at >= float(p["bite"]) and at < float(p["bite"]) + float(p["window"]):
		return BITE
	zzt = LoadTrace.zz(zzt, "valley_angling.gd state_at:61")
	for s: float in p["trembles"]:
		if at >= s and at < s + float(cfg()["tremble_s"]):
			return TREMBLE
	zzt = LoadTrace.zz(zzt, "valley_angling.gd state_at:64")
	return WAIT


## How a press at second `at` ends the cast: "caught", "early" (a fish was coming), "none" (nothing was).
static func press_at(p: Dictionary, at: float) -> String:
	var zzt := Time.get_ticks_usec()
	if state_at(p, at) == BITE:
		return "caught"
	zzt = LoadTrace.zz(zzt, "valley_angling.gd press_at:71")
	return "early" if float(p["bite"]) >= 0.0 and at < float(p["bite"]) else "none"


static func window_for(skill: int) -> float:
	var zzt := Time.get_ticks_usec()
	var c := cfg()
	zzt = LoadTrace.zz(zzt, "valley_angling.gd window_for:76")
	return minf(float(c["window_max_s"]), float(c["window_s"]) + float(maxi(0, skill - 1)) * float(c["window_skill_s"]))


# ------------------------------------------------------------------ the instance

func out_for(p_slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return slot >= 0 and slot == p_slot


func words() -> String:
	var zzt := Time.get_ticks_usec()
	return ValleyLand.line({BITE: "angle_strike", TREMBLE: "angle_tremble"}.get(state_at(plan, t), "angle_wait"))


## The line goes out at `p_place` (ValleyLand._choose "rod"). {ok, line}.
func begin(p_slot: int, p_place: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var bar := land.cast_bar(p_slot, p_place)
	zzt = LoadTrace.zz(zzt, "valley_angling.gd begin:92")
	if bar != "":
		return {"ok": false, "line": bar}
	zzt = LoadTrace.zz(zzt, "valley_angling.gd begin:94")
	if not land._work(p_slot, float(ValleyLand.cfg("fishing").get("cast_stamina", 6))):
		return {"ok": false, "line": ValleyLand.line("tired")}
	zzt = LoadTrace.zz(zzt, "valley_angling.gd begin:96")
	slot = p_slot
	zzt = LoadTrace.zz(zzt, "valley_angling.gd begin:97")
	place_id = p_place
	zzt = LoadTrace.zz(zzt, "valley_angling.gd begin:98")
	t = 0.0
	zzt = LoadTrace.zz(zzt, "valley_angling.gd begin:99")
	_heard = WAIT
	zzt = LoadTrace.zz(zzt, "valley_angling.gd begin:100")
	last_end = ""
	zzt = LoadTrace.zz(zzt, "valley_angling.gd begin:101")
	var bites := land.stock(land.stock_key(p_place)) > 0 and land._draw(p_slot, 1, land.rise_chance(p_place))
	zzt = LoadTrace.zz(zzt, "valley_angling.gd begin:102")
	var s := land._session()
	zzt = LoadTrace.zz(zzt, "valley_angling.gd begin:103")
	var skill := int(s.livelihoods.farming_fishing.ensure_slot(p_slot).get("fishing_skill", 1)) if s != null and s.livelihoods != null else 1
	zzt = LoadTrace.zz(zzt, "valley_angling.gd begin:104")
	plan = make_plan(bites, window_for(skill), func(salt: int, lo: int, hi: int) -> int: return land._draw_int(p_slot, 60 + salt, lo, hi))
	zzt = LoadTrace.zz(zzt, "valley_angling.gd begin:105")
	var sooner := ValleyPlaces.felt(land.host, p_slot, "patience")      # cloud Y: a blessing of the wild; it bites sooner, no oftener
	zzt = LoadTrace.zz(zzt, "valley_angling.gd begin:106")
	if sooner < 1.0 and float(plan["bite"]) >= 0.0:
		plan["bite"] = float(plan["bite"]) * sooner
		plan["end"] = float(plan["bite"]) + float(plan["window"])
		plan["trembles"] = (plan["trembles"] as Array).map(func(x: float) -> float: return x * sooner)
	zzt = LoadTrace.zz(zzt, "valley_angling.gd begin:110")
	_show_float()
	zzt = LoadTrace.zz(zzt, "valley_angling.gd begin:111")
	_sound(&"water_surface")
	zzt = LoadTrace.zz(zzt, "valley_angling.gd begin:112")
	return {"ok": true, "angling": true, "line": ValleyLand.line("angle_out")}


## Real time while the line is out; `at` the angler's place.
func step(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if slot < 0:
		return
	zzt = LoadTrace.zz(zzt, "valley_angling.gd step:119")
	var a := land._actor(slot)
	zzt = LoadTrace.zz(zzt, "valley_angling.gd step:120")
	var from := land.place_pos(place_id)
	zzt = LoadTrace.zz(zzt, "valley_angling.gd step:121")
	if a == null or not from.is_finite() or Vector2(a.global_position.x - from.x, a.global_position.z - from.z).length() > float(cfg()["leave_m"]):
		_end("left")
		return
	zzt = LoadTrace.zz(zzt, "valley_angling.gd step:124")
	t += dt
	zzt = LoadTrace.zz(zzt, "valley_angling.gd step:125")
	var now := state_at(plan, t)
	zzt = LoadTrace.zz(zzt, "valley_angling.gd step:126")
	if now != _heard:
		_heard = now
		if now == BITE:
			_sound(&"water_splash")
	zzt = LoadTrace.zz(zzt, "valley_angling.gd step:130")
	_move_float(now)
	zzt = LoadTrace.zz(zzt, "valley_angling.gd step:131")
	if t >= float(plan["end"]):
		_end("late" if float(plan["bite"]) >= 0.0 else "none")


## The interact key while the line is out: the strike.
func press() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return _end(press_at(plan, t))


func _end(how: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sl := slot
	zzt = LoadTrace.zz(zzt, "valley_angling.gd _end:142")
	var pl := place_id
	zzt = LoadTrace.zz(zzt, "valley_angling.gd _end:143")
	slot = -1
	zzt = LoadTrace.zz(zzt, "valley_angling.gd _end:144")
	last_end = how
	zzt = LoadTrace.zz(zzt, "valley_angling.gd _end:145")
	_hide_float()
	zzt = LoadTrace.zz(zzt, "valley_angling.gd _end:146")
	var out := {"ok": true, "caught": 0, "end": how, "line": ValleyLand.line("angle_" + how)}
	zzt = LoadTrace.zz(zzt, "valley_angling.gd _end:147")
	if how == "caught":
		_sound(&"water_splash")
		out = land.land_fish(sl, pl, true)
		out["end"] = how
	zzt = LoadTrace.zz(zzt, "valley_angling.gd _end:151")
	land.pass_time(ValleyLand.minutes_of("cast"))
	zzt = LoadTrace.zz(zzt, "valley_angling.gd _end:152")
	land.last_result = out
	zzt = LoadTrace.zz(zzt, "valley_angling.gd _end:153")
	land.last_line = String(out["line"])
	zzt = LoadTrace.zz(zzt, "valley_angling.gd _end:154")
	land._toast(land.last_line)
	zzt = LoadTrace.zz(zzt, "valley_angling.gd _end:155")
	land.worked.emit(sl, "cast", out)
	zzt = LoadTrace.zz(zzt, "valley_angling.gd _end:156")
	return out


func _sound(cue: StringName) -> void:
	var zzt := Time.get_ticks_usec()
	var b: Variant = land.host.get(&"sound_bank") if land.host != null else null
	zzt = LoadTrace.zz(zzt, "valley_angling.gd _sound:161")
	if b is SoundBank:
		(b as SoundBank).play_3d(cue, _float_at, SoundBank.BUS_SFX, land.now_minutes(), slot)


## The float: where the water is, off the bank before the angler.
func _show_float() -> void:
	var zzt := Time.get_ticks_usec()
	var from := land.place_pos(place_id)
	zzt = LoadTrace.zz(zzt, "valley_angling.gd _show_float:168")
	_float_at = from
	zzt = LoadTrace.zz(zzt, "valley_angling.gd _show_float:169")
	var best := INF
	zzt = LoadTrace.zz(zzt, "valley_angling.gd _show_float:170")
	for k in 16:
		var a := TAU * float(k) / 16.0
		var p := from + Vector3(cos(a), 0.0, sin(a)) * float(cfg()["float_m"])
		var e := land.world.river_edge_at(p.x, p.z)
		if e < best:
			best = e
			_float_at = Vector3(p.x, land.world.water_level_at(p.x, p.z), p.z)
	zzt = LoadTrace.zz(zzt, "valley_angling.gd _show_float:177")
	if not land.visuals or not StandIns.shown():
		return
	zzt = LoadTrace.zz(zzt, "valley_angling.gd _show_float:179")
	if _float == null or not is_instance_valid(_float):
		_float = MeshInstance3D.new()
		_float.name = "AnglersFloat"
		var m := CapsuleMesh.new()
		m.radius = 0.035
		m.height = 0.16
		_float.mesh = m
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.62, 0.13, 0.09)
		mat.roughness = 0.7
		_float.material_override = mat
		land.add_child(_float)
	zzt = LoadTrace.zz(zzt, "valley_angling.gd _show_float:191")
	_float.visible = true
	zzt = LoadTrace.zz(zzt, "valley_angling.gd _show_float:192")
	_float.global_position = _float_at


func _move_float(now: StringName) -> void:
	var zzt := Time.get_ticks_usec()
	if _float == null or not is_instance_valid(_float) or not _float.visible:
		return
	zzt = LoadTrace.zz(zzt, "valley_angling.gd _move_float:198")
	var y := 0.012 * sin(t * 2.1)
	zzt = LoadTrace.zz(zzt, "valley_angling.gd _move_float:199")
	if now == TREMBLE:
		y += 0.03 * sin(t * 34.0)
	elif now == BITE:
		y = -0.14
	zzt = LoadTrace.zz(zzt, "valley_angling.gd _move_float:203")
	_float.global_position = _float_at + Vector3(0.02 * sin(t * 0.9), y, 0.02 * cos(t * 0.7))
	zzt = LoadTrace.zz(zzt, "valley_angling.gd _move_float:204")
	_float.rotation = Vector3(0.25 * sin(t * 1.3), 0.0, 0.2 * cos(t * 1.1))


func _hide_float() -> void:
	var zzt := Time.get_ticks_usec()
	if _float != null and is_instance_valid(_float):
		_float.visible = false

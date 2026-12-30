class_name ThrownWorks
extends Node3D
## What a net and a flask of burning oil do where they come down (Throwing `work`; numbers in weapons.json `net`, `fire`).
##   net     it catches whoever stands beside its way once it is open, comes down over up to `most` foes and stays on them until
##           they are out of it (the foes' own side of it: ValleyCombatEncounters and DungeonBestiary `entangle`, `net_left`).
##           Then it lies there and is the thrower's to take up again. In a miss it lies where it fell.
##   fire    it breaks, is used up, and burns there: whoever stands in it is hurt, foe, friend and thrower; straw, silk and
##           timber take fire by MatterSim's own rules, blamed on him. Water has none of it, and what of a pool lies over the
##           water's edge does not burn; rain on it beats it low, steams and is quicker done with it, the harder the sooner.
## A child of the valley (LivingValley.thrown_works), in the group every missile asks what it meets (projectile_targets).

const MAX_FIRES := 6
const FLAMES := 11
const FOE_ID := 70000                 # a missile's shooter from here on is a foe (FoeThrows): his net is for the hero
const LIES_S := 20.0                  # a foe's net lies about so long

var host: Node = null                 # LivingValley
var nets: Array[Dictionary] = []      # {heap, on: [{foes, id, node, pos}], t}
var fires: Array[Dictionary] = []     # {at, r, left, whole, acc, spec, slot, open_sky, rain, low, node, flames, light, steam}
var _heaps := {}                      # projectile id -> the heap it is in the ledger until it lies somewhere
var _told := {}
var _on_hero: NetCords = null
var _on_hero_t := 0.0


func _ready() -> void:
	add_to_group(DungeonBestiary.PROJECTILE_GROUP)


func expect(projectile_id: int, heap: String) -> void:
	_heaps[projectile_id] = heap


## The world is another now: the nets lie where they were thrown from, the fires are out.
func clear() -> void:
	var gear := _gear()
	for n: Dictionary in nets:
		for o: Dictionary in n.on:
			_free(o.node)
		if gear != null and n.heap != "":
			gear.thrown_dropped(n.heap)
	for id: int in _heaps:
		if gear != null and String(_heaps[id]) != "":
			gear.thrown_dropped(_heaps[id])
	for f: Dictionary in fires:
		_free(f.node)
	nets.clear()
	fires.clear()
	_heaps.clear()


## Everybody there is to be caught or burnt, by the side that keeps them.
func _sides() -> Array:
	var out: Array = []
	if bool(host.get(&"_in_dungeon")):
		var b: Variant = host.call(&"_dungeon_foes")
		if b != null:
			out.append(b)
		return out
	var ce: Variant = host.get(&"combat_encounters")
	if ce != null and is_instance_valid(ce):
		out.append(ce)
	var w: ValleyWorld = host.get(&"world")
	if w != null and is_instance_valid(w) and w.wild_monsters != null and is_instance_valid(w.wild_monsters):
		out.append_array(w.wild_monsters.all())
	return out


# ------------------------------------------------------------------ what a missile asks (projectile_targets)

## A net that has opened catches a foe it passes close by; anything else asks in vain.
func projectile_sweep(from: Vector3, to: Vector3, proj: Object = null) -> Dictionary:
	var p := proj as RangedArrowProjectile
	if p == null or p.shooter_id >= FOE_ID or Throwing.work(p.variant) != &"net" or from.distance_squared_to(to) < 1e-10:
		return {}
	var wide := float((Throwing.data(p.variant)["net"] as Dictionary).get("catch_m", 0.5)) * NetCords.openness(p.flown())
	var best := {}
	for side: Object in _sides():
		for r: Dictionary in side.call(&"work_rows"):
			if bool(r.friend):
				continue
			var feet: Vector3 = r.pos
			var cp := Geometry3D.get_closest_points_between_segments(from, to, feet + Vector3(0.0, 0.1, 0.0), feet + Vector3(0.0, float(r.height), 0.0))
			if cp[0].distance_to(cp[1]) > float(r.radius) + wide or not _clear(cp[0], cp[1]):
				continue
			var t := from.distance_to(cp[0]) / from.distance_to(to)
			if best.is_empty() or t < float(best.t):
				best = {"t": t, "position": cp[0], "normal": (from - to).normalized(), "target_id": String(r.id), "impact_material": "flesh", "is_headshot": false}
	return best


## Every missile's landing is told here too (RangedArrowProjectile._notify_targets).
func register_projectile_hit(info: Dictionary) -> Dictionary:
	match Throwing.work(String(info.get("variant", ""))):
		&"net":
			_net_down(info)
		&"fire":
			_break(info)
	return {"hit": false}


func _took(info: Dictionary) -> String:
	var id := int(info.get("projectile_id", 0))
	var heap := String(_heaps.get(id, ""))
	_heaps.erase(id)
	return heap


# ------------------------------------------------------------------ the net

func _net_down(info: Dictionary) -> void:
	var name := String(info.variant)
	var spec: Dictionary = Throwing.data(name).get("net", {})
	if int(info.get("shooter_id", 0)) >= FOE_ID:
		_net_on_hero(info, spec)
		return
	var heap := _took(info)
	var at: Vector3 = info.position
	var n: Vector3 = info.normal
	var struck := String(info.get("target_id", ""))
	var met: Variant = info.get("collider")
	if struck == "" and met is Node and is_instance_valid(met):
		struck = String((met as Node).get_meta(&"combat_target_id", ""))
	var near: Array[Dictionary] = []
	for side: Object in _sides():
		for r: Dictionary in side.call(&"work_rows"):
			if bool(r.friend):
				continue
			var feet: Vector3 = r.pos
			var gap := maxf(0.0, Vector2(at.x - feet.x, at.z - feet.z).length() - float(r.radius))
			var hit := String(r.id) == struck
			if not hit and (gap > float(spec.get("spread_m", 0.9)) or at.y < feet.y - 0.6 or at.y > feet.y + float(r.height) + 0.8
					or not _clear(at + n * 0.15, feet + Vector3(0.0, float(r.height) * 0.6, 0.0))):
				continue
			near.append({"side": side, "row": r, "gap": -1.0 if hit else gap})
	near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.gap) < float(b.gap))
	var on: Array[Dictionary] = []
	var said := &""
	for c: Dictionary in near.slice(0, int(spec.get("most", 2))):
		var got: Dictionary = (c.side as Object).call(&"entangle", String(c.row.id), spec, int(host.get(&"local_slot")))
		if said == &"" or got.said == &"held":
			said = got.said
		if got.said == &"held":
			var cords := NetCords.new()
			add_child(cords)
			on.append({"foes": c.side, "id": String(c.row.id), "node": cords, "pos": c.row.pos})
	_sound(&"thud_cloth", at)
	if said != &"" and not (said == &"held" and _told.has(said)):
		_told[said] = true
		_say(Throwing.line(name, said))
	if on.is_empty():
		_lay(heap, at + n * 0.15, atan2((info.dir as Vector3).x, (info.dir as Vector3).z))
		return
	nets.append({"heap": heap, "on": on, "t": 0.0})
	_tick_nets(0.0)


## A foe's net: it holds the hero when it comes down on him, by what he does against it (RigActor.net_t); else it lies there.
func _net_on_hero(info: Dictionary, spec: Dictionary) -> void:
	var at: Vector3 = info.position
	_sound(&"thud_cloth", at)
	var hero: RigActor = host.get(&"player_actor")
	if hero != null and is_instance_valid(hero) and not hero.is_down() and not hero.fsm.invulnerable() and hero.net_t <= 0.0:
		var feet := hero.global_position
		if Vector2(at.x - feet.x, at.z - feet.z).length() <= float(spec.get("spread_m", 0.9)) and at.y > feet.y - 0.6 and at.y < feet.y + 2.6:
			hero.net_t = float(spec.get("hero_s", 3.0))
			_on_hero_t = 0.0
			_say(Throwing.line(String(info.variant), "on_you"))
			return
	_lies(_floor(at + (info.normal as Vector3) * 0.15))


func _lies(at: Vector3) -> void:
	var cords := NetCords.new()
	add_child(cords)
	cords.global_position = at + Vector3(0.0, 0.02, 0.0)
	cords.lie(int(at.x * 100.0) + int(at.z * 10.0))
	get_tree().create_timer(LIES_S).timeout.connect(cords.queue_free)


func _tick_hero(dt: float) -> void:
	var hero: RigActor = host.get(&"player_actor")
	var held := hero != null and is_instance_valid(hero) and hero.net_t > 0.0 and not hero.is_down()
	if not held:
		if _on_hero != null:
			_free(_on_hero)
			_on_hero = null
			if hero != null and is_instance_valid(hero):
				_lies(hero.global_position)
		return
	if _on_hero == null:
		_on_hero = NetCords.new()
		add_child(_on_hero)
	_on_hero_t += dt
	_on_hero.global_position = hero.global_position
	_on_hero.drape(1.72, 0.34, _on_hero_t)


func _tick_nets(dt: float) -> void:
	for i in range(nets.size() - 1, -1, -1):
		var n := nets[i]
		n.t = float(n.t) + dt
		var on: Array = n.on
		var last: Vector3 = (on[0] as Dictionary).pos
		for k in range(on.size() - 1, -1, -1):
			var o: Dictionary = on[k]
			var side: Variant = o.foes
			var row := {}
			if is_instance_valid(side) and float((side as Object).call(&"net_left", o.id)) > 0.0:
				for r: Dictionary in (side as Object).call(&"work_rows"):
					if String(r.id) == o.id:
						row = r
			if row.is_empty():                      # he is out of it, or dead in it
				last = o.pos
				_free(o.node)
				on.remove_at(k)
				continue
			o.pos = row.pos
			var cords := o.node as NetCords
			cords.global_position = row.pos
			cords.drape(float(row.height), float(row.radius), float(n.t))
		if on.is_empty():
			nets.remove_at(i)
			_lay(n.heap, last + Vector3(0.0, 0.4, 0.0), float(n.t))


## On the ground below `p`, his to take up.
func _lay(heap: String, p: Vector3, yaw: float) -> void:
	var gear := _gear()
	if gear != null and heap != "":
		gear.thrown_rests(heap, _floor(p) + Vector3(0.0, 0.02, 0.0), Basis(Vector3.UP, yaw), false)


# ------------------------------------------------------------------ the flask

func _break(info: Dictionary) -> void:
	var name := String(info.variant)
	var spec: Dictionary = Throwing.data(name).get("fire", {})
	var gear := _gear()
	var heap := _took(info)
	if gear != null and heap != "":
		gear.thrown_spent(heap)
	var hit: Vector3 = info.position
	var at := _floor(hit + (info.normal as Vector3) * 0.15)
	_sound(&"clink_glass", hit)
	var wy := _water(at)
	if wy > at.y + 0.02:
		_look("water", Vector3(at.x, wy, at.z))
		_say(Throwing.line(name, "wet"))
		return
	_look("heat", at)
	var slot := int(host.get(&"local_slot")) if int(info.get("shooter_id", 0)) < FOE_ID else -1
	var ops: Array = spec.get("ops", [])
	if slot < 0:
		pass                                     # a foe's fire takes no house: nobody is to blame for it but he
	elif bool(host.get(&"_in_dungeon")):
		for side: Object in _sides():
			side.call(&"spill", at, Throwing.weapon_id(name), ops, slot)
	else:
		(host.call(&"_valley_spells") as ValleySpellCaster).spill(slot, Throwing.weapon_id(name),
			{"ops": ops, "act_tag": "throw.fire", "substance": "heat", "legality_class": "harmful"}, at)
	while fires.size() >= MAX_FIRES:
		_free(fires[0].node)
		fires.remove_at(0)
	var f := {"at": at, "name": name, "r": float(spec.get("radius_m", 1.2)), "left": float(spec.get("burn_s", 6.0)), "acc": float(spec.get("every_s", 0.5)) * 0.5,
		"spec": spec, "slot": slot, "open_sky": not bool(host.get(&"_in_dungeon")) and _overhead(at).is_empty(), "rain": 0.0, "low": 0.0}
	_kindle(f)
	fires.append(f)


## How hard it rains, 0..1, by the weather the needs read (LivingValley._process, ValleyNeeds); 0 when it does not.
func rain() -> float:
	var s: ValleySession = host.get(&"session")
	if s == null or s.weather_sim == null or not (String(s.weather_sim.weather_state) in ["rain", "storm"]):
		return 0.0
	return clampf(float(s.weather_sim.precipitation_bps) / 10000.0, 0.01, 1.0)


func _tick_fires(dt: float) -> void:
	for i in range(fires.size() - 1, -1, -1):
		var f := fires[i]
		var spec: Dictionary = f.spec
		var wet := rain() if bool(f.open_sky) else 0.0
		if wet > 0.0 and float(f.rain) <= 0.0:
			_sound(&"matter_quench_steam", f.at)
		f.rain = wet
		f.low = move_toward(float(f.low), 1.0 if wet > 0.0 else 0.0, dt * 3.0)
		f.left = float(f.left) - dt * (lerpf(float(spec.get("rain_rate", 2.0)), float(spec.get("downpour_rate", 3.0)), wet) if wet > 0.0 else 1.0)
		if float(f.left) <= 0.0:
			_free(f.node)
			fires.remove_at(i)
			continue
		_flicker(f)
		f.acc = float(f.acc) + dt
		if float(f.acc) < float(spec.get("every_s", 0.5)):
			continue
		f.acc = 0.0
		_scorch(f, float(spec.get("hurt", 5.0)))


func _in(f: Dictionary, feet: Vector3, radius: float) -> bool:
	var at: Vector3 = f.at
	return Vector2(feet.x - at.x, feet.z - at.z).length() <= float(f.r) + radius and feet.y > at.y - 0.6 and feet.y < at.y + 0.9 \
			and _water(feet) <= feet.y + 0.02


func _scorch(f: Dictionary, hurt: float) -> void:
	for side: Object in _sides():
		for r: Dictionary in side.call(&"work_rows"):
			if _in(f, r.pos, float(r.radius) * 0.5):
				side.call(&"burn", String(r.id), hurt, int(f.slot))
		if side is DungeonBestiary:
			(side as DungeonBestiary).burn_bones(f.at, float(f.r), int(f.slot))
	# He who threw it, and those who fight for him: as every fire on a floor does, it hurts and never takes the last breath.
	var hero: RigActor = host.get(&"player_actor")
	if hero != null and is_instance_valid(hero) and hero.vitals != null and not hero.is_down() and not bool(host.call(&"card_hold")) and _in(f, hero.global_position, 0.2):
		hero.vitals.hp = maxf(minf(1.0, hero.vitals.hp), hero.vitals.hp - hurt)
		if not bool(f.get("told", false)):              # with his eyes on the foe he does not see what burns at his feet
			f["told"] = true
			_say(Throwing.line(String(f.name), "on_you"))
		if hero.anim != null:
			hero.anim.hit_react(Vector3(0.0, 0.0, -0.1), 0.2)
		host.set(&"_hud_last_sig", "")
	if bool(host.get(&"_in_dungeon")):
		return
	var ce: ValleyCombatEncounters = host.get(&"combat_encounters")
	var k := ce.friendly_fire_mult() if ce != null and is_instance_valid(ce) else 0.0
	for row: Dictionary in ValleyWarBand.of(host).encounter_rows():
		var a := row.actor as RigActor
		if k > 0.0 and a != null and a.vitals != null and not a.is_down() and _in(f, a.global_position, 0.2):
			a.vitals.hp = maxf(minf(1.0, a.vitals.hp), a.vitals.hp - hurt * k)


func _kindle(f: Dictionary) -> void:
	var node := Node3D.new()
	node.name = "BurningOil"
	add_child(node)
	node.global_position = f.at
	var field := VoxelFlameField.new()
	node.add_child(field)
	var flames: Array[VoxelFlame] = []
	for i in FLAMES:
		var a := float(i) * 2.39996
		var r := float(f.r) * 0.92 * sqrt((float(i) + 0.3) / FLAMES)
		var fl := VoxelFlame.new()
		fl.field = field
		fl.size = 1.5 - 0.8 * r / float(f.r)
		var spot := (f.at as Vector3) + Vector3(cos(a) * r, 0.0, sin(a) * r)
		var ground := _ray(spot + Vector3(0.0, 0.5, 0.0), spot - Vector3(0.0, 1.0, 0.0))
		if not ground.is_empty():
			spot.y = (ground.position as Vector3).y
		if _water(spot) > spot.y + 0.02:             # this much of the oil is on water
			fl.free()
			continue
		fl.position = spot - (f.at as Vector3)
		node.add_child(fl)
		flames.append(fl)
	var li := OmniLight3D.new()
	li.light_color = Color(1.0, 0.55, 0.22)
	li.omni_range = 7.0
	li.omni_attenuation = 1.4
	li.shadow_enabled = false
	li.position = Vector3(0.0, 0.7, 0.0)
	node.add_child(li)
	var steam := _steam(float(f.r))
	node.add_child(steam)
	f.left = float(f.left) * float(flames.size()) / FLAMES
	f["node"] = node
	f["flames"] = flames
	f["light"] = li
	f["steam"] = steam
	f["whole"] = float(f.left)
	_flicker(f)


## What rises from it while rain falls into it: pale cubes.
static func _steam(r: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = "Steam"
	p.amount = 26
	p.lifetime = 1.3
	p.emitting = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-2.0, -0.5, -2.0), Vector3(4.0, 4.0, 4.0))
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * 0.05
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.72, 0.74, 0.77)
	m.roughness = 1.0
	cube.material = m
	p.draw_pass_1 = cube
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(r * 0.7, 0.05, r * 0.7)
	pm.direction = Vector3.UP
	pm.spread = 16.0
	pm.initial_velocity_min = 0.6
	pm.initial_velocity_max = 1.3
	pm.gravity = Vector3(0.0, 0.2, 0.0)
	pm.scale_min = 0.5
	pm.scale_max = 1.3
	p.process_material = pm
	return p


## It dies from the rim inward, and its light with it; under rain it burns low and steams.
func _flicker(f: Dictionary) -> void:
	var u := clampf(float(f.left) / maxf(float(f.whole) * 0.45, 0.1), 0.0, 1.0)
	var flames: Array = f.flames
	for i in flames.size():
		var fl := flames[i] as VoxelFlame
		fl.visible = float(i) < u * flames.size()
		var k := Vector3.ONE * lerpf(1.0, 0.62, float(f.low))
		if fl.scale != k:
			fl.scale = k
	(f.steam as GPUParticles3D).emitting = float(f.rain) > 0.0
	(f.light as OmniLight3D).light_energy = (1.7 + 0.35 * sin(float(f.left) * 23.0) + 0.2 * sin(float(f.left) * 9.0)) * u * lerpf(1.0, 0.6, float(f.low))


# ------------------------------------------------------------------ the ground, the sky, the ear

func _process(dt: float) -> void:
	if host == null or not is_instance_valid(host) or float(host.get(&"_hitstop_t")) > 0.0:
		return
	_tick_hero(dt)
	if not nets.is_empty():
		_tick_nets(dt)
	if not fires.is_empty():
		_tick_fires(dt)


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	q.exclude = host.call(&"_player_shot_exclude")
	return RangedArrowProjectile.shot_ray(get_world_3d().direct_space_state, q)


func _clear(a: Vector3, b: Vector3) -> bool:
	return a.distance_squared_to(b) < 0.0025 or _ray(a, b).is_empty()


func _floor(p: Vector3) -> Vector3:
	var hit := _ray(p + Vector3(0.0, 0.1, 0.0), p - Vector3(0.0, 8.0, 0.0))
	return hit.position if not hit.is_empty() else p


## What keeps the rain off that place; {} under the open sky. (Leaves do not: shots pass them, _ray does too.)
func _overhead(p: Vector3) -> Dictionary:
	return _ray(p + Vector3(0.0, 0.3, 0.0), p + Vector3(0.0, 24.0, 0.0))


## How high the water stands at that place; -INF where there is none.
func _water(p: Vector3) -> float:
	var w: ValleyWorld = host.get(&"world")
	return w.query_water_y(p) if w != null and is_instance_valid(w) else -INF


func _gear() -> ValleyGear:
	var g: Variant = host.get(&"valley_gear")
	return g as ValleyGear if g != null and is_instance_valid(g) else null


func _look(school: String, at: Vector3) -> void:
	(host.call(&"spell_form_vfx") as SpellFormVfx).play(school, "touch", at + Vector3(0.0, 0.3, 0.0), at, {"scale": 1.4})
	var ab: Variant = host.get(&"audio_bridge")
	if ab != null and is_instance_valid(ab):
		(ab as WorldAudioBridge).on_spell_event(school, "impact", at, int(host.get(&"local_slot")))


func _sound(cue: StringName, at: Vector3) -> void:
	var ab: Variant = host.get(&"audio_bridge")
	if ab != null and is_instance_valid(ab):
		(ab as WorldAudioBridge).play_layer(cue, at, int(host.get(&"local_slot")))


func _say(text: String) -> void:
	var hud: Variant = host.get(&"hud")
	if text != "" and hud != null and is_instance_valid(hud):
		(hud as Object).call(&"show_toast", text)


func _free(n: Variant) -> void:
	if n is Node and is_instance_valid(n):
		(n as Node).queue_free()

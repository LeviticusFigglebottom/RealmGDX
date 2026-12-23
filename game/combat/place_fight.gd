class_name PlaceFight
extends Node
## The hero's side of the place in a fight (PlaceDanger), and what the foes' side asks of the world: the water, the fires on
## the floor, the set traps. It tells him when he is about to be driven into something, hurts him by the height when he is
## driven off an edge, and sees that nobody stays at the foot of one with no way on. A child of the valley (place_fight()).

var host: Node = null                 # LivingValley
var driven := {}                      # {kind, from, left, low}: he has been pushed and has not come to rest
var last := {}                        # what happened last (tests, films): {ev, ...}
var _stuck := 0.0


func serve(foes: Object) -> void:
	var p := foes.get(&"place") as PlaceDanger
	if p == null:
		return
	p.water_fn = _water
	p.fires_fn = _fires
	if foes is DungeonBestiary and not (foes is WildBestiary):
		p.load_fn = _load_at
		p.spring_fn = _spring
	if not foes.is_connected(&"drives", _on_drives):
		foes.connect(&"drives", _on_drives)
		foes.connect(&"went_over", _on_went_over)


## The world is another now, or he stands somewhere else.
func clear() -> void:
	driven = {}
	_stuck = 0.0


func _world() -> ValleyWorld:
	var w: Variant = host.get(&"world")
	return w as ValleyWorld if w != null and is_instance_valid(w) else null


func _water(p: Vector3) -> float:
	var w := _world()
	return w.query_water_y(p) if w != null else -INF


func _fires() -> Array:
	var tw: Variant = host.get(&"_thrown_works")
	return (tw as ThrownWorks).fires if tw != null and is_instance_valid(tw) else []


func _load_at(p: Vector3) -> Dictionary:
	var w := _world()
	var slot := int(host.call(&"site_dungeon_slot_here"))
	return w.site_dungeons.trap_underfoot(slot, p) if w != null and slot >= 0 else {}


## A foe was pushed onto the plate: it goes off once, as under the hero's own foot, and hurts him if he stands there too.
func _spring(l: Dictionary) -> bool:
	var w := _world()
	var slot := int(host.call(&"site_dungeon_slot_here"))
	if w == null or slot < 0 or not bool(w.site_dungeons.use_point(slot, String(l.id), int(host.get(&"local_slot"))).ok):
		return false
	var row: Array = LivingValley.SITE_TRAPS.get(String(l.trap), LivingValley.SITE_TRAPS["falling_stone"])
	host.call(&"_trap_goes_off", row, l.pos)
	var hero := _hero()
	if hero != null and hero.global_position.distance_to(l.pos) < float(PlaceDanger.kind_row("load").get("r", 1.3)):
		hero.vitals.hp = maxf(minf(1.0, hero.vitals.hp), hero.vitals.hp - float(row[0]))
		hero.anim.hit_react(Vector3(0.0, 0.0, -0.2), 0.35)
		host.set(&"_hud_last_sig", "")
	return true


func _hero() -> RigActor:
	var a: Variant = host.get(&"player_actor")
	return a as RigActor if a != null and is_instance_valid(a) and (a as RigActor).vitals != null and not (a as RigActor).is_down() else null


func _on_drives(id: String, who: String, kind: String) -> void:
	last = {"ev": "drives", "id": id, "kind": kind}
	_tell(PlaceDanger.word("drive_" + kind, who))


func _on_went_over(id: String, who: String, d: Dictionary, _slot: int) -> void:
	last = {"ev": "went_over", "id": id, "kind": String(d.kind), "dead": bool(d.dead), "strong": bool(d.strong)}
	_tell(PlaceDanger.word("strong" if bool(d.strong) else String(d.kind), who))
	var at: Vector3 = d.at
	match String(d.kind):
		"water":
			_sound(&"water_splash", at)
			_look("water", at + Vector3(0.0, float(d.get("deep", 1.0)), 0.0))
		"lava", "fire":
			_look("heat", at)
		"edge":
			if not bool(d.strong):
				await get_tree().create_timer(sqrt(2.0 * float(d.drop) / 12.0) + 0.1).timeout
				if is_inside_tree():
					_sound(&"thud_cloth", at)
					_look("earth", at)


## A foe's shove has gone home: if he goes over, or in, it was driven.
func hero_driven(d: Dictionary) -> void:
	var a := _hero()
	if a != null and not d.is_empty():
		driven = {"kind": String(d.kind), "from": a.global_position, "left": PlaceDanger.num("hero", "for_s", 3.0), "low": a.global_position.y}


func _physics_process(dt: float) -> void:
	if host == null or not is_instance_valid(host) or not bool(host.get(&"_ready_done")):
		return
	var a := _hero()
	if a == null or a.carrier != null or bool(host.call(&"card_hold")):
		driven = {}
		_stuck = 0.0
		return
	if not driven.is_empty():
		_fall(a, dt)
	_see_him_out(a, dt)


func _fall(a: RigActor, dt: float) -> void:
	driven.left = float(driven.left) - dt
	var drop := float((driven.from as Vector3).y) - a.global_position.y
	if a.in_water or a.is_swimming:
		last = {"ev": "hero_in", "kind": "water"}
		driven = {}
	elif a.is_on_floor() and drop >= PlaceDanger.num("read", "edge_m", 1.5):
		var hurt := a.vitals.max_hp * hero_share(drop)
		driven = {}
		last = {"ev": "hero_fell", "kind": "edge", "drop": drop, "hurt": hurt}
		# (from behind, so that no raised guard stops the ground)
		a.receive_hit({attacker = null, attacker_id = 0, target = a, target_id = a.actor_id, zone = &"leg", bone = &"", point = a.global_position,
			local_point = Vector3.ZERO, zone_gap = 0.0, from = a.global_position, dir = Vector3.DOWN, push = a.global_transform.basis.z, swing = &"overhead",
			heavy = true, family = &"", kind = &"fall", style = &"simple", stance = &"guard", from_back = true, damage = hurt, dtype = "crush", knock = 0.0,
			guard_break = false, poise = 60.0, riposte = false, clip_t = 0.0, attack_id = "fall"})
		_sound(&"thud_cloth", a.global_position)
		_tell(PlaceDanger.word("hero_edge"))
		host.set(&"_hud_last_sig", "")
	elif float(driven.left) <= 0.0 and a.is_on_floor():
		driven = {}


static func hero_share(drop: float) -> float:
	return clampf(drop * PlaceDanger.num("hero", "per_m", 0.13), PlaceDanger.num("hero", "least", 0.12), PlaceDanger.num("hero", "most", 0.9))


## Under ground, below an edge, where no way of the level goes: after stuck_s he is up again.
func _see_him_out(a: RigActor, dt: float) -> void:
	var best: DungeonBestiary = host.call(&"_dungeon_foes") if bool(host.get(&"_in_dungeon")) else null
	if best == null or not a.is_on_floor() or a.in_water:
		_stuck = 0.0 if best == null or a.is_on_floor() else _stuck
		return
	if best.on_a_way(a.global_position):
		_stuck = 0.0
		return
	_stuck += dt
	if _stuck < PlaceDanger.num("hero", "stuck_s", 8.0):
		return
	_stuck = 0.0
	var up := best.way_above(a.global_position)
	if up.is_finite():
		last = {"ev": "hero_out", "at": up}
		_world().teleport_player(a, up + Vector3(0.0, 0.1, 0.0))
		_tell(PlaceDanger.word("stuck"))


func _tell(text: String) -> void:
	var hud: Variant = host.get(&"hud")
	if text != "" and hud != null and is_instance_valid(hud):
		(hud as Object).call(&"show_toast", text)


func _look(school: String, at: Vector3) -> void:
	(host.call(&"spell_form_vfx") as SpellFormVfx).play(school, "touch", at + Vector3(0.0, 0.3, 0.0), at, {"scale": 1.6})


func _sound(cue: StringName, at: Vector3) -> void:
	var ab: Variant = host.get(&"audio_bridge")
	if ab != null and is_instance_valid(ab):
		(ab as WorldAudioBridge).play_layer(cue, at, int(host.get(&"local_slot")))

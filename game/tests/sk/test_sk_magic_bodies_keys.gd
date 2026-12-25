extends SceneTree
## Cloud SK magic, part bodies (docs/cloud/sk/MAGIC.md): what each school does to a body, each proven at its consumer with
## the rule and without it. No valley boot: a small host stands in for LivingValley; the bodies are real (a barrow's
## DungeonBestiary, ValleyCombatEncounters with foe records put in by hand, a RigActor hero), and so are the spell caster,
## the bridge and SpellField. The live path from New Journey is test_sk_magic_bodies.gd.
##   BK1  the fan strikes all in front of him, none behind, no friend, no neutral; the armour is the host's own
##   BK2  heat burns on after the hit; a wet body does not take fire
##   BK3  cold slows (the walk of a dungeon's body); wet and cold is frozen fast, dry and cold is not
##   BK4  charge leaps to the near second body, further from a wet one, never to a friend
##   BK5  water shoves, soaks, and puts a burning body out
##   BK6  earth breaks poise where heat does not, and holds it low
##   BK7  rot eats armour (the next blow bites deeper), weakens the arm, takes its bite of the caster and never the last point
##   BK8  sanctity: the dead take far more than the living, recoil, and do not rise; bones it touches stay down
##   BK9  sanctity mends, hushes Will, and is refused before any Will is paid to a hand that used rot today
##   BK10 a written bolt strikes the first body and is stopped by a wall; a wave goes through bodies; a touch takes one
##   BK11 a rune waits for the first hostile foot, not its caster's or a friend's, and goes off once
##   BK12 a ward turns an arrow at the hero's body and is worn by it; one that does not cross the ward lands whole
##   BK13 a stone ward is a wall and keeps feet out; a hallowed one keeps the dead out and lets the living through
##   BK14 runes and wards on open ground are saved and loaded with the bridge, their clocks run, they run out
##   BK15 an aura pulses about its caster and ends
##   BK16 a known bolt lays its school's status and deals nothing twice
##   BK18 iron draws the storm: ten Storm bolts at a man in mail and at one in leather, the known and a written one
##   BK22 one of two players under the loading card holds nobody else's spells; both of them: all stand still
##   BK17 two players of two slots in one field: each one's spell leaves his own body, bites him, mends him, is told as
##        his, and his ward turns an arrow at the other's body too (the walked valley seats one: test_sk_magic_seat)
##   BK19 rain is water: under the open sky fire takes no hold, cold freezes and charge leaps far with nobody soaked by a
##        spell; not under a roof, not in a drizzle, not in fine weather
##   BK20 a burn holds longer in iron, storm bites deeper there and fire does not; soft
##        stuff stays wet longer and drags
##   BK21 a foe's spell asks the hero's body the same: charge hurts and jolts more in a wet mail shirt, fire takes no hold on a
##        soaked one, and a school water and metal say nothing of lands as it was
## Planted faults: SK_MAGIC_FAULT=<paths under "bodies" in data/magic/walked.json, comma between> takes those rules out
## before the run; the gate named here must then fail: shapes.cone.reach_m BK1, statuses.burning.raw BK2, statuses.frozen.s
## BK3, schools.charge.leap_wet_m BK4, schools.water.shove_m BK5, schools.earth.poise BK6, schools.rot.bite_hp BK7,
## schools.sanctity.hurt_dead BK8, schools.sanctity.hush_s BK9, shapes.bolt.reach_m BK10, shapes.rune.reach_m BK11,
## turns.else BK12, turns.solid BK13, shapes.rune.keep BK14, shapes.aura.reach_m BK15, schools.charge.leap_m BK16, rain.states BK19, statuses.burning.metal_lasts
## or statuses.wet.soft_lasts BK20, rain.soaked_from BK21. BK17 fails with SpellField._bind_judge asking the local seat's body alone.
## Run: godot --headless --path game --script res://tests/sk/test_sk_magic_bodies_keys.gd

const Rig := preload("res://world/dungeons/tests/ws8b_barrow_rig.gd")

var checks := 0
var fails := 0


class FakeSession:
	extends RefCounted
	var game_session: GameSession = null
	var m9_spell_bridge: ValleyM9SpellBridge = null
	var active_settlement_id := 0
	var chronicle: Object = null
	var weather_sim: WeatherClimateSim = null
	var needs: NeedsSim = null
	var m9_world: RefCounted = null


class CardWorld:
	extends RefCounted
	var held: Array = []

	func is_held(a: Node3D) -> bool:
		return a in held


class FakeLv:
	extends Node3D
	var session: FakeSession = null
	var local_slot := 0
	var player_actor: RigActor = null
	var combat_encounters: ValleyCombatEncounters = null
	var _spells: ValleySpellCaster = null
	var _in_dungeon := false
	var below: DungeonBestiary = null

	var seats: Dictionary = {}           # slot -> RigActor, when more than one sits here
	var world: Object = null             # who is held under the loading card (BK22)

	func _dungeon_foes() -> DungeonBestiary:
		return below

	func fight_actor(slot: int) -> RigActor:
		return seats.get(slot, player_actor)


var lv: FakeLv
var field: SpellField
var enc: ValleyCombatEncounters
var best: DungeonBestiary
var hero: RigActor
var reach: Dictionary
var _n := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _fault() -> void:
	for path: String in OS.get_environment("SK_MAGIC_FAULT").split(",", false):
		var d := SpellField.rules()
		var parts := path.split(".")
		for i in parts.size() - 1:
			d = d.get(parts[i], {})
		print("planted fault: %s taken out (%s)" % [path, d.erase(parts[parts.size() - 1])])


## Runs `fn` with one rule of the block taken out.
func _without(section: String, id: String, key: String, fn: Callable) -> Variant:
	var d: Dictionary = (SpellField.rules()[section] as Dictionary)[id]
	var had: Variant = d.get(key, null)
	d.erase(key)
	var r: Variant = fn.call()
	if had != null:
		d[key] = had
	return r


## A foe record in the valley's encounters (the shape test_sk_might_keys uses), the last ones cleared.
func _foe(pos: Vector3, extra: Dictionary = {}) -> Dictionary:
	_n += 1
	var id := "magic_foe_%d" % _n
	var f := {"id": id, "display_name": "Foe", "kind": "wolf", "hostile": true, "alive": true, "present": true,
		"hp": 500.0, "max_hp": 500.0, "poise": 50.0, "max_poise": 50.0, "armor_dr": 0.0, "blocking": false,
		"pos": pos, "radius": 0.45, "height": 1.6, "head_y": 1.4, "state": "idle", "stagger_t": 0.0,
		"loot_dropped": true, "hits_taken": 0, "aggro": true}
	f.merge(extra, true)
	enc._wolves.append(f)
	enc._targets_by_id[id] = f
	return f


func _field() -> void:
	enc._wolves.clear()
	enc._targets_by_id.clear()
	field._st.clear()
	field._flights.clear()
	field._auras.clear()
	lv._in_dungeon = false
	hero.global_position = Vector3(500.0, 0.0, 500.0)
	hero.rotation.y = PI
	hero.vitals.hp = hero.vitals.max_hp


static func _spell(school: String, form: String) -> Dictionary:
	return {"ok": true, "substance": school, "form": form, "modifiers": [], "intensity_mult": 1.0, "lifetime_mult": 1.0, "will_cost": 5}


## Casts from the hero toward -Z (or `aim`), as LivingValley's own cast does.
func _cast(school: String, form: String, aim := Vector3(0.0, 1.0, -4.0), extra: Dictionary = {}) -> Dictionary:
	var r := _spell(school, form)
	r.merge(extra, true)
	var at := hero.global_position
	var from := at + Vector3(0.0, 1.3, -0.5)
	var to := at + aim
	if form in ["wave", "rune", "ward"]:
		from = at + Vector3(0.0, 0.0, -0.6 if form == "wave" else 0.0)
		to.y = at.y
	elif form == "aura":
		to = at
	var res := field.strike(lv.local_slot, r, from, to)
	if form in ["bolt", "wave"]:
		_time(1.2)
	return res


func _time(s: float, dt := 0.05) -> void:
	for _i in int(ceilf(s / dt)):
		field.tick(dt)


func _lost(f: Dictionary) -> float:
	return float(f.max_hp) - float(f.hp)


func _run() -> void:
	_fault()
	lv = FakeLv.new()
	root.add_child(lv)
	var sess := FakeSession.new()
	sess.game_session = GameSession.new(7)
	sess.m9_spell_bridge = ValleyM9SpellBridge.new(7)
	lv.session = sess
	enc = ValleyCombatEncounters.new()
	enc.set_process(false)
	lv.add_child(enc)
	lv.combat_encounters = enc
	hero = Rig.hero(lv, 0, 2201)
	lv.player_actor = hero
	var sp := ValleySpellCaster.new().setup({})
	lv.add_child(sp)
	sp.set_process(false)
	sp.set_physics_process(false)
	sp.bind_session(sess)
	sp.register_player(0, hero.actor_id, 0, func() -> Vector3: return hero.global_position)
	lv._spells = sp
	field = SpellField.of(lv)
	var main := Rig.build()
	reach = main.reach
	best = Rig.bestiary(lv, main, false)
	lv.below = best
	await physics_frame
	await physics_frame

	_fan()
	_heat()
	_cold()
	_charge()
	_water()
	_earth()
	_rot()
	_sanctity()
	_price_of_sanctity(sp)
	await _bolts()
	_runes()
	await _wards()
	_saves()
	_aura()
	_known_bolt()
	_iron()
	_two()
	await _rain(sess)
	_metal()
	_on_him(sess)
	print("sk_magic_bodies_keys: %d checks, %d failed" % [checks, fails])
	lv.free()
	quit(1 if fails > 0 or checks < 22 else 0)


func _fan() -> void:
	_field()
	var at := hero.global_position
	var a := _foe(at + Vector3(-1.0, 0.0, -2.5))
	var b := _foe(at + Vector3(1.0, 0.0, -2.8))
	var mail := _foe(at + Vector3(0.0, 0.0, -3.6), {"armor_dr": 0.5})
	var behind := _foe(at + Vector3(0.0, 0.0, 2.0))
	var friend := _foe(at + Vector3(0.4, 0.0, -2.0), {"friendly": true})
	var master := _foe(at + Vector3(-1.9, 0.0, -3.0), {"kind": "duelist", "hostile": false})
	var r := _cast("heat", "cone")
	var three := (r.hits as Array).size() == 3 and _lost(a) > 5.0 and is_equal_approx(_lost(a), _lost(b)) and _lost(mail) < _lost(a) and _lost(mail) > 0.0
	_gate("BK1", three and _lost(behind) == 0.0 and _lost(friend) == 0.0 and _lost(master) == 0.0, "the fan strikes the three before him and no one else",
		"hits %s; %.1f %.1f, in mail %.1f; behind %.1f friend %.1f neutral %.1f" % [r.hits, _lost(a), _lost(b), _lost(mail), _lost(behind), _lost(friend), _lost(master)])


func _heat() -> void:
	var burn := func(wet: bool) -> Array:
		_field()
		var f := _foe(hero.global_position + Vector3(0.0, 0.0, -2.0))
		if wet:
			_cast("water", "cone")
			f.pos = hero.global_position + Vector3(0.0, 0.0, -2.0)
		var before := _lost(f)
		_cast("heat", "cone")
		var at_once := _lost(f)
		var on := field.has_status(String(f.id), "burning")
		_time(6.0)
		return [on, _lost(f) - at_once, at_once - before, field.has_status(String(f.id), "burning")]
	var dry: Array = burn.call(false)
	var wet: Array = burn.call(true)
	# (what it burns for is the rule's own sum, one bite less for the half second before the first; it was a bare 20 before
	# the balance bench set the bite, docs/cloud/sk/MAGIC_CURVES.md)
	var br := SpellField.status_rule("burning")
	var sum := float(br.get("raw", 0.0)) * (float(br.get("s", 0.0)) / float(br.get("every_s", 1.0)) - 1.0)
	_gate("BK2", dry[0] and float(dry[1]) >= 10.0 and absf(float(dry[1]) - sum) <= float(br.get("raw", 0.0)) + 0.1 and not dry[3] and not wet[0] and float(wet[1]) == 0.0 and float(wet[2]) < float(dry[2]),
		"heat burns on and burns out; a wet body does not take fire", "dry %s, wet %s" % [dry, wet])


func _dungeon_body(species: String, metres: float) -> Dictionary:
	_field()
	lv._in_dungeon = true
	var rec := Rig.first(best, species)
	for o: Dictionary in best.occupants:         # the one body alone, so no other stands in the way
		o.alive = false
		o.rise_at = -1.0
	rec.cell = Rig.first(best, "goblin_tribe").home      # open floor on every side
	rec.alive = true
	rec.awake = false
	rec.reel_t = 0.0
	rec.reel_kind = ""
	rec.poise = rec.max_poise
	rec.hold_t = 0.0
	rec.rise_at = -1.0
	rec.risen = false
	rec.bones_broken = false
	(rec.ai as MonsterAI).hp = (rec.ai as MonsterAI).max_hp
	(rec.ai as MonsterAI).state = &"idle"
	SpellField._clear_fields(rec)
	var best_err := INF                          # the hero as near `metres` off as there is floor with a clear line to it
	for p: Vector3i in reach.keys():
		var d := Vector2(p.x - rec.cell.x, p.z - rec.cell.z).length() * DungeonBestiary.S
		if absf(d - metres) < best_err and absf(p.y - rec.cell.y) <= 4.0 and not best.wall_between(Vector3(p), rec.cell):
			best_err = absf(d - metres)
			hero.global_position = best.cell_to_world(Vector3(p))
	return rec


func _cast_at(rec: Dictionary, school: String, form: String) -> Dictionary:
	return _cast(school, form, best.cell_to_world(rec.cell) + Vector3(0.0, 0.8, 0.0) - hero.global_position)


func _cold() -> void:
	var walk := func(chill: bool) -> float:
		var rec := _dungeon_body("goblin_tribe", 5.0)
		if chill:
			field._put(SpellField._row(best, rec), 0, "chilled", 1.0)
		var p0 := best.cell_to_world(rec.cell)
		for _i in 8:
			best.tick_combat(0.1, Rig.rows(hero))
		return p0.distance_to(best.cell_to_world(rec.cell))
	var free: float = walk.call(false)
	var slow: float = walk.call(true)
	var freeze := func(wet: bool) -> Array:
		var rec := _dungeon_body("goblin_tribe", 1.6)
		if wet:
			field._put(SpellField._row(best, rec), 0, "wet", 1.0)
		_cast_at(rec, "cold", "touch")
		var on := field.statuses(String(rec.id))
		return [on.has("chilled"), on.has("frozen"), float(rec.reel_t) > 1.0]
	var w: Array = freeze.call(true)
	var d: Array = freeze.call(false)
	_gate("BK3", free > 0.3 and slow < free * 0.75 and slow > 0.0 and w == [true, true, true] and d == [true, false, false],
		"cold slows; wet and cold is frozen fast", "walked %.2f m free, %.2f chilled; [chilled, frozen, held] wet %s dry %s" % [free, slow, w, d])


func _charge() -> void:
	var leap := func(gap: float, wet: bool, friend: bool) -> float:
		_field()
		var a := _foe(hero.global_position + Vector3(0.0, 0.0, -1.6))
		var b := _foe(hero.global_position + Vector3(gap, 0.0, -1.6), {"friendly": friend})
		if wet:
			field._put(SpellField._row(enc, a), 0, "wet", 1.0)
		_cast("charge", "touch")
		return _lost(b) if _lost(a) > 0.0 else -1.0
	var near: float = leap.call(3.0, false, false)
	var far: float = leap.call(6.5, false, false)
	var far_wet: float = leap.call(6.5, true, false)
	var pal: float = leap.call(3.0, false, true)
	var off: float = _without("schools", "charge", "leap_m", leap.bind(3.0, false, false))
	_gate("BK4", near > 5.0 and far == 0.0 and far_wet > 5.0 and pal == 0.0 and off == 0.0, "charge leaps to the next body, further through the wet, not to a friend",
		"3 m %.1f; 6.5 m %.1f, wet %.1f; friend %.1f; rule out %.1f" % [near, far, far_wet, pal, off])


func _water() -> void:
	_field()
	var f := _foe(hero.global_position + Vector3(0.0, 0.0, -2.0))
	_cast("heat", "touch")
	var lit := field.has_status(String(f.id), "burning")
	var z0 := (f.pos as Vector3).z
	var hurt0 := _lost(f)
	_cast("water", "cone")
	var on := field.statuses(String(f.id))
	var moved := z0 - (f.pos as Vector3).z
	_gate("BK5", lit and on.has("wet") and not on.has("burning") and moved > 1.0 and _lost(f) - hurt0 < 8.0, "water shoves, soaks and puts out",
		"shoved %.2f m, on him %s, hurt %.1f" % [moved, on, _lost(f) - hurt0])


func _earth() -> void:
	var knock := func(school: String) -> Array:
		_field()
		var f := _foe(hero.global_position + Vector3(0.0, 0.0, -1.6))
		_cast(school, "touch")
		_time(0.1)
		return [String(f.state) == "staggered", float(f.poise) <= 21.0]
	var e: Array = knock.call("earth")
	var h: Array = knock.call("heat")
	var off: Array = _without("schools", "earth", "poise", knock.bind("earth"))
	_gate("BK6", e == [true, true] and h == [false, false] and not off[0], "earth breaks his balance and keeps it low; heat does not",
		"[reels, poise low] earth %s heat %s, without the rule %s" % [e, h, off])


func _rot() -> void:
	var blow := func(rotted: bool) -> Array:
		_field()
		var f := _foe(hero.global_position + Vector3(0.0, 0.0, -1.6), {"armor_dr": 0.5, "attack_id": "strike", "windup_sec": 0.5, "active_sec": 0.2,
			"recover_sec": 0.5, "attack_damage": 20.0, "attack_poise": 10.0})
		if rotted:
			_cast("rot", "touch")
		var before := _lost(f)
		enc._apply_damage_to_target(f, {"raw_damage": 40.0, "armor_pierce": 0.0, "poise_damage": 0.0})
		return [_lost(f) - before, float(enc._attack_spec(f).damage)]
	var clean: Array = blow.call(false)
	var rotten: Array = blow.call(true)
	var f2: Dictionary = enc._wolves[0]
	var kept := field.has_status(String(f2.id), "rotted")
	f2.aggro = false
	_time(11.0, 0.25)
	var after := field.has_status(String(f2.id), "rotted") or f2.has("sf_bare")
	_field()
	var hp0 := hero.vitals.hp
	_cast("rot", "touch")
	var bite := hp0 - hero.vitals.hp
	hero.vitals.hp = 2.0
	_cast("rot", "touch")
	var last_point := hero.vitals.hp
	hero.vitals.hp = hp0
	_cast("cold", "touch")
	var no_bite := hp0 - hero.vitals.hp
	var g := _dungeon_body("goblin_tribe", 1.5)
	var soft0 := float(best._damage_occupant(g, 10.0, "cut", 0, Vector3.FORWARD, 0, "melee").damage)
	_cast_at(g, "rot", "touch")
	var soft := float(best._damage_occupant(g, 10.0, "cut", 0, Vector3.FORWARD, 0, "melee").damage)
	_gate("BK7", float(rotten[0]) > float(clean[0]) * 1.3 and float(rotten[1]) < float(clean[1]) * 0.8 and kept and not after and bite > 1.0
		and last_point >= 1.0 and no_bite == 0.0 and soft > soft0,
		"rot eats armour and the arm while the fight lasts, and bites its caster but never to death",
		"a blow of 40: %.1f -> %.1f; his own %.1f -> %.1f; bite %.1f, from 2 hp %.1f left; a dungeon body %.1f -> %.1f" % [clean[0], rotten[0], clean[1], rotten[1], bite, last_point, soft0, soft])


func _sanctity() -> void:
	var dead := _dungeon_body("skeleton", 1.8)
	var ai: MonsterAI = dead.ai
	var p0 := best.cell_to_world(dead.cell).distance_to(hero.global_position)
	_cast_at(dead, "sanctity", "touch")
	var hurt := ai.max_hp - ai.hp
	var awed := field.has_status(String(dead.id), "awed")
	var held := float(dead.reel_t) > 0.5
	var gave := best.cell_to_world(dead.cell).distance_to(hero.global_position) - p0
	var living := _dungeon_body("goblin_tribe", 1.8)
	_cast_at(living, "sanctity", "touch")
	var l_hurt := (living.ai as MonsterAI).max_hp - (living.ai as MonsterAI).hp
	var l_awed := field.has_status(String(living.id), "awed")
	var rises := func(school: String) -> float:
		var s := _dungeon_body("skeleton", 1.8)
		(s.ai as MonsterAI).hp = 1.0
		s.rise_unless = []                       # so that what stops it is the spell, not the species' own list
		_cast_at(s, school, "touch")
		return float(s.rise_at) if not bool(s.alive) else -9.0
	var by_holy: float = rises.call("sanctity")
	var by_cold: float = rises.call("charge")
	var bones := _dungeon_body("skeleton", 1.8)
	bones.alive = false
	bones.rise_at = best.sim_time + 5.0
	_cast_at(bones, "cold", "cone")
	var still_waits := float(bones.rise_at) > 0.0
	_cast_at(bones, "sanctity", "cone")
	_gate("BK8", hurt > l_hurt * 4.0 and awed and held and gave > 0.2 and not l_awed and by_holy == -1.0 and by_cold > 0.0 and still_waits
		and float(bones.rise_at) == -1.0 and bool(bones.bones_broken),
		"the dead take far more, recoil and do not rise", "dead %.1f living %.1f; gave ground %.2f m; killed by it rises at %.1f, by charge %.1f; bones %s" % [hurt, l_hurt, gave, by_holy, by_cold, bones.rise_at])
	bones.alive = true


func _price_of_sanctity(sp: ValleySpellCaster) -> void:
	_field()
	var c := SpellCraft.of(lv.session)
	(c._st(0)["rot_day"]) = -1
	hero.vitals.hp = hero.vitals.max_hp - 30.0
	var hp0 := hero.vitals.hp
	_cast("sanctity", "touch")
	var mended := hero.vitals.hp - hp0
	var w := sp.will_of(hero.actor_id)
	var back := func(s: float) -> float:
		w.cur = 10.0
		sp._regen_will(s)
		return float(w.cur) - 10.0
	w.last_cast = -1e9
	var early: float = back.call(6.0)
	sp._will_t += 7.0
	var late: float = back.call(1.0)
	w.cur = 70.0
	var at := hero.global_position
	var ok := sp.cast_composed(0, at, at + Vector3(0.0, 0.0, -2.0), _spell("sanctity", "touch"))
	c.note_rot(0)
	w.cur = 70.0
	var no := sp.cast_composed(0, at, at + Vector3(0.0, 0.0, -2.0), _spell("sanctity", "touch"))
	var words := ValleySpellCaster.refusal_line(String(no.why))
	_gate("BK9", mended > 10.0 and early == 0.0 and late > 0.0 and bool(ok.ok) and not bool(no.ok) and float(w.cur) == 70.0 and words.length() > 10 and not words.contains("fizzles"),
		"sanctity mends, hushes Will, and does not answer a hand that used rot", "mended %.1f; Will in 6 s %.2f, later %.2f; refused '%s', Will kept %.0f, said '%s'" % [mended, early, late, no.why, w.cur, words])
	(c._st(0)["rot_day"]) = -1


func _bolts() -> void:
	_field()
	var at := hero.global_position
	var a := _foe(at + Vector3(0.0, 0.0, -6.0))
	var b := _foe(at + Vector3(0.0, 0.0, -8.0))
	field.strike(0, _spell("heat", "bolt"), at + Vector3(0.0, 1.3, -0.5), at + Vector3(0.0, 1.0, -8.0))
	field.tick(0.05)
	var not_yet := _lost(a) == 0.0
	_time(1.0)
	var first := _lost(a) > 10.0 and _lost(b) == 0.0
	_field()
	a = _foe(at + Vector3(0.0, 0.0, -4.0))
	b = _foe(at + Vector3(0.0, 0.0, -7.0))
	_cast("earth", "wave", Vector3(0.0, 0.0, -8.0))
	var both := _lost(a) > 5.0 and _lost(b) > 5.0
	_field()
	a = _foe(at + Vector3(0.0, 0.0, -1.6))
	b = _foe(at + Vector3(0.5, 0.0, -1.7))
	_cast("cold", "touch")
	var one := (_lost(a) > 0.0) != (_lost(b) > 0.0)
	_field()
	a = _foe(at + Vector3(0.0, 0.0, -6.0))
	var wall := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = Vector3(4.0, 4.0, 0.3)
	wall.add_child(cs)
	wall.position = at + Vector3(0.0, 1.0, -3.0)
	lv.add_child(wall)
	await physics_frame
	await physics_frame
	_cast("heat", "bolt", Vector3(0.0, 1.0, -6.0))
	_cast("heat", "wave", Vector3(0.0, 0.0, -8.0))
	var walled := _lost(a)
	wall.free()
	await physics_frame
	await physics_frame
	_cast("heat", "bolt", Vector3(0.0, 1.0, -6.0))
	var open := _lost(a)
	_gate("BK10", not_yet and first and both and one and walled == 0.0 and open > 5.0, "a bolt takes the first and stops at a wall; a wave takes all; a touch one",
		"in flight %s first %s wave %s touch one %s; behind a wall %.1f, without it %.1f" % [not_yet, first, both, one, walled, open])


func _runes() -> void:
	_field()
	var at := hero.global_position
	var br := lv.session.m9_spell_bridge
	var pal := _foe(at + Vector3(0.0, 0.0, -2.0), {"friendly": true})
	var r := _cast("heat", "rune", Vector3(0.0, 0.0, -2.0))
	var id := int((r.get("laid", {}) as Dictionary).get("id", 0))
	hero.global_position = at + Vector3(0.0, 0.0, -2.0)
	_time(0.5)
	var waits := br.standing("rune").size() == 1 and _lost(pal) == 0.0
	var foe := _foe(at + Vector3(0.0, 0.0, -4.5))
	_time(0.3)
	var still_waits := br.standing("rune").size() == 1
	foe.pos = at + Vector3(0.0, 0.0, -2.4)
	var by := _foe(at + Vector3(1.4, 0.0, -2.0))
	_time(0.3)
	var hurt := _lost(foe)
	var spent := br.was_spent("rune", id)
	_time(3.0)
	_gate("BK11", id > 0 and waits and still_waits and hurt > 10.0 and _lost(by) > 0.0 and _lost(pal) == 0.0 and spent and br.standing("rune").is_empty() and br.get_rune(id).is_empty(),
		"a rune waits for a hostile foot and goes off once", "waits %s %s; hurt %.1f, beside him %.1f, friend %.1f" % [waits, still_waits, hurt, _lost(by), _lost(pal)])


func _arrow(from: Vector3) -> Dictionary:
	hero.vitals.hp = hero.vitals.max_hp
	var arrow := RangedArrowProjectile.new()
	arrow.base_damage = 20.0
	enc._targets_by_id["bandit_marksman"] = {"id": "bandit_marksman", "display_name": "Bow", "pos": from}
	enc._arrow_strikes({"attacker_id": "bandit_marksman"}, arrow, {"actor": hero}, hero.global_position + Vector3(0.0, 1.1, 0.0))
	arrow.free()
	enc._targets_by_id.erase("bandit_marksman")
	return {"lost": hero.vitals.max_hp - hero.vitals.hp}


func _wards() -> void:
	_field()
	var br := lv.session.m9_spell_bridge
	var at := hero.global_position
	var bare: float = _arrow(at + Vector3(0.0, 0.0, -12.0)).lost
	var r := _cast("heat", "ward", Vector3(0.0, 0.0, -1.6))
	var id := int((r.get("laid", {}) as Dictionary).get("id", 0))
	_time(0.2)
	var turned: float = _arrow(at + Vector3(0.0, 0.0, -12.0)).lost
	var worn := float(br.get_ward(id).get("hp", 0.0))
	var behind: float = _arrow(at + Vector3(0.0, 0.0, 12.0)).lost
	var asked := field.ward_turns(at, "charge", 30.0)
	var none := field.ward_turns(at + Vector3(9.0, 0.0, 0.0), "charge", 30.0)
	_gate("BK12", bare >= 15.0 and turned < bare * 0.6 and worn < 120.0 and worn > 0.0 and behind == bare and bool(asked.turned) and float(asked.final) < 30.0
		and not bool(none.turned) and float(none.final) == 30.0,
		"a ward turns what crosses it and is worn by it", "arrow %.1f bare, %.1f through, %.1f from behind; ward %.0f hp; asked %s" % [bare, turned, behind, worn, asked])
	br._wards.clear()
	field._look_t = 0.0

	r = _cast("earth", "ward", Vector3(0.0, 0.0, -2.0))
	_time(0.2)
	await physics_frame
	await physics_frame
	var stone := not field._wall(at + Vector3(0.0, 1.0, 0.0), at + Vector3(0.0, 1.0, -4.0)).is_empty()
	var f := _foe(at + Vector3(0.0, 0.0, -4.0))
	for _i in 40:                                # he walks straight at the hero
		f.pos = (f.pos as Vector3) + Vector3(0.0, 0.0, 0.1)
		field.tick(0.05)
	var kept := (f.pos as Vector3).z - at.z
	br._wards.clear()
	field._look_t = 0.0
	field.tick(0.05)
	await physics_frame
	await physics_frame
	var gone := field._wall(at + Vector3(0.0, 1.0, 0.0), at + Vector3(0.0, 1.0, -4.0)).is_empty()
	for _i in 30:
		f.pos = (f.pos as Vector3) + Vector3(0.0, 0.0, 0.1)
		field.tick(0.05)
	var through := (f.pos as Vector3).z - at.z
	var held := func(species: String) -> float:
		var rec := _dungeon_body(species, 3.0)
		var mid := best.cell_to_world(rec.cell)
		field.strike(0, _spell("sanctity", "ward"), hero.global_position, mid)
		field._look_t = 0.0
		_time(0.5)
		var d := SpellField._flat(best.cell_to_world(rec.cell), mid)
		br._wards.clear()
		field._look_t = 0.0
		return d
	var dead_out: float = held.call("skeleton")
	var living_in: float = held.call("goblin_tribe")
	_gate("BK13", stone and kept < -2.3 and gone and through > -1.8 and dead_out > 0.9 and living_in < 0.1, "stone keeps feet and shots out while it stands; hallowed ground only the dead",
		"stopped at %.2f m of a wall at -2, past it at %.2f when gone; the dead moved %.2f m off, the living %.2f" % [kept, through, dead_out, living_in])


func _saves() -> void:
	_field()
	var br := lv.session.m9_spell_bridge
	br._runes.clear()
	br._wards.clear()
	_cast("cold", "rune", Vector3(0.0, 0.0, -2.0))
	_cast("earth", "ward", Vector3(0.0, 0.0, -2.0))
	_time(2.0)
	var left := int((br._wards.values()[0] as Dictionary).remaining_ticks)
	var text := RealmRng.canonical_json(br.export_state_dict())
	var other := ValleyM9SpellBridge.new(7)
	var ok := bool(other.import_state_dict(RealmRng.parse_json_safe(text)["value"]).ok)
	var same := str(other.standing("rune")) == str(br.standing("rune")) and str(other.standing("ward")) == str(br.standing("ward")) and other.standing("ward").size() == 1
	for _i in 70:
		other.step_world(1.0)
	var ward_out := other.standing("ward").is_empty() and other._wards.is_empty()
	var rune_in := other.standing("rune").size() == 1
	for _i in 60:
		other.step_world(10.0)
	for i in 9:
		_cast("heat", "rune", Vector3(0.0, 0.0, -2.0 - i))
	_gate("BK14", ok and same and left < 1800 and left > 1600 and ward_out and rune_in and other._runes.is_empty() and not other.step_world(1.0) and br.standing("rune").size() == 4,
		"on open ground they are saved, loaded, run out, and are few", "ward has %d steps; same %s; after 70 s ward gone %s rune kept %s; nine runes laid leave %d" % [left, same, ward_out, rune_in, br.standing("rune").size()])
	br._runes.clear()
	br._wards.clear()


func _aura() -> void:
	_field()
	var f := _foe(hero.global_position + Vector3(1.2, 0.0, 0.0), {"armor_dr": 0.0})
	_cast("cold", "aura")
	_time(2.5)
	var mid := _lost(f)
	_time(5.0)
	var end := _lost(f)
	_time(4.0)
	_gate("BK15", mid > 3.0 and end > mid and _lost(f) == end and field._auras.is_empty(), "an aura pulses about him and ends", "%.1f, %.1f, then %.1f" % [mid, end, _lost(f)])


func _known_bolt() -> void:
	_field()
	var f := _foe(hero.global_position + Vector3(0.0, 0.0, -5.0))
	var b := _foe(hero.global_position + Vector3(2.0, 0.0, -5.0))
	field.strike(0, ValleyMagicLife.plain_recipe("charge", "bolt"), hero.global_position + Vector3(0.0, 1.3, 0.0), f.pos + Vector3(0.0, 1.0, 0.0))
	_time(1.0)
	var nothing := _lost(f) == 0.0
	field.bolt_landed(0, {"element": "charge", "position": (f.pos as Vector3) + Vector3(0.0, 1.0, 0.0), "target_id": f.id, "dir": Vector3.FORWARD, "variant": "spell_bolt"})
	var leapt := _lost(f) == 0.0 and _lost(b) > 0.0
	field.bolt_landed(0, {"element": "fire", "position": (f.pos as Vector3) + Vector3(0.0, 1.0, 0.0), "target_id": f.id, "dir": Vector3.FORWARD, "variant": "spell_bolt"})
	_gate("BK16", nothing and leapt and field.has_status(String(f.id), "burning"), "a known bolt's hurt is its projectile's; the field adds only what the school lays",
		"cast alone %s, leap %.1f, burning %s" % [nothing, _lost(b), field.statuses(String(f.id))])


func _iron() -> void:
	_field()
	var kits := {"mail": 0.35, "leather": 0.12}
	# ten of each at each: the known bolt as its projectile reports it, and a written one by the field
	var hurt := func(element: String, school: String, kit: String, known: bool) -> float:
		var f := _foe(hero.global_position + Vector3(0.0, 0.0, -5.0), {"armor_type": kit, "armor_dr": kits[kit]})
		for _i in 10:
			if known:
				enc.register_projectile_hit({"position": (f.pos as Vector3) + Vector3(0.0, 1.0, 0.0), "damage": 10.0, "armor_pierce": 0.3,
					"element": element, "variant": "spell_bolt", "normal": Vector3.BACK})
			else:
				field._hurt(SpellField._row(enc, f), 0, school, 10.0, Vector3.FORWARD, (f.pos as Vector3) + Vector3.UP, SpellField.SRC_HIT, 0.0, false, float(SpellField.school_rule(school).get("pierce", 0.0)))
		var lost := _lost(f)
		enc._wolves.erase(f)
		enc._targets_by_id.erase(f.id)
		return lost
	var element := String(ValleySpellCaster.ELEMENT_OF_SUBSTANCE["charge"])
	var fire := String(ValleySpellCaster.ELEMENT_OF_SUBSTANCE["heat"])
	var k := [hurt.call(element, "charge", "mail", true), hurt.call(element, "charge", "leather", true)]
	var w := [hurt.call(element, "charge", "mail", false), hurt.call(element, "charge", "leather", false)]
	var flame := [hurt.call(fire, "heat", "mail", true), hurt.call(fire, "heat", "leather", true)]
	var was: Array = _without("schools", "charge", "iron", func() -> Array: return [hurt.call(element, "charge", "mail", true), hurt.call(element, "charge", "leather", true)])
	_gate("BK18", float(k[0]) >= float(k[1]) * 1.33 and float(w[0]) >= float(w[1]) * 1.33 and float(flame[0]) < float(flame[1]) and float(was[0]) < float(was[1]),
		"Storm hurts a man in mail a third more than one in leather; Flame does not", "ten bolts, mail and leather: the known %s, written %s; Flame %s; planted, without the rule %s" % [k, w, flame, was])


func _two() -> void:
	_field()
	var br := lv.session.m9_spell_bridge
	br._runes.clear()
	br._wards.clear()
	var two := Rig.hero(lv, 1, 2202)
	two.global_position = hero.global_position + Vector3(12.0, 0.0, 0.0)
	two.rotation.y = PI
	(lv.session.game_session as GameSession).slots.join(2202, 0, 1)
	lv.seats = {0: hero, 1: two}
	var cast := func(slot: int, school: String, form: String) -> Dictionary:
		var at: Vector3 = lv.fight_actor(slot).global_position
		return field.strike(slot, _spell(school, form), at + Vector3(0.0, 1.3, -0.5), at if form == "aura" else at + Vector3(0.0, 1.0 if form != "ward" else 0.0, -1.6))
	var a := _foe(hero.global_position + Vector3(0.0, 0.0, -1.8))
	var b := _foe(two.global_position + Vector3(0.0, 0.0, -1.8))
	var hp := [hero.vitals.hp, two.vitals.hp]
	cast.call(1, "rot", "touch")
	var bite := [float(hp[0]) - hero.vitals.hp, float(hp[1]) - two.vitals.hp]
	var struck := [_lost(a), _lost(b)]
	var owner := field._st.map(func(e: Dictionary) -> int: return int(e.slot))
	hero.vitals.hp = 50.0
	two.vitals.hp = 50.0
	cast.call(1, "sanctity", "aura")
	cast.call(0, "heat", "aura")
	var both := field._auras.size()
	_time(2.5)
	var mend := [hero.vitals.hp - 50.0, two.vitals.hp - 50.0]
	var burnt := [_lost(a) - float(struck[0]), field.has_status(String(b.id), "burning")]
	field._auras.clear()
	hero.vitals.hp = hero.vitals.max_hp
	# slot 0 raises a wall before slot 1: the arrow at slot 1 asks it
	var at2 := two.global_position
	field.strike(0, _spell("heat", "ward"), at2, at2 + Vector3(0.0, 0.0, -1.6))
	_time(0.2)
	var h0 := hero
	hero = two
	var turned: float = _arrow(at2 + Vector3(0.0, 0.0, -12.0)).lost
	br._wards.clear()
	field._look_t = 0.0
	field.tick(0.05)
	var bare: float = _arrow(at2 + Vector3(0.0, 0.0, -12.0)).lost
	hero = h0
	_gate("BK17", bite[0] == 0.0 and float(bite[1]) > 1.0 and struck[0] == 0.0 and float(struck[1]) > 0.0 and owner == [1] and both == 2 and mend[0] == 0.0 and float(mend[1]) >= 10.0
		and float(burnt[0]) > 5.0 and not burnt[1] and bare > 10.0 and turned < bare * 0.6, "two seats in one field: each spell is its caster's own, a wall is anybody's",
		"rot by 1 bit %s and struck %s (owner %s); mended %s; by 0's flame %s; arrow at 1: %.1f bare, %.1f behind 0's wall" % [bite, struck, owner, mend, burnt, bare, turned])
	# one of the two under the loading card: the other's time runs, and with it all of it; both of them: it stands
	var card := CardWorld.new()
	lv.world = card
	var ran: Array = []
	for who: Array in [[], [hero], [two], [hero, two]]:
		field._auras.clear()
		cast.call(1, "sanctity", "aura")
		card.held = who
		var left := float(field._auras[1].left)
		_time(1.0)
		ran.append(snappedf(left - float((field._auras.get(1, {"left": 0.0}) as Dictionary).left), 0.1))
	lv.world = null
	field._auras.clear()
	field.tick(0.05)
	_gate("BK22", ran == [1.0, 1.0, 1.0, 0.0], "spells stand still only while everybody here is under the loading card", "a mantle's seconds gone in one: nobody held, slot 0, slot 1, both: %s" % [ran])
	lv.seats = {}
	lv.session.game_session.slots.leave(1)
	two.free()


func _rain(sess: FakeSession) -> void:
	var sky := WeatherClimateSim.new(7)
	sess.weather_sim = sky
	var roof := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(30.0, 0.3, 30.0)
	cs.shape = box
	roof.add_child(cs)
	lv.add_child(roof)
	var under := func(weather: String, bps: int, roofed: bool) -> Array:
		sky.set_weather_override(weather, null, -1, -1, -1, -99999, bps)
		roof.position = Vector3(500.0, 6.0 if roofed else -50.0, 500.0)
		await physics_frame
		await physics_frame
		_field()
		var f := _foe(hero.global_position + Vector3(0.0, 0.0, -1.6))
		_cast("heat", "touch")
		var burns := field.has_status(String(f.id), "burning")
		_field()
		f = _foe(hero.global_position + Vector3(0.0, 0.0, -1.6))
		_cast("cold", "touch")
		var froze := field.has_status(String(f.id), "frozen") or float(f.stagger_t) > 0.5
		_field()
		f = _foe(hero.global_position + Vector3(0.0, 0.0, -1.6))
		var far := _foe(hero.global_position + Vector3(6.5, 0.0, -1.6))
		_cast("charge", "touch")
		return [burns, froze, _lost(far) > 0.0, _lost(f)]
	var fine: Array = await under.call("clear", 0, false)
	var rain: Array = await under.call("rain", 7000, false)
	var roofed: Array = await under.call("rain", 7000, true)
	var drizzle: Array = await under.call("rain", 500, false)
	var dry := [true, false, false]
	_gate("BK19", fine.slice(0, 3) == dry and rain.slice(0, 3) == [false, true, true] and roofed.slice(0, 3) == dry and drizzle.slice(0, 3) == dry
		and float(rain[3]) > float(fine[3]) * 1.2, "rain on a body is water on it; a roof keeps it off",
		"[burns, freezes, leaps 6.5 m, charge hurt] fine %s, rain %s, roofed %s, drizzle %s" % [fine, rain, roofed, drizzle])
	sky.set_weather_override("clear", null, -1, -1, -1, -99999, 0)
	roof.free()


func _metal() -> void:
	var hurt := func(school: String, armor: String) -> Array:
		_field()
		var f := _foe(hero.global_position + Vector3(0.0, 0.0, -1.6), {"armor_dr": 0.25, "armor_type": armor})
		_cast(school, "touch")
		return [_lost(f), float(field.statuses(String(f.id)).get("burning", field.statuses(String(f.id)).get("wet", 0.0))), float(f.get("sf_pace", 1.0))]
	var c_mail: Array = hurt.call("charge", "mail")
	var c_hide: Array = hurt.call("charge", "leather")
	var h_mail: Array = hurt.call("heat", "mail")
	var h_hide: Array = hurt.call("heat", "leather")
	var w_mail: Array = hurt.call("water", "mail")
	var w_hide: Array = hurt.call("water", "leather")
	_gate("BK20", float(c_mail[0]) > float(c_hide[0]) * 1.25 and absf(float(h_mail[0]) - float(h_hide[0])) < 0.01 and float(h_mail[1]) > float(h_hide[1]) * 1.2
		and float(w_hide[1]) > float(w_mail[1]) * 1.2 and float(w_hide[2]) < 1.0 and float(w_mail[2]) == 1.0,
		"iron draws charge and holds heat; leather stays wet and drags",
		"[hurt, seconds, pace] charge mail %s leather %s; heat mail %s leather %s; water mail %s leather %s" % [c_mail, c_hide, h_mail, h_hide, w_mail, w_hide])


class Worn:
	extends RefCounted
	var armour := M9ArmourMaterials.new()


func _on_him(sess: FakeSession) -> void:
	_field()
	var worn := Worn.new()
	sess.m9_world = worn
	sess.needs = NeedsSim.new()
	worn.armour.register_slot(0)
	var ask := func(school: String, wet: float, made: String) -> Array:
		sess.needs.ensure_slot(0)["wetness"] = wet
		worn.armour.unregister_slot(0)
		worn.armour.register_slot(0)
		if made != "":
			worn.armour.equip_piece(0, "torso", made, "gear.ferrous" if made == "con.mail" else "gear.hide")
		hero.vitals.reset()
		hero.fsm.revive()
		var fc := FoeCaster.new()
		var sp := FoeCaster.spell(school + "_bolt")
		var info := fc.strike(sp, hero, hero.global_position + Vector3(0.0, 1.2, 0.3), hero.global_position + Vector3(0.0, 1.2, 6.0), null, lv, field)
		return [snappedf(float(info.damage) / float(sp.damage), 0.01), fc._touches.size(), snappedf(hero.vitals.stamina, 0.1), String(info.result)]
	var plain: Array = ask.call("charge", 0.0, "")
	var both: Array = ask.call("charge", 0.9, "con.mail")
	var fire: Array = ask.call("heat", 0.0, "")
	var fire_wet: Array = ask.call("heat", 0.9, "")
	var hide: Array = ask.call("cold", 0.0, "con.mail")
	_gate("BK21", float(plain[0]) == 1.0 and float(both[0]) >= 1.45 and float(both[2]) < float(plain[2]) and int(fire[1]) == 1 and int(fire_wet[1]) == 0
		and float(fire_wet[0]) < 0.75 and float(hide[0]) == 1.0, "a foe's spell finds the water and the iron on the hero too",
		"[times hurt, burns, stamina, result] charge %s, wet in mail %s; heat %s, wet %s; cold in mail %s" % [plain, both, fire, fire_wet, hide])

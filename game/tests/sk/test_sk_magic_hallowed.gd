extends SceneTree
## Cloud SK magic, spec P44 (undead are repelled by sanctity), lived from New Journey: down in the barrow one of its dead
## comes for him and halts at hallowed ground. The ward is written by the cards, readied by the spell key, cast by the cast key.
## Seeded and placed, said here: the practice, the purse and the schools (J.grant), Will before the cast; one of the barrow's
## walking dead is set down awake five metres from him, the others are held where they are; his health is kept up.
##   HG0  New Journey boots, a Sanctity Wall is in the book, one of the dead stands in the barrow
##   HG1  a ward already standing between them (laid by the field's own call), he in the midst of it: for ten seconds the
##        dead one comes to its edge, and never over it, and his bar says he recoils
##   HG2  the same with the ward cast by the key
##   HG3  planted: with no ward it walks over that ground up to him
##   HG4  a living thing is not held by it (one of the barrow's goblins, or it says there is none)
## Run: godot --headless --path game --script res://tests/sk/test_sk_magic_hallowed.gd

const J := preload("res://tests/sk/sk_magic_journey.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0
var v: LivingValley
var df: DungeonBestiary
var field: SpellField
var one := ""
var keep := false


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	process_frame.connect(_tend)
	_run.call_deferred()


func _tend() -> void:
	if not keep or not is_instance_valid(v) or not is_instance_valid(v.player_actor):
		return
	v.player_actor.vitals.hp = v.player_actor.vitals.max_hp
	if is_instance_valid(df):
		for o: Dictionary in df.occupants:
			if String(o.id) != one:
				o.reel_t = 30.0


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _end(j: Dictionary) -> void:
	keep = false
	await LJ.finish(self, j)
	print("sk_magic_hallowed: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 4 else 0)


func _body(dead: bool) -> Dictionary:
	for o: Dictionary in df.occupants:
		if bool(o.alive) and SpellField._is_dead(SpellField._row(df, o)) == dead and float(o.pace) > 0.0 and String(o.species) in (["skeleton"] if dead else ["goblin_tribe"]):
			return o
	return {}


## He stands where the floor is open for `metres` toward the body's own place; that way it will come. False: no such floor.
func _face_off(o: Dictionary, home: Vector3, metres: float) -> bool:
	for ring: float in [metres, metres - 0.7, metres + 0.7]:
		for a in 32:
			var way := Vector3(cos(TAU * a / 32.0), 0.0, sin(TAU * a / 32.0))
			var st := df._stand_at(home + way * ring / DungeonBestiary.S)
			var mid := df._stand_at(home + way * (ring - 1.4) / DungeonBestiary.S)
			if st.x < 0 or mid.x < 0 or df.wall_between(Vector3(st), home) or absf(st.y - home.y) > 1.0:
				continue
			o.cell = home
			v.world.teleport_player(v.player_actor, df.cell_to_world(Vector3(st)) + Vector3(0.0, 0.1, 0.0))
			LJ.face(v, df.cell_to_world(home))
			return true
	return false


## Up, whole, and after him.
func _rouse(o: Dictionary) -> void:
	one = String(o.id)
	(o.ai as MonsterAI).hp = (o.ai as MonsterAI).max_hp
	o.reel_t = 0.0
	o.hold_t = 0.0
	o.awake = true
	o.lurk = false


## Ten seconds of it: how near the body came to `mid`, how near to him, and whether it was seen to recoil.
func _comes(o: Dictionary, mid: Vector3, s := 10.0) -> Dictionary:
	var out := {"mid": 99.0, "him": 99.0, "from": SpellField._flat(df._body_pos(o), mid), "recoils": false}
	var end := df.sim_time + s
	var wall := Time.get_ticks_msec()
	while df.sim_time < end and Time.get_ticks_msec() - wall < 90000 and bool(o.alive):
		var p := df._body_pos(o)
		out.mid = minf(out.mid, SpellField._flat(p, mid))
		out.him = minf(out.him, SpellField._flat(p, v.player_actor.global_position))
		out.recoils = bool(out.recoils) or field.has_status(String(o.id), "awed")
		await process_frame
	out.mid = snappedf(out.mid, 0.01)
	out.him = snappedf(out.him, 0.01)
	return out


func _clear_wards() -> void:
	v.session.m9_spell_bridge._wards.clear()
	field._look_t = 0.0
	await J.frames(self, 10)


func _run() -> void:
	var j: Dictionary = await J.begin(self, "sk_magic_hallowed")
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("HG0", false, "New Journey boots the valley", String(j.get("error", "")))
		await _end(j)
		return
	v.enable_autosave = false
	await J.frames(self, 10)
	field = SpellField.of(v)
	J.grant(v, 12, 300, ["sanctity"], ["ward"])
	await J.write(self, v, [["sanctity", "ward"]])
	var staffed := await J.staff(self, v)
	var c := ValleyMagicLife.craft(v)
	var book: Array = c.bridge().spellbook_of(v.local_slot).map(func(r: Dictionary) -> String: return ValleyMagicLife.spell_name(r))
	await J.into_barrow(self, v)
	keep = true
	df = v._dungeon_foes()
	var o := _body(true) if df != null else {}
	_gate("HG0", staffed and book.size() == 1 and not o.is_empty(), "the ward in the book, one of the dead below", "book %s, in the barrow %s, %s" % [book, v._in_dungeon, o.get("id", "none")])
	if o.is_empty() or book.is_empty():
		await _end(j)
		return

	var home: Vector3 = o.cell
	var hero := v.player_actor
	var edge := float(SpellField.shape("ward").width_m) + float(o.radius)
	# ---- a ward that stands already
	one = ""
	var placed := _face_off(o, home, 5.0)
	await J.frames(self, 4)
	field.strike(v.local_slot, {"substance": "sanctity", "form": "ward", "modifiers": [], "intensity_mult": 1.0, "lifetime_mult": 1.0}, hero.global_position, hero.global_position)
	await J.frames(self, 6)
	var up := field._stood.size()
	_rouse(o)
	var a := await _comes(o, hero.global_position)
	_gate("HG1", placed and up == 1 and float(a.mid) > edge - 0.3 and float(a.mid) < edge + 0.6 and bool(a.recoils), "one of the dead comes to a standing ward and stops there",
		"%s set %.1f m off, came to %.2f m of the midst (its edge for him is %.2f), recoils %s" % [o.id, a.from, a.mid, edge, a.recoils])
	await _clear_wards()

	# ---- cast by the key, and he steps into it
	one = ""
	o.reel_t = 30.0
	_face_off(o, home, 5.0)
	await J.ready(self, v, String(book[0]))
	J.fill(v)
	await J.look(self, v, df.cell_to_world(home) + Vector3(0.0, 0.3, 0.0))
	var r := await J.cast(self, v, 6000)
	var mid: Vector3 = field._stood[0].pos if not field._stood.is_empty() else Vector3.INF
	if mid.is_finite():
		await LJ.walk_to(self, v, mid, 0.0)
	o.cell = home
	_rouse(o)
	var b := await _comes(o, mid)
	_gate("HG2", bool(r.get("ok", false)) and mid.is_finite() and float(b.mid) > edge - 0.3 and float(b.mid) < edge + 0.6 and bool(b.recoils), "the same before the ward he has cast himself",
		"cast %s; set %.1f m off, came to %.2f m of its midst, recoils %s" % [r.get("ok", r.get("why", "no")), b.from, b.mid, b.recoils])

	# ---- planted: the same ground with nothing on it
	await _clear_wards()
	field._drop(String(o.id), "awed")              # (what the last one left on it has run out)
	o.cell = home
	_rouse(o)
	var n := await _comes(o, hero.global_position)
	_gate("HG3", float(n.mid) < edge - 0.3 and not bool(n.recoils), "planted: without the ward it walks over that ground to him", "came to %.2f m" % n.mid)

	# ---- the living
	var g := _body(false)
	if g.is_empty():
		print("NOTE HG4 no goblin below in this journey: not counted here (test_sk_magic_bodies_keys BK13 has it)")
	else:
		one = ""
		var ghome: Vector3 = g.cell
		var ok := _face_off(g, ghome, 4.0)
		o.reel_t = 30.0
		await J.frames(self, 4)
		field.strike(v.local_slot, {"substance": "sanctity", "form": "ward", "modifiers": [], "intensity_mult": 1.0, "lifetime_mult": 1.0}, hero.global_position, hero.global_position)
		_rouse(g)
		var l := await _comes(g, hero.global_position)
		_gate("HG4", ok and float(l.mid) < float(SpellField.shape("ward").width_m) + float(g.radius) - 0.2 and not bool(l.recoils), "the living walk over it", "%s came to %.2f m of its midst" % [g.id, l.mid])
	await _end(j)

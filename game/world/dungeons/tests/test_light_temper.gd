extends SceneTree
## What a flame does to those who live in the dark (LightTemper, data: monsters/light.json), with one goblin of the Hollowbone
## warren given each temper in turn.
##   LT1  it does not come nearer than keep_m to a hero with a torch until its nerve is up (planted: his torch out, it closes)
##   LT2  after nerve_s it dares: a blow begins although the torch burns
##   LT3  who hurts it makes it forget the flame
##   LT8  by day a torch frightens nobody
##   LT4  a torch on the wall between them bars no way
##   LT9  a blow with a flame in the other hand sets alight who is dry as tinder: it gives way though it was hurt, and strikes no
##        blow while it burns; put out, it is a while before it catches again (planted: without the row; without the torch)
##   LT5  at peace a seeker goes to the flame it can see, and stays home where there is none
##   LT6  a seeker forgets a hero who has put his light out while another burns, and not one who still carries his
##   LT7  every species of the table lives (data/monsters/species.json), and no lord is in it
## godot --headless --path game --script res://world/dungeons/tests/test_light_temper.gd

const Rig := preload("res://world/dungeons/tests/ws8b_barrow_rig.gd")
const DT := 1.0 / 60.0
const SHUNS := {"shuns": {"keep_m": 3.0, "nerve_s": 5.0, "dash_s": 3.0, "rage_s": 5.0}}
const TINDER := {"shuns": {"keep_m": 3.0, "nerve_s": 5.0, "dash_s": 3.0, "rage_s": 5.0}, "catches": {"keep_m": 4.0, "back_mps": 2.2, "again_s": 12.0, "thrown_m": 0.9}}
const SEEKS := {"seeks": {"from_m": 14.0, "near_m": 1.1, "lose_s": 1.0}}

var _pass := 0
var _fail := 0
var _main := {}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String, got := "") -> void:
	print("  [%s] [%s] %s -- %s" % ["PASS" if ok else "FAIL", id, what, got])
	if ok:
		_pass += 1
	else:
		_fail += 1


## One goblin with `temper` in the warren's middle, `apart` metres from the hero.
func _stage(temper: Dictionary, apart: float) -> Dictionary:
	var holder := Node3D.new()
	root.add_child(holder)
	var best := Rig.bestiary(holder, _main, false)
	var hero := Rig.hero(holder, 0, 2601)
	var plan: DungeonGrammar.Plan = _main.built.plan
	var r: Dictionary = plan.rooms[plan.lairs["goblin_tribe"]]
	var mid := Vector3i((r.lo.x + r.hi.x) / 2, r.floor_y, (r.lo.z + r.hi.z) / 2)
	var rec := Rig.first(best, "goblin_tribe")
	Rig.freeze_others(best, [String(rec.id)])
	hero.global_position = best.cell_to_world(Vector3(mid))
	rec.cell = Vector3(Rig.stand_at_range(_main.reach, mid, apart - 0.4, apart + 0.4, apart))
	rec.home = rec.cell
	rec["rise_anim_t"] = -1.0
	rec["abed"] = false
	rec["light_temper"] = temper
	best.light_here = LightHere.new()
	return {holder = holder, best = best, hero = hero, rec = rec}


## Runs it `secs`; the nearest it came and when its first blow began (-1: none).
func _watch(s: Dictionary, secs: float, torch: bool) -> Dictionary:
	var best: DungeonBestiary = s.best
	var hero: RigActor = s.hero
	var rec: Dictionary = s.rec
	var out := {near = INF, blow = -1.0}
	for i in int(secs / DT):
		if torch:
			best.light_here.carry(0, hero.global_position + Vector3(0.3, 1.4, 0.2), 9.0)
		hero.hp = 100.0
		hero.vitals.hp = 100.0
		best.tick_combat(DT, Rig.rows(hero))
		out.near = minf(out.near, best.cell_to_world(rec.cell).distance_to(hero.global_position))
		if out.blow < 0.0 and (rec.ai as MonsterAI).state == &"telegraph":
			out.blow = i * DT
	return out


func _run() -> void:
	print("=== LIGHT TEMPER ===")
	_main = Rig.build(42)
	var a := _stage(SHUNS, 4.0)
	var lit := _watch(a, 4.5, true)
	var b := _stage(SHUNS, 4.0)
	var dark := _watch(b, 4.5, false)
	_ok("LT1", lit.near > 2.6 and lit.blow < 0.0 and dark.near < 2.2 and dark.blow >= 0.0, "It keeps off a burning torch, and comes at him when it is out", "lit %s, dark %s" % [lit, dark])
	var dares := _watch(a, 9.0, true)
	_ok("LT2", dares.blow >= 0.0, "Its nerve rises: it dares although the torch burns", str(dares))
	(a.holder as Node).free()
	(b.holder as Node).free()
	var c := _stage(SHUNS, 3.4)
	_watch(c, 1.5, true)
	(c.rec as Dictionary).hurt_t = 0.0
	var hurt := _watch(c, 3.4, true)
	_ok("LT3", hurt.blow >= 0.0, "Who hurts it makes it forget the flame", str(hurt))
	(c.holder as Node).free()
	var e := _stage(SHUNS, 4.0)
	(e.best as DungeonBestiary).light_here.daylight = func(_p: Vector3) -> float: return 1.0
	var day := _watch(e, 4.5, true)
	_ok("LT8", day.blow >= 0.0, "By day a torch frightens nobody", str(day))
	(e.holder as Node).free()
	var d := _stage(SHUNS, 4.0)
	var hp: Vector3 = (d.hero as RigActor).global_position
	var way: Vector3 = (d.best as DungeonBestiary).cell_to_world((d.rec as Dictionary).cell) - hp
	(d.best as DungeonBestiary).light_here.set_group("w", [{pos = hp + way.normalized() * 2.6 + Vector3(0, 1.8, 0), reach_m = 8.0, strength = 1.0}])
	var past := _watch(d, 4.5, false)
	_ok("LT4", past.blow >= 0.0, "A torch on the wall between them bars no way", str(past))
	(d.holder as Node).free()
	_tinder()
	_seekers()
	var species: Dictionary = (DataRoot.load_json("monsters/species.json") as Dictionary)["species"]
	var strange: Array = []
	var rows: Dictionary = ThemeData.table(LightTemper.TABLE)["species"]
	for sp: String in rows:
		if not species.has(sp) or sp.begins_with("boss_"):
			strange.append(sp)
	_ok("LT7", rows.size() >= 4 and strange.is_empty(), "Every species of the table is one there is, and none is a lord", "%d rows %s" % [rows.size(), strange])
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_pass, _pass + _fail, _fail])
	quit(1 if _fail > 0 else 0)


class HostWorld extends RefCounted:
	var light_here: LightHere = null


class Host extends Node3D:                       # what a blow in the open valley is told of (LightTemper.struck, SpellField)
	var player_actor: RigActor = null
	var world: HostWorld = HostWorld.new()
	var _in_dungeon := true
	var below: DungeonBestiary = null

	func _dungeon_foes() -> DungeonBestiary:
		return below


func _tinder() -> void:
	var table: Dictionary = ThemeData.table(LightTemper.TABLE)["species"]
	var got := {}
	for how: String in ["burns", "no row", "no torch"]:
		var s := _stage(TINDER, 1.6)
		var best: DungeonBestiary = s.best
		var rec: Dictionary = s.rec
		var host := Host.new()
		(s.holder as Node).add_child(host)
		host.player_actor = s.hero
		host.world.light_here = best.light_here
		host.below = best
		if how != "no row":
			table[String(rec.species)] = TINDER
		if how != "no torch":
			best.light_here.carry(0, (s.hero as RigActor).global_position + Vector3(0.3, 1.4, 0.2), 9.0)
		(rec.ai as MonsterAI).hp = 500.0
		var blow := {"hit": true, "blocked": false, "target_kind": String(rec.species), "target_id": String(rec.id)}
		var lit := LightTemper.struck(host, 0, blow, Vector3.FORWARD)
		(rec["hurt_t"]) = 0.0
		var saw := _watch(s, 3.0, how != "no torch")
		var off := best.cell_to_world(rec.cell).distance_to((s.hero as RigActor).global_position)
		SpellField.of(host)._drop(String(rec.id), "burning")                # put out
		got[how] = {lit = lit, blow = saw.blow, off = snappedf(off, 0.1), again = LightTemper.struck(host, 0, blow, Vector3.FORWARD)}
		table.erase(String(rec.species))
		(s.holder as Node).free()
	var b: Dictionary = got["burns"]
	_ok("LT9", b.lit and b.blow < 0.0 and b.off > 3.0 and not b.again, "Set alight by a blow with a torch in the other hand it gives way and strikes no blow, and does not catch again at once", str(b))
	_ok("LT9", ["no row", "no torch"].all(func(h: String) -> bool: return not got[h].lit and got[h].blow >= 0.0), "planted: who is not of tinder, or struck without a flame, fights on", str(got))


func _seekers() -> void:
	var went: Array[float] = []
	for burns: bool in [true, false]:
		var s := _stage(SEEKS, 3.0)
		var best: DungeonBestiary = s.best
		var rec: Dictionary = s.rec
		var lamp := (s.hero as RigActor).global_position
		(s.hero as RigActor).global_position += Vector3(0.0, 0.0, 400.0)       # he is far away
		if burns:
			best.light_here.set_group("w", [{pos = lamp + Vector3(0, 1.6, 0), reach_m = 9.0, strength = 1.0}])
		for i in int(6.0 / DT):
			best.tick_combat(DT, Rig.rows(s.hero as RigActor))
		var at := best.cell_to_world(rec.cell)
		went.append(Vector2(at.x - lamp.x, at.z - lamp.z).length())
		(s.holder as Node).free()
	_ok("LT5", went[0] < 1.6 and went[1] > 2.4, "A seeker at peace goes to the flame, and stays where there is none", "%.2f m from it, without it %.2f" % [went[0], went[1]])
	var lost: Array[bool] = []
	for his: bool in [false, true]:
		var s := _stage(SEEKS, 4.0)
		var best: DungeonBestiary = s.best
		var rec: Dictionary = s.rec
		rec.awake = true
		best.light_here.set_group("w", [{pos = best.cell_to_world(rec.cell) + Vector3(0.0, 1.8, 0.0), reach_m = 3.0, strength = 1.0}])
		if his:
			best.light_here.carry(0, (s.hero as RigActor).global_position + Vector3(0.3, 1.4, 0.2), 9.0)
		var gone := false
		for i in 25:
			rec.cell = Vector3(rec.home)
			gone = gone or LightTemper.forgets(best, rec, s.hero as RigActor)
		lost.append(gone)
		(s.holder as Node).free()
	_ok("LT6", lost[0] and not lost[1], "It forgets one who has put his light out, not one who carries it", str(lost))

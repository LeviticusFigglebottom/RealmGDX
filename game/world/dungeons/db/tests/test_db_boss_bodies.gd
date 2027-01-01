extends SceneTree
## Cloud DB: a boss's own body in his fight (docs/cloud/db/BOSSES.md "Their own bodies"): what the creatures' files say of it
## (MonsterLook.reach, DungeonBestiary.show_phase) is put in by the test, as those come with the bodies.
##   BB1  a borrowed body, or files that say nothing: his blows reach as far as they always did
##   BB2  a body that says how far it is drawn: plain, heavy and sweep hurt that far and a hand's breadth more, and he comes
##        as near as the shorter of plain and heavy
##   BB3  a new phase: a body with faces is shown it once, stands for the time it takes, faces the hero whichever way he
##        goes and winds nothing up; a body without is staggered as before
##   BB4  the phase is in the save: loaded, he has the face of it and the health that phase begins at, never less than he
##        had; who left the fight finds him whole; a save without the field is as it was, byte for byte
##   BB5  a hall too low, for the rule or for him, reads "low" and only drops what needs the height: he fights on in it
##   BB6  an arm he lost to his own false stroke (rec.maimed_s) leaves him the plain blow alone (planted beside it: whole)
##   BX   one stroke is one stroke: in mid-swing, from behind, in his last phase, at most `deal_k_max` plain blows (planted: more)
##   BB7  every body a boss is given by name is there, so that no join loses one unseen (planted: a name nobody has)
##   planted: BF1 one reach for every blow is caught by BB2's measure; BF2 a boss who turns his face and strikes meanwhile;
##        BF3 a load that gives him less health than he was left with
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_boss_bodies.gd

const Duels := preload("res://world/dungeons/db/tests/test_db_boss_duels.gd")
const SLOT := 1
const DT := 1.0 / 30.0
const DRAWN := {"plain": 2.4, "heavy": 3.1, "sweep": 4.0}

var _passed := 0
var _failed := 0


class Look extends RefCounted:
	var high := 3.0
	func reach(_creature: String) -> Dictionary:
		return DRAWN
	func needs(_creature: String) -> Dictionary:
		return {"high": high, "half": 1.5}


class Faces extends RefCounted:
	var shown: Array = []
	func show_phase(_rec: Dictionary, n: int, takes_s: float) -> void:
		shown.append([n, takes_s])


func _ok(id: String, cond: bool, what: String) -> void:
	_passed += int(cond)
	_failed += int(not cond)
	print("  [%s] [%s] %s" % ["PASS" if cond else "FAIL", id, what])


## Which lords' own bodies (`body` in data/dungeons/db/bosses.json) are not all there: the figure's file, its bake, or its row among
## the species, without which the game gives him a borrowed one. NOT_MADE: named there already, not made yet.
const NOT_MADE := ["boss_smuggler_queen", "boss_gaoler", "boss_sapper_captain"]

static func gone(bosses: Array, species: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for b: Dictionary in bosses:
		var id := String(b.get("body", ""))
		if id == "" or id in NOT_MADE:
			continue
		if not FileAccess.file_exists(DataRoot.path("creatures/%s.json" % id)):
			out.append(id + ": no figure")
		elif not ResourceLoader.exists("res://creatures/baked/%s.res" % id):
			out.append(id + ": no bake")
		elif not species.has(id):
			out.append(id + ": no row among the species")
	return out


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(900.0).timeout.connect(func() -> void:
		print("FAIL watchdog")
		quit(2))
	_run.call_deferred()


var world: DelveBotWorld
var vs: ValleySession
var plan: Dictionary
var prep: Dictionary
var bot: DelveBot
var bl: DbBossLive


## His level stands anew, the hero in his hall `gap_m` before him, the fight not yet begun.
func _stand(as_saved := false) -> void:
	if bot != null:
		bot._teardown()
	if not as_saved:
		DbBossLive.forget(vs)
	world.set_sites([{site_id = String(plan.site_id), plan = plan, slot = SLOT}])
	bot = DelveBot.new(world, String(plan.site_id), "steady", DelveBotRun.config(), {}, 5)
	bot._spawn_hero()
	var lv := int(DbBossBook.boss_pack(plan).get("level", 0))
	var pr := prep.duplicate()
	for k: String in ["roster", "best_pre", "occupants", "pack_bodies"]:
		if pr.get(k) is Array or pr.get(k) is Dictionary:
			pr[k] = pr[k].duplicate(true)
	world.site_dungeons._pending[SLOT] = {lv: {level = lv, plan = plan, task = -1, out = [pr], slain = [], steps = null, ctx = {}, ready = false}}
	world.mount(SLOT, lv)
	bot.level = lv
	bl = bot.boss_live()
	bot.hero.global_position = bl.best.cell_to_world(bl.boss_rec().cell) + Vector3(0.0, 0.0, 4.0)


func _rows() -> Array:
	return [{slot = bot.pslot, actor = bot.hero, untouchable = false}]


func _tick(s: float) -> void:
	var t := 0.0
	while t < s:
		bl.best.tick_combat(DT, _rows())
		bl.step()
		t += DT


## How far from his middle a blow of `shape` still hurts, to 5 cm, over open floor.
func _hurts_to(shape: String) -> float:
	var rec := bl.boss_rec()
	bl._shape(rec, bl.fight.shape("" if shape == "plain" else shape))
	var far := 0.0
	var me := bl.best.cell_to_world(rec.cell)
	var walls := bl.best._walls
	bl.best._walls = null
	for i in range(10, 130):
		var d := i * 0.05
		bot.hero.vitals.reset()
		bot.hero.global_position = me + Vector3(sin(float(rec.yaw)), 0.0, cos(float(rec.yaw))) * d
		if String(bl.best._blow(rec, bot.hero, 1.0).result) != "missed":
			far = d
	bl.best._walls = walls
	return far


static func as_drawn(got: Dictionary, size_k: float) -> bool:
	return DRAWN.keys().all(func(k: String) -> bool: return absf(float(got[k]) - float(DRAWN[k]) * size_k - DbBossLive.SEEN_MORE_M) <= 0.08)


## A new phase, the hero walking round him for `s`: {wound_up, off (the most he looked past the hero, degrees), left (health share)}
func _new_phase(s: float, fault := false) -> Dictionary:
	var rec := bl.boss_rec()
	var ai: MonsterAI = rec.ai
	_tick(1.6)
	var share := float((bl.fight.phases()[1] as Dictionary).at) - 0.02
	ai.hp = ai.max_hp * share
	bl.on_hit({target_id = bl.boss_id, slot = bot.pslot, defeated = false})
	if fault:
		bl.turns_until = -1.0
		rec.reel_t = 0.0
	var me := bl.best.cell_to_world(rec.cell)
	var wound := 0
	var off := 0.0
	var t := 0.0
	var swings := bl.swing_n
	while t < s:
		var a := t * 0.9
		bot.hero.vitals.reset()
		bot.hero.global_position = me + Vector3(sin(a), 0.0, cos(a)) * 1.6
		bl.best.tick_combat(DT, _rows())
		bl.step()
		t += DT
		var to := bot.hero.global_position - bl.best.cell_to_world(rec.cell)
		off = maxf(off, rad_to_deg(absf(angle_difference(float(rec.yaw), atan2(to.x, to.z)))))
		wound = maxi(wound, bl.swing_n - swings)
	return {wound_up = wound, off = off, left = share, kind = String(rec.reel_kind)}


func _run() -> void:
	print("== test_db_boss_bodies ==")
	var bosses: Array = DbBossBook.data().get("bosses", [])
	var named := bosses.filter(func(b: Dictionary) -> bool: return String(b.get("body", "")) != "" and not String(b.body) in NOT_MADE).size()
	var gone_now := gone(bosses, DbBossBook.species_ids())
	var fault := gone(bosses + [{"body": "boss_nobody"}], DbBossBook.species_ids())
	_ok("BB7", named >= 22 and gone_now.is_empty(), "%d bodies named, gone: %s" % [named, gone_now])
	_ok("BB7", fault.has("boss_nobody: no figure"), "planted: a body that is not there is named: %s" % [fault])
	vs = DelveBotRun.boot("")
	world = DelveBotWorld.new()
	root.add_child(world)
	world.setup(vs)
	plan = Duels.plan_for(DbBossBook.def_of("cult_hierophant"), 2, DungeonRoster.resolve_knobs({})).duplicate(true)
	plan.site_id = "bodies"
	prep = Duels.open_level(plan, int(DbBossBook.boss_pack(plan).get("level", 0)))
	# BB1 / BB2
	_stand()
	var own := DbBossBook.of_body("reach", String(bl.boss_rec().figure))
	var base := {}
	for k: String in DRAWN:
		base[k] = _hurts_to(k)
	var r0 := float(bl.boss_rec().reach_m)
	if own.is_empty():
		_ok("BB1", bl.seen.is_empty() and r0 >= 0.8 and is_equal_approx(base.plain, base.heavy) and is_equal_approx(base.heavy, base.sweep),
			"a body that says nothing: every blow to %.2f m, as before" % base.plain)
	else:
		_ok("BB1", not bl.seen.is_empty(), "this body says how far it is drawn by itself: %s" % str(own))
	DbBossBook.look = Look.new()
	_stand()
	var k1 := float(bl.boss_rec().size_k)
	var got := {}
	for k: String in DRAWN:
		got[k] = _hurts_to(k)
	_ok("BB2", as_drawn(got, k1), "drawn %s at size %.2f, hurts to %s" % [str(DRAWN), k1, str(got)])
	_ok("BF1", not as_drawn(base, k1), "planted: one reach for every blow (%s) is not as drawn" % str(base))
	# a false sweep that lands less far than the true one, and only before him
	var rec2 := bl.boss_rec()
	var into := bl.fight.shape("sweep")
	into.merge({false_reach_m = 2.6, false_cone_deg = 150.0}, true)
	var me2 := bl.best.cell_to_world(rec2.cell)
	var walls2 := bl.best._walls
	bl.best._walls = null
	var blow := func(w: Dictionary, d: float, behind: bool) -> bool:
		bl._shape(rec2, w)
		var a := float(rec2.yaw) + (PI if behind else 0.0)
		bot.hero.vitals.reset()
		bot.hero.global_position = me2 + Vector3(sin(a), 0.0, cos(a)) * d
		return String(bl.best._blow(rec2, bot.hero, 1.0).result) != "missed"
	var true_sweep := bl.fight.shape("sweep")
	var f2 := {near = blow.call(into, 2.5 * k1, false), far = blow.call(into, 3.4 * k1, false), behind = blow.call(into, 2.0 * k1, true),
		true_far = blow.call(true_sweep, 3.4 * k1, false), true_behind = blow.call(true_sweep, 2.0 * k1, true)}
	bl.best._walls = walls2
	_ok("BB2", f2.near and not f2.far and not f2.behind and f2.true_far and f2.true_behind, "a false sweep lands 2.6 m before him, the true one 4.0 m all round: %s" % str(f2))
	# an arm lost to his own false stroke: the plain blow and no other, until it is whole
	var maimed: Array = []
	var hale: Array = []
	for mf: Array in [[true, maimed], [false, hale]]:
		var fg := DbBossFight.new(DbBossBook.def_of("rime_wight"))
		fg.on_hp(0.2)
		for n6 in range(1, 25):
			var w6 := fg.windup(n6, 0.7, true, mf[0])
			(mf[1] as Array).append(String(w6.sig) + String(w6.stroke) + String((w6.into as Dictionary).get("sig", "")))
	_ok("BB6", maimed.all(func(x: String) -> bool: return x == "") and hale.has("heavy") and hale.has("heavysweep"), "maimed the rime wight strikes %d plain blows of 24; whole he has %s" % [maimed.count(""), str(hale.filter(func(x: String) -> bool: return x != "").slice(0, 4))])
	# he comes near enough for the shorter one
	bot.hero.global_position = bl.best.cell_to_world(bl.boss_rec().cell) + Vector3(0.0, 0.0, 5.0)
	var near := INF
	var hurt := false
	for _i in 600:
		bot.hero.vitals.reset()
		bl.best.tick_combat(DT, _rows())
		bl.step()
		near = minf(near, bl.best.cell_to_world(bl.boss_rec().cell).distance_to(bot.hero.global_position))
		hurt = hurt or bot.hero.hp < bot.hero.max_hp
	_ok("BB2", near <= float(DRAWN.plain) * k1 + DbBossLive.SEEN_MORE_M and hurt, "he comes to %.2f m of him and his blow lands" % near)
	DbBossBook.look = null
	# BB5: the hall of a place entered before the halls were raised: 3.6 m, and one high enough for a man but not for him
	var was_prep := prep
	var low := {}
	for hall: Array in [["low", 58, 3.0], ["his", 72, 4.9], ["high", 80, 4.9]]:
		prep = was_prep.duplicate()
		prep["built"] = (was_prep.built as Dictionary).duplicate()
		var rooms: Dictionary = (prep.built.rooms as Dictionary).duplicate()
		var rid: Variant = String(bl.card.room) if rooms.has(String(bl.card.room)) else StringName(String(bl.card.room))
		var rm: Dictionary = (rooms[rid] as Dictionary).duplicate()
		rm["hi"] = Vector3i((rm.hi as Vector3i).x, int(rm.floor_y) + int(hall[1]), (rm.hi as Vector3i).z)
		rooms[rid] = rm
		prep.built["rooms"] = rooms
		var tall := Look.new()
		tall.high = float(hall[2])
		DbBossBook.look = tall
		_stand()
		var chk := bl.arena_check
		var got5 := _new_phase(6.0)
		low[hall[0]] = {why = chk.why, drop = chk.drop, phase = bl.fight.phase, wound_up = got5.wound_up}
	prep = was_prep
	DbBossBook.look = null
	_ok("BB5", low.low.why == "low" and low.his.why == "low" and low.high.why == "" and not (low.low.drop as Array).is_empty() and (low.high.drop as Array).is_empty(), "a hall of 3.6 m is low, one of 4.5 m is low for a body of 4.9, one of 5.0 is not: %s" % str(low))
	_ok("BB5", int(low.low.phase) == 1 and int(low.low.wound_up) > 0 and int(low.his.phase) == 1 and int(low.his.wound_up) > 0, "and in a low hall the fight goes on into its phases")
	# BB3
	_stand()
	var own_figure: Variant = bl.boss_rec().get("figure", "")
	var has_face := MonsterLook.clips(String(own_figure)).has("signature")      # the lords' bodies have faces now: he is asked in a body that has none
	bl.boss_rec()["figure"] = "brown_bear"
	var plain := _new_phase(1.0)
	var was_kind := String(plain.kind)
	bl.boss_rec()["figure"] = own_figure
	if has_face:
		_stand()
		_ok("BB3", String(_new_phase(1.0).kind) == "" and bl.turns_until > 0.0, "his own body has one, and turns it instead (%s)" % own_figure)
	var f := Faces.new()
	DbBossLive.faces = f
	_stand()
	var turn := _new_phase(DbBossLive.TURN_S - 0.1)
	_ok("BB3", f.shown == [[1, DbBossLive.TURN_S]] and int(turn.wound_up) == 0 and float(turn.off) < 25.0,
		"shown %s; %d wind-ups while it turned, never more than %.0f degrees off him" % [str(f.shown), int(turn.wound_up), float(turn.off)])
	_ok("BB3", was_kind == "staggered", "a body without faces is staggered (%s)" % was_kind)
	var before := bl.swing_n
	for _i in 300:
		bot.hero.vitals.reset()
		bl.best.tick_combat(DT, _rows())
		bl.step()
	_ok("BB3", bl.swing_n > before, "and then he fights on (%d blows in ten seconds)" % (bl.swing_n - before))
	_stand()
	var bad := _new_phase(DbBossLive.TURN_S - 0.1, true)
	_ok("BF2", int(bad.wound_up) > 0, "planted: one who does not wait for his face winds up %d times" % int(bad.wound_up))
	DbBossLive.faces = null
	# BB4
	var save := SiteDungeonSave.of(vs)
	_ok("BB4", save.boss_phase("bodies") == 1, "the save knows the phase (%d)" % save.boss_phase("bodies"))
	var doc: Dictionary = JSON.parse_string(JSON.stringify(save.save_shared_dict()))
	var left := float((bl.boss_rec().ai as MonsterAI).hp)
	save.set_boss_phase("bodies", 0)
	var whole := JSON.stringify(save.save_shared_dict())
	_stand()
	var full := float((bl.boss_rec().ai as MonsterAI).hp)
	_ok("BB4", bl.fight.phase == 0 and is_equal_approx(full, float((bl.boss_rec().ai as MonsterAI).max_hp)) and not whole.contains("boss_phase"), "with no fight on he is whole, and the save says nothing of it")
	var rd := save.load_shared_dict(doc)
	_stand(true)
	var rec := bl.boss_rec()
	var hp := float((rec.ai as MonsterAI).hp)
	_ok("BB4", bool(rd.ok) and bl.fight.phase == 1 and int(rec.get("face", 0)) == 1 and fair(hp, left, full),
		"loaded: phase %d, face %d, %.0f health of %.0f (left with %.0f)" % [bl.fight.phase, int(rec.get("face", 0)), hp, full, left])
	_ok("BF3", not fair(left * 0.5, left, full), "planted: a load that takes health from him is not fair")
	bot.hero.global_position = bl.best.cell_to_world(rec.cell) + Vector3(0.0, 0.0, 2.5)
	_tick(0.5)
	var room: Array = (bl.fight.phase_row(1).get("room", []) as Array).filter(func(a: Variant) -> bool: return not bl.fight.drop.has(a))
	_ok("BB4", bl.engaged and room.all(func(a: Variant) -> bool: return String(a) in ["adds", "ward"] or bl._room.has(String(a))), "and the fight goes on in that phase (its room: %s)" % str(room))
	DbBossLive.forget(vs)
	_stand(true)
	_ok("BB4", bl.fight.phase == 0 and is_equal_approx(float((bl.boss_rec().ai as MonsterAI).hp), full), "who left the fight finds him whole")
	_cap()
	bot._teardown()
	world.release()
	root.remove_child(world)
	world.free()
	vs.release()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_passed, _passed + _failed, _failed])
	quit(0 if _failed == 0 else 1)


## Fair to the boss: no less than he was left with, and no more than whole.
static func fair(hp: float, left: float, full: float) -> bool:
	return hp >= left and hp < full


## BX: one stroke is one stroke. The hero in mid-swing, his back to the lord, the lord's heaviest shape in his last phase: what
## lands is no more than bosses.json `deal_k_max` plain blows; with the rule taken off (planted) it is.
func _cap() -> void:
	_stand()
	var rec := bl.boss_rec()
	var plain := float((rec.ai as MonsterAI).species_data["stats"]["damage"])
	var most := plain * float((DbBossBook.rules().body_band as Dictionary).deal_k_max)
	rec["deal_k"] = 2.0
	rec["blow_cone_deg"] = 0.0
	var got: Array = []
	for capped: bool in [true, false]:
		var was: float = rec.blow_max
		if not capped:
			rec.erase("blow_max")
		var at := bl.best.cell_to_world(rec.cell)
		bot.hero.global_position = at + Vector3(0.0, 0.0, 1.5)
		bot.hero.rotation.y = 0.0                      # away from him
		bot.hero.fsm.state = ActionFSM.State.WINDUP
		bot.hero.vitals.hp = bot.hero.vitals.max_hp
		got.append(float(bl.best._blow(rec, bot.hero, plain).get("damage", 0.0)))
		rec["blow_max"] = was
	_ok("BX", got[0] > plain and got[0] <= most + 0.01, "a stroke that finds him in mid-swing weighs %.0f, at most %.0f (two plain blows)" % [got[0], most])
	_ok("BX", got[1] > most + 0.01, "planted: without the rule it weighs %.0f" % got[1])

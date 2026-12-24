extends SceneTree
## Cloud DB: who shoots at a boss from where no way leads (the PC dungeons lane's bow bot found Briar shot dead from the
## root stair under her window, and she never struck). The real levels laid out by hand, a hero who stands at the
## window and shoots an arrow each 1.6 s whenever he has a clear line; arrows hurt as they always do.
##   AR1 Briar (the Borrowed Supper): a one-way door is hers to open: she opens it, it is open in the save, she comes to
##       the archer and strikes
##   AR2 Ysolde (the Widow's Light): no door helps her: she leaves the line and is not worn down from there
##   AR3 when the archer comes to where a way leads, she comes for him
## Planted: AP1, AP2 without the rule Briar never comes and Ysolde goes on being shot.
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_archer.gd

const SLOT := 1
const DT := 0.05
const EVERY_S := 1.6

var _pass := 0
var _fail := 0


func _ok(id: String, cond: bool, what: String) -> void:
	print("  [%s] [%s] %s" % ["PASS" if cond else "FAIL", id, what])
	_pass += int(cond)
	_fail += int(not cond)


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(900.0).timeout.connect(func() -> void:
		print("FAIL watchdog")
		quit(2))
	_run.call_deferred()


## The archer in room `from` of the dungeon `id` for `secs`: what came of it.
func _shoot(id: String, from: String, secs: float, then_near := false) -> Dictionary:
	var vs := DelveBotRun.boot("")
	var plan := SitePresetProof.plan_for(id)
	var w := DelveBotWorld.new()
	root.add_child(w)
	w.setup(vs)
	w.set_sites([{site_id = plan.site_id, plan = plan, slot = SLOT}])
	w.mount(SLOT, int(DbBossBook.boss_pack(plan).get("level", 0)))
	var sd := w.site_dungeons
	var live := sd.state(SLOT).get("boss", null) as DbBossLive
	var best := sd.state(SLOT).bestiary as DungeonBestiary
	var rec := live.boss_rec()
	var ai: MonsterAI = rec.ai
	# the place of that room nearest to him with a clear line
	var at := Vector3.INF
	var him := best.cell_to_world(rec.cell)
	for i: int in best.paths.graph.get_point_ids():
		var c := best.paths.graph.get_point_position(i)
		var p := best.cell_to_world(c)
		if sd.room_at(SLOT, p) == from and not best.wall_between(c, Vector3(rec.cell)) and (not at.is_finite() or p.distance_to(him) < at.distance_to(him)):
			at = p
	var out := {seen = at.is_finite(), shots = 0, near = INF, struck = 0, hp = 1.0, sight = 0.0, opened = false, back = INF}
	if at.is_finite():
		var mat := StandardMaterial3D.new()
		var hero := RigWorld.spawn_actor(w, at, 0.0, mat, mat, {}, &"blade", 90001)
		hero.slot = 0
		hero.set_physics_process(false)
		best.enemy_attack_resolved.connect(func(ev: Dictionary) -> void:
			if String(ev.get("attacker_id", "")) == live.boss_id and not String(ev.get("result", "")) in ["missed"]:
				out.struck += 1)
		var rows := [{slot = 0, actor = hero, untouchable = false}]
		var next := 0.0
		var t := 0.0
		var late := 0
		var late_seen := 0
		while t < secs and bool(rec.alive):
			t += DT
			best.tick_combat(DT, rows)
			live.step()
			hero.vitals.reset()
			var clear := not best.wall_between(Vector3(rec.cell), best.world_to_cell(hero.global_position))
			out.near = minf(float(out.near), best.cell_to_world(rec.cell).distance_to(hero.global_position))
			if t > secs * 0.4:
				late += 1
				late_seen += int(clear)
			if clear and t >= next:
				next = t + EVERY_S
				out.shots += 1
				best._damage_occupant(rec, 22.0, "pierce", 0, Vector3.FORWARD, 50, "arrow")
		out.hp = ai.hp / ai.max_hp
		out.sight = float(late_seen) / maxf(late, 1.0)
		out.opened = not (SiteDungeonSave.of(vs).site_state(String(plan.site_id)).get("oneways_opened", []) as Array).is_empty()
		if then_near and bool(rec.alive):
			hero.global_position = live._centre_world()
			t = 0.0
			while t < 25.0 and float(out.back) > 2.5:
				t += DT
				best.tick_combat(DT, rows)
				live.step()
				hero.vitals.reset()
				out.back = minf(float(out.back), best.cell_to_world(rec.cell).distance_to(hero.global_position))
		w.remove_child(hero)
		hero.free()
	w.release()
	root.remove_child(w)
	w.free()
	vs.release()
	return out


func _say(o: Dictionary) -> String:
	return "%d arrows found him, health left %d%%, nearest %.1f m, struck %d times, in the line %d%% of the later time" % [int(o.shots), int(100.0 * float(o.hp)), float(o.near), int(o.struck), int(100.0 * float(o.sight))]


func _run() -> void:
	print("== test_db_archer ==")
	var a := _shoot("borrowed_supper", "L0R00", 20.0)
	_ok("AR1", bool(a.seen) and bool(a.opened) and float(a.near) < 3.0 and int(a.struck) > 0, "Briar opens her door and comes: " + _say(a))
	var b := _shoot("widows_light", "L0R03", 45.0, true)
	_ok("AR2", bool(b.seen) and float(b.sight) < 0.35 and float(b.hp) > 0.5, "Ysolde leaves the line: " + _say(b))
	_ok("AR3", float(b.back) <= 2.5, "met in her own room she comes for him (%.1f m)" % float(b.back))
	DungeonBestiary.from_afar = false
	var pa := _shoot("borrowed_supper", "L0R00", 20.0)
	var pb := _shoot("widows_light", "L0R03", 45.0)
	DungeonBestiary.from_afar = true
	_ok("AP1", not bool(pa.opened) and int(pa.struck) == 0, "planted: without the rule Briar never comes: " + _say(pa))
	_ok("AP2", float(pb.sight) > 0.35 or float(pb.hp) < float(b.hp) - 0.1, "planted: without the rule Ysolde goes on being shot: " + _say(pb))
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_pass, _pass + _fail, _fail])
	quit(0 if _fail == 0 else 1)

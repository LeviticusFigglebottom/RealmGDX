class_name BossCaster
extends RefCounted
## Cloud SK magic: the one spell of a dungeon boss that casts (data/dungeons/db/boss_casts.json names him and his row of
## data/magic/walked.json foes.casters), on cloud DB's own fight model. DbBossLive.step calls `tick` once a look; all it
## holds is on that node (META), so a boss that is not named here costs one dictionary look-up and is untouched.
##
## He casts between his blows, never over one, and never while another of the room winds up: the bestiary's own hold
## (hold_t, windup_s) is the wind-up, so the lock-on row, the telegraph ring and the raised body are the ones every blow
## has. The spell is shown long (foes.spells windup_s), flies slowly on a straight line to where the hero stood when he
## committed to it (commit_s before it leaves the hand), and is answered as a hedge-caster's is: stepped out of, dodged through, taken on the guard, turned by a
## ward, stopped by a wall, or broken in the hand by a heavy blow or by breaking his poise (then he reels open_s).

const META := &"boss_caster"
const CASTS_REL := "dungeons/db/boss_casts.json"
const HAND_TOP_M := 1.35
const HOLD_ON_S := 0.1

var caster: FoeCaster = null
var bolts: Array[Dictionary] = []     # {node, spell, from, passed}
var next_at := -1.0
var ends_at := -1.0                   # sim_time the wind-up runs out; -1: none
var last := ""                        # what came of the last one (tests, a fight log)
var _windup0 := 0.6
var _was := -1.0
var _aim := Vector3.INF               # where his mark stood when he committed
var _live: WeakRef = null

static var _casts: Dictionary = {}


static func casts() -> Dictionary:
	if _casts.is_empty():
		var d: Variant = DataRoot.load_json(CASTS_REL)
		_casts = (d as Dictionary).get("bosses", {}) if d is Dictionary else {}
	return _casts


## The boss's caster, made on first need; null for a boss that casts nothing or a journey without casters.
static func of(live: DbBossLive) -> BossCaster:
	if live.has_meta(META):
		return live.get_meta(META) as BossCaster
	var b: BossCaster = null
	var row := String(casts().get(String(live.card.get("id", "")), ""))
	if row != "" and live.best != null:
		var knobs: Dictionary = preload("res://core/journey_knobs.gd").of_node(live) if live.is_inside_tree() else {}
		var c := FoeCaster.make(row, int(live.plan.get("seed", 0)) & 0x7FFFFFFF, int(live.plan.get("seed", 0)), knobs)
		if c != null:
			b = BossCaster.new()
			b.caster = c
			b._live = weakref(live)
			live.best.combat_hit.connect(b._on_hit)
	live.set_meta(META, b)
	return b


static func tick(live: DbBossLive, rec: Dictionary, who: Dictionary, now: float) -> void:
	var zzt := Time.get_ticks_usec()
	var b := of(live)
	zzt = LoadTrace.zz(zzt, "boss_caster.gd tick:58")
	if b != null:
		b.step(live, rec, who, now)


func step(live: DbBossLive, rec: Dictionary, who: Dictionary, now: float) -> void:
	var zzt := Time.get_ticks_usec()
	var dt := clampf(now - _was, 0.0, 0.25) if _was >= 0.0 else 0.0
	zzt = LoadTrace.zz(zzt, "boss_caster.gd step:64")
	_was = now
	zzt = LoadTrace.zz(zzt, "boss_caster.gd step:65")
	caster.rest(dt)
	zzt = LoadTrace.zz(zzt, "boss_caster.gd step:66")
	caster.tick_touches(dt)
	zzt = LoadTrace.zz(zzt, "boss_caster.gd step:67")
	_fly(live, dt)
	zzt = LoadTrace.zz(zzt, "boss_caster.gd step:68")
	if next_at < 0.0:
		next_at = now + float(caster.row.get("first_s", 4.0))
	zzt = LoadTrace.zz(zzt, "boss_caster.gd step:70")
	if ends_at >= 0.0:
		_winding(live, rec, who, now, dt)
		return
	zzt = LoadTrace.zz(zzt, "boss_caster.gd step:73")
	if now < next_at or who.is_empty() or not _free(live, rec):
		return
	zzt = LoadTrace.zz(zzt, "boss_caster.gd step:75")
	var hero := who.get("actor") as RigActor
	zzt = LoadTrace.zz(zzt, "boss_caster.gd step:76")
	if hero == null or hero.is_down() or bool(who.get("untouchable", false)):
		return
	zzt = LoadTrace.zz(zzt, "boss_caster.gd step:78")
	var me := live.best.cell_to_world(rec.cell)
	zzt = LoadTrace.zz(zzt, "boss_caster.gd step:79")
	var sp := caster.pick(Vector2(hero.global_position.x - me.x, hero.global_position.z - me.z).length())
	zzt = LoadTrace.zz(zzt, "boss_caster.gd step:80")
	if sp.is_empty() or live.best.wall_between(Vector3(rec.cell), live.best.world_to_cell(hero.global_position)) or not caster.begin(sp):
		return
	zzt = LoadTrace.zz(zzt, "boss_caster.gd step:82")
	var s := FoeCaster.windup_s(sp)
	zzt = LoadTrace.zz(zzt, "boss_caster.gd step:83")
	_windup0 = float(rec.windup_s)
	zzt = LoadTrace.zz(zzt, "boss_caster.gd step:84")
	rec.windup_s = s + HOLD_ON_S                        # (held a breath past it, so no blow of his begins on the tick it flies)
	zzt = LoadTrace.zz(zzt, "boss_caster.gd step:85")
	rec.hold_t = rec.windup_s
	zzt = LoadTrace.zz(zzt, "boss_caster.gd step:86")
	ends_at = now + s
	zzt = LoadTrace.zz(zzt, "boss_caster.gd step:87")
	_aim = Vector3.INF
	zzt = LoadTrace.zz(zzt, "boss_caster.gd step:88")
	rec["guard_break_blow"] = false                     # (his last stroke may have been one no guard holds: this one a guard does)
	zzt = LoadTrace.zz(zzt, "boss_caster.gd step:89")
	live._say(FoeCaster.word("tell", String(sp.school), {"name": String(rec.display_name)}))
	zzt = LoadTrace.zz(zzt, "boss_caster.gd step:90")
	live._cue(live.fight.phase if live.fight != null else 0, "cast_" + String(sp.school))


## His hands are free: up, on nothing else, and nobody else of the room is at a blow.
func _free(live: DbBossLive, rec: Dictionary) -> bool:
	return bool(rec.awake) and float(rec.hold_t) <= 0.0 and float(rec.reel_t) <= 0.0 and String(rec.special) == "" and float(rec.attack_t) < 0.0 \
		and not bool(rec.get("lurk", false)) and (rec.ai as MonsterAI).state != &"telegraph" and not live.best._token_held_by_other(rec, live.best._rows)


func _winding(live: DbBossLive, rec: Dictionary, who: Dictionary, now: float, dt: float) -> void:
	var sp := caster.casting
	if not sp.is_empty() and (float(rec.reel_t) > 0.0 or (float(rec.hold_t) <= 0.0 and now < ends_at)):
		caster.lose()                                      # a new phase, a broken ward or a parry took him out of it
	if caster.casting.is_empty():
		_over(live, rec, now)
		last = "broken"
		return
	var hero := who.get("actor") as RigActor if not who.is_empty() else null
	if hero != null and (now < ends_at - float(sp.get("commit_s", 0.0)) or _aim == Vector3.INF):
		_aim = hero.global_position                        # he turns after his mark until he commits, then the line stands
		live.best._face(rec, _aim)
	var hand := _hand(live, rec)
	if now < ends_at:
		caster.gather(live.best, _valley(live), hand, 1.0 - (ends_at - now) / maxf(float(rec.windup_s), 0.01), dt)
		return
	caster.release()
	_over(live, rec, now)
	rec.hold_t = 0.0
	rec.reel_t = maxf(float(rec.reel_t), float(sp.recover_s))      # the opening after it: he stands with an empty hand
	rec.reel_kind = "recover"
	rec.attack_t = 0.0
	if hero == null or hero.is_down() or _aim == Vector3.INF:
		return
	FoeCaster.sound(_valley(live), String(sp.school), "cast", hand)
	var node := FoeCaster.bolt(sp, hand, _aim + Vector3(0.0, FoeCaster.CHEST_M, 0.0), 9800)
	live.add_child(node)
	node.global_position = hand
	live.get_tree().create_timer(5.0).timeout.connect(node.queue_free)      # (a fight that ends another way leaves none hanging)
	last = "flying"
	bolts.append({"node": node, "spell": sp, "from": live.best.cell_to_world(rec.cell), "passed": {}})
	while bolts.size() > int(FoeCaster.rules().get("max_bolts", 6)):
		var old: Dictionary = bolts.pop_front()
		if is_instance_valid(old.node):
			(old.node as Node).queue_free()


func clear() -> void:
	for b: Dictionary in bolts:
		if is_instance_valid(b.node):
			(b.node as Node).queue_free()
	bolts.clear()


func _over(live: DbBossLive, rec: Dictionary, now: float) -> void:
	ends_at = -1.0
	next_at = now + float(caster.row.get("cool_s", 9.0))
	rec.windup_s = _windup0
	caster.let_go(live.best)


func _hand(live: DbBossLive, rec: Dictionary) -> Vector3:
	var h := clampf(live.best._height_of(rec) * 0.75, 0.9, HAND_TOP_M)
	return live.best.cell_to_world(rec.cell) + Vector3(sin(float(rec.yaw)) * FoeCaster.HAND_OUT_M, h, cos(float(rec.yaw)) * FoeCaster.HAND_OUT_M)


static func _valley(live: DbBossLive) -> Node:
	var n: Node = live
	while n != null and not (n is LivingValley):
		n = n.get_parent()
	return n


## A blow on the boss: a heavy one, or one that broke his poise, scatters the spell and he reels.
func _on_hit(hit: Dictionary) -> void:
	var live := _live.get_ref() as DbBossLive if _live != null else null
	if live == null or String(hit.get("target_id", "")) != live.boss_id:
		return
	if bool(hit.get("defeated", false)):
		clear()                                            # what he had in the air goes with him
	if not caster.struck(float(hit.get("damage", 0.0)), bool(hit.get("staggered", false)) or bool(hit.get("defeated", false))):
		return
	var rec := live.boss_rec()
	if rec.is_empty():
		return
	rec.hold_t = 0.0
	last = "broken"
	_over(live, rec, live.best.sim_time)
	if not bool(rec.alive):
		return
	rec.reel_t = maxf(float(rec.reel_t), caster.open_s())
	rec.reel_kind = "staggered"
	live._say(FoeCaster.word("broken", "", {"name": String(rec.display_name)}))


## The level's stone is voxels, not bodies of the physics world: a wall is asked of the bestiary.
func _fly(live: DbBossLive, dt: float) -> void:
	var keep: Array[Dictionary] = []
	for b: Dictionary in bolts:
		if not is_instance_valid(b.node):
			continue
		var p := b.node as RangedArrowProjectile
		var a := p.global_position
		var z := a + p.velocity * dt
		var stone := live.best.wall_between(live.best.world_to_cell(a - Vector3(0.0, FoeCaster.CHEST_M, 0.0)), live.best.world_to_cell(z - Vector3(0.0, FoeCaster.CHEST_M, 0.0)))
		var done := stone or p.flight_time > 4.0
		p.flight_time += dt
		p.global_position = z
		for r: Dictionary in live.best._rows:
			var who := r.get("actor") as RigActor
			if done or who == null or not is_instance_valid(who) or who.is_down() or bool(r.get("untouchable", false)) or (b.passed as Dictionary).has(who.get_instance_id()):
				continue
			var g := FoeCaster.gap_to(who, a, z)
			if float(g.m) > float(FoeCaster.rules().get("hit_m", 0.55)):
				continue
			b.passed[who.get_instance_id()] = true
			var info := caster.strike(b.spell, who, g.at, b.from, null, _valley(live), live.get_meta(&"ward_field") as Object if live.has_meta(&"ward_field") else null)
			last = String(info.result)
			if info.result == &"dodged":
				continue
			done = true
			if info.result == &"turned":
				live._say(FoeCaster.word("turned"))
				continue
			var ev := {"attacker_id": live.boss_id, "attacker_name": String(live.card.get("name", "")), "species": String(live.boss_rec().get("species", "")),
				"hit_pos": g.at, "spark_pos": g.at, "result": String(info.result), "hp_lost": info.hp_lost, "damage": info.damage, "guard_break": false, "source": "enemy_spell"}
			live.best.enemy_attack_resolved.emit(ev)
		if done:
			if last == "flying":
				last = "missed"
			FoeCaster.sound(_valley(live), String((b.spell as Dictionary).school), "impact", p.global_position)
			p.queue_free()
		else:
			keep.append(b)
	bolts = keep

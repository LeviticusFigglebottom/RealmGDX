extends SceneTree
## Cloud DB (docs/cloud/db/HOME_SITE.md): the great boss of the one dungeon every journey has, in the place as the valley
## builds it, on a sim clock (the way to him by keys: scenes/valley/tests/test_db_barrow_e2e.gd).
##   BK1  over several seeds he has a seat: on the floor of the last room, clear round him, away from the ways in and from
##        the others; the room his book lies in is come through before his and is not the entrance; the same seed, the same seat
##   BK2  he is the boss his row says, under a name of his own, at the first tier: its weight, and no false strokes
##   BK3  the faction's own save is byte for byte the same with him there as without; a state saved without him is taken
##   BK4  he keeps his seat while a hero stands at the door, and rises when he comes in; those of his hall draw back;
##        when he calls them they fight one at a time, the next some seconds after one has fallen
##   BK5  he is beaten by one who parries, one who dodges, one who guards; one who reads nothing falls to him
##   BK6  his fall is saved: hoard, his name in the history, his trophy; the place built again has his thing and not him
## Planted: BF1 a boss whose blows weigh nothing does not fell the stranger; BF2 counted into the faction, an older save is
## refused; BF3 one who keeps no seat is up before anybody has come in; BF4 a place without his row has nobody;
## BF5 a dodger who mostly parried is not counted as one.
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_barrow_king.gd [-- --only=duels] [--seed=N]

const DUELS := preload("res://world/dungeons/db/tests/test_db_boss_duels.gd")
const HERE := DbBarrow.HERE

var _passed := 0
var _failed := 0
var vs: ValleySession = null
var world: BarrowWorld = null
var places := {}                     # seed -> {built, reach, pre, found}


## The smallest world the place stands in: DelveBotWorld with the barrow where the valley puts it.
class BarrowWorld extends DelveBotWorld:
	var place := {}
	var fault := ""

	func take(p: Dictionary) -> void:
		place = p
		site_dungeons = DbBarrow.new(self)

	func slot_of(_site_id: String) -> int:
		return DbBarrow.HERE

	func mount(_slot: int, _level: int) -> Node3D:
		release()
		var root := Node3D.new()
		dungeon_root.add_child(root)
		root.global_position = ValleyWorld.dungeon_origin(0)
		var built: Dictionary = place.built
		var off := ValleySiteDungeons.local_off_of((built.volume as VoxelVolume).get_size())
		var b := DungeonBestiary.new()
		root.add_child(b)
		var pre: Dictionary = (place.pre as Dictionary).duplicate()
		b.pre_planned = pre
		var here := site_dungeons as DbBarrow
		if fault != "nobody":
			b.guests = here.guests((place.found as Dictionary).duplicate(), int(place.seed), pre.monster_data)
		b.setup(built, place.reach, int(place.seed), ValleyWorld.dungeon_origin(0), off, false)
		here.stand(root, b, built, off, int(place.seed), false)
		if fault == "no_seat":
			b.find(here.boss_live().boss_id).erase("db_seated")
		return root

	func release() -> void:
		for ch: Node in dungeon_root.get_children():
			dungeon_root.remove_child(ch)
			ch.free()
		if site_dungeons != null:
			site_dungeons.slots.clear()


## The proof bot in a place no planner made: its floor is the flood the place was built with.
class BarrowBot extends DelveBot:
	func _refresh_now() -> void:
		_dirty = false
		_epoch += 1
		_ignored.clear()
		_chase.clear()
		_nodes.clear()
		_room_of.clear()
		_room_cells.clear()
		var rooms: Dictionary = (world as BarrowWorld).place.found.rooms
		for c: Vector3i in ((world as BarrowWorld).place.reach as Dictionary).keys():
			var k := Vector3i(c.x / CO, c.y / CY, c.z / CO)
			if _nodes.has(k):
				continue
			_nodes[k] = c
			_room_of[k] = ""
			for rid: String in rooms:
				var lo: Vector3i = rooms[rid].lo
				var hi: Vector3i = rooms[rid].hi
				if c.x >= lo.x and c.x < hi.x and c.z >= lo.z and c.z < hi.z and c.y >= lo.y - 2 and c.y < hi.y:
					_room_of[k] = rid
					(_room_cells.get_or_add(rid, []) as Array).append(k)
					break

	func _s_points() -> Dictionary:
		return {}                                  # (clues and puzzles are the planner's)

	func _teardown() -> void:
		(world as BarrowWorld).release()
		if hero != null and is_instance_valid(hero):
			hero.get_parent().remove_child(hero)
			hero.free()
		hero = null


func _ok(cond: bool, label: String, detail: String = "") -> void:
	_passed += int(cond)
	_failed += int(not cond)
	print("  [%s] %s%s" % ["PASS" if cond else "FAIL", label, (" -- " + detail) if detail != "" else ""])


func _arg(n: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % n):
			return a.substr(n.length() + 3)
	return ""


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(1500.0).timeout.connect(func() -> void:
		print("FAIL watchdog: the test ran past 1500 s")
		quit(2))
	_run.call_deferred()


## As ValleyWorld._start_dungeon_prefetch builds it.
func _place(seed_v: int) -> Dictionary:
	if not places.has(seed_v):
		var dz := vs.valley_map.dungeon_zone()
		var plan := BarrowHalls.plan_for(seed_v, &"lakeland", StringName(dz.get("dungeon_theme", &"reliquary")))
		var built := DungeonGrammar.build(plan, null, Vector3i.ZERO)
		var reach: Dictionary = DungeonWalkability.lint(built, {keep_reach = true}).reach
		var pre := DungeonBestiary.plan_data(built, reach, seed_v)
		places[seed_v] = {seed = seed_v, built = built, reach = reach, pre = pre, found = DbBarrow.survey(built, reach, pre.layout.occupants)}
	return places[seed_v]


func _run() -> void:
	print("== test_db_barrow_king ==")
	vs = DelveBotRun.boot("")
	world = BarrowWorld.new()
	root.add_child(world)
	world.setup(vs)
	var seed_v := int(_arg("seed")) if _arg("seed") != "" else int(vs.valley_map.dungeon_zone().dungeon_seed)
	var only := _arg("only")
	if only == "" or only == "seats":
		_seats(seed_v)
	world.take(_place(seed_v))
	if only == "" or only == "rest":
		_his_row(seed_v)
		_own_save()
		_his_seat()
	if only == "" or only == "duels":
		_duels(seed_v)
	if only == "" or only == "rest":
		_his_fall()
	world.release()
	root.remove_child(world)
	world.free()
	vs.release()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_passed, _passed + _failed, _failed])
	quit(0 if _failed == 0 else 1)


# ------------------------------------------------------------------ BK1

static func seat_faults(p: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var f: Dictionary = p.found
	var seat: Dictionary = f.get("seat", {})
	var plan: DungeonGrammar.Plan = p.built.plan
	if seat.is_empty():
		return ["no_seat"]
	var c: Vector3i = seat.cell
	var r: Dictionary = f.rooms[f.hall]
	if String(f.hall) != "hero_room" or c.x <= r.lo.x or c.x >= r.hi.x or c.z <= r.lo.z or c.z >= r.hi.z:
		out.append("not_in_the_last_room")
	for e: Vector3i in r.exits:
		if Vector2(e.x - c.x, e.z - c.z).length() < 48.0:
			out.append("in_the_door")
	for o: Dictionary in p.pre.layout.occupants:
		if Vector3(o.cell as Vector3i).distance_to(Vector3(c)) < 20.0:
			out.append("on_top_of_%s" % String(o.id))
	if not DbBarrow._open_round(p.reach, c, 14):
		out.append("walled_in")
	if String(f.before) == String(plan.entrance_room_id) or String(f.before) == String(f.hall):
		out.append("book_room_%s" % String(f.before))
	return out


func _seats(seed_v: int) -> void:
	var bad: Array = []
	var seeds: Array = [seed_v, 4001, 77, 1234567, 90210]
	var far := []
	for s: int in seeds:
		var p := _place(s)
		var fs := seat_faults(p)
		if not fs.is_empty():
			bad.append("%d:%s" % [s, str(fs)])
		var again := DbBarrow.survey(p.built, p.reach, p.pre.layout.occupants)
		if again.seat != p.found.seat or again.before != p.found.before:
			bad.append("%d:not_the_same_twice" % s)
		var ar := DbBossBook.arena({rooms = p.found.rooms, origin = Vector3i.ZERO}, String(p.found.hall), p.reach)
		far.append("%.0f m across, %d%% floor" % [float(ar.across_m), int(100.0 * float(ar.share))])
		if s != seed_v:
			places.erase(s)
	_ok(bad.is_empty(), "BK1 his seat in %d places: open floor of the last room, off the ways in; his book a room before (%s)" % [seeds.size(), str(far)], str(bad))
	var played := RegionSwitch.number()
	var cut := String(((ThemeData.table(BarrowHalls.HERO_TEXT) as Dictionary).cut as Array)[0])
	var called := func(n: int) -> Array:
		RegionSwitch.play(n)
		return seeds.map(func(sd: int) -> String: return String(DbBossBook.card(DbBarrow.plan_for(sd, "hero_room")).given).to_upper())
	var now: Array = called.call(RegionSwitch.GROUNDED)
	var of_old: Array = called.call(RegionSwitch.GROUNDED - 1)
	RegionSwitch.play(played)
	_ok(now.all(func(q: String) -> bool: return q == cut), "BK1 the king has the name that is cut in the stone of his hall", "%s, the stone %s" % [now, cut])
	_ok(not of_old.has(cut), "BK1 a journey from before keeps the king it had (and the row above would be red with his name)", str(of_old))


# ------------------------------------------------------------------ BK2, BK3, BK4

func _his_row(seed_v: int) -> void:
	world.mount(HERE, 0)
	var bl := (world.site_dungeons as DbBarrow).boss_live()
	var rec := bl.boss_rec() if bl != null else {}
	_ok(not rec.is_empty() and String(bl.card.id) == "barrow_king" and String(rec.display_name) == String(bl.card.name) and String(bl.card.name).length() > 6
		and bl.fight.phases().size() == 3 and not bl.fight.feints,
		"BK2 the barrow king, by name, his row's three phases, no false strokes here", str(bl.card.get("name", "")) if bl != null else "nobody")
	if rec.is_empty():
		return
	var ai: MonsterAI = rec.ai
	var band := DbBossBook.body_band(ai.max_hp, float((ai.species_data.stats as Dictionary).damage), 1)
	_ok(is_equal_approx(band.health, ai.max_hp) and is_equal_approx(band.damage, float((ai.species_data.stats as Dictionary).damage)) and int(bl.plan.tier) == 1,
		"BK2 he has the weight of the first tier", "health %.0f, blow %.0f" % [ai.max_hp, float((ai.species_data.stats as Dictionary).damage)])
	var here := DbBarrow.plan_in(vs, DbBarrow.site_id_of())
	_ok(here.seed == seed_v and DbBossBook.card(here, DbBarrow.near_in(vs)).name == bl.card.name, "BK2 the session knows the same place by its site id, and nobody else's",
		str(DbBarrow.plan_in(vs, "elsewhere")))
	var there := func() -> bool: return bl.use_points().has("end:rest")
	vs.submit_sim_command(0, &"site_dungeon_progress", {site_id = bl.site_id, action = "boss_learn", arg = "record"})
	var was := [bl.engaged, rec.reel_kind, rec.reel_t]
	bl.engaged = true
	rec.reel_kind = ""
	rec.reel_t = 0.0
	var on_guard: bool = there.call()
	rec.reel_kind = "staggered"
	rec.reel_t = 0.9
	var open: bool = there.call()
	rec.reel_kind = ""
	bl.turns_until = bl.best.sim_time + 1.0
	open = open and bool(there.call())           # (and between two parts of the fight, while he strikes at nobody)
	bl.turns_until = -1.0
	rec.reel_kind = "staggered"
	var near := bl.best.cell_to_world(rec.cell) + Vector3(1.0, 0.0, 0.0)
	var alone := String(world.site_dungeons.nearest_use(HERE, near).get("id", ""))
	_ok(not on_guard and open and alone == "b|end:rest", "BK2 his name can be spoken to him only while he stands open", "on guard %s, open %s, the key there: %s" % [on_guard, open, alone])
	bl.points["planted"] = {kind = "record", cell = Vector3i(rec.cell)}
	var by := String(world.site_dungeons.nearest_use(HERE, near).get("id", ""))
	bl.points.erase("planted")
	_ok(by == "b|planted", "BK2 anything else the key could do there goes before it (planted: a book at his feet)", by)
	bl.engaged = was[0]
	rec.reel_kind = was[1]
	rec.reel_t = was[2]
	world.fault = "nobody"
	world.mount(HERE, 0)
	var none := (world.site_dungeons as DbBarrow).boss_live()
	_ok(none == null or none.boss_rec().is_empty(), "BF4 planted: without his row nobody stands there (BK2 would name it)")
	world.fault = ""


func _own_save() -> void:
	world.mount(HERE, 0)
	var with := _best().capture_state()
	var n := _best().occupants.size()
	world.fault = "nobody"
	world.mount(HERE, 0)
	var without := _best().capture_state()
	var m := _best().occupants.size()
	world.fault = ""
	_ok(n == m + 1 and RealmRng.canonical_json(with) == RealmRng.canonical_json(without), "BK3 the faction's save is the same with him as without", "%d bodies, %d in the save" % [n, (with.occupants as Array).size()])
	world.mount(HERE, 0)
	((without.occupants as Array)[0] as Dictionary)["alive"] = false
	var err := _best().restore_state(without)
	_ok(err == "" and not bool(_best().occupants[0].alive) and bool((world.site_dungeons as DbBarrow).boss_live().boss_rec().alive), "BK3 a state saved before he was there is taken, and he sits there", err)
	world.mount(HERE, 0)
	_best().guests = []                      # planted: his body reckoned one of the faction's
	_ok(_best().restore_state(without) != "", "BF2 planted: counted into the faction, an older save would be refused")


func _best() -> DungeonBestiary:
	return world.site_dungeons.state(HERE).bestiary


func _hero_at(w: Vector3) -> RigActor:
	var mat := StandardMaterial3D.new()
	var h := RigWorld.spawn_actor(world, Vector3.ZERO, 0.0, mat, mat, {}, &"blade", 91234)
	h.slot = 0
	h.set_physics_process(false)
	h.global_position = w
	return h


## A stand place `m` metres outside the hall's door (negative: inside it), at the way in from the room before.
func _by_the_door(m: float) -> Vector3:
	var f: Dictionary = world.place.found
	var r: Dictionary = f.rooms[f.hall]
	var b: Dictionary = f.rooms[f.before]
	var mid := (Vector3(b.lo as Vector3i) + Vector3(b.hi as Vector3i)) * 0.5
	var e := Vector3.INF
	for x: Vector3i in r.exits:
		if not e.is_finite() or Vector3(x).distance_to(mid) < e.distance_to(mid):
			e = Vector3(x)
	var out := Vector3(signf(e.x - (r.lo.x + r.hi.x) * 0.5), 0.0, 0.0) if int(e.x) in [int(r.lo.x), int(r.hi.x)] else Vector3(0.0, 0.0, signf(e.z - (r.lo.z + r.hi.z) * 0.5))
	var want := e + out * m * 16.0
	var got := Vector3i.ZERO
	var bd := INF
	for q: Vector3i in world.place.reach:
		var d := Vector2(q.x - want.x, q.z - want.z).length() + absf(q.y - want.y) * 0.02
		if d < bd:
			bd = d
			got = q
	return _best().cell_to_world(Vector3(got)) + Vector3(0.0, 0.05, 0.0)


func _watch(at: Vector3, secs: float) -> Dictionary:
	var h := _hero_at(at)
	var bl := (world.site_dungeons as DbBarrow).boss_live()
	var rec := bl.boss_rec()
	var from := Vector3(rec.cell)
	rec["wake_m"] = 40.0            # he hears well: it is the seat that keeps him
	for i in int(secs * 20.0):
		h.vitals.hp = h.vitals.max_hp
		_best().tick_combat(0.05, [{slot = 0, actor = h, untouchable = false}])
		bl.step()
	var out := {engaged = bl.engaged, seated = bool(rec.get("db_seated", false)), awake = bool(rec.awake), went = Vector3(rec.cell).distance_to(from) / 16.0,
		held = bl.household.filter(func(id: String) -> bool: return bool(_best().find(id).get("db_held", false))).size(), house = bl.household.size(), lines = bl.lines.duplicate()}
	h.get_parent().remove_child(h)
	h.free()
	return out


static func keeps_his_seat(r: Dictionary) -> bool:
	return not bool(r.engaged) and not bool(r.awake) and float(r.went) < 0.01


func _his_seat() -> void:
	world.mount(HERE, 0)
	var out := _watch(_by_the_door(1.2), 6.0)
	_ok(keeps_his_seat(out), "BK4 with a hero at his door he keeps his seat", str(out).left(200))
	world.mount(HERE, 0)
	var come := _watch(_by_the_door(-0.6), 4.0)
	_ok(bool(come.engaged) and not bool(come.seated) and bool(come.awake) and (come.lines as Array).size() >= 1, "BK4 when he comes in the king rises and says so", str(come.lines).left(240))
	_ok(int(come.house) > 0 and int(come.held) == int(come.house), "BK4 the dead of his hall draw back: he meets the king alone", "%d of %d" % [int(come.held), int(come.house)])
	world.fault = "no_seat"
	world.mount(HERE, 0)
	var early := _watch(_by_the_door(1.2), 6.0)
	world.fault = ""
	_ok(not keeps_his_seat(early), "BF3 planted: one who keeps no seat is up with nobody in his hall", str(early).left(160))
	var called := _his_people(-1)
	_ok(int(called.first) == 1 and int(called.waiting) > 0 and int(called.after_fall) == 0 and int(called.soon) == 0 and int(called.later) == 1,
		"BK4 he calls: one of his people comes, and when that one has fallen the next steps out some seconds later", str(called))
	var crowd := _his_people(99)
	_ok(int(crowd.first) > 1, "BF6 planted: with no number to hold them they all come at once", str(crowd))


## He calls his people: how many fight at once, then when one has fallen, a second after that, and ten seconds after that.
func _his_people(most: int) -> Dictionary:
	world.mount(HERE, 0)
	_watch(_by_the_door(-0.6), 4.0)
	var bl := (world.site_dungeons as DbBarrow).boss_live()
	if most > 0:
		bl.plan["adds_out"] = most
	bl._start_room(["adds"], 0)
	var out := {first = bl._out_now()}
	out["waiting"] = bl.add_ids.size() - int(out.first)
	for id: String in bl.add_ids:
		if not bool(bl.best.find(id).get("db_held", false)):
			bl.best.find(id).alive = false
			break
	out["after_fall"] = bl._out_now()
	var now := bl.best.sim_time
	bl._add_tick(now)
	bl._add_tick(now + 1.0)
	out["soon"] = bl._out_now()
	bl._add_tick(now + 10.0)
	out["later"] = bl._out_now()
	return out


# ------------------------------------------------------------------ BK5

var most_out := 0                     # the most of his people who fought at once in the last duel
var lost_health := 0.0               # what the king's own blows have cost the hero in all duels so far
var shield_words: Array[int] = []    # how often the king spoke of a broken shield, a duel
var planted_paper_guard := false      # a guard that stops nothing: what is blocked hurts as if there were none


func _duel(style: String, cfg: Dictionary) -> Dictionary:
	var pl := DbBarrow.plan_for(int(world.place.seed), String(world.place.found.hall))
	vs.site_dungeon_roster = {source = "region_plan", plans_by_site_id = {pl.site_id: pl}, slots_by_site_id = {pl.site_id: HERE}, near_by_site_id = {pl.site_id: {}}}
	var D: Dictionary = cfg.duels
	var c := cfg.duplicate(true)
	var sk: Dictionary = (D["reader" if style != "stranger" else "stranger"] as Dictionary).duplicate()
	sk.merge((D.styles as Dictionary).get(style, {}), true)
	c.skills["duel"] = sk
	var bot := BarrowBot.new(world, String(pl.site_id), "duel", c, {}, int(D.get("seed", 7)))
	bot._spawn_hero()
	bot.doors_open = true
	world.mount(HERE, 0)
	bot.level = 0
	bot.mem[0] = {visited = {}, peeked = {}, used = {}, searched = {}, spotted = {}, read = {}, dead_ends = {}}
	bot._hook_best()
	var bl := bot.boss_live()
	var rec := bl.boss_rec()
	var how := {}
	most_out = 0
	bl.best.enemy_attack_resolved.connect(func(ev: Dictionary) -> void:
		most_out = maxi(most_out, bl._out_now())
		if String(ev.attacker_id) == bl.boss_id:
			how[String(ev.result)] = int(how.get(String(ev.result), 0)) + 1
		if String(ev.attacker_id) == bl.boss_id:
			lost_health += float(ev.get("hp_lost", 0.0))
		if planted_paper_guard and String(ev.result) in ["blocked", "guard_break"]:
			bot.hero.vitals.hp = maxf(0.0, bot.hero.vitals.hp - float(ev.damage) / (float(rec.get("guard_k", 1.0)) if String(ev.result) == "blocked" else 1.0)))      # (the damage told is what the guard's share left)
	if style != "stranger":
		vs.submit_sim_command(0, &"site_dungeon_progress", {site_id = pl.site_id, action = "boss_learn", arg = "record"})
	bot.hero.global_position = _by_the_door(-1.0)
	bot._dirty = true
	bot._refresh()
	bot._force_id = bl.boss_id
	for _i in 30:                             # he comes in, and the king rises
		bot._tick(0.05)
	var t0 := bot.t
	var dt := float((cfg.pace as Dictionary).get("fight_dt", 0.05))
	for _round in 16:
		if bot.hero.is_down() or bl.finished:
			break
		bot._ignored.clear()
		var until := bot.t + 20.0
		while bot._foes().is_empty() and not bl.finished and not bot.hero.is_down() and bot.t < until:
			if not bot._close_in(bl.best.cell_to_world(rec.cell), float((cfg.pace as Dictionary).get("walk_mps", 2.6)) * 1.6 * dt):
				break
			bot._tick(dt)
		bot._fight()
	shield_words.append(bl.lines.count(DbBossBook.line(bl.card, "shield")))
	var ai: MonsterAI = rec.ai
	var out := {won = bl.finished and not bot.hero.is_down(), fell = bot.hero.is_down(), secs = (bot.boss_done_at if bot.boss_done_at > 0.0 else bot.t) - t0, hero = bot._frac(), boss = ai.hp / ai.max_hp,
		phase = bl.fight.phase, how = how, used = int(bot.out.supplies_used), cues = bl.cues.map(func(q: Array) -> String: return String(q[0])),
		weapon = bot._arch()}
	bot._teardown()
	SiteDungeonSave.of(vs).shared.erase(String(pl.site_id))      # each comes to a hall where nobody has been
	SiteDungeonSave.of(vs).slots.clear()
	SiteDungeonSave.of(vs).loot_world.clear()                    # nor his hoard been taken
	vs.site_dungeon_roster = {}
	return out


## Most of his blows were met the way `style` says (a roll away and a blow at empty air are one answer).
static func answered_by(style: String, how: Dictionary) -> bool:
	var n := {"parry": int(how.get("parried", 0)), "guard": int(how.get("blocked", 0)), "dodge": int(how.get("dodged", 0)) + int(how.get("missed", 0))}
	return int(n[style]) > 0 and n.keys().all(func(k: String) -> bool: return k == style or int(n[k]) < int(n[style]))


func _duels(_seed_v: int) -> void:
	var cfg := DelveBotRun.config()
	var band: Array = cfg.duels.seconds
	var seen := {}
	var out_at_once: Array[int] = []
	var up := cfg.duplicate(true)            # who only guards has his guard up before the blow comes; who raises it at the sign is the row after
	up.duels.styles["guard"] = up.duels.styles["guard_up"]
	for style: String in ["parry", "dodge", "guard"]:
		var r := _duel(style, up if style == "guard" else cfg)
		out_at_once.append(most_out)
		for q: String in r.cues:
			seen[q] = true
		_ok(bool(r.won) and answered_by(style, r.how) and int(r.phase) == 2 and (r.cues as Array).has("tell_heavy") and float(r.secs) >= float(band[0]) and float(r.secs) <= float(band[1]),
			"BK5 beaten by one whose answer is the %s: %.0f s, %d%% of his health left, %d of his kit used, through all three phases" % [style, float(r.secs), int(100.0 * float(r.hero)), int(r.used)],
			"boss %d%%, phase %d, his blows %s, %s" % [int(100.0 * float(r.boss)), int(r.phase), str(r.how), String(r.weapon)])
	_ok(out_at_once.max() <= 1 and out_at_once.max() > 0, "BK5 of his people never more than one fights at a time, though bones nobody broke get up again", str(out_at_once))
	var late := _duel("guard", cfg)
	_ok(bool(late.won) and int(late.phase) == 2 and int(late.how.get("parried", 0)) > 0 and int(late.how.get("parried", 0)) >= int(late.how.get("blocked", 0)),
		"BK5 and by one who raises his guard only at the sign, half a second after it: %.0f s, no more blocks than parries" % float(late.secs), str(late.how))
	planted_paper_guard = true
	var paper := _duel("guard", up)
	planted_paper_guard = false
	_ok(not (bool(paper.won) and answered_by("guard", paper.how) and int(paper.phase) == 2), "BF5 planted: a guard that stops nothing does not beat him, and the row would be red", "won %s, %s, boss %d%%" % [paper.won, str(paper.how), int(100.0 * float(paper.boss))])
	# a shield is a good help and not the whole answer: a poor reader who only stands behind it does not nearly always win
	var poor := cfg.duplicate(true)
	poor.duels.styles["guard"] = {"guard_up": true, "read_tell": 0.2, "react_jitter_s": 0.1}
	var kr := DbBossBook.def_of("barrow_king")
	var rule: Dictionary = kr.get("shield", {})
	var won := [0, 0]
	var cost := [0.0, 0.0]
	for with: int in [1, 0]:
		if with == 0:
			kr.erase("shield")                # planted: he strikes at a standing guard as at anybody
		for n: int in [7, 1, 2, 3, 4, 5]:
			poor.duels["seed"] = n
			poor.duels.styles.guard["swing_gap_s"] = 0.07 * (n * 3 % 7)
			var had := lost_health
			won[with] += int(bool(_duel("guard", poor).won))
			cost[with] += lost_health - had
	kr["shield"] = rule
	poor.duels.styles.guard.merge({"parry_share": 0.35, "dodge_share": 0.25}, true)      # the same man, who also parries and rolls
	var mixed := 0
	var before := lost_health
	for n: int in [7, 1, 2, 3, 4, 5]:
		poor.duels["seed"] = n
		poor.duels.styles.guard["swing_gap_s"] = 0.07 * (n * 3 % 7)
		mixed += int(bool(_duel("guard", poor).won))
	var mix_cost := lost_health - before
	_ok(mixed >= int(won[1]) and mix_cost <= float(cost[1]), "BK5 the same man who also parries and rolls does no worse than behind the shield alone", "%d won and %.0f lost against %d and %.0f" % [mixed, mix_cost, won[1], cost[1]])
	_ok(shield_words.max() == 1, "BK5 when he first breaks a shield the king has a word for it, once a fight", str(shield_words))
	var dear := func(with: float) -> bool: return with >= float(cost[0]) * 1.4
	_ok(bool(dear.call(cost[1])) and int(won[1]) >= 3, "BK5 whoever reads a fifth of the signs and stands behind his shield pays for it, and can still win", "%.0f health lost to the king himself in 6 fights and %d won; %.0f and %d where the king takes no heed of the guard" % [cost[1], won[1], cost[0], won[0]])
	_ok(not bool(dear.call(cost[0])), "BF5 planted: against a king who takes no heed of the guard the row would be red")
	_ok(seen.has("tell_heavy") and seen.has("tell_sweep") and seen.has("dark"), "BK5 the blow to be parried, the sweep no guard holds and the dark all came", str(seen.keys()))
	_ok(not answered_by("dodge", {parried = 6, blocked = 1, dodged = 2}), "BF5 planted: a dodger who mostly parried is not one")
	var s := _duel("stranger", cfg)
	_ok(bool(s.fell) and not bool(s.won), "BK5 one who reads nothing and never raises his guard falls to him in %.0f s" % float(s.secs), "boss at %d%%" % int(100.0 * float(s.boss)))
	var row := DbBossBook.def_of("barrow_king")
	var keep: Array = (row.phases as Array).duplicate(true)
	for ph: Dictionary in row.phases:
		ph.damage_k = 0.0
		ph.room = []
	var toy := _duel("stranger", cfg)
	row.phases = keep
	_ok(not bool(toy.fell), "BF1 planted: with blows that weigh nothing the stranger stands")


# ------------------------------------------------------------------ BK6

func _his_fall() -> void:
	var sid := DbBarrow.site_id_of()
	var save := SiteDungeonSave.of(vs)
	world.mount(HERE, 0)
	var h := _hero_at(_by_the_door(-1.0))
	var bl := (world.site_dungeons as DbBarrow).boss_live()
	var b := _best()
	var name_v := String(bl.card.name)
	for i in 40:
		b.tick_combat(0.05, [{slot = 0, actor = h, untouchable = true}])
		bl.step()
	var led := SiteLoot.ledger_of(vs, 0)
	var had := (led.slot_state(0).items as Dictionary).size()
	var rec := bl.boss_rec()
	for i in 200:
		if not bool(rec.alive):
			break
		b._damage_occupant(rec, 20.0, "cut", 0, Vector3.FORWARD, 0, "melee")
		bl.step()
	var st := save.site_state(sid)
	_ok(int(st.boss_slain) == 1 and int(st.cleared) == 0 and (st.packs_slain as Array).size() == 1, "BK6 his fall is saved; the place is not called cleared for it", str(st.packs_slain))
	_ok(bl.household.size() > 0 and bl.household.all(func(id: String) -> bool: return not bool(b.find(id).alive) and float(b.find(id).rise_at) < 0.0), "BK6 with him fall the dead of his hall, for good", "%d" % bl.household.size())
	_ok(SiteLootBook.boss_taken(save, sid) and (led.slot_state(0).items as Dictionary).size() > had, "BK6 his hoard is the slayer's", "%d things more" % ((led.slot_state(0).items as Dictionary).size() - had))
	var told := (vs.deed_history as Array).filter(func(d: Variant) -> bool: return d is Dictionary and String((d as Dictionary).get("boss_name", "")) == name_v)
	_ok(not told.is_empty(), "BK6 his name is in the deed history", name_v)
	var t := SiteTrophy.state(vs, sid, bl.plan, bl.near)
	_ok(String(t.state) == "open" and String(t.name).contains(name_v), "BK6 one thing of his lies there to be taken", String(t.name))
	h.get_parent().remove_child(h)
	h.free()
	# the save, taken back into a session that has never been there
	var shared := save.save_shared_dict().duplicate(true)
	var mine := save.to_dict(0).duplicate(true)
	save.shared.clear()
	save.slots.clear()
	var r1 := save.load_shared_dict(JSON.parse_string(JSON.stringify(shared)))
	var r2 := save.from_dict(0, JSON.parse_string(JSON.stringify(mine)))
	world.mount(HERE, 0)
	bl = (world.site_dungeons as DbBarrow).boss_live()
	var body := bl.boss_rec() if bl != null else {}
	_ok(bool(r1.ok) and bool(r2.ok) and bl != null and body.is_empty() and bl.use_points().has("trophy"), "BK6 after save and load the hall is without him, and his thing still lies there", str(bl.use_points().keys()) if bl != null else "no fight node")
	var at: Vector3 = bl.use_points()["trophy"]
	var words := (world.site_dungeons as DbBarrow).words_at(at)
	var took := (world.site_dungeons as DbBarrow).interact(null, at, 0)
	_ok(words.begins_with("[@interact]") and took and String(SiteTrophy.state(vs, sid, bl.plan, bl.near).state) == "taken" and (world.site_dungeons as DbBarrow).words_at(at) == "", "BK6 the key takes it, once", words)
	# a save from before he was there: no row for the place
	save.load_shared_dict({})
	save.from_dict(0, {})
	world.mount(HERE, 0)
	bl = (world.site_dungeons as DbBarrow).boss_live()
	_ok(bl != null and not bl.boss_rec().is_empty(), "BK6 a save with no row for the place finds him on his seat")

extends SceneTree
## Cloud DB (docs/cloud/db/HOME_SITE.md, rows A55 and V55): the two traps of the one dungeon every journey has, their signs
## and the ways to be rid of them, and its one secret, in the place as the valley builds it, on a sim clock (by keys:
## scenes/valley/tests/test_db_barrow_traps_e2e.gd).
##   BT1  over several places: no way from the entrance into the web hollow without a web across it, wall to wall; web and
##        husk are seen from the passage, long before either has him in reach; there are stones before the first web
##   BT2  each sign is told once, to one who looks that way; not to one who looks away, nor through a wall
##   BT3  who stands at the web, and who walks the hall outside the ring of bones, is left alone; under it he is warned, and
##        only then it lets go
##   BT4  the web: cut, nobody feels it; pulled down or walked into, they come; a thrown stone brings the nearest down on it,
##        dazed, on nobody; a flame burns it away cell by cell
##   BT5  the thread: cut, one may stand under the spider; a stone at the husk brings it down dazed, and nobody is hurt
##   BT6  what is spent is saved and loaded; a save without a row finds all of it set; the faction's own save is the same
##   BT7  the secret: a wall for bodies and for the dwellers' ways until it is found; no words at it before a clue is read;
##        either clue is enough; what is behind it is given once, saved; nobody is walled up by a load
## Planted: BF1 the spider as it was lets go over one who stands by the door; BF2 a hollow with a way without its web;
## BF3 a sign hung round the corner is told by nobody's eyes; BF4 a clue read by another player does not open his wall.
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_barrow_traps.gd [-- --seed=N]

const KING := preload("res://world/dungeons/db/tests/test_db_barrow_king.gd")
const HERE := DbBarrow.HERE

var _passed := 0
var _failed := 0
var vs: ValleySession = null
var world: KING.BarrowWorld = null
var hero: RigActor = null
var heard: Array[String] = []


func _ok(cond: bool, label: String, detail: String = "") -> void:
	_passed += int(cond)
	_failed += int(not cond)
	print("  [%s] %s%s" % ["PASS" if cond else "FAIL", label, (" -- " + detail) if detail != "" else ""])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(1200.0).timeout.connect(func() -> void:
		print("FAIL watchdog: the test ran past 1200 s")
		quit(2))
	_run.call_deferred()


func _place(seed_v: int) -> Dictionary:
	var dz := vs.valley_map.dungeon_zone()
	var plan := BarrowHalls.plan_for(seed_v, &"lakeland", StringName(dz.get("dungeon_theme", &"reliquary")))
	var built := DungeonGrammar.build(plan, null, Vector3i.ZERO)
	var reach: Dictionary = DungeonWalkability.lint(built, {keep_reach = true}).reach
	var pre := DungeonBestiary.plan_data(built, reach, seed_v)
	return {seed = seed_v, built = built, reach = reach, pre = pre, found = DbBarrow.survey(built, reach, pre.layout.occupants)}


func _here() -> DbBarrow:
	return world.site_dungeons as DbBarrow


func _best() -> DungeonBestiary:
	return _here().state(HERE).bestiary


func _traps() -> DbBarrowTraps:
	return _here().traps


## The place anew; a save that has never been there unless `keep`.
func _mount(keep := false) -> void:
	if not keep:
		var save := SiteDungeonSave.of(vs)
		save.load_shared_dict({})
		save.from_dict(0, {})
		save.from_dict(1, {})
	if hero != null:
		hero.get_parent().remove_child(hero)
		hero.free()
		hero = null
	world.mount(HERE, 0)
	heard.clear()
	_best().notice.connect(func(t: String) -> void: heard.append(t))


func _hero(at: Vector3, look := Vector3.INF) -> RigActor:
	if hero == null:
		var mat := StandardMaterial3D.new()
		hero = RigWorld.spawn_actor(world, Vector3.ZERO, 0.0, mat, mat, {}, &"blade", 91234)
		hero.slot = 0
		hero.set_physics_process(false)
	hero.global_position = at
	if look.is_finite():
		hero.face_yaw = atan2(look.x - at.x, look.z - at.z)
	return hero


func _tick(secs: float) -> float:
	var hp := hero.vitals.hp
	for i in int(secs * 20.0):
		_best().tick_combat(0.05, [{slot = 0, actor = hero, untouchable = false}])
		_traps().step(0.05)
	return hp - hero.vitals.hp


func _w(c: Vector3i) -> Vector3:
	return _here()._stand_world(HERE, c)


## Before web `w`, `m` metres out in its passage.
func _before(w: Dictionary, m: float) -> Vector3:
	return _w(w.at) - Vector3(w.into as Vector3i) * m


func _run() -> void:
	print("== test_db_barrow_traps ==")
	vs = DelveBotRun.boot("")
	world = KING.BarrowWorld.new()
	root.add_child(world)
	world.setup(vs)
	var seed_v := int(vs.valley_map.dungeon_zone().dungeon_seed)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--seed="):
			seed_v = int(a.trim_prefix("--seed="))
	for s: int in [77, 1234567, 90210, 5, 8]:
		world.take(_place(s))
		_mount()
		_signs(s)
		world.release()
	world.take(_place(seed_v))
	_mount()
	_signs(seed_v)
	_told()
	_left_alone()
	_web()
	_thread()
	_saved()
	_secret()
	if hero != null:
		hero.get_parent().remove_child(hero)
		hero.free()
	world.release()
	root.remove_child(world)
	world.free()
	vs.release()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_passed, _passed + _failed, _failed])
	quit(0 if _failed == 0 else 1)


# ------------------------------------------------------------------ BT1

## Why a player could come to harm here unwarned.
func faults(webs: Array) -> Array[String]:
	var out: Array[String] = []
	var plan: DungeonGrammar.Plan = world.place.built.plan
	var reach: Dictionary = world.place.reach
	var hall := _traps().hall
	# every floor cell he can come to from the entrance without passing a web or the hall
	var r: Dictionary = world.place.found.rooms[hall]
	var seen := {}
	var line: Array[Vector3i] = []
	for q: Vector3i in reach:
		if Vector3(q).distance_to(Vector3(plan.entrance_pos)) < 12.0:
			line.append(q)
			seen[q] = true
	while not line.is_empty():
		var q: Vector3i = line.pop_back()
		if q.x >= r.lo.x and q.x < r.hi.x and q.z >= r.lo.z and q.z < r.hi.z and q.y < r.hi.y and q.y > r.lo.y - 4:
			out.append("a way in without a web, at %s" % str(q))
			break
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			for dy in range(-4, 5):
				var n := Vector3i(q.x + d.x, q.y + dy, q.z + d.y)
				if reach.has(n) and not seen.has(n):
					seen[n] = true
					if not webs.any(func(w: Dictionary) -> bool: return _traps()._in_web(w, _w(n), 0.05)):
						line.append(n)
	return out


func _signs(s: int) -> void:
	var t := _traps()
	_ok(t != null and not t.webs.is_empty() and not t.drops.is_empty(), "BT1 seed %d: a web and a hanging spider" % s)
	if t == null or t.webs.is_empty():
		return
	var bad := faults(t.webs)
	_ok(bad.is_empty(), "BT1 seed %d: %d webs, and no way into the hollow past them" % [s, t.webs.size()], str(bad))
	var far := 1.0e9
	var gaps: Array[float] = []
	var unseen: Array[String] = []
	for w: Dictionary in t.webs:
		var from := _before(w, 3.0)
		var c := DbBarrowTraps._stand(world.place.reach, int(_here().world_cell(HERE, from).x), int(_here().world_cell(HERE, from).z), (w.at as Vector3i).y)
		var h := _hero(_w(c) if c.x >= 0 else from, _w(w.at))
		if not t.in_sight(h, _w(w.at) + Vector3(0.0, 1.1, 0.0)):
			unseen.append(String(w.id))
		far = minf(far, h.global_position.distance_to(_w(w.at)))
		var hung := t.drops.filter(func(d: Dictionary) -> bool:
			for m: float in [0.6, 1.2, 2.0]:
				_hero(_before(w, m), t._husk(d))
				if t.in_sight(hero, t._husk(d)):
					var p := _w(d.perch)
					gaps.append(Vector2(p.x - hero.global_position.x, p.z - hero.global_position.z).length())
					return true
			return false)
		if hung.size() != t.drops.size():
			unseen.append("%s: %d of %d husks" % [w.id, hung.size(), t.drops.size()])
	var gap: float = gaps.min() if not gaps.is_empty() else 0.0
	_ok(unseen.is_empty() and far > 2.0 and gap > float(DbBarrowTraps.rules().under_m) + 0.5, "BT1 seed %d: the web is seen from %.1f m, a husk from before the web, %.1f m from under it" % [s, far, gap], str(unseen))
	var by := _w(t.webs[0].at).distance_to(t.stones) if t.stones.is_finite() else -1.0
	_ok(by > 1.8 and by < 6.0 and t.drops.all(func(d: Dictionary) -> bool: return d.has("foot")), "BT1 seed %d: loose stones %.1f m before the first web; each thread's end can be reached" % [s, by])


# ------------------------------------------------------------------ BT2, BT3

func _said(key: String) -> int:
	return heard.count(String(DbBarrowTraps.words()[key]))


func _told() -> void:
	_mount()
	var t := _traps()
	var w: Dictionary = t.webs[0]
	_ok(faults([]).size() == 1, "BF2 planted: a hollow without its webs has a way in")
	_hero(_before(w, 2.5), _before(w, 9.0))
	_tick(2.0)
	_ok(_said("web_seen") == 0, "BT2 nothing is said to one who looks away")
	_hero(_before(w, 2.5), _w(w.at))
	_tick(8.0)
	_ok(_said("web_seen") == 1 and _said("drop_seen") == 1, "BT2 to one who looks that way the web and the husk are told, once each", str(heard).left(300))
	var far := _w(world.place.reach.keys()[0])
	var bd := 0.0
	for q: Vector3i in world.place.reach:
		var d := _w(q).distance_to(_w(w.at))
		if d > bd and d < 11.0 and _best().wall_between(Vector3(q), Vector3((w.at as Vector3i).x, q.y, (w.at as Vector3i).z)):
			bd = d
			far = _w(q)
	_hero(far, _w(w.at))
	_ok(not t.in_sight(hero, _w(w.at) + Vector3(0.0, 1.1, 0.0)), "BF3 planted: behind a wall, %.1f m off, it is before nobody's eyes" % bd)


func _spider(i := 0) -> Dictionary:
	return _best().find(String(_traps().drops[i].occupant))


func _left_alone() -> void:
	_mount()
	var t := _traps()
	var w: Dictionary = t.webs[0]
	_hero(_before(w, 0.8), _w(w.at))
	var hurt := _tick(12.0)
	_ok(hurt == 0.0 and bool(_spider().lurk) and not heard.any(func(x: String) -> bool: return x.contains("web above you")), "BT3 twelve seconds at the web: nothing stirs")
	var d: Dictionary = t.drops[0]
	_hero(_w(d.foot), _w(d.perch))
	hurt = _tick(8.0)
	_ok(hurt == 0.0 and bool(_spider().lurk), "BT3 nor for one who stands at the thread's end")
	_hero(_w(d.perch) + Vector3(0.6, 0.0, 0.0), _w(d.perch))
	heard.clear()
	hurt = _tick(1.2)
	var warned := heard.any(func(x: String) -> bool: return x.contains("web above you"))
	_ok(hurt == 0.0 and warned and bool(_spider().lurk), "BT3 under it he is warned first", str(heard))
	_tick(3.0)
	_ok(not bool(_spider().lurk), "BT3 and then it lets go")
	_mount()
	_spider().erase("feels")
	_hero(_w(_traps().drops[0].foot))
	_tick(12.0)
	_ok(not bool(_spider().lurk), "BF1 planted: as it was, it lets go over one who stands by the door")


# ------------------------------------------------------------------ BT4, BT5

## A thing in the air from `from` to `to`, as the scene's missiles go.
func _shoot(from: Vector3, to: Vector3, variant: String, element := "arcane") -> RangedArrowProjectile:
	var p := RangedArrowProjectile.create_launched(from, (to - from).normalized() * 20.0, variant, "iron", 9.0, 0.05, hero.actor_id, element)
	world.add_child(p)
	p.set_physics_process(false)
	p.gravity = 0.0
	for i in 60:
		if p.step_ballistic(1.0 / 60.0):
			break
	return p


func _all_up() -> int:
	return _traps().drops.filter(func(d: Dictionary) -> bool: return bool(_best().find(String(d.occupant)).lurk)).size()


func _web() -> void:
	_mount()
	var n := _traps().drops.size()
	var w: Dictionary = _traps().webs[0]
	_hero(_before(w, 0.8), _w(w.at))
	_traps().spring("web:0", "cut", 0)
	var hurt := _tick(4.0)
	hero.global_position = _w(w.at)
	_tick(0.5)
	_ok(bool(w.spent) and hurt == 0.0 and _all_up() == n and hero.fsm.state != ActionFSM.State.STAGGER, "BT4 cut: the way is free, and nobody has felt it", str(heard))

	_mount()
	w = _traps().webs[0]
	_hero(_before(w, 1.0), _w(w.at))
	_tick(0.2)
	hero.global_position = _w(w.at)
	_tick(0.1)
	_ok(bool(w.spent) and hero.fsm.state == ActionFSM.State.STAGGER and _all_up() == 0 and _said("web_caught") == 1, "BT4 walked into: it holds him, and what hangs in the hall comes down", str(heard).left(200))

	_mount()
	w = _traps().webs[0]
	_hero(_before(w, 1.0), _w(w.at))
	_traps().spring("web:0", "torn", 0)
	_ok(bool(w.spent) and _all_up() == 0, "BT4 pulled down with his hands: it is felt")

	_mount()
	w = _traps().webs[0]
	_hero(_before(w, 3.0), _w(w.at))
	_tick(0.1)
	var hand := hero.global_position + Vector3(0.0, 1.4, 0.0)
	_shoot(hand, _w(w.at) + Vector3(0.0, 1.0, 0.0), "sling_stone").free()
	var down := _traps().drops.filter(func(d: Dictionary) -> bool: return not bool(_best().find(String(d.occupant)).lurk))
	var rec: Dictionary = _best().find(String(down[0].occupant)) if not down.is_empty() else {}
	hurt = _tick(1.5)
	_ok(bool(w.spent) and down.size() == 1 and String(rec.reel_kind) == "staggered" and float(rec.reel_t) > 1.0 and _best().cell_to_world(rec.cell).distance_to(_w(w.at)) < 1.6 and hurt == 0.0,
		"BT4 a thrown stone tears it, and one drops there, on nobody, dazed", str(heard))

	_mount()
	w = _traps().webs[0]
	_hero(_before(w, 3.0), _w(w.at))
	_tick(0.1)
	_shoot(hand, _w(w.at) + Vector3(0.0, 1.0, 0.0), "spell_bolt", "fire").free()
	var silk := int(w.get("silk", 0))
	var steps: Array[int] = []
	var t0 := 0.0
	while not bool(w.spent) and t0 < 12.0:
		_tick(0.25)
		t0 += 0.25
		steps.append(int(w.get("left", 0)))
	_ok(silk > 300 and bool(w.spent) and t0 < float(DbBarrowTraps.rules().burn_s) and steps.size() > 2 and steps[1] > silk / 4 and _all_up() == n, "BT4 a flame burns its %d cells away in %.1f s, and nobody comes down" % [silk, t0], str(steps))


func _thread() -> void:
	_mount()
	var d: Dictionary = _traps().drops[0]
	_hero(_w(d.foot), _w(d.perch))
	_tick(0.1)
	_traps().spring("drop:0", "cut", 0)
	hero.global_position = _w(d.perch) + Vector3(0.5, 0.0, 0.0)
	for o: Dictionary in _traps().drops:               # (the other of the hall is asked nothing here)
		o["spent"] = true
	var save := SiteDungeonSave.of(vs)
	for o: Dictionary in _traps().drops:
		save.spring_trap(DbBarrow.site_id_of(), String(o.id))
	var hurt := _tick(12.0)
	_ok(hurt == 0.0 and bool(_spider().lurk), "BT5 with its thread cut one stands under it for twelve seconds")

	_mount()
	d = _traps().drops[0]
	var w: Dictionary = _traps().webs[0]
	_traps().spring("web:0", "cut", 0)
	_hero(_before(w, 0.6), _traps()._husk(d))
	_tick(0.1)
	var p := _shoot(hero.global_position + Vector3(0.0, 1.4, 0.0), _traps()._husk(d), "sling_stone")
	var at := String(p.last_hit_info.get("target_id", ""))
	p.free()
	var rec := _spider()
	hurt = _tick(1.5)
	_ok(at == "trap|drop:0" and not bool(rec.lurk) and String(rec.reel_kind) == "staggered" and hurt == 0.0 and _best().cell_to_world(rec.cell).distance_to(_w(d.perch)) < 1.0,
		"BT5 a stone at the husk brings it down where it hangs, dazed, and he is not hurt", "%s, %s" % [at, str(heard)])
	hurt = _tick(8.0)
	_ok(bool(rec.awake), "BT5 and then it comes for him who threw")


# ------------------------------------------------------------------ BT6

func _saved() -> void:
	_mount()
	var with := RealmRng.canonical_json(_best().capture_state())
	_traps().spring("web:0", "cut", 0)
	_traps().spring("drop:0", "cut", 0)
	_ok(RealmRng.canonical_json(_best().capture_state()) == with, "BT6 the faction's own save knows nothing of web or thread")
	var bare: Dictionary = world.place.found
	world.place.found = bare.duplicate()
	world.place.found.erase("traps")
	world.place.found.erase("secret")
	_mount(true)
	_ok(_here().traps == null and RealmRng.canonical_json(_best().capture_state()) == with, "BT6 and is byte for byte what it was without them")
	world.place.found = bare
	var save := SiteDungeonSave.of(vs)
	var kept: Variant = JSON.parse_string(JSON.stringify(save.save_shared_dict()))
	save.shared.clear()
	save.load_shared_dict(kept)
	_mount(true)
	_ok(bool(_traps().webs[0].spent) and bool(_traps().drops[0].spent) and _traps().use_points(_w(_traps().webs[0].at)).is_empty(), "BT6 after save and load the web is gone and the thread is cut")
	save.load_shared_dict({})
	_traps().step(1.0)
	_mount()
	_ok(not bool(_traps().webs[0].spent) and not bool(_traps().drops[0].spent), "BT6 a save with no row for the place finds both set")


# ------------------------------------------------------------------ BT7

func _wall_there(sec: DbBarrowSecret) -> bool:
	var from := _w(sec.at.floor) + Vector3(0.0, 1.0, 0.0)
	var to := _w(sec.at.inside) + Vector3(0.0, 1.0, 0.0)
	for leaf: Node3D in sec.leaves:
		var cs := leaf.get_child(0) as CollisionShape3D
		var inv := cs.global_transform.affine_inverse()
		var half := (cs.shape as BoxShape3D).size * 0.5
		if AABB(-half, half * 2.0).intersects_segment(inv * from, inv * to):
			return true
	return false


func _secret() -> void:
	_mount()
	var sec := _here().secret
	_ok(sec != null, "BT7 the place has its secret", str(world.place.found.secret))
	if sec == null:
		return
	var front := _w(sec.at.floor)
	var ways := _best().paths
	var way := ways.way(_best().world_to_cell(front), _best().world_to_cell(_w(sec.at.inside)))
	var through := not way.is_empty() and sec.behind(_best().cell_to_world(way[-1]))
	_ok(_wall_there(sec) and not through, "BT7 shut, it is a wall for him, and none of the dwellers' ways goes through it")
	_ok(not _here().words_at(front).contains("shoulder") and _here().words_at(front).contains("Look at the floor"), "BT7 unread, the key there looks at the floor, no more", _here().words_at(front))
	SiteDungeonSave.of(vs).read_clue(1, DbBarrow.site_id_of(), "the_ninth:floor")
	_ok(not _here().words_at(front).contains("shoulder"), "BF4 planted: what another player has read opens no wall for this one")
	var said := sec.use("words", 0)
	var hall: Dictionary = DbBarrowSecret.words().halls
	_ok(said.contains(String(DbBarrowSecret.words().sides[sec.at.side])) and said.contains(String(hall[sec.at.hall])) and not said.contains("{"), "BT7 the words on the wall say which hall and which wall", said)
	_ok(_here().words_at(front).contains("shoulder"), "BT7 one clue is enough")
	var led := SiteLoot.ledger_of(vs, 0)
	var had := (led.slot_state(0).items as Dictionary).size()
	var cp := int(led.slot_state(0).coin)   # theme-lint: ok (ItemLedger slot key)
	_here().interact(world, front, 0)
	sec._set_open(true, true)
	_ok(sec.is_open() and not _wall_there(sec) and not ways.shut.has("the_ninth"), "BT7 it turns, and the way is open")
	var at := _w(sec.at.inside)
	var words := _here().words_at(at)
	_here().interact(world, at, 0)
	var got: Array = (led.slot_state(0).items as Dictionary).values().filter(func(it: ItemModel) -> bool: return it.display_name == "The Ninth Man's Mace")
	_ok(words.contains("Take") and got.size() == 1 and (led.slot_state(0).items as Dictionary).size() == had + 1 and _here().words_at(at) == "", "BT7 what he kept is his, through the ledger, once",
		"%d cp more in the ledger, %s" % [int(led.slot_state(0).coin) - cp, str(world.get_meta(&"db_loot_last", {})).left(160)])   # theme-lint: ok (ItemLedger slot key)
	var save := SiteDungeonSave.of(vs)
	var again := save.loot_reward(0, DbBarrow.site_id_of(), "the_ninth")
	_mount(true)
	sec = _here().secret
	_ok(not bool(again.ok) and sec.is_open() and sec._open and sec.is_empty() and not _wall_there(sec) and sec.use_points(_w(sec.at.inside)).is_empty(), "BT7 saved: built again it stands open and empty")
	_ok(_best().occupants.any(func(r: Dictionary) -> bool: return String(r.species) == "skeleton" and float(r.get("wake_m", 9.0)) < 9.0), "BT7 and with the mace in his pack the dead here are slower to lift their heads")
	for it: ItemModel in got:
		led.remove_item(0, it.item_id)
	_mount()
	_ok(not _here().secret._open and _wall_there(_here().secret), "BT7 a save with no row for the place finds it shut")

extends SceneTree
## The great moments of a dungeon played by the keys in the living valley (SiteMomentsLive, docs/cloud/db/MOMENTS.md): in by the mouth, the
## interact key at the thing, a save and a load by the game's own keys in the middle of it. For each way the dead get up:
##   MG1  before: the heaps lie, the sign is read, the gift says what it is
##   MG2  the gift taken: it is in the pack, and they get up as that way has it (stand where they lay; each as he goes by; they come to him)
##   MG3  saved and loaded in the middle: the grave is empty, they are up (or lie in wait), nothing is given twice
##   MG4  laid back: out of the pack, on the grave again, and every one lies down; loaded once more it stands so
##   MG5  a heap struck to pieces before never rises, nor after the level is built again
##   MP1  planted: nobody is woken, and MG2 is red
## godot --headless --path game --script res://scenes/valley/tests/test_site_moments_played.gd [-- plays=0,1,2]

const Moments := preload("res://world/dungeons/db/site_moments.gd")
const Live := preload("res://world/dungeons/db/site_moments_live.gd")
const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const WAIT_MS := 200000

var fails := 0
var passes := 0
var _tmp_dirs: Array[String] = []
var lv: LivingValley = null
var vw: ValleyWorld = null


func _ok(c: bool, what: String, more := "") -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + what + ((" -- " + more) if more != "" else ""))
	passes += int(c)
	fails += int(not c)


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(1700.0).timeout.connect(func() -> void:
		print("FAIL watchdog: the test ran past 1700 s")
		quit(2))
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		if lv != null and lv.player_actor != null and lv.player_actor.vitals != null:
			lv.player_actor.vitals.hp = lv.player_actor.vitals.max_hp      # (this proves what the key does, not that he lives)
		await physics_frame


func _tmp(tag: String) -> String:
	var p := OS.get_user_data_dir().path_join("moments_" + tag)
	DirAccess.make_dir_recursive_absolute(p)
	_tmp_dirs.append(p)
	return p


func _find(site_id: String, play: int) -> Dictionary:
	var knobs := DungeonRoster.resolve_knobs({})
	var kinds := ["crypt", "barrow", "catacomb"]
	for n in 60:
		var rec := SiteDungeonRecord.from_dict({site_id = site_id, seed = 1000 + n * 37, kind = kinds[(n + play) % 3], tier = 2})
		rec["size"] = "delve"
		rec["moment"] = {kind = "graves", play = play}
		var p := SiteDungeonPlanner.plan(rec, knobs)
		if not Moments.of(p).is_empty() and int(Moments.of(p).level) == 0 and (Moments.of(p).heaps as Array).size() > 1:
			return p
	return {}


func _here() -> Live:
	var s := lv.site_dungeon_slot_here()
	return Live.here(vw.site_dungeons.state(s)) as Live if s >= 0 else null


func _enter(e: Dictionary) -> Live:
	if lv._in_dungeon:
		lv.action_toggle_dungeon()
		await _frames(10)
	var mouth: Vector2 = e["mouth"]
	var to := ((e["pos"] as Vector2) - mouth).normalized()
	vw.teleport_player(lv.player_actor, Vector3(mouth.x - to.x * 0.5, vw.ground_y_at(mouth.x, mouth.y) + 0.4, mouth.y - to.y * 0.5))
	while vw.is_held(lv.player_actor):
		await physics_frame
	await _frames(20)
	await _press()
	await _frames(20)
	return _here()


func _press() -> void:
	lv.action_context_interact()
	await _frames(3)
	while SiteDescent.is_waiting(lv):
		await physics_frame


## Beside the point `id`, on floor, turned to it.
func _to(n: Live, id: String, off := 1.3) -> void:
	var at := n.at(id)
	var best := at
	var least := INF
	for c: Vector3i in SitePostsLive.here(vw.site_dungeons.state(n.slot)).reach() if SitePostsLive.here(vw.site_dungeons.state(n.slot)) != null else _cells(n):
		var w := vw.site_dungeons.cell_world(n.slot, Vector3(c) + Vector3(0.5, 0.3, 0.5))
		var d := absf(w.distance_to(at) - off)
		if absf(w.y - at.y) < 0.8 and d < least:
			least = d
			best = w
	vw.teleport_player(lv.player_actor, best + Vector3(0, 0.05, 0))
	lv.player_actor.face_yaw = atan2(at.x - best.x, at.z - best.z)
	await _frames(4)


func _cells(n: Live) -> Dictionary:
	var out := {}
	for col: Vector2i in n.best._stand_cols:
		for y: int in n.best._stand_cols[col]:
			out[Vector3i(col.x, y, col.y)] = true
	return out


func _count(n: Live, what: Callable) -> int:
	return (n.laid.heaps as Array).filter(func(id: String) -> bool: return bool(what.call(n._rec(id)))).size()


static func lies(r: Dictionary) -> bool:
	return not bool(r.get("alive", true)) and bool(r.get("dormant", false)) and not bool(r.waking)


static func up(r: Dictionary) -> bool:
	return bool(r.get("alive", false))


func _others_still(n: Live) -> void:
	for r: Dictionary in n.best.occupants:
		if not (n.laid.heaps as Array).has(String(r.id)):
			r.reel_t = 1.0e9


func _reload() -> Live:
	lv.action_quick_load(true)
	vw = lv.world
	vw.arrival_timeout_s = 280.0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < WAIT_MS and (SiteDescent.is_waiting(lv) or vw.is_held(lv.player_actor) or lv.site_dungeon_slot_here() < 0):
		await physics_frame
	await _frames(10)
	return _here()


func _gifts(p: Dictionary) -> int:
	return SiteLoot.ledger_of(lv.session, lv.local_slot).list_items(lv.local_slot).filter(func(it: ItemModel) -> bool: return String(SiteLootGrant.meta(it).get("id", "")) == String(Moments.of(p).gift)).size()


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	lv = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 1
	lv.autosave_root = _tmp("saves")
	lv.prefs_dir = _tmp("prefs")
	lv.enable_autosave = false
	lv.quick_save_base = _tmp("quick").path_join("quick.rlmsav")
	root.add_child(lv)
	await _frames(6)
	vw = lv.world
	vw.arrival_timeout_s = 280.0
	var reader := ValleySiteDungeons.new(vw)
	var ents: Array = (vw.region.design.entrances as Array).filter(func(x: Dictionary) -> bool:
		var s := reader.site_for_slot(int(x["slot"]))
		return not s.is_empty() and String((s.plan as Dictionary).get("preset", "")) == "")
	ents.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["slot"]) < int(b["slot"]))
	var plays := PackedInt32Array([0, 1, 2])
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("plays="):
			plays = PackedInt32Array(Array(a.trim_prefix("plays=").split(",")).map(func(s: String) -> int: return s.to_int()))
	for play: int in plays:
		var e: Dictionary = ents[play % ents.size()]
		var sid := String(reader.site_for_slot(int(e["slot"])).site_id)
		var p := _find(sid, play)
		if p.is_empty():
			_ok(false, "a place for the way %d" % play)
			continue
		if lv._in_dungeon:
			lv.action_toggle_dungeon()
			await _frames(10)
		if vw.site_dungeons != null:
			vw.site_dungeons._drain(int(e["slot"]))
			vw.site_dungeons.unmount(int(e["slot"]))
		(ValleySiteDungeons.new(vw).roster().plans_by_site_id as Dictionary)[sid] = p
		await _graves(e, p)
	for d in _tmp_dirs:
		OS.move_to_trash(d)
	print("SUMMARY: %d/%d PASS, %d FAIL" % [passes, passes + fails, fails])
	quit(0 if fails == 0 else 1)


func _graves(e: Dictionary, p: Dictionary) -> void:
	var m := Moments.of(p)
	var way := String(m.play)
	print("     %s: a %s, the gift in %s, the heaps in %s" % [way, p.kind, m.room, m.heaps])
	var n := await _enter(e)
	if n == null:
		_ok(false, "MG1 %s: in by the mouth, and the moment is mounted" % way)
		return
	_others_still(n)
	var all := (n.laid.heaps as Array).size()
	await _to(n, "sign")
	var look := lv.interact_prompt()
	await _press()
	var read: bool = n.lines.has(Moments.words("graves/%s/sign" % way))
	await _to(n, "gift")
	_ok(_count(n, lies) == all and look == Moments.words("graves/%s/look" % way) and read and lv.interact_prompt() == Moments.words("graves/take", n._gift()),
		"MG1 %s: %d heaps lie, the sign is read, and the gift says what it is" % [way, all], "%s | %s | %s" % [look, read, lv.interact_prompt()])
	# one of them broken beforehand
	var first := n._rec(String(n.laid.heaps[0]))
	n.best._break_bones(first, "smashed", lv.local_slot)
	await _frames(4)
	await _press()
	await _frames(20)
	var line := n.lines[-1]
	var quiet := _count(n, func(r: Dictionary) -> bool: return lies(r) and not bool(r.bones_broken)) if way == "pass" else 0
	if way == "pass":
		var r2 := n._rec(String(n.laid.heaps[1]))
		vw.teleport_player(lv.player_actor, n.best.cell_to_world(r2.cell as Vector3) + Vector3(1.2, 0.1, 0.0))
	await _frames(60 * 4)
	var risen := _count(n, up)
	var least := 1 if way == "pass" else all - 1
	_ok(_gifts(p) == 1 and line == Moments.words("graves/%s/took" % way) and risen >= least and (way != "pass" or quiet == all - 1),
		"MG2 %s: it is in the pack, and %d of %d get up" % [way, risen, all], "%s, quiet %d" % [line, quiet])
	_ok(not up(first) and bool(first.bones_broken), "MG5 %s: the one struck to pieces beforehand does not" % way)
	if way == "stand":
		var far := (n.laid.heaps as Array).map(func(id: String) -> float: return (n._rec(id).cell as Vector3).distance_to(n._rec(id).home as Vector3) * Live.S)
		_ok(far.max() < 9.0, "MG2 stand: they stay where they stand between him and the door", str(far))
	elif way == "come":
		await _to(n, "gift")
		await _frames(60 * 10)
		var gap := INF
		for id: String in n.laid.heaps:
			if up(n._rec(id)):
				gap = minf(gap, n.best.cell_to_world(n._rec(id).cell as Vector3).distance_to(lv.player_actor.global_position))
		_ok(gap < 4.0, "MG2 come: they come to him at the grave (%.1f m)" % gap)
	# saved in the middle
	await _to(n, "gift")
	var sv := lv.action_quick_save(true)
	n = await _reload()
	if n == null:
		_ok(false, "MG3 %s: loaded, he stands in the place again" % way, str(sv.get("error", "")))
		return
	_others_still(n)
	var there := _count(n, up if way != "pass" else func(r: Dictionary) -> bool: return up(r) or lies(r))
	_ok(bool(sv.get("ok", false)) and n.stands("taken") and _gifts(p) == 1 and there == all - 1 and not (n.laid.heaps as Array).any(func(id: String) -> bool: return id == String(first.id) and not n._rec(id).is_empty()),
		"MG3 %s: loaded, the grave is empty, %d of them are about, the broken one is gone" % [way, there], str([n.stands("taken"), _gifts(p), all]))
	# laid back
	await _to(n, "gift")
	var back := lv.interact_prompt()
	await _press()
	await _frames(60 * 3)
	_ok(back == Moments.words("graves/back", n._gift()) and _gifts(p) == 0 and n.stands("back") and not n.stands("taken") and _count(n, up) == 0 and _count(n, lies) == all - 1,
		"MG4 %s: laid back, it is out of the pack and all lie down" % way, "%s | %d up, %d lie" % [back, _count(n, up), _count(n, lies)])
	lv.action_quick_save(true)
	n = await _reload()
	_ok(n != null and n.stands("back") and _count(n, lies) == all - 1 and lv.site_dungeon_slot_here() == int(e["slot"]), "MG4 %s: and stands so when he comes back" % way)
	if way == "stand" and n != null:             # MP1
		await _to(n, "gift")
		n._broken = {}
		var was: Array = n.laid.heaps
		n.laid.heaps = []
		await _press()
		n.laid.heaps = was
		await _frames(60 * 3)
		_ok(_count(n, up) == 0, "MP1 planted: nobody is woken, and MG2 is red")

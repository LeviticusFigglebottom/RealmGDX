extends SceneTree
## Review (b-review, finding F4): the valley's ValleySpellCaster was built once, against the world, the player body
## and the residents that stood when the first spell was cast. Travel and a quick load rebuild the world, the
## player body and the AI stack, but the caster kept the old ones: its focus for the slot read a freed body
## (Vector3.ZERO, so matter near the player stopped stepping), the fire crew held freed residents, and the
## cottages it had lit kept burning in a world that was loaded from before the fire. Headless:
##   godot --headless --path game --script res://scenes/valley/tests/test_review_spells_rebuild.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"

var _passed := 0
var _failed := 0
var _tmp: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _ok(label: String, cond: bool, detail := "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, (" -- " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s%s" % [label, (" -- " + detail) if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _temp_dir(tag: String) -> String:
	var base := OS.get_user_data_dir().path_join("test_review_spells_rebuild_%d_%s" % [OS.get_process_id(), tag])
	DirAccess.make_dir_recursive_absolute(base)
	_tmp.append(base)
	return base


static func _rm(path: String) -> void:
	if path.is_empty() or not DirAccess.dir_exists_absolute(path):
		return
	var d := DirAccess.open(path)
	if d == null:
		return
	d.list_dir_begin()
	var it := d.get_next()
	while it != "":
		if it != "." and it != "..":
			var full := path.path_join(it)
			if d.current_is_dir():
				_rm(full)
			else:
				DirAccess.remove_absolute(full)
		it = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(path)


func _check_caster(sc: LivingValley, when: String) -> void:
	var sp := sc._valley_spells()
	var rec: Dictionary = sp.players.get(sc.local_slot, {})
	var g: Callable = rec.get("getter", Callable())
	var at: Vector3 = g.call() if g.is_valid() else Vector3.INF
	var body := sc.player_actor.global_position
	_ok("%s: the caster follows the slot's live body" % when, at.distance_to(body) < 0.01 and int(rec.get("actor", -1)) == sc.player_actor.actor_id,
		"caster sees %s, body at %s" % [str(at), str(body)])
	var crew_ok := sc.ai_director == null or not is_instance_valid(sc.ai_director) or sc.ai_director.residents == null \
		or (sc._fire_crew != null and sc._fire_crew.residents == sc.ai_director.residents)
	_ok("%s: the fire crew is bound to the live residents" % when, crew_ok)
	_ok("%s: the caster's sites are this world's" % when, sp.plan_sites == sc.world.landscape.site_plan.sites)


func _run() -> void:
	print("=== review: the spell caster follows a rebuilt valley ===")
	var ps: PackedScene = ResourceLoader.load(VALLEY_SCENE)
	var sc: LivingValley = ps.instantiate() as LivingValley
	sc.autosave_root = _temp_dir("saves")
	sc.prefs_dir = _temp_dir("prefs")
	sc.enable_autosave = false
	root.add_child(sc)
	await _frames(3)
	sc.action_select_spell(2)
	_check_caster(sc, "at boot")
	var n_hamlets := sc.session.valley_map.hamlets.size()
	sc._travel_to_hamlet((sc._hamlet_idx + 1) % n_hamlets)
	await _frames(3)
	_check_caster(sc, "after travel")
	_ok("after travel: the slot keeps its chosen spell", String(sc._valley_spells().spell_of(sc.local_slot).name) == "Storm",
		String(sc._valley_spells().spell_of(sc.local_slot).name))
	sc.prepare_for_teardown()
	sc.queue_free()
	await _frames(4)
	AiVoxelModels.clear_cache()
	_ok("no orphan nodes after the valley is freed", int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) == 0,
		"orphans=%d" % int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)))
	for d: String in _tmp:
		_rm(d)
	print("RESULT: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)

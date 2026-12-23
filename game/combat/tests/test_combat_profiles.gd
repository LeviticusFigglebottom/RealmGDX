extends SceneTree
## The combat FSM reads data/combat/profiles.json per weapon and per view (docs/COMBAT_CONTROLS_AUDIT_SPEC.md 4).
##   1. CombatProfiles.resolve() equals docs/combat-profiles/resolved.json for all 13 archetypes x 2 views.
##   2. A light swing driven through ActionFSM spends the table's windup / active / recovery frames.
##   3. NPC windups never go under feedback.json `telegraph_min_ms` (0.40 s), in the FSM and in the valley's
##      encounter tables.
##   4. Parry window, dodge i-frames and stamina come from the table; what protects is the same in both views.
## Run: godot --headless --path game --script res://combat/tests/test_combat_profiles.gd   (exit = failed checks)

var fails := 0
var checks := 0


func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		fails += 1
	print(("    ok " if ok else "    x ") + msg)


func _initialize() -> void:
	_golden()
	_fsm_frames()
	_telegraph_floor()
	_views_differ()
	print("COMBAT PROFILES: %d checks, %d failed" % [checks, fails])
	quit(fails)


static func _same(a: Variant, b: Variant, path: String, diffs: Array) -> void:
	if a is Dictionary and b is Dictionary:
		for k: Variant in (a as Dictionary).keys():
			if not (b as Dictionary).has(k):
				diffs.append(path + "/" + str(k) + " missing")
			else:
				_same((a as Dictionary)[k], (b as Dictionary)[k], path + "/" + str(k), diffs)
		for k: Variant in (b as Dictionary).keys():
			if not (a as Dictionary).has(k):
				diffs.append(path + "/" + str(k) + " extra")
	elif a is Array and b is Array:
		if (a as Array).size() != (b as Array).size():
			diffs.append("%s %s != %s" % [path, a, b])
		else:
			for i in (a as Array).size():
				_same((a as Array)[i], (b as Array)[i], "%s[%d]" % [path, i], diffs)
	elif (a is float or a is int) and (b is float or b is int):
		if absf(float(a) - float(b)) > 0.0001:
			diffs.append("%s %s != %s" % [path, a, b])
	elif a == null or b == null:
		if a != b:
			diffs.append("%s %s != %s" % [path, a, b])
	elif str(a) != str(b):
		diffs.append("%s %s != %s" % [path, a, b])


func _golden() -> void:
	print("== 1. resolver equals docs/combat-profiles/resolved.json")
	var path := ProjectSettings.globalize_path("res://").path_join("../docs/combat-profiles/resolved.json")
	var golden: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	check(golden is Dictionary, "resolved.json loads")
	if not (golden is Dictionary):
		return
	var archs: Dictionary = golden["archetypes"]
	check(archs.size() == 13 and CombatProfiles.archetype_keys().size() == 13, "13 archetypes in both (%d, %d)" % [archs.size(), CombatProfiles.archetype_keys().size()])
	var total := 0
	var bad := 0
	for key: String in archs.keys():
		for prof: String in ["tp", "fp"]:
			total += 1
			var diffs: Array = []
			_same((archs[key] as Dictionary)[prof], CombatProfiles.resolve(key, prof), key + "|" + prof, diffs)
			if not diffs.is_empty():
				bad += 1
				print("      ", diffs.slice(0, 4))
	check(total == 26 and bad == 0, "%d of %d archetype/view rows match the golden file" % [total - bad, total])


func _run_light(fsm: ActionFSM) -> Dictionary:
	var n := {ActionFSM.State.WINDUP: 0, ActionFSM.State.ACTIVE: 0, ActionFSM.State.RECOVER: 0}
	fsm.begin_attack(&"right")
	fsm.release_attack()
	for i in 400:
		if n.has(fsm.state):
			n[fsm.state] += 1
		elif i > 0:
			break
		fsm.tick(ActionFSM.FRAME)
	return n


func _fsm_frames() -> void:
	print("== 2. a light swing spends the table's frames (60 fps)")
	var style := RigWorld.style(&"default")
	for key: String in ["arming_sword", "falchion", "great_dane_axe", "rondel_dagger", "ash_spear", "lucerne_warhammer", "bastard_longsword", "halberd"]:
		for view: StringName in [&"tp", &"fp"]:
			var fsm := ActionFSM.new(style)
			CombatProfiles.bind(fsm, key, view)
			var row: Dictionary = CombatProfiles.resolve(key, String(view))["light"]
			var n := _run_light(fsm)
			var ok := absi(int(n[ActionFSM.State.WINDUP]) - int(row["w"])) <= 1 and absi(int(n[ActionFSM.State.ACTIVE]) - int(row["a"])) <= 1 \
				and absi(int(n[ActionFSM.State.RECOVER]) - int(row["r"])) <= 1
			var tot := int(n[ActionFSM.State.WINDUP]) + int(n[ActionFSM.State.ACTIVE]) + int(n[ActionFSM.State.RECOVER])
			check(ok and absi(tot - int(row["total"])) <= 1, "%s %s light: table %d/%d/%d, FSM %d/%d/%d" % [key, view, row["w"], row["a"], row["r"],
				n[ActionFSM.State.WINDUP], n[ActionFSM.State.ACTIVE], n[ActionFSM.State.RECOVER]])


func _telegraph_floor() -> void:
	print("== 3. enemy telegraphs are 0.40 s or longer")
	var floor_s := CombatProfiles.telegraph_min_sec()
	check(is_equal_approx(floor_s, 0.40), "feedback.json telegraph_min_ms = %d ms" % roundi(floor_s * 1000.0))
	var style := RigWorld.style(&"default")
	var shortest := INF
	var shortest_key := ""
	for key: String in CombatProfiles.archetype_keys():
		var fsm := ActionFSM.new(style)
		CombatProfiles.bind(fsm, key, &"fp", true)        # an NPC always fights on the tp table
		fsm.begin_attack(&"right")
		fsm.release_attack()
		var w := fsm.windup_sec()
		var frames := 0
		for i in 400:
			if fsm.state != ActionFSM.State.WINDUP:
				break
			frames += 1
			fsm.tick(ActionFSM.FRAME)
		var played := float(frames) * ActionFSM.FRAME
		if not fsm.is_ranged_draw() and played < shortest:
			shortest = played
			shortest_key = key
		if not fsm.is_ranged_draw():
			check(w >= floor_s - 0.0001 and played >= floor_s - ActionFSM.FRAME * 0.5, "NPC %s windup %.3f s (played %.3f s)" % [key, w, played])
	print("      shortest NPC melee windup: %s %.3f s" % [shortest_key, shortest])
	# The player's dagger is quicker than the floor; the floor is for enemies only.
	var pf := ActionFSM.new(style)
	CombatProfiles.bind(pf, "rondel_dagger", &"fp")
	pf.begin_attack(&"right")
	check(pf.windup_sec() < floor_s, "the player's first-person dagger is not floored (%.3f s)" % pf.windup_sec())
	# The valley's own encounter tables (AI track): every windup_sec literal at or over the floor.
	var src := FileAccess.get_file_as_string("res://scenes/valley/valley_combat_encounters.gd")
	var re := RegEx.new()
	re.compile("\"windup_sec\":\\s*([0-9.]+)")
	var lowest := INF
	var count := 0
	for m: RegExMatch in re.search_all(src):
		count += 1
		lowest = minf(lowest, float(m.get_string(1)))
	check(count >= 4 and lowest >= floor_s, "valley encounter windups: %d rows, shortest %.2f s" % [count, lowest])


func _views_differ() -> void:
	print("== 4. one FSM, two profiles")
	var tp := CombatProfiles.resolve("arming_sword", "tp")
	var fp := CombatProfiles.resolve("arming_sword", "fp")
	check(int(tp["light"]["total"]) == 44 and int(fp["light"]["total"]) == 32, "arming sword light: 44 f third person, 32 f first person")
	check(is_equal_approx(CombatProfiles.parry_window_sec("arming_sword", "tp"), CombatProfiles.parry_window_sec("arming_sword", "fp")),
		"parry window %.3f s third person, %.3f s first person" % [CombatProfiles.parry_window_sec("arming_sword", "tp"), CombatProfiles.parry_window_sec("arming_sword", "fp")])
	check(CombatProfiles.iframes_sec("arming_sword", "tp") > 0.0 and is_equal_approx(CombatProfiles.iframes_sec("arming_sword", "tp"), CombatProfiles.iframes_sec("arming_sword", "fp")), "dodge i-frames %.3f s third person, %.3f s first person" % [CombatProfiles.iframes_sec("arming_sword", "tp"), CombatProfiles.iframes_sec("arming_sword", "fp")])
	var style := RigWorld.style(&"default")
	var fsm := ActionFSM.new(style)
	CombatProfiles.bind(fsm, "arming_sword", &"tp")
	check(is_equal_approx(fsm.tuned_stamina(false), float(tp["stamina"]["light"])) and is_equal_approx(fsm.tuned_stamina(true), float(tp["stamina"]["heavy"])),
		"stamina from the table: light %d, heavy %d" % [tp["stamina"]["light"], tp["stamina"]["heavy"]])
	check(fsm.dodge() and fsm.invulnerable(), "a dodge is invulnerable at its start")
	var t := 0.0
	while fsm.invulnerable() and t < 2.0:
		fsm.tick(ActionFSM.FRAME)
		t += ActionFSM.FRAME
	check(absf(t - CombatProfiles.iframes_sec("arming_sword", "tp")) <= ActionFSM.FRAME * 1.5, "i-frames last %.3f s (table %.3f s)" % [t, CombatProfiles.iframes_sec("arming_sword", "tp")])
	# A swap mid-swing waits for the swing to end.
	var f2 := ActionFSM.new(style)
	CombatProfiles.bind(f2, "arming_sword", &"tp")
	f2.begin_attack(&"right")
	f2.release_attack()
	f2.tick(ActionFSM.FRAME)
	CombatProfiles.bind(f2, "arming_sword", &"fp")
	check(String(f2.tuning.get("profile", "")) == "tp", "a view change mid-swing keeps the running table")
	for i in 200:
		f2.tick(ActionFSM.FRAME)
	f2.begin_attack(&"right")
	check(String(f2.tuning.get("profile", "")) == "fp", "the next swing uses the new view's table")

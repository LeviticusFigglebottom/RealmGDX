extends SceneTree
## Cloud DB play judge, the live hooks (docs/cloud/db/JUDGE.md): the way out after the boss and the moment, as the
## valley's site dungeon slots (ValleySiteDungeons) give them to the interact key and the room toast, on levels built by
## the real builder.
##   W1 the builder puts the way out's two ends on the level (the boss room's foot, the way in's top)
##   W2 while the boss lives the way out is no way (link_target {}: no prompt, no use)
##   W3 with the boss slain its foot gives the kind's own prompt, and taking it sets the player at the way in of the same
##      level (a den: one level) and opens the shortcut through site_dungeon_progress (shortcut_opened 1)
##   W4 a delve: from the boss's level the way out goes to level 1's way in; from the way in's end it never goes down
##   W5 the moment's line comes once when its room is first entered, never in another room
## Planted fault: F1 the same link not marked as the way out (as the S rope was) would be taken down from the way in
## to the boss's level: the shortcut mark is what bars it.
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_judge_live.gd

var _pass := 0
var _fail := 0
var _calls: Array = []


func _ok(id: String, ok: bool, what: String, got: String = "") -> void:
	print("  [%s] [%s] %s%s" % ["PASS" if ok else "FAIL", id, what, (" -- " + got) if got != "" else ""])
	if ok:
		_pass += 1
	else:
		_fail += 1


func _initialize() -> void:
	create_timer(240.0).timeout.connect(func() -> void:   # a script error ends _run without quit: say so instead of hanging CI
		print("FAIL watchdog: the test ran past 240 s")
		quit(2))
	call_deferred("_run")


## A game session stand-in: the subsystem registry SiteDungeonSave lives in.
class GS:
	extends RefCounted
	var subs := {}
	func register_subsystem(n: String, a: Object) -> void:
		subs[n] = a
	func get_subsystem(n: String) -> Object:
		return subs.get(n, null)


## A session stand-in: game_session and submit_sim_command for site_dungeon_progress (open_shortcut only).
class Sess:
	extends RefCounted
	var game_session := GS.new()
	var calls: Array = []
	func submit_sim_command(slot: int, cmd: StringName, args: Dictionary) -> Dictionary:
		calls.append([slot, String(cmd), args])
		var save := SiteDungeonSave.of(self)
		if String(cmd) == "site_dungeon_progress" and String(args.get("action", "")) == "open_shortcut":
			return {ok = true, result = save.open_shortcut(slot, String(args.site_id))}
		return {ok = false}


class World:
	extends Node3D
	var session: Object = null
	var region: Object = null


func _plan(kind: String, size: String, tier: int, s: int) -> Dictionary:
	var rec := SiteDungeonRecord.from_dict({site_id = "jl_%s_%d" % [kind, s], seed = 777 + s * 7919, kind = kind, tier = tier, biome = "mixed_forest"})
	if size != "":
		rec["size"] = size
	return SiteDungeonPlanner.plan(rec, DungeonRoster.resolve_knobs({}), SiteDungeonPlanner.rules(), SiteDungeonPlanner.theme_kinds())


func _slot(vsd: ValleySiteDungeons, plan: Dictionary, level: int) -> Dictionary:
	var built := SiteDungeonBuilder.build_level(plan, level)
	var at := Node3D.new()   # take_link reads where the level stands (root, rel): without them the run stopped here for good
	(vsd.world as Node3D).add_child(at)
	var st := {site_id = String(plan.site_id), plan = plan, level = level, built = built, near = {}, local_off = Vector3.ZERO, root = at, rel = Vector3.ZERO}
	vsd.slots[0] = st
	return st


func _run() -> void:
	print("== test_db_judge_live ==")
	var w := World.new()
	var sess := Sess.new()
	w.session = sess
	root.add_child(w)
	var vsd := ValleySiteDungeons.new(w)
	var save := SiteDungeonSave.of(sess)

	# a den: one level, the way out a rope from the boss room up to the way in
	var p := _plan("beast_nest", "den", 1, 0)
	var wo: Dictionary = p.mission.way_out
	var lid := String(wo.link)
	var st := _slot(vsd, p, 0)
	var lps: Dictionary = (st.built as Dictionary).get("link_points", {})
	_ok("W1", lps.has(lid) and lps.has(lid + "@to"), "the builder puts both ends of the way out (%s) on the den's level" % lid, str(lps.keys()))
	_ok("W2", vsd.link_target(0, lid).is_empty() and vsd.use_prompt(0, {kind = "link", id = lid}) != SiteJudge.row("beast_nest").way_out.prompt,
		"while the boss lives the way out is no way")
	var bp := DbBossBook.boss_pack(p)
	save.slay(0, String(p.site_id), SiteDungeonSave.pack_key(bp), p)
	var t := vsd.link_target(0, lid)
	var prompt := vsd.use_prompt(0, {kind = "link", id = lid})
	var r := vsd.take_link(0, lid, 0)
	var at_top: Vector3 = vsd._stand_world(0, lps[lid + "@to"] as Vector3i)
	var opened := int(save.site_state(String(p.site_id)).get("shortcut_opened", 0))
	_ok("W3", not t.is_empty() and prompt == String(SiteJudge.row("beast_nest").way_out.prompt) and bool(r.ok) and (r.at as Vector3).is_equal_approx(at_top) and opened == 1,
		"with the boss slain: '%s', taken to the way in, shortcut opened" % prompt, "t %s r %s opened %d" % [str(t), str(r), opened])

	# a delve: the way out from the boss's level to level 1's way in, never back down
	var pd := _plan("dragon_roost", "", 3, 1)
	var last := (pd.levels as Array).size() - 1
	var lid2 := String(pd.mission.way_out.link)
	var save_ok := last >= 1
	_slot(vsd, pd, 0)
	var top_lps: Dictionary = (vsd.slots[0].built as Dictionary).get("link_points", {})
	save.slay(0, String(pd.site_id), SiteDungeonSave.pack_key(DbBossBook.boss_pack(pd)), pd)
	var from_top := vsd.link_target(0, lid2)
	# planted: unmark it, as the S rope was, and the way in's end leads down to the boss
	for lk: Dictionary in pd.links:
		if String(lk.id) == lid2:
			lk["shortcut"] = false
	var exploit := vsd.link_target(0, lid2)
	for lk: Dictionary in pd.links:
		if String(lk.id) == lid2:
			lk["shortcut"] = true
	vsd.slots[0].level = last
	vsd.slots[0].built = {link_points = {}, origin = Vector3i.ZERO}
	var from_boss := vsd.link_target(0, lid2)
	_ok("W4", save_ok and top_lps.has(lid2) and from_top.is_empty() and int(from_boss.get("level", -1)) == 0 and String(from_boss.get("room", "")) == String(pd.levels[0].entry),
		"a %d-level roost: the way out goes from the boss's level to the way in, never down from it" % (last + 1), "top %s boss %s" % [str(from_top), str(from_boss)])
	_ok("F1", int(exploit.get("level", -1)) == last, "planted: unmarked, the way in's end would lead down to the boss's level", str(exploit))

	# the moment, once
	var mo: Dictionary = pd.mission.moment
	var st2 := {plan = pd, level = int(mo.level)}
	var other := String(pd.levels[0].entry) if String(pd.levels[0].entry) != String(mo.room) else String(pd.mission.boss.room)
	var l0 := SiteJudge.moment_line(st2, other)
	var l1 := SiteJudge.moment_line(st2, String(mo.room))
	var l2 := SiteJudge.moment_line(st2, String(mo.room))
	_ok("W5", l0 == "" and l1 != "" and l1 != String(SiteJudge.row("dragon_roost").moment.line) and ((SiteJudge.data().greats as Dictionary).values().map(func(g: Dictionary) -> String: return String(g.line)) + (SiteJudge.data().signs as Dictionary).values()).has(l1) and l2 == "", "what stands in the moment's room is told once, there only, and nothing that does not happen", "%s|%s|%s" % [l0, l1, l2])

	var in_den := SiteJudge.moment_line({plan = p, level = int(p.mission.moment.level)}, String(p.mission.moment.room))
	_ok("W6", String(p.mission.moment.room) != String(p.mission.boss.room) or in_den == "", "before the face of a den's lord nothing is said", in_den)

	w.queue_free()
	print("test_db_judge_live: %d passed, %d failed" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)

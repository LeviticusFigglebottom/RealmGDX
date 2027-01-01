extends SceneTree
## Cloud PR gate (QA AUDIT_8, section 2: "I'm the best chandler in Brackenford", said in Belorgard): the people of the Sunken
## Flagon live in the town outside its door and in the world he chose. New Journey, Dark Age, seed 11; in by the door's E.
##   IT1  inside they have the town's name, ruler, realm, laws and world, as the street has them; the room keeps its own air
##   IT2  every regular, asked everything he can be asked, names no other town and no other lord; some say the town's name, and
##        some the ruler's
##   IT3  they can be asked of the rulers, and speak as a chief's people do
##   IT4  a ruler who fell while he was outside is fallen when he comes in again
##   IT5  the inn on its own, without a journey, keeps the town it was written with
##   IT6  PLANTED: a house that is not told keeps its old lord, and IT1's question sees it
##   IT7  0 SCRIPT ERROR
##   godot --headless --path game --script res://tests/pr/test_inn_town.gd   (exit = failures)
##   ... -- --preset=free_cities   another world;  -- --start=<card of the ways to begin>   another start

const Drive := preload("res://tests/townlife/town_drive.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const SeedT := preload("res://people/inn_seed.gd")
const SAME := ["name", "ruler", "faction", "government", "policies", "world"]
const OLD := ["Brackenford", "Fenwick", "Bracken Vale"]


## Every engine error of the run (the driver has no ear of its own).
class Ear extends Logger:
	var lines: Array[String] = []
	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_SCRIPT:
			lines.append("%s:%d %s %s" % [file, line, code, rationale])


var fails := 0
var checks := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, ok: bool, detail: Variant = "") -> void:
	checks += 1
	fails += int(not ok)
	print("CHECK %s %s %s" % ["ok  " if ok else "FAIL", id, str(detail).left(900)])


static func differs(house: Object, town: Object) -> Array:
	return SAME.filter(func(k: String) -> bool: return str(house.settlement_info.get(k)) != str(town.settlement_info.get(k)))


func _enter(d: Drive) -> Node:
	var e: Dictionary = FlagonDoor.of(d.v).entry()
	LJ.stand(d.v, (e["door"] as Vector3) + (e["out_dir"] as Vector3) * 1.2, e["door"])      # set down before the door; the key is his
	for _try in 6:                                      # a passer-by may stand in the way of the first key
		await d.frames(40)
		LJ.face(d.v, e["door"])
		if LJ.prompt(d.v).contains("Enter"):
			await d.press(&"interact")
		var t := Time.get_ticks_msec()
		while d.launcher.active_scene_id != "inn" and Time.get_ticks_msec() - t < 15000:
			await process_frame
		if d.launcher.active_scene_id == "inn":
			break
		print("not in yet: prompt '%s', cards %s" % [LJ.prompt(d.v), LJ.card_ids(d.v)])
	if d.launcher.active_scene_id != "inn":
		return null
	for _i in 60:
		await physics_frame
	return d.launcher.active_world


func _all_said(b: Object, person: int) -> String:
	var out := PackedStringArray()
	for npc: int in b.npc_ids():
		var r: Dictionary = b.dialogue.call(&"_open", person, npc)
		for l: Dictionary in r.get("lines", []):
			out.append(String(l.text))
		for topic: String in ["self", "ruler", "rumours", "smalltalk", "prices", "work"]:
			var a: Dictionary = b.dialogue.choose(person, npc, "topic:" + topic)
			for l: Dictionary in a.get("lines", []):
				out.append(String(l.text))
	return " / ".join(out)


func _run() -> void:
	var ear := Ear.new()
	OS.add_logger(ear)
	var d := Drive.new(self, "inn_town")
	var opt := {"preset": "dark_age", "start": "", "seed": "11"}
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2:
			opt[kv[0]] = kv[1]
	ValleyArrival.ask_without_window = false
	var info := await d.boot(String(opt.start), int(opt.seed), {} if String(opt.start) != "" else {"preset": String(opt.preset)})
	if not bool(info.get("ok", false)):
		print("no journey: ", info)
		quit(1)
		return
	ValleyOrientation.of(d.v).choose("skip")
	await d.frames(60)
	var town: Object = d.v.session.deeds.store
	var inn := await _enter(d)
	_ok("IT1 he is in the Flagon", inn != null, d.launcher.active_scene_id)
	if inn == null:
		quit(1)
		return
	var b: Object = inn.get("bubble")
	var si: Dictionary = b.store.settlement_info
	_ok("IT1 they live where the street lives", differs(b.store, town).is_empty() and String(si["name"]) == "Belorgard" and b.store.display_name(b.store.settlement_id) == "Belorgard",
		[differs(b.store, town), si["name"], si["ruler"], si["faction"], si["ambience"]])
	var person := int((b.players[0] as Dictionary).person)
	var said := _all_said(b, person)
	_ok("IT2 no other town and no other lord", OLD.all(func(w: String) -> bool: return not said.contains(w)) and said.contains(String(si["name"])) and said.contains(String(si["ruler"])),
		["another town:", OLD.filter(func(w: String) -> bool: return said.contains(w)), "says %s:" % si["name"], said.contains(String(si["name"])), "says %s:" % si["ruler"], said.contains(String(si["ruler"])), said])
	var asked := 0
	for npc: int in b.npc_ids():
		asked += int((b.dialogue.call(&"_open", person, npc).get("menu", []) as Array).any(func(m: Dictionary) -> bool: return String(m.id) == "topic:ruler"))
	_ok("IT3 they can be asked of the rulers", asked >= 5, asked)
	# out, a ruler falls, in again: told anew by the same door
	town.settlement_info["ruler"] = "Sigrun of Nowhere"
	inn.call(&"reenter_interior", (inn.get("session_config") as Dictionary).duplicate(true))
	_ok("IT4 the fallen ruler is fallen here too", String(b.store.settlement_info["ruler"]) == "Sigrun of Nowhere", b.store.settlement_info["ruler"])
	var alone: Object = SeedT.build(7)
	_ok("IT5 without a journey the inn keeps its own town", String(alone.settlement_info["name"]) == "Brackenford" and not TownWorld.lodge(alone, null))
	_ok("IT6 PLANTED: a house not told is seen", differs(alone, town).has("ruler") and differs(alone, town).has("name"), differs(alone, town))
	_ok("IT7 0 SCRIPT ERROR", ear.lines.is_empty(), ear.lines)
	print("TEST inn_town %s (%d checks, %d failed)" % ["PASS" if fails == 0 else "FAIL", checks, fails])
	quit(fails)

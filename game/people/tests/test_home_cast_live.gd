extends SceneTree
## The first evening in somebody else's life, in the worlds of New Journey: nobody and nothing the player reads is the preset
## town's (HomeCast). Per world: a life is taken over (a noble, a beggar, in turn), he speaks with four of the town, and every
## line, row, notice, goal, name over a head and sign is looked through for the hand-written names.
##   HL1 the journey keeps a cast; HL2 no hand-written name in all he read.
## Planted (PLANT=1): the written sentences are not put right (HL2 red).
##   env WORLDS="old_empire:noble,dark_age:beggar" for some of them.

const LJ := preload("res://tests/life/life_journey.gd")
const Station := preload("res://tests/life/test_life_regard_station.gd")
const ValleyNames := preload("res://people/valley_names.gd")
const ALL := "old_empire:noble,dark_age:beggar,free_cities:noble,shattered_provinces:beggar,frontier_colonies:noble,daggerfall_classic:beggar"

var v: LivingValley = null
var vt: ValleyTalk = null
var launcher: RealmLauncher = null
var read := {}                # text -> where it stood
var _of_elsewhere := RegEx.create_from_string(" of (?!Belorgard)[A-Z]")
var fails := 0
var n := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _check(ok: bool, what: String, got: Variant = "") -> void:
	n += 1
	fails += 0 if ok else 1
	print("  [%s] %s%s" % ["ok" if ok else "FAIL", what, "" if ok else " -- " + str(got).left(1500)])


func _frames(k: int) -> void:
	for _i in k:
		await process_frame


func _begin(world: String, want: String) -> bool:
	var tmp := OS.get_user_data_dir().path_join("home_cast_%s_%s" % [world, want])
	DirAccess.make_dir_recursive_absolute(tmp)
	launcher = Station.FD.make_launcher(self, tmp, "home_cast_" + world)
	await _frames(3)
	var menu := launcher.menu_node
	menu.select_preset(world)
	menu.set_world_seed(11)
	if not bool(menu.start_watch_world(5).get("ok", false)):
		return false
	var ch: Object = menu.watch_mode.ch
	var roles: Array = {"noble": ["noble", "heir", "ruler"], "beggar": ["beggar", "laborer"]}.get(want, [want])
	for role: String in roles:
		for row: Dictionary in menu.spawn_picker.inspect_settlements(ch):
			var sid := int(row["id"])
			menu.spawn_picker.generate_backgrounds(ch, sid, 0)
			for p: Dictionary in menu.spawn_picker.takeover_everyone(ch, sid, 0):
				if String(p["role"]) == role:
					menu.choose_takeover(int(p["id"]))
					menu.launch_new_world()
					await _frames(8)
					v = launcher.active_world as LivingValley
					print("HE IS %s, %s of %s (%s)" % [p["name"], p["role"], row.get("name", "?"), world])
					return v != null
	return false


func _note(where: String, text: String) -> void:
	if text.strip_edges() != "" and not read.has(text):
		read[text] = where


## Everything that stands on the picture just now.
func _look() -> void:
	for l: Node in root.find_children("*", "Label", true, false) + root.find_children("*", "RichTextLabel", true, false) + root.find_children("*", "Label3D", true, false):
		if (l is Label3D and (l as Label3D).is_visible_in_tree()) or (l is Control and (l as Control).is_visible_in_tree()):
			_note(String(l.name), String(l.get(&"text")))
	for l: Dictionary in vt.last_response.get("lines", []) if vt.is_open() else []:
		_note("said", String(l.get("text", "")))
	for r: Dictionary in vt.last_response.get("page", vt.last_response.get("menu", [])) if vt.is_open() else []:
		_note("row", String(r.get("label", "")))


func _talk() -> void:
	_look()
	var asked := {}
	for _n in 5:
		var next := ""
		for r: Dictionary in vt.last_response.get("page", vt.last_response.get("menu", [])):
			var id := String(r["id"])
			if next == "" and not asked.has(id) and id != "farewell" and not id.begins_with("attitude:") and not id.contains("trade"):
				next = id
		if next == "" or not vt.is_open():
			break
		asked[next] = true
		vt.choose(next)
		await _frames(20)
		_look()
	vt.close()
	await _frames(10)


func _run() -> void:
	HomeCast.new_journeys = true
	var which := OS.get_environment("WORLDS") if OS.get_environment("WORLDS") != "" else ALL
	for w: String in which.split(","):
		await _world(w.get_slice(":", 0), w.get_slice(":", 1))
	HomeCast.new_journeys = false
	print("TEST home_cast_live %s (%d of %d)" % ["PASS" if fails == 0 else "FAIL", n - fails, n])
	quit(0 if fails == 0 else 1)


func _world(world: String, want: String) -> void:
	read = {}
	var at := "%s, %s" % [world, want]
	if not await _begin(world, want):
		_check(false, "HL0 %s: no such life begins" % at)
		return
	_check(HomeCast.on() and v.session.journey.has(HomeCast.KEY), "HL1 %s: the journey keeps a cast" % at, v.session.journey.keys())
	if OS.get_environment("PLANT") == "1":
		HomeCast._re = null
	vt = ValleyTalk.of(v)
	await create_timer(4.0).timeout
	_look()
	ValleyLawLife.pass_minutes(v, 240)
	v.world.teleport_player(v.player_actor, TownDuty._spot(v, {"at": ["well", "stand", 0]}) + Vector3(0.0, 0.05, 0.0))      # STAGED: out of his house
	await create_timer(3.0).timeout
	var met := {}
	for _round in 30:
		for a: ValleyResidents.Agent in v.ai_director.residents.agents:
			if met.size() >= 4 or met.has(a.key) or (a.phase != ValleyResidents.PH_AT and a.phase != ValleyResidents.PH_WALK):
				continue
			_note("name", String(a.person.get("name", "")))
			await LJ.walk_to(self, v, a.pos + Vector3(sin(a.yaw), 0.0, cos(a.yaw)) * 1.1, 0.0)
			LJ.face(v, a.pos)
			_look()
			await LJ.press(self, v, &"interact")
			await _frames(3)
			if v.hud_orchestrator.is_interaction_card_open():
				_look()
				v.hud_orchestrator.interaction_card.close()
				await _frames(2)
			if vt.is_open():
				met[vt.talking_key] = true
				await _talk()
		if met.size() >= 4:
			break
		await _frames(30)
	for e: Dictionary in ValleyErrands.new(v.session).rows():
		for k: String in ["hook", "ask", "objective", "label"]:
			_note("errand " + String(e["id"]), String(e.get(k, "")).format(_names_of_all()))
	_check(met.size() >= 3, "HL2 %s: he has spoken with somebody" % at, met.keys())
	var hand := _hand()
	var wrong: Array = []
	for t: String in read:
		var m := hand.search(t)
		while m != null and _of_elsewhere.search(t, m.get_end()) != null and _of_elsewhere.search(t, m.get_end()).get_start() == m.get_end():
			m = hand.search(t, m.get_end())           # ("Maud of Keliwick" is somebody of this world)
		if m != null:
			wrong.append([read[t], m.get_string(), t.left(160)])
	_check(wrong.is_empty(), "HL2 %s: nothing of the preset's town in %d things he read" % [at, read.size()], wrong)
	launcher.queue_free()
	v = null
	vt = null
	launcher = null
	await _frames(20)
	await create_timer(1.0).timeout


func _names_of_all() -> Dictionary:
	var out := {}
	for p: Dictionary in v.ai_director.residents.table.people:
		out[String(p["key"])] = p["speaker"]
	return out


## The hand-written names; not those of somebody who lives in this world by the same given name.
func _hand() -> RegEx:
	var words := {"Flagon": true, "FLAGON": true}
	var figures: Dictionary = (DataPacks.load_json("stories/stories.json") as Dictionary)["figures"]
	for k: String in figures:
		for f: String in figures[k]:
			if f.contains(" ") and not f.begins_with("The "):
				words[f] = true
	for w: String in ["Gunnora Stray", "Lettice Munnion", "Ede Vorrel", "Quillon Dask", "Merle Oakum", "Halka Brume", "Tove Underhay", "Berrin Lint", "Sunniva Crake"]:
		words[w] = true
	for p: String in ValleyNames.canon()["people"]:
		var first := ValleyNames.first_of(p)
		words[p] = true
		if not first in ["Red", "Sable", "Jack", "Kestrel", "Mother", "Hilda", "Bram", "Maren", "Alden", "Osric", "Rowan", "Godwin", "Brennan", "Gareth", "Isolde", "Corvin"]:
			words[first] = true
	for e: int in v.session.deeds.store.extra:
		words.erase(String(v.session.deeds.store.call(&"first_name", e)))
	var re := RegEx.new()
	re.compile("\\b(%s)\\b" % "|".join(PackedStringArray(words.keys())))
	return re

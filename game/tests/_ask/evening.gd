extends SceneTree
## Who steps into an existing life is spoken to as that person: ten talks in his town, printed as he reads them
## (who it is, every line with its kind, the rows, and what the first two rows are answered).
## LIFE=noble (default) | guard | merchant | priest ...; TALKS=10.
##   godot --headless --path game --script res://tests/people_p4/test_talks_as_another.gd

const LJ := preload("res://tests/life/life_journey.gd")
const Station := preload("res://tests/life/test_life_regard_station.gd")

var v: LivingValley = null
var vt: ValleyTalk = null
var met := {}
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _begin(want: String) -> Dictionary:
	var tmp := OS.get_user_data_dir().path_join("talks_as_%s_%s" % [OS.get_environment("WORLD"), want])
	DirAccess.make_dir_recursive_absolute(tmp)
	var launcher: RealmLauncher = Station.FD.make_launcher(self, tmp, "talks_as")
	await _frames(3)
	var menu := launcher.menu_node
	menu.select_preset(OS.get_environment("WORLD"))
	menu.set_world_seed(11)
	if not bool(menu.start_watch_world(5).get("ok", false)):
		return {}
	var ch: Object = menu.watch_mode.ch
	HomeCast.new_journeys = true
	var folks := {}
	for row: Dictionary in menu.spawn_picker.inspect_settlements(ch):
		folks[row.get("culture_id", "")] = int(folks.get(row.get("culture_id", ""), 0)) + 1
	print("PEOPLES OF THIS WORLD'S TOWNS ", folks)
	var roles: Array = {"noble": ["noble", "heir", "ruler"], "beggar": ["beggar", "laborer"], "guard": ["guard", "soldier"]}.get(want, [want])
	for role: String in roles:
		for row: Dictionary in menu.spawn_picker.inspect_settlements(ch):
			if OS.get_environment("FOLK") != "" and String(row.get("culture_id", "")) != OS.get_environment("FOLK"):
				continue
			var sid := int(row["id"])
			menu.spawn_picker.generate_backgrounds(ch, sid, 0)
			for p: Dictionary in menu.spawn_picker.takeover_everyone(ch, sid, 0):
				if String(p["role"]) == role:
					menu.choose_takeover(int(p["id"]))
					menu.launch_new_world()
					await _frames(8)
					v = launcher.active_world as LivingValley
					return {"launcher": launcher, "ok": v != null, "who": p, "town": row}
	return {"launcher": launcher}


func _say(what: String) -> void:
	for l: Dictionary in vt.last_response.get("lines", []):
		print("   %s [%s%s] %s" % [what, l.get("kind", "-"), ", his" if l.get("his", false) else "", l.get("text", "")])
	print("   %s ROWS %s" % [what, " | ".join(PackedStringArray((vt.last_response.get("page", vt.last_response.get("menu", [])) as Array).map(func(r: Dictionary) -> String: return "%s (%s)" % [r.get("label", ""), r.get("id", "")])))])


func _talk(name_: String, asks: int) -> void:
	print("TALK %d | %s | %.1f h" % [met.size(), name_, v.atmosphere_rig.get_hour()])
	_say("opens")
	var asked := {}
	for _n in asks:
		var next := ""
		for r: Dictionary in vt.last_response.get("page", vt.last_response.get("menu", [])):
			var id := String(r["id"])
			if next == "" and not asked.has(id) and not (id in ["farewell", "menu:more", "menu:questions"]) and not id.begins_with("attitude:") and not id.contains("trade"):
				next = id
				print("   HE: ", r.get("label", ""))
		if next == "" or not vt.is_open():
			break
		asked[next] = true
		vt.choose(next)
		await _frames(20)
		if vt.is_open():
			_say("answers")
	vt.close()
	await _frames(20)


func _run() -> void:
	var want := OS.get_environment("LIFE") if OS.get_environment("LIFE") != "" else "noble"
	var talks := int(OS.get_environment("TALKS")) if OS.get_environment("TALKS") != "" else 10
	var j := await _begin(want)
	if not bool(j.get("ok", false)):
		print("FAIL TA0 no life begins as ", want)
		quit(1)
		return
	vt = ValleyTalk.of(v)
	print("HE IS ", j["who"])
	print("TOWN ", j["town"])
	print("PEOPLE OF THE TOWN ", (v.session.journey[HomeCast.KEY] as Dictionary).get("people"))
	print("TIES ", (v.session.journey[HomeCast.KEY] as Dictionary).get("ties"))
	await create_timer(5.0).timeout
	# the morning's word, as he gets it: whoever waits for him
	var waits: Dictionary = ValleyOwnLife.waits(v)
	print("WAITS ", waits, " AIM ", v.hud.goal_text())
	if waits.has("at"):
		await LJ.walk_to(self, v, waits["at"], 1.2)
		for _i in 300:
			if vt.is_open():
				break
			await _frames(1)
		if not vt.is_open():
			await LJ.press(self, v, &"interact")
			await _frames(10)
		if vt.is_open():
			met["caller"] = true
			await _talk("whoever waits: %s" % waits.get("who", ""), 4)
	ValleyLawLife.pass_minutes(v, maxi(60, int((16.0 - v.atmosphere_rig.get_hour()) * 60.0)))
	v.world.teleport_player(v.player_actor, TownDuty._spot(v, {"at": ["well", "stand", 0]}) + Vector3(0.0, 0.05, 0.0))      # STAGED: out of his house
	await create_timer(3.0).timeout
	for _round in 40:
		for a: ValleyResidents.Agent in v.ai_director.residents.agents:
			if met.size() > talks or met.has(a.key) or (a.phase != ValleyResidents.PH_AT and a.phase != ValleyResidents.PH_WALK) or a.activity == "stall_front":
				continue
			await LJ.walk_to(self, v, a.pos + Vector3(sin(a.yaw), 0.0, cos(a.yaw)) * 1.1, 0.0)
			LJ.face(v, a.pos)
			await LJ.press(self, v, &"interact")
			await _frames(3)
			if v.hud_orchestrator.is_interaction_card_open():
				v.hud_orchestrator.interaction_card.close()
				await _frames(2)
			if vt.is_open() and not met.has(vt.talking_key):
				met[vt.talking_key] = true
				await _talk("%s (%s)" % [HomeCast.holder(vt.talking_key).get("name", "no post: " + String(vt.talking_key)), vt.talking_key], 2)
			elif vt.is_open():
				vt.close()
			await _frames(2)
		if met.size() > talks:
			break
		await _frames(30)
	var heard := PackedStringArray()
	for l: Node in root.find_children("*", "Label3D", true, false):
		if (l as Label3D).is_visible_in_tree() and (l as Label3D).text.length() > 12:
			heard.append((l as Label3D).text)
	print("IN THE STREET ", heard)
	print("test_talks_as_another: %d talks, %d failed" % [met.size(), fails])
	v = null
	quit(fails)

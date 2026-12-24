extends SceneTree
## QA row 14 on `cloud-t-one`: the camp of the second setting as a free player, by the T lane's own keyboard hands
## (themes/tests/camp_drive.gd: InputEventKey only). Not its test: he follows the goal line and whatever E offers, takes the
## other ends than the test takes, talks to everybody he can reach, sleeps, does three days, walks out in eight directions to
## see where the world ends, and Continues from the title. Copy into a tree that has camp_drive.gd to run it.
##   way=<days>  days=3 seed=9 dump=<path>
const Drive := preload("res://themes/tests/camp_drive.gd")
var d: Drive
var days := 3
var out_path := ""
var seed_t := "9"
var done_works := {}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func clock() -> String:
	var m: int = ValleyOrientation.visible_minute(d.v)
	return "%02d:%02d" % [posmod(m, 1440) / 60, posmod(m, 60)]


func say(s: String) -> void:
	print("[c] %s (%d,%d) %s" % [clock() if d.v != null else "title", roundi(d.at().x) if d.v != null else 0, roundi(d.at().z) if d.v != null else 0, s])


func card_words() -> String:
	var out: Array = []
	if d.card() == null:
		return ""
	for n: Node in d.card().find_children("*", "", true, false):
		if n is CanvasItem and (n as CanvasItem).is_visible_in_tree():
			if n is Label:
				out.append(n.atr((n as Label).text))
			elif n is RichTextLabel:
				out.append((n as RichTextLabel).get_parsed_text())
			elif n is Button:
				out.append("[%s%s]" % [n.atr((n as Button).text), " (shut)" if (n as Button).disabled else ""])
	return " / ".join(out).replace("\n", " ").left(900)


func pack() -> String:
	return str(ThemeSitesLedger.of(d.v.session).carried_list(0)).left(400)


func sites() -> Array:
	var ts := d.v.get_node_or_null(ThemeSites.NODE_NAME) as ThemeSites
	var out: Array = []
	for s: Variant in ts.get(&"sites") if ts.get(&"sites") is Array else (ts.get(&"sites") as Dictionary).values():
		out.append(s)
	return out


## At a site: reads the card, then presses everything on it that is open, once each (never the same id twice there).
func use(id: String, max_n := 4) -> void:
	if not await d.go_to(id):
		say("NOT REACHED %s; HUD '%s'" % [id, d.prompt()])
		return
	say("at %s, HUD '%s'" % [id, d.prompt()])
	if not await d.open_here():
		say("E opened nothing at %s" % id)
		return
	say("card: %s" % card_words())
	var n := 0
	while n < max_n and d.card() != null:
		var pick := ""
		for c: String in d.choice_ids():
			if c.ends_with("(shut)") or c == "end:hang" or c in ["close", "leave", ""] or (done_works.has(id + c) and c != "gather") or c.begins_with("sleep") or c.begins_with("dusk"):
				continue
			pick = c
			break
		if pick == "":
			break
		done_works[id + pick] = true
		n += 1
		if pick == "gather" and n > 3:
			break
		var ok := await d.pick(pick)
		await d.frames(20)
		say("   chose %s ok=%s -> %s | pack %s | goal '%s'" % [pick, str(ok), card_words().left(500), pack(), d.v.hud.goal_text()])
		if d.card() == null and n < max_n:
			await d.open_here()
	await d.shut()


func folk(n: int) -> void:
	var met := 0
	for ag: ValleyResidents.Agent in d.v.ai_director.residents.agents:
		if met >= n:
			break
		if ag.phase != ValleyResidents.PH_AT or done_works.has("talk" + ag.key + clock().left(1)):
			continue
		done_works["talk" + ag.key + clock().left(1)] = true
		var opened := false
		for _t in 2:
			await d.walk(ag.pos, 1.7, 30.0)
			await d.turn_to(ag.pos)
			await d.tap(KEY_W, 2)
			if String(d.v.interact_target().get("key", "")) == ag.key:
				await d.tap(KEY_E)
				opened = await d.until(func() -> bool: return ValleyTalk.of(d.v).is_open(), 5.0)
				break
		if not opened:
			say("%s could not be talked to: HUD '%s'" % [ag.speaker, d.prompt()])
			continue
		met += 1
		var r: Dictionary = ValleyTalk.of(d.v).last_response
		say("%s: %s MENU %s" % [ag.speaker, str((r.get("lines", []) as Array).map(func(l: Dictionary) -> String: return String(l.text))), str((r.get("menu", []) as Array).map(func(m: Dictionary) -> String: return String(m.label)))])
		for k: Key in [KEY_1, KEY_2, KEY_3]:
			await d.tap(k)
			await d.frames(8)
			if not ValleyTalk.of(d.v).is_open():
				break
			var r2: Dictionary = ValleyTalk.of(d.v).last_response
			say("    -> %s" % str((r2.get("lines", []) as Array).map(func(l: Dictionary) -> String: return String(l.text))))
		for _i in 4:
			if ValleyTalk.of(d.v).is_open():
				await d.tap(KEY_ESCAPE)


func _go() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("days="):
			days = int(s.trim_prefix("days="))
		if s.begins_with("dump="):
			out_path = s.trim_prefix("dump=")
		if s.begins_with("seed="):
			seed_t = s.trim_prefix("seed=")
	d = Drive.new(self)
	var r := await d.new_journey("prehistoric", "qacamp", seed_t)
	print("[c] begun by keys: %s" % str(r))
	if not bool(r.ok):
		quit(1)
		return
	await d.frames(200)
	var hud: Array = []
	for t: String in d.seen:
		hud.append(t)
	say("everything read so far: %s" % " | ".join(hud).replace("\n", " ").left(3500))
	var all: Array = sites().map(func(s: Dictionary) -> String: return "%s on=%s '%s'" % [String(s.get("id", s.get("ref", "?"))), str(s.get("on")), String(s.get("prompt", ""))])
	say("places of the camp: %s" % str(all))
	for day in days:
		say("=== day %d, goal '%s', pack %s, people about %d" % [day + 1, d.v.hud.goal_text(), pack(), d.v.ai_director.residents.agents.filter(func(ag: ValleyResidents.Agent) -> bool: return ag.phase == ValleyResidents.PH_AT).size()])
		for s: Dictionary in sites():
			if bool(s.get("on", false)) and not (day > 0 and String(s["id"]) in ["totem_ring", "barter_ring"] and day != 2):
				await use(String(s.get("id", s.get("ref", ""))))
		await folk(6 if day == 0 else 4)
		if day == 0 and OS.get_cmdline_user_args().has("edges=1"):
			await edges()
		if not ValleyOrientation.may_sleep(d.v):
			await d.at_site("long_hearth", ["dusk"])
			say("dusk by the fire")
			await folk(3)
		var sl := await d.at_site("long_hearth", ["sleep"])
		say("slept: %s" % str(sl))
		await d.frames(120)
	for s2: Dictionary in sites():
		if bool(s2.get("on", false)):
			await use(String(s2.get("id", s2.get("ref", ""))))
	say("after %d nights: goal '%s'; done %s; active %s" % [days, d.v.hud.goal_text(), str(d.v.session.quest_log.get_entries(0, "completed").map(func(e: Dictionary) -> String: return String(e.get("title", "")))), str(d.v.session.quest_log.get_entries(0, "active").map(func(e: Dictionary) -> String: return String(e.get("title", ""))))])
	var keep := pack()
	await d.tap(KEY_F5)
	await d.frames(40)
	await d.tap(KEY_ESCAPE)
	await d.until(func() -> bool: return d.v.pause_menu.visible, 5.0)
	var out := await d.press_named(d.v.pause_menu, "MainMenuButton")
	await d.until(func() -> bool: return d.launcher.active_world == null or not (d.launcher.active_world is LivingValley), 60.0)
	var back := out and await d.continue_journey()
	say("out to the title and Continue: %s; same pack %s; goal '%s'" % [str(back), str(pack() == keep), d.v.hud.goal_text()])
	if out_path != "":
		FileAccess.open(out_path, FileAccess.WRITE).store_string(JSON.stringify(d.seen, " "))
	print("[c] %d keys, %d texts" % [d.keys, d.seen.size()])
	quit(0)


## Walks out from the camp's middle in eight directions for a minute each: how far does the ground go, what is met?
func edges() -> void:
	var c := d.at()
	for k in 8:
		var to := c + Vector3(sin(k * TAU / 8.0), 0, cos(k * TAU / 8.0)) * 260.0
		var seen0 := d.seen.size()
		var left := await d.walk(to, 3.0, 45.0)
		say("out toward %s: got %.0f m from the camp, %.0f short; HUD '%s'; fresh words %s" % [["south", "southeast", "east", "northeast", "north", "northwest", "west", "southwest"][k], Vector2(d.at().x - c.x, d.at().z - c.z).length(), left, d.prompt(), str(d.seen.keys().slice(seen0)).left(500)])
		await d.shut()
		await d.walk(c, 6.0, 60.0)

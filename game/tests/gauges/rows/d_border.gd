extends SceneTree
## SP, the whole measure, rows D: does a player notice that he has walked into another kingdom (G070, G071, G073)? New Journey; from the
## town along the road to the border post nearest home and on into the first village behind it, by keys; every line the screen shows on the
## way is written down (the notice, the place's name, the prompt); the post's card is read; two of that village are asked who rules them.
##   BD1  a border post stands on a road, its card names both realms
##   BD2  between fifty metres before the post and the village something the screen says by itself names the other realm
##   BD3  somebody of the village names the ruler the Chronicle gives their realm
##   BD4  no script error
##   godot --headless --path game --script res://tests/gauges/rows/d_border.gd -- seed=1 preset=free_cities [plant=herald]
## plant=herald   the harness shows such a line behind the post: BD2 must turn green, so the ear works
## What the harness does that a player cannot: the seed is typed, he knows where the post stands and follows the roads without a map.

const HL := preload("res://tests/hamlets/hamlet_play_lib.gd")
const AP := preload("res://tests/gauges/as_player.gd")
const CARD := preload("res://ui/kit/modal_card.gd")

var p: HL
var opt := {"seed": "1", "preset": "free_cities", "plant": ""}
var seen: Array = []             # [where, text]
var last := {}
var listening := false
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	for a: String in OS.get_cmdline_user_args():
		if a.contains("="):
			opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	process_frame.connect(_listen)
	_run.call_deferred()


func _ok(id: String, cond: bool, what: String, more: Variant = "") -> void:
	fails += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(more).left(1800)])


func _listen() -> void:
	if not listening or p == null or not is_instance_valid(p.v) or p.v.hud == null:
		return
	var h: Object = p.v.hud
	var now := {"toast": String(h.get(&"_status_toast_lbl").text) if h.get(&"_status_toast_panel") != null and h.get(&"_status_toast_panel").visible else "",
		"place": (String(h.get(&"_location_title_lbl").text) + " / " + String(h.get(&"_location_sub_lbl").text)) if h.call(&"is_location_banner_visible") else "",
		"goal": p.goal(), "prompt": p.prompt()}
	for k: String in now:
		if now[k] != "" and now[k] != last.get(k, ""):
			seen.append([k, now[k]])
			print("SEEN %s (%d,%d) %s: %s" % [p.clock_str(), roundi(p.pos().x), roundi(p.pos().z), k, now[k]])
		last[k] = now[k]


## A build with a window asks this by itself (ValleyArrival), headless it does not: "I know these roads", by its number key.
func own_way() -> String:
	ValleyOrientation.of(p.v).ask_road_choice()
	await p.frames(20)
	if not ValleyOrientation.is_asking(p.v):
		return "not asked"
	var words: String = p.screen_words(ValleyOrientation.of(p.v)._choice)
	for _i in 20:
		await p.idle(0.6)
		if not ValleyOrientation.is_asking(p.v):
			break
		await p.key(KEY_2)
	await p.frames(20)
	return "%s => still asking %s, step '%s', goal '%s'" % [words, ValleyOrientation.is_asking(p.v), ValleyOrientation.of(p.v).current_step_id(), p.goal()]


func _run() -> void:
	p = HL.new(self, "dborder%s%s" % [opt.seed, opt.preset])
	AP.before()
	CARD.force = true
	var up: bool = await p.boot(int(opt.seed), "", KEY_2, true, String(opt.preset))
	AP.after()
	if not up or AP.wrong(p.v) != "":
		_ok("BD0", false, "New Journey, a player's own", AP.wrong(p.v) if up else "")
		quit(1)
		return
	print("ROAD %s" % await own_way())
	await p.close_all()
	var pl := ValleyLife.of(p.v).provider("places") as ValleyPlaces
	pl.ensure_plan(p.v)
	var realms := {}
	for r: Dictionary in p.v.session.chronicle.call(&"get_realms"):
		realms[int(r["id"])] = r
	var owner := {}
	for s: Dictionary in p.v.session.chronicle.call(&"get_settlements"):
		owner[int(s["id"])] = int(s.get("owner", s.get("realm", 0)))
	for rec: Dictionary in p.recs():
		print("PLACE %s at %s, owner %s" % [rec["name"], str((rec["pos"] as Vector2).round()), String((realms.get(int(owner.get(String(rec["id"]).trim_prefix("s").get_slice(":", 0).to_int(), 0)), {}) as Dictionary).get("name", "?"))])
	await pages(realms)
	var posts: Array = pl.plan_list.filter(func(r: Dictionary) -> bool: return String(r.get("poi", "")) == "border_post")
	posts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["pos"] as Vector3).length() < (b["pos"] as Vector3).length())
	print("POSTS %s" % str(posts.map(func(r: Dictionary) -> String: return "%s %s %s" % [r["id"], str((r["pos"] as Vector3).round()), r["site"]["story"]])))
	if posts.is_empty():
		_ok("BD1", false, "a border post stands on a road", "none in this country")
		await p.finish()
		quit(1)
		return
	var post: Dictionary = posts[0]
	var at: Vector3 = post["pos"]
	var a := int(post["site"]["realm"])
	var b := int(post["site"]["other"])
	await p.to_daytime(7.0, 14.0)
	listening = true
	var left: float = await p.travel(at, 50.0, 500.0)
	print("BEFORE THE POST, %.0f m left" % left)
	seen.clear()
	await p.travel(at, 2.5, 90.0)
	p.look_at(at)
	await p.frames(30)
	await p.key(KEY_E)
	await p.frames(15)
	var words := str(p.card_spec())
	if "ask" in p.card_enabled():                  # "Ask whose land this is"
		await p.press_card("ask")
		await p.frames(12)
		words += " || " + str(p.card_spec())
	print("CARD %s" % words.left(3500))
	_ok("BD1", words.contains(String(realms[a]["name"])) and words.contains(String(realms[b]["name"])), "the post's card names both realms", "%s; %s | %s" % [realms[a]["name"], realms[b]["name"], words.left(500)])
	await p.close_all()
	# the village behind it: the one of the post's two towns that is not of his own realm, else the farther
	var near: Array = p.recs().duplicate()
	near.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return Vector2(at.x, at.z).distance_to(x["pos"]) < Vector2(at.x, at.z).distance_to(y["pos"]))
	var far: Dictionary = near[1] if near.size() > 1 else {}      # he came through the nearest; the next one lies behind the post
	print("BEHIND THE POST: %s; he came by %s" % [far.get("name", "nothing"), near[0]["name"]])
	if far.is_empty():
		_ok("BD2", false, "a village behind the post")
	else:
		if opt.plant == "herald":
			await p.walk_keys(at + (Vector3(far["pos"].x, 0, far["pos"].y) - at).normalized() * 40.0, 2.0, 15.0)
			p.v.hud.show_toast("You are in the land of %s and %s now." % [realms[a]["name"], realms[b]["name"]], 4.0)
			await p.idle(1.0)
		await p.travel(Vector3(far["pos"].x, 0, far["pos"].y), 14.0, 420.0)
		await p.idle(4.0)
		var told: Array = seen.filter(func(s: Array) -> bool: return s[0] != "prompt" and (String(s[1]).contains(String(realms[a]["name"]).get_slice(" of ", 1)) or String(s[1]).contains(String(realms[b]["name"]).get_slice(" of ", 1))))
		_ok("BD2", not told.is_empty(), "the screen says of itself whose land this is", "%s | all it said: %s" % [told, seen])
		listening = false
		await ask(far, realms, [a, b])
	_ok("BD4", p.trap.count == 0, "no script error", p.trap.lines)
	print("D BORDER seed %s %s: %d failed, %d m walked" % [opt.seed, opt.preset, fails, roundi(p.walked_m)])
	await p.finish()
	quit(fails)


## O, the council page, each of its four tabs by the tab key: what a player can read there of the realms (G072, G076).
func pages(realms: Dictionary) -> void:
	await p.key(KEY_O)
	await p.frames(30)
	var host: Object = p.v.hud_orchestrator.get(&"screens") if p.v.hud_orchestrator.get(&"screens") != null else p.v.hud_orchestrator
	var text := ""
	for sc: Node in root.find_children("*", "BankingCouncilScreen", true, false):
		if sc is CanvasItem and (sc as CanvasItem).is_visible_in_tree():
			for t: StringName in [&"overview", &"council", &"succession"]:
				sc.call(&"select_tab", t)
				await p.frames(10)
				var bits: Array = []
				_all(sc, bits)
				print("PAGE council/%s: %s" % [t, " | ".join(PackedStringArray(bits))])
				text += " ".join(PackedStringArray(bits))
	for id: int in realms:
		print("  REALM %d %s: leader '%s' %s; on the page: realm %s, leader %s" % [id, realms[id]["name"], realms[id].get("leader_name", "?"), str(realms[id]).left(500), text.contains(String(realms[id]["name"])), text.contains(String(realms[id].get("leader_name", "?")))])
	print("  (host %s)" % host)
	await p.close_all()


func _all(n: Node, out: Array) -> void:
	if n is CanvasItem and not (n as CanvasItem).visible:
		return
	if n is RichTextLabel:
		out.append((n as RichTextLabel).get_parsed_text().replace("\n", " "))
	elif (n is Label or n is Button) and String(n.get(&"text")).strip_edges() != "":
		out.append(String(n.get(&"text")).replace("\n", " "))
	for c: Node in n.get_children():
		_all(c, out)


func ask(rec: Dictionary, realms: Dictionary, two: Array) -> void:
	var said: Array = []
	var met := 0
	for _i in 8:
		var some: Array = SettlementTalk.crowd_of(p.v).drawn_agents().filter(func(x: SettlementCrowd.Agent) -> bool: return String(x.town.rec["id"]) == String(rec["id"]) and x.age != "child" and x.phase == SettlementCrowd.PH_AT)
		some.sort_custom(func(x: SettlementCrowd.Agent, y: SettlementCrowd.Agent) -> bool: return x.pos.distance_to(p.pos()) < y.pos.distance_to(p.pos()))
		if some.is_empty():
			await p.wait_for(["wait_hour"])
			continue
		if not await p.talk_with(some[mini(_i, some.size() - 1)].key, 4):
			continue
		met += 1
		var rows: Dictionary = p.rows()
		print("MENU %s" % str(rows.keys()))
		said.append(str(SettlementTalk.of(p.v).last_response.get("lines", [])))
		for id: String in rows:
			if id in ["topic:ruler", "topic:rumours", "topic:town", "topic:self", "topic:place", "topic:news"]:
				var s: String = await p.say(id)
				print("SAYS %s: %s" % [id, s])
				said.append(s)
		SettlementTalk.of(p.v).close()
		await p.frames(10)
		if met >= 3:
			break
	var all := " ".join(PackedStringArray(said))
	var who: Array = two.map(func(r: int) -> String: return String(realms[r].get("leader_name", "?")))
	_ok("BD3", who.any(func(n: String) -> bool: return n.length() > 2 and all.contains(n.get_slice(" ", 0))), "one of %d asked names the ruler of the realm" % met, "rulers %s | %s" % [who, all.left(1200)])

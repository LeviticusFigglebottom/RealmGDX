extends "res://tests/qa/pt6/pq_folk.gd"
## QA AUDIT_6, the lead's point 4: does a player find the war, a siege, a bond, a house, a quarrel in town, without being told
## where? He knows nothing and opens no page of the menus. Two days in "The Open World" (way=...): he goes about the town, tries
## whatever words the HUD shows him (E, the card read, nothing dangerous pressed), asks everybody what one asks (rumours, how
## things are, whether anyone needs a hand), and reads the board. Every sentence is kept with speaker, place and hour, and then
## laid under the five questions. seed=N days=N
const TOPICS := {
	"war": ["\\bwar\\b", "serjeant", "sergeant.*(sign|enlist)", "enlist", "\\bhost\\b", "banner", "muster", "march", "soldier", "levy", "battle"],
	"siege": ["siege", "besieg", "walls of", "ladders", "\\bram\\b"],
	"bond": ["court ", "wed", "marr", "ride with you", "companion", "sellsword", "friend of", "sworn"],
	"house": ["house (for|to)", "for sale", "deed to", "to let", "\\bbuy the\\b", "a plot", "of your own", "your own roof", "\\bland\\b", "cottage"],
	"quarrel": ["quarrel", "not speaking", "council", "the watch's pay", "has the right of it", "vote", "holds with", "petition", "hearing", "dispute"],
}
const ASK := ["rumours", "how are things", "anyone need", "what's this about", "quarrel", "what does", "who decides", "tell me more", "how does the war", "where", "what do they", "council", "war", "house", "pay"]
const NOT := ["farewell", "leave", "threat", "attack", "steal", "bribe", "charm", "court", "burn", "rob", "wreath", "honey", "walk out", "i'll take it on"]
var heard := {}          # sentence -> [clock, place, who]
var way := "sandbox"
var tried := {}


func keep(who: String) -> int:
	var n := 0
	for t: String in on_screen() + p.toasts.map(func(x: Dictionary) -> String: return String(x.text)):
		if t.length() > 14 and t.contains(" ") and not heard.has(t):
			heard[t] = [p.clock_str(), p.place(), who]
			n += 1
	return n


func talk_to(o: Dictionary) -> void:
	var id := str(o.id)
	for _t in 3:
		var at := where_now(id)
		if at == Vector3.INF:
			return
		await p.go(at, 1.5, true)
		at = where_now(id)
		if at == Vector3.INF or p.v.player_actor.global_position.distance_to(at) < 2.4:
			break
	var at2 := where_now(id)
	if at2 == Vector3.INF:
		return
	p.look_at(at2)
	await p.idle(0.8)
	var pr := p.hud_prompt()
	if pr == "" or pr.containsn("enter "):
		return
	await p.key("E")
	await p.idle(1.0)
	if await come_out(pr):
		return
	keep(pr)
	if not pr.containsn("talk"):
		await p.close_all()
		return
	var pressed := {}
	for _k in 7:
		var pick: Button = null
		for b: Button in root.find_children("*", "Button", true, false):
			var low := b.text.to_lower()
			if b.is_visible_in_tree() and not b.disabled and not pressed.has(b.text) and ASK.any(func(w: String) -> bool: return low.contains(w)) and not NOT.any(func(w: String) -> bool: return low.contains(w)):
				pick = b
				break
		if pick == null:
			break
		pressed[pick.text] = true
		var q := pick.text
		pick.pressed.emit()
		await p.idle(0.7)
		keep("%s, asked '%s'" % [pr.replace("[@interact] ", ""), q.left(50)])
	await p.close_all()


## A key took him through a door: what is said to him in there is heard, and he comes out again.
func come_out(pr: String) -> bool:
	var la: RealmLauncher = p.j.launcher
	var tv := Time.get_ticks_msec()
	while la.is_veiled() and Time.get_ticks_msec() - tv < 60000:      # the curtain falls first, the scene changes behind it
		await process_frame
	if la.active_scene_id == "valley":
		return false
	print("[eve] %s: the words were '%s' and the key took him INTO '%s'; he comes out again" % [p.clock_str(), pr, la.active_scene_id])
	await p.idle(5.0)
	keep("indoors")
	la.leave_interior_veiled({})                        # HARNESS: out at the door
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 120000 and not (la.active_world is LivingValley and (la.active_world as LivingValley)._ready_done):
		await process_frame
	p.v = la.active_world as LivingValley
	await p.idle(3.0)
	return true


## Whatever words the HUD shows him on the way: tried once.
func try_prompt() -> void:
	var pr := p.hud_prompt()
	if pr == "" or tried.has(pr) or pr.containsn("talk to") or pr.containsn("enter ") or pr.containsn("climb") or pr.containsn("spar"):
		return
	tried[pr] = p.clock_str()
	await p.key("E")
	await p.idle(0.9)
	if await come_out(pr):
		return
	var n := keep(pr.replace("[@interact] ", ""))
	print("[eve] %s %s: '%s' -> %d new sentences: %s" % [p.clock_str(), p.place(), pr, n, p.card_text().left(260)])
	await p.close_all()


func round_of_town() -> void:
	var c := ValleyDeeds.NOTICE_BOARD_POS
	for r: float in [12.0, 26.0, 40.0]:
		for k in 8:
			var a := TAU * k / 8.0
			await p.walk_keys(Vector3(c.x + sin(a) * r, 0, c.z + 12.0 + cos(a) * r), 2.0, 9.0, true)
			for q in 4:
				p.look_at(p.v.player_actor.global_position + Vector3(sin(q * TAU / 4.0), 0, cos(q * TAU / 4.0)) * 3.0)
				await p.idle(0.25)
				await try_prompt()


func _run() -> void:
	var seed_v := 1
	var days := 2
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("way="):
			way = s.trim_prefix("way=")
		if s.begins_with("days="):
			days = int(s.trim_prefix("days="))
	p = PT.new(self, "evening_" + way)
	if not await p.boot_clicks(way, seed_v):
		quit(1)
		return
	await p.idle(3.0)
	await p.key("ENTER")
	await p.idle(1.0)
	keep("on arrival")
	await p.close_all()
	print("[eve] on arrival, goal '%s': %s" % [p.goal(), " | ".join(on_screen()).left(500)])
	for d in days:
		print("[eve] ===== day %d %s" % [d + 1, p.clock_str()])
		await round_of_town()
		var met := {}
		while float(p.v.atmosphere_rig.get_hour()) < 21.0 and float(p.v.atmosphere_rig.get_hour()) > 5.0 and met.size() < 14:
			var best := {}
			var bd := 140.0
			for o: Dictionary in p.v._deeds_presenter().observers():
				var dd := p.v.player_actor.global_position.distance_to(o.pos)
				if not met.has(str(o.id)) and dd < bd:
					bd = dd
					best = o
			if best.is_empty():
				break
			met[str(best.id)] = true
			await talk_to(best)
			await try_prompt()
		print("[eve] %s: spoke with %d" % [p.clock_str(), met.size()])
		topics(d + 1)
		if d < days - 1:
			await come_out("(before the night)")
			for _k in 3:
				ValleyOrientation.sleep_until_morning(p.v)          # HARNESS: the bed, eight hours each time
				await p.idle(4.0)
				if p.v.atmosphere_rig.get_hour() > 5.5 and p.v.atmosphere_rig.get_hour() < 12.0:
					break
			keep("on waking")
			await p.close_all()
			var tw := Time.get_ticks_msec()
			while float(p.v.atmosphere_rig.get_hour()) < 8.2:
				await p.idle(1.0)
				if Time.get_ticks_msec() - tw > 180000:           # seven to eight takes 75 s: the clock stands
					print("[eve] THE CLOCK STANDS at %s: panel '%s' modal %s paused %s, veiled %s, asleep %s, on the screen: %s" % [p.clock_str(), p.panel(), str(p.v._is_any_modal_open()), str(paused), str((p.j.launcher as RealmLauncher).is_veiled()), str(p.v.get(&"_sleeping")), " | ".join(on_screen()).left(700)])
					await p.close_all()
					break
	for t: String in heard:
		print("[said] %s | %s | %s" % [heard[t][0], heard[t][2], t])
	print("[eve] prompts met: %s" % str(p.prompts_seen.keys()))
	print("[eve] goals %s" % JSON.stringify(p.goal_log).left(1500))
	print("[eve] stuck %d, errors %d %s" % [p.stuck_spots.size(), p.trap.count, str(p.trap.lines).left(900)])
	quit(0)


var shown := {}


func topics(day: int) -> void:
	for tp: String in TOPICS:
		var hits: Array = []
		for t: String in heard:
			if shown.has(tp + t):
				continue
			for rx: String in TOPICS[tp]:
				if RegEx.create_from_string("(?i)" + rx).search(t) != null:
					hits.append("%s | %s | %s" % [heard[t][0], heard[t][2], t.left(330)])
					shown[tp + t] = true
					break
		print("[eve] DAY %d, %s: %d sentences\n      %s" % [day, tp.to_upper(), hits.size(), "\n      ".join(hits.slice(0, 14))])

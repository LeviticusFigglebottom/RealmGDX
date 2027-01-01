extends "res://tests/qa/pt12/px_newcomer.gd"
## QA AUDIT_14, the lead's order of 31 December: the first two hours of a newcomer, and every place where he had to KNOW something nobody had
## told him. As px_newcomer (guided by goal and compass, then on by himself), but his evening is in the town's own hall, and beside it:
##   [untold]    he presses a key that no text on the screen has named so far (E, I, J, M, N, Q ... ; the driver needed it, the game never said it)
##   [stranger]  a row of a talk names somebody of the place whose name he has neither read nor heard
##   [rows]      how many rows each talk offers, and which are bare one-word deeds (charm, bribe, threaten)
##   [why]       at each new step: the goal's words and the card, and the texts of the last minute, to read whether one leads to the next
## seed=N talks=0 minutes=120 (of play, by the wall of the player)
const STEP := 0.15
var minutes := 120
var told_text := ""                # everything he has been shown, in lower case, in order
var keys_before := {}
var untold: Array = []
var strangers: Array = []
var row_counts: Array = []
var names_: Dictionary = {}        # full name -> first name, of everybody of the place
var menus_seen := {}
const SPOKEN := {"E": ["[e]", "(e)", "press e", " e to ", "e:"], "ESC": ["esc"], "ENTER": ["enter"], "LMB": ["left button", "left mouse", "left click", "lmb", "click"]}


func hears(x: String) -> void:
	told_text += " \n " + x.to_lower()


func names_key(k: String) -> bool:
	if k in ["click", "W"]:
		return true
	var ways: Array = SPOKEN.get(k, [])
	for w: String in ways:
		if told_text.contains(w):
			return true
	var lo := k.to_lower()
	for f: String in ["[%s]", "(%s)", "press %s", " %s: ", "%s opens", "key %s", "hold %s", "with %s", " %s ", "%s to "]:
		if told_text.contains(f % lo):
			return true
	return false


func keep(how: String) -> int:
	for k: String in p.keys_used:
		if not keys_before.has(k):
			keys_before[k] = true
			if not names_key(k):
				untold.append([p.clock_str(), k, how])
				print("[untold] %s | key %s pressed, and no text so far has named it | %s | goal '%s' | prompt '%s'" % [p.clock_str(), k, how, p.goal(), p.hud_prompt()])
	menu_()
	for x: String in on_screen() + p.toasts.map(func(z: Dictionary) -> String: return String(z.text)):
		if not heard.has(x):
			hears(x)
	hears(p.hud_prompt())
	return super.keep(how)


## The rows of the talk that is open.
func menu_() -> void:
	if p.panel() == "" or p.v == null:
		return
	if names_.is_empty():
		for g: ValleyResidents.Agent in p.v.ai_director.residents.agents:
			var nm := String(g.speaker)
			if nm.length() > 2:
				names_[nm] = nm.get_slice(" ", 0)
	var rows: Array = []
	for b: Button in root.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and b.text.strip_edges().length() > 2:
			rows.append(b.text.strip_edges().replace("\n", " "))
	if rows.is_empty():
		return
	var key := "|".join(PackedStringArray(rows))
	if menus_seen.has(key):
		return
	menus_seen[key] = true
	var bare := rows.filter(func(r: String) -> bool: return ["charm", "bribe", "threat", "intimidate"].any(func(w: String) -> bool: return r.to_lower().contains(w)))
	row_counts.append(rows.size())
	print("[rows] %s | %s | %d rows, bare %s: %s" % [p.clock_str(), p.panel(), rows.size(), str(bare), " / ".join(PackedStringArray(rows)).left(1100)])
	var text_of_page := " ".join(PackedStringArray(on_screen().filter(func(x: String) -> bool: return not rows.has(x)))).to_lower()
	for r: String in rows:
		for nm: String in names_:
			var first := String(names_[nm])
			if first.length() > 2 and r.contains(first) and not told_text.contains(first.to_lower()) and not text_of_page.contains(first.to_lower()):
				strangers.append([p.clock_str(), nm, r])
				print("[stranger] %s | %s is named in a row, he has never read the name: '%s'" % [p.clock_str(), nm, r])


func say(t: String) -> void:
	super.say(t)
	if t.begins_with("=== NEW STEP") or t.begins_with("GOAL "):
		print("[why] %s | told before it: %s" % [p.clock_str(), told_text.right(700).replace("\n", "/")])
	if wall() > minutes * 60.0:
		the_end()


func the_end() -> void:
	print("[end] %d min of play. untold keys %s" % [int(wall() / 60.0), JSON.stringify(untold)])
	print("[end] strangers in rows %d: %s" % [strangers.size(), JSON.stringify(strangers).left(4000)])
	row_counts.sort()
	print("[end] rows of a page: n %d, middle %s, most %s" % [row_counts.size(), str(row_counts[row_counts.size() / 2]) if not row_counts.is_empty() else "-", str(row_counts.back()) if not row_counts.is_empty() else "-"])
	print("[end] quiet %s" % JSON.stringify(quiet))
	print("[end] goals %s" % JSON.stringify(p.goal_log).left(6000))
	print("[end] stuck %s" % JSON.stringify(p.stuck_spots).left(3000))
	for x: String in heard:
		print("[said] %s | %s | %s" % [heard[x][0], heard[x][1], x.left(500)])
	print("[end] sentences %d, errors %d %s" % [heard.size(), p.trap.count, str(p.trap.lines).left(2000)])
	quit(0)


func _run() -> void:
	(load("res://ui/kit/modal_card.gd") as GDScript).set(&"force", true)          # HARNESS: the card a player with a window sees
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("minutes="):
			minutes = int(s.trim_prefix("minutes="))
	# Without a window the yard shows the resident Aldric beside the Aldric of the bout (set_duelist_present gives `want and visuals_built`), and the
	# pupil's blows meet him: "assault". That is no player's: HARNESS sets it as a window has it.
	process_frame.connect(func() -> void:
		if p != null and p.v != null and is_instance_valid(p.v) and p.v.combat_encounters != null and not bool(p.v.combat_encounters.visuals_built):
			p.v.combat_encounters.visuals_built = true)
	for s2: String in OS.get_cmdline_user_args():
		if s2 == "talks=0":
			talks = false
		elif s2.begins_with("days="):
			days = int(s2.trim_prefix("days="))
		elif s2.begins_with("way="):
			way = s2.trim_prefix("way=")
	p = Walker.new(self, "newcomer")
	(p as Walker).m = self
	if not await p.boot_clicks(way, 1):
		quit(1)
		return
	var hub := String((p.v.session.valley_map.hamlets[0] as Dictionary).get("name", ""))
	for h: Dictionary in p.v.session.valley_map.hamlets:
		if String(h.get("name", "")) != hub:
			places.append(String(h.get("name", "")))
	print("[free] home %s; the country's places: %s" % [hub, str(places)])
	var ta := Time.get_ticks_msec()
	while way == "" and not ValleyOrientation.is_asking(p.v) and Time.get_ticks_msec() - ta < 12000:
		await p.idle(0.2)
	if way == "":
		say("the question after %d ms: %s" % [Time.get_ticks_msec() - ta, fire()])
		await p.key("ENTER")
	await p.idle(1.5)
	say("after Enter: %s" % fire())
	await guided()
	say("THE GUIDED ROAD IS OVER; goal '%s', compass %s" % [p.goal(), str(goal_at())])
	await free_days()
	the_end()


## The same hands, but a way of more than 60 m goes by the roads, as anybody walks it.
class Walker extends PT:
	var m: Object
	var by_road := false

	func go(to: Vector3, stop := 1.5, sprint := true) -> String:
		var h := v.player_actor.global_position
		if not by_road and not v._in_dungeon and v.world.region != null and Vector2(to.x - h.x, to.z - h.z).length() > 60.0:
			by_road = true
			var left: float = await m.travel(to, stop, 600.0)
			by_road = false
			return "keys, by the road, %.0f m left" % left
		return await super.go(to, stop, sprint)


const COMMON := ["heard any", "tell me about", "small talk", "weather", "how's trade", "(charm)", "(bribe)", "(threaten)", "farewell", "ask about something", "what do you make", "what has gone", "how are things", "what trade did", "room for the night", "anyone need", "a map of", "traveller's book", "so far as one may"]


## He was sent to this one: the rows that are not everybody's, one after another, until the goal line moves on. Two or three answers may be
## asked of him in a row (he takes the first).
func matter() -> void:
	var g := p.goal()
	var pressed := {}
	for _k in 8:
		if p.panel() == "":
			return
		var pick: Button = null
		for b: Button in root.find_children("*", "Button", true, false):
			var low := b.text.to_lower()
			if b.is_visible_in_tree() and not b.disabled and b.text.length() > 4 and (b.text[1] == "." or b.text[0] == "(") and not pressed.has(b.text.substr(2)) \
					and not COMMON.any(func(w: String) -> bool: return low.contains(w)):
				pick = b
				break
		if pick == null:
			return
		var t := pick.text
		pressed[t.substr(2)] = true
		pick.pressed.emit()
		await p.idle(1.2)
		say("to whom he was sent he says '%s': %s" % [t, fire()])
	if p.goal() != g:
		say("and the goal moves on: '%s'" % p.goal())


## The watch's page stands before everything till he answers it: he pays.
func law_() -> void:
	if p.card_ids().has("arrest:pay"):
		say("THE WATCH: %s" % fire())
		await p.press_card("arrest:pay")
		await p.idle(1.5)
		say("paid: %s" % fire())
		await p.close_all()


func follow(stop := 1.4) -> bool:
	await law_()
	await five()
	var there := await super.follow(stop)
	if there and step() in ["", "done"] and (p.hud_prompt().containsn("speak with") or p.hud_prompt().containsn("talk to")):
		await p.key("E")
		await p.idle(1.2)
		say("%s: %s" % [p.panel(), fire()])
		await matter()
		await p.close_all()
	return there


## The lead's five questions of 31 December, asked at every new goal: what am I doing, for whom, why, how big, by when? The answer as the screen
## gives it: the goal line, the card beside it and the journal's right-hand page. To be read by eyes, not judged here.
var asked_five := {}
func five() -> void:
	var g := p.goal()
	if g == "" or asked_five.has(g):
		return
	asked_five[g] = true
	var cd := on_screen()
	await p.key("J")
	await p.idle(1.0)
	var j := on_screen().filter(func(x: String) -> bool: return not cd.has(x) and x.length() > 12)
	print("[five] %s | GOAL '%s' | BESIDE IT %s | JOURNAL %s" % [p.clock_str(), g, " / ".join(PackedStringArray(cd.filter(func(x: String) -> bool: return x.length() > 12 and x != g))).left(500), " / ".join(PackedStringArray(j)).left(1500)])
	await p.close_all()


func page(k: String) -> void:
	await law_()
	await super.page(k)


func in_hall() -> bool:
	return bool(p.v.world.landscape.call(&"in_tavern", p.v.player_actor.global_position))


func guests() -> Array:
	return p.v.ai_director.residents.agents.filter(func(g: ValleyResidents.Agent) -> bool: return bool(p.v.world.landscape.call(&"in_tavern", g.pos)))


func who_pos(k: String) -> Vector3:
	for g: ValleyResidents.Agent in guests():
		if String(g.key).contains(k):
			return g.pos
	return Vector3.INF


## The Flagon is the town's own hall: in by the open door on his feet, up to Marta by E; `night`: the bed at the bar.
func flagon(night: bool) -> void:
	if not FlagonDoor.of(p.v).own_hall():
		await super.flagon(night)
		return
	var e := FlagonDoor.of(p.v).entry()
	var door: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	if not in_hall():
		await p.walk_keys(door + od * 2.0, 0.5, 20.0)
		p.look_at(door)
		await p.idle(0.6)
		say("before the open door: '%s'" % p.hud_prompt())
		await p.walk_keys(door - od * 1.6, 0.4, 8.0)
		await p.idle(1.0)
	say("in the hall %s; %d people; on the screen: %s" % [in_hall(), guests().size(), fire()])
	var mp := who_pos("marta")
	if not night or step() == "welcome":
		if mp == Vector3.INF:
			say("MARTA IS NOT IN HER HALL")
		else:
			await walk_in(mp, 1.6)
			p.look_at(who_pos("marta"))
			await p.idle(0.6)
			say("before Marta: '%s'" % p.hud_prompt())
			await p.key("E")
			await p.idle(1.4)
			say("Marta: page '%s': %s" % [p.panel(), fire()])
			for k: String in ["1", "2"]:
				await p.key(k)
				await p.idle(1.2)
				say("   row %s: %s" % [k, fire()])
			await p.close_all()
	if night:
		var bar := FlagonDoor.of(p.v).rest_point(Vector3.ZERO)
		for _t in 4:
			await walk_in(bar, 0.4)
			p.look_at(FlagonHall.of(p.v).at("bed"))
			await p.idle(0.6)
			var w0 := p.hud_prompt()
			await p.key("E")
			await p.idle(1.2)
			var rq := ValleyRest.of(p.v)
			if not rq.card_open():
				say("at the bar '%s' opened '%s': %s" % [w0, p.panel(), fire()])
				await p.close_all()
				continue
			var ids: PackedStringArray = rq.choice_ids()
			var want := PT.choose(ids, ["sleep", "night", "room", "wait_dusk"], [])
			say("at the bar '%s': rows %s, takes '%s': %s" % [w0, str(ids), want, fire()])
			var t0: int = p.tick()
			await p.key(str(ids.find(want) + 1))                      # the rows are numbered on the card; he presses the number
			await p.idle(5.0)
			await p.close_all()
			if p.tick() - t0 > 240 and want != "wait_dusk":
				break
		say("THE MORNING: %s" % fire())
	if in_hall():
		await walk_in(door - od * 0.9, 0.4)
		await p.walk_keys(door + od * 3.0, 0.5, 8.0)
	say("outside again; on the screen: %s" % fire())


## Through the hall on his feet, round tables and people (pz_hall's flood and leg).
func flood(cap_n := 9000) -> Dictionary:
	var a := p.v.player_actor
	var sp := a.get_world_3d().direct_space_state
	var gs: Array = guests().map(func(g: ValleyResidents.Agent) -> Vector3: return g.pos)
	var cap := CapsuleShape3D.new()
	cap.radius = RigActor.RADIUS + 0.02
	cap.height = 1.3
	var o := a.global_position
	var fl := {Vector2i.ZERO: [o, Vector2i.ZERO]}
	var line: Array[Vector2i] = [Vector2i.ZERO]
	var i := 0
	while i < line.size() and i < cap_n:
		var c := line[i]
		i += 1
		var from: Vector3 = fl[c][0]
		for n: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var k := c + n
			if fl.has(k):
				continue
			var q := Vector3(o.x + k.x * STEP, from.y, o.z + k.y * STEP)
			var hit := sp.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3(0, 0.45, 0), q - Vector3(0, 0.45, 0), 1, [a.get_rid()]))
			if hit.is_empty():
				continue
			q.y = (hit.position as Vector3).y
			if not bool(p.v.world.landscape.call(&"in_tavern", Vector3(q.x, o.y, q.z))):
				continue
			if gs.any(func(g: Vector3) -> bool: return absf(g.y - q.y) < 1.2 and Vector2(g.x - q.x, g.z - q.z).length() < 0.5):
				continue
			var qp := PhysicsShapeQueryParameters3D.new()
			qp.shape = cap
			qp.collision_mask = 1
			qp.exclude = [a.get_rid()]
			qp.transform = Transform3D(Basis.IDENTITY, q + Vector3(0, 0.3 + 0.65, 0))
			if sp.intersect_shape(qp, 1).is_empty():
				fl[k] = [q, c]
				line.append(k)
	return fl


func walk_in(to: Vector3, stop: float) -> void:
	var a := p.v.player_actor
	for _t in 3:
		var fl := flood()
		var end := Vector2i.ZERO
		var near := INF
		for c: Vector2i in fl:
			var q: Vector3 = fl[c][0]
			var d := Vector2(q.x - to.x, q.z - to.z).length()
			if d < near:
				near = d
				end = c
		var pts: Array[Vector3] = []
		while end != Vector2i.ZERO:
			pts.push_front(fl[end][0])
			end = fl[end][1]
		var k := 0
		var t := 0
		Input.action_press(&"move_forward")
		while k < pts.size() and t < 60 * 20 and not p.v._is_any_modal_open():
			if Vector2(a.global_position.x - to.x, a.global_position.z - to.z).length() < stop:
				break
			for j in range(mini(k + 6, pts.size() - 1), k - 1, -1):
				if Vector2(pts[j].x - a.global_position.x, pts[j].z - a.global_position.z).length() < 0.28:
					k = j + 1
					break
			if k >= pts.size():
				break
			var d2 := pts[mini(k + 1, pts.size() - 1)] - a.global_position
			p.v.player_ctrl.cam_yaw = atan2(-d2.x, -d2.z)
			await physics_frame
			t += 1
		Input.action_release(&"move_forward")
		await p.idle(0.2)
		if p.v._is_any_modal_open():
			keep("a page opens in the hall")
			await p.close_all()
		if Vector2(a.global_position.x - to.x, a.global_position.z - to.z).length() < stop + 0.5:
			return

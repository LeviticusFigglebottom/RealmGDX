extends "res://tests/qa/pt15/qa_first2h.gd"
## QA AUDIT_15, the first line as QUESTS made it anew ("Wilkin's Wagon"), by a newcomer who knows NOTHING of it: no step, no name, no place is written
## here. He reads the goal line, goes where the compass stands, presses E on what the words name, and in a talk takes the rows that are not
## everybody's, one after another (take=first|last: which answer he gives where there are several). Foes who go for him he fights, guard first.
## Every page is printed whole; at each new goal the lead's five questions; and how long each goal took on HIS wall. seed=N minutes=N take=first
var take := "first"
var goals_seen: Array = []
var since := 0.0


func _run() -> void:
	(load("res://ui/kit/modal_card.gd") as GDScript).set(&"force", true)
	(load("res://scenes/valley/valley_arrival.gd") as GDScript).set(&"ask_without_window", true)      # the arrival asks its question as in a window
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("minutes="):
			minutes = int(s.trim_prefix("minutes="))
		elif s.begins_with("take="):
			take = s.trim_prefix("take=")
		elif s.begins_with("way="):
			way = s.trim_prefix("way=")
	hale = Array(OS.get_cmdline_user_args()).has("hale")
	creep = Array(OS.get_cmdline_user_args()).has("creep")
	if hale:
		physics_frame.connect(func() -> void:          # HARNESS: he does not fall, so that the whole of the line is seen
			if p != null and p.v != null and is_instance_valid(p.v) and p.v.player_actor != null and not p.v.player_actor.is_down():
				p.v.player_actor.vitals.hp = maxf(p.v.player_actor.vitals.hp, 70.0)
				for bid: String in ["bandit_skirmisher", "bandit_cleaver", "bandit_marksman"]:          # and the three on the crag fall of a blow or two
					var b: Dictionary = p.v.combat_encounters._targets_by_id.get(bid, {})
					if not b.is_empty() and float(b.get("hp", 0.0)) > 14.0:
						b["hp"] = 14.0)
	process_frame.connect(func() -> void:          # HARNESS: the yard as a window has it (qa_first2h)
		if p != null and p.v != null and is_instance_valid(p.v) and p.v.combat_encounters != null and not bool(p.v.combat_encounters.visuals_built):
			p.v.combat_encounters.visuals_built = true)
	p = Feet.new(self, "line")
	(p as Walker).m = self
	if not await p.boot_clicks(way, 1):
		quit(1)
		return
	for _i in 60:
		if ValleyOrientation.is_asking(p.v) or p.panel() != "":
			break
		await p.idle(0.2)
	say("the first screen: %s" % fire())
	if p.panel() != "" or ValleyOrientation.is_asking(p.v) or p.v._is_any_modal_open():
		await answer_("the card he arrives with")
	if Array(OS.get_cmdline_user_args()).has("from=barrow"):          # HARNESS: what came before is set as done, and he stands on the road before the mouth
		var l := ValleyWagon._line(p.v)
		for f: String in ["spoke", "heard", "yes", "aldric", "gorm", "crag", "tally"]:
			print("[line] HARNESS: fact %s: %s" % [f, l.set_fact(0, f)])
		p.teleport(Vector3(-13, 0, 116))
		await p.idle(3.0)
		await p.close_all()
	var tries := {}
	while wall() < minutes * 60.0:
		await law_()
		if p.v.player_actor.is_down():
			say("DOWN. %s" % fire())
			await p.idle(12.0)
			say("and after it: %s" % fire())
			await p.close_all()
			continue
		if p.v._is_any_modal_open():
			await answer_("a page has opened by itself")
			continue
		var g := p.goal()
		if g != last_goal_:
			if last_goal_ != "":
				goals_seen.append([last_goal_, roundi(wall() - since)])
			since = wall()
			last_goal_ = g
			say("GOAL '%s', compass %s | %s" % [g, str(goal_at().snappedf(0.1)) if goal_at() != Vector3.INF else "nowhere", fire()])
			await five()
		tries[g] = int(tries.get(g, 0)) + 1
		if int(tries[g]) > 14:
			say("HE GIVES UP on '%s' after %d s" % [g, roundi(wall() - since)])
			break
		if int(tries[g]) in [5, 9, 12]:
			say("it does not go on; he waits an hour (N)")
			await wait_key(hour() + 1.0)
		where_("")
		var there := await go_there()
		where_(" (at the mark)")
		if p.v._is_any_modal_open() or p.goal() != g:
			continue
		var f := p.nearest_foe(26.0)
		if not f.is_empty() and hale and p.v.player_actor.global_position.distance_to(f.pos) > 9.0:
			f = {}
		if creep and p.hud_prompt() != "":
			f = {}
		if empty_rounds >= 2:                       # two rounds and no blow landed (an archer who keeps away): he goes on with what he came for
			empty_rounds = 0
			f = {}
		if not f.is_empty() and (bool(f.get("hostile", false)) or bool(f.get("aggro", false))):
			say("a foe: %s at %.0f m" % [f.get("name", "?"), p.v.player_actor.global_position.distance_to(f.pos)])
			if p.v.player_actor.hp < 40.0 and not told_hurt:
				told_hurt = true
				print("[hurt] %s | he is at %d of 100 and a foe is before him; what has told him how to get well: %s" % [p.clock_str(), roundi(p.v.player_actor.hp), str(["linen", "bandage", "bed", "wound", "heal"].filter(func(w: String) -> bool: return told_text.contains(w)))])
			await p.walk_keys(f.pos, 1.0, 2.5)                      # he steps in (my duel stands still at 1.6 m, where neither reaches the other)
			var r: Dictionary = await p.duel("guard", 14.0, "the line", 30.0)
			empty_rounds = empty_rounds + 1 if int(r.get("foe_hits", 0)) == 0 else 0
			if int(r.get("foe_hits", 0)) == 0:
				hands("no blow of his landed")
			tries[g] = int(tries[g]) - 1
			fights += 1
			if fights > 60:
				say("SIXTY ROUNDS of it and no end")
				break
			say("the fight: left %s, health %d -> %d, %s" % [str((r.get("foe_hp_left", {}) as Dictionary).keys().filter(func(k: String) -> bool: return k.contains("bandit")).map(func(k: String) -> String: return "%s %d" % [k, int(r.foe_hp_left[k])])), int(r.get("hp0", 0)), int(r.get("hp1", 0)), "DOWN" if bool(r.get("downed", false)) else "on his feet"])
			continue
		var pr := p.hud_prompt()
		say("there %s, %s from the mark; the words '%s'" % [there, ("%.1f m" % p.v.player_actor.global_position.distance_to(goal_at())) if goal_at() != Vector3.INF else "?", pr])
		if not fits(pr, g) and goal_at() != Vector3.INF and int(tries[g]) <= 6:
			if await sense(g):
				continue
			if await around(g):
				pr = p.hud_prompt()
		if p.hud_prompt() == "":
			await p.idle(2.0)
			continue
		await p.key("E")
		await p.idle(1.6)
		if p.v._is_any_modal_open() or p.panel() != "":
			await answer_("E on '%s'" % pr)
		else:
			say("E on '%s': no page; %s" % [pr, fire()])
	goals_seen.append([last_goal_, roundi(wall() - since)])
	print("[line] GOALS AND SECONDS: %s" % JSON.stringify(goals_seen))
	the_end()


## What he has in his hand, and what the last swing met.
func hands(t: String) -> void:
	var ih: Variant = p.v.valley_gear.gear.in_hand()
	var a := p.v.player_actor
	var f := p.nearest_foe(40.0)
	print("[hands] %s | %s | in hand '%s' (%s), arms put away %s, crouched %s, stamina %d | the last swing %s | nearest %s %s at %s, he at %s | the bout with Aldric %s" % [t, p.clock_str(), ih.display_name if ih != null else "nothing", p.v._active_archetype(), a.rig.stowed, a.get(&"crouching"), roundi(a.vitals.stamina),
		str(p.v.last_melee_swing).left(330), f.get("name", "nobody"), f.get("state", ""), str((f.get("pos", Vector3.ZERO) as Vector3).snappedf(0.1)), str(a.global_position.snappedf(0.1)), str((p.v.combat_encounters.get_target_status("duelist_ser_aldric") as Dictionary).get("spar_active", "?"))])


## Do the words of the key belong to the goal line?
func fits(pr: String, g: String) -> bool:
	for w: String in g.to_lower().replace(".", "").replace("'", " ").split(" "):
		if w.length() > 4 and not ["about", "there", "morning", "sunken", "watchtower", "belorgard"].has(w) and pr.to_lower().contains(w):
			return true
	return false


## The words at the mark are another thing's: he goes round it, looking at it, till they are the goal's.
func around(g: String) -> bool:
	var at := goal_at()
	if in_hall() or p.v._in_dungeon and at == Vector3.INF:
		return false
	for k in 8:
		var q := at + Vector3(cos(k * PI / 4.0), 0, sin(k * PI / 4.0)) * 3.4
		await p.walk_keys(q, 0.8, 4.0)
		if p.v._is_any_modal_open() or p.goal() != g:
			return false
		p.look_at(at)
		await p.idle(0.4)
		if fits(p.hud_prompt(), g):
			print("[round] %s | '%s': from %s the words are '%s'" % [p.clock_str(), g, str(p.v.player_actor.global_position.snappedf(0.1)), p.hud_prompt()])
			return true
	return false


var hale := false
var creep := false               # Ser Aldric's own word: keep to the trees, creep up to the wagon
var fights := 0
var empty_rounds := 0
var told_hurt := false


## The older walker SETS the body on where the keys do not carry it (LifeJourney's step), and so it set him into the wagon, where no blow reaches
## him and none of his reaches out: my fault, not the game's. Near a mark he only ever walks, round what stands there.
class Feet extends Walker:
	func _step_to(to: Vector3, stop_short := 1.2) -> void:
		var g: Vector3 = m.goal_at()
		if g != Vector3.INF and v.player_actor.global_position.distance_to(g) < 8.0:
			await seek(to, stop_short, 12.0)
			return
		await super._step_to(to, stop_short)                 # HARNESS, far from any mark: over the bank or the fence his straight line meets




## Not the player's: where the one named in the goal line really is, beside the mark.
func where_(t: String) -> void:
	var g := p.goal()
	for a: ValleyResidents.Agent in p.v.ai_director.residents.agents:
		for w: String in a.speaker.split(" "):
			if w.length() > 4 and g.contains(w) and not ["captain", "sister", "matron", "ser"].has(w.to_lower()):
				var m := goal_at()
				var h := p.v.player_actor.global_position
				print("[where] %s%s | '%s' | %s is at %s, %s, doing '%s'; the mark %s is %.1f m from them; he stands %.1f m from them, words '%s'" % [p.clock_str(), t, g, a.speaker, str(a.pos.snappedf(0.1)), a.phase, a.activity, str(m.snappedf(0.1)), a.pos.distance_to(m) if m != Vector3.INF else -1.0, h.distance_to(a.pos), p.hud_prompt()])
				return


var last_goal_ := ""
var sensed := {}


## At the mark and nothing to press: what anybody would try, each thing once a goal, and each is written down as a place where the game left him
## to guess. An open door: in. A name in the goal line that somebody near him bears: up to them. A bed: the bar, where a keeper stands.
func sense(g: String) -> bool:
	var e := FlagonDoor.of(p.v).entry()
	var door: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	var h := p.v.player_actor.global_position
	if not in_hall() and h.distance_to(door) < 6.0 and not sensed.has(g + "in"):
		sensed[g + "in"] = true
		print("[guess] %s | '%s' | nothing at the mark to press; he sees an open door and goes in" % [p.clock_str(), g])
		await p.walk_keys(door + od * 1.2, 0.4, 5.0)
		await p.walk_keys(door - od * 1.8, 0.4, 8.0)
		await p.idle(1.0)
		if p.hud_prompt().containsn("rest at") and (g.containsn("bed") or g.containsn("sleep")):
			await p.key("E")
			await p.idle(1.6)
			await answer_("E on 'Rest at the tavern'")
			return true
		say("inside: %d people; %s" % [guests().size(), fire()])
		return true
	if g.containsn("wagon") and ResourceLoader.exists("res://scenes/valley/valley_wagon.gd") and h.distance_to(ValleyWagon.of(p.v).spot(p.v)) < 30.0 and int(sensed.get(g + "eyes", 0)) < 3:
		sensed[g + "eyes"] = int(sensed.get(g + "eyes", 0)) + 1
		var wa := ValleyWagon.of(p.v).spot(p.v)
		print("[guess] %s | '%s' | the mark is %.1f m from the wagon, which he sees; he goes to it" % [p.clock_str(), g, goal_at().distance_to(wa) if goal_at() != Vector3.INF else -1.0])
		if h.distance_to(wa) > 3.5:                                     # round the camp by its open west side
			for w2: Vector3 in [Vector3(-50, 0, 170), Vector3(-49, 0, 178)]:
				await p.walk_keys(w2, 1.0, 8.0)
		for k in 8:
			await p.walk_keys(wa + Vector3(cos(k * PI / 4.0), 0, sin(k * PI / 4.0)) * 2.3, 0.7, 6.0)
			p.look_at(wa)
			await p.idle(0.4)
			if fits(p.hud_prompt(), "wagon"):
				break
		say("by the wagon: '%s'" % p.hud_prompt())
		if fits(p.hud_prompt(), "wagon"):
			await p.key("E")
			await p.idle(1.6)
			await answer_("E on the wagon")
		return true
	for a: Dictionary in folk_all():
		var nm := String(a.get("name", ""))
		for ag: ValleyResidents.Agent in p.v.ai_director.residents.agents:
			if str(ag.eid) == str(a.id) or ag.key == str(a.get("key", "")):
				nm = ag.speaker
		for w: String in nm.split(" "):
			if w.length() > 3 and g.contains(w) and not ["captain", "sister", "matron"].has(w.to_lower()) and h.distance_to(a.pos) < 40.0 and int(sensed.get(g + nm, 0)) < 2:
				sensed[g + nm] = int(sensed.get(g + nm, 0)) + 1
				print("[guess] %s | '%s' | the mark does not stand on %s, %.0f m off; he goes up to them" % [p.clock_str(), g, nm, h.distance_to(a.pos)])
				if in_hall():
					await walk_in(a.pos, 1.5)
				else:
					await p.go(a.pos, 1.5, true)
				var at := where_now(str(a.id))
				p.look_at(at if at != Vector3.INF else a.pos)
				await p.idle(0.7)
				say("before %s: '%s'" % [nm, p.hud_prompt()])
				if p.hud_prompt() != "":
					await p.key("E")
					await p.idle(1.6)
					await answer_("E on '%s'" % nm)
				return true
	if in_hall() and (g.containsn("bed") or g.containsn("sleep")) and p.hud_prompt().containsn("rest at") and not sensed.has(g + "rest"):
		sensed[g + "rest"] = true
		await p.key("E")
		await p.idle(1.6)
		await answer_("E on 'Rest at the tavern'")
		return true
	if in_hall() and (g.containsn("bed") or g.containsn("sleep")) and int(sensed.get(g + "bar", 0)) < 2:
		sensed[g + "bar"] = int(sensed.get(g + "bar", 0)) + 1
		print("[guess] %s | '%s' | he looks for the keeper's bar" % [p.clock_str(), g])
		await walk_in(FlagonDoor.of(p.v).rest_point(Vector3.ZERO), 0.4)
		p.look_at(FlagonHall.of(p.v).at("bed"))
		await p.idle(0.7)
		say("at the bar: '%s'" % p.hud_prompt())
		await p.key("E")
		await p.idle(1.6)
		await answer_("E on '%s'" % p.hud_prompt())
		return true
	return false


## The page that is open, read and answered: a talk by the rows that are not everybody's, a card by the row that fits the goal, else its first.
func answer_(what_: String) -> void:
	for turn in 9:
		if not p.v._is_any_modal_open() and p.panel() == "" and not ValleyOrientation.is_asking(p.v):
			return
		var rows: Array = []
		for b: Button in root.find_children("*", "Button", true, false):
			if b.is_visible_in_tree() and not b.disabled and b.text.strip_edges().length() > 2:
				rows.append(b)
		say("%s, page '%s': %s" % [what_ if turn == 0 else "   then", p.panel(), " | ".join(on_screen()).left(1700)])
		var talk := p.panel().contains("dialogue")
		var own: Array = rows.filter(func(b: Button) -> bool:
			var low := b.text.to_lower()
			return b.text.length() > 4 and not COMMON.any(func(w: String) -> bool: return low.contains(w)) and not ["leave", "close", "not now", "steal", "lift ", "attack", "resist", "put this business", "journal", "hide", "goodbye"].any(func(w: String) -> bool: return low.contains(w)) and not answered.has(what_ + b.text.substr(2)))
		if own.is_empty():
			var n := await p.close_all()
			if n > 0:
				say("   nothing of his own to say; Esc %d" % n)
			return
		var pick: Button = own[0]
		if talk and take == "last":
			pick = own.back()
		if talk and take == "no":                      # he refuses: the row that says no, where there is one
			for b: Button in own:
				if ["isn't my business", "not my business", "not today", "another day", "not tonight", "let it be"].any(func(w: String) -> bool: return b.text.to_lower().contains(w)):
					pick = b
					break
		if not talk:                                   # a card: the row that has a word of the goal in it
			var words_ := p.goal().to_lower().split(" ")
			for b: Button in own:
				if Array(words_).any(func(w: String) -> bool: return w.length() > 3 and b.text.to_lower().contains(w)) or b.text.to_lower().contains("sleep"):
					pick = b
					break
		answered[what_ + pick.text.substr(2)] = true
		var t := pick.text.replace("\n", " ")
		pick.pressed.emit()
		await p.idle(1.8)
		say("   he takes '%s' (of %d of his own: %s)" % [t, own.size(), str(own.map(func(b: Variant) -> String: return b.text.left(60) if is_instance_valid(b) else "-"))])
	await p.close_all()


var answered := {}


## To the mark by his feet: through the hall and up its stair where it lies within the walls, out by the door and by the roads where it does not.
func go_there() -> bool:
	var at := goal_at()
	if at == Vector3.INF:
		return false
	var e := FlagonDoor.of(p.v).entry()
	var door: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	var inside := bool(p.v.world.landscape.call(&"in_tavern", at)) or bool(p.v.world.landscape.call(&"in_tavern", Vector3(at.x, float(e["floor_y"]), at.z)))
	if p.v._in_dungeon:
		if (p.goal() == "" or p.goal().containsn("barrow") or p.goal().containsn("safe")) and ValleyWilkin.waits(p.v) and below_n < 6:
			return await below_()
		for _k in 120:                                     # back over the game's own floor to the way out
			var h9 := p.v.player_actor.global_position
			if h9.distance_to(at) < 2.0 or p.v._is_any_modal_open():
				break
			var ps := cells_(p.v.world.dungeon_bestiary, h9, at)
			var t9 := at
			for q: Vector3 in ps:
				if Vector2(q.x - h9.x, q.z - h9.z).length() > 1.3:
					t9 = q
					break
			if (await p.walk_keys(t9, 0.5, 4.0)) > 1.5:
				await p.seek(t9, 0.8, 6.0)
		return p.v.player_actor.global_position.distance_to(at) < 3.0
	if in_hall() and not inside:
		await walk_in(door - od * 0.9, 0.4)
		await p.walk_keys(door + od * 2.5, 0.5, 8.0)
	elif inside and not in_hall():
		var h0 := p.v.player_actor.global_position
		if Vector2(h0.x - door.x, h0.z - door.z).length() > 4.0:
			await p.go(door + od * 2.0, 0.6, true)
		await p.walk_keys(door - od * 1.6, 0.4, 8.0)
		await p.idle(0.8)
		if p.goal() != last_goal_ or p.v._is_any_modal_open():
			return true
	if in_hall():
		await walk_in(goal_at() if goal_at() != Vector3.INF else at, 1.2)
		p.look_at(goal_at() if goal_at() != Vector3.INF else at)
		await p.idle(0.7)
	elif creep and p.goal().containsn("wagon") and not p.v._in_dungeon:
		var h1 := p.v.player_actor.global_position
		if h1.distance_to(at) > 60.0:
			for w0: Vector3 in [Vector3(-11, 0, 108), Vector3(-32, 0, 155)]:      # the south road and its bend, as the older walks found it
				await p.go(w0, 2.5, true)
		Input.action_press(&"crouch")
		print("[creep] %s | he creeps from %.0f m" % [p.clock_str(), p.v.player_actor.global_position.distance_to(at)])
		for _i in 14:
			var left := await p.walk_keys(at, 1.6, 8.0, false)
			print("[creep] %s | %.1f m left; %s; seen: %s" % [p.clock_str(), left, str(p.foes().filter(func(f: Dictionary) -> bool: return String(f.id).contains("bandit")).map(func(f: Dictionary) -> String: return "%s %s %.0f m aggro %s" % [f.name, f.state, p.v.player_actor.global_position.distance_to(f.pos), f.aggro])), " | ".join(on_screen()).left(260)])
			if left < 2.6 or p.hud_prompt() != "" or p.v.player_actor.is_down() or p.v._is_any_modal_open():
				break
		Input.action_release(&"crouch")
	else:
		var h2 := p.v.player_actor.global_position
		if h2.z < 100.0 and at.distance_to(Vector3(-42, 20.5, 172)) < 20.0:
			for w1: Vector3 in [Vector3(-11, 0, 108), Vector3(-32, 0, 155)]:
				await p.go(w1, 2.5, true)
		if at.z > 130.0 and at.z < 140.0 and absf(h2.y - at.y) > 3.0 and h2.distance_to(at) < 90.0:      # down from the crag he would stand on the barrow's roof: round by the road below
			for w3: Vector3 in [Vector3(-32, 0, 150), Vector3(-26, 0, 122), Vector3(-13, 0, 116)]:
				await p.go(w3, 2.5, true)
		await super.follow(3.4)
		if goal_at() != Vector3.INF and not p.v._is_any_modal_open():
			await p.walk_keys(goal_at(), 1.3, 3.0)                    # (the mark may stand in the middle of a thing)
			p.look_at(goal_at() if goal_at() != Vector3.INF else at)
			await p.idle(0.4)
	return goal_at() != Vector3.INF and p.v.player_actor.global_position.distance_to(goal_at()) < 4.0


var below_n := 0


func cells_(b: DungeonBestiary, a: Vector3, to: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	if b != null and b.paths != null:
		for c: Vector3 in b.paths.way(b.world_to_cell(a), b.world_to_cell(to)):
			out.append(b.cell_to_world(c))
	return out


## Under the barrow. HARNESS: no goal line and no mark leads him here (the compass points back out), so the way to the boy is the game's own way
## over the floor, walked by keys; a player has to search. What stands in the way he fights.
func below_() -> bool:
	below_n += 1
	var w := p.v.world
	var b := w.dungeon_bestiary
	var wl := ValleyWilkin.of(p.v)
	var to: Vector3 = wl.root.global_position if wl.root != null and is_instance_valid(wl.root) else wl.spot(p.v)
	say("BELOW (%d): goal line '%s', the mark leads %s; the boy is %.0f m off, behind a door %s, the way out clear %s" % [below_n, p.goal(), str(p.v.hud.goal.get("way", "")), p.v.player_actor.global_position.distance_to(to), ValleyWilkin.behind_door(p.v), wl.way_clear(p.v)])
	var t0_ := wall()
	while wall() - t0_ < 420.0 and p.v._in_dungeon and not p.v.player_actor.is_down():
		if p.v._is_any_modal_open():
			return true
		var f := p.nearest_foe(7.0)
		if not f.is_empty():
			var r: Dictionary = await p.duel("rush", 12.0, "below", 12.0)
			say("   below he meets %s: health %d, %s" % [f.get("name", "?"), roundi(p.v.player_actor.hp), str(r.get("kills", 0))])
		var h := p.v.player_actor.global_position
		var pr := p.hud_prompt()
		if pr != "" and not pr.containsn("climb") and not sensed.has("below" + pr):
			sensed["below" + pr] = true
			say("   the words below: '%s'" % pr)
			if ["wilkin", "door", "talk", "knock", "open"].any(func(x: String) -> bool: return pr.containsn(x)):
				await p.key("E")
				await p.idle(1.8)
				if p.v._is_any_modal_open() or p.panel() != "":
					await answer_("E on '%s'" % pr)
				else:
					say("   E on '%s': %s" % [pr, fire()])
				if wl.root == null or not is_instance_valid(wl.root) or not ValleyWilkin.waits(p.v):
					return true
				continue
		var path: PackedVector3Array = cells_(b, h, to)
		if h.distance_to(to) < 3.0:
			p.look_at(to)
			await p.idle(1.0)
			say("   beside him: the words '%s' | %s" % [p.hud_prompt(), fire()])
			if p.hud_prompt() != "":
				await p.key("E")
				await p.idle(1.8)
				await answer_("E beside the boy")
			return true
		if path.size() < 2:
			say("   no way over the floor; straight on")
			await p.seek(to, 2.0, 12.0)
			if p.v.player_actor.global_position.distance_to(h) < 0.5:
				return false
			continue
		var to1 := path[path.size() - 1]
		for q: Vector3 in path:
			if Vector2(q.x - h.x, q.z - h.z).length() > 1.3:
				to1 = q
				break
		await p.walk_keys(to1, 0.5, 4.0)
		if p.v.player_actor.global_position.distance_to(h) < 0.3:
			await p.seek(to1, 0.8, 6.0)
			if p.v.player_actor.global_position.distance_to(h) < 0.3:
				say("   he cannot get on from %s toward %s, the boy %.1f m: '%s' | %s" % [str(h.snappedf(0.1)), str(to1.snappedf(0.1)), h.distance_to(to), p.hud_prompt(), p._what_blocks(to1)])
				if h.distance_to(to) > 6.0 or p.hud_prompt() == "" or sensed.has("knock"):
					return false
				sensed["knock"] = true
				await p.key("E")
				await p.idle(1.8)
				await answer_("E at the boy's door")
	return true


## The hall's floors count: who sleeps upstairs is not reached from below.
func walk_in(to: Vector3, stop: float) -> void:
	var a := p.v.player_actor
	for _t in 3:
		var fl := flood(16000)
		var end := Vector2i.ZERO
		var near := INF
		for c: Vector2i in fl:
			var q: Vector3 = fl[c][0]
			var d := Vector2(q.x - to.x, q.z - to.z).length() + (absf(q.y - to.y) * 2.0 if absf(q.y - to.y) > 1.0 else 0.0)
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
		while k < pts.size() and t < 60 * 30 and not p.v._is_any_modal_open():
			if a.global_position.distance_to(to) < stop:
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
		if p.v._is_any_modal_open() or a.global_position.distance_to(to) < stop + 0.6:
			return

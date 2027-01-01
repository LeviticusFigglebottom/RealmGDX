extends SceneTree
## A line of the feedback panel is never broken off, and one that a newer pushes off the panel comes again after it.
##   TW1 the longest first line of a place under ground is told whole, in one panel
##   TW2 it stands long enough to be read
##   TW3 a line that comes while a long one is unread: the new one first, and the old one whole after it
##   TW4 in another place nothing more is said of the one before
##   TW8 with a blade at work: right of the middle, one line at a time, nothing lost; back in its row when the blade rests
##   TW27 what stands there when the fight begins goes at once and comes whole after it, unless it was read, was a cry or is no longer so;
##        planted, as it was: a long notice stays in the middle of the blows
##   TW6 a line that is no longer so and had to wait is not said late; what waited with it is
##   TW7 planted: one taken back that comes all the same is seen
##   TW9 the same line never comes twice while a fight lasts, and may come again in the next
##   TW10 in a long fight with four lines waiting, what has just happened is told next, and what belongs to one moment in its order;
##        planted, as it was: the newest of all is never told
##   TW11 the hour a wait has brought him to is told at once or never (TW12 planted: told an hour late, it is seen)
##   TW13 a sign in a fight stands there in the step it is given, whatever is being said, and is gone when its blow has landed; it is
##        there again with the next blow of its kind; TW14 the lines it pushed aside come after it; TW15 taken back with its blow it goes
##        at once; TW16 planted, a notice like any other: late, or never
##   TW17 in a fight his own deed is told at once though a hint of the place has just come up, and the hint after it; TW18 planted: it waits
##   TW21 in a fight a cry waits its turn; whoever cried it and is dead by then is not heard; planted, as it was: the dead man calls
##   TW22 a cry never waits: it is there at once, what stood unread comes again after it, a second cry on its heels is not kept
##   TW23 a line that is true only for a while and is no longer so when its turn comes is not said; planted, it is
##   TW24 what a cry pushes aside comes back once at most, and not at all when it has stood for two seconds; planted, it comes every time
##   TW26 a line that has stood and stepped back does not come when the world's clock has gone on (QA: "You go down into ..." out on the hill)
##   TW25 four lines in one moment (a first theft): none is lost, and a hint gives way before what has happened; planted, one is lost
##   TW5 planted: without the waiting the long line is never seen again
## godot --headless --path game --script res://tests/ui/test_toast_whole.gd

const HudT := preload("res://scenes/valley/valley_hud.gd")
const DeedsT := preload("res://scenes/valley/valley_deeds_presenter.gd")

var _good := 0
var _bad := 0


func _ok(cond: bool, what: String, detail := "") -> void:
	_good += int(cond)
	_bad += int(not cond)
	print("  [%s] %s%s" % ["PASS" if cond else "FAIL", what, " -- " + detail if detail != "" else ""])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


## Every panel that stands until all is said: [words, visible lines, all lines, seconds].
func _panels(hud: HudT) -> Array:
	var out: Array = []
	var lbl := hud._status_toast_lbl
	var last := ""
	for t in 2400:
		if hud._status_toast_timer <= 0.0:
			break
		if lbl.text != last:
			last = lbl.text
			await process_frame
			await process_frame
			out.append([last, lbl.get_visible_line_count(), lbl.get_line_count(), 0.0])
		out[-1][3] = float(out[-1][3]) + 0.05
		hud.tick_hud_effects(0.05)
	return out


static func _all(panels: Array) -> String:
	return " ".join(PackedStringArray(panels.map(func(p: Array) -> String: return String(p[0]).replace("\n", " "))))


func _run() -> void:
	root.size = Vector2i(1600, 900)
	var hud: HudT = HudT.new()
	root.add_child(hud)
	await process_frame
	await process_frame
	hud.set_process(false)
	# the longest line a place says at its door: its name, its room, its story, its kind and size, what it is known for
	var plan := SitePresetProof.plan_for("house_that_counts")
	var story := String(SiteFurnish.furnish(plan).story_line)
	var long := "%s: the chapel. %s %s. The bells are rung for each of the dead, and they still count." % [SiteDungeonStory.title_name(plan, {}), story, SiteSize.label(plan)]
	hud.show_toast(long)
	var p: Array = await _panels(hud)
	_ok(_all(p) == long and p.size() == 1 and p.all(func(x: Array) -> bool: return int(x[1]) >= int(x[2])), "TW1 told whole, in %d panels" % p.size(), str(p))
	_ok(p.all(func(x: Array) -> bool: return float(x[3]) >= String(x[0]).length() / 25.0), "TW2 each stands as long as it takes to read")
	hud.show_toast(long)
	hud.tick_hud_effects(0.2)
	hud.show_toast("The Hollow: a store of jars")
	p = await _panels(hud)
	var said := _all(p)
	var at := 0
	for w: String in long.split(". "):
		at = said.find(w.trim_suffix("."), at)
		if at < 0:
			break
	_ok(String(p[0][0]).begins_with("The Hollow") and at > 0 and p.all(func(x: Array) -> bool: return int(x[2]) <= HudT.TOAST_LINES), "TW3 the new line first, the old one whole after it", str(p))
	hud.show_toast(long)
	hud.toasts_anew()
	hud.show_toast("The Borrowed Supper: the pantry of pegs")
	p = await _panels(hud)
	_ok(_all(p) == "The Borrowed Supper: the pantry of pegs", "TW4 another place: nothing more of the one before", str(p))
	HudT.planted_cut = true
	hud.show_toast(long)
	hud.tick_hud_effects(0.2)
	hud.show_toast("The Hollow: a store of jars")
	p = await _panels(hud)
	HudT.planted_cut = false
	_ok(_all(p) == "The Hollow: a store of jars", "TW5 planted: pushed off and never told is seen", str(p))
	var words := ["Nobody else saw you, but Edyth knows your face. Word will reach the watch through the town's talk.", "Found: The windmill"]
	hud.show_toast("Edyth: Heaven willing, stop it!")
	hud.tick_hud_effects(0.2)
	for w2: String in words:
		hud.show_toast(w2)
	var stacked := hud._status_toast_lbl.text.split("\n").size()
	hud.toasts_anew()
	hud.set_blade(true, 0.05)
	hud.show_toast("Edyth: Heaven willing, stop it!")
	for w2: String in words:
		hud.show_toast(w2)
	await process_frame
	await process_frame
	var panel := hud._status_toast_panel.get_global_rect()
	var mid := hud._viewport_size().x * 0.5
	var free := panel.position.x > mid * 1.25 and not panel.intersects(Rect2(mid * 0.8, hud._viewport_size().y * 0.3, mid * 0.4, hud._viewport_size().y * 0.7))
	p = []
	for t in 1200:
		hud.set_blade(true, 0.05)
		if hud._status_toast_timer <= 0.0:
			break
		if p.is_empty() or p[-1] != hud._status_toast_lbl.text:
			p.append(hud._status_toast_lbl.text)
		hud.tick_hud_effects(0.05)
	_ok(stacked > 1 and free, "TW8 in a fight the lines stand beside the fight", "%s, middle %.0f" % [panel, mid])
	_ok(p.size() == 3 and words.all(func(x: String) -> bool: return p.has(x)), "TW8 one at a time and all of them", str(p))
	var times := {}
	for again: bool in [false, true]:
		HudT.planted_fight_again = again
		hud.set_blade(false, 99.0)
		hud.toasts_anew()
		times[again] = 0
		var up := false
		for t in 900:
			hud.set_blade(true, 0.05)
			if t % 100 == 0:
				hud.show_toast("He lifts the great axe.")
			if hud._status_toast_timer > 0.0 and not up:
				times[again] += 1
			up = hud._status_toast_timer > 0.0
			hud.tick_hud_effects(0.05)
	HudT.planted_fight_again = false
	_ok(times[false] == 1 and int(times[true]) > 3, "TW9 the same line once in a fight; planted, again and again", str(times))
	for planted_old: bool in [false, true]:
		HudT.planted_old_first = planted_old
		hud.set_blade(false, 99.0)
		hud.toasts_anew()
		p = []
		for t in 1600:
			hud.set_blade(t < 1400, 0.05)
			if t < 240 and t % 40 == 0:                # every two seconds of the fight something is said that takes long to read
				hud.show_toast("Blow number %d falls, and it is told in a line that takes a good long while to read to its very end, longer than two seconds." % (t / 40))
			if t == 250:                               # and then it is over
				hud.show_toast("He falls.")
				hud.show_toast("You take the sword he kept.")
			if hud._status_toast_timer > 0.0 and (p.is_empty() or p[-1] != hud._status_toast_lbl.text):
				p.append(hud._status_toast_lbl.text)
			hud.tick_hud_effects(0.05)
		var fell := p.find("He falls.")
		var took := p.find("You take the sword he kept.")
		if planted_old:
			_ok(took < 0, "TW10 planted, as it was: what he kept is never told", str(p))
		else:
			_ok(fell >= 0 and took == fell + 1 and p.slice(took + 1).all(func(x: String) -> bool: return x.begins_with("Blow")), "TW10 what has just happened is told next, in its order", str(p))
	HudT.planted_old_first = false
	hud.set_blade(false, 99.0)
	hud.show_toast("Saved.")
	await process_frame
	await process_frame
	_ok(absf(hud._status_toast_panel.get_global_rect().get_center().x - mid) < 40.0, "TW8 the blade rests: they stand in their row again", str(hud._status_toast_panel.get_global_rect()))
	# the tusk is cut off while its line still waits behind longer ones (QA AUDIT_11 row 8)
	var tusk := SiteLootCatalog.get_default().text("trophy_left").replace("{item}", "a tusk")
	for planted: bool in [false, true]:
		HudT.planted_stale = planted
		hud.show_toast(tusk)
		hud.show_toast("The hill is quiet again.")
		hud.tick_hud_effects(0.2)
		hud.show_toast(long)
		hud.show_toast("You have the tusk.")
		hud.drop_toast(tusk, true)
		p = await _panels(hud)
		var late := p.slice(1).any(func(x: Array) -> bool: return String(x[0]).contains(tusk))
		if planted:
			_ok(late, "TW7 planted: a line taken back that comes all the same is seen", str(p))
		else:
			_ok(not late and _all(p).contains("quiet again"), "TW6 what is no longer so is not said late; what waited beside it is", str(p))
	HudT.planted_stale = false
	for planted: bool in [false, true]:
		HudT.planted_late = planted
		hud.toasts_anew()
		hud._status_toast_timer = 0.0
		hud.show_toast_now("You wait 1 h. It is 19:01.")
		var first := hud._status_toast_lbl.text.contains("19:01")
		hud.tick_hud_effects(0.2)
		hud.show_toast(long)
		p = await _panels(hud)
		var again := p.any(func(x: Array) -> bool: return String(x[0]).contains("19:01"))
		if planted:
			_ok(again, "TW12 planted: an hour told when it is past is seen", str(p))
		else:
			_ok(first and not again and _all(p).contains(long), "TW11 what is true only now is said at once or never", str(p))
	HudT.planted_late = false
	await _signs(hud)
	for planted: bool in [false, true]:
		HudT.planted_hint_stays = planted
		hud.set_blade(false, 99.0)
		hud.toasts_anew()
		hud._status_toast_timer = 0.0
		hud.set_blade(true, 0.05)
		var husk := "A husk hangs from the roof in there, with bones on the floor under it. A thread runs from it down the wall beside the way in."
		hud.note_hint(husk)
		hud.show_toast(husk)
		hud.tick_hud_effects(0.3)
		hud.show_toast("The stone tears the web.")
		var at_once := hud._status_toast_lbl.text == "The stone tears the web."
		p = await _panels(hud)
		if planted:
			_ok(not at_once, "TW18 planted: his deed waits behind a hint", str(p))
		else:
			_ok(at_once and p.size() == 2 and String(p[1][0]) == husk, "TW17 his deed is told at once, the hint of the place after it", str(p))
	HudT.planted_hint_stays = false
	# in a fight a cry waits its turn, and whoever cried it dies meanwhile (QA AUDIT_13, H1)
	for planted: bool in [false, true]:
		DeedsT.planted_dead_wait = planted
		hud.forget_toasts()
		hud.set_blade(true, 0.1)
		hud.show_toast("Marta: Not in my house! (%s)" % planted)
		hud.tick_hud_effects(0.1)
		var cries: Array = [[7, "Orin: Guards! GUARDS! (%s)" % planted], [8, "Wendel: Murder! (%s)" % planted]]
		for c: Array in cries:
			hud.show_toast(String(c[1]))
		cries = DeedsT.hush_the_dead(cries, {7: {"flags": 0}, 8: {"flags": PeopleEnums.P_ALIVE}}, hud)
		p = await _panels(hud)
		if planted:
			_ok(_all(p).contains("Orin") and cries.size() == 2, "TW21 planted, as it was: the dead man calls for the guards", str(p))
		else:
			_ok(not _all(p).contains("Orin") and _all(p).contains("Wendel") and cries.size() == 1, "TW21 a dead man's cry that still waits is not said; the living man's is", str(p))
	DeedsT.planted_dead_wait = false
	for planted: bool in [false, true]:
		HudT.planted_cry_waits = planted
		hud.set_blade(false, 99.0)
		hud.forget_toasts()
		hud.set_blade(true, 0.1)
		hud.show_toast("Marta saw you, and two others.")
		hud.tick_hud_effects(0.1)
		hud.show_shout("Orin: Guards! GUARDS!")
		var at_once: bool = hud._status_toast_lbl.text.contains("Orin")
		hud.tick_hud_effects(0.1)
		hud.show_shout("Wendel: Murder!")
		p = await _panels(hud)
		var orin := p.filter(func(x: Array) -> bool: return String(x[0]).contains("Orin")).size()
		if planted:
			_ok(not at_once and orin == 1, "TW22 planted, as it was: the cry comes when its turn does", str(p))
		else:
			_ok(at_once and orin == 1 and _all(p).contains("Marta saw you") and not _all(p).contains("Wendel"), "TW22 a cry is there at once and never late; what it pushed aside is read after it", str(p))
	HudT.planted_cry_waits = false
	for planted: bool in [false, true]:
		HudT.planted_stale = planted
		hud.set_blade(false, 99.0)
		hud.forget_toasts()
		hud.set_blade(true, 0.1)
		var so := {"comes": true, "burns": true}
		hud.show_toast("The door is barred.")
		hud.tick_hud_effects(0.1)
		hud.show_toast_while("Rusk of the watch is asking after you.", func() -> bool: return bool(so["comes"]))
		hud.show_toast_while("The wind is carrying sparks.", func() -> bool: return bool(so["burns"]))
		so["comes"] = false
		p = await _panels(hud)
		_ok(_all(p).contains("Rusk") == planted and _all(p).contains("sparks"), "TW23 %s" % ("planted: what is no longer so is said all the same" if planted else "what is no longer so when its turn comes is not said; what still is, is"), str(p))
	HudT.planted_stale = false
	for planted: bool in [false, true]:
		HudT.planted_comes_back = planted
		hud.set_blade(false, 99.0)
		hud.forget_toasts()
		hud.set_blade(true, 0.1)
		hud.show_toast("Torwald saw you.")
		var came := 1                                       # how often it came to stand there
		var here := true
		var stands := 0.0
		var cries := 0
		for _i in 1200:
			hud.tick_hud_effects(0.05)
			hud.set_blade(true, 0.0)
			var now := hud._status_toast_timer > 0.0 and hud._status_toast_lbl.text.contains("Torwald")
			came += int(now and not here)
			here = now
			stands = stands + 0.05 if now else 0.0
			if stands > 0.4 and cries < 4:
				cries += 1
				hud.show_shout("Orin: Help! (%d)" % cries)
				here = false
				stands = 0.0
		_ok(came > 2 and cries == 4 if planted else came == 2 and cries == 2, "TW24 %s" % ("planted, as it was: it comes back after every cry" if planted else "what a cry pushed aside comes back once and no more"), str([came, cries]))
		hud.set_blade(false, 99.0)
		hud.forget_toasts()
		for l: String in ["The gate is shut.", "The bell rings.", "Somebody calls your name."]:
			hud.show_toast(l)
			for _i in 18:
				hud.tick_hud_effects(0.05)
		hud.set_blade(true, 0.1)
		hud.set_blade(false, 99.0)
		p = await _panels(hud)
		_ok(_all(p).contains("gate") == planted and _all(p).contains("bell"), "TW24 %s" % ("planted: what has stood for two seconds comes again" if planted else "what has stood for two seconds does not come again; what has not does"), str(p))
	HudT.planted_comes_back = false
	hud.set_blade(false, 99.0)
	for planted: bool in [false, true]:
		HudT.planted_fourth_lost = planted
		hud.forget_toasts()
		hud.set_blade(false, 99.0)
		hud._status_toast_timer = 0.0
		var saw := "Maelis saw you. The cry reaches Sergeant Pike of the watch, who will come for you."
		var eye := "The eye shows whether you are seen. Shut: by nobody."
		hud.show_toast(saw)
		hud.show_toast(eye, 7.0)
		hud.note_hint(eye)
		hud.show_toast("Sergeant Pike of the watch is asking after you.")
		hud.show_toast("Harl: Thief! Stop, thief!")
		var there := hud._status_toast_lbl.text.contains("Maelis saw you")
		p = await _panels(hud)
		if planted:
			_ok(not there and not _all(p).contains("Maelis saw you"), "TW25 planted, as it was: the line that matters is pushed off for good", str(p))
		else:
			_ok(there and _all(p).contains(eye), "TW25 four lines in one moment: who saw him stays, the hint gives way and comes after", str(p))
	HudT.planted_fourth_lost = false
	for case: String in ["at once", "later", "planted"]:
		HudT.planted_long_ago = case == "planted"
		var minute := [100]
		hud.world_clock = func() -> int: return minute[0]
		hud.forget_toasts()
		hud.show_toast("You go down into the barrow.")
		hud.tick_hud_effects(0.3)
		hud.show_alone("You have come to the hill.", 3.0)         # it stands to itself; the first steps back
		if case != "at once":
			minute[0] = 117
		var seen := []
		for _i in 60:
			hud.tick_hud_effects(0.25)
			if hud._status_toast_timer > 0.0 and not seen.has(hud._status_toast_lbl.text):
				seen.append(hud._status_toast_lbl.text)
		var again := seen.any(func(l: String) -> bool: return l.contains("go down"))
		_ok(again == (case != "later"), "TW26 a line that had to step back, %s: %s" % [case, "it is told" if case != "later" else "seventeen minutes of the clock on it is no news"], str(seen))
	HudT.planted_long_ago = false
	hud.world_clock = Callable()
	for planted: bool in [true, false]:
		HudT.planted_reads_on = planted
		hud.set_blade(false, 99.0)
		hud.forget_toasts()
		hud.show_toast_while("The gate stands open.", func() -> bool: return false)
		hud.show_toast(long)
		hud.show_shout("Orin: Guards!")
		hud.show_toast_now("You wait 1 h. It is 19:01.")
		for _i in 10:
			hud.tick_hud_effects(0.05)
		hud.set_blade(true, 0.05)
		var gone: bool = hud._status_toast_timer <= 0.0 and not hud._status_toast_panel.visible
		for i in 200:                                        # ten seconds of blows; what happens in them is told beside them
			hud.set_blade(true, 0.05)
			if i == 20:
				hud.show_toast("He falls.")
			gone = gone and not (hud._status_toast_timer > 0.0 and hud._status_toast_lbl.text.contains(long))
			hud.tick_hud_effects(0.05)
		hud.set_blade(false, 99.0)
		p = await _panels(hud)
		if planted:
			_ok(not gone, "TW27 planted, as it was: a notice stays there while he is struck", str(p))
		else:
			_ok(gone and p.size() == 1 and String(p[0][0]) == long, "TW27 it goes with the first blow and comes whole after the last; the cry, the hour and what is no longer so do not", str(p))
	hud.forget_toasts()
	hud.show_toast("The mill is shut.")
	for _i in 50:
		hud.tick_hud_effects(0.05)
	hud.set_blade(true, 0.05)
	hud.set_blade(false, 99.0)
	_ok(hud._status_toast_timer <= 0.0, "TW27 what he has read does not come again", hud._status_toast_lbl.text)
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_good, _good + _bad, _bad])
	hud.free()
	quit(0 if _bad == 0 else 1)


## A lord's fight as DungeonBestiary tells it: the story's lines, and between them his blows, each with its sign (notice_sign, then the
## same line by notice). When is a sign seen after its move began, and how long after the move ended?
func _signs(hud: HudT) -> void:
	const LANDS := 1.1
	const BLOWS := ["He draws both fists back", "He lowers his head: he will charge", "He draws both fists back", "Grit runs out of the roof"]
	const TELLS := ["The hall shakes.", "A pillar has come down between you and him, and half the roof with it.", "He is hurt, and he knows it now.", "Something has fallen out of the wall behind him."]
	for planted: bool in [false, true]:
		HudT.planted_sign_waits = planted
		hud.toasts_anew()
		hud._status_toast_timer = 0.0
		hud.set_blade(false, 99.0)
		hud.set_blade(true, 0.05)
		var late: Array[float] = []            # per blow, INF for a sign never seen in its time
		var after := 0.0                       # the longest a sign stood after its blow had landed
		var told := {}
		for i in BLOWS.size() * 60:
			var blow := i / 60
			var t := (i % 60) * 0.05
			if i % 60 == 0:
				late.append(INF)
				hud.show_toast(TELLS[blow])
				hud.show_sign(BLOWS[blow], LANDS)
				hud.show_toast(BLOWS[blow])
			var said := hud._status_toast_lbl.text if hud._status_toast_timer > 0.0 else ""
			if said.contains(BLOWS[blow]) and t < LANDS:
				late[blow] = minf(late[blow], t)
			elif BLOWS.any(func(b: String) -> bool: return said.contains(b)):
				after = maxf(after, t - LANDS)
			for l: String in TELLS:
				if said.contains(l):
					told[l] = true
			hud.set_blade(true, 0.05)
			hud.tick_hud_effects(0.05)
		for p: Array in await _panels(hud):
			for l: String in TELLS:
				if String(p[0]).contains(l):
					told[l] = true
		if planted:
			_ok(late.max() > 0.5 or after > 0.5, "TW16 planted, a notice like any other: a sign comes late or stands too long", str([late, after]))
		else:
			_ok(late.max() <= 0.5 and after <= 0.051, "TW13 each sign is there within half a second of its move and not after it", str([late, after]))
			_ok(told.size() == TELLS.size(), "TW14 what it pushed aside is told after it", str(told.keys()))
	HudT.planted_sign_waits = false
	hud.toasts_anew()
	hud._status_toast_timer = 0.0
	hud.show_sign(BLOWS[0], 2.0)
	hud.tick_hud_effects(0.05)
	hud.drop_toast(BLOWS[0], true)
	hud.tick_hud_effects(0.05)
	_ok(hud._status_toast_timer <= 0.0 or not hud._status_toast_lbl.text.contains(BLOWS[0]), "TW15 taken back with its blow it goes at once", hud._status_toast_lbl.text)

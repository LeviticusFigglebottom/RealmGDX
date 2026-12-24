extends SceneTree
## QA play audit, player 1: the FIRST-TIMER who reads nothing. New Journey with the wizard's defaults (LifeJourney:
## Old Empire, seed 11, the market-craft background; needs and crafting at New Journey's defaults), then by keys only:
## walks about town, stops wherever the HUD shows a prompt, presses E, presses the first button on any card, and
## pokes the panel keys (I, J, M, K, F1, L). Samples at 1, 5 and 30 hours of game time (the 30 hours compressed by
## sleeping at the Flagon as the player found out how). Timeline printed; JSON to user://qa_play_firsttimer.json.
##
## Run: godot --headless --path game --script res://tests/qa/qa_play_firsttimer.gd   (about 15 min)

const QP := preload("res://tests/qa/qa_play_lib.gd")

## Where an aimless walker drifts in Belorgard: out from the arrival spot round the town (PHOTOS.md coordinates).
const TOWN := [Vector3(-8.5, 0, 6.5), Vector3(-6, 0, -18), Vector3(6.5, 0, -20.5), Vector3(-20, 0, -14),
	Vector3(-22, 0, 9), Vector3(21.75, 0, 18), Vector3(31, 0, 12), Vector3(29, 0, -11.75), Vector3(0, 0, -40),
	Vector3(-40, 0, -5), Vector3(45, 0, 20), Vector3(10, 0, 30)]


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	var p := QP.new(self, "firsttimer")
	var wall := Time.get_ticks_msec()
	if not await p.boot(false):
		quit(1)
		return
	print("== FIRST-TIMER: boot %.0f s" % ((Time.get_ticks_msec() - wall) / 1000.0))
	p.log_row("arrive (New Journey, defaults)", "toasts so far %d: %s" % [p.toasts.size(), str(p.toasts)])
	p.doing = "standing at the arrival spot, reading nothing"
	await p.idle(4.0)
	p.log_row("stand 4 s at arrival", "prompt '%s'" % p.hud_prompt())
	# The journal's first line says "Reach the door of the Sunken Flagon": walk to its forecourt and press E there.
	p.doing = "to the Flagon's door (the first quest)"
	var via := await p.go(Vector3(-22, 0, -14.4), 2.0)
	p.log_row("at the Flagon forecourt", "HUD '%s', pick '%s'" % [p.hud_prompt(), p.v.interact_prompt()], via)
	await p.use_prompt(QP.first_choice, "(the quest's door)", 2)
	# Hour 1: drift round town pressing E on every prompt; at about 20 minutes try the panel keys.
	await p.roam(TOWN.slice(0, 4), 20, QP.first_choice, 40.0)
	for k: String in ["I", "J", "M", "K", "F1", "L"]:
		await p.peek_panel(k)
	await p.key("F1")       # F1 toggles the help: press again to hide it
	await p.roam(TOWN, 60, QP.first_choice, 80.0)
	p.log_row("SAMPLE 1h", "played %d min" % p.played_min())
	var s1 := p.summary().duplicate(true)
	s1.erase("rows")
	# Hours 1-5: keep drifting further out.
	await p.roam(TOWN, 300, QP.first_choice, 330.0)
	p.log_row("SAMPLE 5h", "played %d min" % p.played_min())
	# Hours 5-30: days of the same; when a day's drift is done (or it is night), sleep at the Flagon.
	var guard := 0
	while p.played_min() < 1800 and guard < 8:
		guard += 1
		var m := posmod(p.tick(), 1440)
		if m >= 20 * 60 or m < 6 * 60:
			await p.sleep_flagon("(night)")
		else:
			await p.roam(TOWN, mini(1800, p.played_min() + 120), QP.first_choice, 150.0)
			await p.sleep_flagon("(day: nothing left to do)")
	p.log_row("SAMPLE 30h", "played %d min" % p.played_min())
	await p.key("F5")
	await p.frames(5)
	p.log_row("quick save F5", "")
	p.print_bins()
	print("  toast repeats: " + str(p.summary().toast_repeats))
	print("  prompts seen: " + str(p.prompts_seen))
	print("  keys: " + str(p.keys_used) + " panels: " + str(p.panels_seen) + " how: " + str(p.how))
	print("  errors %d: %s" % [p.trap.count, str(p.trap.lines)])
	print("  wall %.0f s" % ((Time.get_ticks_msec() - wall) / 1000.0))
	p.write_json()
	await p.finish()
	quit(0)

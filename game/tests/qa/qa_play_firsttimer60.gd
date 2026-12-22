extends SceneTree
## QA play audit, round 2: the FIRST-TIMER's first 60 game minutes only, as qa_play_firsttimer.gd plays them
## (defaults, reads nothing, E on every prompt, the first button on every card, the panel keys at about 20 minutes),
## then the counts per ten minutes and the first 20 toasts and the first 20 prompts in the order the HUD showed them.
##
## Run: [QA_BLIND_E=1] godot --headless --path game --script res://tests/qa/qa_play_firsttimer60.gd   (about 5 min)

const QP := preload("res://tests/qa/qa_play_lib.gd")
const FT := preload("res://tests/qa/qa_play_firsttimer.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	var p := QP.new(self, "firsttimer60")
	var wall := Time.get_ticks_msec()
	if not await p.boot(false):
		quit(1)
		return
	p.log_row("arrive (New Journey, defaults)", "toasts so far %d" % p.toasts.size())
	p.doing = "standing at the arrival spot, reading nothing"
	await p.idle(4.0)
	p.log_row("stand 4 s at arrival", "prompt '%s'" % p.hud_prompt())
	p.doing = "to the Flagon's door (the first quest)"
	var via := await p.go(Vector3(-22, 0, -14.4), 2.0)
	p.log_row("at the Flagon forecourt", "HUD '%s', pick '%s'" % [p.hud_prompt(), p.v.interact_prompt()], via)
	# Run A (QA_BLIND_E=1): E at the door even with no prompt on screen, as the journal's objective invites; the
	# default run B presses E only under a prompt, so the hour is not slept through.
	if p.hud_prompt() != "" or OS.get_environment("QA_BLIND_E") == "1":
		await p.use_prompt(QP.first_choice, "(the quest's door)", 2)
	else:
		p.log_row("no prompt at the quest's door: E not pressed (run B)", "legacy fallback here: '%s'" % String(p.v.legacy_key_action(p.v.player_actor.global_position)))
	await p.roam(FT.TOWN.slice(0, 4), 20, QP.first_choice, 40.0)
	for k: String in ["I", "J", "M", "K", "F1", "L"]:
		await p.peek_panel(k)
	await p.key("F1")
	await p.roam(FT.TOWN, 60, QP.first_choice, 120.0)
	p.log_row("SAMPLE 1h", "played %d min" % p.played_min())
	p.print_bins()
	print("  FIRST 20 TOASTS:")
	for i in mini(20, p.toasts.size()):
		var t: Dictionary = p.toasts[i]
		print("   T%02d [%s +%dm] %s" % [i + 1, String(t.at), int(t.played), String(t.text)])
	print("  FIRST 20 PROMPTS:")
	for i in mini(20, p.prompt_log.size()):
		var t: Dictionary = p.prompt_log[i]
		print("   P%02d [%s +%dm] %s" % [i + 1, String(t.at), int(t.played), String(t.text)])
	print("  toasts in 60 min %d, prompts %d, panels %s, new words %d" % [p.toasts.size(), p.prompt_log.size(), str(p.panels_seen), p.terms_seen.size()])
	print("  keys: " + str(p.keys_used) + " how: " + str(p.how))
	print("  errors %d warn %d: %s" % [p.trap.count, p.trap.warn, str(p.trap.lines)])
	print("  wall %.0f s" % ((Time.get_ticks_msec() - wall) / 1000.0))
	p.write_json()
	await p.finish()
	quit(0)

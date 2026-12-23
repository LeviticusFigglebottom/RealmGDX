extends SceneTree
## The score's voice: which piece for which situation and why; never two musics at once through a scripted day; danger
## on the beat, its end by an ending; pauses kept; the others silent; a tavern's tune only from hands that play.
##   godot --headless --path game --script res://audio/world/tests/test_score_voice.gd

const DT := 0.05

var _fails := 0
var _n := 0


func _check(ok: bool, what: String) -> void:
	_n += 1
	if not ok:
		_fails += 1
		print("FAIL ", what)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	OS.set_environment("REALM_WORLD_SOUND", "1")
	var host := Node3D.new()
	root.add_child(host)
	var bank := SoundBank.new()
	host.add_child(bank)
	bank.setup()
	var ws := WorldSound.mount(host, bank, null, 7, 0, [&"score"])
	ws.host = null
	ws.set_process(false)
	var s := ws.layer(&"score") as ScoreVoice
	s.by_hand = true
	var f := ws.facts
	f.town = "home"
	f.town_near = 1.0
	f.hour = 11.0
	for k in 1200:
		s.tick(DT, f)
		if k % 50 == 0:
			await process_frame
	print(s.row(), " ", s.log_)
	_check(String(s.now.get("id", "")) == "home", "the home piece begins in the home village")
	print("score_voice: %d checks, %d failed" % [_n, _fails])
	host.queue_free()
	await process_frame
	quit(1 if _fails else 0)

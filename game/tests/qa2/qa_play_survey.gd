extends SceneTree
## QA play 2: boots New Journey with a way to begin (QA_WAY, default trade) and prints every use point in town.
const QP := preload("res://tests/qa2/qa_play_common.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	var way := OS.get_environment("QA_WAY") if OS.get_environment("QA_WAY") != "" else "trade"
	var p := QP.new(self, "survey_" + way)
	var b: Dictionary = await p.boot(way)
	if not bool(b.get("ok", false)):
		print("BOOT FAILED " + str(b))
		quit(1)
		return
	await p.frames(60)
	await p.survey("arrival")
	if OS.get_environment("QA_TOUR") != "":
		var ids: Array = p.points.keys()
		ids.sort()
		for id: String in ids:
			await p.visit([id], [], id)
	await p.finish({})
	quit(0)

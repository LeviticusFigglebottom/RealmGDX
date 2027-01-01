extends SceneTree
## QA playtest 2: riding Bramble up to the barrow's arch from four sides, W held; where she stops and against what; and
## what the screen's own prompt label says in the saddle and beside her.
const PT := preload("res://tests/qa/pt2/pt_lib.gd")
var p: PT


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func labels(word: String) -> Array:
	return root.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return l.is_visible_in_tree() and l.text.containsn(word)).map(func(l: Label) -> String: return l.text) \
		+ root.find_children("*", "RichTextLabel", true, false).filter(func(l: RichTextLabel) -> bool: return l.is_visible_in_tree() and l.get_parsed_text().containsn(word)).map(func(l: RichTextLabel) -> String: return l.get_parsed_text())


func _run() -> void:
	p = PT.new(self, "archride")
	if not await p.boot_clicks("", 11):
		quit(1)
		return
	var m := ValleyMounts.of(p.v)
	m.grant_horse(0, "bramble", "earned")
	m.saddle_horse(0)
	await p.idle(1.0)
	var bp: Vector3 = p.v.world.barrow_pos
	for from: Vector3 in [Vector3(1, 0, 101), Vector3(-39, 0, 150), Vector3(-29, 0, 118), Vector3(-14, 0, 112)]:
		await p.teleport(from)                       # HARNESS: set down there with her beside him
		m.body(0).place(p.v.player_actor.global_position + Vector3(1.5, 0, 0), 0.0)
		await p.idle(1.5)
		print("[arch] beside her: the screen says %s" % str(labels("Bramble")))
		await p.key("E")
		await p.idle(2.0)
		print("[arch] mounted %s: the screen says %s" % [str(m.is_mounted(0)), str(labels("Dismount"))])
		var left := await p.walk_keys(bp, 3.0, 25.0, true)
		var at := p.v.player_actor.global_position
		print("[arch] from %s toward %s: %.1f m short at %s; in the way: %s" % [str(from), str(bp), left, str(at), p._what_blocks(bp)])
		await p.key("E")
		await p.idle(1.5)
		if m.is_mounted(0):
			print("[arch] cannot get down there: %s" % str(m.dismount(0, true)))
		await p.idle(0.5)
	print("errors %d %s" % [p.trap.count, str(p.trap.lines)])
	quit(0)

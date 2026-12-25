extends SceneTree
## The web view this package ships is a stand-in (docs/SPEC.md: no web renderer beside the game; SPEC_LEDGER A132): it has
## the whole interface, says that it is not available, and nothing asked of it does anything.
##   WV1  the class is there, can be made and put on a screen, and is_available() is false, before and after a page is asked for
##   WV2  no page ever gets ready, no script answers, no layout comes back; what is set on it is kept
##   WV3  PLANTED FAULT: a view that claims to be available is caught by WV1's own look
##   godot --headless --path game --script res://tests/ui/test_web_view_stub.gd   (exit = failures)

var _p := 0
var _f := 0


class Claims extends Control:
	func is_available() -> bool:
		return true
	func is_page_ready() -> bool:
		return false


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String, detail := "") -> void:
	print("  [%s] [%s] %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])
	_p += int(ok)
	_f += int(not ok)


func _away(view: Object) -> bool:
	return view.has_method(&"is_available") and not bool(view.call(&"is_available")) and not bool(view.call(&"is_page_ready"))


func _run() -> void:
	var there := ClassDB.class_exists(&"WebView") and ClassDB.can_instantiate(&"WebView")
	_ok("WV1", there, "the class is registered")
	if not there:
		quit(1)
		return
	var web: Control = ClassDB.instantiate(&"WebView")
	var ready_n: Array[int] = [0]
	Signal(web, &"page_ready").connect(func() -> void: ready_n[0] += 1)
	_ok("WV1", _away(web), "made: not available")
	root.add_child(web)
	web.set(&"url", "res://ui/slice_hud.html")
	web.call(&"load_html", "<p>words</p>", "res://")
	web.call(&"reload")
	for _i in 20:
		await process_frame
	_ok("WV1", _away(web), "on a screen, with a page asked for: still not available")
	_ok("WV2", ready_n[0] == 0 and String(web.call(&"eval_js", "1 + 1")) == "" and (web.call(&"query_layout") as Array).is_empty(), "no page, no script, no layout", "%d pages" % ready_n[0])
	_ok("WV2", String(web.get(&"url")) == "res://ui/slice_hud.html", "what is set on it is kept")
	web.free()
	var liar := Claims.new()
	_ok("WV3", not _away(liar), "PLANTED: a view that claims to be available is caught")
	liar.free()
	print("WEB VIEW STUB: %d passed, %d failed" % [_p, _f])
	quit(_f)

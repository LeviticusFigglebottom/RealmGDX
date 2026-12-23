extends SceneTree
## Where captions stand, against the hero and the foe he faces as the third-person camera shows them (PlayerController's
## own profiles and boom), at 16:9 and 21:9 and at every size of text.
##   SOUND   a sound's caption covers no part of either: standing, locked on, bow drawn, the wheel at its nearest
##   SPEECH  a spoken line stays in the centre and covers neither above the knee, standing and locked on, at the usual
##           boom. His shins and knees are behind it (the view looks 0.1 rad up, his feet stand at the screen's lower edge); with
##           the wheel at its nearest or the bow drawn his body fills the lower middle: those are printed, not held.
##   CARD    a sound's caption stands on the onboarding card while one is up, and on the bars again after it
##   godot --headless --path game --script res://audio/tests/test_caption_places.gd

const Layout := preload("res://ui/kit/hud_layout.gd")
const PC := preload("res://actors/player/player_controller.gd")
const WINDOWS: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(2560, 1080), Vector2i(1280, 720)]
const SIZES: Array[float] = [1.0, 1.25, 1.75]
const SOUNDS: Array[String] = ["[Hens cluck]", "[Rain patters against the roof]", "[The siege bell: three strokes and a rest, far off to the north]"]
const LINE := "Keep your steel sheathed in the square, stranger, or the watch will have a word with you before the bell."
const KNEE_M := 0.56                      # just over the knee: the highest a line in the centre reaches is 0.54 m, locked on and looking up
const HALF_W := 0.28                       # half a body with its arms, at the hero's scale
const TALL := 1.70

var _fails := 0
var _n := 0


func _check(ok: bool, what: String) -> void:
	_n += 1
	if not ok:
		_fails += 1
		print("FAIL ", what)


func _initialize() -> void:
	_run.call_deferred()


## The lens as PlayerController sets it: it hangs on a boom from the pivot and looks a little up of it.
static func _lens(cam: Camera3D, profile: StringName, boom: float, pitch: float) -> void:
	var p: Dictionary = PC.TP_PROFILES[profile]
	var b := Basis(Vector3.RIGHT, -pitch)
	cam.fov = PC.TP_FOV + float(p["fov_add"])
	cam.position = Vector3(0, float(p["pivot"]), 0) + b * Vector3(float(p["shoulder"]), 0, boom)
	cam.basis = b * Basis(Vector3.RIGHT, float(p["look_above"]))


## The screen boxes of somebody who stands at `at`, from `from_m` above his feet, a slice of 5 cm each: near the lens he is
## wider below than above, and one box round all of him would be wider than he is. Empty when he is not on the screen.
static func _body(cam: Camera3D, at: Vector3, from_m: float, size: Vector2) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var y := from_m
	while y < TALL:
		var r := Rect2()
		for x: float in [-HALF_W, HALF_W]:
			for h: float in [y, minf(y + 0.05, TALL)]:
				var w := at + Vector3(x, h, 0)
				if cam.is_position_behind(w):
					return []
				var p := cam.unproject_position(w)
				r = Rect2(p, Vector2(0.01, 0.01)) if r.size == Vector2.ZERO else r.expand(p)
		r = r.intersection(Rect2(Vector2.ZERO, size))
		if r.size.x > 0.0 and r.size.y > 0.0:
			out.append(r)
		y += 0.05
	return out


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	# A line too long for the strip breaks where a sentence ends; one with no such end at a word.
	var long := "Meet it: a blow like that can be turned. The Vault Warden raises the halberd straight up over his crest."
	var font := ThemeDB.fallback_font
	var room := font.get_string_size(long, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x * 0.82
	var pages := CaptionStrip.split_to_fit(long, font, 16, room)
	var run_on := CaptionStrip.split_to_fit(long.replace(". ", ", "), font, 16, room)
	_check(pages.size() == 2 and pages[0].ends_with("turned.") and pages[1].begins_with("The Vault"), "a long line breaks at its sentence's end: %s" % [pages])
	_check(run_on.size() == 2 and run_on[0].ends_with("…"), "one with no such end breaks at a word: %s" % [run_on])
	for win: Vector2i in WINDOWS:
		var canvas := Vector2(900.0 * win.x / win.y, 900.0).round()
		var vp := SubViewport.new()
		vp.size = Vector2i(canvas)
		root.add_child(vp)
		var cam := Camera3D.new()
		vp.add_child(cam)
		cam.current = true
		var layer := CanvasLayer.new()
		vp.add_child(layer)
		var strip := CaptionStrip.new()
		layer.add_child(strip)
		await _frames(2)
		for ts: float in SIZES:
			strip.text_scale = ts
			strip._refresh_theme()
			var tag := "%dx%d text %.2f" % [win.x, win.y, ts]
			for words: String in SOUNDS:
				strip.clear_captions()
				strip.push_caption(&"hen_cluck", words, SoundBank.BUS_SFX)
				await _frames(2)
				strip._layout()
				await _frames(1)
				var r := strip.panel_rect()
				var bars := Layout.region(Layout.VITALS, canvas)
				_check(r.end.y <= bars.position.y and r.position.x >= bars.position.x - 1.0 and r.end.x <= bars.position.x + Layout.SOUND_W + 1.0 and r.size.y < 220.0,
					"%s: '%s' lower left, on the bars: %s" % [tag, words, r])
				_check(strip._line_lbl.get_visible_line_count() >= strip._line_lbl.get_line_count(), "%s: '%s' is read whole" % [tag, words])
				var hit := _covered(cam, r, 0.0, canvas, [[&"explore", 4.0], [&"explore", 2.0], [&"explore", 4.5], [&"locked", 4.0], [&"tight", 2.0], [&"aim", 2.4]])
				_check(hit.is_empty(), "%s: '%s' at %s stands on %s" % [tag, words, r, hit])
			strip.clear_captions()
			strip.push_caption(&"dlg_guard", LINE, SoundBank.BUS_VOICE, "Watchman Harl", true)
			await _frames(2)
			var s := strip.panel_rect()
			_check(absf(s.get_center().x - canvas.x * 0.5) < 2.0 and s.position.y > 600.0, "%s: a spoken line stays in the centre: %s" % [tag, s])
			var on := _covered(cam, s, KNEE_M, canvas, [[&"explore", 4.0], [&"locked", 4.0]])
			_check(on.is_empty(), "%s: the spoken line stands on %s" % [tag, on])
			if ts == 1.0:
				print("  %s: a spoken line still crosses %s" % [tag, _covered(cam, s, KNEE_M, canvas, [[&"explore", 2.0], [&"aim", 2.4]])])
			# Planted: the sound where it was, in the centre, with the wheel in.
			var old := Rect2(canvas.x * 0.5 - 90.0, s.position.y, 180.0, s.size.y)
			_check(not _covered(cam, old, 0.0, canvas, [[&"explore", 2.0]]).is_empty() and not _covered(cam, old, 0.0, canvas, [[&"explore", 4.0]]).is_empty(), "%s: planted: in the centre it is on his back" % tag)
		strip.text_scale = 1.0
		strip._refresh_theme()
		var card := PanelContainer.new()
		layer.add_child(card)
		var on_card := Layout.region(Layout.ONBOARDING, canvas)
		card.position = Vector2(on_card.position.x, on_card.end.y - 180.0)
		card.size = Vector2(on_card.size.x, 180.0)
		Layout.deepen(card)
		strip.clear_captions()
		strip.push_caption(&"hen_cluck", SOUNDS[1], SoundBank.BUS_SFX)
		await _frames(2)
		strip._layout()
		_check(not strip.panel_rect().intersects(card.get_global_rect()) and strip.panel_rect().end.y < card.position.y, "a card is up: the sound stands on it: %s over %s" % [strip.panel_rect(), card.get_global_rect()])
		_check(int(Layout.audit_canvas(layer, canvas)["overlaps"]) == 0, "no overlap: %s" % [Layout.audit_canvas(layer, canvas)["pairs"]])
		card.visible = false
		strip._layout()
		_check(strip.panel_rect().end.y > card.position.y, "and comes down again")
		vp.queue_free()
		await _frames(1)
	print("caption_places: %d checks, %d failed" % [_n, _fails])
	quit(1 if _fails else 0)


## Whom `r` covers in these poses, the lens level, a little up and well down: ["the hero (locked 4.0 m, 0.2 rad)", ...].
static func _covered(cam: Camera3D, r: Rect2, from_m: float, canvas: Vector2, poses: Array) -> Array[String]:
	var out: Array[String] = []
	for pose: Array in poses:
		for pitch: float in [-0.12, 0.0, 0.15, 0.4]:
			_lens(cam, pose[0], pose[1], pitch)
			var who := {"the hero": Vector3.ZERO}
			for d: float in [1.2, 2.0, 4.0]:
				# The foe he faces is before him; locked on, the lens turns to have him in the middle.
				who["the foe %.1f m off" % d] = Vector3(float((PC.TP_PROFILES[pose[0]] as Dictionary)["shoulder"]) * 0.8, 0, -d)
			for n: String in who:
				if _body(cam, who[n], from_m, canvas).any(func(b: Rect2) -> bool: return b.intersects(r)):
					out.append("%s (%s %.1f m, %.2f rad)" % [n, pose[0], pose[1], pitch])
	return out

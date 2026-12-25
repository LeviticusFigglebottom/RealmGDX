class_name LeaveQuestion
extends VBoxContainer
## "Return to Title" and "Quit to Desktop" ask before play is lost (QA AUDIT_PLAYTEST_2): Save and leave / Leave / Stay.
## One question for every pause menu (the valley's, the vault's, the Flagon's): the menu builds it with its own buttons, puts
## it in the place of its button list while it asks, and gets that list back on Stay or the back key.
##
##   q.build(make_button)                 # make_button(text, node_name, callback, primary) -> Button, the menu's own
##   if not q.ask(scene, view, leave): leave.call()
##
## The scene answers: `unsaved_play_s()` seconds of play since the journey was last written or opened, `save_before_leaving()`
## {ok}, and, where the place keeps no save, `keeps_no_save()` true (then there is no "Save and leave").

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const NOTHING_LOST_S := 2.0          # just saved, or just opened: nothing to ask

var save_btn: Button
var leave_btn: Button
var stay_btn: Button
var words: Label
var _scene: Object = null
var _view: Control = null
var _leave := Callable()
var _asked_from: Control = null      # the button that asked: the focus goes back to it on Stay


func _init() -> void:
	name = "LeaveQuestion"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	visible = false


func build(make: Callable) -> void:
	words = Label.new()
	words.name = "LeaveWords"
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(words)
	save_btn = make.call("Save and leave", "SaveAndLeaveButton", _on_save, true)
	leave_btn = make.call("Leave", "LeaveButton", _on_leave, false)
	stay_btn = make.call("Stay", "StayButton", stay, false)
	for b: Button in [save_btn, leave_btn, stay_btn]:
		add_child(b)


## Puts the question in the place of `view`, or returns false when nothing would be lost: then the menu leaves at once.
func ask(scene: Object, view: Control, leave: Callable) -> bool:
	if scene == null or not scene.has_method(&"unsaved_play_s"):
		return false
	var played := float(scene.call(&"unsaved_play_s"))
	if played <= NOTHING_LOST_S:
		return false
	_scene = scene
	_view = view
	_leave = leave
	var keeps := not (scene.has_method(&"keeps_no_save") and bool(scene.call(&"keeps_no_save")))
	save_btn.visible = keeps
	words.text = played_words(played) + ScreenWords.w("pause.if_you_leave_now_it_is_gone") if keeps \
		else ScreenWords.w("pause.this_place_keeps_no_save_if_you")
	if not keeps and scene.get("leave_words") is String and String(scene.get("leave_words")) != "":
		words.text = String(scene.get("leave_words"))
	_asked_from = view.get_viewport().gui_get_focus_owner() if view.is_inside_tree() else null
	view.visible = false
	visible = true
	var first := save_btn if keeps else stay_btn
	if first.is_inside_tree():
		first.grab_focus()
	return true


static func played_words(s: float) -> String:
	var m := floori(s / 60.0)
	if m <= 1:
		return ScreenWords.w("pause.the_last_minute_of_play_is_not")
	if m < 60:
		return ScreenWords.w("pause.the_last_minutes_of_play_are", {"m": m})
	var h := floori(m / 60.0)
	return ScreenWords.w("pause.the_last_hour_of_play_and_more") if h == 1 else ScreenWords.w("pause.the_last_hours_of_play_and_more", {"h": h})


func is_asking() -> bool:
	return visible


func stay() -> void:
	if not visible:
		return
	visible = false
	_leave = Callable()
	if _view != null and is_instance_valid(_view):
		_view.visible = true
		# The pressed button is gone with the question: a pad with no focus anywhere could not walk the menu any more.
		if _asked_from != null and is_instance_valid(_asked_from) and _asked_from.is_visible_in_tree():
			_asked_from.grab_focus()
	_asked_from = null


func _on_save() -> void:
	var r: Variant = _scene.call(&"save_before_leaving") if is_instance_valid(_scene) else {}
	if r is Dictionary and bool((r as Dictionary).get("ok", false)):
		_on_leave()
		return
	words.text = ScreenWords.w("pause.the_journey_could_not_be_saved_2")


func _on_leave() -> void:
	var go := _leave
	stay()
	if go.is_valid():
		go.call()

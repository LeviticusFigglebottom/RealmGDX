extends ValleyPauseMenu
## Lane scenes: the valley's gilt arch pause column (Resume, Journal & Map, Settings, Return to Title, Quit) for a
## place that has no valley session, such as the Sunken Vault. The scene hands it a `Host` (below) that answers what
## ValleyPauseMenu asks of a scene; the arch shows the place's own name and line, tarnished for dark places, and
## leaves out Save Journey where the place keeps no save.
## Zero player singletons: one per local slot, held by its scene.

var place_title := ""
var place_status := ""


## What ValleyPauseMenu reads from its `scene`, answered by callables the owning scene supplies.
class Host extends Node:
	var hud: Object = null                 # set_suppressed / is_any_overlay_open / close_all_overlays: this Host
	var player_ctrl: Object = null
	var session: Object = null
	var hud_orchestrator: Object = null
	var input_binder: InputBinder = null
	var prefs_store: ClientPrefsStore = null
	var local_slot := 0
	var _in_dungeon := true
	var on_block := Callable()             # (on: bool): the scene's HUD steps aside while paused
	var on_resume := Callable()            # (recapture: bool): back to the world
	var on_return := Callable()            # back to the title
	var on_back_taken := Callable()        # () -> bool: a panel of the place is open and closes on the back key
	var leave_words := ""                  # what the place says to one who would leave it (LeaveQuestion); "" = the common words

	func _init() -> void:
		name = "PauseHost"
		hud = self

	func is_automated_mode() -> bool:
		return false

	func back_is_taken() -> bool:
		return on_back_taken.is_valid() and bool(on_back_taken.call())

	## A place of its own that writes no save (the vault): leaving it always leaves play behind.
	func unsaved_play_s() -> float:
		return INF if keeps_no_save() else 0.0

	func keeps_no_save() -> bool:
		return on_return.is_valid()

	func can_return_to_menu() -> bool:
		return on_return.is_valid()

	func request_return_to_menu() -> void:
		if on_return.is_valid():
			on_return.call()

	func action_open_realm_hub(page: StringName) -> void:
		if hud_orchestrator != null and is_instance_valid(hud_orchestrator) and hud_orchestrator.has_method(&"open_screen"):
			hud_orchestrator.call(&"open_screen", page)

	func is_any_overlay_open() -> bool:
		return false

	func close_all_overlays() -> void:
		pass

	func set_suppressed(on: bool) -> void:
		if on_block.is_valid():
			on_block.call(on)

	func sync_modal_input_state(recapture: bool) -> void:
		if on_block.is_valid():
			on_block.call(false)
		if on_resume.is_valid():
			on_resume.call(recapture)


## `host` becomes this menu's scene and its child. Call before adding the menu to the tree.
func setup(host: Host, p_title: String, p_status: String, p_dark: bool) -> ValleyPauseMenu:
	scene = host
	place_title = p_title
	place_status = p_status
	dark_place = p_dark
	name = "PauseMenu"
	add_child(host)
	return self


func _ready() -> void:
	super._ready()
	# A place's line is a sentence, not a date: it wraps in the arch (one of the vault's was cut in half at every size).
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	_status.clip_text = false
	_status.custom_minimum_size.x = COLUMN_W - Art.slice("menu_gilt/arch").get_minimum_size().x
	if _btn_save != null and not (scene != null and scene.has_method(&"action_quick_save")):
		_btn_save.visible = false
	refresh()


func refresh() -> void:
	super.refresh()
	if _title == null:
		return
	_title.text = place_title if place_title != "" else DEFAULT_PLACE
	_title.tooltip_text = _title.text
	_status.text = place_status
	_status.tooltip_text = place_status
	_apply_theme()

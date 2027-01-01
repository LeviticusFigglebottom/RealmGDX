class_name SiteDescent
extends Node
## P1 perf: the hold at a site dungeon's door or stair. A level is built on a worker and assembled a little a frame while
## the player walks up to it (ValleySiteDungeons.prefetch, advance), so going through is one short step. A player who gets
## there first waits here instead of in a frozen frame: the loading card comes up, the level is finished behind it at a
## larger share of the frame, then `job` (the door itself) runs and the card goes.
##
## One at a time a host; asking again while one waits does nothing. With the level standing by, `job` runs at once.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const NODE_NAME := "SiteDescent"
const LoadingVeilT := preload("res://ui/loading_veil.gd")
## A wait shorter than this shows no card (it would only flash).
const CARD_AFTER_MS := 180
const BUDGET_US := 8000
const LINE := "valley.site_descent.first_step"          # a key of the string table

var _host: Node = null
var _slot := 0
var _level := -1
var _title := ""
var _job := Callable()
var _since := 0
var _veil: CanvasLayer = null
var _books := false                # what is written when a lord falls is still to be opened
var _shown := 0                    # frames since the card was raised
## Tests only: the books are opened in the frame he falls, as before.
static var planted_books_late := false


## Runs `job` once slot `slot`'s level `level` (-1: as it stands) can be gone into without a wait.
static func go(host: Node, slot: int, level: int, title: String, job: Callable) -> void:
	if is_waiting(host):
		return
	var w: Variant = host.get(&"world")
	var sd: ValleySiteDungeons = null
	if w is ValleyWorld and slot > 0 and (w as ValleyWorld).prefetch_site_dungeon(slot):
		sd = (w as ValleyWorld).site_dungeons
	var books := not _books_open(host, sd, slot, level)
	if sd == null or not host.is_inside_tree() or not sd.prefetch(slot, level) or (sd.is_ready(slot, level) and not books):
		job.call()
		return
	var d := SiteDescent.new()
	d.name = NODE_NAME
	d._host = host
	d._slot = slot
	d._level = level
	d._title = title
	d._job = job
	d._since = Time.get_ticks_msec() - (CARD_AFTER_MS if books else 0)      # (with the card at once: that one step is long)
	d._books = books
	host.add_child(d)


## Behind the stair to a lord who still lives the world's books are opened, once in a journey's sitting: the codex and the roll of the slain lords
## are made when somebody first asks for them, and that was the very frame in which he fell (1.0 s here alone, 1.8 to 1.9 s in play).
static func _books_open(host: Node, sd: ValleySiteDungeons, slot: int, level: int) -> bool:
	var se: Variant = host.get(&"session")
	if planted_books_late or sd == null or not se is ValleySession or ((se as ValleySession).codex != null and (se as ValleySession).boss_sim != null):
		return true
	var site := sd.site_for_slot(slot)
	var lord: Dictionary = ((site.get("plan", {}) as Dictionary).get("mission", {}) as Dictionary).get("boss", {})
	if lord.is_empty() or int(lord.get("level", 0)) != maxi(level, 0):
		return true
	var save := SiteDungeonSave.of(se)
	return save == null or int(save.site_state(String(site.site_id)).get("boss_slain", 0)) != 0 or save.boss_settled(String(site.site_id))


static func is_waiting(host: Node) -> bool:
	return host.has_node(NodePath(NODE_NAME))


## A journey is loaded while he waits at the door: nobody goes through it any more. (The job ran on in the loaded journey, and whoever had been
## set down in a hall or on a road stood at the mouth's stair a moment later.)
static func drop(host: Node) -> void:
	var d := host.get_node_or_null(NodePath(NODE_NAME)) as SiteDescent
	if d != null and not planted_kept:
		d._job = Callable()
		d._finish()


static var planted_kept := false       # tests only: it runs on, as before


func _process(_dt: float) -> void:
	var w: Variant = _host.get(&"world")
	var sd: ValleySiteDungeons = (w as ValleyWorld).site_dungeons if w is ValleyWorld else null
	if sd == null:                                # the world went while they waited
		_finish()
		return
	if _veil == null and Time.get_ticks_msec() - _since >= CARD_AFTER_MS:
		_raise()
	sd.prefetch(_slot, _level)                    # still wanted (a pack that fell since asks for it afresh)
	sd.advance(BUDGET_US)
	if not sd.is_ready(_slot, _level):
		return
	if _books:
		_shown += 1
		if _shown <= 2:                            # (the card is drawn first)
			return
		_books = false
		var se: Object = _host.get(&"session")
		var who := int(_host.get(&"local_slot"))
		se.call(&"ensure_codex", who)
		se.call(&"ensure_boss_sim", who)
		return
	_job.call()
	_finish()


## Keys pressed while the hold waits for its card go nowhere: the player is on the stair already.
func _input(event: InputEvent) -> void:
	if _veil == null and not event is InputEventMouseMotion:      # (a pad's buttons too: the load key went through by one)
		get_viewport().set_input_as_handled()


func _raise() -> void:
	var l := FlagonDoor.launcher_of(_host)
	if l != null and l.has_method(&"loading_veil"):
		_veil = l.call(&"loading_veil")
	else:
		_veil = LoadingVeilT.new()
		_host.add_child(_veil)
	_veil.call(&"raise", _title, ScreenWords.w(LINE))


func _finish() -> void:
	set_process(false)
	set_process_input(false)
	name = NODE_NAME + "Done"                     # the next door may open while this card fades
	if _veil != null and is_instance_valid(_veil):
		await _veil.call(&"lower", 3)
		if is_instance_valid(_veil) and _veil.get_parent() == _host:
			_veil.queue_free()
	queue_free()

class_name StoryScene
extends RefCounted
## One quest's scenes on the walked valley, in one hand: somebody has something to say, says it, the talk ends by itself, and the card
## under the compass tells what is new. The words are files (data/quests/talks/<scene>.json, TalkScenes); this holds the four things that
## every quest did for itself. How a quest uses it: docs/DIALOGUE.md, "A quest's scene".
##
##   var st := StoryScene.new(valley, "millrace", self)              # self answers talk_fact and talk_act (TalkScenes.Owner)
##   st.heard.connect(func(scene: String, answered: bool) -> void: ...)
##   st.keep("millrace_ask", may_ask, "ulf_miller", "What ails your wheel?", "millrace_ulf")     # every tick, it writes only a change
##   st.overtaken(["millrace_ulf"])                                  # he has found out by himself: nobody tells him any more
##   StoryScene.tell(valley, "The Dry Wheel", "Ulf says ...", "Look at the weir above the mill.", &"begun")

## A scene of this quest has been opened, once each time, and again at each row he says (`answered`). What he has HEARD counts: a talk
## broken off by Escape has been held all the same.
signal heard(scene: String, answered: bool)

const KINDS: Array[StringName] = [&"begun", &"moved", &"done", &"lost"]

var valley: Node = null
var slot := 0
var owner_id := ""
var _owner: Object = null
var _ts: WeakRef = null
var _kept := {}
var _open := ""


func _init(p_valley: Node, p_owner_id: String, p_owner: Object, p_slot := 0) -> void:
	valley = p_valley
	owner_id = p_owner_id
	_owner = p_owner
	slot = p_slot


## The journey's talks, owned by this quest; null while there is no session. Another journey has other talks: they are taken up anew.
func scenes() -> TalkScenes:
	var se: Variant = valley.get(&"session") if valley != null and is_instance_valid(valley) else null
	var ts := TalkScenes.of(se as Object) if se is Object and se != null else null
	if ts != null and (_ts == null or _ts.get_ref() != ts):
		_ts = weakref(ts)
		fresh()
		ts.own(owner_id, _owner)
		if not ts.row_said.is_connected(_on_row):
			ts.row_said.connect(_on_row)
	return ts


## A save was read into the journey that runs: what stood on anybody's page is written anew.
func fresh() -> void:
	_kept.clear()
	_open = ""


## Call it a few times a second: says once of every scene of this quest that runs with one of `people` that it has been heard.
func tick(people: Array) -> void:
	var ts := scenes()
	var now := ""
	for key: String in people:
		var id := ts.running(slot, key) if ts != null else ""
		if id != "" and String(ts.doc(id).get("owner", "")) == owner_id:
			now = id
			if id != _open:
				heard.emit(id, false)
	_open = now


## `say` stands on this person's usual page while `on`, and opens `scene`.
func keep(id: String, on: bool, person_key: String, say: String, scene: String, node := "start") -> void:
	var ts := scenes()
	if ts == null or _kept.has(id) and bool(_kept[id]) == on:
		return
	_kept[id] = on
	if on:
		ts.keep_row(slot, person_key, id, say, scene, node)
	else:
		ts.drop_row(slot, id)


## These scenes have nothing left to tell him.
func overtaken(ids: Array) -> void:
	var ts := scenes()
	for id: String in ids:
		if ts != null:
			ts.finish(slot, id)


func _on_row(p_slot: int, scene: String, _row: String) -> void:
	var ts := scenes()
	if p_slot == slot and ts != null and String(ts.doc(scene).get("owner", "")) == owner_id:
		heard.emit(scene, true)


## The card of a task that begins, moves on, is done or is lost: its name, what is new in plain words, and what he does next. It waits by
## itself until no talk, page or fight has his eyes. Only where nothing else has told him: what somebody has just said to his face needs
## no second telling beyond this one card. False when there is no valley to show it in.
static func tell(p_valley: Node, title: String, paragraph: String, aim := "", kind: StringName = &"moved") -> bool:
	var o := p_valley.get_node_or_null(ValleyOrientation.NODE_NAME) as ValleyOrientation if p_valley != null else null
	if o == null or title.strip_edges() == "" or paragraph.strip_edges() == "" or not kind in KINDS:
		return false
	o.tell_card({"kind": kind, "title": title, "body": paragraph, "aim": aim})
	return true

class_name TalkScenes
extends RefCounted
## A talk that a story owns while it runs. The words are data (data/quests/talks/<scene>.json), the rules of the story are its
## owner's (`own`): talk_fact answers what holds, talk_act does what a row does. While a scene runs its rows are the person's whole
## page (only an arrest goes before it); Escape always leaves, and the scene goes on where it stood at the next talk. A row that
## stays with a person until a task is settled is `keep_row`'s. One rule for every place people are spoken to: the walked valley and
## the country (ResidentTalk) and the Flagon's room (InnTalkScenes); people are named by their resident key.
##
## A scene nobody can go on with (its owner gone, its file gone, no row left to say) is not running: the usual talk comes back.
##
## GameSession subsystem `talk_scenes` (PLYR chunk, per slot): which scenes were begun, where they stand, the rows used, the rows kept.

signal row_said(slot: int, scene: String, row: String)
signal scene_ended(slot: int, scene: String)

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const SUB_NAME := "talk_scenes"
const META := &"talk_scenes"
const SCHEMA_VERSION := 1
const DIR := "quests/talks"
const MOST_ROWS := 6
const PREFIX := "scene:"
const ROW := "scene:row:"
const KEPT := "scene:keep:"
const AGAIN_MIN := 60                    # so long a matter put off keeps the next one back, minutes of the day
const WITHIN_M := 5.0
const OPENS_M := 2.5
const HOWS: Array[String] = ["calls_then_opens", "calls"]
const OPS: Array[String] = ["==", "!=", ">=", "<=", ">", "<"]


## What an owner answers. Extend it, or give any object these two.
class Owner extends RefCounted:
	## What holds: for `when`, `starts_when`, `done_when` and the {words} in a text.
	func talk_fact(_slot: int, _name: StringName, _person_key: String) -> Variant:
		return null

	## Does what a row's `do` names. Not ok: the row stays and `says` is why. `to`: a node to go on at.
	func talk_act(_slot: int, _name: StringName, _person_key: String) -> Dictionary:
		return {"ok": false, "to": "", "says": []}


var _docs: Dictionary = {}               # scene id -> its file
var _read := false
var _owners: Dictionary = {}             # owner id -> WeakRef or the object
var _slots: Dictionary = {}              # slot -> {"scenes": {id: {node, used, seen, over}}, "keep": [{id, who, say, scene, node}]}
var _placed: Dictionary = {}             # slot -> person key -> {name, body (WeakRef), opts}; whoever placed them does so again after a load
var here: TalkFirst = null               # who keeps the visits in the place he is in now
static var planted_one_after_another := false      # tests only: as it was, the next matter opened on the heels of the last
var _heard: Dictionary = {}              # "slot:key" -> {owner, first, at}: whose matter was heard there in this visit
var _session: WeakRef = null
var _serving: Dictionary = {}            # "slot:key" -> [scene, row, service id] while a service's own rows stand in the scene's place


static func register(session: Object) -> TalkScenes:
	if session == null:
		return null
	var cur: TalkScenes = session.get_meta(META) as TalkScenes if session.has_meta(META) else null
	if cur == null:
		cur = TalkScenes.new()
		session.set_meta(META, cur)
	cur._session = weakref(session)
	var gs: Variant = session.get(&"game_session")
	if gs is Object and gs != null and (gs as Object).call(&"get_subsystem", SUB_NAME) != cur:
		(gs as Object).call(&"register_subsystem", SUB_NAME, cur)
	return cur


static func of(session: Object) -> TalkScenes:
	return register(session)


# ------------------------------------------------------------------ for a story

## `owner` answers for the scenes whose file names `owner_id`:
##   talk_fact(slot: int, name: StringName, person_key: String) -> Variant
##   talk_act(slot: int, name: StringName, person_key: String) -> Dictionary   {ok: bool, to: "" or a node, says: Array}
## A RefCounted owner is kept; a Node is not, and its scenes rest when it is freed.
func own(owner_id: String, owner: Object) -> void:
	_owners[owner_id] = owner if owner is RefCounted else weakref(owner)


## Begins (or begins anew, at `node`) a scene. False when it cannot run now.
func begin(slot: int, scene: String, node := "start") -> bool:
	var d := doc(scene)
	if d.is_empty() or not (d["nodes"] as Dictionary).has(node) or _owner(d) == null:
		return false
	var was := _state(slot, scene)
	_of(slot)["scenes"][scene] = {"node": node, "used": was.get("used", []) if not bool(was.get("over", false)) else [], "seen": [], "over": false}
	return not _rows(slot, scene).is_empty()


## The scene that owns this person's rows now, "" for none.
func running(slot: int, person_key: String) -> String:
	var out := ""
	for id: String in _ids(_of(slot)["scenes"]):
		if not bool(_state(slot, id)["over"]) and not _state(slot, id).has("by") and String(doc(id).get("who", "")) == person_key and _live(slot, id) and not _waits(slot, person_key, id):
			if _leads(slot, id):
				return id
			out = id if out == "" else out
	return out


## He goes with a goodbye out of a scene whose file has words for taking it up again (`put_by`): from now on their usual page opens, with
## what they sell and teach, and the scene is one row of it. Without such words the scene goes on at the next talk.
func put_by(slot: int, person_key: String) -> void:
	var id := running(slot, person_key)
	if id != "" and doc(id).has("put_by") and not planted_holds_page:
		_state(slot, id)["by"] = true


static var planted_holds_page := false             # tests only: as it was, the scene had the whole page until he answered it


## The scenes put by with this person that can still be opened.
func _put_by(slot: int, person_key: String) -> Array:
	return _ids(_of(slot)["scenes"]).filter(func(id: String) -> bool:
		return _state(slot, id).has("by") and not bool(_state(slot, id)["over"]) and String(doc(id).get("who", "")) == person_key and _live(slot, id))


## One matter a visit: what another story wants of him through the same person waits until he has been away and come again, or an hour
## has gone by. The next talk is then their usual one. What belongs to the story that was heard goes on, and so does a row he picks.
## A story whose owner answers true to the fact "leads" (the opening line while it runs) goes before every other and never waits.
func _waits(slot: int, person_key: String, scene: String) -> bool:
	var h: Dictionary = _heard.get(_sk(slot, person_key), {})
	if h.is_empty() or planted_one_after_another or String(doc(scene).get("owner", "")) == String(h["owner"]):
		return false
	if _leads(slot, scene):
		return false
	return here != null and (h["first"] as WeakRef).get_ref() == here and here.visiting(person_key) and absi(_minute() - int(h["at"])) < AGAIN_MIN


func _leads(slot: int, scene: String) -> bool:
	return scene != "" and _fact(slot, scene, "leads") == true


func _hear(slot: int, person_key: String, scene: String) -> void:
	_heard[_sk(slot, person_key)] = {"owner": String(doc(scene).get("owner", "")), "first": weakref(here), "at": _minute()}


func _minute() -> int:
	var s: Object = _session.get_ref() as Object if _session != null else null
	return TalkStakes._now(s) if s != null and s.get(&"chronicle") is Object else 0


func finish(slot: int, scene: String) -> void:
	var s := _state(slot, scene)
	if s.is_empty() or bool(s["over"]):
		return
	s["over"] = true
	scene_ended.emit(slot, scene)


## `say` stands first on this person's page until drop_row, and opens `scene` at `node`.
func keep_row(slot: int, person_key: String, id: String, say: String, scene: String, node: String) -> void:
	drop_row(slot, id)
	(_of(slot)["keep"] as Array).append({"id": id, "who": person_key, "say": say, "scene": scene, "node": node})


func drop_row(slot: int, id: String) -> void:
	var all := _of(slot)
	all["keep"] = (all["keep"] as Array).filter(func(r: Dictionary) -> bool: return String(r["id"]) != id)


## Somebody with no row in the town's book, spoken to where `body` stands while a scene is theirs: in the valley, below ground, or in
## the Flagon's room (the body hangs in that scene's tree). `opts`: {reach_m, rig: VoxelRig (a RigActor brings its own), through_door:
## bool (spoken to through wood: no portrait)}.
func place_person(slot: int, person_key: String, name: String, body: Node3D, opts := {}) -> void:
	if not _placed.has(slot):
		_placed[slot] = {}
	_placed[slot][person_key] = {"name": name, "body": weakref(body), "opts": opts}


func remove_person(slot: int, person_key: String) -> void:
	(_placed.get(slot, {}) as Dictionary).erase(person_key)


# ------------------------------------------------------------------ for whoever shows the talk

static func placed_id(person_key: String) -> int:
	return -1 - (person_key.hash() & 0x3FFFFFFF)


func placed(slot: int, person_key: String) -> Dictionary:
	var p: Dictionary = (_placed.get(slot, {}) as Dictionary).get(person_key, {})
	var b := (p["body"] as WeakRef).get_ref() as Node3D if not p.is_empty() else null
	if b == null or not b.is_inside_tree():
		return {}
	var rig: VoxelRig = (p["opts"] as Dictionary).get("rig", null)
	return {"name": p["name"], "body": b, "opts": p["opts"], "rig": rig if rig != null else ((b as RigActor).rig if b is RigActor else null)}


## Who of the placed people `npc` (placed_id) is, "" for nobody.
func placed_key(slot: int, npc: int) -> String:
	for key: String in _placed.get(slot, {}):
		if placed_id(key) == npc:
			return key
	return ""


## Placed people of the scene `within` who have something to say now, as ResidentTalk's candidates.
func placed_candidates(slot: int, within: Node) -> Array:
	var out: Array = []
	for key: String in _placed.get(slot, {}):
		var p := placed(slot, key)
		if not p.is_empty() and within.is_ancestor_of(p["body"]) and speaks(slot, key):
			out.append({"key": key, "name": p["name"], "pos": (p["body"] as Node3D).global_position, "role": "", "age": "adult", "activity": "", "placed": true,
				"reach": float((p["opts"] as Dictionary).get("reach_m", ResidentTalk.TALK_REACH_M))})
	return out


## Whether a talk with this person opens on a scene (one that runs, or one whose time has come), or on a kept row for a placed one.
func speaks(slot: int, person_key: String) -> bool:
	return running(slot, person_key) != "" or _due(slot, person_key) != "" or (not placed(slot, person_key).is_empty() and not kept(slot, person_key).is_empty())


## Who would speak first now, wherever they are: nobody looks round for them while this is empty.
func first_keys(slot: int) -> Dictionary:
	doc("")
	var out := {}
	for id: String in _docs:
		if (_docs[id] as Dictionary).has("speaks_first") and _owner(_docs[id]) != null and not first_words(slot, String(_docs[id]["who"])).is_empty():
			out[String(_docs[id]["who"])] = true
	return out


## How this person speaks first: {scene, call, how, within_m, opens_m}, {} when they do not (or have been heard already).
func first_words(slot: int, person_key: String) -> Dictionary:
	var id := running(slot, person_key)
	if id != "" and not (_state(slot, id)["seen"] as Array).is_empty():
		return {}
	id = _due(slot, person_key) if id == "" else id
	var f: Dictionary = doc(id).get("speaks_first", {}) if id != "" else {}
	if f.is_empty():
		return {}
	var node := String(_state(slot, id).get("node", "start"))
	var says := _said(slot, id, ((doc(id)["nodes"] as Dictionary)[node] as Dictionary).get("says", []))
	var call := _filled(slot, id, String(f.get("call", ""))) if String(f.get("call", "")) != "" else (first_sentence(says[0]) if not says.is_empty() else "")
	return {"scene": id, "call": call, "how": String(f.get("how", HOWS[0])), "within_m": float(f.get("within_m", WITHIN_M)), "opens_m": float(f.get("opens_m", OPENS_M))} if call != "" else {}


## The talk's opening, {} when no scene is theirs.
func open(slot: int, person_key: String, npc: int, pid: int, speaker: String) -> Dictionary:
	_serving.erase(_sk(slot, person_key))
	var id := running(slot, person_key)
	if id != "" and not _leads(slot, id) and _leads(slot, _due(slot, person_key)):
		id = ""                           # what leads goes before a matter he left half done
	if id == "":
		id = _due(slot, person_key)
		if id == "" or not begin(slot, id):
			if placed(slot, person_key).is_empty() or kept(slot, person_key).is_empty():
				return {}
			return {"npc": npc, "player": pid, "speaker": speaker, "lines": [], "closed": false, "outcome": "", "scene": "", "menu": kept(slot, person_key) + [_goodbye()]}
	_hear(slot, person_key, id)
	return _page(slot, person_key, id, npc, pid, speaker, _enter(slot, id))


## His row. {service, then, rows...} when the row asks for a service; `scene_over` when the scene ends with it: the usual menu is the host's;
## where the row was the one that `ends` it, `after` is the page: what the scene still had to sell him, and goodbye. Nobody falls from a
## promise into small talk. A row that `ends` the scene ends it even where its story has nothing to do for it and no word why: else the
## same page would stand there for good.
func choose(slot: int, person_key: String, npc: int, pid: int, speaker: String, choice: String) -> Dictionary:
	_serving.erase(_sk(slot, person_key))
	if choice.begins_with(KEPT):
		var by := choice.trim_prefix(KEPT)
		if _put_by(slot, person_key).has(by):
			_state(slot, by).erase("by")
			_hear(slot, person_key, by)
			return _page(slot, person_key, by, npc, pid, speaker, _enter(slot, by))
		for k: Dictionary in _of(slot)["keep"]:
			if String(k["id"]) == choice.trim_prefix(KEPT) and String(k["who"]) == person_key and begin(slot, String(k["scene"]), String(k["node"])):
				_hear(slot, person_key, String(k["scene"]))
				return _page(slot, person_key, String(k["scene"]), npc, pid, speaker, _enter(slot, String(k["scene"])))
		return _over(npc, pid, speaker, [])
	var id := running(slot, person_key)
	if id == "":
		return _over(npc, pid, speaker, [])
	var row := {}
	for r: Dictionary in _shown(slot, id):
		if String(r["id"]) == choice.trim_prefix(ROW):
			row = r
	if row.is_empty():
		return _page(slot, person_key, id, npc, pid, speaker, [])
	if row.has("service"):
		_serving[_sk(slot, person_key)] = [id, String(row["id"]), String(row["service"])]
		row_said.emit(slot, id, String(row["id"]))
		var asked := _page(slot, person_key, id, npc, pid, speaker, _said(slot, id, row.get("then", [])))
		asked["service"] = String(row["service"])
		return asked
	var says: Array = []
	var to := String(row.get("to", ""))
	if row.has("do"):
		var res: Dictionary = _owner(doc(id)).call(&"talk_act", slot, StringName(String(row["do"])), person_key)
		says.append_array((res.get("says", []) as Array).map(func(t: Variant) -> String: return _filled(slot, id, String(t))))
		if not bool(res.get("ok", true)) and not (says.is_empty() and bool(row.get("ends", false)) and not planted_one_after_another):
			return _page(slot, person_key, id, npc, pid, speaker, says) if running(slot, person_key) == id else _over(npc, pid, speaker, says)
		to = String(res.get("to", to)) if String(res.get("to", "")) != "" else to
	var s := _state(slot, id)
	if s.is_empty():
		return _over(npc, pid, speaker, says)             # the act read another time in: nothing of this scene stands
	(s["used"] as Array).append(_uk(slot, id, row))
	says = _said(slot, id, row.get("answer", [])) + says
	row_said.emit(slot, id, String(row["id"]))
	var after: Array = []
	if bool(row.get("ends", false)):
		after = _shown(slot, id).filter(func(r: Dictionary) -> bool: return r.has("service")).map(func(r: Dictionary) -> Dictionary:
			return {"id": String(r["service"]), "label": _filled(slot, id, String(r["say"]))}) + [_goodbye()]
		finish(slot, id)
	elif to != "" and (doc(id)["nodes"] as Dictionary).has(to):
		s["node"] = to
		says.append_array(_enter(slot, id))
	if not bool(s["over"]) and _rows(slot, id).is_empty():
		finish(slot, id)
	var next := running(slot, person_key)
	if next == "":
		var over := _over(npc, pid, speaker, says)
		if not after.is_empty():
			over["after"] = after
		return over
	return _page(slot, person_key, next, npc, pid, speaker, says + (_enter(slot, next) if next != id else []))


## Whatever the host was about to show this person's listener, with the scene's rows in place of its own (a service's own rows stand
## while it is being done), or with the kept rows before them. An arrest and a closed talk stay as they are.
func dress(slot: int, person_key: String, resp: Dictionary) -> Dictionary:
	var menu: Array = resp.get("menu", [])
	if person_key == "" or bool(resp.get("closed", false)) or menu.any(func(r: Dictionary) -> bool: return String(r.get("id", "")).begins_with("arrest:")):
		return resp
	var out := resp
	var id := running(slot, person_key)
	if id == "":
		var rows := kept(slot, person_key).filter(func(k: Dictionary) -> bool: return not menu.any(func(r: Dictionary) -> bool: return r["id"] == k["id"]))
		if not rows.is_empty():
			out = resp.duplicate()
			out["menu"] = rows + menu
		return out
	out = resp.duplicate()
	var sv: Array = _serving.get(_sk(slot, person_key), [])
	if not sv.is_empty():
		var family := String(sv[2]).get_slice(":", 0) + ":"
		var its := menu.filter(func(r: Dictionary) -> bool: return String(r["id"]).begins_with(family) and String(r["id"]) != String(sv[2]))
		if not its.is_empty():
			out["menu"] = its
			return out
		_serving.erase(_sk(slot, person_key))
	out["scene"] = id
	out["menu"] = _menu(slot, id)
	return out


## The rows kept for this person, whose scenes can still be opened.
func kept(slot: int, person_key: String) -> Array:
	var by := _put_by(slot, person_key)
	var out: Array = by.map(func(id: String) -> Dictionary: return {"id": KEPT + id, "label": " ".join(PackedStringArray(_said(slot, id, doc(id)["put_by"])))})
	for k: Dictionary in _of(slot)["keep"]:
		var d := doc(String(k["scene"]))
		if not by.has(String(k["scene"])) and String(k["who"]) == person_key and not d.is_empty() and _owner(d) != null and (d["nodes"] as Dictionary).has(String(k["node"])):
			out.append({"id": KEPT + String(k["id"]), "label": _filled(slot, String(k["scene"]), String(k["say"]))})
	return out


# ------------------------------------------------------------------ the files

func doc(scene: String) -> Dictionary:
	if not _read:
		_read = true
		for f: String in DataPacks.list_json(DIR):
			var d: Variant = HomeCast.told_doc(f, DataPacks.load_json(DIR + "/" + f))
			if d is Dictionary and add_doc(d as Dictionary) != "":
				push_warning("TalkScenes: %s/%s: %s" % [DIR, f, ", ".join(PackedStringArray(problems(d as Dictionary)))])
	return _docs.get(scene, {})


## A scene from elsewhere than the folder (tests). "" when it was taken, else what is wrong with it.
func add_doc(d: Dictionary) -> String:
	var bad := problems(d)
	if bad.is_empty():
		_docs[String(d["id"])] = d
	return ", ".join(PackedStringArray(bad))


## What is wrong with a scene's file: [] when it can be played.
static func problems(d: Dictionary) -> Array:
	var out: Array = []
	for k: String in ["id", "who", "owner"]:
		if String(d.get(k, "")) == "":
			out.append("no \"%s\"" % k)
	var nodes: Dictionary = d.get("nodes", {}) if d.get("nodes") is Dictionary else {}
	if not nodes.has("start"):
		out.append("no node \"start\"")
	var f: Dictionary = d.get("speaks_first", {})
	if not f.is_empty() and not (String(f.get("how", HOWS[0])) in HOWS):
		out.append("speaks_first.how is one of %s" % str(HOWS))   # voice-lint: ok (a log line about the file)
	for n: String in nodes:
		var ids := {}
		var rows: Array = (nodes[n] as Dictionary).get("rows", [])
		var plain := 0
		for r: Dictionary in rows:
			var id := String(r.get("id", ""))
			var at := "%s/%s: " % [n, id]
			if id == "" or ids.has(id):
				out.append(at + "a row needs an id of its own")
			ids[id] = true
			if String(r.get("say", "")).strip_edges() == "":
				out.append(at + "says nothing")
			if String(r.get("to", "")) != "" and not nodes.has(String(r["to"])):
				out.append(at + "goes to no node")
			if r.has("service") and String(r.get("done_when", "")) == "":
				out.append(at + "a service needs done_when: the fact that says it was really done")   # voice-lint: ok (a log line about the file)
			if r.has("check"):
				out.append(at + "\"check\" is not built yet")
			plain += int(not deciding(r))
		for l: Variant in _all_said(nodes[n] as Dictionary):
			if l is Dictionary and (l as Dictionary).has("feel") and not FacePlay.MOODS.has(StringName(String((l as Dictionary)["feel"]))):
				out.append("%s: no face feels \"%s\"" % [n, (l as Dictionary)["feel"]])
		if rows.is_empty():
			out.append(n + ": no rows")
		elif not rows.any(deciding):
			out.append(n + ": no row ends the scene or leads on")
		if rows.size() - plain > MOST_ROWS:
			out.append("%s: %d rows decide the scene, the page has room for %d" % [n, rows.size() - plain, MOST_ROWS])
		for r2: Dictionary in rows:
			for a: Variant in r2.get("after", []):
				if not ids.has(String(a)):
					out.append("%s/%s: after a row that is not there: %s" % [n, r2.get("id", ""), a])
	return out


## Everything a node has the person say, in any case.
static func _all_said(node: Dictionary) -> Array:
	var out: Array = []
	for l: Variant in [node.get("says", []), node.get("again", [])] + (node.get("rows", []) as Array).map(func(r: Dictionary) -> Variant: return r.get("answer", [])) \
			+ (node.get("rows", []) as Array).map(func(r: Dictionary) -> Variant: return r.get("then", [])):
		out.append_array(l if l is Array else [l])
	return out


## Whether this row ends or decides the scene: it is never the one that waits when there are more than six.
static func deciding(r: Dictionary) -> bool:
	return bool(r.get("ends", false)) or String(r.get("to", "")) != "" or String(r.get("do", "")) != ""


# ------------------------------------------------------------------ inside

func _of(slot: int) -> Dictionary:
	if not _slots.has(slot):
		_slots[slot] = {"scenes": {}, "keep": []}
	return _slots[slot]


func _state(slot: int, scene: String) -> Dictionary:
	return (_of(slot)["scenes"] as Dictionary).get(scene, {})


static func _sk(slot: int, key: String) -> String:
	return "%d:%s" % [slot, key]


static func _ids(d: Dictionary) -> Array:
	var out := d.keys()
	out.sort()
	return out


func _uk(slot: int, scene: String, row: Dictionary) -> String:
	return "%s/%s" % [_state(slot, scene).get("node", "start"), row["id"]]


func _owner(d: Dictionary) -> Object:
	var o: Variant = _owners.get(String(d.get("owner", "")), null)
	if o is WeakRef:
		o = (o as WeakRef).get_ref()
	return o as Object if o is Object and is_instance_valid(o) and (o as Object).has_method(&"talk_fact") and (o as Object).has_method(&"talk_act") else null


func _live(slot: int, scene: String) -> bool:
	var d := doc(scene)
	return not d.is_empty() and _owner(d) != null and (d["nodes"] as Dictionary).has(String(_state(slot, scene).get("node", "start"))) and not _rows(slot, scene).is_empty()


## The first scene of this person whose time has come and which has never been begun: what they would call him over for goes first.
func _due(slot: int, person_key: String) -> String:
	doc("")
	var all := _ids(_docs)
	all = all.filter(func(id: String) -> bool: return String(_docs[id]["who"]) == person_key and (_docs[id] as Dictionary).has("starts_when"))
	var at := func(id: String) -> int: return 0 if _leads(slot, id) else (1 if (_docs[id] as Dictionary).has("speaks_first") else 2)
	for id: String in all.filter(func(i: String) -> bool: return at.call(i) == 0) + all.filter(func(i: String) -> bool: return at.call(i) == 1) + all.filter(func(i: String) -> bool: return at.call(i) == 2):
		var d: Dictionary = _docs[id]
		if not _waits(slot, person_key, id) and _state(slot, id).is_empty() and _owner(d) != null and _holds(slot, id, d["starts_when"]) and not _rows(slot, id).is_empty():
			return id
	return ""


func _fact(slot: int, scene: String, name: String) -> Variant:
	var d := doc(scene)
	var o := _owner(d)
	return o.call(&"talk_fact", slot, StringName(name), String(d["who"])) if o != null else null


## All of `conds` hold: "name", "!name", "name == value" (and != >= <= > <).
func _holds(slot: int, scene: String, conds: Variant) -> bool:
	for c_v: Variant in (conds if conds is Array else [conds]):
		var c := String(c_v).strip_edges()
		var ok := true
		var op := ""
		for o: String in OPS:
			if op == "" and c.contains(" %s " % o):
				op = o
		if op == "":
			var no := c.begins_with("!")
			var v: Variant = _fact(slot, scene, c.trim_prefix("!").strip_edges())
			ok = (v != null and v and str(v) != "") != no
		else:
			var a: Variant = _fact(slot, scene, c.get_slice(" %s " % op, 0).strip_edges())
			var b := c.get_slice(" %s " % op, 1).strip_edges()
			if op in ["==", "!="]:
				var same := is_equal_approx(float(a), b.to_float()) if (a is int or a is float) and b.is_valid_float() else (str(a) if a != null else "") == b
				ok = same == (op == "==")
			else:
				var x := float(a) if a is int or a is float else 0.0
				var y := b.to_float()
				ok = x >= y if op == ">=" else (x <= y if op == "<=" else (x > y if op == ">" else x < y))
		if not ok:
			return false
	return true


## The rows that can be said at this scene's node now, in the file's order.
func _rows(slot: int, scene: String) -> Array:
	var st := _state(slot, scene)
	var node: Dictionary = (doc(scene)["nodes"] as Dictionary).get(String(st.get("node", "start")), {})
	var used: Array = st.get("used", [])
	return (node.get("rows", []) as Array).filter(func(r: Dictionary) -> bool:
		if r.has("service"):
			if _holds(slot, scene, r["done_when"]):
				return false
		elif bool(r.get("once", true)) and used.has(_uk(slot, scene, r)):
			return false
		return (r.get("after", []) as Array).all(func(a: Variant) -> bool: return used.has(_uk(slot, scene, {"id": a}))) and _holds(slot, scene, r.get("when", [])))


## At most six of them: what ends or decides the scene always stands, the others wait their turn.
func _shown(slot: int, scene: String) -> Array:
	var all := _rows(slot, scene)
	var free := MOST_ROWS - all.filter(deciding).size()
	var out: Array = []
	for r: Dictionary in all:
		if deciding(r):
			out.append(r)
		elif free > 0:
			free -= 1
			out.append(r)
	return out.slice(0, MOST_ROWS)


func _menu(slot: int, scene: String) -> Array:
	var out := _shown(slot, scene).map(func(r: Dictionary) -> Dictionary: return {"id": ROW + String(r["id"]), "label": _filled(slot, scene, String(r["say"]))})
	var node: Dictionary = (doc(scene)["nodes"] as Dictionary)[String(_state(slot, scene)["node"])]
	if out.size() < MOST_ROWS and bool(node.get("goodbye", true)):
		out.append(_goodbye())
	return out


static func _goodbye() -> Dictionary:
	return {"id": "farewell", "label": ScreenWords.w("talk.scene.goodbye")}


## What is said as the node opens: its words the first time, `again` when he comes back to it (the same words where it has none). What
## was called to him stands on the page too: he may have missed it.
func _enter(slot: int, scene: String) -> Array:
	var s := _state(slot, scene)
	var node: Dictionary = (doc(scene)["nodes"] as Dictionary)[String(s["node"])]
	var seen: Array = s["seen"]
	var back := seen.has(s["node"])
	if not back:
		seen.append(s["node"])
	return _said(slot, scene, node["again"] if back and node.has("again") else node.get("says", []))


## The sentences of `list` that hold: a string, or {"when": [...], "say": "...", "feel": "worried"}. `feel`, one of FacePlay.MOODS, is how
## it is meant; without it the face goes by the words and by how the speaker likes him.
func _said(slot: int, scene: String, list: Variant) -> Array:
	var out: Array = []
	for l: Variant in (list if list is Array else [list]):
		if l is String and String(l) != "":
			out.append(_filled(slot, scene, l))
		elif l is Dictionary and _holds(slot, scene, (l as Dictionary).get("when", [])):
			out.append(_filled(slot, scene, String((l as Dictionary).get("say", ""))))
			_feels[out[-1]] = String((l as Dictionary).get("feel", ""))
	return out


func _filled(slot: int, scene: String, text: String) -> String:
	if not text.contains("{"):
		return text
	var out := text
	for m: RegExMatch in RegEx.create_from_string("\\{([a-z0-9_]+)\\}").search_all(text):
		var v: Variant = _fact(slot, scene, m.get_string(1))
		out = out.replace(m.get_string(0), str(v) if v != null else "")
	return out


## "Wilkin? ... No. I'm sorry" is called as "Wilkin?".
static func first_sentence(text: String) -> String:
	var m := RegEx.create_from_string("^.*?[.!?]+(?=\\s|$)").search(text)
	return m.get_string() if m != null else text


func _page(slot: int, _person_key: String, scene: String, npc: int, pid: int, speaker: String, says: Array) -> Dictionary:
	return {"npc": npc, "player": pid, "speaker": speaker, "lines": _lines(npc, says), "menu": _menu(slot, scene), "closed": false, "outcome": "", "scene": scene}


func _over(npc: int, pid: int, speaker: String, says: Array) -> Dictionary:
	return {"npc": npc, "player": pid, "speaker": speaker, "lines": _lines(npc, says), "menu": [], "closed": false, "outcome": "", "scene_over": true}


func _lines(npc: int, says: Array) -> Array:
	return says.map(func(t: String) -> Dictionary:
		var l := {"who": npc, "text": t, "kind": "scene"}
		if String(_feels.get(t, "")) != "" and not planted_no_feel:
			l["feel"] = _feels[t]
		return l)


static var planted_no_feel := false                # tests only: as it was, whoever likes him laughs at every word
var _feels: Dictionary = {}              # a sentence as it is said -> how it is meant


# ------------------------------------------------------------------ GameSession subsystem (PLYR, per slot)

func save_chunk_tag() -> String:
	return "PLYR"


func save_chunk_scope() -> String:
	return "slot"


func on_join_slot(_s: int, _person_id: int = 0, _tick: int = 0) -> void:
	pass


func on_leave_slot(s: int) -> void:
	_slots.erase(s)
	_placed.erase(s)


func to_dict(s: int = -1) -> Dictionary:
	if s < 0:
		return {}
	return {"schema_version": SCHEMA_VERSION}.merged(_of(s).duplicate(true))


func from_dict(s: Variant, d: Variant = null) -> Dictionary:
	if not (s is int):
		return {"ok": false, "error": "PLYR.talk_scenes needs a slot"}
	var si := int(s)
	if not (d is Dictionary):
		return {"ok": false, "error": "PLYR[%d].talk_scenes is not a Dictionary" % si}
	_slots.erase(si)
	_placed.erase(si)
	_serving.clear()
	_heard.clear()
	var dd: Dictionary = d
	if dd.is_empty():
		return {"ok": true, "error": ""}
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION or not (dd.get("scenes") is Dictionary) or not (dd.get("keep") is Array):
		return {"ok": false, "error": "PLYR[%d].talk_scenes: bad schema" % si}
	var all := _of(si)
	for id: Variant in (dd["scenes"] as Dictionary):
		var r: Variant = dd["scenes"][id]
		if r is Dictionary:
			var used: Variant = (r as Dictionary).get("used", [])
			var seen: Variant = (r as Dictionary).get("seen", [])
			all["scenes"][String(id)] = {"node": String((r as Dictionary).get("node", "start")), "over": bool((r as Dictionary).get("over", false)),
				"used": (used as Array).map(func(x: Variant) -> String: return str(x)) if used is Array else [], "seen": (seen as Array).map(func(x: Variant) -> String: return str(x)) if seen is Array else []}
			if (r as Dictionary).get("by", false) == true:
				all["scenes"][String(id)]["by"] = true
	for k: Variant in (dd["keep"] as Array):
		if k is Dictionary and ["id", "who", "say", "scene", "node"].all(func(f: String) -> bool: return (k as Dictionary).get(f) is String):
			(all["keep"] as Array).append((k as Dictionary).duplicate())
	return {"ok": true, "error": ""}

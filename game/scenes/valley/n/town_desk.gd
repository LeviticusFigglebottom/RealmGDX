class_name TownDesk
extends Node
## Lane N (docs/cloud/n/reach/wishes.md): what a man with coin may want in a town of the country, over the counter of the house that keeps it
## there (TownDuties: duties `deeds` and `carter`, data/themes/<theme>/towns/duties.json):
##   deeds   the books of an estate (ValleyManor): a stead or a manor bought, its household, its rents, its debts, its sale. In the house
##           that goes with the estate its own deed opens them. The week's dues are answered here too, where no reeve walks up with them
##           (his road is Belorgard's)
##   cart    the town's carter (ValleyShare, cart `village`): goods or coin sent on, or taken there beside him
## The rules, the prices and the words are theirs. Nothing is saved here. Per player slot, no RNG.

const NODE_NAME := "TownDesk"
const LEAVE := "desk_leave"
const DUES := "desk_dues:"
const WOOD := "desk_wood"

var last_text := ""
var last_result: Dictionary = {}
var _card: InteractionCardPresenter = null
var _slot := 0
var _kind := ""
var _here: Dictionary = {}          # ValleyTownHouse.here_of; {} in his own house


static func of(lv: Node) -> TownDesk:
	var have := lv.get_node_or_null(NODE_NAME)
	if have is TownDesk:
		return have as TownDesk
	var d := TownDesk.new()
	d.name = NODE_NAME
	lv.add_child(d)
	return d


func _session() -> ValleySession:
	return get_parent().get(&"session") as ValleySession


func open(slot: int, kind: String, here := {}, notice := {}) -> void:
	_slot = slot
	_kind = kind
	_here = here
	var spec := _cart_spec() if kind == "cart" else _deeds_spec()
	if spec.is_empty():
		return
	(spec["choices"] as Array).append({"id": LEAVE, "text": ValleyManor.word("desk_leave") if kind == "deeds" else ValleyShare.word("village_leave"), "enabled": true, "hint": ""})
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "TownDeskCard"
		add_child(_card)
		_card.choice_selected.connect(_on_choice)
	_card.bind(get_parent().get(&"hud_orchestrator") as Object, slot)
	_card.present(spec.merged({"title": String(here.get("house", ValleyManor.word("desk_title"))), "subtitle": String(here.get("keeper", "")), "notice": notice,
		"show_hints": true, "realm_material": "manuscript"}))


func _deeds_spec() -> Dictionary:
	var m := ValleyManor.of(_session())
	if m == null:
		return {}
	var c := m.card(_slot)
	var choices: Array = []
	var body := ValleyManor.word("desk_body_own") if _here.is_empty() else ValleyManor.word("desk_body", {"keeper": String(_here["keeper"])})
	var w := ValleyManorDues.waiting(m, _slot)
	if not w.is_empty() and int(w["eid"]) == m.estate_here(_slot):
		var dues := ValleyManorDues.card(_session(), _slot)
		body = "%s\n%s" % [ValleyManor.word("desk_dues", {"reeve": String(dues["title"])}), String(dues["body"])]
		for r: Dictionary in dues["choices"]:
			choices.append(r.merged({"id": DUES + String(r["id"])}, true))
	choices.append_array(c.get("choices", []))
	if not _here.is_empty() and not CountryPines.whereabouts(get_parent(), _rec()).is_empty():
		choices.append({"id": WOOD, "text": ValleyManor.word("desk_wood"), "enabled": true, "hint": ""})
	return {"body": body, "facts": c.get("facts", []), "choices": choices}


func _rec() -> Dictionary:
	return ValleyTownHouse.record(get_parent(), int(_here.get("id", 0)))


func _cart_spec() -> Dictionary:
	return ValleyShare.of(get_parent()).town_rows(_slot, int(_here["id"]))


func _on_choice(id: String) -> void:
	if id == LEAVE:
		_card.dismiss()
		return
	var title := ""
	if id.begins_with("share:"):
		last_result = ValleyShare.of(get_parent()).choose(_slot, id)
		last_text = String(last_result.get("line", ""))
		if bool(last_result.get("close", false)):
			_card.dismiss()
			_say(last_text)
			return
	elif id == WOOD:
		var at := CountryPines.whereabouts(get_parent(), _rec())
		var no := CountryPines.has_roof(_session(), _slot, int(_here["id"]))
		last_text = ValleyManor.word("desk_wood_said", {"n": int(at[0]), "way": String((ValleyManor.live_cfg()["winds"] as Array)[int(at[1])]), "price": ValleyUpland.rule("price_cp")}) + ("" if no else " " + ValleyManor.word("desk_wood_roof"))
		last_result = {"ok": true, "text": last_text}
		title = ValleyManor.word("desk_wood_title")
	elif id.begins_with(DUES):
		last_result = ValleyManorDues.act(_session(), _slot, id.trim_prefix(DUES))
		last_text = String(last_result.get("text", ""))
	elif ValleyManor.is_manor_choice(id):
		last_result = ValleyManor.of(_session()).perform(id, _slot)
		title = String(last_result.get("title", ""))
		last_text = String(last_result.get("text", ""))
	else:
		return
	if _kind == "deeds" and _here.is_empty() and ValleyManor.of(_session()).estate_here(_slot) == 0:      # sold in its own house: it is another's now
		_card.dismiss()
		_say(last_text)
		return
	open(_slot, _kind, _here, {"title": title, "text": last_text})


func _say(text: String) -> void:
	last_text = text
	var hud: Variant = get_parent().get(&"hud")
	if hud is Object and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", text)

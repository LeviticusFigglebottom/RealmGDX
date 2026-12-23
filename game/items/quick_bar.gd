class_name QuickBar
extends RefCounted
## Items lane: the quick bar as every HUD draws it and every scene hears it: seven cells the player fills himself with
## weapons, a shield, food, a dressing or a spell. Reads PlayerGear; holds nothing.

const ACTIONS: Array[StringName] = [&"weapon_slot_1", &"weapon_slot_2", &"weapon_slot_3", &"weapon_slot_4", &"spell_slot_1", &"spell_slot_2", &"spell_slot_3"]


static func action_of(cell: int) -> StringName:
	return ACTIONS[cell - 1] if cell >= 1 and cell <= ACTIONS.size() else &""


## The quick cell an input event asks for (0 = none).
static func cell_of_event(event: InputEvent) -> int:
	if event.is_echo():
		return 0
	for i in ACTIONS.size():
		if InputMap.has_action(ACTIONS[i]) and event.is_action_pressed(ACTIONS[i]):
			return i + 1
	return 0


static func feeds_or_mends(it: ItemModel) -> bool:
	return it != null and GearCatalog.use_of(it) in ["eat", "drink", "bind"]


## The cell a pad's one "use" button means: a dressing or draught when hurt, else food, else whatever can be used (0 none).
static func first_use(gear: PlayerGear, hurt: bool) -> int:
	var food := 0
	var mend := 0
	for c in range(1, ItemLedger.QUICK_CELLS + 1):
		var it := gear.item(int(gear.quick(c).get("item_id", 0)))
		if not feeds_or_mends(it):
			continue
		if float(GearCatalog.thing_row(it.base_id).get("heal", 0.0)) > 0.0 or it.template_kind == "potion":
			mend = c if mend == 0 else mend
		elif food == 0:
			food = c
	if hurt:
		return mend if mend != 0 else food
	return food if food != 0 else mend


## [{label, icon, count, lit, kind, title}] for cells 1..7. `icon` is a GearIcon key ("" = an empty socket).
static func cells(gear: PlayerGear) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for c in range(1, ItemLedger.QUICK_CELLS + 1):
		out.append(cell(gear, c))
	return out


static func cell(gear: PlayerGear, c: int) -> Dictionary:
	var e := gear.quick(c) if is_instance_valid(gear) else {}
	if String(e.get("kind", "")) == "spell":
		var n := String(e["name"])
		return {"label": n, "icon": "spell_" + n.to_lower(), "count": 0, "lit": false, "kind": &"spell", "title": n}
	var it := gear.item(int(e.get("item_id", 0))) if is_instance_valid(gear) else null
	if not is_instance_valid(it):
		return {"label": "", "icon": "", "count": 0, "lit": false, "kind": &"", "title": ""}
	var n_same := 0
	var key := PlayerGear.stack_key(it)
	if key != "":
		for o: ItemModel in gear.ledger.list_items(gear.slot):
			if PlayerGear.stack_key(o) == key:
				n_same += 1
	var what := ArrowStock.feeds(it.base_id)          # a bow shows what is left for it, down to none
	if what != "" and not ArrowStock.endless:
		n_same = 0
		for q: ItemModel in ArrowStock.carried(gear, what):
			n_same += ArrowStock.in_it(q)
	return {"shots": what != "" and not ArrowStock.endless, "label": GearCatalog.title(it), "icon": GearIcon.key_of(it), "count": n_same, "lit": gear.slot_of(it.item_id) != "",
		"kind": GearCatalog.kind(it), "title": GearCatalog.title(it), "worn_out": String(it.condition.get("state", "")) in ["damaged", "broken"]}

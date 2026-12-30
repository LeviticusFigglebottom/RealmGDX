extends RefCounted
## SP rows A: New Journey's pages worked with the mouse: every press is a real left button at the middle of the control (motion,
## down, up through the root viewport), scrolled into view first as a wheel would. Where the control does not answer to the mouse
## (`missed`), the button's own signal is sent and it is written down: that is what the harness did and a player could not.
var t: SceneTree
var la: RealmLauncher
var menu: Control
var clicks := 0
var missed: Array = []


func _init(tree: SceneTree) -> void:
	t = tree


func frames(n: int) -> void:
	for _i in n:
		await t.process_frame


func sec(s: float) -> void:
	var e := Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < e:
		await t.process_frame


func find(nm: String) -> Control:
	return menu.find_child(nm, true, false) as Control


func by_text(tx: String) -> Button:
	for b: Node in menu.find_children("*", "Button", true, false):
		if (b as Button).is_visible_in_tree() and (b as Button).text.strip_edges() == tx:
			return b as Button
	return null


func texts(n: Node, cap := 3000) -> String:
	var out: PackedStringArray = []
	for c: Node in n.find_children("*", "Control", true, false):
		if not (c as Control).is_visible_in_tree():
			continue
		var s := ""
		if c is Label or c is Button:
			s = String(c.get("text"))
		elif c is RichTextLabel:
			s = (c as RichTextLabel).get_parsed_text()
		s = s.strip_edges().replace("\n", " ")
		if s.length() > 1:
			out.append(s)
	return " | ".join(out).left(cap)


func click(c: Control, what := "") -> bool:
	if c == null:
		missed.append(what + ": NOT THERE")
		return false
	var up := c.get_parent()
	while up != null:
		if up is ScrollContainer:
			(up as ScrollContainer).ensure_control_visible(c)
		up = up.get_parent()
	await frames(3)
	var hit := [false]
	var got := func(_a: Variant = null) -> void: hit[0] = true
	if c is BaseButton:
		c.connect(&"button_down", got, CONNECT_ONE_SHOT)
	var at := c.get_global_transform_with_canvas() * (c.size * 0.5)
	var mv := InputEventMouseMotion.new()
	mv.position = at
	mv.global_position = at
	t.root.push_input(mv, true)
	await frames(1)
	for down: bool in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = at
		ev.global_position = at
		t.root.push_input(ev, true)
		await frames(3)
	if hit[0] or not c is BaseButton:
		clicks += 1
		return true
	missed.append("%s at %s" % [what if what != "" else String(c.name), str(at.round())])
	if is_instance_valid(c):
		c.disconnect(&"button_down", got)
		if (c as BaseButton).toggle_mode:
			(c as BaseButton).button_pressed = not (c as BaseButton).button_pressed
		(c as BaseButton).pressed.emit()
	await frames(3)
	return false


## Advanced, World rules: the rule's name typed into the search, its control set.
func rule(key: String, value: String) -> String:
	if not menu.advanced_world_rules_open:
		await click(find("AdvancedWorldRulesButton"), "Advanced")
	await frames(6)
	var row := find("KnobRow_" + key.replace(".", "_"))
	if row != null and not row.is_visible_in_tree():
		var se := find("KnobSearch") as LineEdit
		se.text = menu.schema_config.rule_label(key)
		se.text_changed.emit(se.text)
		await frames(6)
	if row == null or not row.is_visible_in_tree():
		var tier := find("TierFilter") as OptionButton          # (everything, not only the basic ones)
		if tier != null:
			tier.select(tier.item_count - 1)
			tier.item_selected.emit(tier.item_count - 1)
			await frames(6)
	row = find("KnobRow_" + key.replace(".", "_"))
	if row == null or not row.is_visible_in_tree():
		return "NOT OFFERED: " + key
	var said := texts(row, 260)
	for o: Node in row.find_children("*", "OptionButton", true, false):
		var ob := o as OptionButton
		for i in ob.item_count:
			if ob.get_item_text(i).to_lower().begins_with(value.to_lower()):
				ob.select(i)
				ob.item_selected.emit(i)
				await frames(4)
				return "%s := %s | %s" % [key, str(menu.schema_config.get_value(key)), said]
		return "%s has no choice %s, only %s" % [key, value, str(range(ob.item_count).map(func(i: int) -> String: return ob.get_item_text(i)))]
	for s: Node in row.find_children("*", "SpinBox", true, false):
		(s as SpinBox).value = float(value)
		await frames(4)
		return "%s := %s | %s" % [key, str(menu.schema_config.get_value(key)), said]
	return "no control in the row of " + key

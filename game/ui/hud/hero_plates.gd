class_name HeroPlates
extends RefCounted
## The hero's own corner pieces, the same in every place a journey reaches (the valley's HUD draws them itself, with the
## same parts): the crest and three enamel bars at bottom left, faint while nothing is spent; four weapon sockets at
## bottom right with the weapon in hand lit, its name shown for a moment when it changes or in a fight.
## `mount` puts them in a HUD root, `layout` places them (HudLayout regions), `feed` gives them this frame's state.

const Art := preload("res://ui/kit/ui_art.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")
const Layout := preload("res://ui/kit/hud_layout.gd")
const SkinLib := preload("res://ui/ui_skin.gd")
const VH := preload("res://scenes/valley/valley_hud.gd")

var vitals: HBoxContainer
var weapons: VBoxContainer
var health: VH._VitalBar
var stamina: VH._VitalBar
var will: VH._VitalBar
var weapon_name: Label
var _crest: VH._ArtPiece
var _slots: Array[VH._WeaponSlot] = []
var _a := VH.CALM_VITALS_ALPHA
var _wa := VH.CALM_WEAPONS_ALPHA
var _show_s := 0.0
var _sig := ""


func mount(root: Control, text_scale := 1.0) -> void:
	var s := Metrics.hud_text_scale(text_scale)
	vitals = HBoxContainer.new()
	vitals.name = "VitalsPlate"
	vitals.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vitals.add_theme_constant_override(&"separation", 6)
	root.add_child(vitals)
	_crest = VH._ArtPiece.new("hud_iron/crest", 0.9 * s, false)
	_crest.size_flags_vertical = Control.SIZE_SHRINK_END
	vitals.add_child(_crest)
	var bars := VBoxContainer.new()
	bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bars.alignment = BoxContainer.ALIGNMENT_END
	bars.add_theme_constant_override(&"separation", 2)
	vitals.add_child(bars)
	health = VH._VitalBar.new(VH.COL_HEALTH, "hud_iron/stud_heart", 250.0, 18.0)
	health.show_ghost = true
	stamina = VH._VitalBar.new(VH.COL_STAMINA, "hud_iron/stud_chevron", 214.0, 16.0)
	stamina.show_recover = true
	stamina.low_below = VH.STAMINA_LOW
	will = VH._VitalBar.new(VH.COL_FOCUS, "hud_iron/stud_star", 214.0, 16.0)
	for b: Array in [[health, "Bar_hp"], [stamina, "Bar_st"], [will, "Bar_will"]]:
		(b[0] as Control).name = b[1]
		(b[0] as VH._VitalBar).set_bar_scale(s)
		bars.add_child(b[0])
	VH.corner_ground(bars)
	Layout.tag(vitals, Layout.VITALS)

	weapons = VBoxContainer.new()
	weapons.name = "WeaponStrip"
	weapons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	weapons.add_theme_constant_override(&"separation", 0)
	weapons.visible = false                          # until the scene says what the hero carries
	root.add_child(weapons)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override(&"separation", 2)
	weapons.add_child(row)
	for i in WeaponLoadoutController.SLOT_COUNT:
		var w := VH._WeaponSlot.new()
		w.apply(s, Art.ink("hud_iron"))
		row.add_child(w)
		_slots.append(w)
	VH.corner_ground(row)
	weapon_name = Label.new()
	weapon_name.name = "WeaponInHand"
	weapon_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	weapon_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	weapon_name.clip_text = true
	weapon_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	weapon_name.custom_minimum_size = Vector2(320.0 * s, 0.0)
	var f: Font = SkinLib.load_font(Art.FONT_LABEL)
	if f != null:
		weapon_name.add_theme_font_override(&"font", f)
	weapon_name.add_theme_font_size_override(&"font_size", Metrics.font(18.0, s, Metrics.FLOOR_BODY))
	weapon_name.add_theme_color_override(&"font_color", Art.ink("hud_iron"))
	Art.outline_label(weapon_name, 4)
	weapons.add_child(weapon_name)
	Layout.tag(weapons, Layout.WEAPONS)
	_apply_alpha()


## Places both plates; the screen y of the top of the bars.
func layout(vs: Vector2) -> float:
	weapons.reset_size()
	Layout.place(weapons, Layout.WEAPONS, vs, Vector2(1.0, 1.0))
	return Layout.place(vitals, Layout.VITALS, vs, Vector2(0.0, 1.0)).position.y


## Off during a talk, a pause page or anything else that has the screen.
func show(on: bool) -> void:
	vitals.visible = on
	weapons.visible = on and _sig != ""


## What the hero carries. `keys`: the scene answers the weapon keys (else the sockets carry no key cap that would do
## nothing). `in_hand`: the socket to light, 0 for the loadout's own.
func set_loadout(lo: WeaponLoadoutController, keys: bool, in_hand := 0) -> void:
	if lo == null:
		return
	var lit := in_hand if in_hand > 0 else lo.get_active_slot()
	if gear != null:
		_feed_cells(QuickBar.cells(gear), title_of(lo.get_active_loadout()), keys)
		return
	var labels := PackedStringArray()
	for n in range(1, WeaponLoadoutController.SLOT_COUNT + 1):
		labels.append(short_name(String(lo.get_slot(n).get("archetype", ""))) if not lo.is_slot_empty(n) else "")
	var title := title_of(lo.get_slot(lit))
	var sig := "%d|%s|%s|%s" % [lit, title, "|".join(labels), keys]
	if sig == _sig:
		return
	if _sig != "":
		_show_s = VH.WEAPON_SHOW_S
	else:
		weapons.visible = vitals.visible
	_sig = sig
	weapon_name.text = title
	for i in _slots.size():
		_slots[i].configure(labels[i], VH._slot_key_text(i + 1) if keys else "", i + 1 == lit)


## The slot's own things, when the scene has a ledger: the sockets then show the real quick bar.
var gear: PlayerGear = null


func _feed_cells(cells: Array[Dictionary], title: String, keys: bool) -> void:
	var sig := "%s|%s|%s" % [str(cells), title, keys]
	if sig == _sig:
		return
	if _sig != "":
		_show_s = VH.WEAPON_SHOW_S
	else:
		weapons.visible = vitals.visible
	_sig = sig
	weapon_name.text = title
	for i in mini(_slots.size(), cells.size()):
		_slots[i].show_cell(cells[i], VH._slot_key_text(i + 1) if keys else "")


## This frame's state: shares 0..1 and whether the hero is in a fight or running.
func feed(dt: float, hp: float, st: float, wl: float, busy: bool) -> void:
	health.set_ratio(hp)
	stamina.set_ratio(st)
	will.set_ratio(wl)
	for b: VH._VitalBar in [health, stamina, will]:
		b.tick(dt)
	_show_s = maxf(0.0, _show_s - dt)
	var calm := hp >= 0.99 and st >= 0.99 and wl >= 0.99 and not busy
	var ta := VH.CALM_VITALS_ALPHA if calm else VH.ACTIVE_VITALS_ALPHA
	var tw := VH.CALM_WEAPONS_ALPHA if calm and _show_s <= 0.0 else 1.0
	_a = move_toward(_a, ta, (5.5 if ta > _a else 2.2) * dt)
	_wa = move_toward(_wa, tw, (5.5 if tw > _wa else 2.2) * dt)
	_apply_alpha()


func _apply_alpha() -> void:
	vitals.modulate.a = _a
	weapons.modulate.a = _wa
	weapon_name.self_modulate.a = clampf((_wa - VH.CALM_WEAPONS_ALPHA) / (1.0 - VH.CALM_WEAPONS_ALPHA), 0.0, 1.0)


## A weapon's name in a socket: the kind alone.
static func short_name(archetype: String) -> String:
	match archetype:
		"arming_sword": return "Sword"
		"bastard_longsword": return "Longsword"
		"great_dane_axe": return "Dane Axe"
		"flanged_mace": return "Mace"
		"lucerne_warhammer": return "Hammer"
		"ash_spear": return "Spear"
		"rondel_dagger": return "Dagger"
		"recurve_bow": return "Bow"
		"spell_staff": return "Staff"
		"unarmed": return "Fists"
		_: return archetype.replace("_", " ").capitalize()


## A socket's full name: "Arming Sword & Heater Shield".
static func title_of(slot: Dictionary) -> String:
	if String(slot.get("title", "")) != "":
		return String(slot["title"])
	if bool(slot.get("empty", false)):
		return "Bare hands"
	var shield := String(slot.get("shield_kind", ""))
	var arch := String(slot.get("archetype", "arming_sword")).replace("_", " ").capitalize()
	return "%s & %s" % [arch, shield.replace("_", " ").capitalize()] if shield != "" else arch

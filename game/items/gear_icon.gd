class_name GearIcon
extends RefCounted
## Items lane: the picture of a thing in a socket, a list or a card: fine line icons in the kit's own ink (docs/UI_STYLE.md
## section 7). Weapons and shields are engraved from their own models (tools/ui_art/gear_icons.py), so the picture is the
## thing; clothes, food, tools and spells have drawn ones.

const MONEY := "coins"
const DIR := "res://ui/textures/items/"
## What a thing is drawn as when its own picture is not there.
const KIND_ICON := {"paper": "book", 
	&"weapon": "sword", &"shield": "shield", &"armour": "mail", &"clothing": "tunic", &"food": "bread", &"potion": "draught",
	&"tool": "tools", &"curio": "ring",
}
const BY_SLOT := {"head": "helm", "torso": "tunic", "arms": "glove", "hands": "glove", "legs": "hose", "feet": "boot", "cloak": "cloak", "neck": "ring", "ring_0": "ring", "ring_1": "ring"}
const HEADS := {"arm.hood": "hood", "arm.coif": "hood", "arm.cap": "cap"}      # cloth and leather are no iron helm
const BY_THING := {
	"paper.rumours:map": "letter", "good.grain": "good_grain", "good.meat_fish": "meat", "good.timber": "good_timber", "good.stone": "good_stone", "good.iron": "good_iron", "good.tools_weapons": "tools", "good.cloth": "good_cloth", "good.luxury": "good_spice",
	"cheese": "cheese", "apple": "apple", "smoked_venison": "meat", "salted_provisions": "meat", "small_beer": "flask", "waterskin": "flask", "healing_draught": "draught",
	"bandages": "bandage", "arrow_quiver": "quiver", "bolt_case": "quiver", "torch": "torch", "lantern": "lantern", "rope": "rope", "bedroll": "rope", "ledger": "book", "books": "book", "tome_earth": "book", "tome_sigil": "book", "tome_mantle": "book", "book_drill_manual": "book", "book_ledger_primer": "book", "book_herbal": "book", "book_estate_rolls": "book", "book_field_manual": "book", "book_rune_primer": "book",
	"ink_quills": "quill", "quill_and_ink": "quill", "herb_satchel": "herb", "papers": "letter", "writ": "letter", "debt_note": "letter", "barony_chronicle_codex": "book", "silver_groat_coffer": "coins", "saint_aldric_reliquary_chalice": "flask", "kin_letter": "letter", "torn_broadsheet": "letter",
	"lockpicks": "tools", "forge_tongs": "tools", "work_tools": "tools", "whetstone": "tools", "spade": "tools",
}

const Art := preload("res://ui/kit/ui_art.gd")

static var _has := {}
static var _has_lock := Mutex.new()      # workers may ask first


static func key_of(it: ItemModel) -> String:
	if not is_instance_valid(it):
		return ""
	var own := GearCatalog.icon_key(it)
	if own != "" and has(own):
		return own
	match GearCatalog.kind(it):
		&"weapon":
			var arch := GearCatalog.archetype_of(it)
			return arch if has(arch) else "sword"
		&"armour":
			if it.base_id in ["arm.mail_shirt", "arm.hauberk", "arm.scale_coat", "arm.brigandine", "arm.breastplate", "arm.cuirass"]:
				return "mail"
			if HEADS.has(it.base_id):
				return HEADS[it.base_id]
			var s := GearCatalog.slots_for(it)
			return String(BY_SLOT.get(s[0].split(":")[0], "mail")) if not s.is_empty() else "mail"
		&"clothing":
			var s := GearCatalog.slots_for(it)
			if not s.is_empty() and s[0].begins_with("head") and has("hat"):
				return "hat"
			return String(BY_SLOT.get(s[0].split(":")[0], "tunic")) if not s.is_empty() else "tunic"
	return String(BY_THING.get(it.base_id.trim_prefix("kit."), KIND_ICON.get(GearCatalog.kind(it), "tools")))


static func has(key: String) -> bool:
	_has_lock.lock()
	var got := _has_locked(key)
	_has_lock.unlock()
	return got


static func _has_locked(key: String) -> bool:
	if key == "":
		return false
	if not _has.has(key):
		_has[key] = ResourceLoader.exists(DIR + key + ".png") or (not OS.has_feature("template") and FileAccess.file_exists(ProjectSettings.globalize_path(DIR + key + ".png")))
	return _has[key]


static func tex(key: String) -> Texture2D:
	return Art.tex("items/" + key) if has(key) else null

class_name GearIcon
extends RefCounted
## Items lane: the picture of a thing in a socket, a list or a card: fine line icons in the kit's own ink (docs/UI_STYLE.md
## section 7). Weapons and shields are engraved from their own models (tools/ui_art/gear_icons.py), so the picture is the
## thing; clothes, food, tools and spells have drawn ones.

const DIR := "res://ui/textures/items/"
## What a thing is drawn as when its own picture is not there.
const KIND_ICON := {
	&"weapon": "sword", &"shield": "shield", &"armour": "mail", &"clothing": "tunic", &"food": "bread", &"potion": "draught",
	&"tool": "tools", &"curio": "ring",
}
const BY_SLOT := {"head": "helm", "torso": "tunic", "arms": "glove", "hands": "glove", "legs": "hose", "feet": "boot", "cloak": "cloak", "neck": "ring", "ring_0": "ring", "ring_1": "ring"}
const BY_THING := {
	"cheese": "cheese", "apple": "apple", "smoked_venison": "meat", "salted_provisions": "meat", "small_beer": "flask", "waterskin": "flask", "healing_draught": "draught",
	"bandages": "bandage", "arrow_quiver": "quiver", "torch": "torch", "lantern": "lantern", "rope": "rope", "bedroll": "rope", "ledger": "book", "books": "book",
	"ink_quills": "quill", "quill_and_ink": "quill", "herb_satchel": "herb", "papers": "letter", "writ": "letter", "debt_note": "letter", "kin_letter": "letter", "torn_broadsheet": "letter",
	"lockpicks": "tools", "forge_tongs": "tools", "work_tools": "tools", "whetstone": "tools", "spade": "tools",
}

static var _cache := {}


static func key_of(it: ItemModel) -> String:
	if it == null:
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
			var s := GearCatalog.slots_for(it)
			return String(BY_SLOT.get(s[0].split(":")[0], "mail")) if not s.is_empty() else "mail"
		&"clothing":
			var s := GearCatalog.slots_for(it)
			return String(BY_SLOT.get(s[0].split(":")[0], "tunic")) if not s.is_empty() else "tunic"
	return String(BY_THING.get(it.base_id.trim_prefix("kit."), KIND_ICON.get(GearCatalog.kind(it), "tools")))


static func has(key: String) -> bool:
	return key != "" and ResourceLoader.exists(DIR + key + ".png")


static func tex(key: String) -> Texture2D:
	if key == "":
		return null
	if not _cache.has(key):
		_cache[key] = load(DIR + key + ".png") if has(key) else null
	return _cache[key]

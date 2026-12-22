extends RefCounted
## Which woodcut a codex page carries. A page whose own plate exists (arch:inn, arch_inn.plate) needs no entry;
## data/ui/codex_plates.json names the rest: {"alias": {page id: plate}, "kind": {entry kind: plate}}.
## A .plate file is a webp read as it is: through the importer the four hundred of them would be 56 MB in the build, not 15.

const DIR := "res://ui/textures/codex/"
const DATA_REL := "ui/codex_plates.json"

static var _map: Dictionary = {}


static func plate_name(entry_id: String, kind: String) -> String:
	if _map.is_empty():
		var raw: Variant = DataRoot.load_json(DATA_REL)
		_map = raw if raw is Dictionary else {"alias": {}, "kind": {}}
	var own := entry_id.replace(":", "_")
	if FileAccess.file_exists(DIR + own + ".plate"):
		return own
	var alias := String((_map.get("alias", {}) as Dictionary).get(entry_id, ""))
	return alias if alias != "" else String((_map.get("kind", {}) as Dictionary).get(kind, ""))


static func texture(entry_id: String, kind: String) -> Texture2D:
	var n := plate_name(entry_id, kind)
	if n == "" or not FileAccess.file_exists(DIR + n + ".plate"):
		return null
	var img := Image.new()
	if img.load_webp_from_buffer(FileAccess.get_file_as_bytes(DIR + n + ".plate")) != OK:
		return null
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

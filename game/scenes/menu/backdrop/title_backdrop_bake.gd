extends Resource
## A cropped piece of the stamped Belorgard hamlet voxel volume, kept so the title screen can mesh and render the
## real settlement at once (stamping the hamlet takes about half a minute; meshing this crop takes about a second).
## Written by `res://scenes/menu/tools/bake_title_backdrop.gd`; read by `res://scenes/menu/title_backdrop.gd`.

## Crop size in voxels (1 voxel = 1/16 m).
@export var size: Vector3i = Vector3i.ZERO
## Where the crop's (0,0,0) sits in the hamlet volume.
@export var origin: Vector3i = Vector3i.ZERO
## zstd-compressed voxel ids, index = x + size.x * (z + y * size.z).
@export var voxels_zstd: PackedByteArray = PackedByteArray()
@export var raw_size: int = 0
## Top solid ground voxel per column (crop-local y), index = z * size.x + x.
@export var ground: PackedInt32Array = PackedInt32Array()
## Crop-local voxel positions.
@export var green_centre: Vector3i = Vector3i.ZERO
@export var spawn_road: Vector3i = Vector3i.ZERO
@export var lamps: PackedVector3Array = PackedVector3Array()
## Building footprints (crop-local x, z, w, d) with their top voxel in `.y` of `building_tops`.
@export var building_rects: Array[Rect2i] = []
@export var building_kinds: PackedStringArray = PackedStringArray()
## HamletPalette entry count at bake time; a different count at load means the ids no longer match.
@export var palette_entries: int = 0
@export var source: String = ""

## Gives every painted room background (assets/rooms/<id>/cam_<cam>_paint.png)
## and every hand-painted glass mask (cam_<cam>_glassmask.png, D-100) and
## reflection mask (cam_<cam>_reflect.png, cam_<cam>_reflect_<surface>.png, D-101, D-104)
## the rooms' import settings, before Godot imports it: lossless, no mipmaps,
## never recompressed for 3D (D-031). Run by scripts/run.ps1, test.ps1 and
## dev_run.sh ahead of their import step. Leaves existing .import files alone.
extends SceneTree

const ROOMS := "res://assets/rooms/"
const IMPORT := """[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="%s"

[params]

compress/mode=0
mipmaps/generate=false
process/fix_alpha_border=false
detect_3d/compress_to=0
"""


func _initialize() -> void:
	var made := 0
	for room in DirAccess.get_directories_at(ROOMS):
		var dir := ROOMS + room + "/"
		for f in DirAccess.get_files_at(dir):
			if f.begins_with("cam_") and (f.ends_with("_paint.png") or f.ends_with("_glassmask.png") or (f.contains("_reflect") and f.ends_with(".png"))) and not FileAccess.file_exists(dir + f + ".import"):
				var out := FileAccess.open(dir + f + ".import", FileAccess.WRITE)
				out.store_string(IMPORT % (dir + f))
				out.close()
				made += 1
	if made:
		print("paint_imports: set up %d painted background(s)" % made)
	quit()

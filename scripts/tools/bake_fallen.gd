## Run with Godot --headless --script res://scripts/tools/bake_fallen.gd
## Sample the final animation frames in metres so physics never needs a renderer.
extends SceneTree

const View = preload("res://game/view/zombie_view.gd")
const Rag = preload("res://game/rooms/prop_ragdoll.gd")
const Zombie = preload("res://game/rooms/zombie.gd")


func _initialize() -> void:
	call_deferred("_bake")


func _bake() -> void:
	const FILE := "res://assets/models/anims/fallen.json"
	var selection := OS.get_cmdline_user_args()
	var poses: Dictionary = {} if selection.is_empty() else JSON.parse_string(FileAccess.get_file_as_string(FILE))
	var all_kinds := ["zombie", "ninja", "tenant", "alter_ego", "boxer", "capoeira", "containment_officer"] + Zombie.STAFF_BODIES
	for kind in all_kinds:
		if not selection.is_empty() and not kind in selection:
			continue
		var v := View.new()
		if kind in Zombie.STAFF_BODIES:
			v.model = kind
		else:
			v.base = kind
		root.add_child(v)
		var rig := v._skel
		for clip in ["death","kick_fall"]:
			v._play(clip, 0)
			v._player.seek(v._player.current_animation_length, true)
			var points := []
			for key in Rag.NAMES:
				var idx := rig.find_bone("mixamorig_" + key)
				if idx < 0:
					push_error(str(kind) + " missing " + key + " " + rig.get_bone_name(0))
					quit(1)
					return
				var p := rig.global_transform * rig.get_bone_global_pose(idx).origin
				points.append([snappedf(p.x,.0001),snappedf(p.y,.0001),snappedf(p.z,.0001)])
			poses[kind + "/" + clip] = points
			print(kind, " ", clip, " ", points[0], " ", points[2])
		v.free()
	var file := FileAccess.open(FILE, FileAccess.WRITE)
	file.store_string(JSON.stringify(poses, "\t") + "\n")
	quit()

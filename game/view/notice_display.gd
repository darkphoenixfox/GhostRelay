## A one-frame, per-instance display for models with a Duty display material.
## The source texture and shared imported material are never changed.
extends RefCounted

const UI = preload("res://core/ui/ui.gd")


static func apply(model: Node3D, fields: Dictionary) -> void:
	if fields.is_empty():
		return
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if not mi.mesh:
			continue
		for i in mi.mesh.get_surface_count():
			var base := mi.get_active_material(i) as StandardMaterial3D
			if not base or base.resource_name != "Duty display" or not base.emission_texture:
				continue
			var vp := SubViewport.new()
			vp.disable_3d = true
			vp.size = Vector2i(1008, 1296)
			vp.render_target_update_mode = SubViewport.UPDATE_ONCE
			model.add_child(vp)
			var art := TextureRect.new()
			art.texture = base.emission_texture
			art.size = Vector2(vp.size)
			vp.add_child(art)
			_line(vp, fields.get("sender", "STAFF"), Rect2(126, 16, 714, 104), 62, "E2F8FF")
			_line(vp, fields.get("subject", "New message"), Rect2(86, 893, 840, 122), 98, "E2F8FF")
			_line(vp, fields.get("summary", ""), Rect2(90, 1019, 836, 86), 52, "9EFBFF")
			var mat := base.duplicate() as StandardMaterial3D
			mat.emission_texture = vp.get_texture()
			mi.set_surface_override_material(i, mat)


static func _line(vp: SubViewport, value: String, area: Rect2, size: int, color: String) -> void:
	var text := vp.tr(value).replace("\n", " ")
	var label := UI.label(text, size, Color(color), HORIZONTAL_ALIGNMENT_LEFT)
	while size > 30 and UI.FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > area.size.x:
		size -= 2
	label.add_theme_font_size_override("font_size", size)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.position = area.position
	label.size = area.size
	vp.add_child(label)

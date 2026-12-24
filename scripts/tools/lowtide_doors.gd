## Package the ImageGen door atlases as paired leaf and frame sprites.
## Coordinates are normalized to a 160 by 320 panel, before mirroring.
extends SceneTree

const SIDES := ["noodle_bar", "clinic infirmary ward", "subway", "pawnshop arcade", "canal alley", "tram_depot depot_office", "crypt church", "bridge bridge_gate"]
const CUTS := [
	Rect2(7, 57, 146, 242), Rect2(20, 58, 122, 240), Rect2(10, 55, 140, 244), Rect2(13, 57, 134, 241),
	Rect2(12, 12, 136, 287), Rect2(10, 35, 140, 262), Rect2(20, 12, 120, 290), Rect2(20, 33, 118, 262)
]

func _initialize() -> void:
	var pages := [Image.load_from_file("res://assets/source/lowtide/door0.png"), Image.load_from_file("res://assets/source/lowtide/door1.png")]
	var count := 0
	for id in DirAccess.get_directories_at("res://assets/rooms"):
		if not id.begins_with("lt_"):
			continue
		var folder := "res://assets/rooms/" + id + "/"
		var room = JSON.parse_string(FileAccess.get_file_as_string(folder+"spec.json"))
		for door in room.doors:
			var a := id.trim_prefix("lt_")
			var b := str(door.to).trim_prefix("lt_")
			var style := 5
			for i in SIDES.size():
				var names = SIDES[i].split(" ")
				if a in names or b in names:
					style = i
					break
			var page: Image = pages[style >> 2]
			var w := page.get_width() / 4.0
			var h := page.get_height()
			var frame := page.get_region(Rect2i(roundi(w*(style%4)),0,floori(w),h))
			frame.convert(Image.FORMAT_RGBA8)
			var leaf := Image.create_empty(frame.get_width(),h,false,Image.FORMAT_RGBA8)
			var scale := Vector2(w/160.0,h/320.0)
			var cut := Rect2i(CUTS[style].position*scale,CUTS[style].size*scale)
			if style == 6:
				for x in range(cut.position.x,cut.end.x):
					var top := cut.position.y+roundi(77*scale.y*pow(absf(x/w*2-1)/0.75,1.5))
					var column := Rect2i(x,top,1,cut.end.y-top)
					leaf.blit_rect(frame,column,column.position)
					frame.fill_rect(column,Color.TRANSPARENT)
			else:
				leaf.blit_rect(frame,cut,cut.position)
				frame.fill_rect(cut,Color.TRANSPARENT)
			if a>b:
				leaf.flip_x()
				frame.flip_x()
			var prefix: String = folder+"door_"+door.id
			if leaf.save_png(prefix+".png") != OK or frame.save_png(prefix+"_frame.png") != OK:
				quit(1)
				return
			count+=1
	print("Packed ",count," door faces")
	quit()

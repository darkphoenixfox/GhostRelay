extends SceneTree
const Data=preload("res://game/rooms/room_data.gd")
const OUT="res://temp/room-art/act1/"
func _initialize():
	call_deferred("run")

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var scene=load("res://game/view/door_scene.gd").new()
	root.add_child(scene)
	var sheet=Image.create(800,900,false,Image.FORMAT_RGB8)
	var pairs=[]
	for id in DirAccess.get_directories_at("res://assets/rooms"):
		if not id.begins_with("lz_"): continue
		for d in Data.load_room(id).doors:
			if d.to<=id: continue
			var back=Data.load_room(d.to).doors.filter(func(e): return e.to==id)[0]
			var mode=d.get("passage","swing")
			var reverse=back.get("passage","swing")
			assert(reverse==mode.replace("_down","_up") if mode.ends_with("_down") else reverse==mode.replace("_up","_down"))
			if not mode in ["swing","split","lift_up","lift_down"]: continue
			var pair={"a":id,"b":d.to,"mode":mode,"sources":[]}
			for side in 2:
				var room=id if side==0 else d.to
				var door=d if side==0 else back
				var paths=Data.door_images(room,Data.load_room(room).doors.find(door)+1,door)
				if mode!="swing":
					scene.prepare_passage(door,paths)
					pair.sources.append("atlas" if scene._passage.leaf==null else "compiled")
				else:
					if not scene.prepare(paths,Data.door_back(room,door)):
						push_error(room)
						quit(1)
						return
					pair.sources.append("compiled" if load(paths[0]).get_width()==784 else "legacy")
				scene.show_door(45)
				for i in 4: await RenderingServer.frame_post_draw
				var image=root.get_texture().get_image()
				image.convert(Image.FORMAT_RGB8)
				image.resize(640,360)
				image.save_jpg(OUT+room+"-"+door.to+".jpg",.96)
				image=image.get_region(Rect2i(220,30,200,300))
				image.resize(100,150)
				var n=pairs.size()
				sheet.blit_rect(image,Rect2i(0,0,100,150),Vector2i((n%4)*200+side*100,(n%24)/4*150))
			print(pairs.size()," ",id," ",d.to," ",pair.sources)
			pairs.append(pair)
			if pairs.size()%24==0:
				sheet.save_jpg(OUT+"pairs%d.jpg"%(pairs.size()/24),.97)
				sheet.fill(Color.BLACK)
	if pairs.size()%24:
		var rows=ceili((pairs.size()%24)/4.0)
		sheet.get_region(Rect2i(0,0,800,rows*150)).save_jpg(OUT+"pairs%d.jpg"%(1+pairs.size()/24),.97)
	FileAccess.open(OUT+"doors.json",FileAccess.WRITE).store_string(JSON.stringify(pairs))
	quit()

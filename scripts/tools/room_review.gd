## Capture Act I cameras with the live renderer and sample their sightlines.
extends SceneTree
const Data = preload("res://game/rooms/room_data.gd")
const G = preload("res://game/rooms/geom.gd")
func _initialize():
	call_deferred("run")

func candidates(r):
	var xs = r.floor.map(func(p): return p[0])
	var zs = r.floor.map(func(p): return p[1])
	var pts = []
	for i in range(ceil(xs.min()*4),floor(xs.max()*4)+1):
		for j in range(ceil(zs.min()*4),floor(zs.max()*4)+1):
			var x = i/4.0
			var z = j/4.0
			if G.inside_by(r.floor,x,z)<0.28: continue
			if r.obstacles.any(func(o): return G.outside_by(o,x,z)<0.28): continue
			pts.append(Vector2(x,z))
	return pts

func inspect(id,r,c,pts):
	var path = Data.image(id,c.id,true)
	var depth = load(path).get_image() if ResourceLoader.exists(path) else null
	if depth == null:
		push_error("Missing runtime depth " + path)
		quit(1)
		return {}
	var eye = Vector3(c.pos[0],c.pos[1],c.pos[2])
	var f = (Vector3(c.look[0],c.look[1],c.look[2])-eye).normalized()
	var right = f.cross(Vector3.UP).normalized()
	var up = right.cross(f)
	var t = tan(deg_to_rad(c.fov)/2)
	var best = INF
	var sample = Vector2.ZERO
	var n = 0
	var hidden = 0
	var cropped = 0
	var first = []
	for pt in pts:
		if not G.inside(c.zone,pt.x,pt.y): continue
		n+=1
		var hits = 0
		var framed = 0
		var score = 0.0
		for h in [0.95,1.3,1.62]:
			var v = Vector3(pt.x,h,pt.y)-eye
			var d = v.dot(f)
			if d<=0: continue
			var u = .5+.5*v.dot(right)/(t*d*16/9)
			var y = .5-.5*v.dot(up)/(t*d)
			if min(u,y)<0 or max(u,y)>=1: continue
			framed+=1
			var px = depth.get_pixel(int(u*depth.get_width()),int(y*depth.get_height()))
			if (px.r8*65536+px.g8*256+px.b8)*r.get("depth_far",64.0)/16777215.0 < d-.15: continue
			hits+=1
			score+=abs(u-.48)+abs(y-.56)
		if framed==0: cropped+=1
		elif hits==0: hidden+=1
		if hits==0 and first.is_empty(): first=[pt.x,pt.y]
		score+=3*(3-hits)
		if hits > 0 and score<best:
			sample=pt
			best=score
	return {"room":id,"camera":c.id,"fight":c.get("combat",false),"samples":n,"hidden":hidden,"cropped":cropped,"example":first,"pos":[sample.x,sample.y],"depth":path,"paint":Data.image(id,c.id,false)}


func arg(key: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"+key+"="):
			return a.get_slice("=",1)
	return ""


func run():
	var id = arg("gr-room")
	var spawn = arg("gr-spawn")
	var tag = arg("review")
	var prior = arg("baseline")
	for name in [id, spawn, tag, prior]:
		if (name != "" and not name.replace("-", "_").is_valid_identifier()):
			push_error("Use simple room, spawn and review names")
			quit(1)
			return
	var root_path = "res://temp/room-art/"+id+"-"
	var out = root_path+tag+"/"
	if id == "" or tag == "" or spawn == "" or DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(out)):
		push_error("Supply --gr-room, --gr-spawn and an unused --review tag")
		quit(1)
		return
	var room = Data.load_room(id)
	if not room.get("spawns",{}).has(spawn):
		push_error("Unknown spawn")
		quit(1)
		return
	var previous = {}
	if prior != "":
		var records = JSON.parse_string(FileAccess.get_file_as_string(root_path+prior+"/review.json"))
		if not records is Array:
			push_error("Missing or invalid baseline")
			quit(1)
			return
		for row in records:
			if row.room == id: previous[row.camera] = row.pos
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out)) != OK:
		quit(1)
		return
	var game = load("res://game/rooms/room_main.gd").new()
	root.add_child(game)
	for frame in 35: await process_frame
	game.set_process(false)
	if arg("power") != "": game.sim.vars["power"] = int(arg("power"))
	game.sim.enter(id,spawn)
	var pts = candidates(game.sim.room)
	var start = [game.sim.x,game.sim.z]
	var report = []
	for i in room.cameras.size():
		var c = room.cameras[i]
		var info = inspect(id,room,c,pts)
		if info.is_empty(): return
		info.matched = false
		if info.samples == 0 or info.samples == info.cropped+info.hidden:
			info.pos = start
			push_warning("No visible grid sample for "+c.id)
		if previous.has(c.id):
			var q = previous[c.id]
			if G.inside(c.zone,q[0],q[1]) and G.inside_by(room.floor,q[0],q[1]) >= .28 and not room.obstacles.any(func(o): return G.outside_by(o,q[0],q[1]) < .28):
				info.pos = q
				info.matched = true
		game.sim.x = info.pos[0]
		game.sim.z = info.pos[1]
		game.sim.cam = i
		game._draw()
		game._vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		game._cam.make_current()
		for frame in 4: await RenderingServer.frame_post_draw
		var img = game._vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		img.resize(1440,810,Image.INTERPOLATE_LANCZOS)
		info.file = id+"-"+c.id+".jpg"
		if img.save_jpg(out+info.file,.95) != OK:
			quit(1)
			return
		if previous.has(c.id):
			var old = Image.load_from_file(root_path+prior+"/"+info.file)
			if old == null or old.is_empty():
				quit(1)
				return
			old.convert(Image.FORMAT_RGB8)
			old.resize(1440,810,Image.INTERPOLATE_LANCZOS)
			var pair = Image.create(2880,810,false,Image.FORMAT_RGB8)
			pair.blit_rect(old,Rect2i(0,0,1440,810),Vector2i.ZERO)
			pair.blit_rect(img,Rect2i(0,0,1440,810),Vector2i(1440,0))
			pair.resize(1920,540,Image.INTERPOLATE_LANCZOS)
			if pair.save_jpg(out+"compare-"+c.id+".jpg",.96) != OK:
				quit(1)
				return
		print(c.id," samples ",info.samples," cropped ",info.cropped," hidden ",info.hidden," matched ",info.matched)
		report.append(info)
	var file = FileAccess.open(out+"review.json",FileAccess.WRITE)
	if not file:
		quit(1)
		return
	file.store_string(JSON.stringify(report,"  "))
	file.close()
	print("Saved ",out)
	quit()

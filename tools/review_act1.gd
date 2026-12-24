## Capture Act I cameras with the live renderer and sample their sightlines.
extends SceneTree
const Data = preload("res://game/rooms/room_data.gd")
const G = preload("res://game/rooms/geom.gd")
const OUT = "res://temp/room-art/act1/"
var sheet = Image.create(960,720,false,Image.FORMAT_RGB8)
var report = []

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
		if score<best:
			sample=pt
			best=score
	return {"room":id,"camera":c.id,"fight":c.get("combat",false),"samples":n,"hidden":hidden,"cropped":cropped,"example":first,"pos":[sample.x,sample.y],"depth":path,"paint":Data.image(id,c.id,false)}

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var game = load("res://game/rooms/room_main.gd").new()
	root.add_child(game)
	for i in 35: await process_frame
	game.set_process(false)
	var ids = DirAccess.get_directories_at("res://assets/rooms")
	ids.sort()
	for id in ids:
		if not id.begins_with("lz_"): continue
		var room = Data.load_room(id)
		game.sim.enter(id,room.spawns.keys()[0])
		var pts = candidates(game.sim.room)
		for i in room.cameras.size():
			var c = room.cameras[i]
			var info = inspect(id,room,c,pts)
			if info.is_empty(): return
			if info.samples == 0: info.pos = [game.sim.x,game.sim.z]
			game.sim.x = info.pos[0]
			game.sim.z = info.pos[1]
			game.sim.cam = i
			game._draw()
			game._vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			game._cam.make_current()
			for j in 4: await RenderingServer.frame_post_draw
			var img = game._vp.get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			img.resize(960,540,Image.INTERPOLATE_LANCZOS)
			info.file=id+"-"+c.id+".jpg"
			img.save_jpg(OUT+info.file,.94)
			var index = report.size()
			if index%12==0: sheet.fill(Color.BLACK)
			img.resize(320,180)
			sheet.blit_rect(img,Rect2i(0,0,320,180),Vector2i(index%3*320,index%12/3*180))
			sheet.save_jpg(OUT+"sheet%d.jpg"%(index/12),.93)
			report.append(info)
			var file = FileAccess.open(OUT+"review.json",FileAccess.WRITE)
			file.store_string(JSON.stringify(report))
			file.close()
			print(index," ",info.file," ",info.samples," ",info.cropped," ",info.hidden)
	quit()
